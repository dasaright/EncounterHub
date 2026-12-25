"""Draw game-style tooltips for every item an Inventory tab search finds, e.g. for a sell post.

    python tools/item_tooltips.py "shield +1 (20% chance)" "C:\\some folder"

Reads the hub this PC's remote window is connected to. Writes one PNG per item and all.png with all of them. The mods
stay in the item's own order. The value line is left out for items last logged by a bot older than 2.15.0."""
import json, os, re, sys, urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import supply_manager
from PySide6.QtCore import QPointF, Qt
from PySide6.QtGui import QColor, QFont, QFontMetricsF, QGuiApplication, QImage, QPainter

SCALE = 2
NAME_COLORS = {"Gold": "#f8d060", "Green": "#00ff00", "Purple": "#bb88ee", "Blue": "#99eeff"}
STAT, MOD, NOTE = "#ffffff", "#f0d486", "#a2a2a2"
BACKGROUND, BORDER = "#141414", "#3c3c3c"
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


def _font(size):
    font = QFont("Constantia")
    font.setPixelSize(size * SCALE)
    font.setLetterSpacing(QFont.SpacingType.AbsoluteSpacing, 0.35 * SCALE)
    font.setFeature(QFont.Tag("lnum"), 1)  # figures all as tall as capitals, like the game
    return font


def draw_tooltip(item, value=None):
    lines = tooltip_lines(item, value)
    fonts = [_font(16)] + [_font(14)] * (len(lines) - 1)
    width = max(sum(QFontMetricsF(font).horizontalAdvance(text) for text, _ in line) for font, line in zip(fonts, lines))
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
    painter.end()
    return image


def draw_sheet(images, columns=3):
    gap = GAP * SCALE
    width = max(image.width() for image in images)
    rows = [images[i:i + columns] for i in range(0, len(images), columns)]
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
    order = lambda g: ((supply_manager.decode_mods(g["item"]["code"])["requirement"] or (99, "")), g["item"]["name"])
    groups.sort(key=order)
    folder = Path(folder); folder.mkdir(parents=True, exist_ok=True)
    images = []
    for number, group in enumerate(groups, 1):
        item = group["item"]; image = draw_tooltip(item, group["value"]); images.append(image)
        requirement = supply_manager.decode_mods(item["code"])["requirement"]
        name = "{:02d} {}{}.png".format(number, "q{} {} ".format(*requirement) if requirement else "", item["name"])
        image.save(str(folder / re.sub(r'[<>:"/\\|?*]', "", name)))
        print(name, "| value", group["value"], "|", group["places"][0][0], item["blocked"])
    draw_sheet(images).save(str(folder / "all.png"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]) if len(sys.argv) == 3 else __doc__)
