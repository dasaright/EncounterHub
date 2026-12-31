"""Trades with full bags: other items wait in the chest and come back. The bot's real code on simulated bags."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDONS = (ROOT / 'Encounter ReBuilt - PUBLIC' / 'Files' / 'AddOns.au3').read_text(encoding='utf-8')
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'
REAL = ('Inv_BatchHas', 'Inv_BatchAdd', 'Inv_Withdraw', 'Inv_SlotKey', 'Inv_MoveWhole', 'Inv_Park', 'Inv_ParkFor', 'Inv_Unpark', 'Inv_BuildBatch', 'Inv_ReturnBatch')


def func(name):
    return re.search(r'^Func ' + name + r'\(.*?^EndFunc', ADDONS, re.S | re.M).group(0) + '\n'


# Bag 1 = the bags, 6 = material storage, 8 = the chest. An item is a row number; $Item[row] = model, quantity, bag, slot.
STUBS = r'''
#NoTrayIcon
Global Enum $GC_I_INVENTORY_PTR, $GC_I_INVENTORY_ITEMID, $GC_I_INVENTORY_BAG, $GC_I_INVENTORY_MODELID, $GC_I_INVENTORY_QUANTITY, $GC_I_INVENTORY_SLOT
Global Const $GC_I_INVENTORY_STORAGE1 = 8, $GC_I_INVENTORY_MATERIAL_STORAGE = 6, $GC_I_INV_TRADE_SLOTS = 7, $GC_S_INV_STORAGE = "*"
Global Enum $GC_I_INVJOB_WHO, $GC_I_INVJOB_MODEL, $GC_I_INVJOB_QTY, $GC_I_INVJOB_DONE, $GC_I_INVJOB_NAME, $GC_I_INVJOB_OP, $GC_I_INVJOB_COLS
Global Enum $GC_I_INVROW_ITEMID, $GC_I_INVROW_QTY, $GC_I_INVROW_JOB, $GC_I_INVROW_BAG, $GC_I_INVROW_SLOT, $GC_I_INVROW_CHEST, $GC_I_INVROW_COLS
Global $g_av2_InvJobItems[1][$GC_I_INVJOB_COLS], $g_av2_InvParked[0][6], $g_b_InvJobHold = False
Global $Item[1][4], $BagSlots = 4, $ChestSlots = 6, $Swaps = True, $Stuck = 0
Func Say($s)
	ConsoleWrite($s & @LF)
EndFunc
Func Put($bag, $slot, $model, $n = 1)
	Local $r = UBound($Item)
	ReDim $Item[$r + 1][4]
	$Item[$r][0] = $model
	$Item[$r][1] = $n
	$Item[$r][2] = $bag
	$Item[$r][3] = $slot
EndFunc
Func Job($model, $n, $who = "*")
	$g_av2_InvJobItems[0][$GC_I_INVJOB_WHO] = $who
	$g_av2_InvJobItems[0][$GC_I_INVJOB_MODEL] = $model
	$g_av2_InvJobItems[0][$GC_I_INVJOB_QTY] = $n
	$g_av2_InvJobItems[0][$GC_I_INVJOB_DONE] = 0
	$g_av2_InvJobItems[0][$GC_I_INVJOB_NAME] = "It"
	$g_av2_InvJobItems[0][$GC_I_INVJOB_OP] = ""
EndFunc
Func Show($bag)
	Local $s = ""
	For $i = 1 To ($bag = 1 ? $BagSlots : $ChestSlots)
		Local $r = Item_GetItemBySlot($bag, $i)
		$s &= ($i > 1 ? " " : "") & ($r = 0 ? "-" : $Item[$r][0])
	Next
	Return $s
EndFunc
Func Trade(ByRef $b) ; the player takes it all
	For $i = 0 To UBound($b) - 1
		$Item[$b[$i][0]][2] = 0
		$g_av2_InvJobItems[0][$GC_I_INVJOB_DONE] += $b[$i][1]
	Next
EndFunc
Func Item_GetItemBySlot($bag, $slot)
	For $r = 1 To UBound($Item) - 1
		If $Item[$r][2] = $bag And $Item[$r][3] = $slot Then Return $r
	Next
	Return 0
EndFunc
Func Item_GetItemInfoByPtr($r, $s)
	Return $s = "ModelID" ? $Item[$r][0] : $s = "Quantity" ? $Item[$r][1] : $s = "ItemID" ? $r : 0
EndFunc
Func Item_GetModStruct($r)
	Return ""
EndFunc
Func Item_MoveItem_($r, $bag, $slot, $n = 0)
	If $r = $Stuck Then Return
	Local $o = Item_GetItemBySlot($bag, $slot)
	If $n > 0 And $n < $Item[$r][1] Then
		$Item[$r][1] -= $n
		Return Put($bag, $slot, $Item[$r][0], $n)
	EndIf
	If $o <> 0 And Not $Swaps Then Return
	If $o <> 0 Then
		$Item[$o][2] = $Item[$r][2]
		$Item[$o][3] = $Item[$r][3]
	EndIf
	$Item[$r][2] = $bag
	$Item[$r][3] = $slot
EndFunc
Func Rows($first, $second = 0)
	Local $a[UBound($Item)][6], $n = 0
	For $r = 1 To UBound($Item) - 1
		If $Item[$r][2] <> $first And ($second = 0 Or $Item[$r][2] <> $second) Then ContinueLoop
		$a[$n][0] = $r
		$a[$n][1] = $r
		$a[$n][2] = $Item[$r][2]
		$a[$n][3] = $Item[$r][0]
		$a[$n][4] = $Item[$r][1]
		$a[$n][5] = $Item[$r][3]
		$n += 1
	Next
	ReDim $a[$n][6]
	Return $a
EndFunc
Func Item_GetInventoryArray($a = 1, $b = 1, $c = 1, $d = 1, $e = 0)
	Return Rows(1)
EndFunc
Func Item_GetStorageArray($m = False)
	Return Rows(8, $m ? 6 : 0)
EndFunc
Func Free($bag, $n)
	Local $a[2] = [0, 0]
	For $i = $n To 1 Step -1
		If Item_GetItemBySlot($bag, $i) = 0 Then
			$a[0] = $bag
			$a[1] = $i
		EndIf
	Next
	Return $a
EndFunc
Func AddOns_GetEmptyInventorySlot()
	Return Free(1, $BagSlots)
EndFunc
Func AddOns_GetEmptyStorageSlot()
	Return Free(8, $ChestSlots)
EndFunc
Func AddOns_GetEmptyInventorySlotCount()
	Return $BagSlots - UBound(Rows(1))
EndFunc
Func AddOns_GetEmptyStorageSlotCount()
	Return $ChestSlots - UBound(Rows(8))
EndFunc
Func Inv_Matches($r, $j)
	Return $Item[$r][0] = $g_av2_InvJobItems[$j][$GC_I_INVJOB_MODEL]
EndFunc
Func Inv_Error($s)
	Say("ERROR " & $s)
EndFunc
Func Inv_CurrentName()
	Return "Me"
EndFunc
Func AddOns_Out($s)
EndFunc
Func AddOns_GWRunning()
	Return True
EndFunc
Func Other_GetPing()
	Return -2800 ; the simulation answers at once
EndFunc
'''


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class FullBagsTests(unittest.TestCase):
    def run_bot(self, body):
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder) / 'bot.au3'
            script.write_text(STUBS + ''.join(map(func, REAL)) + body, encoding='utf-8-sig')
            result = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(script)], capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stdout)
            return result.stdout.splitlines()

    FULL = 'For $i = 1 To 4\nPut(1, $i, "b" & $i)\nNext\n'

    def test_bag_items_wait_in_the_chest_and_come_back(self):
        self.assertEqual(self.run_bot(self.FULL + '''
For $i = 1 To 3
	Put(8, $i, "x")
Next
Job("x", 3)
$b = Inv_BuildBatch("Me", True)
Say(UBound($b) & ": " & Show(1))
Trade($b)
Inv_Unpark()
Say(Show(1) & " / " & Show(8))
'''), ['3: b1 x x x', 'b1 b2 b3 b4 / - - - - - -'])

    def test_more_items_than_the_bags_have_slots(self):
        self.assertEqual(self.run_bot(self.FULL + '''
$ChestSlots = 8
For $i = 1 To 6
	Put(8, $i, "x")
Next
Job("x", 6)
For $i = 1 To 2
	$b = Inv_BuildBatch("Me", True)
	Say(UBound($b) & ": " & Show(1))
	Trade($b)
Next
Say(UBound(Inv_BuildBatch("Me", True)))
Inv_Unpark()
Say(Show(1) & " / " & Show(8))
'''), ['4: x x x x', '2: x x - -', '0', 'b1 b2 b3 b4 / - - - - - - - -'])

    def test_a_full_chest_changes_places_with_the_bags(self):
        chest = '$ChestSlots = 3\nPut(8, 1, "c")\nPut(8, 2, "x")\nPut(8, 3, "x")\nJob("x", 2)\n$b = Inv_BuildBatch("Me", True)\nSay(UBound($b) & ": " & Show(1) & " / " & Show(8))\n'
        self.assertEqual(self.run_bot(self.FULL + chest + 'Trade($b)\nInv_Unpark()\nSay(Show(1) & " / " & Show(8))\n'),
                         ['2: b1 b2 x x / c b4 b3', 'b1 b2 b3 b4 / c - -'])
        # The trade falls through: everything is where it was.
        self.assertEqual(self.run_bot(self.FULL + chest + 'Inv_Unpark(True)\nInv_ReturnBatch($b)\nInv_Unpark()\nSay(Show(1) & " / " & Show(8))\n')[-1],
                         'b1 b2 b3 b4 / c x x')

    def test_a_cancelled_trade_puts_everything_back(self):
        lines = self.run_bot(self.FULL + '''
Put(8, 1, "x")
Put(8, 2, "x")
Job("x", 2)
$b = Inv_BuildBatch("Me", True)
Inv_Unpark(True)
Inv_ReturnBatch($b)
Inv_Unpark()
Say(Show(1) & " / " & StringReplace(Show(8), "-", ""))
''')
        self.assertEqual([part.split() for part in lines[0].split('/')], [['b1', 'b2', 'b3', 'b4'], ['x', 'x']])
        self.assertEqual(len(lines), 1)

    def test_material_storage_and_items_that_do_not_move(self):
        # Material storage takes nothing else, so a full chest leaves no way; nothing is lost.
        self.assertEqual(self.run_bot(self.FULL + '$ChestSlots = 1\nPut(8, 1, "c")\nPut(6, 1, "x", 250)\nJob("x", 250)\nSay(UBound(Inv_BuildBatch("Me", True)))\nSay(Show(1) & " / " & Show(8))\n'),
                         ["ERROR Neither the bags of Me nor the chest have room to take out the chest's items", '0', 'b1 b2 b3 b4 / c'])
        self.assertEqual(self.run_bot(self.FULL + 'Put(6, 1, "x", 250)\nJob("x", 250)\nSay(UBound(Inv_BuildBatch("Me", True)) & ": " & Show(1))\n'), ['1: b1 b2 b3 x'])
        # An item the chest refuses is passed over for another one.
        self.assertEqual(self.run_bot(self.FULL + '$Stuck = 4\nPut(8, 1, "x")\nJob("x", 1)\nSay(UBound(Inv_BuildBatch("Me", True)) & ": " & Show(1))\n'), ['1: b1 b2 x b4'])

    def test_items_of_the_trade_are_never_parked(self):
        self.assertEqual(self.run_bot('$BagSlots = 2\nPut(1, 1, "x")\nPut(1, 2, "b")\nPut(8, 1, "x")\nJob("x", 1)\nSay(UBound(Inv_BuildBatch("Me", True)) & ": " & Show(1))\n'), ['1: x x'])

    def test_room_for_what_a_player_brings(self):
        fill = '$BagSlots = 9\nFor $i = 1 To 5\nPut(1, $i, "b" & $i)\nNext\nJob("none", 1)\n'
        self.assertEqual(self.run_bot('$ChestSlots = 10\n' + fill + 'Say(Inv_ParkFor(7) & AddOns_GetEmptyInventorySlotCount())\nInv_Unpark()\nSay(Show(1))\n'),
                         ['True7', 'b1 b2 b3 b4 b5 - - - -'])
        self.assertEqual(self.run_bot('$ChestSlots = 9\n' + fill + 'Say(Inv_ParkFor(7) & AddOns_GetEmptyInventorySlotCount())\n'), ['False4'])  # the chest could not take it all


if __name__ == '__main__':
    unittest.main()
