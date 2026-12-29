"""What Trade Mode hands over whatever is ticked. Runs the bot's real functions in AutoIt."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

BOT = Path(__file__).resolve().parent.parent / 'Encounter ReBuilt - PUBLIC'
MAIN = (BOT / 'Encounter_ReBuilt.au3').read_text(encoding='utf-8')
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'
FUNCTIONS = [re.search(rf'^Func {name}\(.*?^EndFunc', MAIN, re.S | re.M).group(0) for name in ('CreateTradeSet', 'OfferItemFromInventory')]
MODELS = {'$GC_I_SUPPLY_RES_SCROLL': 26501, '$GC_I_MODELID_ESSENCE_OF_CELERITY': 24859, '$GC_I_MODELID_ARMOR_OF_SALVATION': 24860,
          '$GC_I_MODELID_GRAIL_OF_MIGHT': 24861, '$GC_I_MODELID_JADEITE_SUMMONING_STONE': 30966, '$GC_I_EXTRAID_ANY': -1}


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class TradeItems(unittest.TestCase):
    def offered(self, bag):
        """Item ids offered from a bag of model ids (id = place in the bag, from 1) with every trade box unticked."""
        used = set(re.findall(r'\$(?:GC|g)_\w+', FUNCTIONS[0])) - set(MODELS)
        lines = ['#NoTrayIcon', 'Global Const $UBOUND_ROWS = 1']
        lines += [f'Global {name} = {value}' for name, value in MODELS.items()]
        lines += [f'Global {name}[1] = [0]' if '_AI_' in name else f'Global {name} = 0' for name in sorted(used)]
        lines += [f'Global $GC_I_INVENTORY_{name} = {i}' for i, name in enumerate(('MODELID', 'EXTRAID', 'ITEMID', 'QUANTITY'))]
        lines += [f'Global $bag[{len(bag)}][4] = [' + ', '.join(f'[{model}, 0, {i}, 250]' for i, model in enumerate(bag, 1)) + ']',
                  'Global $count = 0, $seen[]', 'Global $set = CreateTradeSet()', 'OfferItemFromInventory($count, $seen, $set)', 'Exit']
        lines += ['Func GUI_GUICtrlIsChecked($id)\nReturn False\nEndFunc', 'Func Farm_Chosen()\nReturn "ConsCrafter"\nEndFunc',
                  'Func Other_GetPing()\nReturn -500\nEndFunc', 'Func Item_GetInventoryArray()\nReturn $bag\nEndFunc',
                  'Func GUI_BotIsTrading()\nReturn True\nEndFunc', 'Func Trade_GetTradeInfo($what)\nReturn False\nEndFunc',
                  'Func Trade_OfferItem($id, $quantity)\nIf $quantity = 250 Then ConsoleWrite($id & " ")\nEndFunc']
        with tempfile.TemporaryDirectory() as folder:
            script = Path(folder, 'run.au3')
            script.write_text('\n'.join(lines + FUNCTIONS) + '\n', 'utf-8')
            result = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(script)], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return [int(i) for i in result.stdout.split()]

    def test_crafted_supplies_are_always_offered(self):
        ectoplasm = 930
        self.assertEqual(self.offered([30966, ectoplasm, 26501, 24859, 24860, 24861]), [1, 3, 4, 5, 6])

    def test_one_window_takes_seven_whole_stacks(self):
        self.assertEqual(self.offered([30966] * 9), [1, 2, 3, 4, 5, 6, 7])


if __name__ == '__main__':
    unittest.main()
