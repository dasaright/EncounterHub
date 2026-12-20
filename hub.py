"""Stable launcher/updater. Python 3.10+, Windows, standard library only."""
import base64
import ctypes
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import ssl
import time
import certifi
import urllib.request
import urllib.parse
import urllib.error

HUB_BUNDLE_SUPPORT = True


def https_context():
    """Use certifi's maintained CA bundle for verified HTTPS in frozen builds."""
    return ssl.create_default_context(cafile=certifi.where())
REPOSITORY = 'dasaright/EncounterHub'
ROOT = Path(getattr(sys,'_MEIPASS',Path(sys.executable).resolve().parent)) if getattr(sys,'frozen',False) else Path(__file__).resolve().parent


# Modules that Update Now replaces on disk. In the PyInstaller build these are also frozen
# into the executable, and PyInstaller's importer prefers its frozen copies, so updated
# files were never loaded. Prefer the files on disk when they exist.
APP_MODULES = ('app_main', 'qt_app', 'qt_style', 'supervisor', 'supply_manager')


class PreferUpdatedModules:
    """Meta-path finder that loads APP_MODULES from ROOT/<name>.py before any frozen copy."""

    def __init__(self, root):
        self.root = Path(root)

    def find_spec(self, name, path=None, target=None):
        if name not in APP_MODULES:
            return None
        source = self.root / (name + '.py')
        if not source.is_file():
            return None
        import importlib.util
        return importlib.util.spec_from_file_location(name, source)


def prefer_updated_modules(root=None):
    finder = PreferUpdatedModules(ROOT if root is None else root)
    if not any(isinstance(entry, PreferUpdatedModules) for entry in sys.meta_path):
        sys.meta_path.insert(0, finder)
    return finder


def _read_url(req, timeout, attempts=3, limit=None):
    """Read a GitHub response with bounded retries for transient network timeouts."""
    for attempt in range(attempts):
        try:
            with urllib.request.urlopen(req, timeout=timeout, context=https_context()) as response:
                return response.read() if limit is None else response.read(limit)
        except (TimeoutError, urllib.error.URLError, ConnectionError):
            if attempt + 1 >= attempts:
                raise
            time.sleep(1.5 * (attempt + 1))


def api(path):
    req = urllib.request.Request('https://api.github.com/repos/' + REPOSITORY + '/' + path,
                                 headers={'User-Agent': 'EncounterHub', 'Accept': 'application/vnd.github+json'})
    return json.loads(_read_url(req, timeout=20, attempts=3, limit=2_000_000))


def remote_file(path, commit):
    # Fetch from the immutable commit directly. The Contents API can return
    # stale/encoded metadata or truncate large files; raw.githubusercontent.com
    # returns the exact bytes that the bundle manifest was generated from.
    path=urllib.parse.unquote(path)
    raw='https://raw.githubusercontent.com/'+REPOSITORY+'/'+commit+'/'+urllib.parse.quote(path,safe='/')
    req=urllib.request.Request(raw,headers={'User-Agent':'EncounterHub'})
    return _read_url(req, timeout=120, attempts=2)


def validate_manifest(manifest):
    if manifest.get('format') != 1 or manifest.get('files', {}).keys() != {'app_main.py'}:
        raise ValueError('Unsupported update manifest')
    if not isinstance(manifest.get('version'), str) or not manifest['version']:
        raise ValueError('Missing update version')
    digest = manifest['files']['app_main.py']
    if not isinstance(digest, str) or len(digest) != 64 or any(c not in '0123456789abcdef' for c in digest):
        raise ValueError('Invalid update hash')


def update(root=ROOT):
    # Pin both manifest and code to the same immutable commit.
    commit = api('git/ref/heads/main')['object']['sha']
    manifest_bytes = remote_file('update.json', commit)
    manifest = json.loads(manifest_bytes)
    validate_manifest(manifest)
    target = root / 'app_main.py'
    payload = remote_file('app_main.py', commit)
    # Compare with the actual file at the pinned commit, not a possibly stale
    # manifest hash. This keeps older launchers recoverable without redownloading.
    if target.exists() and hashlib.sha256(target.read_bytes()).digest() == hashlib.sha256(payload).digest():
        return 'Already up to date (' + manifest['version'] + ')'
    compile(payload, 'app_main.py', 'exec')
    temporary = root / 'app_main.py.download'
    temporary.write_bytes(payload)
    if target.exists():
        (root / 'app_main.py.backup').write_bytes(target.read_bytes())
    os.replace(temporary, target)
    return 'Updated to ' + manifest['version']


def elevate():
    if not ctypes.windll.shell32.IsUserAnAdmin():
        args = subprocess.list2cmdline(([] if getattr(sys,'frozen',False) else [str(ROOT/'hub.py')])+sys.argv[1:])
        result = ctypes.windll.shell32.ShellExecuteW(None, 'runas', sys.executable, args, str(ROOT), 1)
        if result <= 32:
            raise RuntimeError('Administrator launch was cancelled or failed')
        return True
    return False


def wait_for_exit(pid):
    kernel=ctypes.WinDLL('kernel32',use_last_error=True)
    kernel.OpenProcess.argtypes=[ctypes.c_uint32,ctypes.c_bool,ctypes.c_uint32];kernel.OpenProcess.restype=ctypes.c_void_p
    kernel.WaitForSingleObject.argtypes=[ctypes.c_void_p,ctypes.c_uint32];kernel.CloseHandle.argtypes=[ctypes.c_void_p]
    handle=kernel.OpenProcess(0x100000,False,pid)
    if handle:
        result=kernel.WaitForSingleObject(handle,30000);kernel.CloseHandle(handle)
        if result==0x102:raise RuntimeError('Previous hub has not finished restarting')


def install_desktop():
    import shutil
    import zipfile
    import io
    release=api('releases/latest')
    assets={a['name']:a for a in release['assets']}
    url=assets['EncounterHub-Windows.zip']['browser_download_url']
    hash_url=assets['EncounterHub-Windows.zip.sha256']['browser_download_url']
    def download(address):
        req=urllib.request.Request(address,headers={'User-Agent':'EncounterHub'})
        with urllib.request.urlopen(req,timeout=120,context=https_context()) as response:return response.read()
    payload=download(url);digest=download(hash_url).decode().split()[0]
    if hashlib.sha256(payload).hexdigest()!=digest:raise RuntimeError('Executable download hash mismatch')
    target=Path(os.environ['LOCALAPPDATA'])/'EncounterHub'/'Desktop'
    target.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(payload)) as archive:
        for item in archive.infolist():
            dest=(target/item.filename).resolve()
            if not dest.is_relative_to(target.resolve()):raise RuntimeError('Unsafe executable archive path')
        archive.extractall(target)
    executable=target/'EncounterHub'/'EncounterHub.exe'
    subprocess.Popen([str(executable),'--wait-pid',str(os.getpid())],cwd=str(executable.parent))


def main():
    if os.name != 'nt':
        raise SystemExit('Encounter Hub requires Windows.')
    if '--remote' in sys.argv:
        # The window for a hub on another PC: no bots run here, so no administrator rights and no single-hub lock.
        if getattr(sys, 'frozen', False):
            prefer_updated_modules()
        if str(ROOT) not in sys.path:sys.path.insert(0,str(ROOT))
        import importlib
        importlib.import_module('qt_app').run_remote();return
    if elevate():
        return
    if getattr(sys, 'frozen', False):
        prefer_updated_modules()
    if '--supervisor' in sys.argv:
        import importlib
        importlib.import_module('supervisor').serve();return
    if '--wait-pid' in sys.argv:
        wait_for_exit(int(sys.argv[sys.argv.index('--wait-pid')+1]))
    # One hub at a time prevents duplicate control/update sessions.
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.CreateMutexW.argtypes = [ctypes.c_void_p, ctypes.c_bool, ctypes.c_wchar_p]
    kernel.CreateMutexW.restype = ctypes.c_void_p
    mutex = kernel.CreateMutexW(None, False, 'Local\\EncounterHubPython')
    if not mutex or ctypes.get_last_error() == 183:
        ctypes.windll.user32.MessageBoxW(None, 'Encounter Hub is already open.', 'Encounter Hub', 0)
        return
    try:
        if str(ROOT) not in sys.path:sys.path.insert(0,str(ROOT))
        if not (ROOT/'app_main.py').exists():
            update()
        import app_main
        # New installs use explicit Check/Update Now, never install silently.
        if app_main.VERSION.startswith('1.'):
            update()
            import importlib
            importlib.reload(app_main)
        if not (ROOT/'qt_app.py').exists() or not (ROOT/'supervisor.py').exists():
            app_main.update_bundle()
        status='Ready - use Check for Updates to find a newer version'
        app_main.run(status)
    except Exception as exc:
        ctypes.windll.user32.MessageBoxW(None, str(exc), 'Encounter Hub error', 16)
    finally:
        kernel.CloseHandle.argtypes = [ctypes.c_void_p]
        kernel.CloseHandle(mutex)


if __name__ == '__main__':
    main()
