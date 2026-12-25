"""Draw game-style tooltips for every item an Inventory tab search finds, e.g. for a sell post.

    python tools/item_tooltips.py "shield +1 (20% chance)" "C:\\some folder"

Reads the hub this PC's remote window is connected to. Items are sorted by name and get a code (B1, B2, D1...). Writes one
PNG per item, all.png with all of them and post.txt with the matching text. The mods stay in the item's own order. The value line is left out for items last logged by a bot older than 2.15.0."""
import json, os, re, sys, urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import supply_manager
from PySide6.QtGui import QGuiApplication
from qt_app import draw_sell_post, draw_tooltip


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


def main(query, folder):
    app = QGuiApplication.instance() or QGuiApplication([])
    inventory, hidden = live_inventory()
    groups = [g for g in supply_manager.inventory_groups(inventory, query)
              if list(supply_manager.hidden_key(g["account"], g["item"])) not in [list(key) for key in hidden]]
    if not groups:
        print("Nothing found."); return 1
    post = supply_manager.sell_post([(g["item"], g["quantity"], g["value"]) for g in groups])
    folder = Path(folder); folder.mkdir(parents=True, exist_ok=True)
    for code, item, value, line in post:
        draw_tooltip(item, value, code).save(str(folder / re.sub(r'[<>:"/\\|?*]', "", "{} {}.png".format(code, item["name"]))))
        print(line, "|", value, "|", item["blocked"])
    draw_sell_post(post).save(str(folder / "all.png"))
    (folder / "post.txt").write_text("\n".join(line for *_, line in post) + "\n", "utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]) if len(sys.argv) == 3 else __doc__)
