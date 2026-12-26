"""A player waits for a trade: the bot drops its run without restarting the game. Runs the bot's real functions in AutoIt."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOT = ROOT / 'Encounter ReBuilt - PUBLIC'
MAIN = (BOT / 'Encounter_ReBuilt.au3').read_text(encoding='utf-8')
ADDONS = (BOT / 'Files' / 'AddOns.au3').read_text(encoding='utf-8')
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'


def func(source, name):
    return re.search(r'^Func ' + name + r'\(.*?^EndFunc', source, re.S | re.M).group(0) + '\n'


STUBS = r'''
#NoTrayIcon
Global Const $GC_I_BOTSTATE_IDLE = 0, $GC_I_BOTSTATE_RUN = 1, $GC_I_BOTSTATE_TRADE = 2, $GC_I_INVRETRY = 0
Global $g_b_BotInitialized = True, $g_b_SupplyBusy = False, $g_b_ForcePauseRequested = False, $g_b_PauseRequested = False
Global $g_b_CanContinue = True, $g_b_Heartbeat = True, $g_b_InvHeld = False, $g_b_AutoTradeReady = False
Global $g_i_BotState = $GC_I_BOTSTATE_RUN, $g_s_InvJobAfter = "", $GameRuns = True, $Idle = False, $Entered = True
Func Say($s)
	ConsoleWrite($s & @LF)
EndFunc
Func AddOns_Out($s)
EndFunc
Func AddOns_GWRunning()
	Return $GameRuns
EndFunc
Func Inv_JobPath($s = ".tsv")
	Return @ScriptDir & "\job" & $s
EndFunc
Func Inv_RunJobAtStart() ; what the real one does to the flags
	$g_s_InvJobAfter = StringRegExp(FileRead(Inv_JobPath()), "after\t(\w+)", 1)[0]
	FileDelete(Inv_JobPath())
	Say("job aborted=" & $g_b_InvRunAborted & " force=" & $g_b_ForcePauseRequested & " canContinue=" & $g_b_CanContinue)
	Sleep(700) ; long enough for the flag watcher, which must stay quiet
	If $g_b_InvRunAborted Then Say("aborted again")
	If $g_s_InvJobAfter = "pause" Then $g_b_PauseRequested = True
	Return $Idle
EndFunc
Func Farm_SetupFunc()
	Return "Setup"
EndFunc
Func Setup()
EndFunc
Func HeartbeatStep($a, $b)
	Say("setup")
	Return True
EndFunc
Func GUI_BotStateRender()
EndFunc
Func GUI_SetBotState($i)
	$g_i_BotState = $i
EndFunc
Func EnterQuest()
	Return $Entered
EndFunc
Func FailHeartbeat($s)
	Say("heartbeat failure")
	Return False
EndFunc
Func IsAlive($s)
	Return True
EndFunc
Func Job($s_After)
	FileWrite(Inv_JobPath() & ".tmp", "id" & @TAB & "1" & @CRLF & "after" & @TAB & $s_After & @CRLF & "now" & @TAB & "1" & @CRLF)
	FileMove(Inv_JobPath() & ".tmp", Inv_JobPath(), 1)
EndFunc
Func State()
	Say("state=" & $g_i_BotState & " force=" & $g_b_ForcePauseRequested & " pause=" & $g_b_PauseRequested & " aborted=" & $g_b_InvRunAborted)
EndFunc
AdlibRegister("Inv_AbortTick", 500)
'''


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class RunAbortTests(unittest.TestCase):
    def run_bot(self, body):
        start = ADDONS.index('Global $g_b_InvRunAborted = False')
        code = ADDONS[start:ADDONS.index('EndFunc   ;==>Inv_RunSleep')] + 'EndFunc\n' + func(MAIN, 'HeartbeatEnterQuest')
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / 'bot.au3'
            script.write_text(code + STUBS + body, encoding='utf-8-sig')
            result = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(script)], capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stdout)
            return result.stdout.splitlines()

    def test_a_run_ends_within_a_second_and_farming_goes_on_after_the_trade(self):
        self.assertEqual(self.run_bot('''
Say("without a job " & Inv_RunSleep(300) & Inv_RunWaitingJob())
Job("farm")
Local $h = TimerInit()
Say("dropped " & Inv_RunSleep(20000) & " " & (TimerDiff($h) < 1500))
Say("done " & Inv_RunWaitingJob())
State()
Say("again " & Inv_RunWaitingJob())
'''), ['without a job FalseFalse', 'dropped True True', 'job aborted=False force=False canContinue=False', 'setup', 'done True',
       'state=1 force=False pause=False aborted=False', 'again False'])

    def test_paused_bots_stay_paused_and_held_ones_idle(self):
        self.assertEqual(self.run_bot('''
$g_i_BotState = $GC_I_BOTSTATE_IDLE
Job("pause")
Inv_RunWaitingJob()
State()
$Idle = True
Job("hold")
Inv_RunWaitingJob()
State()
'''), ['job aborted=False force=False canContinue=False', 'setup', 'state=0 force=False pause=False aborted=False',
       'job aborted=False force=False canContinue=False', 'state=0 force=False pause=False aborted=False'])

    def test_a_pause_the_user_asked_for_survives(self):
        self.assertEqual(self.run_bot('''
$g_b_ForcePauseRequested = True
Job("farm")
Inv_RunSleep(5000)
Inv_RunWaitingJob()
State()
''')[-1], 'state=1 force=True pause=False aborted=False')

    def test_a_job_that_was_cancelled_or_a_lost_game_lets_go_of_the_run(self):
        self.assertEqual(self.run_bot('''
Job("farm")
Inv_RunSleep(5000)
FileDelete(Inv_JobPath())
Say(Inv_RunWaitingJob())
State()
Job("farm")
$GameRuns = False
Say(Inv_RunWaitingJob())
Say($g_b_Heartbeat & FileExists(Inv_JobPath()))
'''), ['True', 'state=1 force=False pause=False aborted=False', 'True', 'False1'])  # after the restart of the game the job is still there

    def test_buying_consumables_is_not_broken_off(self):
        self.assertEqual(self.run_bot('$g_b_SupplyBusy = True\nJob("farm")\nSay(Inv_RunSleep(1500))\n'), ['False'])

    def test_a_busy_bot_shows_that_it_is_coming(self):
        self.assertEqual(self.run_bot('''
$g_b_SupplyBusy = True
Job("farm")
FileSetTime(Inv_JobPath(), "20200101000000")
Sleep(1200)
Say(StringLeft(FileGetTime(Inv_JobPath(), 0, 1), 4) > 2020)
'''), ['True'])

    def test_stopping_on_the_way_to_the_quest_does_not_close_the_game(self):
        self.assertEqual(self.run_bot('''
$Entered = False
Say(HeartbeatEnterQuest())
$g_b_ForcePauseRequested = True
Say(HeartbeatEnterQuest())
'''), ['heartbeat failure', 'False', 'False'])


class RunLoopTests(unittest.TestCase):
    def test_no_step_of_the_ministerial_run_waits_past_an_abort(self):
        for name in ('PrepareToFight', 'RunToStairs', 'WaitForFoes', 'Spike', 'Fight', 'PickUpLoot'):
            code = func(MAIN, name)
            self.assertFalse(re.search(r'(?<!Run)Sleep ?\(([1-9]\d{3,})\)', code), name)
            self.assertTrue('g_b_InvRunAborted' in code or 'CanContinue()' in code, name)
        for name in ('PrepareToFight', 'RunToStairs'):
            lines = [line.strip() for line in func(MAIN, name).splitlines()]
            for i, line in enumerate(lines[:-2]):
                if line.startswith('AddOns_MoveTo('):
                    self.assertEqual(lines[i + 1], 'If $g_b_InvRunAborted Then Return', (name, line))

    def test_every_job_leaves_the_explorable_area_first(self):
        code = func(ADDONS, 'Inv_RunJobAtStart')
        leave = code.index('Map_GetInstanceInfo("IsExplorable")')
        self.assertLess(leave, code.index('AddOns_RndTravel($GC_I_MAP_ID_OUTPOST)'))
        for job in ('Inv_RunScan(', 'Inv_RunDelete(', 'Inv_RunMove(', 'Inv_RunReceive(', 'Inv_RunTrade(', 'Inv_Snapshot('):
            self.assertLess(leave, code.index(job))

    def test_the_main_loop_takes_the_job_before_anything_else(self):
        loop = func(MAIN, 'Main').split('While True', 1)[1]
        self.assertLess(loop.index('Inv_RunWaitingJob()'), loop.index('Inv_HoldTick()'))
        self.assertIn('AdlibRegister("Inv_AbortTick", 500)', MAIN)


if __name__ == '__main__':
    unittest.main()
