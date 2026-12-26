"""Runs the bot's real MapRetry functions in AutoIt against a simulated game client."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOT = ROOT / 'Encounter ReBuilt - PUBLIC' / 'Encounter_ReBuilt.au3'
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'

STUBS = r'''
#NoTrayIcon
Global Const $GC_S_SETTINGS_INI_PATH = @ScriptDir & "\settings.ini"
Global Const $GC_I_MAP_ID_OUTPOST = 194, $GC_I_MAP_ID_OUTPOST_EVENT = 817, $GC_I_MAP_ID_EXPLORABLE = 861
Global Const $GUI_DISABLE = 128, $GUI_ENABLE = 64
Global $g_i_CtrlID_CBX_Rendering = 0, $g_b_ForcePauseRequested = False, $g_i_GWProcessId = @AutoItPID
Global $g_m_RouteTable[]
$g_m_RouteTable[194] = 1
$g_m_RouteTable[4] = 1
Global $Map = 194, $Status = 0, $Loading = False, $WalkFails = 0, $DialogFails = 0, $Walks = 0, $Dialogs = 0
Global $DieAfterWalk = 0, $LateLoad = False, $Log = ""
Func AddOns_Out($s)
	$Log &= $s & @LF
EndFunc
Func Core_GetStatusCode()
	Return $Status
EndFunc
Func AddOns_GWRunning()
	Return $Status = 0 Or $Status = 1
EndFunc
Func Map_GetMapID()
	Return $Map
EndFunc
Func Map_GetInstanceInfo($s)
	Return $Loading
EndFunc
Func PrepareHeroSkillbarsForQuest()
EndFunc
Func Walk()
	$Walks += 1
	If $DieAfterWalk = $Walks Then $Status = 7
	Return $Walks > $WalkFails
EndFunc
Func AddOns_RndTravel($m)
	Return Walk()
EndFunc
Func Pathing_GoMerchant($m)
	Return Walk()
EndFunc
Func Pathing_GoHerald($m)
	Return Walk()
EndFunc
Func AddOns_DialogLoad($i)
	$Dialogs += 1
	If $Dialogs <= $DialogFails Then
		If $LateLoad Then $Map = $GC_I_MAP_ID_EXPLORABLE
		Return False
	EndIf
	$Map = $GC_I_MAP_ID_EXPLORABLE
	Return True
EndFunc
Func Report($v)
	ConsoleWrite("ret=" & ($v ? 1 : 0) & " walks=" & $Walks & " dialogs=" & $Dialogs & " gaveup=" & ($g_b_MapRetry_GaveUp ? 1 : 0) & @LF & $Log)
EndFunc
'''


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class MapRetryTests(unittest.TestCase):
    def run_bot(self, setup, call, ini='1'):
        source = BOT.read_text(encoding='utf-8')
        region = re.search(r'#Region MapRetry\n.*?#EndRegion MapRetry', source, re.S).group(0)
        enter = re.search(r'^Func EnterQuest\(\).*?^EndFunc', source, re.S | re.M).group(0)
        region = region.replace('$GC_I_MAPRETRY_DELAY = 3000', '$GC_I_MAPRETRY_DELAY = 50')
        with tempfile.TemporaryDirectory() as tmp:
            script = Path(tmp) / 'case.au3'
            script.write_text('\n'.join((STUBS, region, enter, setup, f'Report({call})')), encoding='utf-8-sig')
            (Path(tmp) / 'settings.ini').write_text(f'[General]\nMapRetry={ini}\n' if ini else '[General]\n')
            out = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(script)], capture_output=True, text=True, timeout=30)
        self.assertEqual(out.returncode, 0, out.stdout + out.stderr)
        self.assertTrue(out.stdout.startswith('ret='), out.stdout + out.stderr)
        return out.stdout

    MERCHANT = 'MapRetry_Walk("Pathing_GoMerchant", 4, "Merchant")'

    def test_first_walk_works_without_any_retry(self):
        self.assertEqual(self.run_bot('', self.MERCHANT), 'ret=1 walks=1 dialogs=0 gaveup=0\n')

    def test_walk_recovers_and_is_on_by_default(self):
        out = self.run_bot('$WalkFails = 2', self.MERCHANT, ini=None)
        self.assertIn('ret=1 walks=3', out)
        self.assertIn('Retry worked: reached Merchant', out)

    def test_connected_but_stuck_gives_up(self):
        self.assertIn('ret=0 walks=4 dialogs=0 gaveup=1', self.run_bot('$WalkFails = 99', self.MERCHANT))

    def test_lost_connection_is_not_retried(self):
        out = self.run_bot('$WalkFails = 99\n$DieAfterWalk = 1', self.MERCHANT)
        self.assertIn('ret=0 walks=1 dialogs=0 gaveup=0', out)
        self.assertIn('status code 7', out)

    def test_a_map_that_loads_slowly_is_asked_for_again(self):
        travel = 'Report(MapRetry_Travel(194))'
        self.assertIn('ret=1 walks=1 ', self.run_bot('', travel))
        self.assertIn('ret=1 walks=3 ', self.run_bot('$WalkFails = 2', travel))
        self.assertIn('ret=0 walks=4 ', self.run_bot('$WalkFails = 99', travel))
        self.assertIn('ret=0 walks=1 ', self.run_bot('$WalkFails = 99\n$g_b_ForcePauseRequested = True', travel))
        self.assertIn('ret=0 walks=1 ', self.run_bot('$WalkFails = 99\n$DieAfterWalk = 1', travel))

    def test_stop_request_ends_retries(self):
        self.assertIn('ret=0 walks=1 dialogs=0 gaveup=0',
                      self.run_bot('$WalkFails = 99\n$g_b_ForcePauseRequested = True', self.MERCHANT))

    def test_original_routine_with_setting_off(self):
        self.assertEqual(self.run_bot('$WalkFails = 1', self.MERCHANT, ini='0'), 'ret=0 walks=1 dialogs=0 gaveup=0\n')
        self.assertEqual(self.run_bot('$DialogFails = 1', 'EnterQuest()', ini='0'), 'ret=0 walks=1 dialogs=1 gaveup=0\n')

    def test_quest_dialog_is_sent_again(self):
        self.assertIn('ret=1 walks=2 dialogs=2', self.run_bot('$DialogFails = 1', 'EnterQuest()'))

    def test_quest_that_loaded_late_is_accepted(self):
        self.assertIn('ret=1 walks=1 dialogs=1', self.run_bot('$DialogFails = 1\n$LateLoad = True', 'EnterQuest()'))

    def test_quest_gives_up_after_all_attempts(self):
        self.assertIn('ret=0 walks=4 dialogs=4', self.run_bot('$DialogFails = 99', 'EnterQuest()'))

    def test_guild_hall_detection(self):
        for map_id, expected in ((4, 1), (194, 0), (817, 0), (55, 0)):
            self.assertIn(f'ret={expected}', self.run_bot(f'$Map = {map_id}', 'MapRetry_InGuildHall()'))


if __name__ == '__main__':
    unittest.main()
