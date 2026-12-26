"""Encounter Hub GUI and original-bot button controller."""
import ctypes
from ctypes import wintypes as W
import json
import os
from pathlib import Path
import queue
import re
import subprocess
import sys
import threading
import time
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

VERSION = '2.16.2'


def command_action(command, buttons):
    """Choose an idempotent action from the original bot's button captions."""
    if command == 'Resume':
        if 'Pause' in buttons:
            return None, 'Already running', True
        return 'Resume', 'Waiting to resume', False
    active = {'Trade Mode': 'Stop Trade Mode', 'Open Lockboxes': 'Stop Opening'}
    if command in active and active[command] in buttons:
        return None, 'Already in ' + command, True
    if command == 'Force Pause':
        if 'Force pause now' in buttons:
            return 'Force pause now', 'Force pause requested', False
        return None, 'Force pause not available yet', False
    if command == 'Pause' and 'Force pause now' in buttons:
        return None, 'Waiting for current run to finish', False
    if 'Pause' in buttons:
        return 'Pause', 'Pausing after current run', False
    if 'Waiting for pause...' in buttons:
        return None, 'Waiting for current run to finish', False
    if command == 'Pause':
        for caption in ('Stop Opening', 'Stop Trade Mode'):
            if caption in buttons:
                return caption, 'Stopping active mode', False
        if 'Resume' in buttons:
            return None, 'Paused', True
        return None, 'Waiting for bot', False
    return command, 'Waiting for ' + command, False


def find_aut2exe():
    import shutil
    candidates=[]
    try:
        import winreg
        for hive,key in ((winreg.HKEY_LOCAL_MACHINE,r'SOFTWARE\AutoIt v3'),(winreg.HKEY_LOCAL_MACHINE,r'SOFTWARE\WOW6432Node\AutoIt v3'),(winreg.HKEY_CURRENT_USER,r'SOFTWARE\AutoIt v3')):
            try:
                with winreg.OpenKey(hive,key) as handle:
                    install,_=winreg.QueryValueEx(handle,'InstallDir')
                    candidates.append(Path(install)/'Aut2Exe'/'Aut2Exe.exe')
            except OSError:pass
    except ImportError:pass
    candidates.extend((Path(os.environ.get('ProgramFiles(x86)',r'C:\Program Files (x86)'))/'AutoIt3'/'Aut2Exe'/'Aut2Exe.exe',
                       Path(os.environ.get('ProgramFiles',r'C:\Program Files'))/'AutoIt3'/'Aut2Exe'/'Aut2Exe.exe'))
    for candidate in candidates:
        if candidate.is_file():return candidate
    found=shutil.which('Aut2Exe.exe') or shutil.which('Aut2Exe')
    return Path(found) if found else None


BOT_OUTDATED='bot-outdated.txt'  # left beside the bot when an update could not bring its program up to date

def refresh_bot(bot_root,digest,download):
    """Bring the bot program in line with the source just installed: rebuild it here, or else use the released one.
    Returns (program to start or None for the one used so far, what to tell the user)."""
    import hashlib
    exe=bot_root/'Encounter_ReBuilt.exe';staged=bot_root/'Encounter_ReBuilt.updated.exe';downloaded=bot_root/'Encounter_ReBuilt.downloaded.exe'
    built=bot_root/'Encounter_ReBuilt.building.exe';marker=bot_root/BOT_OUTDATED
    def released(path):return path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest()==digest
    def install(source):
        for target in (exe,staged):
            try:os.replace(source,target)
            except PermissionError:continue  # a running bot holds its program open
            downloaded.unlink(missing_ok=True);marker.unlink(missing_ok=True);return target
        raise OSError('running bots hold the bot program open')
    def waits(target):return '' if target==exe else ' It is used from the next bot start on, because a running bot still has the previous one open.'
    try:
        compiler=find_aut2exe();reason='AutoIt is not installed'
        if compiler:
            reason='it could not be rebuilt on this PC'
            try:
                result=subprocess.run([str(compiler),'/in',str(bot_root/'Encounter_ReBuilt.au3'),'/out',str(built)],cwd=str(bot_root),capture_output=True,text=True,timeout=180)
                if result.returncode==0 and built.is_file() and built.stat().st_size>100000:
                    target=install(built);return target,'AutoIt bot recompiled successfully.'+waits(target)
            except subprocess.TimeoutExpired:pass
        # Without AutoIt or the GwAu3 library there is nothing to build with. The release carries the program built from this source.
        if released(exe):
            downloaded.unlink(missing_ok=True);marker.unlink(missing_ok=True);return exe,'The bot program is the released one.'
        if not released(downloaded):  # an earlier update may have left an older one
            payload=download()
            if not payload.startswith(b'MZ') or len(payload)<100000:raise OSError('the downloaded bot program is damaged')
            downloaded.write_bytes(payload)
        target=install(downloaded);return target,'Installed the released bot program ('+reason+').'+waits(target)
    except Exception as exc:
        try:marker.write_text(str(exc),'utf-8')
        except OSError:pass
        return None,'WARNING: the bot program is still the OLD version ('+str(exc)+'). Check for Updates offers it again.'
    finally:
        try:built.unlink(missing_ok=True)
        except OSError:pass


def update_bundle(root=None, commit=None):
    """Install desktop and AutoIt updates, migrate legacy files, then rebuild the bot."""
    import hashlib, shutil
    from urllib.parse import quote
    from hub import api, remote_file
    frozen=getattr(sys,'frozen',False)
    app_root=Path(sys.executable).resolve().parent if frozen else Path(__file__).resolve().parent
    module_root=Path(getattr(sys,'_MEIPASS',app_root)) if frozen else app_root
    if root is not None: app_root=Path(root);module_root=app_root
    commit=commit or api('git/ref/heads/main')['object']['sha']
    manifest=json.loads(remote_file('desktop-bundle.json',commit))
    required={'app_main.py','hub.py','qt_app.py','qt_style.py','supervisor.py','supply_manager.py','update.json','bundle.json','bot/Encounter ReBuilt/Encounter_ReBuilt.au3','bot/Encounter ReBuilt/Encounter_ReBuilt.exe'}
    allowed=required|{'Launch Hub.vbs','Launch Hub.cmd','requirements.txt','desktop-bundle.json','taco.ico'}
    bot_files={
      'bot/Encounter ReBuilt/Encounter_ReBuilt.au3','bot/Encounter ReBuilt/Encounter_ReBuilt.exe',
      'bot/Encounter ReBuilt/Files/AddOns.au3','bot/Encounter ReBuilt/Files/GUI.au3',
      'bot/Encounter ReBuilt/Files/ItemFilter.au3','bot/Encounter ReBuilt/Files/Launch.au3',
      'bot/Encounter ReBuilt/Files/Pathing.au3','bot/Encounter ReBuilt/Files/Security.au3',
      'bot/Encounter ReBuilt/Files/SupplyManager.au3','bot/Encounter ReBuilt/Files/_Includes.au3','bot/Encounter ReBuilt/Files/FiberFarm.au3','bot/Encounter ReBuilt/Files/VaettirFarm.au3','bot/Encounter ReBuilt/Files/KournansFarm.au3',
      'bot/Encounter ReBuilt/Images/BannerGeneral.jpg','bot/Encounter ReBuilt/Images/BannerLootConfig.jpg',
      'bot/Encounter ReBuilt/Images/BannerTradeConfig.jpg','bot/Encounter ReBuilt/Images/Encounter.ico'}
    if manifest.get('format')!=1 or not required.issubset(manifest.get('files',{})) or not set(manifest.get('files',{})).issubset(allowed|bot_files):
        raise ValueError('Unsupported desktop update manifest')
    bot_root=app_root/'Encounter ReBuilt'
    payloads={};destinations={}
    for name,digest in manifest['files'].items():
        if not isinstance(digest,str) or not re.fullmatch('[0-9a-f]{64}',digest):raise ValueError('Invalid bundle hash: '+name)
        if name.startswith('bot/'):
            relative=Path(name[len('bot/Encounter ReBuilt/'):])
            if relative.is_absolute() or '..' in relative.parts:raise ValueError('Unsafe bot update path')
            source='Encounter ReBuilt - PUBLIC/'+name[len('bot/Encounter ReBuilt/'):]
            target=(bot_root/'Encounter_ReBuilt.downloaded.exe') if name.endswith('/Encounter_ReBuilt.exe') else bot_root/relative
        else:source=name;target=module_root/name
        destinations[name]=target
        # The commit SHA pins every download to one immutable repository snapshot.
        # Manifest hashes are advisory: stale manifests must never strand an otherwise
        # valid update. Compare installed files against the actual downloaded bytes.
        # refresh_bot() below rebuilds the bot of an existing install, or downloads the released EXE when it cannot.
        if name.endswith('/Encounter_ReBuilt.exe') and ((bot_root/'Encounter_ReBuilt.exe').is_file() or (app_root/'Encounter_ReBuilt.exe').is_file()):
            continue
        payload=remote_file(quote(source,safe='/'),commit)
        if name.endswith('.py'):compile(payload,name,'exec')
        if target.is_file() and hashlib.sha256(target.read_bytes()).digest()==hashlib.sha256(payload).digest():
            continue
        payloads[name]=payload

    bot_root.mkdir(parents=True,exist_ok=True)
    # Preserve user-specific characters.ini, grid.ini, and settings.ini.
    for folder_name in ('Config','Images'):
        old=app_root/folder_name;new=bot_root/folder_name
        if old.is_dir():
            new.mkdir(parents=True,exist_ok=True)
            for item in old.iterdir():
                if not (new/item.name).exists():shutil.move(str(item),str(new/item.name))
            try:old.rmdir()
            except OSError:pass

    previous={name:(target.read_bytes() if target.is_file() else None) for name,target in destinations.items() if name in payloads}
    installed=[]
    try:
        for name,payload in payloads.items():
            target=destinations[name];target.parent.mkdir(parents=True,exist_ok=True)
            if previous[name] is not None and not name.startswith('bot/'):(target.with_name(target.name+'.backup')).write_bytes(previous[name])
            temporary=target.with_name(target.name+'.download');temporary.write_bytes(payload);os.replace(temporary,target);installed.append(name)
        # A successful update means every downloaded file is now present byte-for-byte.
        # If verification fails, the exception path below restores the prior installation.
        for name,payload in payloads.items():
            target=destinations[name]
            if not target.is_file() or target.read_bytes()!=payload:
                raise IOError('Installed update verification failed: '+name)
    except Exception:
        for name in reversed(installed):
            target=destinations[name]
            if previous[name] is None:target.unlink(missing_ok=True)
            else:
                temporary=target.with_name(target.name+'.rollback');temporary.write_bytes(previous[name]);os.replace(temporary,target)
        raise

    if module_root!=app_root:
        legacy=('app_main.py','hub.py','qt_app.py','qt_style.py','supervisor.py','supply_manager.py','requirements.txt','update.json','bundle.json','desktop-bundle.json','taco.ico','Launch Hub.vbs','Launch Hub.cmd')
        for name in legacy:
            old=app_root/name
            if old.is_file():
                new=module_root/name
                if not new.exists():shutil.move(str(old),str(new))
                else:old.unlink()
        old_exe=app_root/'Encounter_ReBuilt.exe'
        if old_exe.is_file() and old_exe.resolve()!=(bot_root/'Encounter_ReBuilt.exe').resolve():
            if not (bot_root/'Encounter_ReBuilt.exe').exists():shutil.move(str(old_exe),str(bot_root/'Encounter_ReBuilt.exe'))
            else:old_exe.unlink()
        stale=bot_root/'EncounterHub-main'
        if stale.is_dir():shutil.rmtree(stale)

    bot_exe,compile_note=refresh_bot(bot_root,manifest['files']['bot/Encounter ReBuilt/Encounter_ReBuilt.exe'],
        lambda:remote_file(quote('Encounter ReBuilt - PUBLIC/Encounter_ReBuilt.exe',safe='/'),commit))

    settings_path=Path(os.environ.get('LOCALAPPDATA',str(Path.home())))/'EncounterHub'/'settings.json'
    if bot_exe and settings_path.is_file():
        try:
            settings=json.loads(settings_path.read_text('utf-8'))
            old_bot=Path(settings.get('bot_path','')).resolve() if settings.get('bot_path') else None
            if not old_bot or old_bot==(app_root/'Encounter_ReBuilt.exe').resolve() or old_bot==bot_exe.resolve() or (old_bot and old_bot.parent==bot_root.resolve()) or not old_bot.exists():
                settings['bot_path']=str(bot_exe)
                temporary=settings_path.with_suffix('.json.download');temporary.write_text(json.dumps(settings,indent=2),encoding='utf-8');os.replace(temporary,settings_path)
        except (OSError,ValueError):pass
    return 'Updated to '+manifest['version']+'. Files organized; '+compile_note


def advance_stop(session):
    """Close owned descendants only after the actual bot handle signals exit."""
    process=session['process']
    if process.poll() is None:
        return 'Waiting for bot executable to exit...',False
    if session['stop_phase']!='clients':
        process.shutdown()
        session['stop_phase']='clients'
    if process.members():
        return 'Bot exited; closing owned game clients...',False
    if session.get('auto_restart') and hasattr(process,'release'):process.release()
    elif not hasattr(process,'release'):process.close()
    session.update(stopping=False,phase='stopped',pending=None)
    return 'Stopped (bot and owned clients)',True


def minimize_started_bot(native,window,session):
    if session.get('minimize_on_start') and not session.get('minimized'):
        if native.u.ShowWindowAsync(window,6):session['minimized']=True


def recover_start(native,name,session,children,buttons,now=None):
    now=time.monotonic() if now is None else now
    if session.get('recovery_attempted'):
        return 'Needs attention; Start recovery did not confirm startup'
    # The bot is still working on its own start (it retries failed logins itself);
    # keep waiting instead of reporting a missing Start control.
    if 'Starting bot...' in buttons:
        session.pop('recovery_search',None)
        session['deadline']=now+60
        return 'Bot is still starting (retrying login if needed)'
    started=session.setdefault('recovery_search',now)
    if now-started>30:return 'Needs attention; no usable Start control found'
    start=buttons.get('Start')
    if not start:return 'Needs attention; waiting for Start control'
    # Never click a toggle labelled Pause/Resume or start the wrong character.
    selected=any(native.kind(c)=='ComboBox' and re.sub(r'^\s*\d+\s*-\s*','',native.text(c))==name for c in children)
    if not selected:return 'Needs attention; character selection does not match'
    if native.click(start):
        session.update(recovery_attempted=True,phase='recovering',deadline=now+120)
        return 'Recovery Start sent; checking for startup (up to 2 minutes)'
    return 'Needs attention; Start is disabled or unresponsive'


def storage_counter_control(native,children):
    for anchor in children:
        if native.kind(anchor)!='Static' or 'put in storage' not in native.text(anchor).lower():continue
        anchor_id=native.u.GetDlgCtrlID(anchor)
        rect=native.rect(anchor)
        candidates=[]
        for control in children:
            if control==anchor or native.kind(control)!='Static':continue
            value=native.text(control).strip().replace(',','')
            if not value.isdigit():continue
            # AutoIt creates the Count label immediately after its row caption.
            if anchor_id>0 and native.u.GetDlgCtrlID(control)==anchor_id+1:return control
            other=native.rect(control)
            if rect and other and other[0]>rect[0] and abs(other[1]-rect[1])<=3:
                candidates.append((other[0],control))
        if candidates:return min(candidates)[1]
    return None


def stat_counter_control(native,children,caption):
    """Find a hidden bot telemetry label's adjacent value control."""
    for anchor in children:
        if native.kind(anchor)=='Static' and native.text(anchor).strip().casefold()==caption.casefold():
            anchor_id=native.u.GetDlgCtrlID(anchor)
            for control in children:
                if control!=anchor and native.kind(control)=='Static' and native.u.GetDlgCtrlID(control)==anchor_id+1:return control
    return None


class JobProcess:
    """Launch suspended, assign a private Windows Job, then resume.

    Job membership is kernel-maintained, so unrelated clients and reused PIDs
    cannot become owned clients. KILL_ON_JOB_CLOSE applies to descendants too.
    """
    def __init__(self, exe, args=()):
        launch_args = list(args)
        k = self.k = ctypes.WinDLL('kernel32', use_last_error=True)
        class STARTUP(ctypes.Structure):
            _fields_=[('cb',W.DWORD),('reserved',W.LPWSTR),('desktop',W.LPWSTR),('title',W.LPWSTR),
                      ('x',W.DWORD),('y',W.DWORD),('xs',W.DWORD),('ys',W.DWORD),('xc',W.DWORD),('yc',W.DWORD),
                      ('fill',W.DWORD),('flags',W.DWORD),('show',W.WORD),('reserved2',W.WORD),
                      ('reservedptr',ctypes.c_void_p),('stdin',W.HANDLE),('stdout',W.HANDLE),('stderr',W.HANDLE)]
        class INFO(ctypes.Structure):
            _fields_=[('process',W.HANDLE),('thread',W.HANDLE),('pid',W.DWORD),('tid',W.DWORD)]
        class BASIC(ctypes.Structure):
            _fields_=[('process_time',ctypes.c_int64),('job_time',ctypes.c_int64),('flags',W.DWORD),
                      ('min_ws',ctypes.c_size_t),('max_ws',ctypes.c_size_t),('active',W.DWORD),
                      ('affinity',ctypes.c_size_t),('priority',W.DWORD),('scheduling',W.DWORD)]
        class IO(ctypes.Structure):
            _fields_=[(n,ctypes.c_uint64) for n in ('read_ops','write_ops','other_ops','read_bytes','write_bytes','other_bytes')]
        class LIMIT(ctypes.Structure):
            _fields_=[('basic',BASIC),('io',IO),('process_mem',ctypes.c_size_t),('job_mem',ctypes.c_size_t),
                      ('peak_process',ctypes.c_size_t),('peak_job',ctypes.c_size_t)]
        signatures={
            'CreateJobObjectW':([ctypes.c_void_p,W.LPCWSTR],W.HANDLE),
            'SetInformationJobObject':([W.HANDLE,ctypes.c_int,ctypes.c_void_p,W.DWORD],W.BOOL),
            'AssignProcessToJobObject':([W.HANDLE,W.HANDLE],W.BOOL),
            'CreateProcessW':([W.LPCWSTR,W.LPWSTR,ctypes.c_void_p,ctypes.c_void_p,W.BOOL,W.DWORD,ctypes.c_void_p,W.LPCWSTR,ctypes.POINTER(STARTUP),ctypes.POINTER(INFO)],W.BOOL),
            'ResumeThread':([W.HANDLE],W.DWORD),
            'CloseHandle':([W.HANDLE],W.BOOL),
            'TerminateProcess':([W.HANDLE,W.UINT],W.BOOL),
            'TerminateJobObject':([W.HANDLE,W.UINT],W.BOOL),
            'WaitForSingleObject':([W.HANDLE,W.DWORD],W.DWORD),
            'GetExitCodeProcess':([W.HANDLE,ctypes.POINTER(W.DWORD)],W.BOOL),
            'QueryInformationJobObject':([W.HANDLE,ctypes.c_int,ctypes.c_void_p,W.DWORD,ctypes.POINTER(W.DWORD)],W.BOOL),
            'OpenProcess':([W.DWORD,W.BOOL,W.DWORD],W.HANDLE),
            'QueryFullProcessImageNameW':([W.HANDLE,W.DWORD,W.LPWSTR,ctypes.POINTER(W.DWORD)],W.BOOL),
        }
        for name,(args,result) in signatures.items():
            f=getattr(k,name);f.argtypes=args;f.restype=result
        self.job=k.CreateJobObjectW(None,None);self.handle=None;self.pid=None
        if not self.job:raise ctypes.WinError(ctypes.get_last_error())
        limit=LIMIT();limit.basic.flags=0x2000  # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
        if not k.SetInformationJobObject(self.job,9,ctypes.byref(limit),ctypes.sizeof(limit)):
            error=ctypes.WinError(ctypes.get_last_error());k.CloseHandle(self.job);self.job=None;raise error
        startup=STARTUP();startup.cb=ctypes.sizeof(startup);info=INFO()
        command=ctypes.create_unicode_buffer(subprocess.list2cmdline([str(exe), *launch_args]))
        if not k.CreateProcessW(str(exe),command,None,None,False,0x4,None,str(exe.parent),ctypes.byref(startup),ctypes.byref(info)):
            error=ctypes.WinError(ctypes.get_last_error());k.CloseHandle(self.job);self.job=None;raise error
        self.handle=info.process;self.pid=info.pid
        try:
            if not k.AssignProcessToJobObject(self.job,self.handle):raise ctypes.WinError(ctypes.get_last_error())
            if k.ResumeThread(info.thread)==0xFFFFFFFF:raise ctypes.WinError(ctypes.get_last_error())
        except Exception:
            k.TerminateProcess(self.handle,1);self.close();raise
        finally:k.CloseHandle(info.thread)

    def poll(self):
        if not self.handle:return 0
        if self.k.WaitForSingleObject(self.handle,0)==0x102:return None
        code=W.DWORD();self.k.GetExitCodeProcess(self.handle,ctypes.byref(code));return code.value

    def terminate(self):
        # Stop only the bot. The owned job remains tracked until hub exit.
        if self.handle and self.poll() is None:
            if not self.k.TerminateProcess(self.handle,1):raise ctypes.WinError(ctypes.get_last_error())

    def members(self):
        if not self.job:return []
        # JOBOBJECT_BASIC_PROCESS_ID_LIST has two DWORDs followed by ULONG_PTRs.
        count=64
        while count<=65536:
            buffer=ctypes.create_string_buffer(8+ctypes.sizeof(ctypes.c_size_t)*count)
            if self.k.QueryInformationJobObject(self.job,3,buffer,len(buffer),None):
                size=W.DWORD.from_buffer(buffer,4).value
                array=(ctypes.c_size_t*size).from_buffer(buffer,8)
                return list(array)
            if ctypes.get_last_error()!=234:raise ctypes.WinError(ctypes.get_last_error())
            count*=2
        raise RuntimeError('Too many owned processes')

    def games(self):
        games=[]
        for pid in self.members():
            if pid==self.pid:continue
            handle=self.k.OpenProcess(0x1000,False,pid)
            if not handle:continue
            try:
                buffer=ctypes.create_unicode_buffer(32768);size=W.DWORD(len(buffer))
                if self.k.QueryFullProcessImageNameW(handle,0,buffer,ctypes.byref(size)):
                    if Path(buffer.value).name.lower()=='gw.exe':games.append(pid)
            finally:self.k.CloseHandle(handle)
        return games

    def shutdown(self):
        if self.job and not self.k.TerminateJobObject(self.job,1):raise ctypes.WinError(ctypes.get_last_error())

    def close(self):
        if self.job:self.k.CloseHandle(self.job);self.job=None
        if self.handle:self.k.CloseHandle(self.handle);self.handle=None


class Native:
    def __init__(self):
        self.u = ctypes.WinDLL('user32', use_last_error=True)
        self.callback = ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
        signatures = {
            'EnumWindows': ([self.callback, W.LPARAM], W.BOOL),
            'EnumChildWindows': ([W.HWND, self.callback, W.LPARAM], W.BOOL),
            'GetWindowThreadProcessId': ([W.HWND, ctypes.POINTER(W.DWORD)], W.DWORD),
            'IsWindow': ([W.HWND], W.BOOL),
            'GetWindowTextW': ([W.HWND, W.LPWSTR, ctypes.c_int], ctypes.c_int),
            'GetWindowRect': ([W.HWND, ctypes.POINTER(W.RECT)], W.BOOL),
            'GetDlgCtrlID': ([W.HWND], ctypes.c_int),
            'GetClassNameW': ([W.HWND, W.LPWSTR, ctypes.c_int], ctypes.c_int),
            'SendMessageTimeoutW': ([W.HWND, W.UINT, W.WPARAM, W.LPARAM, W.UINT, W.UINT, ctypes.POINTER(ctypes.c_size_t)], W.LPARAM),
            'PostMessageW': ([W.HWND, W.UINT, W.WPARAM, W.LPARAM], W.BOOL),
            'IsWindowEnabled': ([W.HWND], W.BOOL),
            'ShowWindow': ([W.HWND, ctypes.c_int], W.BOOL),
            'ShowWindowAsync': ([W.HWND, ctypes.c_int], W.BOOL),
            'SetForegroundWindow': ([W.HWND], W.BOOL),
        }
        for name, (args, result) in signatures.items():
            f = getattr(self.u, name); f.argtypes = args; f.restype = result

    def text(self, handle, message=0xD, index=None):
        buffer = ctypes.create_unicode_buffer(1024)
        result = ctypes.c_size_t()
        ok = self.u.SendMessageTimeoutW(handle, message, len(buffer) if index is None else index,
                                       ctypes.addressof(buffer), 2, 100, ctypes.byref(result))
        return buffer.value if ok and result.value != ctypes.c_size_t(-1).value else ''

    def rect(self,handle):
        rect=W.RECT()
        if not self.u.GetWindowRect(handle,ctypes.byref(rect)):return None
        return (rect.left,rect.top,rect.right,rect.bottom)

    def checked(self, handle):
        result=ctypes.c_size_t()
        ok=self.u.SendMessageTimeoutW(handle,0xF0,0,0,2,30,ctypes.byref(result))
        return bool(result.value==1) if ok else None

    def kind(self, handle):
        buffer = ctypes.create_unicode_buffer(256)
        self.u.GetClassNameW(handle, buffer, 256)
        return buffer.value

    def children(self, handle):
        result = []
        callback = self.callback(lambda h, _: result.append(h) or True)
        self.u.EnumChildWindows(handle, callback, 0)
        return result

    def title(self, handle):
        buffer=ctypes.create_unicode_buffer(1024)
        self.u.GetWindowTextW(handle,buffer,len(buffer))
        return buffer.value

    def window(self, pid):
        result = []
        def visit(handle, _):
            process = W.DWORD()
            self.u.GetWindowThreadProcessId(handle, ctypes.byref(process))
            if process.value == pid and self.title(handle).startswith('Encounter Re:Built'):
                result.append(handle)
                return False
            return True
        callback = self.callback(visit)
        self.u.EnumWindows(callback, 0)
        return result[0] if result else None

    def click(self, handle):
        return bool(handle and self.u.IsWindowEnabled(handle) and self.u.PostMessageW(handle, 0xF5, 0, 0))


class Hub:
    def __init__(self, root, update_status):
        self.root = root; self.native = Native(); self.sessions = {}; self.retired=[]; self.checked = set()
        self.data = Path(os.environ.get('LOCALAPPDATA', str(Path.home()))) / 'EncounterHub'
        self.data.mkdir(parents=True, exist_ok=True)
        self.settings_path = self.data / 'settings.json'
        try:
            self.settings = json.loads(self.settings_path.read_text('utf-8'))
        except (OSError, ValueError):
            self.settings = {}
        self.checked = set(self.settings.get('selected', []))
        self.exe = Path(self.settings.get('bot_path', str(Path(__file__).parent / 'Encounter_ReBuilt.exe')))
        self.root.title('Encounter Hub ' + VERSION); self.root.geometry('1400x600')
        self.root.minsize(850, 480); self.closing=False
        self.path_label = ttk.Label(root, text=str(self.exe)); self.path_label.pack(anchor='w', padx=12, pady=8)
        top = ttk.Frame(root); top.pack(fill='x', padx=12)
        ttk.Button(top, text='Choose Bot...', command=self.choose).pack(side='left')
        ttk.Button(top, text='Select All', command=lambda: self.select_all(True)).pack(side='left', padx=5)
        ttk.Button(top, text='Clear Selection', command=lambda: self.select_all(False)).pack(side='left')
        ttk.Label(root, text='Click the checkbox column to select characters.').pack(anchor='w', padx=12, pady=6)
        ttk.Style(root).configure('Treeview',rowheight=30)
        self.row_widgets={}
        columns=('check','character','status','command','render','ontop','pause','resume','stop','launch','pid','games')
        visible=columns[:-2]
        self.tree = ttk.Treeview(root,columns=columns,displaycolumns=visible,show='headings',selectmode='none')
        specs=[('check','Select',55),('character','Character',205),('status','Bot Status',215),('command','Command',235),
               ('render','Disable Rendering',130),('ontop','Always on Top',110),('pause','Pause',75),('resume','Resume',75),('stop','Stop',75),('launch','Launch',75)]
        for key,caption,width in specs:
            self.tree.heading(key,text=caption);self.tree.column(key,width=width,minwidth=width,stretch=key in ('character','status','command'))
        self.tree.pack(fill='both',expand=True,padx=12)
        self.tree.bind('<Button-1>',self.toggle)
        self.tree.bind('<Configure>',lambda event:self.root.after_idle(self.layout_rows))
        scroll=ttk.Scrollbar(root,orient='horizontal',command=lambda *args:self.scroll_rows(*args))
        self.tree.configure(xscrollcommand=scroll.set);scroll.pack(fill='x',padx=12)
        self.tree.bind('<MouseWheel>',lambda event:self.root.after_idle(self.layout_rows),add='+')
        actions = ttk.Frame(root); actions.pack(fill='x', padx=12, pady=10)
        for caption, action in [('Launch Selected',self.launch),('Show Selected',self.show),('Stop Selected Bots',self.stop)]:
            ttk.Button(actions, text=caption, command=action).pack(side='left', padx=3)
        modes = ttk.Frame(root); modes.pack(fill='x', padx=12)
        for command in ('Pause','Resume','Trade Mode','Open Lockboxes'):
            ttk.Button(modes,text=command+' Selected',command=lambda c=command:self.command(c)).pack(side='left',padx=3)
        ttk.Button(modes,text='Check for Updates',command=self.check_update).pack(side='right')
        self.notice = tk.StringVar(value=update_status)
        ttk.Label(root,textvariable=self.notice,wraplength=950).pack(fill='x',padx=12,pady=10)
        self.events = queue.Queue(); self.busy_update=False
        self.monitor_events=queue.Queue();self.requests=queue.Queue();self.monitor_stop=threading.Event()
        self.root.protocol('WM_DELETE_WINDOW',self.close)
        if not self.exe.is_file(): self.choose()
        else: self.load_names()
        self.monitor_worker=threading.Thread(target=self.monitor,daemon=True)
        self.monitor_worker.start()
        self.root.after(100,self.tick)
        import hub
        if not getattr(hub,'HUB_BUNDLE_SUPPORT',False): self.root.after(1000,self.check_update)

    def save(self):
        self.settings.update(bot_path=str(self.exe),selected=sorted(self.checked))
        self.settings_path.parent.mkdir(parents=True,exist_ok=True)
        temp=self.settings_path.with_suffix('.tmp'); temp.write_text(json.dumps(self.settings,indent=2),'utf-8'); os.replace(temp,self.settings_path)

    def choose(self):
        if any(s['process'].members() for s in self.sessions.values()):
            messagebox.showinfo('Bot folder','Stop this hub’s bot instances before changing the bot folder.'); return
        path=filedialog.askopenfilename(title='Select Encounter_ReBuilt.exe',filetypes=[('Encounter bot','Encounter_ReBuilt.exe')])
        if path: self.exe=Path(path); self.path_label.config(text=path); self.retired.extend(s['process'] for s in self.sessions.values()); self.sessions.clear(); self.load_names(); self.save()

    def load_names(self):
        ini=self.exe.parent/'Config'/'characters.ini'
        try:
            raw=ini.read_bytes()
            text=raw.decode('utf-16') if raw.startswith((b'\xff\xfe',b'\xfe\xff')) else raw.decode('utf-8-sig',errors='replace')
            names=sorted(set(re.findall(r'^\s*\[([^\]\r\n]+)\]\s*$',text,re.M)))
        except OSError as exc: messagebox.showerror('Character configuration',str(exc)); return
        for widgets in self.row_widgets.values():
            for widget in widgets['widgets'].values():widget.destroy()
        self.row_widgets.clear()
        self.tree.delete(*self.tree.get_children())
        for name in names: self.tree.insert('', 'end', iid=name, values=('☑' if name in self.checked else '☐',name,'Ready','','','','','','','','',''))
        for name in names:self.make_row_controls(name)
        self.root.after_idle(self.layout_rows)

    def make_row_controls(self,name):
        variables={key:tk.BooleanVar(value=False) for key in ('render','ontop')}
        widgets={}
        for key in variables:
            widgets[key]=ttk.Checkbutton(self.tree,variable=variables[key],command=lambda k=key,n=name:self.option(n,k))
            widgets[key].configure(state='disabled')
        for key in ('pause','resume','stop','launch'):
            callback=(lambda n=name:self.launch([n])) if key=='launch' else ((lambda n=name:self.stop([n])) if key=='stop' else (lambda n=name,c=key.title():self.command(c,[n])))
            widgets[key]=ttk.Button(self.tree,text=key.title(),command=callback)
        self.row_widgets[name]={'variables':variables,'widgets':widgets}

    def layout_rows(self):
        if self.closing:return
        for name,row in self.row_widgets.items():
            for column,widget in row['widgets'].items():
                box=self.tree.bbox(name,column)
                if box:
                    x,y,width,height=box;widget.place(x=x+2,y=y+1,width=width-4,height=height-2)
                else:widget.place_forget()

    def scroll_rows(self,*args):
        self.tree.xview(*args);self.layout_rows()

    def option(self,name,key):
        s=self.sessions.get(name)
        if not s or s['stopping'] or s['process'].poll() is not None:return
        desired=self.row_widgets[name]['variables'][key].get()
        self.row_widgets[name]['widgets'][key].configure(state='disabled')
        self.requests.put(('option',name,s,(key,desired)))

    def toggle(self,event):
        name=self.tree.identify_row(event.y)
        if name and self.tree.identify_column(event.x)=='#1':
            if name in self.checked:self.checked.remove(name)
            else:self.checked.add(name)
            self.tree.set(name,'check','☑' if name in self.checked else '☐'); self.save()

    def select_all(self,on):
        self.checked=set(self.tree.get_children()) if on else set()
        for name in self.tree.get_children():self.tree.set(name,'check','☑' if on else '☐')
        self.save()

    def selected(self):return [n for n in self.tree.get_children() if n in self.checked]

    def launch(self,names=None):
        for name in self.selected() if names is None else names:
            if name in self.sessions and (self.sessions[name]['stopping'] or self.sessions[name]['process'].poll() is None):continue
            try:
                old=self.sessions.get(name)
                if old:
                    if old['process'].members():
                        self.tree.set(name,'command','Owned clients still open; close hub before relaunch');continue
                    self.retired.append(old['process'])
                p=JobProcess(self.exe)
                self.sessions[name]=dict(process=p,phase='select',deadline=time.monotonic()+90,pending=None,command_deadline=0,sent_at=0,pending_sent=False,window=None,controls=None,next_games=0,stopping=False,stop_phase=None,options={},option_requests={},next_options=0)
                self.tree.set(name,'status','Opening bot...');self.tree.set(name,'pid',p.pid);self.tree.set(name,'command','');self.tree.set(name,'games','')
            except OSError as exc:self.tree.set(name,'status',str(exc))

    def auto_restart_session(self,name,s):
        process=JobProcess(self.exe)
        s.update(process=process,phase='select',deadline=time.monotonic()+90,pending=None,command_deadline=0,sent_at=0,pending_sent=False,window=None,controls=None,next_games=0,stopping=False,stop_phase=None,options={},option_requests={},next_options=0,recovery_attempted=False,recovery_search=None,auto_restart=False,auto_restart_at=None,minimize_on_start=True,minimized=False)

    def show(self):
        for name in self.selected():
            s=self.sessions.get(name)
            if s and s['process'].poll() is None:
                h=s.get('window') or self.native.window(s['process'].pid)
                if h:self.native.u.ShowWindow(h,9);self.native.u.SetForegroundWindow(h)

    def stop(self,names=None):
        if not messagebox.askyesno('Stop bots and clients','Stop selected bots, then close only their owned Guild Wars clients?'):return
        for name in self.selected() if names is None else names:
            s=self.sessions.get(name)
            if not s:continue
            s['stopping']=True
            self.requests.put(('stop',name,s,None))
            self.tree.set(name,'status','Stopping bot first...')

    def command(self,command,names=None):
        for name in self.selected() if names is None else names:
            s=self.sessions.get(name)
            if not s or s['process'].poll() is not None:self.tree.set(name,'command','No running bot in this hub');continue
            if s['stopping']:self.tree.set(name,'command','Stop in progress');continue
            if s['phase']!='done':self.tree.set(name,'command','Wait for startup to finish');continue
            self.requests.put(('command',name,s,command))
            self.tree.set(name,'command',command+' queued')

    def report(self,name,column,value):
        # Worker threads never touch Tk widgets.
        self.monitor_events.put((name,column,value))

    def monitor(self):
        while not self.monitor_stop.is_set():
            try:
                while True:
                    action,name,s,command=self.requests.get_nowait()
                    if self.sessions.get(name) is not s:continue
                    if action=='stop':
                        # A stop also cancels a pending automatic relaunch.
                        s.update(pending=None,stopping=True,stop_phase='bot',auto_restart=False,auto_restart_at=None)
                        try:s['process'].terminate()
                        except OSError as exc:self.report(name,'command','Stop failed: '+str(exc))
                    elif action=='restart' and not s['stopping']:
                        # Inventory jobs: stop bot and clients now, then relaunch the same character (it finds its job file).
                        # A bot that has just come up may take the file by itself: then it is at work already and stays.
                        aside=command.with_suffix('.wait') if command else None
                        if aside:
                            try:os.replace(command,aside)
                            except FileNotFoundError:continue
                            except OSError:aside=None
                        s.update(auto_restart=True,stopping=True,stop_phase='bot',pending=None)
                        try:s['process'].terminate()
                        except OSError as exc:s.update(auto_restart=False,stopping=False,stop_phase=None);self.report(name,'command','Stop failed: '+str(exc))
                        finally:
                            try:aside and os.replace(aside,command)
                            except OSError as exc:self.report(name,'command','Job file: '+str(exc))
                    elif action=='option' and not s['stopping']:
                        key,desired=command;s.setdefault('option_sent',set()).discard(key);s['option_requests'][key]=(desired,time.monotonic()+10)
                        s['next_options']=0
                    elif not s['stopping']:
                        s.update(pending=command,command_deadline=time.monotonic()+1800,sent_at=0,pending_sent=False)
            except queue.Empty:pass
            for name,s in list(self.sessions.items()):
                if self.monitor_stop.is_set():break
                try:self.step(name,s)
                except Exception as exc:self.report(name,'status','Needs attention: '+str(exc))
            self.monitor_stop.wait(.5)

    def sync_options(self,name,s):
        if time.monotonic()<s.get('next_options',0):return
        s['next_options']=time.monotonic()+1
        for key,handle in s.get('options',{}).items():
            actual=self.native.checked(handle)
            enabled=bool(self.native.u.IsWindowEnabled(handle))
            request=s.get('option_requests',{}).get(key)
            if request:
                desired,deadline=request
                if actual is not None and actual==desired:
                    del s['option_requests'][key]
                elif time.monotonic()>deadline or not enabled:
                    del s['option_requests'][key];self.report(name,'command',('Disable Rendering' if key=='render' else 'Always on Top')+' unavailable or timed out')
                elif actual is not None and key not in s.get('option_sent',set()) and self.native.click(handle):
                    # Post one normal click so the bot's AutoIt handler applies effects.
                    s['option_requests'][key]=(desired,deadline)
                    s['next_options']=time.monotonic()+1
                    # Do not click again until a new user request.
                    s.setdefault('option_sent',set()).add(key)
            if actual is not None:self.report(name,key,'1' if actual else '0')
            self.report(name,'_'+key+'_enabled',enabled and actual is not None and key not in s.get('option_requests',{}))

    def sync_storage(self,name,s):
        if time.monotonic()<s.get('next_storage',0):return
        s['next_storage']=time.monotonic()+2
        window=s.get('window')
        if not window or not self.native.u.IsWindow(window):
            window=self.native.window(s['process'].pid)
        if not window:return
        control=s.get('storage_control')
        if not control or not self.native.u.IsWindow(control):
            control=storage_counter_control(self.native,self.native.children(window))
            s['storage_control']=control
        if control:
            value=self.native.text(control).strip().replace(',','')
            if value.isdigit():self.report(name,'storage',str(int(value)))

    def sync_supply_counts(self,name,s):
        if time.monotonic()<s.get('next_supply_counts',0):return
        s['next_supply_counts']=time.monotonic()+2
        window=s.get('window')
        if not window or not self.native.u.IsWindow(window):return
        children=self.native.children(window)
        if not isinstance(children,(list,tuple)):return
        for key,caption in (('res_scrolls','Res Scrolls'),('cons','Cons')):
            control=s.get(key+'_control')
            if not control or not self.native.u.IsWindow(control):control=stat_counter_control(self.native,children,caption);s[key+'_control']=control
            if control:
                value=self.native.text(control).strip().replace(',','')
                if re.fullmatch(r'\d+',value):self.report(name,key,str(int(value)))

    def step(self,name,s):
        # Rows may be accounts; the bot window and its character list use the session's character.
        character=s.get('character',name)
        now=time.monotonic()
        if s.get('auto_restart_at') is not None:
            if now<s['auto_restart_at']:
                self.report(name,'status','Stopped; automatic relaunch in '+str(max(1,int(s['auto_restart_at']-now+0.999)))+' seconds');return
            try:self.auto_restart_session(name,s);self.report(name,'status','Restarting bot after Needs Review')
            except Exception as exc:s['auto_restart_at']=now+15;self.report(name,'status','Automatic relaunch failed; retrying in 15 seconds: '+str(exc))
            return
        if s['stopping']:
            for key in ('render','ontop'):self.report(name,'_'+key+'_enabled',False)
            status,finished=advance_stop(s);self.report(name,'status',status)
            if finished:
                self.report(name,'games','—')
                if s.pop('auto_restart',False):
                    s['stopping']=False;s['stop_phase']=None;s['auto_restart_at']=time.monotonic()+15
                    self.report(name,'status','Bot and owned clients stopped; waiting 15 seconds before relaunch')
                else:self.report(name,'command','Bot and owned clients stopped')
            return
        if time.monotonic()>=s['next_games']:
            self.report(name,'games',', '.join(map(str,s['process'].games())) or '—')
            s['next_games']=time.monotonic()+2
        if s['process'].poll() is not None:
            for key in ('render','ontop'):
                self.report(name,key,'0');self.report(name,'_'+key+'_enabled',False)
            self.report(name,'status','Exited')
            if s['pending']:self.report(name,'command','Bot exited; command cancelled');s['pending']=None
            elif s.get('shown_state'):self.report(name,'command','')
            s['shown_state']=None
            return
        self.sync_storage(name,s)
        self.sync_supply_counts(name,s)
        sync_activity=getattr(self,'sync_activity',None)
        if sync_activity:sync_activity(name,s)
        # A running bot with no command needs only a cheap process liveness check.
        if s['phase']=='done':self.sync_options(name,s)
        if s['phase']=='done' and not s['pending']:return
        h=s.get('window')
        if not h or not self.native.u.IsWindow(h):
            h=self.native.window(s['process'].pid);s['window']=h;s['controls']=None
        if not h:
            if time.monotonic()>s['deadline']:self.report(name,'status','No bot window; inspect manually')
            return
        # The bot titles its window before adding the character list and Start button, so a list read
        # while it is still opening can be incomplete: read it again on every pass until the bot started.
        if s['controls'] is None or s['phase']!='done':
            all_children=self.native.children(h)
            # Cache only the three command buttons and combo boxes.
            captions={'Start','Starting bot...','Pause','Resume','Waiting for pause...','Force pause now',
                      'Waiting to resume...','Waiting for restart...','Open Lockboxes',
                      'Stop Opening','Trade Mode','Stop Trade Mode'}
            s['options']={}
            for c in all_children:
                if self.native.kind(c)=='Button':
                    caption=self.native.text(c)
                    if caption=='Disable Rendering':s['options']['render']=c
                    elif caption=='Always On Top':s['options']['ontop']=c
            s['controls']=[c for c in all_children if self.native.kind(c)=='ComboBox' or
                           (self.native.kind(c)=='Button' and self.native.text(c) in captions)]
        children=s['controls']
        buttons={self.native.text(c):c for c in children if self.native.kind(c)=='Button'}
        if self.native.title(h)=='Encounter Re:Built - '+character and 'Start' not in buttons:
            recovered=s.get('recovery_attempted',False)
            s['phase']='done';self.report(name,'status','Recovered (Start confirmed)' if recovered else 'Started (window confirmed)');minimize_started_bot(self.native,h,s);self.sync_options(name,s)
        if s['phase']!='done':
            if time.monotonic()>s['deadline']:
                status=recover_start(self.native,character,s,children,buttons);self.report(name,'status',status)
                if status.startswith('Needs attention'):
                    s.update(auto_restart=True,stopping=True,stop_phase='bot',pending=None)
                    try:s['process'].terminate()
                    except OSError as exc:s.update(auto_restart=False,stopping=False,stop_phase=None);self.report(name,'status','Needs Review; automatic stop failed: '+str(exc))
                    else:self.report(name,'status','Needs Review; stopping bot and owned game clients before retry')
                return
            if s['phase']=='select':
                for c in children:
                    if self.native.kind(c)!='ComboBox':continue
                    for i in range(1000):
                        text=self.native.text(c,0x148,i)
                        if not text:break
                        if re.sub(r'^\s*\d+\s*-\s*','',text)==character:
                            if self.native.u.PostMessageW(c,0x14E,i,0):s['phase']='start'
                            return
            elif s['phase']=='start':
                selected=any(self.native.kind(c)=='ComboBox' and re.sub(r'^\s*\d+\s*-\s*','',self.native.text(c))==character for c in children)
                if selected and self.native.click(buttons.get('Start')):
                    s.update(phase='wait',deadline=time.monotonic()+600);self.report(name,'status','Start requested; waiting for game')
            return
        command=s['pending'];s['shown_state']=None  # what the command column says next is checked against the bot again
        if not command:
            self.report(name,'command','Paused' if 'Resume' in buttons else 'Running' if 'Pause' in buttons else '')
            return
        if time.monotonic()>s['command_deadline']:self.report(name,'command','Command timed out');s['pending']=None;return
        if command=='Force Pause' and s.get('pending_sent'):
            if 'Resume' in buttons:
                self.report(name,'command','Paused');s['pending']=None;s['pending_sent']=False
            else:self.report(name,'command','Force pause in progress')
            return
        if time.monotonic()-s['sent_at']<2:return
        target,status,done=command_action(command,buttons)
        self.report(name,'command',status)
        if done:s['pending']=None;return
        if target and target in buttons:
            if self.native.click(buttons[target]):
                s['sent_at']=time.monotonic();self.report(name,'command',target+' sent')
                if target=='Force pause now':s['pending_sent']=True
                if target not in ('Pause','Force pause now'):s['pending']=None
            elif target not in ('Pause','Force pause now'):self.report(name,'command',target+' unavailable in bot');s['pending']=None

    def tick(self):
        if self.closing:return
        try:
            while True:
                name,column,value=self.monitor_events.get_nowait()
                if not self.tree.exists(name):continue
                row=self.row_widgets.get(name)
                if column in ('render','ontop') and row:
                    row['variables'][column].set(value=='1')
                elif column in ('_render_enabled','_ontop_enabled') and row:
                    key=column[1:-8];row['widgets'][key].configure(state='normal' if value else 'disabled')
                elif self.tree.set(name,column)!=str(value):self.tree.set(name,column,value)
        except queue.Empty:pass
        try:
            while True:self.notice.set(self.events.get_nowait());self.busy_update=False
        except queue.Empty:pass
        self.layout_rows()
        self.root.after(100,self.tick)

    def check_update(self):
        if self.busy_update:return
        self.busy_update=True;self.notice.set('Checking GitHub for updates...')
        def worker():
            try:
                result=update_bundle()
                self.events.put(result+'. Close and reopen the hub to load it. Closing stops owned bots and game clients.')
            except Exception as exc:self.events.put('Update unavailable: '+str(exc))
        self.update_worker=threading.Thread(target=worker,daemon=False)
        self.update_worker.start()

    def close(self):
        if self.closing:return
        self.closing=True
        self.monitor_stop.set()
        def disable(widget):
            for child in widget.winfo_children():
                if isinstance(child,ttk.Button):child.config(state='disabled')
                disable(child)
        disable(self.root)
        try:self.save()
        except OSError as exc:messagebox.showwarning('Save settings',str(exc))
        # Terminate private jobs first; never search/kill by process name or PID.
        errors=[]
        for name,s in self.sessions.items():
            s['pending']=None
            try:s['process'].shutdown()
            except OSError as exc:errors.append(name+': '+str(exc))
        # Poll until the kernel reports every owned process has exited.
        self.notice.set('Closing owned bots and Guild Wars clients...')
        deadline=time.monotonic()+10
        def finish():
            if self.monitor_worker.is_alive():
                self.root.after(100,finish);return
            if getattr(self,'update_worker',None) and self.update_worker.is_alive():
                self.notice.set('Finishing update and closing owned clients...')
                self.root.after(100,finish);return
            alive=[]
            for name,s in self.sessions.items():
                try:
                    if s['process'].members():alive.append(name)
                except OSError as exc:errors.append(str(exc))
            if alive and time.monotonic()<deadline:
                self.root.after(100,finish);return
            if alive or errors:
                # Closing the last private job handle also enforces kill-on-close.
                messagebox.showwarning('Shutdown','Owned processes still shutting down or reported errors: '+', '.join(alive+errors))
            for s in self.sessions.values():s['process'].close()
            for process in self.retired:process.close()
            self.root.destroy()
        finish()


def run(update_status):
    # Existing source installations migrate themselves to the packaged desktop.
    try:
        import PySide6
    except ImportError:
        from hub import install_desktop
        install_desktop()
        return
    try:
        from qt_app import run as run_qt
    except ImportError:
        update_bundle()
        from qt_app import run as run_qt
    run_qt(update_status)
