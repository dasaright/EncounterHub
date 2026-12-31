"""How long the bot's own pauses take: the real character switch and trade window code on a simulated game."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILES = Path(os.environ.get('BOT_FILES') or ROOT / 'Encounter ReBuilt - PUBLIC' / 'Files')  # another version, to compare
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'


def func(name, file='AddOns.au3'):
    text = (FILES / file).read_text(encoding='utf-8')
    return re.search(r'^Func ' + name + r'\(.*?^EndFunc', text, re.S | re.M).group(0).replace('ControlSend(', 'Key(') + '\n'


COMMON = r'''
#NoTrayIcon
Global $T0 = TimerInit(), $Log = ""
Func Say($s)
	ConsoleWrite($s & @LF)
EndFunc
Func AddOns_GWRunning()
	Return True
EndFunc
Func Inv_Cancelled()
	Return False
EndFunc
'''

# The screen shows $ShowAt ms after logging out and answers keys from $KeysAt on. Until then memory holds the login's data.
SELECT = r'''
Global $g_d_EquipItem = DllStructCreate("dword;dword;dword;dword"), $g_p_EquipItem = 0, $GC_I_INV_UIMSG_LOGOUT = 1
Global $ShowAt = Int($CmdLine[1]), $KeysAt = Int($CmdLine[2]), $NewPtr = Int($CmdLine[3]), $Lag = Int($CmdLine[4])
Global $Names[5] = ["Ann", "Bob", "Cid", "Dee", "Eve"], $Chosen = 3, $Pending[0], $In = "Dee", $Loading = 0, $Entered = "", $Keys = 0
Func Core_Enqueue($a, $b)
	$T0 = TimerInit()
	$In = ""
EndFunc
Func Work()
	While UBound($Pending) > 0
		If TimerDiff($Pending[0]) < $Lag Then Return
		$Chosen = Mod($Chosen + 1, 5)
		For $i = 1 To UBound($Pending) - 1
			$Pending[$i - 1] = $Pending[$i]
		Next
		ReDim $Pending[UBound($Pending) - 1]
	WEnd
EndFunc
Func Key($h, $a, $b, $k)
	Work()
	If TimerDiff($T0) < $KeysAt Then Return
	$Keys += 1
	If $k = "{RIGHT}" Then
		ReDim $Pending[UBound($Pending) + 1]
		$Pending[UBound($Pending) - 1] = TimerInit()
	ElseIf $k = "{ENTER}" And $Entered = "" Then
		$Entered = $Names[$Chosen]
		$Loading = TimerInit()
	EndIf
EndFunc
Func Scanner_GetWindowHandle()
	Return 1
EndFunc
Func Utils_MakeInt32($n)
	Return $n
EndFunc
Func PreGame_Ptr()
	Return ($NewPtr And TimerDiff($T0) > $ShowAt) ? 222 : 111
EndFunc
Func PreGame_ChosenCharacter()
	Work()
	Return $Chosen
EndFunc
Func PreGame_CharName($i)
	Return $Names[$i]
EndFunc
Func Inv_CaptureRoster()
	Return True
EndFunc
Func Map_InitMapIsLoaded()
EndFunc
Func Map_WaitMapIsLoaded($ms)
	Local $t = TimerInit()
	While TimerDiff($t) < $ms
		If $Entered <> "" And TimerDiff($Loading) > 300 Then
			$In = $Entered
			Return True
		EndIf
		Sleep(20)
	WEnd
	Return False
EndFunc
Func Inv_CurrentName()
	Return $In
EndFunc
Func AddOns_Out($s)
EndFunc
Func Inv_RelogFailed($s, $t)
	Say("failed at " & $s)
	Return False
EndFunc
'''

# Both sides of a trade answer within $Ping ms, like the server does.
TRADE = r'''
Global Const $GC_I_INVJOB_OP = 0, $GC_I_INVROW_ITEMID = 0, $GC_I_INVROW_QTY = 1, $GC_I_STOC_TRADE_ACK_EXECUTED = 3
Global $g_s_InvPartnerNow = "", $Ping = 120, $Open = 0, $Offered = 0, $OfferAt = 0, $Submit = 0, $Accept = 0, $Early = False, $Lost = Int($CmdLine[1]), $g_av2_InvJobItems[1][1] = [["put"]]
Func Inv_BatchQuantities(ByRef $b)
	Return $b
EndFunc
Func Inv_BatchGone(ByRef $b, ByRef $q)
	Return $Accept <> 0 And TimerDiff($Accept) > 2 * $Ping
EndFunc
Func Inv_TradeOpen()
	Return $Open <> 0 And TimerDiff($Open) > $Ping And Not ($Accept <> 0 And TimerDiff($Accept) > $Ping)
EndFunc
Func Inv_TradeWithPartner()
	Return Inv_TradeOpen()
EndFunc
Func Inv_OfferMatches(ByRef $b)
	Return Trade_GetTradeInfo("PlayerItemCount") = UBound($b)
EndFunc
Func Trade_CancelTrade()
	Say("cancelled")
EndFunc
Func Trade_InitiateTrade($a)
	If $Lost > 0 Then
		$Lost -= 1
		Return
	EndIf
	$Open = TimerInit()
EndFunc
Func Trade_OfferItem($i, $n)
	If $OfferAt <> 0 And TimerDiff($OfferAt) < $Ping Then Say("offered twice")
	$Offered += 1
	$OfferAt = TimerInit()
EndFunc
Func Trade_SubmitOffer($g)
	If $Submit <> 0 Then Say("submitted twice")
	$Submit = TimerInit()
EndFunc
Func Trade_AcceptTrade()
	If TimerDiff($Submit) < $Ping Then $Early = True
	If $Accept = 0 Then $Accept = TimerInit()
EndFunc
Func Trade_GetTradeInfo($s)
	Switch $s
		Case "PlayerItemCount"
			Return $Offered - ($OfferAt <> 0 And TimerDiff($OfferAt) < $Ping ? 1 : 0)
		Case "IsSubmitted"
			Return $Submit <> 0 And TimerDiff($Submit) > $Ping And $Accept = 0
		Case "IsConfirmed"
			Return $Accept <> 0
		Case "PartnerName"
			Return "Pal"
	EndSwitch
	Return 0
EndFunc
Func StoC_UpdateTrade()
EndFunc
Func StoC_GetTradeInfo($s)
	If $s = "PartnerSubmitted" Then Return $Submit <> 0 And TimerDiff($Submit) > $Ping
	Return $Accept <> 0 And TimerDiff($Accept) > $Ping ? $GC_I_STOC_TRADE_ACK_EXECUTED : 0
EndFunc
'''


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class TradeSpeedTests(unittest.TestCase):
    def play(self, script, *arguments):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'bot.au3'
            path.write_text(COMMON + script, encoding='utf-8-sig')
            done = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(path), *map(str, arguments)], capture_output=True, text=True, timeout=60)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return done.stdout.split('\n')[:-1]

    def switch(self, to, show=900, keys=1300, new=0, lag=60):
        script = SELECT + func('Inv_Relog') + func('GUI_EnterCharacter', 'GUI.au3') + \
            'Local $ok = Inv_Relog("%s")\nSay($ok & " " & $In & " " & Int(TimerDiff($T0)))\n' % to
        ok, name, ms = self.play(script, show, keys, new, lag)[-1].split()
        self.assertEqual((ok, name), ('True', to))
        return int(ms)

    def test_the_next_character_enters_right_after_the_screen_answers(self):
        for to, new in (('Eve', 0), ('Cid', 0), ('Bob', 1)):
            self.assertLess(self.switch(to, new=new), 1300 + 2700, to)  # 300 ms of it are the simulated loading

    def test_slow_screens_and_late_answers_still_get_the_right_character(self):
        self.switch('Cid', keys=4000)
        self.switch('Cid', lag=450)
        self.switch('Cid', lag=700)

    def test_seven_items_change_hands_quickly(self):
        batch = 'Local $b[7][2]\nLocal $ok, $t = TimerInit()\n$ok = Inv_TradeSession(5, $b)\nSay($ok & " " & Int(TimerDiff($t)) & " " & $Offered & " " & $Early)\n'
        for lost, limit in ((0, 3000), (1, 7500)):  # a request nobody received is repeated
            lines = self.play(TRADE + func('Inv_TradeSession') + batch, lost)
            self.assertEqual(len(lines), 1, lines)
            ok, ms, offered, early = lines[0].split()
            self.assertEqual((ok, offered, early), ('True', '7', 'False'))
            self.assertLess(int(ms), limit)


if __name__ == '__main__':
    unittest.main()
