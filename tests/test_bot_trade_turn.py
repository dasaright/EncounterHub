"""Runs the bot's real Inv_TakeTurn/Inv_EndTurn in several AutoIt programs at once: only one may trade with a player."""
import os
import re
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDONS = ROOT / 'Encounter ReBuilt - PUBLIC' / 'Files' / 'AddOns.au3'
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'

STUBS = r'''
#NoTrayIcon
Global Const $GC_I_INVJOB_OP = 0
Global $g_av2_InvJobItems[1][1] = [[$CmdLine[3]]], $g_s_InvJobPartner = $CmdLine[2], $Said = ""
Func Say($s)
	FileWriteLine($CmdLine[4] & "." & $CmdLine[1] & ".log", StringFormat("%020.0f", TimerInit()) & " " & $CmdLine[1] & " " & $s)
EndFunc
Func Inv_Cancelled()
	Return FileExists($CmdLine[4] & "." & $CmdLine[1] & ".cancel")
EndFunc
Func AddOns_GWRunning()
	Return True
EndFunc
Func Inv_DistrictLabel()
	Return "International 1"
EndFunc
Func Inv_Status($s)
	If $s <> $Said Then Say("waits")
	$Said = $s
EndFunc
Func Inv_SyncTraders()
EndFunc
Func Inv_TradeOpen()
	Return False
EndFunc
Func Trade_CancelTrade()
EndFunc
Func Inv_FindPartner()
	Return 0
EndFunc
Func AddOns_GetDistance($a, $b)
	Return 0
EndFunc
Func Agent_GoPlayer($a)
EndFunc
'''
MAIN = r'''
If Inv_TakeTurn($CmdLine[1]) And Inv_TakeTurn($CmdLine[1]) Then
	Say("trades")
	Sleep(Int($CmdLine[5]))
	If $CmdLine[5] = "99" Then ProcessClose(@AutoItPID)
	Say("ends")
	Inv_EndTurn()
Else
	Say("called off")
EndIf
'''


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class TradeTurnTests(unittest.TestCase):
    def setUp(self):
        source = ADDONS.read_text(encoding='utf-8')
        code = re.search(r'^Global \$g_h_InvTurn = 0.*?^EndFunc   ;==>Inv_EndTurn', source, re.S | re.M).group(0)
        self.dir = tempfile.TemporaryDirectory()
        self.script = Path(self.dir.name) / 'bot.au3'
        self.script.write_text(STUBS + code + MAIN, encoding='utf-8-sig')
        self.log = Path(self.dir.name) / 'log'
        self.player = 'Pal %d %d' % (os.getpid(), time.time_ns())
        self.bots = []

    def tearDown(self):
        for bot in self.bots:
            bot.kill()
            bot.wait()
        self.dir.cleanup()

    def bot(self, name, player=None, op='', hold=600):
        self.bots.append(subprocess.Popen([str(AUTOIT), '/ErrorStdOut', str(self.script), name, player or self.player, op, str(self.log), str(hold)]))

    def lines(self):
        """What all bots did, in order. Each writes its own file: AutoIt programs overwrite each other's lines in a shared one."""
        written = [line for path in Path(self.dir.name).glob('*.log') for line in path.read_text().splitlines()]
        return [line.split(' ', 1)[1] for line in sorted(written) if ' ' in line]

    def until(self, line):
        end = time.time() + 15
        while line not in self.lines():
            self.assertLess(time.time(), end, (line, self.lines()))
            time.sleep(0.02)

    def test_one_after_another(self):
        self.bot('a')
        self.until('a trades')
        self.bot('b')
        self.bot('c')
        for name in 'bc':
            self.until(name + ' ends')
        lines = [line for line in self.lines() if 'waits' not in line]
        self.assertEqual(lines[:2], ['a trades', 'a ends'])
        self.assertEqual(sorted(lines[2:]), ['b ends', 'b trades', 'c ends', 'c trades'])
        self.assertEqual(lines[2][0], lines[3][0])
        self.assertIn('b waits', self.lines())

    def test_a_closed_bot_frees_its_turn(self):
        self.bot('a', hold=99)
        self.until('a trades')
        self.bot('b')
        self.until('b ends')
        self.assertNotIn('a ends', self.lines())

    def test_other_players_and_own_bots_do_not_wait(self):
        self.bot('a', hold=2500)
        self.until('a trades')
        self.bot('b', player=self.player + ' x')
        self.bot('c', op='put')
        self.until('b ends')
        self.until('c ends')
        self.assertNotIn('a ends', self.lines())

    def test_a_waiting_bot_can_be_called_off(self):
        self.bot('a', hold=2500)
        self.until('a trades')
        self.bot('b')
        self.until('b waits')
        Path(str(self.log) + '.b.cancel').touch()
        self.until('b called off')
        self.assertNotIn('a ends', self.lines())


if __name__ == '__main__':
    unittest.main()
