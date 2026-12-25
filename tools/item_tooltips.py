"""Draw game-style tooltips for every item an Inventory tab search finds, e.g. for a sell post.

    python tools/item_tooltips.py "shield +1 (20% chance)" "C:\\some folder"

Reads the hub this PC's remote window is connected to. Items are sorted by name and get a code (B1, B2, D1...). Writes one
PNG per item, all.png with all of them and post.txt with the matching text. The mods stay in the item's own order. The value line is left out for items last logged by a bot older than 2.15.0."""
import json, os, re, sys, urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import supply_manager
from PySide6.QtCore import QPointF, Qt
from PySide6.QtGui import QColor, QFont, QFontMetricsF, QGuiApplication, QImage, QPainter

SCALE = 2
NAME_COLORS = {"Gold": "#f8d060", "Green": "#00ff00", "Purple": "#bb88ee", "Blue": "#99eeff"}
STAT, MOD, NOTE = "#ffffff", "#f0d486", "#a2a2a2"
BACKGROUND, BORDER, CODE = "#141414", "#3c3c3c", "#e02030"
SHORT_ATTRIBUTES = {"Tactics": "tac", "Strength": "str", "Leadership": "lead"}
SHORT_CONDITIONS = {"while Enchanted": "we", "while Hexed": "wh", "while in a Stance": "ws"}
PADDING, GAP = 8, 10


def hub(path, body=None):
    client = json.loads(Path(os.path.expandvars(r"%LOCALAPPDATA%\EncounterHub\remote_client.json")).read_text("utf-8"))
    request = urllib.request.Request(client["url"].rstrip("/") + path, None if body is None else json.dumps(body).encode(),
                                     {"Authorization": "Bearer " + client["token"], "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=30) as reply:
        return json.load(reply)


def live_inventory():
    state = hub("/state")
    known, files, more = {}, {}, True
    while more:
        part = hub("/call", {"method": "inventory", "args": [known]})["result"]
        for name, (stamp, text) in part["files"].items():
            known[name], files[name] = stamp, text
        more = part["more"] and bool(part["files"])
    inventory = supply_manager.build_inventory(files, state["account_characters"])
    return supply_manager.without_characters(inventory, {tuple(pair) for pair in part["away"]}), part["hidden"]


def tooltip_lines(item, value=None):
    """[[(text, color), ...], ...]: name, armor/damage with the requirement, mods in the item's order, value."""
    lines = [[(item["name"], NAME_COLORS.get(item["rarity"], STAT))]]
    decoded = supply_manager.decode_mods(item["code"])
    requirement = decoded["requirement"]
    needs = " (Requires {} {})".format(*requirement) if requirement else ""
    if decoded["stat"]:
        lines.append([(re.sub(r"^(\w+) ", r"\1: ", decoded["stat"]), STAT), (needs, NOTE)])
    elif needs:
        lines.append([(needs.strip(), NOTE)])
    for mod in decoded["mods"]:
        text, bracket, note = mod.partition(" (")
        lines.append([(text, MOD), (bracket + note, NOTE)])
    if value is not None:
        lines.append([("Value: {:,} gold".format(value), NOTE)])
    return lines


def short_mod(text):
    """'Received physical damage -2 (while Enchanted)' -> '-2 we', 'Fire Magic +1 (20% chance ...)' -> '+1 fire (20%)'."""
    main, _, note = text.rstrip(")").partition(" (")
    condition = SHORT_CONDITIONS.get(note, "")
    match = re.fullmatch(r"(.+) \+1", main)
    if match and "chance while using skills" in note:
        attribute = SHORT_ATTRIBUTES.get(match.group(1)) or match.group(1).split()[0].lower()
        return "+1 {} ({})".format({"protection": "prot"}.get(attribute, attribute), note.split()[0])
    match = re.fullmatch(r"Received physical damage (-\d+)", main)
    if match and (condition or note.startswith("Chance: ")):
        return match.group(1) + " " + (condition or "(" + note[8:] + ")")
    match = re.fullmatch(r"Health (\+\d+)", main)
    if match and (condition or not note):
        return match.group(1) + " " + (condition or "hp")
    match = re.fullmatch(r"Armor (\+\d+)", main)
    if match and note.startswith("vs. "):
        return match.group(1) + " " + note.replace("vs. ", "vs ").replace(" damage", "").lower()
    # Weapons, staffs, wands and foci: usual trade shorthand.
    health = re.fullmatch(r"while Health is (above|below) (\d+)%", note)
    when = " " + condition if condition else " " + ("^" if health.group(1) == "above" else "<") + health.group(2) if health else ""
    match = re.fullmatch(r"(Damage|Energy) ([+-]\d+%?)", main)
    if match and (when or not note):
        return match.group(2) + ("e" if match.group(1) == "Energy" else " dmg" if not when else "") + when
    match = re.fullmatch(r"Halves (casting time|skill recharge) (?:of|on) (.*?)\s*spells(?: of item's attribute)?", main)
    if match and note.startswith("Chance: "):
        school = "item's attribute" if "item's attribute" in main else match.group(2).split()[0].lower() if match.group(2) else "all"
        return "{} {} {}".format(note[8:], "HCT" if match.group(1) == "casting time" else "HSR", school)
    match = re.fullmatch(r"Enchantments last (\d+%) longer", main)
    if match:
        return "+" + match.group(1) + " ench"
    match = re.fullmatch(r'Inscription (".+")', main)
    if match:
        return match.group(1)
    return text


def post_line(code, item):
    decoded = supply_manager.decode_mods(item["code"])
    level, attribute = decoded["requirement"] or (None, "")
    needs = " q{} {}".format(level, SHORT_ATTRIBUTES.get(attribute, attribute)) if level is not None else ""
    return "{}: {}{} {}".format(code, item["name"], needs, ", ".join(map(short_mod, decoded["mods"]))).rstrip()


def codes(items):
    """B1, B2, D1...: the first letter of the name, counted per letter."""
    counts, result = {}, []
    for item in items:
        letter = item["name"][0].upper()
        counts[letter] = counts.get(letter, 0) + 1
        result.append(letter + str(counts[letter]))
    return result


def _font(size):
    font = QFont("Constantia")
    font.setPixelSize(size * SCALE)
    font.setLetterSpacing(QFont.SpacingType.AbsoluteSpacing, 0.35 * SCALE)
    font.setFeature(QFont.Tag("lnum"), 1)  # figures all as tall as capitals, like the game
    return font


def text_width(item, value=None):
    lines = tooltip_lines(item, value)
    return max(sum(QFontMetricsF(_font(14 if row else 16)).horizontalAdvance(text) for text, _ in line) for row, line in enumerate(lines))


def draw_tooltip(item, value=None, code="", width=None):
    lines = tooltip_lines(item, value)
    fonts = [_font(16)] + [_font(14)] * (len(lines) - 1)
    width = width or text_width(item, value)
    image = QImage(int(width) + 2 * PADDING * SCALE + 2, (2 * PADDING + 23 + 19 * (len(lines) - 1)) * SCALE, QImage.Format.Format_RGB32)
    image.fill(QColor(BACKGROUND))
    painter = QPainter(image)
    painter.setRenderHint(QPainter.RenderHint.TextAntialiasing)
    painter.setPen(QColor(BORDER))
    painter.drawRect(0, 0, image.width() - 1, image.height() - 1)
    y = (PADDING + 14) * SCALE
    for row, (font, line) in enumerate(zip(fonts, lines)):
        x = PADDING * SCALE
        painter.setFont(font)
        for text, color in line:
            painter.setPen(QColor("#000000"))
            painter.drawText(QPointF(x + SCALE, y + SCALE), text)
            painter.setPen(QColor(color))
            painter.drawText(QPointF(x, y), text)
            x += QFontMetricsF(font).horizontalAdvance(text)
        y += (22 if row == 0 else 19) * SCALE
    if code:
        font = QFont("Arial")
        font.setPixelSize(19 * SCALE)
        font.setBold(True)
        painter.setFont(font)
        painter.setPen(QColor(CODE))
        painter.drawText(QPointF(image.width() - (PADDING + 4) * SCALE - QFontMetricsF(font).horizontalAdvance(code), (PADDING + 16) * SCALE), code)
    painter.end()
    return image


def draw_sheet(images, columns=3):
    """Read down the first column, then the next one."""
    gap = GAP * SCALE
    width = max(image.width() for image in images)
    tall = -(-len(images) // columns)
    rows = [images[i::tall] for i in range(tall)]
    columns = min(columns, len(images))
    sheet = QImage(columns * (width + gap) + gap, sum(max(i.height() for i in row) + gap for row in rows) + gap, QImage.Format.Format_RGB32)
    sheet.fill(QColor("#0a0a0a"))
    painter = QPainter(sheet)
    y = gap
    for row in rows:
        for column, image in enumerate(row):
            painter.drawImage(gap + column * (width + gap), y, image)
        y += max(image.height() for image in row) + gap
    painter.end()
    return sheet


def main(query, folder):
    app = QGuiApplication.instance() or QGuiApplication([])
    inventory, hidden = live_inventory()
    groups = [g for g in supply_manager.inventory_groups(inventory, query)
              if list(supply_manager.hidden_key(g["account"], g["item"])) not in [list(key) for key in hidden]]
    if not groups:
        print("Nothing found."); return 1
    groups.sort(key=lambda g: (g["item"]["name"].lower(), supply_manager.decode_mods(g["item"]["code"])["requirement"] or (99, "")))
    folder = Path(folder); folder.mkdir(parents=True, exist_ok=True)
    width = max(text_width(group["item"], group["value"]) for group in groups)
    images, post = [], []
    for group, code in zip(groups, codes([group["item"] for group in groups])):
        item = group["item"]; image = draw_tooltip(item, group["value"], code, width); images.append(image)
        image.save(str(folder / re.sub(r'[<>:"/\\|?*]', "", "{} {}.png".format(code, item["name"]))))
        post.append(post_line(code, item))
        print(post[-1], "|", group["value"], "|", group["places"][0][0], item["blocked"])
    draw_sheet(images).save(str(folder / "all.png"))
    (folder / "post.txt").write_text("\n".join(post) + "\n", "utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]) if len(sys.argv) == 3 else __doc__)
