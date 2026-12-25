import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch, MagicMock
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import hub
from app_main import command_action

class Commands(unittest.TestCase):
    def test_pause_never_resumes(self):
        self.assertEqual(command_action('Pause',{'Resume':1}),(None,'Paused',True))
    def test_pause_escalates_to_force_pause(self):
        self.assertIsNone(command_action('Pause',{'Force pause now':1})[0])
        self.assertEqual(command_action('Force Pause',{'Force pause now':1})[0],'Force pause now')
        self.assertIsNone(command_action('Force Pause',{'Pause':1})[0])

    def test_trade_waits_for_pause(self):
        self.assertEqual(command_action('Trade Mode',{'Pause':1})[0],'Pause')
        self.assertIsNone(command_action('Trade Mode',{'Waiting for pause...':1})[0])
        self.assertEqual(command_action('Trade Mode',{'Resume':1,'Trade Mode':2})[0],'Trade Mode')
    def test_active_mode_is_idempotent(self):
        for command,caption in [('Trade Mode','Stop Trade Mode'),('Open Lockboxes','Stop Opening')]:
            self.assertTrue(command_action(command,{caption:1})[2])
            self.assertEqual(command_action('Pause',{caption:1})[0],caption)
    def test_resume_never_pauses(self):
        self.assertTrue(command_action('Resume',{'Pause':1})[2])
        self.assertEqual(command_action('Resume',{'Resume':1})[0],'Resume')

class Updates(unittest.TestCase):
    def test_api_uses_verified_certifi_ca_bundle(self):
        import ssl
        from unittest.mock import Mock
        response=MagicMock();response.__enter__.return_value=response;response.read.return_value=b'{}'
        with patch.object(hub.urllib.request,'urlopen',return_value=response) as urlopen:
            self.assertEqual(hub.api('rate_limit'),{})
        context=urlopen.call_args.kwargs['context']
        self.assertEqual(context.verify_mode,ssl.CERT_REQUIRED)
        self.assertTrue(context.check_hostname)
        self.assertGreater(context.cert_store_stats()['x509_ca'],0)
    def test_api_retries_transient_read_timeout(self):
        response=MagicMock();response.__enter__.return_value=response;response.read.return_value=b'{}'
        with patch.object(hub.urllib.request,'urlopen',side_effect=[TimeoutError('read timed out'),response]) as urlopen, patch.object(hub.time,'sleep'):
            self.assertEqual(hub.api('rate_limit'),{})
        self.assertEqual(urlopen.call_count,2)
        self.assertEqual(urlopen.call_args.kwargs['timeout'],20)
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.root=Path(self.temp.name)
        self.addCleanup(self.temp.cleanup)
        self.old=b'VERSION="old"\n';self.new=b'VERSION="new"\n'
        (self.root/'app_main.py').write_bytes(self.old)
        self.manifest={'format':1,'version':'new','files':{'app_main.py':hashlib.sha256(self.new).hexdigest()}}
    def run_update(self,payload=None):
        calls=[]
        def remote(path,commit):
            calls.append((path,commit))
            return json.dumps(self.manifest).encode() if path=='update.json' else (self.new if payload is None else payload)
        with patch.object(hub,'api',return_value={'object':{'sha':'abc123'}}),patch.object(hub,'remote_file',side_effect=remote):
            result=hub.update(self.root)
        self.assertTrue(all(commit=='abc123' for _,commit in calls))
        return result
    def test_install_and_backup(self):
        self.run_update()
        self.assertEqual((self.root/'app_main.py').read_bytes(),self.new)
        self.assertEqual((self.root/'app_main.py.backup').read_bytes(),self.old)
        self.assertFalse((self.root/'app_main.py.download').exists())
    def test_stale_manifest_hash_does_not_block_pinned_payload(self):
        self.manifest['files']['app_main.py']='0'*64
        self.run_update()
        self.assertEqual((self.root/'app_main.py').read_bytes(),self.new)
    def test_invalid_python_payload_preserves_install(self):
        with self.assertRaises(SyntaxError):self.run_update(b'if !!!')
        self.assertEqual((self.root/'app_main.py').read_bytes(),self.old)
    def test_bad_syntax_preserves_install(self):
        payload=b'if !!!'
        self.manifest['files']['app_main.py']=hashlib.sha256(payload).hexdigest()
        with self.assertRaises(SyntaxError):self.run_update(payload)
        self.assertEqual((self.root/'app_main.py').read_bytes(),self.old)
    def test_manifest_cannot_overwrite_settings(self):
        self.manifest['files']['settings.json']='0'*64
        with self.assertRaises(ValueError):self.run_update()
    def test_no_download_if_current(self):
        (self.root/'app_main.py').write_bytes(self.new)
        self.assertIn('Already up to date',self.run_update())
    def test_offline_preserves_install(self):
        with patch.object(hub,'api',side_effect=OSError('offline')):
            with self.assertRaises(OSError):hub.update(self.root)
        self.assertEqual((self.root/'app_main.py').read_bytes(),self.old)


class Bundles(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.root=Path(self.temp.name);self.addCleanup(self.temp.cleanup)
        self.payloads={'app_main.py':b'VERSION="new"\n','hub.py':b'HUB_BUNDLE_SUPPORT=True\n','qt_app.py':b'UI=True\n','qt_style.py':b'STYLE=True\n','supervisor.py':b'SUP=True\n','supply_manager.py':b'SUPPLY=True\n','bundle.json':b'{}','update.json':b'{}','bot/Encounter ReBuilt/Encounter_ReBuilt.au3':b'Source=True\n','bot/Encounter ReBuilt/Encounter_ReBuilt.exe':b'MZ'+b'new'*50000}
        self.manifest={'format':1,'version':'new','files':{n:hashlib.sha256(b).hexdigest() for n,b in self.payloads.items()}}
        (self.root/'settings.json').write_text('KEEP')
        # Neither the AutoIt nor the hub settings of the PC that runs the tests.
        for patcher in (patch('app_main.find_aut2exe',return_value=None),patch.dict('os.environ',{'LOCALAPPDATA':str(self.root/'local')})):patcher.start();self.addCleanup(patcher.stop)
        self.bot=self.root/'Encounter ReBuilt';self.exe=self.bot/'Encounter_ReBuilt.exe';self.released=self.payloads['bot/Encounter ReBuilt/Encounter_ReBuilt.exe']
        self.hub_settings=self.root/'local'/'EncounterHub'/'settings.json';self.hub_settings.parent.mkdir(parents=True)
    def old_bot(self):
        self.bot.mkdir();self.exe.write_bytes(b'OLD');self.hub_settings.write_text(json.dumps({'bot_path':str(self.exe)}))
    def compiler(self,output):
        """An AutoIt that writes this program, or fails when it is None."""
        def run(command,**kwargs):
            if output:Path(command[4]).write_bytes(output)
            return MagicMock(returncode=0 if output else 1,stdout='',stderr='')
        for patcher in (patch('app_main.find_aut2exe',return_value=Path('Aut2Exe.exe')),patch('app_main.subprocess.run',side_effect=run)):patcher.start();self.addCleanup(patcher.stop)
    def test_existing_bot_gets_the_released_program_without_autoit(self):
        self.old_bot();(self.bot/'Encounter_ReBuilt.downloaded.exe').write_bytes(b'left by an older update')
        self.assertIn('Installed the released bot program (AutoIt is not installed)',self.invoke());self.assertEqual(self.exe.read_bytes(),self.released)
        self.assertEqual([p.name for p in self.bot.glob('*.exe')],['Encounter_ReBuilt.exe']);self.assertIn('is the released one',self.invoke())
    def test_existing_bot_gets_the_released_program_when_rebuilding_fails(self):
        self.old_bot();self.compiler(None)
        self.assertIn('could not be rebuilt',self.invoke());self.assertEqual(self.exe.read_bytes(),self.released)
    def test_rebuilt_program_is_preferred(self):
        self.old_bot();built=b'MZ'+b'own'*50000;self.compiler(built)
        self.assertIn('recompiled successfully',self.invoke());self.assertEqual(self.exe.read_bytes(),built)
    def test_running_bot_keeps_its_program_and_the_new_one_is_staged(self):
        import app_main
        self.old_bot();real=app_main.os.replace
        def replace(source,target):
            if Path(target)==self.exe:raise PermissionError('in use')
            return real(source,target)
        with patch.object(app_main.os,'replace',side_effect=replace):self.assertIn('from the next bot start',self.invoke())
        staged=self.bot/'Encounter_ReBuilt.updated.exe';self.assertEqual((self.exe.read_bytes(),staged.read_bytes()),(b'OLD',self.released))
        self.assertEqual(json.loads(self.hub_settings.read_text())['bot_path'],str(staged))
    def test_failed_bot_download_is_reported_and_offered_again(self):
        import app_main
        self.old_bot();name='bot/Encounter ReBuilt/Encounter_ReBuilt.exe';self.payloads[name]=b'<html>'
        self.assertIn('still the OLD version',self.invoke());self.assertEqual(self.exe.read_bytes(),b'OLD');marker=self.bot/app_main.BOT_OUTDATED;self.assertTrue(marker.is_file())
        self.payloads[name]=self.released;self.invoke();self.assertEqual(self.exe.read_bytes(),self.released);self.assertFalse(marker.exists())
    def invoke(self):
        import app_main
        def remote(name,commit):
            self.assertEqual(commit,'pinned')
            from urllib.parse import unquote
            return json.dumps(self.manifest).encode() if name=='desktop-bundle.json' else self.payloads.get(unquote(name), self.payloads.get(unquote(name).replace('Encounter ReBuilt - PUBLIC/','bot/Encounter ReBuilt/')))
        with patch.object(hub,'api',return_value={'object':{'sha':'pinned'}}),patch.object(hub,'remote_file',side_effect=remote):
            return app_main.update_bundle(self.root)
    def test_full_install_preserves_settings(self):
        self.invoke()
        for name,data in self.payloads.items():
            relative=name[4:] if name.startswith('bot/') else name
            if name.endswith('/Encounter_ReBuilt.exe'):relative='Encounter ReBuilt/Encounter_ReBuilt.exe'
            self.assertEqual((self.root/relative).read_bytes(),data)
        self.assertEqual((self.root/'settings.json').read_text(),'KEEP')
        self.assertTrue((self.root/'Encounter ReBuilt'/'Encounter_ReBuilt.au3').is_file())
    def test_existing_character_config_moves_into_bot_folder(self):
        config=self.root/'Config';config.mkdir()
        (config/'characters.ini').write_text('[Existing Character]\\n')
        self.invoke()
        self.assertEqual((self.root/'Encounter ReBuilt'/'Config'/'characters.ini').read_text(),'[Existing Character]\\n')
        self.assertFalse(config.exists())

    def test_invalid_python_payload_prevents_install(self):
        self.payloads['hub.py']=b'if !!!'
        with self.assertRaises(SyntaxError):self.invoke()
        self.assertFalse((self.root/'app_main.py').exists())
    def test_unknown_file_rejected(self):
        self.manifest['files']['settings.json']='0'*64
        with self.assertRaises(ValueError):self.invoke()
        self.assertEqual((self.root/'settings.json').read_text(),'KEEP')
    def test_install_failure_rolls_back(self):
        (self.root/'app_main.py').write_bytes(b'OLD')
        import app_main
        real_replace=app_main.os.replace
        def replace(src,dst):
            if Path(dst).name=='hub.py':raise OSError('simulated install failure')
            return real_replace(src,dst)
        with patch.object(app_main.os,'replace',side_effect=replace):
            with self.assertRaises(OSError):self.invoke()
        self.assertEqual((self.root/'app_main.py').read_bytes(),b'OLD')

@unittest.skipUnless(sys.platform=='win32','Windows kernel integration test')
class Ownership(unittest.TestCase):
    def test_private_job_kills_descendants_and_keeps_unrelated_process(self):
        import subprocess
        import time
        from app_main import JobProcess
        unrelated=subprocess.Popen([sys.executable,'-c','import time; time.sleep(60)'])
        owned=None
        try:
            owned=JobProcess(Path(sys.executable),['-c','import subprocess,sys,time; subprocess.Popen([sys.executable,"-c","import time; time.sleep(60)"]);time.sleep(60)'])
            deadline=time.monotonic()+10
            while len(owned.members())<2 and time.monotonic()<deadline:time.sleep(.1)
            self.assertGreaterEqual(len(owned.members()),2)
            self.assertNotIn(unrelated.pid,owned.members())
            from app_main import advance_stop
            owned.terminate()
            session={'process':owned,'stop_phase':'bot','stopping':True}
            deadline=time.monotonic()+10
            while owned.poll() is None and time.monotonic()<deadline:time.sleep(.1)
            self.assertIsNotNone(owned.poll())
            advance_stop(session)
            deadline=time.monotonic()+10
            while owned.members() and time.monotonic()<deadline:time.sleep(.1)
            self.assertEqual(owned.members(),[])
            self.assertIsNone(unrelated.poll())
        finally:
            if owned:owned.close()
            unrelated.terminate();unrelated.wait(timeout=10)


class StopAndMonitoring(unittest.TestCase):
    def test_clients_wait_until_bot_exit(self):
        from app_main import advance_stop
        from unittest.mock import Mock
        process=Mock();process.poll.return_value=None
        session={'process':process,'stop_phase':'bot','stopping':True,'pending':'Pause'}
        self.assertFalse(advance_stop(session)[1]);process.shutdown.assert_not_called()
        process.poll.return_value=0;process.members.return_value=[234]
        self.assertFalse(advance_stop(session)[1]);process.shutdown.assert_called_once()
        process.members.return_value=[]
        self.assertTrue(advance_stop(session)[1]);process.shutdown.assert_called_once()
        self.assertFalse(session['stopping']);self.assertIsNone(session['pending'])
    def test_unselected_jobs_are_not_touched(self):
        from app_main import advance_stop
        from unittest.mock import Mock
        selected=Mock();unrelated=Mock();selected.poll.return_value=0;selected.members.return_value=[]
        advance_stop({'process':selected,'stop_phase':'bot','stopping':True})
        selected.shutdown.assert_called_once();unrelated.shutdown.assert_not_called()
    def test_idle_running_monitor_does_not_read_bot_windows(self):
        from app_main import Hub
        from unittest.mock import Mock
        h=Hub.__new__(Hub);h.native=Mock();h.report=Mock();h.sync_storage=Mock()
        process=Mock();process.poll.return_value=None
        session={'process':process,'stopping':False,'next_games':float('inf'),'phase':'done','pending':None}
        h.step('character',session)
        h.native.window.assert_not_called();h.native.children.assert_not_called();h.native.text.assert_not_called()
    def test_worker_reports_without_touching_tk(self):
        from app_main import Hub
        import queue
        h=Hub.__new__(Hub);h.monitor_events=queue.Queue()
        h.report('character','status','running')
        self.assertEqual(h.monitor_events.get_nowait(),('character','status','running'))



class CheckboxSync(unittest.TestCase):
    def setup_hub(self):
        from app_main import Hub
        from unittest.mock import Mock
        h=Hub.__new__(Hub);h.native=Mock();h.report=Mock();h.sync_storage=Mock();h.native.u.IsWindowEnabled.return_value=True
        session={'next_options':0,'options':{'render':10},'option_requests':{},'option_sent':set()}
        return h,session
    def test_external_change_is_reflected_without_click(self):
        h,s=self.setup_hub();h.native.checked.return_value=True
        h.sync_options('char',s)
        h.report.assert_any_call('char','render','1');h.native.click.assert_not_called()
    def test_desired_state_clicks_once_and_waits_for_confirmation(self):
        import time
        h,s=self.setup_hub();h.native.checked.return_value=False
        s['option_requests']['render']=(True,time.monotonic()+10)
        h.sync_options('char',s);s['next_options']=0;h.sync_options('char',s)
        h.native.click.assert_called_once_with(10)
        h.native.checked.return_value=True;s['next_options']=0;h.sync_options('char',s)
        self.assertNotIn('render',s['option_requests'])
        h.report.assert_any_call('char','_render_enabled',True)
    def test_matching_state_is_not_toggled_off(self):
        import time
        h,s=self.setup_hub();h.native.checked.return_value=True
        s['option_requests']['render']=(True,time.monotonic()+10)
        h.sync_options('char',s);h.native.click.assert_not_called()

@unittest.skipUnless(sys.platform=='win32','Windows Tk row control test')
class RowControls(unittest.TestCase):
    def test_columns_and_row_buttons_do_not_change_selection(self):
        import os
        import tkinter as tk
        from app_main import Hub
        from unittest.mock import Mock
        with tempfile.TemporaryDirectory() as directory:
            folder=Path(directory);(folder/'Config').mkdir()
            (folder/'Config'/'characters.ini').write_text('[Character One]\n')
            exe=folder/'Encounter_ReBuilt.exe';exe.touch()
            settings=folder/'EncounterHub';settings.mkdir();(settings/'settings.json').write_text(json.dumps({'bot_path':str(exe),'selected':[]}))
            root=tk.Tk()
            with patch.dict(os.environ,{'LOCALAPPDATA':directory}):
                h=Hub(root,'test')
            try:
                root.update()
                self.assertEqual(tuple(h.tree['displaycolumns']),('check','character','status','command','render','ontop','pause','resume','stop','launch'))
                h.command=Mock();h.launch=Mock();h.stop=Mock()
                h.row_widgets['Character One']['widgets']['pause'].invoke()
                h.command.assert_called_once_with('Pause',['Character One'])
                h.row_widgets['Character One']['widgets']['launch'].invoke()
                h.launch.assert_called_once_with(['Character One'])
                h.row_widgets['Character One']['widgets']['stop'].invoke()
                h.stop.assert_called_once_with(['Character One'])
                self.assertEqual(h.checked,set())
            finally:
                h.monitor_stop.set();h.monitor_worker.join(timeout=5);root.destroy()

if __name__=='__main__':unittest.main()


class StartRecovery(unittest.TestCase):
    def test_waits_while_bot_is_still_starting(self):
        from app_main import recover_start
        session = {'recovery_search': 0}
        status = recover_start(MagicMock(), 'Cinco De T A C O', session, [], {'Starting bot...': 1}, now=100)
        self.assertIn('still starting', status)
        self.assertNotIn('recovery_search', session)
        self.assertEqual(session['deadline'], 160)

    def test_missing_start_control_still_reported_when_bot_is_idle(self):
        from app_main import recover_start
        session = {'recovery_search': 0}
        status = recover_start(MagicMock(), 'Cinco De T A C O', session, [], {}, now=100)
        self.assertEqual(status, 'Needs attention; no usable Start control found')


class SlowLaunch(unittest.TestCase):
    """A bot that opens slowly must still be started, and waiting to relaunch one must not break the hub."""
    def session(self,process,**extra):
        return dict(dict(process=process,phase='select',character='Pico',deadline=float('inf'),pending=None,window=None,controls=None,
                         next_games=float('inf'),next_storage=float('inf'),next_supply_counts=float('inf'),stopping=False,
                         stop_phase=None,options={},option_requests={},next_options=0),**extra)

    def test_controls_added_after_the_window_opened_are_found(self):
        from app_main import Hub
        h=MagicMock();native=h.native
        native.window.return_value=1;native.title.return_value='Encounter Re:Built'
        native.kind.side_effect=lambda c:{10:'ComboBox',11:'Button'}[c]
        native.text.side_effect=lambda c,message=0xD,index=None:('' if index else '5 - Pico') if c==10 else 'Start'
        process=MagicMock();process.poll.return_value=None
        s=self.session(process)
        native.children.return_value=[]
        Hub.step(h,'row',s)
        self.assertEqual(s['phase'],'select')
        native.children.return_value=[10,11]
        Hub.step(h,'row',s)
        self.assertEqual(s['phase'],'start')
        Hub.step(h,'row',s)
        self.assertEqual(s['phase'],'wait')
        native.click.assert_called_once_with(11)

    def test_controls_are_read_once_after_the_start(self):
        from app_main import Hub
        h=MagicMock();h.native.window.return_value=1;h.native.text.return_value='Pause';h.native.kind.return_value='Button'
        h.native.children.return_value=[11]
        process=MagicMock();process.poll.return_value=None
        s=self.session(process,phase='done',pending='Pause',command_deadline=float('inf'),sent_at=float('inf'))
        Hub.step(h,'row',s);Hub.step(h,'row',s)
        self.assertEqual(h.native.children.call_count,1)

    def test_released_process_answers_as_exited(self):
        from supervisor import RemoteProcess
        broker=MagicMock();process=RemoteProcess(broker,'gone',5)
        process.release()
        broker.call.side_effect=OSError("'gone'")  # what the supervisor says about an identifier it forgot
        self.assertEqual((process.poll(),process.members(),process.games()),(0,[],[]))
        process.terminate();process.shutdown()

    def test_failed_release_keeps_asking_the_supervisor(self):
        from supervisor import RemoteProcess
        broker=MagicMock();broker.call.side_effect=OSError('Cannot release')
        process=RemoteProcess(broker,'alive',5)
        with self.assertRaises(OSError):process.release()
        broker.call.side_effect=None;broker.call.return_value=None
        self.assertIsNone(process.poll())

    def test_stop_cancels_a_pending_relaunch(self):
        import queue
        from app_main import Hub
        from supervisor import RemoteProcess
        process=RemoteProcess(MagicMock(),'gone',5);process.release()
        s=self.session(process,phase='stopped',auto_restart_at=0)
        h=MagicMock();h.sessions={'row':s};h.requests=queue.Queue();h.requests.put(('stop','row',s,None))
        h.monitor_stop.is_set.side_effect=[False,False,True];h.step=lambda name,session:Hub.step(h,name,session)
        Hub.monitor(h)
        h.auto_restart_session.assert_not_called()
        self.assertFalse(s['stopping']);self.assertIsNone(s['auto_restart_at'])


class UpdatedModulesWin(unittest.TestCase):
    def test_updated_files_take_precedence(self):
        root = Path(tempfile.mkdtemp())
        self.addCleanup(lambda: __import__('shutil').rmtree(root, ignore_errors=True))
        (root / 'supply_manager.py').write_text('MARKER = "from disk"\n')
        finder = hub.PreferUpdatedModules(root)
        spec = finder.find_spec('supply_manager')
        self.assertIsNotNone(spec)
        self.assertEqual(Path(spec.origin), root / 'supply_manager.py')
        module = __import__('importlib.util').util.module_from_spec(spec)
        spec.loader.exec_module(module)
        self.assertEqual(module.MARKER, 'from disk')

    def test_other_or_missing_modules_are_left_alone(self):
        finder = hub.PreferUpdatedModules(Path(tempfile.mkdtemp()))
        self.assertIsNone(finder.find_spec('json'))
        self.assertIsNone(finder.find_spec('qt_app'))
