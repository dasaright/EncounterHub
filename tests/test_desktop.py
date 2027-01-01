import json
import os
from pathlib import Path
import tempfile
import threading
import time
import unittest
from unittest.mock import patch,Mock
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import supervisor

class FakeOwnedProcess:
    def __init__(self,exe,args=()):self.pid=1234;self.alive=True;self.clients=True
    def poll(self):return None if self.alive else 0
    def members(self):return ([1234] if self.alive else [])+([2345] if self.clients else [])
    def games(self):return [2345] if self.clients else []
    def terminate(self):self.alive=False
    def shutdown(self):self.alive=False;self.clients=False
    def close(self):self.shutdown()

class Reconnection(unittest.TestCase):
    def test_new_gui_reconnects_without_stopping_owned_processes(self):
        with tempfile.TemporaryDirectory() as directory,patch('app_main.JobProcess',FakeOwnedProcess):
            endpoint=Path(directory)/'endpoint.json'
            thread=threading.Thread(target=supervisor.serve,args=(endpoint,),daemon=True);thread.start()
            deadline=time.monotonic()+5
            while not endpoint.exists() and time.monotonic()<deadline:time.sleep(.02)
            client=supervisor.Broker(json.loads(endpoint.read_text()))
            record=client.call('launch',exe=sys.executable,character='Char')
            identifier=record['identifier'];self.assertEqual(client.call('games',identifier=identifier),[2345])
            del client
            replacement=supervisor.Broker(json.loads(endpoint.read_text()))
            snapshot=replacement.call('snapshot');self.assertTrue(snapshot[0]['active']);self.assertEqual(snapshot[0]['character'],'Char')
            self.assertIsNone(replacement.call('poll',identifier=identifier))
            replacement.call('stopbot',identifier=identifier)
            self.assertEqual(replacement.call('poll',identifier=identifier),0)
            self.assertEqual(replacement.call('games',identifier=identifier),[2345])
            replacement.call('shutdown',identifier=identifier);self.assertEqual(replacement.call('members',identifier=identifier),[])
            replacement.call('exit');thread.join(timeout=5);self.assertFalse(thread.is_alive())
    def test_wrong_token_cannot_control_jobs(self):
        with tempfile.TemporaryDirectory() as directory,patch('app_main.JobProcess',FakeOwnedProcess):
            endpoint=Path(directory)/'endpoint.json'
            thread=threading.Thread(target=supervisor.serve,args=(endpoint,),daemon=True);thread.start()
            deadline=time.monotonic()+5
            while not endpoint.exists() and time.monotonic()<deadline:time.sleep(.02)
            details=json.loads(endpoint.read_text());wrong=supervisor.Broker({**details,'token':'wrong'})
            with self.assertRaises(OSError):wrong.call('launch',exe=sys.executable,character='Char')
            client=supervisor.Broker(details);self.assertEqual(client.call('snapshot'),[]);client.call('exit');thread.join(timeout=5)

try:
    import PySide6
    QT_AVAILABLE=True
except ImportError:QT_AVAILABLE=False

@unittest.skipUnless(QT_AVAILABLE,'Qt dependency required')
class QtDesktop(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault('QT_QPA_PLATFORM','offscreen')
        from PySide6.QtWidgets import QApplication
        cls.app=QApplication.instance() or QApplication([])
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
        folder=Path(self.temp.name);(folder/'Config').mkdir();(folder/'Config'/'characters.ini').write_text('[Character One]\n')
        exe=folder/'Encounter_ReBuilt.exe';exe.touch();settings=folder/'EncounterHub';settings.mkdir();(settings/'settings.json').write_text(json.dumps({'bot_path':str(exe),'selected':[]}))
        from qt_app import Desktop
        with patch.dict(os.environ,{'LOCALAPPDATA':str(folder)}):self.window=Desktop('test',start_supervisor=False)
        self.window.show();self.app.processEvents()
        self.addCleanup(self.cleanup)
    def cleanup(self):
        self.window.monitor_stop.set();self.window.monitor_worker.join(timeout=5);self.window.restarting=True;self.window.close();self.app.processEvents()
    def test_icon_has_full_size_artwork_and_updates_external_icon(self):
        import base64
        from qt_app import app_icon,write_app_icon,APP_ICON_DATA
        icon=app_icon()
        self.assertEqual(icon.pixmap(256,256).width(),256)
        self.assertFalse(self.window.windowIcon().isNull())
        self.assertFalse(self.window.brand_icon.pixmap().isNull())
        root=Path(self.temp.name)
        (root/'taco.ico').write_bytes(b'old icon')
        target=write_app_icon(root)
        self.assertEqual(target.read_bytes(),base64.b64decode(APP_ICON_DATA))
        self.assertEqual(target.read_bytes(),(Path(__file__).resolve().parents[1]/'assets/taco-dagger.ico').read_bytes())

    def test_native_columns_and_action_buttons(self):
        from qt_app import COLUMNS
        self.assertEqual(self.window.table.columnCount(),13)
        self.assertEqual(self.window.table.horizontalHeaderItem(12).text(),'Automatically Craft')
        self.assertEqual(COLUMNS,('check','account','character','farm','status','command','render','pause','resume','trade','stop','launch','automatic'))
        self.assertEqual(self.window.row_widgets['Character One']['farm'].currentText(),'Ministerial')
        self.assertEqual(self.window.tree.set('Character One','character'),'Character One')
        self.window.command=Mock();self.window.launch=Mock();self.window.stop=Mock()
        self.window.row_widgets['Character One']['pause'].click();self.window.command.assert_called_once_with('Pause',['Character One'])
        self.window.command.reset_mock();self.window.row_widgets['Character One']['trade'].click()
        self.window.command.assert_called_once_with('Trade Mode',['Character One'])
        self.window.row_widgets['Character One']['launch'].click();self.window.launch.assert_called_once_with(['Character One'])
        self.assertEqual(self.window.row_widgets['Character One']['automatic'].currentText(),'Res Scrolls')
        self.assertEqual(self.window.checked,set())
    def test_columns_resize_without_overlay_misalignment(self):
        w=self.window;before=w.table.columnWidth(1)
        w.resize(1700,640);self.app.processEvents();self.app.processEvents()
        w.resize(1700,640);self.app.processEvents();w.fit_columns();self.app.processEvents()
        for key in ('pause','resume','trade','stop','launch'):
            widget=w.row_widgets['Character One'][key]
            self.assertGreaterEqual(widget.width(),58)
        w.resize(900,460);self.app.processEvents()
        self.assertGreaterEqual(w.table.horizontalScrollBar().maximum(),0)
    def test_manual_widths_are_saved_and_not_overridden(self):
        from PySide6.QtWidgets import QHeaderView
        from qt_app import COLUMNS
        w=self.window;index=COLUMNS.index('character')
        self.assertEqual(w.table.horizontalHeader().sectionResizeMode(index),QHeaderView.ResizeMode.Interactive)
        w.table.horizontalHeader().resizeSection(index,333)
        self.app.processEvents()
        self.assertEqual(w.settings['column_widths']['character'],333)
        w.resize(1700,640);self.app.processEvents();self.app.processEvents()
        self.assertEqual(w.table.columnWidth(index),333)
        w.save()
        saved=json.loads(w.settings_path.read_text())
        self.assertEqual(saved['column_widths']['character'],333)
    def test_fit_columns_resets_manual_override(self):
        w=self.window;w.table.horizontalHeader().resizeSection(1,333)
        self.assertTrue(w.custom_columns)
        w.fit_columns()
        self.assertFalse(w.custom_columns)
        self.assertNotIn('column_widths',w.settings)

    def test_account_profiles_are_saved_per_character_and_written_to_bot_ini(self):
        w=self.window
        w.row_widgets['Character One']['automatic'].setCurrentText('Grail of Might')
        self.assertEqual(w.account_supply_profiles['Character One']['automatic_profile'],'Grail of Might')
        import configparser
        ini=configparser.ConfigParser()
        ini.read(w.exe.parent/'Config'/'supply.ini')
        self.assertEqual(ini['Character:Character One']['AutomaticProfile'],'Grail of Might')
        self.assertNotIn('ManualProfile',ini['Character:Character One'])

    def test_removed_columns_are_ignored_when_a_bot_still_reports_them(self):
        w=self.window;name='Character One'
        for column,value in (('ontop','1'),('_ontop_enabled',True),('_render_enabled',True),('render','1')):w.monitor_events.put((name,column,value))
        w.tick()
        self.assertTrue(w.row_widgets[name]['render'].isChecked())
        self.assertFalse(w.row_action(name,'buycons'))

    def test_the_farm_is_locked_while_the_bot_runs(self):
        w=self.window;name='Character One'
        w.sessions[name]=w.session(FakeOwnedProcess(None),'run');w.update_farm_lock(name)
        self.assertFalse(w.row_widgets[name]['farm'].isEnabled())
        w.sessions.clear();w.update_farm_lock(name)
        self.assertTrue(w.row_widgets[name]['farm'].isEnabled())

    def test_fiber_farm_plays_the_accounts_ranger_from_the_character_manager(self):
        import configparser
        w=self.window;key='Character One'
        w.row_widgets[key]['farm'].setCurrentText('Fiber')
        self.assertEqual(w.row_character(key),'')
        self.assertIn('No Ranger',w.tree.set(key,'character'))
        self.assertTrue(w.add_character('Ranger Two','Ranger',key))
        self.assertEqual(w.row_character(key),'Ranger Two')
        self.assertEqual(w.tree.set(key,'character'),'Ranger Two')
        self.assertEqual(w.row_character(key,'Ministerial'),'Character One')
        from qt_app import parse_characters,read_ini_text
        self.assertIn('Ranger Two',parse_characters(read_ini_text(w.characters_ini())[0]))
        self.assertEqual(w.settings['characters']['Ranger Two'],{'profession':'Ranger','account':key})
        farms=configparser.ConfigParser();farms.optionxform=str;farms.read(w.exe.parent/'Config'/'farms.ini')
        self.assertEqual(dict(farms['Farms']),{'Character One':'Ministerial','Ranger Two':'Fiber'})
        supply=configparser.ConfigParser();supply.read(w.exe.parent/'Config'/'supply.ini')
        self.assertIn('Character:Ranger Two',supply)
        self.assertEqual(supply['Fiber']['Threshold'],'6500')
        self.assertEqual(w.character_table.rowCount(),2)

    def test_ministerial_character_is_selectable_but_other_farms_are_locked(self):
        w=self.window;key='Character One'
        w.add_character('Second Character','Ranger',key)
        character=w.row_widgets[key]['character']
        self.assertTrue(character.isEnabled())
        character.setCurrentText('Second Character')
        self.assertEqual(w.row_character(key),'Second Character')
        self.assertEqual(w.account_record(key)['characters']['Ministerial'],'Second Character')
        w.row_widgets[key]['farm'].setCurrentText('Fiber')
        self.assertFalse(character.isEnabled())
        # The account's Ranger remains the selected Fiber character even though
        # the Character control is locked while a profession-specific farm is active.
        self.assertEqual(w.row_character(key),'Second Character')
        w.row_widgets[key]['farm'].setCurrentText('Vaettir')
        self.assertFalse(character.isEnabled())

    def test_bulk_account_setup_writes_login_sections_without_plaintext_passwords(self):
        w=self.window
        w.write_new_accounts([{'character':'New Account Char','email':'new@example.com',
            'gw_exe':str(Path(self.temp.name)/'Gw.exe'),'protected_password':'{DPAPI}protected'}])
        from qt_app import parse_characters,read_ini_text
        sections=parse_characters(read_ini_text(w.characters_ini())[0])
        self.assertIn('New Account Char',sections)
        saved=read_ini_text(w.characters_ini())[0]
        self.assertIn('Email=new@example.com',saved)
        self.assertIn('Pwd={DPAPI}protected',saved)
        self.assertNotIn('plaintext',saved)

    def test_farm_options_dialog_saves_pcons_and_farm_options(self):
        import configparser
        from PySide6.QtCore import Qt
        from qt_app import FarmOptionsDialog,DEFAULT_PCONS
        w=self.window
        self.assertEqual(w.farm_options_button.text(),'Farm Options')
        dialog=FarmOptionsDialog(w,w.settings.get('supply',{}),w.settings.get('farm_options',{}),w.save_farm_options)
        # Defaults follow the gw-suite bots' saved settings.
        self.assertTrue(dialog.event_only.isChecked())
        self.assertTrue(dialog.checks['Vaettir']['salvage_loot'].isChecked())
        self.assertFalse(dialog.checks['Vaettir']['keep_glacial_stones'].isChecked())
        self.assertTrue(dialog.checks['Fiber']['salvage_dragon_root'].isChecked())
        self.assertEqual(dialog.golds['Fiber'].currentText(),'Salvage')
        self.assertEqual(sorted(dialog.pcons()),sorted(DEFAULT_PCONS))
        dialog.set_all_pcons(Qt.CheckState.Unchecked)
        for item in dialog.pcon_items():
            if item.text().strip() in ('Slice of Pumpkin Pie','Hard Apple Cider'):item.setCheckState(Qt.CheckState.Checked)
        dialog.fiber_threshold.setValue(7000);dialog.checks['Vaettir']['keep_glacial_stones'].setChecked(True)
        dialog.golds['Vaettir'].setCurrentText('Store')
        dialog.save_settings()
        options=w.settings['farm_options']
        self.assertEqual(options['pcons'],[28436,28435])
        self.assertTrue(options['Vaettir']['keep_glacial_stones']);self.assertEqual(options['Vaettir']['golds'],'Store')
        self.assertEqual(w.settings['supply']['fiber_scroll_threshold'],7000)
        supply=configparser.ConfigParser();supply.read(w.exe.parent/'Config'/'supply.ini')
        self.assertEqual(supply['Pcons']['PickUp'],'28436,28435')
        self.assertEqual(supply['Vaettir']['EventItemsOnly'],'true')
        self.assertEqual(supply['Vaettir']['KeepGlacialStones'],'true')
        self.assertEqual(supply['Vaettir']['Golds'],'Store')
        self.assertEqual(supply['Fiber']['SalvageDragonRoot'],'true')
        self.assertEqual(supply['Fiber']['Threshold'],'7000')

    def test_gh_guest_invite_saves_name_to_supply_ini(self):
        import configparser
        from qt_app import GuestInviteDialog,clean_guest_name
        w=self.window
        self.assertEqual(w.guest_button.text(),'GH Guest Inv')
        self.assertEqual(clean_guest_name('  Taco  '),'Taco')
        self.assertIsNone(clean_guest_name('Bad;Name'))
        self.assertIsNone(clean_guest_name('x'*20))
        dialog=GuestInviteDialog(w,w.settings.get('gh_guest_name',''),w.save_guest_invite)
        dialog.name.setText(' Taco ');dialog.save_name()
        self.assertEqual(w.settings['gh_guest_name'],'Taco')
        supply=configparser.ConfigParser();supply.read(w.exe.parent/'Config'/'supply.ini')
        self.assertEqual(supply['Trade']['GuildGuest'],'Taco')
        dialog=GuestInviteDialog(w,w.settings['gh_guest_name'],w.save_guest_invite)
        self.assertEqual(dialog.name.text(),'Taco')
        dialog.name.setText('');dialog.save_name()
        supply=configparser.ConfigParser();supply.read(w.exe.parent/'Config'/'supply.ini')
        self.assertEqual(supply['Trade']['GuildGuest'],'')

    def test_remote_settings_and_log_state(self):
        from qt_app import read_remote_settings,bot_log_state
        config=Path(self.temp.name)/'Config'
        self.assertIsNone(read_remote_settings(config))
        (config/'remote.ini').write_text('[Remote]\nToken=short\n')
        self.assertIsNone(read_remote_settings(config))
        (config/'remote.ini').write_text('[Remote]\nToken='+'x'*32+'\nPort=9000\n')
        self.assertEqual(read_remote_settings(config),{'token':'x'*32,'host':'0.0.0.0','port':9000})
        log=Path(self.temp.name)/'bot.log'
        log.write_text('[10:55] [INFO] Starting run #6\n[10:56] [INFO] Will pause after this run\n')
        self.assertEqual(bot_log_state(log)[:2],('pausing',6))
        log.write_text(log.read_text()+'[10:58] [INFO] Bot is now paused\n')
        self.assertEqual(bot_log_state(log)[0],'paused')
        log.write_text(log.read_text()+'[11:01] [INFO] Entering Trade Mode\n[11:01] [INFO] Invited Taco to the guild as a guest\n')
        state,run,last=bot_log_state(log)
        self.assertEqual((state,run),('trade',6));self.assertIn('Invited Taco',last)
        log.write_text(log.read_text()+'[11:02] [INFO] Leaving Trade Mode\n[11:02] [INFO] Bot will now resume\n[11:03] [INFO] Starting run #7\n')
        self.assertEqual(bot_log_state(log)[:2],('running',7))
        self.assertEqual(bot_log_state(Path(self.temp.name)/'missing.log')[0],'unknown')

    def test_remote_start_failure_never_breaks_the_hub(self):
        w=self.window
        (Path(self.temp.name)/'Config'/'remote.ini').write_text('[Remote]\nToken='+'x'*32+'\n')
        with patch('qt_app.RemoteServer',side_effect=ImportError("No module named 'http.server'")):w.start_remote()
        self.assertIsNone(w.remote);self.assertIn('Remote commands are off',w.notice.text())

    def test_remote_api_status_trade_and_resume(self):
        import threading,time,urllib.request,urllib.error
        from qt_app import RemoteServer
        w=self.window;token='t'*32
        w.remote=RemoteServer('127.0.0.1',0,token);self.addCleanup(w.remote.close)
        port=w.remote.port
        class Process:
            def poll(self):return None
        name='Character One';w.settings['gh_guest_name']='Taco'
        w.sessions[name]={'process':Process(),'phase':'done','stopping':False}
        logs=Path(self.temp.name)/'Log';logs.mkdir()
        log=logs/(w.tree.set(name,'character')+'.log');log.write_text('[10:55] [INFO] Starting run #6\n')
        sent=[];w.command=lambda command,names=None:sent.append((command,list(names or [])))
        def call(method,path,auth=token):
            out={}
            def run():
                request=urllib.request.Request(f'http://127.0.0.1:{port}{path}',method=method,data=b'' if method=='POST' else None,headers={'Authorization':'Bearer '+auth})
                try:
                    with urllib.request.urlopen(request,timeout=10) as response:out['r']=(response.status,json.loads(response.read()))
                except urllib.error.HTTPError as exc:out['r']=(exc.code,json.loads(exc.read()))
            thread=threading.Thread(target=run);thread.start()
            deadline=time.monotonic()+10
            while thread.is_alive() and time.monotonic()<deadline:w.remote_tick();self.app.processEvents();time.sleep(0.02)
            thread.join(1);return out['r']
        self.assertEqual(call('GET','/status',auth='wrong')[0],401)
        code,status=call('GET','/status')
        self.assertEqual(code,200);self.assertEqual(status['guest'],'Taco')
        self.assertEqual(status['bots'][0]['state'],'running');self.assertEqual(status['bots'][0]['run'],6)
        self.assertEqual(call('GET','/nope')[0],404)
        code,started=call('POST','/trade')
        self.assertEqual((code,started['accepted']),(200,[w.tree.set(name,'character')]))
        self.assertEqual(sent,[('Trade Mode',[name])])
        log.write_text(log.read_text()+'[10:58] [INFO] Bot is now paused\n')
        w.remote_job['names'][name]=time.monotonic()-20;w.remote_checked=0;w.remote_tick()
        self.assertEqual(sent[-1],('Trade Mode',[name]))
        self.assertFalse(call('GET','/job')[1]['finished'])
        log.write_text(log.read_text()+'[11:01] [INFO] Entering Trade Mode\n');w.remote_checked=0;w.remote_tick()
        job=call('GET','/job')[1]
        self.assertTrue(job['finished']);self.assertEqual(job['goal'],'trade');self.assertEqual(job['bots'][0]['state'],'trade')
        call('POST','/resume');self.assertEqual(sent[-1],('Resume',[name]))
        log.write_text(log.read_text()+'[11:02] [INFO] Bot will now resume\n');w.remote_checked=0;w.remote_tick()
        self.assertTrue(call('GET','/job')[1]['finished'])
        w.sessions.clear();self.assertEqual(call('POST','/trade')[0],409)

    def test_remote_trade_and_resume_target_one_account(self):
        w=self.window
        class Process:
            def poll(self):return None
        name='Character One';character=w.tree.set(name,'character')
        sent=[];w.command=lambda command,names=None:sent.append((command,list(names or [])))
        self.assertEqual(w.remote_start('trade',{'characters':[character]})[0],409)  # not running yet
        w.sessions[name]={'process':Process(),'phase':'done','stopping':False}
        code,reply=w.remote_start('trade',{'characters':[character]})
        self.assertEqual((code,reply['accepted'],reply['not_running']),(200,[character],[]))
        self.assertEqual(sent[-1],('Trade Mode',[name]));self.assertEqual(list(w.remote_job['names']),[name])
        self.assertEqual(w.remote_start('running',{'all':True})[1]['accepted'],[character]);self.assertEqual(sent[-1],('Resume',[name]))
        self.assertEqual(w.remote_start('running',{'characters':['Nobody']})[0],404)

    def test_remote_window_mirrors_and_drives_the_hub(self):
        import time
        from qt_app import RemoteServer,RemoteDesktop,RemoteHub,QtDialogs
        w=self.window;token='r'*32
        w.remote=RemoteServer('127.0.0.1',0,token);self.addCleanup(w.remote.close)
        sent=[];w.command=lambda command,names=None:sent.append((command,list(names or [])))
        launched=[];w.launch=lambda names:launched.append(list(names))
        with patch.dict(os.environ,{'LOCALAPPDATA':self.temp.name}):
            remote=RemoteDesktop(RemoteHub(f'http://127.0.0.1:{w.remote.port}',token),{'url':'x','token':token})
        self.addCleanup(remote.close)
        def pump(until,limit=10):
            deadline=time.monotonic()+limit
            while not until() and time.monotonic()<deadline:w.remote_tick();self.app.processEvents();time.sleep(0.02)
            self.assertTrue(until())
        pump(lambda:'Character One' in remote.row_widgets)
        widgets=remote.row_widgets['Character One']
        self.assertEqual(widgets['farm'].currentText(),'Ministerial');self.assertTrue(remote.connected)
        self.assertEqual(remote.state['logins']['Character One'].keys(),{'gw_exe','email'})
        with patch.dict(os.environ,{'LOCALAPPDATA':self.temp.name}):
            widgets['check'].click()
            remote.bulk_command('Trade Mode')
            pump(lambda:sent==[('Trade Mode',['Character One'])])
            remote.bulk('launch');pump(lambda:launched==[['Character One']])
            widgets['pause'].click();pump(lambda:('Pause',['Character One']) in sent)
            remote.call('save_guest_invite','Taco');pump(lambda:w.settings.get('gh_guest_name')=='Taco')
            remote.call('save_guest_invite','not a name 123');pump(lambda:'Sending' not in remote.notice.text())
            self.assertEqual(w.settings['gh_guest_name'],'Taco')
            widgets['farm'].setCurrentText('Fiber');pump(lambda:w.row_widgets['Character One']['farm'].currentText()=='Fiber')
            pump(lambda:remote.state.get('rows') and remote.state['rows'][0]['farm']['value']=='Fiber')
        holder={}
        def unknown():
            try:remote.client.call('nope')
            except OSError as exc:holder['error']=str(exc)
        thread=threading.Thread(target=unknown);thread.start();pump(lambda:not thread.is_alive())
        self.assertIn('unknown method',holder['error'])
        bad=RemoteHub(f'http://127.0.0.1:{w.remote.port}','wrong'*8)
        with self.assertRaises(OSError):bad.state()
        self.assertIsNone(QtDialogs.capture)

    # ----- Inventory tab
    DEMON='091598270200A8200A0848210810B8A7000000C0'
    def write_snapshots(self,w,base='Character One'):
        log=w.exe.parent/'Log';log.mkdir(exist_ok=True)
        line=lambda *cells:'\t'.join(map(str,cells))+'\r\n'
        cake=lambda n:line(1,1,22269,9,2621,n,0,0x80001,0,0,'','Birthday Cupcake')
        (log/f'inv_{base}__{base}.tsv').write_bytes(('#inv\t1\t'+base+'\t2026-12-23 10:00:00\t5\r\n'+cake(250)+
            line(1,2,780,24,2624,1,0,1,0,0,self.DEMON,'Echovald Shield')+line(22,1,780,24,2624,1,0,1,1,1,self.DEMON,'Worn Shield')).encode())
        (log/f'inv_{base}__Mule Two.tsv').write_bytes(('#inv\t1\tMule Two\t2026-12-23 10:00:00\t5\r\n'+cake(3)).encode())
        (log/f'inv_{base}___storage.tsv').write_bytes(('#inv\t1\t@storage\t2026-12-23 10:00:00\t5\r\n'+'8'+cake(40)[1:]).encode())
        (log/f'inv_{base}___roster.tsv').write_bytes(('#roster\t1\t2026-12-23 10:00:00\r\n'+base+'\r\nMule Two\r\nBank Three\r\n').encode())
    def show_inventory(self,w):
        w.tabs.setCurrentWidget(w.inventory_pane);self.app.processEvents();w.inventory_pane.poll();return w.inventory_pane
    def rows(self,tree):return [[tree.topLevelItem(i).text(c) for c in range(3)] for i in range(tree.topLevelItemCount())]

    def test_inventory_search_and_totals(self):
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w)
        self.assertEqual(len(self.rows(pane.stored)),3)
        pane.search.setText('cupcakes');pane.refresh_stored()
        self.assertEqual(self.rows(pane.stored),[['Consumables','293','1 kind']]);self.assertTrue(pane.stored.topLevelItem(0).isExpanded())
        row=pane.stored.topLevelItem(0).child(0);self.assertTrue(row.isExpanded());self.assertEqual([row.text(c) for c in range(3)],['Birthday Cupcake','293 (1 stack)','3 places'])
        self.assertEqual([(row.child(i).text(2),row.child(i).text(1)) for i in range(3)],[('Character One','250 (1 stack)'),('Mule Two','3'),('Storage','40')])
        pane.search.setText('Demon');pane.scope.setCurrentIndex(2)
        self.assertEqual([r[0] for r in self.rows(pane.stored)],['Echovald Shield','Worn Shield'])
        self.assertIn('Armor +10 (vs. Demons)',pane.stored.topLevelItem(0).text(4))

    def test_sell_post_saves_what_is_shown_or_ticked(self):
        from PySide6.QtGui import QImage
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w);desktop=Path(self.temp.name)/'Desk';folder=desktop/'Sell Posts'
        with patch('qt_app.QStandardPaths.writableLocation',return_value=str(desktop)),patch('qt_app.os.startfile',create=True) as opened:
            pane.search.setText('shield "demon"?');pane.refresh_stored();pane.post_button.click()
            self.assertEqual((folder/'shield demon.txt').read_text('utf-8'),'E1: Echovald Shield q9 tac -2 ws, +10 vs demons\nW1: Worn Shield q9 tac -2 ws, +10 vs demons\n')
            self.assertFalse(QImage(str(folder/'shield demon.png')).isNull());opened.assert_called_once_with(folder)
            self.assertIn('Still equipped: W1',pane.hint.text())
            pane.set_checked([self.stored_row(pane,'Echovald Shield')],True);pane.search.setText('');pane.refresh_stored();pane.post_button.click()
            self.assertEqual((folder/'Selected items.txt').read_text('utf-8'),'E1: Echovald Shield q9 tac -2 ws, +10 vs demons\n')
            pane.clear_checked();pane.POST_ITEMS=1;pane.post_button.click();self.assertIn('too many',pane.hint.text());self.assertFalse((folder/'Items.txt').exists())
            pane.search.setText('no such thing');pane.refresh_stored();self.assertFalse(pane.post_button.isEnabled())

    def test_inventory_materials_and_tomes_collapse_into_one_row_each(self):
        w=self.window;self.write_snapshots(w);path=w.exe.parent/'Log'/'inv_Character One___storage.tsv'
        extra=''.join('\t'.join(map(str,(8,i,model,kind,2621,n,0,0x80001,0,0,'',name,'')))+'\r\n' for i,(model,kind,n,name) in enumerate(
            ((948,11,250,'Iron Ingot'),(955,11,20,'Granite Slab'),(930,11,9,'Glob of Ectoplasm'),(21803,9,4,'Dervish Tome'))))
        path.write_bytes(path.read_bytes()+extra.encode());pane=self.show_inventory(w)
        self.assertEqual(self.rows(pane.stored)[:3],[['Consumables','293','1 kind'],['Materials','270','2 kinds'],['Tomes','4','1 kind']])
        self.assertIn('Glob of Ectoplasm',[r[0] for r in self.rows(pane.stored)])
        folder=pane.stored.topLevelItem(1);self.assertFalse(folder.isExpanded());folder.setExpanded(True);pane.refresh_stored()
        folder=pane.stored.topLevelItem(1);self.assertTrue(folder.isExpanded());self.assertFalse(pane.stored.topLevelItem(2).isExpanded())
        pane.add_items([folder]);self.assertFalse(pane.lines)
        folder.setSelected(True);folder.child(0).setSelected(True);pane.add_dragged()
        self.assertEqual([l['item']['name'] for l in pane.lines.values()],['Granite Slab'])
        pane.search.setText('dervish');pane.refresh_stored();self.assertTrue(pane.stored.topLevelItem(0).isExpanded())

    def stored_row(self,pane,name,tree=None):
        tree=pane.stored.invisibleRootItem() if tree is None else tree
        for i in range(tree.childCount()):
            row=tree.child(i)
            if row.text(0)==name:return row
            found=self.stored_row(pane,name,row)
            if found:return found

    def test_inventory_rows_tick_by_click_and_folders_open(self):
        from PySide6.QtCore import Qt,QPoint
        from PySide6.QtTest import QTest
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w);tree=pane.stored
        def click(row,column=2,box=False):
            rect=tree.visualItemRect(row);x=rect.left()+8 if box else tree.columnViewportPosition(column)+10
            QTest.mouseClick(tree.viewport(),Qt.MouseButton.LeftButton,Qt.KeyboardModifier.NoModifier,QPoint(x,rect.center().y()));self.app.processEvents()
        shield=self.stored_row(pane,'Echovald Shield');self.assertFalse(pane.trade_button.isEnabled())
        for column in (0,2,4):
            click(shield,column);self.assertEqual((len(pane.checked),shield.checkState(0)),(1,Qt.CheckState.Checked))
            click(shield,column);self.assertEqual((len(pane.checked),shield.checkState(0)),(0,Qt.CheckState.Unchecked))
        click(shield,box=True);self.assertEqual(len(pane.checked),1);click(shield,box=True);self.assertFalse(pane.checked)
        folder=self.stored_row(pane,'Consumables');click(folder);self.assertTrue(folder.isExpanded());self.assertFalse(pane.checked)
        click(folder,box=True);self.assertTrue(folder.isExpanded());self.assertEqual(len(pane.checked),3);self.assertEqual(pane.checked_label.text(),'3 selected')
        cake=folder.child(0);cake.setExpanded(True);self.app.processEvents();click(cake.child(1))
        self.assertEqual((len(pane.checked),cake.checkState(0),folder.checkState(0)),(2,Qt.CheckState.PartiallyChecked,Qt.CheckState.PartiallyChecked))
        pane.search.setText('shield');pane.refresh_stored();self.assertIn('2 not shown',pane.checked_label.text())
        pane.search.setText('');pane.refresh_stored();self.assertEqual(self.stored_row(pane,'Consumables').checkState(0),Qt.CheckState.PartiallyChecked)
        pane.trade_button.click();self.assertEqual(sorted(l['quantity'] for l in pane.lines.values()),[40,250]);self.assertFalse(pane.checked)

    def test_inventory_hide_and_show_hidden(self):
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w)
        pane.set_checked([self.stored_row(pane,'Birthday Cupcake')],True);self.assertEqual(pane.hide_button.text(),'Hide');pane.hide_button.click()
        self.assertIsNone(self.stored_row(pane,'Birthday Cupcake'));self.assertIn('1 hidden',pane.count.text());self.assertFalse(pane.checked)
        self.assertEqual(json.loads(json.dumps(w.settings['inventory_hidden'])),[['Character One',22269,0,'']])
        pane.show_hidden.setChecked(True);cake=self.stored_row(pane,'Birthday Cupcake');self.assertTrue(cake.font(0).italic())
        pane.set_checked([cake],True);self.assertEqual(pane.hide_button.text(),'Unhide');pane.hide_button.click();pane.show_hidden.setChecked(False)
        self.assertIsNotNone(self.stored_row(pane,'Birthday Cupcake'));self.assertEqual(w.settings['inventory_hidden'],[])
        for bad in ('x',[['a',1,2]],[[1,1,1,'']]):self.assertFalse(w.inventory_hide(bad,True))

    def test_inventory_delete_asks_and_only_takes_what_is_there(self):
        from PySide6.QtWidgets import QDialog
        from qt_app import DeleteItemsDialog
        from supply_manager import inventory_job_text
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w);shown=[]
        def answer(code):
            def run(dialog):shown[:]=[dialog.list.item(i).text() for i in range(dialog.list.count())];return code
            return patch.object(DeleteItemsDialog,'exec',run)
        pane.set_checked([self.stored_row(pane,'Worn Shield')],True)
        with answer(QDialog.DialogCode.Accepted):pane.delete_button.click()
        self.assertFalse(shown or w.inventory_jobs.jobs);self.assertIn('Worn',pane.hint.text())
        pane.set_checked([self.stored_row(pane,'Echovald Shield'),self.stored_row(pane,'Birthday Cupcake').child(1)],True)
        with answer(QDialog.DialogCode.Rejected):pane.delete_button.click()
        self.assertEqual(len(shown),2);self.assertFalse(w.inventory_jobs.jobs);self.assertEqual(len(pane.checked),3)
        with answer(QDialog.DialogCode.Accepted):pane.delete_button.click()
        job=w.inventory_jobs.jobs[0];self.assertEqual((job['kind'],sorted((i['who'],i['name'],i['quantity']) for i in job['items'])),
            ('delete',[('Character One','Echovald Shield',1),('Mule Two','Birthday Cupcake',3)]));self.assertFalse(pane.checked)
        text=inventory_job_text(dict(job,after='farm'));self.assertIn('kind\tdelete\r\n',text);self.assertIn('Birthday Cupcake\t0\t\r\n',text)
        self.assertIn('Delete 2 items',pane.activity.topLevelItem(0).text(2))
        self.assertNotIn('queued',w.inventory_delete([dict(job['items'][0],account='Character One',quantity=9999)]))
        for bad in ([],'x',[{}]):self.assertFalse(w.inventory_delete(bad))

    def test_organize_preview_can_be_changed_and_is_kept(self):
        from PySide6.QtCore import Qt
        from qt_app import OrganizeDialog
        w=self.window;self.write_snapshots(w);mule=w.exe.parent/'Log'/'inv_Character One__Mule Two.tsv'
        extra=w.exe.parent/'Log'/'inv_Character One__Bank Three.tsv';extra.write_bytes(mule.read_bytes().replace(b'Mule Two',b'Bank Three').replace(b'\t3\t0\t',b'\t5\t0\t'))
        pane=self.show_inventory(w);dialog=OrganizeDialog(pane);self.addCleanup(dialog.close)
        def rows():return {dialog.tree.topLevelItem(i).text(0).split(' — ')[-1]:dialog.tree.topLevelItem(i) for i in range(dialog.tree.topLevelItemCount())}
        main=rows()['Character One'];self.assertEqual(main.checkState(0),Qt.CheckState.Unchecked);self.assertIn('kept free',main.text(4));self.assertEqual(main.childCount(),0)
        cakes=[n for n,r in rows().items() for i in range(r.childCount()) if r.child(i).text(0)=='Birthday Cupcake'];self.assertEqual(len(cakes),1);old=cakes[0];new='Bank Three' if old=='Mule Two' else 'Mule Two'
        self.assertIn('nothing moves',dialog.summary.text());self.assertGreater(dialog.moves.topLevelItemCount(),0)
        row=rows()[old];next(row.child(i) for i in range(row.childCount()) if row.child(i).text(0)=='Birthday Cupcake').setSelected(True)
        dialog.target.setCurrentIndex(dialog.target.findData(next(i for i,x in enumerate(dialog.wheres) if x[1]==new)));dialog.move_button.click()
        self.assertIn('Birthday Cupcake',[rows()[new].child(i).text(0) for i in range(rows()[new].childCount())])
        self.assertEqual(w.settings['inventory_plan'],dialog.options);self.assertEqual(w.inventory_snapshot({})['plan'],dialog.options)
        rows()[new].setCheckState(0,Qt.CheckState.Unchecked);self.app.processEvents();self.assertEqual(rows()[new].childCount(),0);self.assertIn('left alone',rows()[new].text(4))
        def pick(name):
            dialog.tree.clearSelection();next(c for r in rows().values() for c in [r.child(i) for i in range(r.childCount())] if c.text(0)==name).setSelected(True)
        dialog.reset();self.assertEqual(w.settings['inventory_plan'],{});pick('Weapons');dialog.home.setCurrentIndex(1);dialog.change_home(1);self.assertEqual(list(w.settings['inventory_plan']['homes']),['Weapons'])
        self.assertTrue(dialog.delete_button.isHidden());pick('Birthday Cupcake');dialog.doom_button.click()
        self.assertEqual(dialog.tree.topLevelItem(0).text(0),'To be deleted');self.assertFalse(dialog.delete_button.isHidden());self.assertFalse(w.inventory_jobs.jobs)
        from qt_app import DeleteItemsDialog
        with patch.object(DeleteItemsDialog,'exec',lambda d:0):dialog.delete_marked()
        self.assertFalse(w.inventory_jobs.jobs)
        with patch.object(DeleteItemsDialog,'exec',lambda d:1):dialog.delete_marked()
        self.assertEqual([(j['kind'],sum(i['quantity'] for i in j['items'])) for j in w.inventory_jobs.jobs],[('delete',298)])
        dialog.reset();self.assertEqual(w.settings['inventory_plan'],{})

    def test_open_spaces_are_used_by_hand_or_by_themselves(self):
        from qt_app import OrganizeDialog,QtDialogs
        w=self.window;self.write_snapshots(w);run=w.layout_run;pane=self.show_inventory(w);dialog=OrganizeDialog(pane);self.addCleanup(dialog.close)
        self.assertIn('Open spaces',dialog.spaces.text());self.assertFalse(dialog.auto.isChecked());self.assertEqual(w.spaces_limit(),0)
        self.assertIn('Defrag',dialog.windowTitle());dialog.limit.setValue(20);dialog.auto.setChecked(True);self.assertEqual(w.spaces_limit(),20);self.assertEqual(w.inventory_snapshot({})['spaces'],20)
        self.assertFalse(w.inventory_spaces(-1));self.assertFalse(w.inventory_spaces('5'))
        goal={'kinds':{},'places':{'Character One':{}},'mains':{},'hidden':[],'crafters':[]};found={'goal':goal,'slots':5,'open':{}}
        with patch.object(w,'open_spaces',lambda every=False:({},found)):
            run.next_look=0;run.look_for_open_spaces();self.assertFalse(run.running())  # the bot is off: it is not started for this
            key='Character One';w.sessions[key]={'process':FakeOwnedProcess(None),'phase':'done','stopping':False,'character':key}
            for command,paused in (('',False),('Paused',True)):  # the hub just started and does not know yet, or it is paused: left alone
                w.tree.set(key,'command',command);(w.paused_accounts.add if paused else w.paused_accounts.discard)(key);run.next_look=0;run.look_for_open_spaces();self.assertFalse(run.running())
            w.paused_accounts.discard(key);w.tree.set(key,'command','Running')
            with patch.object(w,'account_busy',lambda key:True):
                run.data={'state':'stopped','goal':goal};run.next_look=0;run.look_for_open_spaces();self.assertEqual(run.data['state'],'stopped')
                run.data={};run.next_look=0;run.look_for_open_spaces();self.assertTrue(run.running() and run.data['auto'])
                run.data={};run.next_look=0;run.look_for_open_spaces();self.assertFalse(run.running())  # not again right away
            w.sessions.clear();w.tree.set(key,'command','')
        # The Organize button: loose items on the main character go to whoever collects them; pressed again it stops.
        for path in (w.exe.parent/'Log').glob('inv_*.tsv'):path.write_bytes(path.read_bytes().replace(b'10:00:00\t5\r\n',b'10:00:00\t5\t45\t0\r\n'))
        run.data={};pane.poll();asked=[]
        with patch.object(QtDialogs,'askyesno',lambda title,text,**k:asked.append(text)):pane.organize_button.click()
        self.assertIn('Mule Two: ',asked[0]);self.assertFalse(run.running())
        with patch.object(QtDialogs,'askyesno',lambda *a,**k:True):pane.organize_button.click()
        self.assertTrue(run.running());self.assertFalse(run.data['auto']);pane.poll();self.assertEqual(pane.organize_button.text(),'Stop Organizing');self.assertFalse(pane.organizing.isHidden())
        pane.organize_button.click();self.assertFalse(run.running());pane.poll();self.assertEqual(pane.organize_button.text(),'Organize')
        run.data={};dialog.auto.setChecked(False);self.assertEqual(w.spaces_limit(),0)

    def test_ignored_characters_are_left_alone(self):
        from PySide6.QtWidgets import QDialog
        from qt_app import IgnoredCharactersDialog,OrganizeDialog
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w);mule=['Character One','Mule Two'];w.inventory_characters([mule]);pane.poll()
        dialog=IgnoredCharactersDialog(pane);self.addCleanup(dialog.close);self.assertEqual(dialog.list.count(),1);self.assertIn('off the Stored list',dialog.list.item(0).text())
        dialog.list.item(0).setSelected(True);dialog.remove_button.click();self.assertEqual((dialog.list.count(),dialog.away(),dialog.options()['use']),(0,[],[]))
        w.inventory_characters([]);pane.poll()
        def add(dialog):
            dialog.choice.setCurrentIndex(dialog.choice.findText('Mule Two',__import__('PySide6.QtCore',fromlist=['Qt']).Qt.MatchFlag.MatchContains));dialog.add_button.click();return QDialog.DialogCode.Accepted
        with patch.object(IgnoredCharactersDialog,'exec',add):pane.ignore_button.click()
        self.assertEqual(w.settings['inventory_plan']['use'],[[*mule,False]]);self.assertIn('1 character(s)',pane.hint.text())
        preview=OrganizeDialog(pane);self.addCleanup(preview.close);self.assertFalse(preview.plan['characters'][tuple(mule)]['used']);self.assertFalse(w.open_spaces(True)[1]['moves'])

    def test_characters_can_be_left_out_of_list_and_plan(self):
        from PySide6.QtCore import Qt
        from PySide6.QtWidgets import QDialog
        from qt_app import ListedCharactersDialog,OrganizeDialog
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w);pane.set_checked([self.stored_row(pane,'Birthday Cupcake')],True)
        def untick(dialog):
            for i,where in enumerate(dialog.wheres):dialog.list.item(i).setCheckState(Qt.CheckState.Unchecked if where[1]=='Mule Two' else Qt.CheckState.Checked)
            return QDialog.DialogCode.Accepted
        with patch.object(ListedCharactersDialog,'exec',untick):pane.characters_button.click()
        self.assertEqual(w.settings['inventory_away'],[['Character One','Mule Two']]);self.assertEqual(self.stored_row(pane,'Birthday Cupcake').text(1),'290 (1 stack)')
        self.assertIn('1 character(s) left out',pane.count.text());self.assertEqual(len(pane.checked),2)
        dialog=OrganizeDialog(pane);self.addCleanup(dialog.close);self.assertNotIn('Mule Two',[x[1] for x in dialog.wheres])
        pane.show_hidden.setChecked(True);self.assertEqual(self.stored_row(pane,'Birthday Cupcake').text(1),'293 (1 stack)')
        for bad in ('x',[['a']],[['a','@storage']]):self.assertFalse(w.inventory_characters(bad))

    def test_registered_traders_reach_the_bots(self):
        w=self.window;path=w.exe.parent/'Config'/'traders.txt';self.assertFalse(path.exists())
        self.assertIn('friend list',w.save_traders(['Taco','Friend Bank'])['message']);self.assertEqual(path.read_bytes(),b'Taco\r\nFriend Bank\r\n')
        path.unlink();w.inventory_scan(['Character One']);w.launch=lambda names:None;w.inventory_jobs.next_tick=0;w.inventory_jobs.tick();self.assertTrue(path.exists())
        w.save_traders([]);self.assertEqual(path.read_bytes(),b'')

    def test_trade_requests_by_whisper(self):
        w=self.window;self.write_snapshots(w);desk=w.desk;jobs=w.inventory_jobs;key='Character One';log=w.exe.parent/'Log';config=w.exe.parent/'Config'
        reply=config/'tradereply_Character One.tsv'
        def ask(text,sender='Taco Alt',trader='Taco',bot=key,age=0):
            path=log/('tradereq_'+bot+'__1.tsv');path.write_text(sender+'\t'+trader+'\t'+text)
            if age:os.utime(path,(time.time()-age,)*2)
            desk.next_tick=0;desk.tick();self.assertFalse(path.exists());return reply.read_text() if reply.exists() else ''
        def sent():reply.unlink();desk.next_tick=0;desk.tick()
        w.save_traders(['Taco']);self.assertEqual(ask('Trade me 1 cupcake'),'')  # nobody takes requests yet
        self.assertFalse(w.save_traders(['Taco'],'Nobody'));w.save_traders(['Taco'],key)
        self.assertEqual((config/'tradedesk.txt').read_text().split('\n')[0],key);self.assertEqual(w.inventory_snapshot({})['desk'],key)
        self.assertEqual(ask('Trade me 1 cupcake',trader='Stranger'),'');self.assertEqual(ask('Trade me 1 cupcake',bot='Else'),'');self.assertEqual(ask('Trade me 1 cupcake',age=500),'')
        self.assertIn('Taco Alt\tOnly 1 full stack of Birthday Cupcake available',ask('trade me 7 cupcakes'));sent();self.assertFalse(jobs.jobs)
        self.assertIn('No full stacks of Slice of Pumpkin Pie available',ask('Trade me 7 pie'));sent()
        self.assertIn('is not a consumable',ask('Trade me 7 shields'));sent();self.assertIn('for example',ask('trade me'));sent();self.assertFalse(jobs.jobs)
        jobs.add('scan',key);self.assertIn('Meet Great Temple of Balthazar Int and trade Character One in about 4 minutes',ask('Trade me 1 bday').replace('\nTaco Alt\t',' '))
        self.assertEqual([j['kind'] for j in jobs.jobs],['scan']);desk.next_tick=0;desk.tick();self.assertEqual(len(jobs.jobs),1)  # the answer is not sent yet
        sent();self.assertEqual([j['kind'] for j in jobs.jobs],['trade','scan']);job=jobs.jobs[0]
        self.assertEqual((job['partner'],job['district'],[(i['who'],i['quantity']) for i in job['items']]),('Taco',[-2,0,1],[(key,250)]))
        self.assertIn('No full stacks',ask('Trade me 1 cupcake'))  # promised already
        sent();jobs.jobs.clear();self.assertIn('trade Character One in about 1 minute. I accept everything',ask('take this stuff').replace('\nTaco Alt\t',' '));sent()
        self.assertEqual([(j['kind'],j['account'],j['partner'],j['items']) for j in jobs.jobs],[('collect',key,'Taco',[])])
        jobs.jobs.clear();self.assertIn('trade Character One in about',ask('Take this One').replace('\nTaco Alt\t',' '));sent();self.assertEqual([j['account'] for j in jobs.jobs],[key])
        jobs.jobs.clear();self.assertIn('I do not know "fifty". You can say: Take this Character',ask('take this Fifty').replace('\nTaco Alt\t',' '));sent();self.assertFalse(jobs.jobs)
        with patch.object(w,'inventory_now',lambda:{}):self.assertIn('Character One has no room',ask('take this character one').replace('\nTaco Alt\t',' '))
        sent();self.assertFalse(jobs.jobs)
        jobs.jobs.clear();words=ask('trade me 1 cupcake, 7 pie, 2 shields').replace('\nTaco Alt\t',' ');self.assertIn('"shields" is not a consumable I have. No full stacks of Slice of Pumpkin Pie available. Nothing is traded yet',words);sent();self.assertFalse(jobs.jobs)
        self.assertIn('Only 1 full stack',ask('trade me 1 cupcake and 1 bday'));sent();self.assertFalse(jobs.jobs)  # the same item twice counts together
        mule=log/'inv_Character One__Mule Two.tsv';old=mule.read_bytes();cake=next(l for l in (log/'inv_Character One__Character One.tsv').read_text().splitlines() if '\t250\t' in l and 'Cupcake' in l)
        mule.write_bytes(old+(cake.replace('Birthday Cupcake','Golden Egg').replace('\t'+cake.split('\t')[2]+'\t','\t99999\t')+'\r\n').encode())
        self.assertIn('trade Character One, then Mule Two in about 1 minute',ask('Trade me 1 cupcake, 1 egg').replace('\nTaco Alt\t',' '));sent()
        self.assertEqual([(j['kind'],[(i['who'],i['quantity'],i['name']) for i in j['items']]) for j in jobs.jobs],[('trade',[(key,250,'Birthday Cupcake'),('Mule Two',250,'Golden Egg')])]);jobs.jobs.clear();mule.write_bytes(old)
        mule.write_bytes(old+cake.replace('Birthday Cupcake','Jadeite Summoning Stone').replace('\t'+cake.split('\t')[2]+'\t','\t30966\t').replace('\t250\t','\t50\t').encode()+b'\r\n')
        self.assertIn('Only 50 Turtle Stones available',ask('Trade me 60 turtle'));sent();self.assertIn('Only 50 Turtle Stones available',ask('Trade me a stack of turtles'));sent();self.assertFalse(jobs.jobs)
        self.assertIn('trade Character One, then Mule Two in',ask('Trade me 1 cupcake, 20 turtle').replace('\nTaco Alt\t',' '));sent()
        self.assertEqual([(i['who'],i['quantity'],i['name']) for i in jobs.jobs[0]['items']],[(key,250,'Birthday Cupcake'),('Mule Two',20,'Jadeite Summoning Stone')])
        self.assertIn('Only 30 Turtle Stones available',ask('Trade me 31 turtle'));sent();jobs.jobs.clear();mule.write_bytes(old)  # 20 are promised
        for full,model,short in (('Seal of the Dragon Empire','30211','seals'),('Imperial Guard Reinforcement Order','30210','guards')):
            mule.write_bytes(old+cake.replace('Birthday Cupcake',full).replace('\t'+cake.split('\t')[2]+'\t','\t'+model+'\t').encode()+b'\r\n')
            self.assertIn('Only 1 full stack of '+full+' available',ask('Trade me 2 '+short));sent();self.assertIn('trade Mule Two in',ask('Trade me 1 '+short).replace('\nTaco Alt\t',' '));sent()
            self.assertEqual([(i['who'],i['quantity'],i['name']) for i in jobs.jobs[0]['items']],[('Mule Two',250,full)]);jobs.jobs.clear()
        mule.write_bytes(old)
        w.save_traders(['Taco']);self.assertEqual(w.trade_desk(),key);w.save_traders([],'');self.assertEqual((config/'tradedesk.txt').read_bytes(),b'')
        from qt_app import RegisteredTradersDialog
        dialog=RegisteredTradersDialog(None,['Taco'],[],[('a','Account 1'),('b','Account 2')],'b');self.assertEqual(dialog.desk.currentData(),'b')

    def amounts_inventory(self):
        w=self.window;self.write_snapshots(w);log=w.exe.parent/'Log'
        line=lambda slot,model,rarity,n,name:'\t'.join(map(str,(1,slot,model,9,rarity,n,0,0x80001,0,0,'',name,'')))+'\r\n'
        path=log/'inv_Character One__Mule Two.tsv'
        path.write_bytes(path.read_bytes()+''.join((line(2,22269,2621,250,'Birthday Cupcake'),line(3,22269,2621,250,'Birthday Cupcake'),line(4,30966,2624,50,'Jadeite Summoning Stone'))).encode())
        pane=self.show_inventory(w);pane.stored.expandAll();rows={}
        def walk(row):
            rows[row.text(0) or row.text(2)]=row
            for i in range(row.childCount()):walk(row.child(i))
        for i in range(pane.stored.topLevelItemCount()):walk(pane.stored.topLevelItem(i))
        return w,pane,rows

    def test_free_spaces_of_the_storage_characters(self):
        w=self.window;self.write_snapshots(w);path=w.exe.parent/'Log'/'inv_Character One__Mule Two.tsv';path.write_bytes(path.read_bytes().replace(b'10:00:00\t5\r\n',b'10:00:00\t5\t45\t0\r\n'))
        pane=self.show_inventory(w);self.assertEqual(pane.free.text(),'Free spaces: 44')  # not the main character, not the chest
        self.assertIn('Mule Two 44',pane.free.toolTip());self.assertNotIn('Character One 4',pane.free.toolTip())
        pane.plan_options={'use':[['Character One','Mule Two',False]]};pane.show_free();self.assertEqual(pane.free.text(),'Free spaces: 0')  # ignored

    def test_a_ticked_row_lets_you_choose_how_many(self):
        from PySide6.QtWidgets import QSpinBox
        w,pane,rows=self.amounts_inventory();field=lambda name:pane.stored.itemWidget(rows[name],1);cake='Birthday Cupcake';stone='Jadeite Summoning Stone'
        self.assertIsNone(field(cake));pane.set_checked([rows[cake],rows[stone],rows['Echovald Shield']],True)
        self.assertIsNone(field('Echovald Shield'));self.assertIsNone(field('Consumables'))
        self.assertEqual((field(cake).text(),field(cake).maximum(),field(stone).text(),field(stone).maximum()),('3 stacks + 43',4,'50',50))
        field(cake).setValue(2);self.assertEqual(field(cake).text(),'2 stacks')
        self.assertEqual({p[1]:p[2] for p in pane.ticked_places() if p[3]['name']==cake},{'Mule Two':500})  # one character has both
        self.assertEqual(len([s for s in pane.stored.findChildren(QSpinBox) if not s.isHidden()]),3)  # none stays behind
        self.assertEqual(field('Mule Two').text(),'2 stacks');field('Mule Two').setValue(1);self.assertEqual(field(cake).text(),'1 stack')
        spin=field(stone);spin.lineEdit().setText('20');spin.interpretText();self.assertEqual(spin.text(),'20')
        pane.refresh_stored();pane.poll();self.assertEqual(sorted(p[2] for p in pane.ticked_places()),[1,20,250])  # kept when the list is drawn again
        pane.trade_checked();self.assertFalse(pane.checked or pane.amounts)
        self.assertEqual({l['item']['name']:l['quantity'] for l in pane.lines.values()},{cake:250,stone:20,'Echovald Shield':1})
        spins={pane.trade.topLevelItem(i).text(0):pane.trade.itemWidget(pane.trade.topLevelItem(i),1) for i in range(3)}
        self.assertEqual((spins[cake].text(),spins[cake].maximum(),spins[stone].maximum()),('1 stack',3,50));spins[cake].setValue(3);self.app.processEvents()
        self.assertEqual(sorted(l['quantity'] for l in pane.lines.values()),[1,20,503]);spin=next(pane.trade.itemWidget(pane.trade.topLevelItem(i),1) for i in range(3) if pane.trade.topLevelItem(i).text(0)==cake)
        self.assertEqual(spin.text(),'2 stacks + 3');spin.interpretText();self.assertEqual(spin.text(),'2 stacks + 3')

    def stacks_inventory(self):
        """Bones on two accounts, both opened up."""
        w=self.window;self.write_snapshots(w);log=w.exe.parent/'Log'
        keys=list(w.account_characters);second=keys[1] if len(keys)>1 else None
        if second is None:
            second='Second One';w.account_characters[second]=[second,'Mule Six'];w.add_row(second)
        else:w.account_characters[second]=[second,'Mule Six']
        def bones(who,base,count,extra=0):
            rows=[(1,20+n,921,11,2621,250,0,0x80001,0,0,'','Bone','') for n in range(count)]+[(2,1,921,11,2621,extra,0,0x80001,0,0,'','Bone','')]*bool(extra)
            path=log/('inv_'+base+'__'+who+'.tsv');text=''.join('\t'.join(map(str,row))+'\r\n' for row in rows).encode()
            old=path.read_bytes() if path.exists() else (log/'inv_Character One__Mule Two.tsv').read_bytes().split(b'\r\n')[0].replace(b'Mule Two',who.encode())+b'\r\n'
            path.write_bytes(old+text)
        bones('Mule Two','Character One',3);bones('_storage','Character One',1,40);bones('Mule Six',second,9);bones(second,second,2)
        return w,self.show_inventory(w),second

    def test_stacks_of_an_item_are_chosen_for_all_accounts_together(self):
        from PySide6.QtTest import QTest
        from PySide6.QtCore import Qt
        w,pane,second=self.stacks_inventory();pane.search.setText('bone');pane.refresh_stored()
        row=lambda:self.stored_row(pane,'Bone');field=lambda:pane.stored.itemWidget(row(),1);picked=lambda:{p[1]:p[2] for p in pane.ticked_places()}
        self.assertIn('/',row().data(0,pane.CATEGORY));self.assertIsNone(field());pane.set_checked([row()],True)
        self.assertEqual((field().text(),field().maximum()),('15 stacks + 40',16));self.assertIsNone(pane.stored.itemWidget(self.stored_row(pane,'Materials'),1))
        field().setValue(9);self.assertEqual((picked(),field().text()),({'Mule Six':2250},'9 stacks'))  # one character has them all
        field().setValue(3);self.assertEqual(len(picked()),1);pane.refresh_stored();self.assertEqual(field().text(),'3 stacks')
        def type_in(spin,text):spin.lineEdit().selectAll();QTest.keyClicks(spin.lineEdit(),text);QTest.keyClick(spin.lineEdit(),Qt.Key.Key_Return)
        type_in(field(),'40 items');self.assertEqual((field().text(),sum(picked().values())),('40',40));type_in(field(),'2 + 10');self.assertEqual(sum(picked().values()),510)
        type_in(field(),'4');self.assertEqual(sum(picked().values()),1000)
        # The Trade pane shows one row for it and can still choose from every place.
        pane.trade_checked();self.assertEqual(pane.trade.topLevelItemCount(),1);spin=lambda:pane.trade.itemWidget(pane.trade.topLevelItem(0),1)
        self.assertEqual((spin().text(),spin().maximum(),len(pane.lines)),('4 stacks',16,1));self.assertIn('1 character, 1 trade.',pane.hint.text())
        spin().setValue(12);self.app.processEvents();self.assertEqual(sum(l['quantity'] for l in pane.lines.values()),3000);self.assertIn('2 characters, 3 trades.',pane.hint.text())
        top=pane.trade.topLevelItem(0);self.assertEqual(top.childCount(),len(pane.lines));child=top.child(0);self.assertTrue(child.text(1));before=len(pane.wants[next(iter(pane.wants))]['pool'])
        child.setSelected(True);pane.remove_selected();self.assertEqual(len(pane.wants[next(iter(pane.wants))]['pool']),before-1);self.assertLess(sum(l['quantity'] for l in pane.lines.values()),3000)
        spin().setValue(1);w.save_traders(['Pal']);pane.poll();pane.trader.setCurrentIndex(1)
        with patch('qt_app.QtDialogs.askyesno',return_value=True) as ask:pane.start_trade()
        self.assertIn('1 character(s), 1 trade(s)',ask.call_args[0][1]);self.assertEqual([[i['quantity'] for i in j['items']] for j in w.inventory_jobs.jobs],[[250]]);self.assertFalse(pane.lines or pane.wants)

    def test_assign_storage_window(self):
        from qt_app import AssignStorageDialog,OrganizeDialog
        from PySide6.QtCore import Qt
        w,pane,second=self.stacks_inventory();pane.search.setText('')
        self.assertFalse(pane.assignable_button.isEnabled());pane.set_checked([self.stored_row(pane,'Bone')],True);self.assertTrue(pane.assignable_button.isEnabled())
        pane.assignable_button.click();self.assertEqual(w.settings['inventory_plan']['custom'],['item:Bone']);self.assertIn('Added to Assign Storage: Bone.',pane.hint.text())
        pane.set_checked([self.stored_row(pane,'Bone')],True);pane.assignable_button.click();self.assertIn('Already on that list: Bone.',pane.hint.text())
        dialog=AssignStorageDialog(pane);labels=lambda:[dialog.choices.item(i).text() for i in range(dialog.choices.count())];stores=lambda:[dialog.list.item(i).text() for i in range(dialog.list.count())]
        self.assertTrue(any(t.startswith('Birthday Cupcake') for t in labels()));self.assertTrue(any(t.startswith('Shields') for t in labels()));self.assertTrue(labels()[-1].endswith('added'))
        def pick(view,*names):
            for i in range(view.count()):view.item(i).setSelected(view.item(i).text().split('  (')[0] in names)
        dialog.characters.setCurrentRow(dialog.everyone.index((next(iter(w.account_characters)),'Mule Two')))
        pick(dialog.choices,'Shields','Bone','Tomes');dialog.add_button.click();self.assertEqual(sorted(stores()),['Bone','Shields','Tomes'])
        pick(dialog.list,'Bone')
        for _ in range(3):dialog.up_button.click()
        self.assertEqual(stores()[0],'Bone');pick(dialog.list,'Tomes');dialog.take_button.click();self.assertEqual(stores(),['Bone','Shields']);self.assertIn('Bone, Shields',dialog.characters.currentItem().text())
        pick(dialog.choices,'Shields');self.assertFalse(dialog.forget_button.isEnabled())
        with patch.object(AssignStorageDialog,'exec',return_value=1),patch('qt_app.AssignStorageDialog',return_value=dialog) as cls:pane.assign_button.click()
        saved=w.settings['inventory_plan'];self.assertEqual(saved['storage'][0][1:],['Mule Two',['item:Bone','type:Shield']]);self.assertEqual(saved['custom'],['item:Bone'])
        preview=OrganizeDialog(pane);notes=' '.join(preview.tree.topLevelItem(i).text(4) for i in range(preview.tree.topLevelItemCount()));self.assertIn('assigned: Bone',notes)
        preview.reset();self.assertEqual(w.settings['inventory_plan']['storage'],saved['storage'])  # only the preview's own changes go
        again=AssignStorageDialog(pane);pick(again.choices,'Bone');self.assertTrue(again.forget_button.isEnabled());again.forget_button.click()
        self.assertEqual((again.options()['custom'],again.options()['storage'][0][2]),([],['type:Shield']))
        pane.plan_options={**pane.plan_options,'use':[[next(iter(w.account_characters)),'Mule Two',False]]};self.assertIn('(ignored)',' '.join(AssignStorageDialog(pane).characters.item(i).text() for i in range(4)))

    def test_expand_all_and_collapse_all(self):
        w,pane,second=self.stacks_inventory();tree=pane.stored
        def rows():
            found=[]
            def walk(row):
                for i in range(row.childCount()):
                    child=row.child(i);walk(child)
                    if child.childCount():found.append(child.isExpanded())
            walk(tree.invisibleRootItem());return found
        self.assertFalse(any(rows()));pane.expand_button.click();self.assertGreater(len(rows()),3);self.assertTrue(all(rows()))
        pane.refresh_stored();self.assertTrue(all(rows()))  # new data keeps it open
        bone=self.stored_row(pane,'Bone');pane.set_checked([bone],True);self.assertIsNotNone(tree.itemWidget(bone.child(0),1))
        pane.collapse_button.click();self.assertFalse(any(rows()));pane.refresh_stored();self.assertFalse(any(rows()));self.assertTrue(pane.checked)

    def test_two_items_share_the_character(self):
        w,pane,second=self.stacks_inventory();pane.search.setText('');pane.refresh_stored()
        pane.set_checked([self.stored_row(pane,'Birthday Cupcake')],True);pane.trade_checked();self.assertIn('Mule Two',{l['who'] for l in pane.lines.values()})
        bone=self.stored_row(pane,'Bone');pane.set_checked([bone],True);pane.trade_checked()
        want=next(want for want in pane.wants.values() if want['item']['name']=='Bone');want['amount']=500;pane.plan_trade()
        self.assertEqual({l['who'] for l in pane.lines.values() if l['item']['name']=='Bone'}-{'@storage'},{'Mule Two'})

    def test_custom_trader_for_one_trade(self):
        w,pane,rows=self.amounts_inventory();w.save_traders(['Taco']);pane.poll();stone='Jadeite Summoning Stone'
        self.assertTrue(pane.custom.isHidden());pane.trader.setCurrentIndex(pane.trader.count()-1);self.assertFalse(pane.custom.isHidden())
        with patch('qt_app.QtDialogs.askyesno',return_value=True) as ask:
            pane.set_checked([rows[stone]],True);pane.stored.itemWidget(rows[stone],1).setValue(20);pane.trade_checked()
            pane.start_trade();self.assertIn('Type the character',pane.hint.text());pane.custom.setText('x9');pane.start_trade();self.assertIn('not a valid',pane.hint.text());ask.assert_not_called()
            pane.custom.setText(' some  Friend ');pane.start_trade();self.assertIn('20 × '+stone,ask.call_args[0][1]);self.assertIn('Only the character some Friend',ask.call_args[0][1])
        job=w.inventory_jobs.jobs[0];self.assertEqual((job['partner'],job['once'],job['items'][0]['quantity'],job['items'][0]['stacks']),('some Friend',True,20,False))
        self.assertEqual((pane.lines,pane.custom.text(),pane.trader.currentIndex(),w.registered_traders()),({},'',0,['Taco']))
        pane.poll();self.assertEqual(pane.activity.topLevelItem(0).text(2),'Trade 20 × '+stone+' to some Friend')
        items=[dict(job['items'][0],account='Character One')];w.inventory_trade('taco',[0,0,1],items,True);self.assertEqual((w.inventory_jobs.jobs[1]['partner'],'once' in w.inventory_jobs.jobs[1]),('Taco',False))
        self.assertIn('itself',w.inventory_trade('mule two',[0,0,1],items,True)['message']);self.assertIn('not a registered',w.inventory_trade('Some Friend',[0,0,1],items)['message'])

    def test_a_trade_that_is_not_completed_is_cleared_for_all_accounts(self):
        jobs=self.window.inventory_jobs
        for account,batch in (('Character One','a'),('B','a'),('C','b')):jobs.add('trade',account,partner='Pal',district=[0,0,1],items=[],batch=batch)
        first,second,third=jobs.jobs;first['errors']=['Pal did not complete the trade with Character One'];jobs.finish(first,'failed','Traded 0 of 1 items to Pal')
        self.assertEqual([j['state'] for j in (first,second,third)],['failed','cancelled','queued']);self.assertIn('Cleared',second['text'])
        third['errors']=['X was not found where the last scan saw it'];fourth=jobs.add('trade','D',partner='Pal',district=[0,0,1],items=[],batch='b');jobs.finish(third,'partial','')
        self.assertEqual(jobs.jobs[-1]['state'],'queued')

    def test_all_accounts_of_a_player_trade_stop_at_once(self):
        w=self.window;jobs=w.inventory_jobs;w.rows={**w.rows,**{k:w.rows['Character One'] for k in 'ABCD'}};started=[];w.tree.set=lambda *a:''
        jobs.watch=lambda job:None;jobs.start=lambda job:(started.append((job['account'],job['kind'])),job.update(state='starting',base=job['account']))
        def tick():jobs.next_tick=0;jobs.tick();done=started[:];started.clear();return done
        trade=dict(partner='Pal',district=[0,0,1],items=[],batch='x')
        jobs.add('scan','D');jobs.add('scan','A');jobs.add('delete','C',items=[]);jobs.jobs[2]['state']='running'
        for account in 'ABC':jobs.add('trade',account,**trade)
        self.assertEqual(tick(),[('A','trade'),('B','trade'),('D','scan')])  # a player does not wait for scans; C is busy
        jobs.jobs[2]['state']='done';jobs.jobs[3]['state']='running';self.assertEqual(tick(),[('C','trade')])
        for job in jobs.jobs:job['state']='done'
        jobs.add('move','A',items=[]);jobs.add('trade','A',**trade);self.assertEqual([s[1] for s in tick()],['move'])  # what else was asked of the account before stays first

    def test_a_farming_bot_leaves_its_run_for_every_job_without_a_restart(self):
        w=self.window;key='Character One';jobs,scan,tick,requests=self.inventory_job(True);self.assertIn('\nnow\t1',jobs.file(scan).read_text());jobs.finish(scan,'done','x')
        trade=dict(partner='Pal',district=[0,0,1],items=[],batch='x')
        for details in (('trade',trade),('collect',dict(partner='Pal',district=[0,0,1],items=[],request=True)),('delete',dict(items=[])),('move',dict(items=[])),('hold',{}),('receive',dict(partner='Pal',district=[0,0,1],items=[]))):
            jobs.add(details[0],key,**details[1]);tick();job=jobs.unfinished()[0];path=jobs.file(job)
            self.assertEqual((job['state'],job['after'],requests),('starting','farm',[]));self.assertIn('\nnow\t1',path.read_text())
            path.unlink();(w.exe.parent/'Log').mkdir(exist_ok=True);status=w.exe.parent/'Log'/'invjob_Character One.status'
            status.write_text('id\t'+job['id']+'\nstate\trunning\ntext\twaits\n');tick();self.assertEqual((job['state'],job['text']),('running','waits'))
            status.write_text('id\t'+job['id']+'\nstate\tdone\ntext\tTraded\n');tick();self.assertEqual((job['state'],requests),('done',[]))
        # A paused bot does it from where it stands and is paused again. One that does not react is restarted, as before.
        w.paused_accounts.add(key);jobs.add('trade',key,**trade);tick();job=jobs.unfinished()[0];self.assertEqual((job['after'],requests),('pause',[]))
        job['started']-=jobs.TAKE_SECONDS+1;tick();self.assertEqual(requests,[]);old=time.time()-jobs.TAKE_SECONDS-1;os.utime(jobs.file(job),(old,old));tick()  # a bot that is only busy touches the file
        self.assertEqual([r[:2] for r in requests],[('restart',key)]);self.assertNotIn('\nnow\t',jobs.file(job).read_text());self.assertEqual(job['state'],'starting')

    def test_a_failed_trade_calls_the_waiting_accounts_off(self):
        w=self.window;jobs=w.inventory_jobs;config=w.exe.parent/'Config';config.mkdir(exist_ok=True)
        for account in ('Character One','B','C'):jobs.add('trade',account,partner='Pal',district=[0,0,1],items=[],batch='x')
        first,second,third=jobs.jobs;first.update(state='running',base='Character One');second.update(state='running',base='B');third.update(state='starting',base='C')
        jobs.file(third).write_text('job');w.sessions['Character One']={'process':FakeOwnedProcess(None),'stopping':False}
        (w.exe.parent/'Log').mkdir(exist_ok=True)
        (w.exe.parent/'Log'/'invjob_Character One.status').write_text('id\t'+first['id']+'\nstate\trunning\ntext\tgave up\nerror\tPal did not complete the trade with Character One\n')
        jobs.watch(first);self.assertEqual(first['state'],'running')  # it still walks back to its farming character
        self.assertEqual(jobs.file(second,'.cancel').read_text(),second['id']);self.assertFalse(jobs.file(third).exists())
        self.assertEqual((third['state'],third['text']),('cancelled','Cleared: Pal did not complete the trade'))
        jobs.finish(second,'cancelled','Traded 0 of 1 items to Pal');self.assertEqual(second['text'],'Cleared: Pal did not complete the trade')

    def test_registered_traders_change_at_once_and_in_order(self):
        from qt_app import RegisteredTradersDialog
        calls=[];dialog=RegisteredTradersDialog(None,['Taco'],[],[('a','Account 1')],'a',lambda names,desk,done:calls.append((names,desk,done)))
        def add(name):dialog.name.setCurrentText(name);dialog.add()
        add('Sina');add('Sina');add('Bad1');self.assertEqual([c[:2] for c in calls],[(['Taco','Sina'],'a')])
        add('Second One');dialog.list.item(0).setSelected(True);dialog.remove();self.assertEqual(len(calls),1)  # waits for the first answer
        calls[0][2]('saved');self.assertEqual(calls[1][:2],(['Sina','Second One'],'a'));calls[1][2]('all saved');self.assertEqual((len(calls),dialog.problem.text()),(2,'all saved'))
        dialog.remove();self.assertEqual(len(calls),2)  # nothing chosen
        w=self.window;pane=self.show_inventory(w)
        with patch.object(RegisteredTradersDialog,'exec',lambda d:(d.name.setCurrentText('Sina'),d.add())):pane.edit_traders()
        self.assertEqual(w.registered_traders(),['Sina']);self.assertEqual((w.exe.parent/'Config'/'traders.txt').read_bytes(),b'Sina\r\n')

    def test_inventory_same_names_fold_into_one_row_that_opens_to_the_mods(self):
        w=self.window;self.write_snapshots(w);path=w.exe.parent/'Log'/'inv_Character One___storage.tsv'
        row='\t'.join(map(str,(8,1,781,24,2624,1,0,1,0,0,'0A289827020088200A0318210810B8A761010824000000C0','Echovald Shield of Fortitude','')))+'\r\n'
        path.write_bytes(path.read_bytes()+row.encode());pane=self.show_inventory(w)
        folder=next(pane.stored.topLevelItem(i) for i in range(pane.stored.topLevelItemCount()) if pane.stored.topLevelItem(i).text(0)=='Echovald Shield')
        self.assertEqual([folder.text(c) for c in range(3)],['Echovald Shield','2','2 places']);self.assertFalse(folder.isExpanded())
        details=[folder.child(i).text(4) for i in range(folder.childCount())]
        self.assertTrue(any('vs. Demons' in d for d in details) and any('vs. Cold damage' in d for d in details))
        self.assertEqual({d.split('  ·  ')[-1] for d in details},{'Armor 16'});self.assertEqual({d.split('  ·  ')[0] for d in details},{'Req. 9 Tactics','Req. 10 Leadership'})
        folder.setExpanded(True);pane.refresh_stored()
        folder=next(pane.stored.topLevelItem(i) for i in range(pane.stored.topLevelItemCount()) if pane.stored.topLevelItem(i).text(0)=='Echovald Shield')
        self.assertTrue(folder.isExpanded());pane.add_items([folder]);self.assertFalse(pane.lines)
        pane.add_items([folder.child(1)]);self.assertEqual(len(pane.lines),1)
        pane.search.setText('armor 16 echovald');pane.refresh_stored();self.assertTrue(pane.stored.topLevelItem(0).child(0).text(4).startswith('Armor 16'))
        pane.search.setText('demon echovald');pane.refresh_stored();self.assertEqual(pane.stored.topLevelItem(0).childCount(),0)

    def test_inventory_trade_needs_a_registered_trader_on_another_account(self):
        from PySide6.QtCore import QMimeData,QPointF,Qt
        from PySide6.QtGui import QDropEvent
        w=self.window;self.write_snapshots(w);pane=self.show_inventory(w)
        with patch('qt_app.QtDialogs.askyesno',return_value=True) as ask:
            pane.search.setText('');pane.refresh_stored();pane.stored.expandAll();pane.stored.selectAll()
            event=QDropEvent(QPointF(5,5),Qt.DropAction.CopyAction,QMimeData(),Qt.MouseButton.LeftButton,Qt.KeyboardModifier.NoModifier)
            with patch.object(QDropEvent,'source',return_value=pane.stored):pane.trade.dropEvent(event)
            self.assertEqual(sorted(l['quantity'] for l in pane.lines.values()),[1,3,40,250])
            self.assertNotIn('Worn Shield',[l['item']['name'] for l in pane.lines.values()])
            pane.start_trade();ask.assert_not_called();self.assertFalse(w.inventory_jobs.jobs)
            for name,problem in (('Bank Three','itself'),('Friend Bank','')):
                w.save_traders([name]);pane.poll();pane.trader.setCurrentIndex(1);pane.start_trade()
                self.assertEqual(bool(w.inventory_jobs.jobs),not problem,pane.hint.text())
        job=w.inventory_jobs.jobs[0]
        self.assertEqual((job['partner'],job['district'],len(job['items'])),('Friend Bank',[0,0,1],4));self.assertFalse(pane.lines)
        self.assertIn('not a registered',w.inventory_trade('Stranger',[0,0,1],job['items'])['message'])
        too_many=dict(job['items'][0],account='Character One',quantity=9999)
        self.assertNotIn('queued',w.inventory_trade('Friend Bank',[0,0,1],[too_many]))
        for bad in ([9,9,1],[0,0,500],'x'):self.assertFalse(w.inventory_trade('Friend Bank',bad,[too_many]))
        self.assertFalse(w.save_traders(['bad\tname']))

    def inventory_job(self,running,paused=False):
        """A queued scan, taken through its start. Returns the queue, the job and a function that ticks it."""
        w=self.window;key='Character One';requests=[];w.requests=Mock(put=requests.append);jobs=w.inventory_jobs
        session=lambda:{'process':FakeOwnedProcess(None),'phase':'done','stopping':False,'character':key}
        if running:w.sessions[key]=session()
        if paused:w.paused_accounts.add(key)
        def launch(names):w.sessions[key]=session()
        w.launch=launch;w.inventory_scan([key])
        def tick():jobs.next_tick=0;jobs.tick()
        tick();return jobs,jobs.jobs[0],tick,requests
    def bot_says(self,job,state,text='x'):
        (self.window.exe.parent/'Log').mkdir(exist_ok=True)
        (self.window.exe.parent/'Log'/'invjob_Character One.status').write_text('id\t'+job['id']+'\nstate\t'+state+'\ntext\t'+text+'\n')

    def test_inventory_job_interrupts_a_farming_bot_and_lets_it_go_on(self):
        jobs,job,tick,requests=self.inventory_job(True);path=self.window.exe.parent/'Config'/'invjob_Character One.tsv'
        self.assertEqual(requests,[]);self.assertIn('after\tfarm',path.read_text())
        session=self.window.sessions['Character One'];session.update(stopping=True,auto_restart=True);tick();self.assertEqual(job['state'],'starting')
        session.update(stopping=False,auto_restart=False,auto_restart_at=1);tick();self.assertEqual(job['state'],'starting')
        session['auto_restart_at']=None;path.unlink();self.bot_says(job,'running','Reading Mule Two');tick()
        self.assertEqual((job['state'],job['text']),('running','Reading Mule Two'))
        self.bot_says(job,'done','Scanned 3 characters');tick()
        self.assertEqual(job['state'],'done');self.assertEqual(requests,[]);self.assertFalse(session['stopping'])
        from qt_app import InventoryQueue
        self.assertEqual(InventoryQueue(self.window).jobs[0]['state'],'done')

    def test_inventory_job_survives_the_gap_of_a_relaunch(self):
        jobs,job,tick,requests=self.inventory_job(True);path=self.window.exe.parent/'Config'/'invjob_Character One.tsv';session=self.window.sessions['Character One']
        session['process'].alive=False;tick();self.assertEqual(job['state'],'starting')  # the old bot ended, the relaunch is not noted yet
        old=dict(session);session.clear();tick();self.assertEqual(job['state'],'starting');session.update(old)
        session['process'].alive=True;tick();self.assertFalse(jobs.gone);self.assertTrue(path.exists())
        session['process'].alive=False;tick();jobs.gone[job['id']]-=jobs.GONE_SECONDS;tick();self.assertEqual((job['state'],path.exists(),jobs.gone),('failed',False,{}))

    def test_take_this_starts_next_to_other_jobs(self):
        w=self.window;jobs=w.inventory_jobs;w.rows={**w.rows,**{k:w.rows['Character One'] for k in ('B','C')}};started=[];w.tree.set=lambda *a:''
        jobs.watch=lambda job:None;jobs.start=lambda job:(started.append((job['account'],job['kind'])),job.update(state='running',base=job['account']))
        def tick():jobs.next_tick=0;jobs.tick();done=started[:];started.clear();return done
        jobs.add('move','B');jobs.add('receive','B',pair='p');jobs.add('trade','C',pair='p');self.assertEqual(tick(),[('B','move')])
        jobs.add('collect','C',request=True,items=[]);self.assertEqual(tick(),[('C','collect')])  # at once
        jobs.add('collect','B',request=True,items=[]);self.assertEqual(tick(),[])  # one job per account
        for job in jobs.jobs:
            if job['kind']=='move':job['state']='done'
        self.assertEqual(tick(),[('B','collect')])
        for job in jobs.jobs:
            if job['account']=='B' and job['kind']=='collect':job['state']='done'
        self.assertEqual(tick(),[])  # both sides of a trade wait until both are free
        for job in jobs.jobs:
            if job['kind']=='collect':job['state']='done'
        self.assertEqual(sorted(tick()),[('B','receive'),('C','trade')])

    def test_accounts_delete_at_the_same_time(self):
        w=self.window;jobs=w.inventory_jobs;w.rows={**w.rows,**{k:w.rows['Character One'] for k in 'ABC'}};started=[]
        jobs.watch=lambda job:None;jobs.start=lambda job:(started.append((job['account'],job['kind'])),job.update(state='running',base=job['account']))
        def tick():jobs.next_tick=0;jobs.tick();done=started[:];started.clear();return done
        jobs.add('scan','A');jobs.add('delete','A',items=[]);jobs.add('delete','B',items=[]);jobs.add('delete','C',items=[]);jobs.add('delete','C',items=[])
        self.assertEqual(tick(),[('B','delete'),('C','delete'),('A','scan')]);self.assertEqual(tick(),[])
        for job in jobs.jobs:
            if job['state']=='running':job['state']='done'
        self.assertEqual(tick(),[('A','delete'),('C','delete')])  # after what was queued before it, one job per account

    def test_a_hub_restart_during_a_relaunch_starts_the_job_over(self):
        from qt_app import InventoryQueue
        jobs,job,tick,requests=self.inventory_job(True);w=self.window;self.assertEqual((job['state'],job['after']),('starting','farm'))
        w.sessions.clear();again=InventoryQueue(w);again.tick();job=again.jobs[0];self.assertEqual((job['state'],job['after']),('starting','farm'));self.assertIn('Character One',w.sessions)
        self.bot_says(job,'running','Reading');again=InventoryQueue(w);again.next_tick=0;again.tick();self.assertEqual((again.jobs[0]['state'],again.jobs[0]['text']),('running','Reading'))  # the bot has it: carry on

    def test_inventory_job_ends_when_its_bot_is_launched_again_by_hand(self):
        jobs,job,tick,requests=self.inventory_job(False);process=self.window.sessions['Character One']['process'];process.pid=11
        self.bot_says(job,'running','Going to the temple');tick();tick();self.assertEqual(job['state'],'running')
        process.pid=12;tick();self.assertEqual(job['state'],'failed');self.assertIn('started again',job['text']);self.assertEqual(requests,[])  # the new bot is the user's: it stays

    def test_inventory_job_closes_a_bot_it_opened_and_keeps_paused_ones_paused(self):
        jobs,job,tick,requests=self.inventory_job(False)
        self.assertEqual((requests,job['after']),([],'stop'))
        self.bot_says(job,'partial','2 of 3');tick()
        self.assertEqual([r[0] for r in requests],['stop']);self.assertTrue(self.window.sessions['Character One']['stopping'])
        self.window.sessions.clear();jobs.jobs.clear()
        jobs,job,tick,requests=self.inventory_job(True,paused=True);self.assertEqual(job['after'],'pause')
        self.window.paused_accounts.clear();self.bot_says(job,'done');tick()
        self.assertIn('Character One',self.window.paused_accounts);self.assertEqual(self.window.tree.set('Character One','command'),'Paused')
        self.window.sessions.clear();jobs.jobs.clear();jobs,job,tick,requests=self.inventory_job(True,paused=True);self.window.paused_accounts.clear()
        self.bot_says(job,'failed');tick();self.assertIn('Character One',self.window.paused_accounts)  # the job failed, the bot is still there and paused

    def test_inventory_job_cancel_and_failures_leave_no_job_file_behind(self):
        jobs,job,tick,requests=self.inventory_job(True);path=self.window.exe.parent/'Config'/'invjob_Character One.tsv'
        self.assertTrue(jobs.cancel(job['id']));self.assertFalse(path.exists());self.assertEqual(job['state'],'cancelled')
        self.window.inventory_scan(['Character One']);tick();second=jobs.jobs[-1];path.unlink();self.bot_says(second,'running');tick()
        self.assertTrue(jobs.cancel(second['id']));self.assertEqual(path.with_suffix('.cancel').read_text(),second['id']);self.assertEqual(second['state'],'running')
        self.window.sessions['Character One']['process'].alive=False;tick();self.assertEqual(second['state'],'running')  # it has to stay gone
        jobs.gone[second['id']]-=jobs.GONE_SECONDS;tick()
        self.assertEqual(second['state'],'failed');self.assertFalse(path.with_suffix('.cancel').exists());self.assertFalse(jobs.cancel(second['id']))

    def test_layout_jobs_run_in_pairs_and_stop_on_trouble(self):
        w=self.window;jobs=w.inventory_jobs;run=w.layout_run
        keys=['Character One','Character Two'];w.rows={**w.rows,'Character Two':w.rows['Character One']};started=[]
        jobs.character=lambda key:key;w.tree.set=lambda *a:''
        jobs.start=lambda job:(started.append(job['account']),job.update(state='running',base=job['account']))
        item={'model':1,'extra':0,'quantity':2,'code':'','name':'Cake','who':'@storage','op':'give'}
        queued=run.exchange(keys[0],keys[1],[item]);jobs.add('scan',keys[0]);receive,give=jobs.jobs[:2]
        self.assertEqual([(j['kind'],j['account'],j['partner']) for j in (receive,give)],[('receive',keys[1],jobs.character(keys[0])),('trade',keys[0],jobs.character(keys[1]))])
        from supply_manager import inventory_job_text
        text=inventory_job_text(receive|{'after':'stop'});self.assertIn('kind\treceive\r\n',text);self.assertIn('item\t@storage\t1\t0\t2\t\tCake\t0\t\tgive\r\n',text)
        jobs.next_tick=0;jobs.tick();self.assertEqual(started,[keys[1],keys[0]])  # both sides, but not the scan behind them
        jobs.finish(give,'failed','No trade');self.assertIn('release_at',receive);self.assertNotIn(receive['state'],('done','cancelled'))
        run.data={'goal':{},'state':'running','round':1,'jobs':queued,'text':'','before':None}
        receive['state']='cancelled';jobs.jobs[2]['state']='done';run.tick();self.assertEqual(run.data['state'],'stopped');self.assertIn('No trade',run.data['text'])
        self.assertIn('Going on',w.inventory_layout('continue')['message']);self.assertTrue(run.running());run.stop();self.assertFalse(run.running())
        self.assertFalse(w.inventory_layout('x'));self.assertFalse(w.inventory_transfer(keys[0],keys[0],[item]))
    def test_organizing_holds_its_accounts_until_it_is_over(self):
        w=self.window;jobs=w.inventory_jobs;run=w.layout_run;keys=['One','Two','Three'];requests=[];w.requests=Mock(put=requests.append);shown={}
        w.rows={key:w.rows['Character One'] for key in keys};w.account_characters={key:[key] for key in keys};w.tree.set=lambda key,column,*value:shown.update({(key,column):value[0]}) if value else ''
        w.session_character=w.row_character=lambda key:key;config=w.exe.parent/'Config';log=w.exe.parent/'Log';log.mkdir(exist_ok=True);w.settings['inventory_spaces']=0
        session=lambda:{'process':FakeOwnedProcess(None),'phase':'done','stopping':False,'character':'x'}
        w.sessions.update(One=session(),Two=session());w.launch=lambda names:w.sessions.update({names[0]:session()})
        def tick():jobs.next_tick=0;jobs.tick()
        def bot(key,state='done'):
            job=next(j for j in jobs.jobs if j['account']==key and j['state']=='starting');path=config/('invjob_'+key+'.tsv');self.assertIn('after\thold',path.read_text());path.unlink()
            (log/('invjob_'+key+'.status')).write_text('id\t'+job['id']+'\nstate\t'+state+'\ntext\tx\n');return job
        run.survey();self.assertEqual({k:e['was'] for k,e in run.data['accounts'].items()},{'One':'farm','Two':'farm','Three':'stop'});tick()
        # Farming bots are paused first: they finish their run and sell. Closed ones begin already.
        run.tick();self.assertEqual(sorted((*r[:2],r[3]) for r in requests),[('command','One','Pause'),('command','Two','Pause')]);self.assertIn('to finish the run and sell',run.data['text'])
        run.tick();self.assertEqual(len(requests),2);self.assertEqual([(j['account'],j['state']) for j in jobs.jobs],[('One','queued'),('Two','queued'),('Three','starting')])
        jobs.add('delete','One',items=[]);tick();self.assertEqual(jobs.jobs[-1]['state'],'queued');jobs.jobs.pop()
        requests.clear();w.paused_accounts.add('One');run.tick();tick();self.assertEqual([j['state'] for j in jobs.jobs],['starting','queued','starting'])
        run.entry('Two')['selling']-=run.SELL_SECONDS+1;run.tick();tick();self.assertEqual((requests,jobs.unfinished('Two')[0]['state']),([],'starting'))  # it never paused: it drops the run
        self.assertEqual(run.data['text'],'Taking inventory of every character')
        bot('One');bot('Two');tick();tick();bot('Three');tick();self.assertTrue(all(run.waiting(k) for k in keys));self.assertEqual(shown['One','status'],'Organizing: waiting for the next step')
        with patch.object(w,'crafting_accounts',lambda:set(keys)):self.assertEqual(w.organizing_crafters(),{'One','Two'})  # Three was closed
        requests.clear();goal={'places':{k:{} for k in keys},'kinds':{},'mains':{}};run.data.update(goal=goal,scan=False);ids=[jobs.add('move',k,items=[]) for k in keys];run.data['jobs']=run.halt(ids);self.assertEqual(run.data['jobs'],ids)
        tick();self.assertEqual((requests,{j['state'] for j in jobs.unfinished()}),([],{'starting'}))  # all at once, no relaunch
        stuck=next(j for j in jobs.unfinished() if j['account']=='Two');bot('One');stuck['started']-=jobs.TAKE_SECONDS+1;os.utime(jobs.file(stuck),(1,1));tick()
        self.assertEqual([r[:2] for r in requests],[('restart','Two')]);self.assertFalse(run.waiting('Two'))  # it did not take the step
        bot('Two');bot('Three');tick();requests.clear()
        # One trade at a time for each account.
        for a,b in (('One','Two'),('One','Three')):jobs.add('receive',b,partner=a,district=[0,0,1],items=[],pair=a+b);jobs.add('trade',a,partner=b,district=[0,0,1],items=[],pair=a+b)
        tick();self.assertEqual([(j['account'],j['state']) for j in jobs.unfinished()],[('Two','starting'),('One','starting'),('Three','queued'),('One','queued')])
        # Accounts that are free do not wait for a trade that cannot start yet, and the busiest accounts go first.
        order=[];free=set('ABCDE');pairs=[('A','B'),('A','C'),('C','D'),('A','E')]
        with patch.object(jobs,'jobs',[]),patch.object(jobs,'start',lambda job:(order.append(job['account']),job.update(state='running'))),patch.object(run,'waiting',lambda key:True),patch.object(w,'account_busy',lambda key:True):
            for a,b in pairs:jobs.add('receive',b,pair=a+b);jobs.add('trade',a,pair=a+b)
            jobs.side_by_side({'B'},[]);self.assertEqual(order,['C','A']);order.clear()
            for job in jobs.jobs:
                if job['state']=='running':job['state']='done'
            jobs.side_by_side(set(),[]);self.assertEqual(sorted(order),['A','B','C','D'])
            # A trade that needs the room another one makes waits for exactly that one.
            jobs.jobs.clear();order.clear();give=jobs.add('trade','A',pair='1');jobs.add('receive','B',pair='1');jobs.add('trade','C',pair='2',behind=[give]);jobs.add('receive','D',pair='2',behind=[give])
            jobs.side_by_side({'B'},[]);self.assertEqual(order,[])
            jobs.jobs[0]['state']=jobs.jobs[1]['state']='done';jobs.side_by_side(set(),[]);self.assertEqual(sorted(order),['C','D'])
        run.stop();run.data['jobs']=[];run.tick();self.assertEqual((requests,set(run.data['accounts'])),([],set(keys)))  # still at work
        for job in jobs.unfinished():jobs.cancel(job['id'])
        run.tick();self.assertEqual(sorted(r[:2] for r in requests),[('command','One'),('command','Two'),('stop','Three')]);self.assertFalse(run.data['accounts']);self.assertEqual({r[3] for r in requests if r[0]=='command'},{'Resume'})
        # Continue right after Stop: the bots are still on their way back to farming.
        w.sessions.update(One=session()|{'stopping':True,'auto_restart':True},Two=session()|{'auto_restart_at':1.0},Three=session()|{'stopping':True});run.data.update(goal=goal,scan=False);run.hold()
        self.assertEqual({k:e['was'] for k,e in run.data['accounts'].items()},{'One':'farm','Two':'farm','Three':'stop'});run.data['accounts'].clear()
        # Stop while a bot still finishes its run: it farms again once it has paused.
        run.data.update(state='running',goal=goal);w.sessions.update(One=session()|{'pending':'Pause'},Two=session());w.sessions.pop('Three');w.paused_accounts=set();run.hold();self.assertEqual((run.entry('One')['was'],run.selling()),('pause',{'One','Two'}))
        run.stop();requests.clear();run.tick();self.assertEqual([(*r[:2],r[3]) for r in requests],[('command','Two','Pause')]);requests.clear();w.paused_accounts|={'One','Two'};run.tick()
        self.assertEqual(([r[:2] for r in requests],run.data['accounts']),([('command','Two')],{}));requests.clear();run.data.pop('sold',None);w.sessions['Three']=session()
        # What was sold is gone: the bots look again before anything is planned.
        run.data.update(state='running',goal=goal,jobs=[]);w.sessions.update(One=session(),Two=session());w.paused_accounts=set();run.hold();run.tick();w.paused_accounts|={'One','Two','Three'};run.tick()
        self.assertEqual({(j['kind'],j['account']) for j in jobs.unfinished()},{('hold',k) for k in keys});self.assertTrue(run.waiting('One'))
        for job in jobs.unfinished():job['state']='done'
        run.data['accounts'].clear();requests.clear()
        # An account whose turn comes later stops farming as well; a farming one goes on from its own state.
        run.data.update(state='running',goal=goal);w.sessions.update(One=session(),Two=session());w.sessions.pop('Three');w.paused_accounts=set();run.hold();first=jobs.add('move','One',items=[]);queued=run.halt([first])
        self.assertEqual([(j['kind'],j['account']) for j in jobs.unfinished()],[('move','One'),('hold','Two')]);self.assertEqual(len(queued),2)
    def test_layout_needs_measured_bags_and_queues_moves(self):
        w=self.window;self.write_snapshots(w);run=w.layout_run;self.assertIn('inventory of every',w.inventory_layout('start')['message'])
        self.assertEqual({j['kind'] for j in w.inventory_jobs.jobs},{'scan'});run.tick();self.assertTrue(run.data['scan'])  # waits for them
        def scanned():
            for job in w.inventory_jobs.unfinished():job['state']='done'
            run.tick()
        scanned();self.assertEqual(run.data['state'],'stopped');self.assertIn('Scan',run.data['text']);w.inventory_layout('continue');run.tick();self.assertEqual(len(w.inventory_jobs.unfinished()),1)
        for path in (w.exe.parent/'Log').glob('inv_*.tsv'):path.write_bytes(path.read_bytes().replace(b'10:00:00\t5\r\n',b'10:00:00\t5\t45\t0\r\n'))
        scanned();self.assertNotIn('scan',run.data);w.layout_run.tick()
        self.assertEqual({j['kind'] for j in w.inventory_jobs.unfinished()},{'move'});self.assertEqual(w.inventory_snapshot({})['layout']['state'],'running')
        ids=w.layout_run.round_jobs();w.inventory_layout('stop');self.assertEqual({j['state'] for j in w.inventory_jobs.jobs if j['id'] in ids},{'cancelled'})
        w.inventory_layout('continue');w.layout_run.tick()
        for job in w.inventory_jobs.unfinished():job['state']='partial'
        w.layout_run.tick();self.assertIn('Nothing moved',w.layout_run.data['text'])
        w.inventory_layout('continue',True);w.layout_run.tick()
        for job in w.inventory_jobs.unfinished():job['state']='done'
        w.layout_run.tick();self.assertIn('is finished',w.layout_run.data['text']);self.assertFalse(w.layout_run.running());self.assertFalse(w.inventory_jobs.unfinished())

    def test_a_bot_stuck_in_a_run_step_is_restarted(self):
        import queue
        w=self.window;w.monitor_stop.set();w.monitor_worker.join(timeout=5);w.requests=queue.Queue();w.native=None;name='Character One'
        s=dict(process=FakeOwnedProcess(None),phase='done',stopping=False,pending=None);w.sessions[name]=s
        log=w.exe.parent/'Log'/'Character One.log';log.parent.mkdir(exist_ok=True)
        def look(*lines,minutes=6,times=2):
            log.write_text('\n'.join('[11:43] '+line for line in lines),'utf-8');at=time.time()-minutes*60;os.utime(log,(at,at));w.stuck_seen=set()
            for _ in range(times):w.stuck_checked=0;w.restart_stuck()
            return [w.requests.get_nowait() for _ in range(w.requests.qsize())]
        run=('[INFO] Starting run #10','[INFO] Engaging in battle')
        self.assertEqual(look(*run,minutes=4),[]);self.assertEqual(look(*run,times=1),[])  # not long enough; seen only once
        self.assertEqual(look(*run,'[INFO] Selling items in inventory'),[]);self.assertEqual(look(*run,'[SUPPLY] Talking to Shad: agent 45'),[])
        self.assertEqual(look(*run,'[CRAFT] Check every 6 hours: next run at 22:20 (waiting for trader restock)'),[])
        self.assertEqual(look('[INFO] Bot is now paused'),[]);self.assertEqual(look(*run,'[INFO] Will pause after this run'),[])
        w.paused_accounts.add(name);self.assertEqual(look(*run),[]);w.paused_accounts.clear()
        with patch.object(w.layout_run,'running',lambda:True):self.assertEqual(look(*run),[])
        w.account_record(name)['farm']='Vaettir';self.assertEqual(look(*run),[]);w.account_record(name)['farm']='Ministerial'
        self.assertIsNone(w.remote_bot_info(name,{name})['restarted'])
        self.assertEqual(look(*run,'[INFO] Added registered trader Pal to the friend list'),[('restart',name,s,None)])
        done=w.remote_bot_info(name,{name})['restarted'];self.assertEqual((done['minutes'],done['step']),(6,'Engaging in battle'));self.assertEqual(w.remote_bot_info(name,set())['restarted'],done)
        self.assertIn('Engaging in battle',log.with_name('stuck_Character One.log').read_text('utf-8'))

    @unittest.skipUnless(sys.platform=='win32','Windows dialogs')
    def test_message_boxes_of_a_process_are_read(self):
        import app_main,subprocess
        from qt_app import message_boxes
        process=subprocess.Popen([sys.executable,'-c',"import ctypes;ctypes.windll.user32.MessageBoxW(0,'Line 12: bad index','AutoIt Error',0)"])
        self.addCleanup(process.wait);self.addCleanup(process.kill);native=app_main.Native();found=[];until=time.monotonic()+10
        while not (found and 'bad index' in found[0]) and time.monotonic()<until:time.sleep(.1);found=message_boxes(native,process.pid)
        self.assertIn('AutoIt Error',found[0]);self.assertIn('Line 12: bad index',found[0])

    def test_restart_request_stops_the_bot_and_relaunches_the_same_character(self):
        import app_main,queue
        process=FakeOwnedProcess(None);session={'process':process,'phase':'done','stopping':False,'pending':None}
        w=self.window;w.monitor_stop.set();w.monitor_worker.join(timeout=5);w.monitor_stop.clear()
        w.sessions['Character One']=session;w.requests=queue.Queue();w.requests.put(('restart','Character One',session,None))
        def once(*args):w.monitor_stop.set();return True
        with patch.object(w,'step',side_effect=once):w.monitor()
        self.assertTrue(session['auto_restart'] and session['stopping']);self.assertEqual(session['stop_phase'],'bot');self.assertFalse(process.alive)
        # With a job: out of the bot's reach while it is stopped, and no restart at all when it has the job already.
        path=self.window.exe.parent/'invjob_x.tsv';path.write_text('job')
        for there in (True,False):
            process=FakeOwnedProcess(None);session={'process':process,'phase':'done','stopping':False,'pending':None};seen=[];stop=process.terminate
            process.terminate=lambda:(seen.append(path.exists()),stop());w.sessions['Character One']=session;w.requests.put(('restart','Character One',session,path));w.monitor_stop.clear()
            with patch.object(w,'step',side_effect=once):w.monitor()
            self.assertEqual((process.alive,session['stopping'],seen,path.exists()),(not there,there,[False] if there else [],there))
            if there:path.unlink()

    def test_inventory_over_the_remote_window(self):
        from qt_app import RemoteServer,RemoteDesktop,RemoteHub
        # The remote window saves its connection file; keep every save, also a late one, out of the real profile.
        env=patch.dict(os.environ,{'LOCALAPPDATA':self.temp.name});env.start();self.addCleanup(env.stop)
        w=self.window;self.write_snapshots(w);token='t'*32
        w.remote=RemoteServer('127.0.0.1',0,token);self.addCleanup(w.remote.close)
        with patch.dict(os.environ,{'LOCALAPPDATA':self.temp.name}):
            remote=RemoteDesktop(RemoteHub(f'http://127.0.0.1:{w.remote.port}',token),{'url':'x','token':token})
        self.addCleanup(remote.close);remote.show();pane=remote.inventory_pane
        def pump(until,limit=10):
            deadline=time.monotonic()+limit
            while not until() and time.monotonic()<deadline:w.remote_tick();self.app.processEvents();time.sleep(0.02)
            self.assertTrue(until())
        pump(lambda:'Character One' in remote.row_widgets)
        remote.tabs.setCurrentWidget(pane);pump(lambda:pane.stored.topLevelItemCount()==3)
        stamps=dict(pane.stamps);self.assertEqual(w.inventory_snapshot(stamps)['files'],{})
        remote.inventory_request('inventory_traders',[['Friend Bank']],pane.answered);pump(lambda:pane.traders==['Friend Bank'])
        self.assertEqual(w.settings['traders'],['Friend Bank'])
        with patch('qt_app.QtDialogs.askyesno',return_value=True):
            pane.add_items([pane.stored.topLevelItem(0).child(0)]);pane.trader.setCurrentIndex(1);pane.start_trade()
        pump(lambda:not pane.lines and pane.activity.topLevelItemCount()==1);self.assertEqual(w.inventory_jobs.jobs[0]['kind'],'trade')
        pane.cancel();pump(lambda:pane.jobs[0]['state']=='cancelled')

    def test_remote_api_stop(self):
        import threading,time,urllib.request,urllib.error
        from qt_app import RemoteServer
        w=self.window;token='s'*32
        w.remote=RemoteServer('127.0.0.1',0,token);self.addCleanup(w.remote.close)
        class Process:
            def poll(self):return None
        name='Character One';character=w.tree.set(name,'character')
        session={'process':Process(),'phase':'done','stopping':False};w.sessions[name]=session
        queued=[]
        class Requests:
            def put(self,item):queued.append(item)
        w.requests=Requests()
        def call(body):
            out={}
            def run():
                data=json.dumps(body).encode()
                request=urllib.request.Request(f'http://127.0.0.1:{w.remote.port}/stop',method='POST',data=data,headers={'Authorization':'Bearer '+token,'Content-Type':'application/json'})
                try:
                    with urllib.request.urlopen(request,timeout=10) as response:out['r']=(response.status,json.loads(response.read()))
                except urllib.error.HTTPError as exc:out['r']=(exc.code,json.loads(exc.read()))
            thread=threading.Thread(target=run);thread.start()
            deadline=time.monotonic()+10
            while thread.is_alive() and time.monotonic()<deadline:w.remote_tick();self.app.processEvents();time.sleep(0.02)
            thread.join(1);return out['r']
        self.assertEqual(call({})[0],400)
        self.assertEqual(call({'characters':['Nobody']})[0],404)
        code,reply=call({'characters':[character]})
        self.assertEqual((code,reply['stopping']),(200,[character]))
        self.assertTrue(session['stopping']);self.assertEqual(queued,[('stop',name,session,None)])
        self.assertEqual(w.tree.set(name,'status'),'Stopping bot first...')
        code,reply=call({'all':True})
        self.assertEqual((code,reply['stopping']),(200,[]))  # already stopping, so no longer counted as running

    def test_remote_start_launches_only_idle_accounts(self):
        w=self.window;name='Character One';character=w.tree.set(name,'character')
        launched=[];w.launch=lambda names=None:launched.append(list(names))
        self.assertEqual(w.remote_launch({})[0],400)
        self.assertEqual(w.remote_launch({'characters':['Nobody']})[0],404)
        code,reply=w.remote_launch({'characters':[character]})
        self.assertEqual((code,reply),(200,{'starting':[character],'already_running':[]}))
        self.assertEqual(launched,[[name]])
        class Process:
            def poll(self):return None
        w.sessions[name]={'process':Process(),'phase':'done','stopping':False}
        code,reply=w.remote_launch({'all':True})
        self.assertEqual(reply,{'starting':[],'already_running':[character]});self.assertEqual(len(launched),1)

    def test_event_items_only_needs_a_pcon(self):
        from PySide6.QtCore import Qt
        from qt_app import FarmOptionsDialog
        w=self.window
        dialog=FarmOptionsDialog(w,{},{},w.save_farm_options);dialog.set_all_pcons(Qt.CheckState.Unchecked)
        with patch('qt_app.QMessageBox.warning') as warning:dialog.save_settings()
        warning.assert_called_once();self.assertNotIn('farm_options',w.settings)

    def test_conscrafter_farm_settings_reach_supply_ini_and_farms_ini(self):
        import configparser
        from PySide6.QtCore import Qt
        from qt_app import FarmOptionsDialog,normalize_conscrafter
        w=self.window;key='Character One'
        self.assertEqual(normalize_conscrafter({'order':['Grail of Might','bogus'],'selected':['Grail of Might','x'],'arms':{'Res Scrolls':'2.5'},
            'bank_target':5_000_000,'limit':-3})['order'][0],'Grail of Might')
        normal=normalize_conscrafter({'selected':['Grail of Might'],'bank_target':5_000_000,'limit':-3,'arms':{'Res Scrolls':'x'}})
        self.assertEqual((normal['selected'],normal['bank_target'],normal['limit'],normal['arms']['Res Scrolls']),(['Grail of Might'],1_000_000,0,5.0))
        dialog=FarmOptionsDialog(w,w.settings.get('supply',{}),w.settings.get('farm_options',{}),w.save_farm_options)
        tabs=dialog.findChild(__import__('PySide6.QtWidgets',fromlist=['QTabWidget']).QTabWidget)
        self.assertIn('ConsCrafter',[tabs.tabText(i) for i in range(tabs.count())])
        first=dialog.craft_list.takeItem(0);dialog.craft_list.addItem(first)  # Res Scrolls dragged to the bottom
        for i in range(dialog.craft_list.count()):dialog.craft_list.item(i).setCheckState(Qt.CheckState.Checked)
        dialog.craft_arms['Grail of Might'].setValue(2.5);dialog.craft_profit.setValue(0);dialog.craft_hourly.setChecked(False)
        dialog.save_settings()
        craft=w.settings['farm_options']['ConsCrafter']
        self.assertEqual(craft['order'][-1],'Res Scrolls');self.assertEqual(craft['selected'],craft['order'])
        supply=configparser.ConfigParser();supply.read(w.exe.parent/'Config'/'supply.ini')
        self.assertEqual(supply['ConsCrafter']['Items'],'Essence of Celerity|Armor of Salvation|Grail of Might|Jadeite Summoning Stone|Res Scrolls')
        self.assertEqual((supply['ConsCrafter']['SkillPointReserve'],supply['ConsCrafter']['FarmWhileWaiting']),('0','true'))
        self.assertEqual((supply['ConsCrafter']['MinProfitEctos'],supply['ConsCrafter']['CheckHourly']),('0','false'))
        self.assertEqual(supply['ConsCrafterArms']['grail of might'],'2.5')
        # ConsCrafter plays the account's main character, which stays selectable.
        w.add_character('Second Character','Ranger',key)
        w.row_widgets[key]['farm'].setCurrentText('ConsCrafter')
        self.assertTrue(w.row_widgets[key]['character'].isEnabled())
        w.row_widgets[key]['character'].setCurrentText('Second Character')
        self.assertEqual(w.row_character(key),'Second Character')
        farms=configparser.ConfigParser();farms.optionxform=str;farms.read(w.exe.parent/'Config'/'farms.ini')
        self.assertEqual(farms['Farms']['Second Character'],'ConsCrafter')
        log=w.exe.parent/'Log';log.mkdir(exist_ok=True);(log/'Second Character.log').write_text('[10:00] [CRAFT] Starting run #1\n'*3)
        result=w.bot_log(key,50)
        self.assertEqual(result['character'],'Second Character');self.assertIn('[CRAFT] Starting run #1',result['text'])

    def test_bot_status_follows_the_log(self):
        from qt_app import bot_activity
        path=Path(self.temp.name)/'bot.log'
        def says(text,state='running',minutes=0):
            path.write_text('\n'.join('[16:4%d] %s'%(i%10,line) for i,line in enumerate(text)),'utf-8');return bot_activity(path,state,path.stat().st_mtime+minutes*60)
        farm=['[INIT] Launching account','[INIT] E-Mail: someone','[INFO] Starting run #14','[INFO] Preparing to spike foes','[INFO] Foes to spike: 54']
        self.assertEqual(says(farm),'Run #14 · Preparing to spike foes');self.assertEqual(says(farm,'paused'),'Paused');self.assertEqual(says(farm,'trade'),'Trade Mode')
        self.assertEqual(says(farm,'pausing'),'Run #14 · Preparing to spike foes · pauses after this run');self.assertIn('nothing new for 20 min',says(farm,minutes=20))
        from qt_app import quiet_minutes
        says(farm);at=path.stat().st_mtime;self.assertEqual([quiet_minutes(path,s,at+m*60) for s,m in (('running',14),('running',200),('pausing',20),('paused',200),('trade',200))],[0,200,20,0,0])
        self.assertEqual(quiet_minutes(path.with_name('none.log')),0)
        self.assertEqual(says(farm[:3]),'Starting run #14');self.assertEqual(says(farm+['[ERR] Failed to reach Herald']),'Run #14 · Problem: Failed to reach Herald')
        craft=['[CRAFT] Starting run #1','[CRAFT] The stored materials make 390 Res Scrolls; crafting those before buying']
        self.assertEqual(says(craft),'Run #1 · Crafting 390 Res Scrolls from stored materials')
        craft+=['[CRAFT] == Grail of Might (3 of 5), a stack sells for 2.5a = 65.0 ectos',"[SUPPLY] Talking to Shad: agent 45 'Shad' at 1,2, 80 away"]
        self.assertEqual(says(craft),'Run #1 · Buying materials for Grail of Might (3 of 5)')
        self.assertEqual(says(craft+["[SUPPLY] Talking to Eyja: agent 31 'Eyja' at 1,2, 80 away"]),'Run #1 · Crafting Grail of Might (3 of 5)')
        craft+=['[CRAFT] Finished: no skill points left (0, keeping 0). Crafted 0 Res Scrolls, spent 0g on materials.','[CRAFT] Check every 6 hours: next run at 22:20 (waiting for trader restock)']
        farm=craft+['[CRAFT] Farming Ministerial until 22:20'];self.assertEqual(says(farm),'Run #1 · Farming Ministerial until 22:20')
        self.assertEqual(says(farm+['[INFO] Starting run #2','[INFO] Engaging in battle']),'Run #2 · Engaging in battle')
        from qt_app import next_craft
        due=path.with_name('craftnext_x.ini');self.assertEqual(next_craft(due),'');due.write_text('[Craft]\nNext=2026/12/24 00:02:30\n')
        at=time.mktime(time.strptime('2026/12/23 20:00','%Y/%m/%d %H:%M'));self.assertEqual((next_craft(due,at),next_craft(due,at+86400)),('00:03',''))
        self.assertEqual(says(craft,minutes=200),'Waiting until 22:20 (no skill points left)');self.assertEqual(quiet_minutes(path,'running',path.stat().st_mtime+12000),0);self.assertEqual(bot_activity(path.with_name('none.log')),'')

    def test_bot_window_decides_the_command_column(self):
        import queue
        w=self.window;key='Character One';captions=['Pause','Open Lockboxes','Trade Mode'];real=w.native;w.monitor_events=queue.Queue()
        w.native=type('N',(),{'text':lambda s,c,*a:captions[c],'kind':lambda s,c:'Button'})();self.addCleanup(setattr,w,'native',real)
        session={'phase':'done','pending':None,'stopping':False,'character':key,'controls':[0,1,2]};pause=w.row_widgets[key]['pause']
        def sync():session['next_activity']=0;w.sync_activity(key,session);w.tick();return w.tree.set(key,'command')
        w.tree.set(key,'command','Resume sent');w.paused_accounts.add(key);pause.setText('Force pause now')
        self.assertEqual(sync(),'Running');self.assertNotIn(key,w.paused_accounts);self.assertEqual(pause.text(),'Pause')  # resumed: jobs go back to farming
        captions[0]='Force pause now';self.assertEqual(sync(),'Pausing after current run');self.assertEqual(pause.text(),'Force pause now')
        captions[0]='Resume';self.assertEqual(sync(),'Paused');self.assertIn(key,w.paused_accounts);self.assertEqual(pause.text(),'Pause')  # also when the bot paused itself
        captions[2]='Stop Trade Mode';self.assertEqual(sync(),'In Trade Mode')
        session['pending']='Resume';captions[:]=['Pause','Open Lockboxes','Trade Mode'];self.assertEqual(sync(),'In Trade Mode')  # the command itself reports

    def test_remote_delete_queues_a_listed_stored_item(self):
        w=self.window;logs=w.exe.parent/'Log';logs.mkdir(exist_ok=True)
        (logs/'deletable_Cinco De T A C O.ini').write_text('[0a1b2c3d]\nName=Quicksilver\nCharacter=Cinco De T A C O\nModel=2243\nQty=1\n')
        self.assertEqual(w.remote_delete({'id':'nope'})[0],400)
        self.assertEqual(w.remote_delete({'id':'ffffffff'})[0],404)
        status,body=w.remote_delete({'id':'0A1B2C3D'})
        self.assertEqual((status,body['item'],body['character'],body['already_queued']),(200,'Quicksilver','Cinco De T A C O',False))
        self.assertTrue(w.remote_delete({'id':'0a1b2c3d'})[1]['already_queued'])
        self.assertEqual((logs/'delete_Cinco De T A C O.queue').read_text().split(),['0a1b2c3d'])

    def test_conscrafter_rows_show_crafted_totals_in_status(self):
        import queue
        from qt_app import craft_totals_text
        w=self.window;key='Character One'
        self.assertEqual(craft_totals_text(Path(self.temp.name)/'missing.ini'),'')
        logs=w.exe.parent/'Log';logs.mkdir(exist_ok=True)
        (logs/'crafted_Character One.ini').write_text('[Totals]\nRes Scrolls=1188\nArmor of Salvation=235\n')
        self.assertEqual(craft_totals_text(logs/'crafted_Character One.ini'),'Res Scrolls: 1,188  Essence: 0  Armor: 235  Grail: 0')
        w.monitor_events=queue.Queue();session={'phase':'done','pending':None,'stopping':False,'character':key}
        w.sync_activity(key,session);self.assertTrue(w.monitor_events.empty())  # no log yet: the row keeps its status
        w.account_record(key)['farm']='ConsCrafter';session['next_activity']=0
        w.sync_activity(key,session)
        self.assertEqual(w.monitor_events.get_nowait(),(key,'status','Res Scrolls: 1,188  Essence: 0  Armor: 235  Grail: 0'))
        info=w.remote_bot_info(key,set())
        self.assertEqual(info['farm'],'ConsCrafter')
        self.assertEqual(info['crafted'],{'Res Scrolls':1188,'Essence':0,'Armor':235,'Grail':0})
        self.assertEqual((info['avg_cost'],info['stock']),({},{}))
        (logs/'crafted_Character One.ini').write_text('[Totals]\nRes Scrolls=1188\nArmor of Salvation=235\n[Costed]\nArmor of Salvation=100\n[Spent]\nArmor of Salvation=385000\n')
        (logs/'stock_Character One.ini').write_text('[Stock]\nRes Scrolls=12\nEssence of Celerity=900\nArmor of Salvation=40\nGrail of Might=7\nUpdated=2026-12-20 10:00\n')
        info=w.remote_bot_info(key,set())
        self.assertEqual(info['avg_cost'],{'Armor':3850})
        self.assertEqual(info['stock'],{'Res Scrolls':12,'Essence':900,'Armor':40,'Grail':7,'Turtle Stone':0})
        with open(logs/'stock_Character One.ini','a') as f:f.write('Jadeite Summoning Stone=3\n')
        self.assertEqual(w.remote_bot_info(key,set())['stock']['Turtle Stone'],3)
        w.account_record(key)['farm']='Ministerial'
        self.assertNotIn('crafted',w.remote_bot_info(key,set()))

    def test_farm_options_normalize(self):
        from qt_app import normalize_farm_options
        result=normalize_farm_options({'pcons':['28436',99,'x',28436],'Vaettir':{'event_items_only':0,'golds':'Melt'}})
        self.assertEqual(result['pcons'],[28436])
        self.assertFalse(result['Vaettir']['event_items_only']);self.assertEqual(result['Vaettir']['golds'],'Salvage')
        self.assertTrue(normalize_farm_options(None)['Vaettir']['event_items_only'])

    def test_reconnect_keeps_saved_farm_when_it_plays_the_running_character(self):
        w=self.window;key='Character One'
        w.row_widgets[key]['farm'].setCurrentText('Ministerial')
        w.settings.setdefault('characters',{})['Character One']={'profession':'Assassin','account':key}
        w.broker=Mock();w.broker.call.return_value=[{'active':True,'exe':str(w.exe),'character':'Character One','identifier':'x','pid':1}]
        with patch('qt_app.RemoteProcess'):w.reconnect()
        self.assertEqual(w.account_record(key)['farm'],'Ministerial')

    def test_vaettir_farm_plays_the_accounts_assassin(self):
        import configparser
        w=self.window;key='Character One'
        w.row_widgets[key]['farm'].setCurrentText('Vaettir')
        self.assertIn('No Assassin',w.tree.set(key,'character'))
        w.set_profession('Character One','Assassin')
        self.assertEqual(w.row_character(key),'Character One')
        w.add_character('Ranger Two','Ranger',key)
        self.assertEqual(w.row_character(key,'Fiber'),'Ranger Two')
        farms=configparser.ConfigParser();farms.optionxform=str;farms.read(w.exe.parent/'Config'/'farms.ini')
        # One character serves Ministerial and Vaettir; the selected farm wins.
        self.assertEqual(dict(farms['Farms']),{'Character One':'Vaettir','Ranger Two':'Fiber'})

    def test_rows_follow_the_saved_account_order(self):
        import json as _json
        from qt_app import Desktop,account_key
        folder=Path(self.temp.name)
        (folder/'Config'/'characters.ini').write_text('[Alpha]\nEmail = a@example.com\n[Bravo]\nEmail = b@example.com\n[Charlie]\nEmail = c@example.com\n[Ranger B]\nEmail = b@example.com\n')
        a,b,c=(account_key(e+'@example.com','') for e in 'abc')
        (folder/'EncounterHub'/'settings.json').write_text(_json.dumps({
            'bot_path':str(folder/'Encounter_ReBuilt.exe'),'account_order':[c,b],
            'accounts':{c:{'label':'Account 6'},b:{'label':'Account 6'},a:{'label':'Account 8'}}}))
        with patch.dict(os.environ,{'LOCALAPPDATA':str(folder)}):window=Desktop('test',start_supervisor=False)
        try:
            self.assertEqual(list(window.rows),[c,b,a])
            self.assertEqual([window.rows[k] for k in (c,b,a)],[0,1,2])
            self.assertEqual([window.account_label(k) for k in (c,b,a)],
                             ['Account 1','Account 2','Account 3'])
            self.assertEqual(window.account_characters[b],['Bravo','Ranger B'])
            self.assertEqual(window.character_table.item(0,0).text(),'Charlie')
        finally:
            window.monitor_stop.set();window.monitor_worker.join(timeout=5);window.restarting=True;window.close();self.app.processEvents()

    def test_changing_profession_changes_the_farm_character(self):
        w=self.window;key='Character One'
        w.add_character('Ranger Two','Warrior',key)
        w.row_widgets[key]['farm'].setCurrentText('Fiber')
        self.assertEqual(w.row_character(key),'')
        w.set_profession('Ranger Two','Ranger')
        self.assertEqual(w.row_character(key),'Ranger Two')

    def test_invalid_or_duplicate_character_is_not_added(self):
        w=self.window;key='Character One'
        self.assertFalse(w.add_character('Bad]Name','Ranger',key))
        self.assertFalse(w.add_character('Character One','Ranger',key))
        self.assertEqual(w.account_characters[key],['Character One'])

    def test_remove_character_keeps_the_last_login(self):
        w=self.window;key='Character One'
        w.add_character('Ranger Two','Ranger',key)
        self.assertTrue(w.remove_character(key,'Character One',confirm=False))
        self.assertEqual(w.account_characters[key],['Ranger Two'])
        self.assertFalse(w.remove_character(key,'Ranger Two',confirm=False))
        self.assertEqual(w.row_character(key,'Ministerial'),'Ranger Two')
        from qt_app import parse_characters,read_ini_text
        self.assertEqual(list(parse_characters(read_ini_text(w.characters_ini())[0])),['Ranger Two'])

    def test_launch_uses_the_farm_character_and_locks_the_farm(self):
        w=self.window;key='Character One'
        w.broker=Mock();w.broker.call.return_value={'identifier':'abc','pid':99}
        with patch('qt_app.RemoteProcess',return_value=FakeOwnedProcess(None)):w.launch([key])
        w.broker.call.assert_called_once_with('launch',exe=str(w.exe.resolve()),character='Character One')
        self.assertEqual(w.sessions[key]['character'],'Character One')
        self.assertFalse(w.row_widgets[key]['farm'].isEnabled())
        w.row_widgets[key]['farm'].setCurrentText('Fiber')
        self.assertEqual(w.account_record(key)['farm'],'Ministerial')

    def test_migration_keeps_main_character_and_marks_fiber_choice_as_ranger(self):
        import json as _json
        from qt_app import Desktop,account_key
        folder=Path(self.temp.name)
        (folder/'Config'/'characters.ini').write_text('[Zed Main]\nEmail = one@example.com\n[Aim Ranger]\nEmail = one@example.com\n')
        key=account_key('one@example.com','Zed Main')
        (folder/'EncounterHub'/'settings.json').write_text(_json.dumps({'bot_path':str(folder/'Encounter_ReBuilt.exe'),'selected':['Zed Main'],
            'account_supply_profiles':{'Zed Main':{'automatic_profile':'Grail of Might','manual_profile':'Res Scrolls'}},
            'accounts':{key:{'farm':'Fiber','characters':{'Fiber':'Aim Ranger'}}}}))
        with patch.dict(os.environ,{'LOCALAPPDATA':str(folder)}):window=Desktop('test',start_supervisor=False)
        try:
            self.assertEqual(list(window.rows),[key])
            self.assertEqual(window.account_characters[key],['Aim Ranger','Zed Main'])
            self.assertEqual(window.character_profession('Aim Ranger'),'Ranger')
            self.assertEqual(window.row_character(key),'Aim Ranger')
            self.assertEqual(window.row_character(key,'Ministerial'),'Zed Main')
            self.assertEqual(window.row_widgets[key]['automatic'].currentText(),'Grail of Might')
            self.assertEqual(window.checked,{key})
        finally:
            window.monitor_stop.set();window.monitor_worker.join(timeout=5);window.restarting=True;window.close();self.app.processEvents()

    def test_fiber_without_ranger_is_not_launched(self):
        w=self.window;key='Character One';w.broker=Mock()
        w.row_widgets[key]['farm'].setCurrentText('Fiber')
        w.launch([key])
        w.broker.call.assert_not_called()
        self.assertIn('No Ranger',w.tree.set(key,'status'))

    def test_update_check_offers_a_bot_program_that_stayed_old(self):
        import hashlib,hub,app_main,time
        w=self.window;root=Path(self.temp.name)/'install';files={}
        for name in ('app_main.py','hub.py','Launch Hub.vbs','Launch Hub.cmd','update.json','bot/Encounter ReBuilt/Encounter_ReBuilt.au3','bot/Encounter ReBuilt/Encounter_ReBuilt.exe'):
            path=root/name.removeprefix('bot/');path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(b'x');files[name]=hashlib.sha256(b'x').hexdigest()
        files['bot/Encounter ReBuilt/Encounter_ReBuilt.exe']='0'*64  # built on this PC: differs from the release, and that is fine
        manifest=json.dumps({'format':1,'version':app_main.VERSION,'files':files}).encode()
        def check():
            w.busy_update=False
            with patch.object(hub,'ROOT',root),patch.object(hub,'api',return_value={'object':{'sha':'c'}}),patch.object(hub,'remote_file',return_value=manifest):
                w.check_update();deadline=time.monotonic()+10
                while w.busy_update and time.monotonic()<deadline:self.app.processEvents();time.sleep(0.02)
            return w.update_available
        self.assertFalse(check());self.assertIn('up to date',w.notice.text())
        (root/'Encounter ReBuilt'/app_main.BOT_OUTDATED).write_text('x');self.assertTrue(check());self.assertIn('Encounter_ReBuilt.exe',w.notice.text())

    def test_update_buttons_position_and_no_silent_install(self):
        self.assertLess(self.window.check_button.pos().y(),self.window.update_button.pos().y())
        self.assertFalse(self.window.update_button.isEnabled())
        self.assertFalse(self.window.busy_update)
    def test_restart_does_not_send_shutdown(self):
        w=self.window;w.broker=Mock();w.monitor_stop.set();w.monitor_worker.join(timeout=5)
        with patch('qt_app.subprocess.Popen') as spawn:w.restart()
        spawn.assert_called_once();w.broker.call.assert_not_called();self.assertTrue(w.restarting)



class BundleHashing(unittest.TestCase):
    def test_text_bundle_hash_ignores_windows_line_endings(self):
        from qt_app import bundle_digest
        lf=b'line one\nline two\n'
        crlf=b'line one\r\nline two\r\n'
        self.assertEqual(bundle_digest(lf,'qt_app.py'),bundle_digest(crlf,'qt_app.py'))
        self.assertNotEqual(bundle_digest(lf,'image.png'),bundle_digest(crlf,'image.png'))

if __name__=='__main__':unittest.main()

@unittest.skipUnless(sys.platform=='win32','Windows supervisor integration')
class RealSupervisor(unittest.TestCase):
    def test_client_exit_reconnect_and_selective_shutdown(self):
        import subprocess
        with tempfile.TemporaryDirectory() as directory:
            endpoint=Path(directory)/'endpoint.json'
            repo=Path(__file__).resolve().parents[1]
            keeper=subprocess.Popen([sys.executable,'-c','from pathlib import Path;from supervisor import serve;serve(Path('+repr(str(endpoint))+'))'],cwd=repo,creationflags=subprocess.CREATE_NO_WINDOW)
            unrelated=subprocess.Popen([sys.executable,'-c','import time;time.sleep(60)'],creationflags=subprocess.CREATE_NO_WINDOW)
            broker=None
            try:
                deadline=time.monotonic()+10
                while not endpoint.exists() and time.monotonic()<deadline:time.sleep(.05)
                details=json.loads(endpoint.read_text());broker=supervisor.Broker(details)
                # The first GUI-like client launches bots and then completely exits.
                program='import json,sys;from supervisor import Broker; b=Broker('+repr(details)+'); print(json.dumps(b.call("launch",exe=sys.executable,character="Live Bot",arguments=["-c","import subprocess,sys,time;subprocess.Popen([sys.executable,\\\"-c\\\",\\\"import time;time.sleep(60)\\\"]);time.sleep(60)"])))'
                first=subprocess.run([sys.executable,'-c',program],cwd=repo,capture_output=True,text=True,timeout=10)
                self.assertEqual(first.returncode,0,first.stderr)
                record=json.loads(first.stdout);identifier=record['identifier']
                deadline=time.monotonic()+10
                while len(broker.call('members',identifier=identifier))<2 and time.monotonic()<deadline:time.sleep(.05)
                replacement=supervisor.Broker(json.loads(endpoint.read_text()))
                self.assertIsNone(replacement.call('poll',identifier=identifier))
                self.assertTrue(replacement.call('snapshot')[0]['active'])
                replacement.call('stopbot',identifier=identifier)
                deadline=time.monotonic()+10
                while replacement.call('poll',identifier=identifier) is None and time.monotonic()<deadline:time.sleep(.05)
                self.assertIsNotNone(replacement.call('poll',identifier=identifier))
                replacement.call('shutdown',identifier=identifier)
                deadline=time.monotonic()+10
                while replacement.call('members',identifier=identifier) and time.monotonic()<deadline:time.sleep(.05)
                self.assertEqual(replacement.call('members',identifier=identifier),[])
                self.assertIsNone(unrelated.poll())
                replacement.call('exit');keeper.wait(timeout=10)
            finally:
                if broker and keeper.poll() is None:
                    try:
                        for record in broker.call('snapshot'):broker.call('shutdown',identifier=record['identifier'])
                        broker.call('exit')
                    except OSError:pass
                if keeper.poll() is None:keeper.terminate()
                keeper.wait(timeout=10);unrelated.terminate();unrelated.wait(timeout=10)

class Accounts(unittest.TestCase):
    def test_bulk_add_rejects_duplicate_existing_and_batch_login_emails(self):
        from qt_app import validate_new_account_emails
        existing={'Main':{'email':'six@example.com'}}
        with self.assertRaisesRegex(ValueError,'already used'):
            validate_new_account_emails([{'email':'SIX@example.com'}],existing)
        with self.assertRaisesRegex(ValueError,'more than once'):
            validate_new_account_emails([{'email':'seven@example.com'},{'email':' SEVEN@example.com '}],existing)
        validate_new_account_emails([{'email':'seven@example.com'},{'email':'eight@example.com'}],existing)

    def test_new_accounts_append_after_existing_account_order(self):
        from qt_app import append_account_order,account_key
        existing={'Alpha':{'email':'a@example.com'},'Bravo':{'email':'b@example.com'}}
        records=[{'character':'Charlie','email':'c@example.com'},
                 {'character':'Delta','email':'d@example.com'}]
        order=append_account_order([],existing,records)
        self.assertEqual(order,[account_key('a@example.com','Alpha'),
                                account_key('b@example.com','Bravo'),
                                account_key('c@example.com','Charlie'),
                                account_key('d@example.com','Delta')])
        self.assertEqual(append_account_order(order,existing,records),order)

    def test_dpapi_password_round_trip_preserves_unicode_and_special_characters(self):
        if sys.platform!='win32':self.skipTest('Windows DPAPI required')
        import ctypes
        from ctypes import wintypes
        from qt_app import protect_account_password
        password="z'0dr£J25'-g"
        protected=protect_account_password(password)
        self.assertTrue(protected.startswith('{DPAPI}'))
        raw=bytes.fromhex(protected[len('{DPAPI}'):])
        class Blob(ctypes.Structure):
            _fields_=[('size',wintypes.DWORD),('data',ctypes.c_void_p)]
        source=Blob(len(raw),ctypes.cast(ctypes.create_string_buffer(raw),ctypes.c_void_p));target=Blob()
        api=ctypes.windll.crypt32.CryptUnprotectData
        api.argtypes=[ctypes.POINTER(Blob),ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,wintypes.DWORD,ctypes.POINTER(Blob)]
        api.restype=wintypes.BOOL
        self.assertTrue(api(ctypes.byref(source),None,None,None,None,1,ctypes.byref(target)))
        try:self.assertEqual(ctypes.string_at(target.data,target.size).decode('utf-8'),password)
        finally:ctypes.windll.kernel32.LocalFree(target.data)

    def test_characters_sharing_an_email_form_one_account(self):
        from qt_app import parse_characters,group_accounts
        text='[Main A]\nEmail = one@example.com\n[Ranger A]\nemail=ONE@example.com\n[Other]\nEmail = two@example.com\n[Loose]\n'
        groups=dict(group_accounts(parse_characters(text)))
        self.assertIn(['Main A','Ranger A'],list(groups.values()))
        self.assertIn(['Other'],list(groups.values()))
        self.assertEqual(groups['Loose'],['Loose'])
        self.assertNotIn('one@example.com',' '.join(groups))
    def test_clone_keeps_login_lines_and_utf16_encoding(self):
        from qt_app import clone_character_section,parse_characters,read_ini_text
        with tempfile.TemporaryDirectory() as directory:
            path=Path(directory)/'characters.ini'
            path.write_bytes('[Main]\r\nEmail = one@example.com\r\nPwd = {SEC}ABC\r\nFilePath = C:\\GW\\Gw.exe\r\n'.encode('utf-16'))
            self.assertTrue(clone_character_section(path,'Main','Ranger'))
            self.assertFalse(clone_character_section(path,'Main','Ranger'))
            text,encoding=read_ini_text(path)
            self.assertEqual(encoding,'utf-16')
            sections=parse_characters(text)
            self.assertEqual(sections['Ranger'],sections['Main'])

class StepUsesSessionCharacter(unittest.TestCase):
    def test_bot_character_list_is_matched_by_session_character(self):
        import app_main
        hub=Mock();reports=[];hub.report=lambda *args:reports.append(args)
        native=hub.native;native.u.IsWindow.return_value=True;native.title.return_value='Encounter Re:Built'
        native.children.return_value=[7];native.kind.return_value='ComboBox'
        def text(handle,message=0xD,index=None):
            return {0:'1 - Main',1:'2 - Ranger'}.get(index,'') if message==0x148 else ''
        native.text.side_effect=text
        native.u.PostMessageW.return_value=True
        process=Mock();process.poll.return_value=None;process.games.return_value=[]
        session=dict(process=process,phase='select',deadline=time.monotonic()+60,pending=None,window=5,controls=None,next_games=0,stopping=False,character='Ranger')
        app_main.Hub.step(hub,'account-row',session)
        native.u.PostMessageW.assert_called_once_with(7,0x14E,1,0)
        self.assertEqual(session['phase'],'start')

class MinimizeOnStart(unittest.TestCase):
    def test_new_bot_minimized_once(self):
        from app_main import minimize_started_bot
        native=Mock();native.u.ShowWindowAsync.return_value=True
        session={'minimize_on_start':True,'minimized':False}
        minimize_started_bot(native,123,session);minimize_started_bot(native,123,session)
        native.u.ShowWindowAsync.assert_called_once_with(123,6)
    def test_reconnected_bot_is_not_minimized(self):
        from app_main import minimize_started_bot
        native=Mock()
        minimize_started_bot(native,123,{'minimize_on_start':False,'minimized':False})
        native.u.ShowWindowAsync.assert_not_called()

class RecoveryStart(unittest.TestCase):
    def native(self):
        native=Mock();native.kind.return_value='ComboBox';native.text.return_value='1 - Char';native.click.return_value=True
        return native
    def test_one_attempt_waits_two_minutes(self):
        from app_main import recover_start
        native=self.native();session={}
        status=recover_start(native,'Char',session,[12],{'Start':34},now=100)
        self.assertIn('Recovery Start sent',status);self.assertEqual(session['deadline'],220)
        self.assertEqual(session['phase'],'recovering')
        self.assertIn('did not confirm',recover_start(native,'Char',session,[12],{'Start':34},now=221))
        native.click.assert_called_once_with(34)
    def test_pause_resume_are_never_clicked(self):
        from app_main import recover_start
        native=self.native()
        recover_start(native,'Char',{},[12],{'Pause':34,'Resume':56},now=100)
        native.click.assert_not_called()
    def test_wrong_character_is_not_started(self):
        from app_main import recover_start
        native=self.native();native.text.return_value='Other Char'
        self.assertIn('does not match',recover_start(native,'Char',{},[12],{'Start':34},now=100))
        native.click.assert_not_called()
    def test_disabled_start_does_not_count_as_sent(self):
        from app_main import recover_start
        native=self.native();native.click.return_value=False;session={}
        self.assertIn('disabled',recover_start(native,'Char',session,[12],{'Start':34},now=100))
        self.assertNotIn('recovery_attempted',session)

