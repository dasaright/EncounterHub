"""Which tomes the bot picks up: settings.ini [LootGeneral] TomeTypes. Runs the bot's real function in AutoIt."""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

BOT = Path(__file__).resolve().parent.parent / 'Encounter ReBuilt - PUBLIC'
MAIN = (BOT / 'Encounter_ReBuilt.au3').read_text(encoding='utf-8')
AUTOIT = Path(os.environ.get('ProgramFiles(x86)', r'C:\Program Files (x86)')) / 'AutoIt3' / 'AutoIt3.exe'
MODELS = re.findall(r'\$GC_I_MODELID_(\w+)_TOME', re.search(r'\$GC_AI_MODELIDS_LOOT_TOMES\[\] = \[(.*?)\]', MAIN, re.S).group(1))
WANTED = re.search(r'^Func Loot_TomeWanted\(.*?^EndFunc', MAIN, re.S | re.M).group(0)


@unittest.skipUnless(AUTOIT.is_file(), 'AutoIt is not installed')
class Tomes(unittest.TestCase):
    def picked(self, line):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, 'settings.ini').write_text('[LootGeneral]\nTomes=1\n' + line + '\n', 'utf-8')
            script = Path(folder, 'run.au3')
            script.write_text('#NoTrayIcon\nGlobal Const $GC_S_SETTINGS_INI_PATH = @ScriptDir & "\\settings.ini"\n'
                              f'For $i = 0 To {len(MODELS) - 1}\n\tIf Loot_TomeWanted($i) Then ConsoleWrite($i & " ")\nNext\n' + WANTED + '\n', 'utf-8')
            result = subprocess.run([str(AUTOIT), '/ErrorStdOut', str(script)], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return [MODELS[int(i)] for i in result.stdout.split()]

    def test_every_tome_without_a_choice(self):
        self.assertEqual(len(MODELS), 10)
        self.assertEqual(self.picked(''), MODELS)
        self.assertEqual(self.picked('TomeTypes='), MODELS)

    def test_only_the_named_ones(self):
        self.assertEqual(self.picked('TomeTypes=Dervish'), ['DERVISH'])
        self.assertEqual(self.picked('TomeTypes= dervish , Monk'), ['MONK', 'DERVISH'])

    def test_each_name_is_its_own_model(self):
        for name in MODELS:
            self.assertEqual(self.picked('TomeTypes=' + name.title()), [name])

    def test_pickup_set_asks(self):
        self.assertRegex(MAIN, r'UBound\(\$GC_AI_MODELIDS_LOOT_TOMES\) - 1\s+If Not Loot_TomeWanted\(\$i\) Then ContinueLoop')


if __name__ == '__main__':
    unittest.main()
