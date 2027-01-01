"""Conset supply configuration, price model, and EncounterHub dialog.

The desktop stores shared market settings and per-character crafting profiles;
in-game purchases and crafting are executed by the bot-side SupplyManager.au3.
"""
from copy import deepcopy
from functools import lru_cache
from itertools import combinations
import math
import re

PROFILES = (
    "Full Conset",
    "Res Scrolls",
    "Grail of Might",
    "Armor of Salvation",
    "Essence of Celerity",
)

RECIPES = {
    "Essence of Celerity": {
        "trader": "Kwat",
        "materials": {"dust": 50, "feathers": 50},
        "fee": 250,
    },
    "Res Scrolls": {
        "trader": "Alcus Nailbiter",
        "materials": {"bones": 25, "plant_fibers": 25},
        "fee": 250,
    },
    "Grail of Might": {
        "trader": "Eyja",
        "materials": {"dust": 50, "iron": 50},
        "fee": 250,
    },
    "Armor of Salvation": {
        "trader": "Alcus Nailbiter",
        "materials": {"bones": 50, "iron": 50},
        "fee": 250,
    },
}

MATERIAL_LABELS = {
    "bones": "Bones",
    "plant_fibers": "Plant fibers",
    "dust": "Glittering dust",
    "feathers": "Feathers",
    "iron": "Iron ingots",
}

DEFAULT_CONFIG = {
    "automatic_enabled": False,
    "bank_gold_threshold": 800000,
    "automatic_profile": "Res Scrolls",
    "ecto_price": 0,
    "ectos_per_armbrace": 35.0,
    # Trader prices are entered as the price for one purchase batch of 10.
    # The bot bridge will replace these manual observations with live readings.
    "material_prices_per_10": {
        "bones": 0,
        "plant_fibers": 0,
        "dust": 0,
        "feathers": 0,
        "iron": 0,
    },
    # Set when live prices arrive from a bot (see apply_market_prices).
    "market_updated": "",
    "market_source": "",
    # Fiber farm: craft Res Scrolls once this much fiber is stored, never spending below the reserve.
    "fiber_craft_scrolls": True,
    "fiber_scroll_threshold": 6500,
    "fiber_gold_reserve": 30000,
}

# Keys the bot writes to Config/market.prices.ini [Market] -> hub material keys.
MARKET_FILE = "market.prices.ini"
MARKET_KEYS = {
    "Bones": "bones",
    "PlantFibres": "plant_fibers",
    "Dust": "dust",
    "Feathers": "feathers",
    "Iron": "iron",
}


def normalize_config(config=None):
    result = deepcopy(DEFAULT_CONFIG)
    if isinstance(config, dict):
        for key in DEFAULT_CONFIG:
            if key == "material_prices_per_10":
                values = config.get(key)
                if isinstance(values, dict):
                    for material in MATERIAL_LABELS:
                        try:
                            result[key][material] = max(0, int(values.get(material, 0)))
                        except (TypeError, ValueError):
                            pass
            elif key in config:
                result[key] = config[key]
    result["bank_gold_threshold"] = max(0, int(result["bank_gold_threshold"]))
    result["ecto_price"] = max(0, int(result["ecto_price"]))
    result["ectos_per_armbrace"] = max(0.01, float(result["ectos_per_armbrace"]))
    if result["automatic_profile"] not in PROFILES:
        result["automatic_profile"] = "Res Scrolls"
    result["automatic_enabled"] = bool(result["automatic_enabled"])
    result["market_updated"] = str(result["market_updated"] or "")
    result["market_source"] = str(result["market_source"] or "")
    result["fiber_craft_scrolls"] = bool(result["fiber_craft_scrolls"])
    try:
        result["fiber_scroll_threshold"] = max(25, int(result["fiber_scroll_threshold"]))
    except (TypeError, ValueError):
        result["fiber_scroll_threshold"] = DEFAULT_CONFIG["fiber_scroll_threshold"]
    try:
        result["fiber_gold_reserve"] = max(0, int(result["fiber_gold_reserve"]))
    except (TypeError, ValueError):
        result["fiber_gold_reserve"] = DEFAULT_CONFIG["fiber_gold_reserve"]
    return result


def read_market_prices(path):
    """Read live prices a bot published (Config/market.prices.ini); {} if unavailable.

    Returns {"materials": {key: price_per_10}, "ecto": int, "updated": str, "source": str}
    with only the prices that are present and positive.
    """
    import configparser
    parser = configparser.ConfigParser(interpolation=None)
    parser.optionxform = str
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            parser.read_file(handle)
    except (OSError, configparser.Error):
        return {}
    if not parser.has_section("Market"):
        return {}
    section = parser["Market"]

    def positive(key):
        try:
            value = int(float(section.get(key, "0")))
        except ValueError:
            return 0
        return value if value > 0 else 0

    materials = {hub_key: positive(ini_key) for ini_key, hub_key in MARKET_KEYS.items()}
    return {
        "materials": {key: value for key, value in materials.items() if value},
        "ecto": positive("Ecto"),
        "updated": section.get("Updated", "").strip(),
        "source": section.get("Source", "").strip(),
    }


def apply_market_prices(config, market):
    """Return config updated with any live prices in market (from read_market_prices)."""
    cfg = normalize_config(config)
    if not market or (not market.get("materials") and not market.get("ecto")):
        return cfg
    for key, value in market.get("materials", {}).items():
        if key in cfg["material_prices_per_10"] and value > 0:
            cfg["material_prices_per_10"][key] = int(value)
    if market.get("ecto", 0) > 0:
        cfg["ecto_price"] = int(market["ecto"])
    cfg["market_updated"] = market.get("updated", "")
    cfg["market_source"] = market.get("source", "")
    return cfg


def material_batches(quantity, batch_size=10):
    """Number of whole trader purchases needed; partial batches are not possible."""
    if quantity < 0 or batch_size <= 0:
        raise ValueError("quantity must be non-negative and batch_size positive")
    return math.ceil(quantity / batch_size)


def recipe_cost(item, prices_per_10):
    """Return exact estimated gold cost, rounding each material up to 10-unit buys."""
    if item not in RECIPES:
        raise KeyError(item)
    total = RECIPES[item]["fee"]
    breakdown = {}
    for material, quantity in RECIPES[item]["materials"].items():
        batches = material_batches(quantity)
        try:
            batch_price = max(0, int(prices_per_10.get(material, 0)))
        except (AttributeError, TypeError, ValueError):
            batch_price = 0
        cost = batches * batch_price
        breakdown[material] = {
            "quantity": quantity,
            "batches": batches,
            "purchased_quantity": batches * 10,
            "cost": cost,
        }
        total += cost
    return {"item": item, "trader": RECIPES[item]["trader"],
            "materials": breakdown, "fee": RECIPES[item]["fee"], "total": total}


def production_costs(config):
    cfg = normalize_config(config)
    prices = cfg["material_prices_per_10"]
    return {item: recipe_cost(item, prices) for item in RECIPES}


def full_conset_cost(config):
    costs = production_costs(config)
    return sum(costs[item]["total"] for item in (
        "Essence of Celerity", "Grail of Might", "Armor of Salvation"
    ))


def ecto_equivalent(gold_cost, ecto_price):
    return None if ecto_price <= 0 else gold_cost / ecto_price


def armbrace_equivalent(gold_cost, ecto_price, ectos_per_armbrace):
    if ecto_price <= 0 or ectos_per_armbrace <= 0:
        return None
    return gold_cost / (ecto_price * ectos_per_armbrace)


def automatic_replenishment_due(total_gold, threshold):
    """The automatic replenishment trigger: bank + carried gold at or above the hub threshold."""
    return int(total_gold) >= int(threshold)


def choose_full_conset_component(stock):
    """Return the lowest-stock conset component, with deterministic tie ordering."""
    keys = ("Essence of Celerity", "Grail of Might", "Armor of Salvation")
    counts = {key: max(0, int(stock.get(key, 0))) for key in keys}
    return min(keys, key=lambda key: counts[key])


def may_buy_more_materials(free_inventory_slots, reserve_slots=1):
    """Keep at least one free inventory slot for the final craft/purchase."""
    return int(free_inventory_slots) > int(reserve_slots)


try:
    from PySide6.QtWidgets import (
        QDialog, QVBoxLayout, QHBoxLayout, QFormLayout, QGroupBox, QLabel,
        QPushButton, QComboBox, QSpinBox, QDoubleSpinBox, QLineEdit,
    )
except ImportError:  # Core price logic remains usable without the desktop dependency.
    QDialog = None


if QDialog is not None:
    class SupplyDialog(QDialog):
        """Configuration and transparent cost calculator; no fake game execution."""

        def __init__(self, parent, config=None, on_save=None):
            super().__init__(parent)
            self.setWindowTitle("EncounterHub — Supply Manager")
            self.setMinimumWidth(650)
            self.config = normalize_config(config)
            self.on_save = on_save
            root = QVBoxLayout(self)

            intro = QLabel(
                "Automatic replenishment for every farm except ConsCrafter, plus market prices. "
                "Choose what each account crafts under Automatically Craft on the main Hub."
            )
            intro.setWordWrap(True)
            root.addWidget(intro)

            settings_box = QGroupBox("Production settings")
            form = QFormLayout(settings_box)
            self.bank_threshold = QSpinBox()
            self.bank_threshold.setRange(0, 2_000_000_000)
            self.bank_threshold.setGroupSeparatorShown(True)
            self.bank_threshold.setValue(self.config["bank_gold_threshold"])
            self.auto_enabled = QComboBox()
            self.auto_enabled.addItem("Disabled", False)
            self.auto_enabled.addItem("Enabled", True)
            self.auto_enabled.setCurrentIndex(1 if self.config["automatic_enabled"] else 0)
            form.addRow("Gold trigger (bank + carried)", self.bank_threshold)
            form.addRow("Automatic replenishment", self.auto_enabled)
            root.addWidget(settings_box)

            market_box = QGroupBox("Market prices")
            market = QFormLayout(market_box)
            if self.config["market_updated"]:
                live = QLabel(
                    f'Live trader prices from {self.config["market_source"] or "a bot"} '
                    f'at {self.config["market_updated"]} (bots refresh these at most once a minute).'
                )
            else:
                live = QLabel("No live prices yet: they arrive the next time a bot checks trader prices.")
            live.setWordWrap(True)
            market.addRow(live)
            self.ecto_price = QSpinBox()
            self.ecto_price.setRange(0, 2_000_000_000)
            self.ecto_price.setGroupSeparatorShown(True)
            self.ecto_price.setValue(self.config["ecto_price"])
            self.arm_rate = QDoubleSpinBox()
            self.arm_rate.setRange(0.01, 9999.0)
            self.arm_rate.setDecimals(2)
            self.arm_rate.setValue(self.config["ectos_per_armbrace"])
            market.addRow("Current Argus ecto sell price (gold)", self.ecto_price)
            market.addRow("Ectos per Armbrace (manual)", self.arm_rate)
            self.material_inputs = {}
            for key, label in MATERIAL_LABELS.items():
                field = QSpinBox()
                field.setRange(0, 2_000_000_000)
                field.setGroupSeparatorShown(True)
                field.setValue(self.config["material_prices_per_10"][key])
                self.material_inputs[key] = field
                market.addRow(label + " — price per 10", field)
            root.addWidget(market_box)

            costs_box = QGroupBox("Calculated production costs")
            costs_layout = QVBoxLayout(costs_box)
            self.cost_labels = {}
            for item in RECIPES:
                label = QLabel()
                self.cost_labels[item] = label
                costs_layout.addWidget(label)
            self.conset_label = QLabel()
            self.conset_label.setStyleSheet("font-weight:600;color:#52d4ba;")
            costs_layout.addWidget(self.conset_label)
            self.economy_label = QLabel()
            self.economy_label.setWordWrap(True)
            costs_layout.addWidget(self.economy_label)
            root.addWidget(costs_box)

            self.status = QLabel(
                "When enabled, every farm except ConsCrafter checks bank + carried gold after each run; at the trigger it pauses, "
                "runs the account's Automatically Craft profile until the gold is spent, then resumes. "
                "Fiber Res Scroll crafting is set in Farm Options."
            )
            self.status.setWordWrap(True)
            root.addWidget(self.status)

            buttons = QHBoxLayout()
            buttons.addStretch()
            save = QPushButton("Save Settings")
            save.clicked.connect(self.save_settings)
            close = QPushButton("Close")
            close.clicked.connect(self.reject)
            buttons.addWidget(save)
            buttons.addWidget(close)
            root.addLayout(buttons)

            for field in [self.ecto_price, *self.material_inputs.values()]:
                field.valueChanged.connect(self.refresh_costs)
            self.arm_rate.valueChanged.connect(self.refresh_costs)
            self.refresh_costs()

        def current_config(self):
            return normalize_config({
                "automatic_enabled": self.auto_enabled.currentData(),
                "bank_gold_threshold": self.bank_threshold.value(),
                "ecto_price": self.ecto_price.value(),
                "ectos_per_armbrace": self.arm_rate.value(),
                "material_prices_per_10": {
                    key: field.value() for key, field in self.material_inputs.items()
                },
                "market_updated": self.config["market_updated"],
                "market_source": self.config["market_source"],
                # Fiber settings are edited in Farm Options; keep what is saved.
                "fiber_craft_scrolls": self.config["fiber_craft_scrolls"],
                "fiber_scroll_threshold": self.config["fiber_scroll_threshold"],
                "fiber_gold_reserve": self.config["fiber_gold_reserve"],
            })

        def refresh_costs(self, *_):
            cfg = self.current_config()
            costs = production_costs(cfg)
            ecto = cfg["ecto_price"]
            arms = cfg["ectos_per_armbrace"]
            for item, result in costs.items():
                e = ecto_equivalent(result["total"], ecto)
                a = armbrace_equivalent(result["total"], ecto, arms)
                e_text = "—" if e is None else f"{e:.3f} ecto"
                a_text = "—" if a is None else f"{a:.4f} Arm"
                self.cost_labels[item].setText(
                    f'{item} ({result["trader"]}): {result["total"]:,}g  |  {e_text}  |  {a_text}'
                )
            total = full_conset_cost(cfg)
            e = ecto_equivalent(total, ecto)
            a = armbrace_equivalent(total, ecto, arms)
            self.conset_label.setText(
                f"Full Conset total: {total:,}g  |  "
                f"{'—' if e is None else f'{e:.3f} ecto'}  |  "
                f"{'—' if a is None else f'{a:.4f} Arm'}"
            )
            if ecto <= 0:
                verdict = "Enter an ecto price to compare the Full Conset cost with an ecto."
            else:
                verdict = (f"Full Conset costs {total / ecto:.0%} of an ecto. Automatic replenishment crafts "
                           "the chosen consumables regardless of profit, to turn surplus gold into consumables.")
            self.economy_label.setText(verdict)

        def save_settings(self):
            self.config = self.current_config()
            if self.on_save:
                self.on_save(self.config)
            self.accept()

else:
    class SupplyDialog:
        def __init__(self, *args, **kwargs):
            raise RuntimeError("PySide6 is required for the Supply Manager dialog")


# ----- Inventory tab: what every character and the shared chest hold ---------------------------------------------------
# The bot writes Log\inv_<character it was started for>__<who>.tsv (AddOns.au3, #Region Inventory); this part reads those
# files, turns mod codes into the words the game shows, and answers searches. No Qt here.
INVENTORY_STORAGE = "@storage"
INVENTORY_STORAGE_NAME = "Storage"
MODEL_ECTOPLASM = 930
MODELS_DOA_GEMS = (21128, 21129, 21130, 21131)  # Margonite, Stygian, Titan, Torment

ITEM_TYPES = {
    0: "Salvage Item", 1: "Lead Hand", 2: "Axe", 3: "Bag", 4: "Boots", 5: "Bow", 6: "Bundle", 7: "Chestpiece",
    8: "Rune or Upgrade", 9: "Consumable", 10: "Dye", 11: "Material", 12: "Focus Item", 13: "Gloves", 14: "Celestial Sigil",
    15: "Hammer", 16: "Headpiece", 17: "Trophy", 18: "Key", 19: "Leggings", 20: "Gold", 21: "Quest Item", 22: "Wand",
    24: "Shield", 26: "Staff", 27: "Sword", 29: "Kit", 30: "Trophy", 31: "Scroll", 32: "Daggers", 33: "Present",
    34: "Miniature", 35: "Scythe", 36: "Spear", 43: "Book", 44: "Costume", 45: "Costume Headpiece",
}
WEAPON_TYPES = frozenset((2, 5, 12, 15, 22, 24, 26, 27, 32, 35, 36))
ITEM_RARITIES = {2621: "White", 2623: "Blue", 2626: "Purple", 2624: "Gold", 2627: "Green"}
ITEM_STACKABLE = 0x80000
ITEM_UNTRADABLE = 0x100
ITEM_IDENTIFIED = 0x1

MOD_ATTRIBUTES = (
    "Fast Casting", "Illusion Magic", "Domination Magic", "Inspiration Magic", "Blood Magic", "Death Magic",
    "Soul Reaping", "Curses", "Air Magic", "Earth Magic", "Fire Magic", "Water Magic", "Energy Storage",
    "Healing Prayers", "Smiting Prayers", "Protection Prayers", "Divine Favor", "Strength", "Axe Mastery",
    "Hammer Mastery", "Swordsmanship", "Tactics", "Beast Mastery", "Expertise", "Wilderness Survival", "Marksmanship",
    "", "", "", "Dagger Mastery", "Deadly Arts", "Shadow Arts", "Communing", "Restoration Magic", "Channeling Magic",
    "Critical Strikes", "Spawning Power", "Spear Mastery", "Command", "Motivation", "Leadership", "Scythe Mastery",
    "Wind Prayers", "Earth Prayers", "Mysticism")
MOD_SPECIES = ("Undead", "Charr", "Trolls", "Plants", "Skeletons", "Giants", "Dwarves", "Tengu", "Demons", "Dragons",
               "Ogres", "Snakes")
MOD_DAMAGE = {0: "Blunt", 1: "Piercing", 2: "Slashing", 3: "Cold", 4: "Lightning", 5: "Fire", 6: "Chaos", 7: "Dark",
              8: "Holy", 11: "Earth"}
MOD_CONDITIONS = ("Bleeding", "Blind", "Burning", "Crippled", "Deep Wound", "Disease", "Poison", "Dazed", "Weakness")
MOD_INSCRIPTIONS = {
    0x15C: "I have the power!", 0x15E: "Let the Memory Live Again", 0x163: "Too Much Information", 0x164: "Guided by Fate",
    0x165: "Strength and Honor", 0x166: "Vengeance is Mine", 0x167: "Don't Fear the Reaper", 0x168: "Dance with Death",
    0x169: "Brawn over Brains", 0x16A: "To the Pain!", 0x1B6: "Ignorance is Bliss", 0x1B7: "Life is Pain",
    0x1B8: "Man for All Seasons", 0x1B9: "Survival of the Fittest", 0x1BA: "Might makes Right",
    0x1BB: "Knowing is Half the Battle", 0x1BC: "Faith is My Shield", 0x1BD: "Down But Not Out", 0x1BE: "Hail to the King",
    0x1BF: "Be Just and Fear Not", 0x1C0: "Live for Today", 0x1C1: "Serenity Now", 0x1C2: "Forget Me Not",
    0x1C3: "Not the face!", 0x1C4: "Leaf on the Wind", 0x1C5: "Like a Rolling Stone", 0x1C6: "Riders on the Storm",
    0x1C7: "Sleep Now in the Fire", 0x1C8: "Through Thick and Thin", 0x1C9: "The Riddle of Steel", 0x1CA: "Fear Cuts Deeper",
    0x1CB: "I Can See Clearly Now", 0x1CC: "Swift as the Wind", 0x1CD: "Strength of Body", 0x1CE: "Cast Out the Unclean",
    0x1CF: "Pure of Heart", 0x1D0: "Soundness of Mind", 0x1D1: "Only the Strong Survive", 0x1D2: "Luck of the Draw",
    0x1D3: "Sheltered by Faith", 0x1D4: "Nothing to Fear", 0x1D5: "Run For Your Life!", 0x1D6: "Master of My Domain",
    0x1D7: "Aptitude not Attitude", 0x1D8: "Seize the Day", 0x1D9: "Have Faith", 0x1DA: "Hale and Hearty",
    0x1DB: "Don't call it a comeback!", 0x1DC: "I am Sorrow.", 0x1DD: "Don't Think Twice",
}

# Prefix word -> upgrade ids of the weapon parts that add it (each weapon type has its own part).
PREFIX_UPGRADES = {
    "Adept": (0x210,),
    "Barbed": (0x92, 0x93, 0x135, 0x147, 0x174, 0x17b,),
    "Crippling": (0x94, 0x95, 0x136, 0x148, 0x175, 0x17c,),
    "Cruel": (0x96, 0x97, 0x98, 0x137, 0x176, 0x17d,),
    "Defensive": (0x91,),
    "Ebon": (0x82, 0x86, 0x8a, 0x8e, 0x12f, 0x16c, 0x20e,),
    "Fiery": (0x84, 0x88, 0x8c, 0x90, 0x130, 0x16d, 0x20b,),
    "Furious": (0x99, 0x9a, 0x9b, 0x13a, 0x179, 0x180,),
    "Hale": (0x9d,),
    "Heavy": (0xa1, 0xa2, 0x178, 0x181,),
    "Icy": (0x81, 0x85, 0x89, 0x8d, 0x12e, 0x16b, 0x20d,),
    "Insightful": (0x9c,),
    "Poisonous": (0x9e, 0x9f, 0xa0, 0x138, 0x177, 0x17e,),
    "Shocking": (0x83, 0x87, 0x8b, 0x8f, 0x131, 0x16e, 0x20c,),
    "Silencing": (0x139, 0x149, 0x17f,),
    "Sundering": (0xab, 0xac, 0xad, 0xae, 0x134, 0x173, 0x17a,),
    "Swift": (0x20f,),
    "Vampiric": (0xa7, 0xa8, 0xa9, 0xaa, 0x133, 0x171, 0x172,),
    "Zealous": (0xa3, 0xa4, 0xa5, 0xa6, 0x132, 0x16f, 0x170,),
}
SUFFIX_PATTERN = re.compile(
    r" of (the (Warrior|Ranger|Monk|Necromancer|Mesmer|Elementalist|Assassin|Ritualist|Paragon|Dervish)|\w+(slaying|bane)|Pruning"
    r"|Defense|Warding|Shelter|Enchanting|Fortitude|Devotion|Valor|Endurance|Aptitude|Swiftness|Memory|Quickening"
    r"|((Axe|Hammer|Dagger|Scythe|Spear) )?Mastery|Swordsmanship|Marksmanship)$")
# The element is part of these skins' own names.
FIXED_NAMES = ("Fiery Dragon Sword", "Icy Dragon Sword")


def base_item_name(name, code):
    """'Zealous Zodiac Longbow of Defense' -> 'Zodiac Longbow', going by the upgrades the item really has."""
    upgrades = set()
    for start in range(0, len(code) - 7, 8):
        try:
            a, b, low, high = bytes.fromhex(code[start:start + 8])
        except ValueError:
            break
        if ((high << 8 | low) >> 4) & 0x3FF == 0x240 and (b << 8 | a) not in MOD_INSCRIPTIONS:
            upgrades.add(b << 8 | a)
    if not upgrades:
        return name
    base = SUFFIX_PATTERN.sub("", name)
    first, _, rest = base.partition(" ")
    if rest and base not in FIXED_NAMES and upgrades.intersection(PREFIX_UPGRADES.get(first, ())):
        base = rest
    return base


def _pick(table, index, kind):
    try:
        name = table[index] if index >= 0 else ""
    except (KeyError, IndexError):
        name = ""
    return name or kind + " " + str(index)


def _attribute(index):
    return _pick(MOD_ATTRIBUTES, index, "attribute")


def _while(text, clause):
    return lambda a, b: text.format(a=a, b=b) + " (" + clause.format(a=a, b=b) + ")"


# identifier -> text; a and b are the first and second byte of the 4-byte code.
MOD_TEXTS = {
    0x201: _while("Armor -{a}", "while attacking"),
    0x207: _while("Received physical damage -{a}", "Chance: {b}%"),
    0x208: _while("Received physical damage -{a}", "while Enchanted"),
    0x209: _while("Received physical damage -{a}", "while Hexed"),
    0x20A: _while("Received physical damage -{a}", "while in a Stance"),
    0x20B: lambda a, b: "Energy -" + str(a),
    0x20C: lambda a, b: "Energy regeneration -" + str(a),
    0x20D: lambda a, b: "Health -" + str(a),
    0x20E: lambda a, b: "Health regeneration -" + str(a),
    0x210: lambda a, b: "Armor +" + str(a),
    0x211: lambda a, b: "Armor +" + str(a) + " (vs. " + _pick(MOD_DAMAGE, b, "damage type") + " damage)",
    0x212: _while("Armor +{a}", "vs. elemental damage"),
    0x214: lambda a, b: "Armor +" + str(a) + " (vs. " + _pick(MOD_SPECIES, b, "species") + ")",
    0x215: _while("Armor +{a}", "vs. physical damage"),
    0x216: _while("Armor +{a}", "vs. physical damage"),
    0x217: _while("Armor +{a}", "while attacking"),
    0x218: _while("Armor +{a}", "while casting"),
    0x219: _while("Armor +{a}", "while Enchanted"),
    0x21A: _while("Armor +{a}", "while Health is above {b}%"),
    0x21B: _while("Armor +{a}", "while Health is below {b}%"),
    0x21C: _while("Armor +{a}", "while Hexed"),
    0x21F: lambda a, b: _attribute(b) + " +" + str(a),
    0x220: _while("Halves casting time of spells", "Chance: {b}%"),
    0x221: lambda a, b: "Halves casting time of " + _attribute(a) + " spells (Chance: " + str(b) + "%)",
    0x223: lambda a, b: "Damage +" + str(a) + "%",
    0x225: _while("Damage +{a}%", "vs. Hexed foes"),
    0x226: _while("Damage +{a}%", "while Enchanted"),
    0x227: _while("Damage +{a}%", "while Health is above {b}%"),
    0x228: _while("Damage +{a}%", "while Health is below {b}%"),
    0x229: _while("Damage +{a}%", "while Hexed"),
    0x22A: _while("Damage +{a}%", "while in a Stance"),
    0x22B: lambda a, b: "Enchantments last " + str(a) + "% longer",
    0x22D: lambda a, b: "Energy +" + str(a),
    0x22F: _while("Energy +{a}", "while Enchanted"),
    0x230: _while("Energy +{a}", "while Health is above {b}%"),
    0x231: _while("Energy +{a}", "while Health is below {b}%"),
    0x232: _while("Energy +{a}", "while Hexed"),
    0x234: lambda a, b: "Health +" + str(b),
    0x236: _while("Health +{b}", "while Enchanted"),
    0x237: _while("Health +{b}", "while Hexed"),
    0x238: _while("Health +{b}", "while in a Stance"),
    0x239: lambda a, b: "Halves skill recharge of " + _attribute(a) + " spells (Chance: " + str(b) + "%)",
    0x23A: _while("Halves skill recharge of spells", "Chance: {b}%"),
    0x23B: _while("Double adrenaline gain", "Chance: {a}%"),
    0x23F: _while("Armor penetration +{a}%", "Chance: {b}%"),
    0x241: lambda a, b: _attribute(b) + " +1 (" + str(a) + "% chance while using skills)",
    0x246: lambda a, b: "Lengthens " + _pick(MOD_CONDITIONS, b * 256 + a - 478, "condition") + " duration on foes by 33%",
    0x247: lambda a, b: "Reduces " + _pick(MOD_CONDITIONS, b * 256 + a - 478, "condition") + " duration on you by 20%",
    0x24B: lambda a, b: _pick(MOD_DAMAGE, b, "damage type") + " Damage",
    0x251: lambda a, b: "Energy gain on hit: " + str(a),
    0x252: lambda a, b: "Life Draining: " + str(b),
    0x25F: lambda a, b: "Improved sale value",
    0x260: lambda a, b: "Highly salvageable",
    0x262: lambda a, b: "Infused",
    0x277: lambda a, b: "Reduces " + _reduced(a) + " and " + _reduced(b) + " duration on you by 20%",
    0x280: _while("Halves casting time on spells of item's attribute", "Chance: {b}%"),
    0x282: _while("Halves skill recharge on spells of item's attribute", "Chance: {b}%"),
    0x283: _while("Item's attribute +1", "Chance: {b}%"),
    0x285: lambda a, b: "Reduces " + _reduced(b) + " duration on you by 20%",
    0x289: lambda a, b: "Health +" + str(a),
    0x28A: lambda a, b: _attribute(b) + ": " + str(a) + " (if your rank is lower. No effect in PvP.)",  # "of the Necromancer"
}


def _reduced(index):
    return _pick(MOD_CONDITIONS, index, "condition")


def decode_mods(code):
    """{'mods': [text...], 'stat': 'Armor 16', 'requirement': (9, 'Tactics') or None} from an item's mod code (hex)."""
    mods, stat, requirement, slaying, bane = [], "", None, 0, None
    code = str(code or "")
    for start in range(0, len(code) - 7, 8):
        try:
            a, b, low, high = bytes.fromhex(code[start:start + 8])
        except ValueError:
            break
        identifier = ((high << 8 | low) >> 4) & 0x3FF
        text = ""
        if identifier == 0x279:
            requirement = (a, _attribute(b))
        elif identifier in (0x27A, 0x248):
            stat = "Damage " + str(a) + "-" + str(b)
        elif identifier in (0x27B, 0x23C):
            stat = "Armor " + str(b)
        elif identifier in (0x27C, 0x22C):
            stat = "Energy +" + str(b)
        elif identifier == 0x240:
            inscription = MOD_INSCRIPTIONS.get(b << 8 | a)
            text = 'Inscription "' + inscription + '"' if inscription else ""
        elif identifier == 0x224:
            slaying = b or a
        elif identifier == 0x008 and (b or bane is None):
            bane = b  # 0 is Undead ("of Deathbane")
        elif identifier in MOD_TEXTS:
            text = MOD_TEXTS[identifier](a, b)
        # Two parts can add the same mod ("dual vamp": Health regeneration -1 twice); the game lists both. A damage type is one.
        if text and not (identifier == 0x24B and text in mods):
            mods.append(text)
    if slaying:
        mods.append("Damage +" + str(slaying) + "% (vs. " + (_pick(MOD_SPECIES, bane, "species") if bane is not None else "species") + ")")
    return {"mods": mods, "stat": stat, "requirement": requirement}


def inventory_file_key(name):
    return re.sub(r"[^A-Za-z0-9 _-]", "_", name)


def parse_inventory_file(text):
    """A snapshot ({'who','updated','gold','rows'}) or a character list ({'roster','updated'}); None if it is neither."""
    lines = text.replace("\r", "").split("\n")
    head = lines[0].lstrip("\ufeff").split("\t")
    if head[0] == "#roster" and len(head) >= 3:
        return {"roster": [line for line in lines[1:] if line], "updated": head[2]}
    if head[0] != "#inv" or len(head) < 5:
        return None
    rows = []
    for line in lines[1:]:
        cells = line.split("\t")
        if len(cells) < 12:
            continue
        try:
            numbers = [int(cell) for cell in cells[:10]]
        except ValueError:
            continue
        # The last one is the merchant value in gold; None in snapshots of bots before 2.15.0.
        rows.append(numbers + cells[10:12] + [cells[12] if len(cells) > 12 else "",
                                              int(cells[13]) if len(cells) > 13 and cells[13].isdigit() else None])
    return {"who": head[2], "updated": head[3], "gold": int(head[4]) if head[4].isdigit() else 0, "rows": rows,
            "slots": int(head[5]) if len(head) > 5 and head[5].isdigit() else 0,
            "pack": int(head[6]) if len(head) > 6 and head[6].isdigit() else None}


def build_inventory(files, accounts):
    """Merge snapshot files ({file name: text}) into {account: {'places': {who: snapshot}, 'roster': [...]}}.

    accounts is {key: [character names]}. Characters of one account can each have started a bot, so the same place may be
    in several files; only the newest counts. That is also what counts the shared chest once per account."""
    owners = {inventory_file_key(name): key for key, names in accounts.items() for name in names}
    result = {key: {"places": {}, "roster": [], "roster_updated": ""} for key in accounts}
    for name in sorted(files):
        match = re.fullmatch(r"inv_(.+?)__(.+)\.tsv", name)
        key = owners.get(match.group(1)) if match else None
        data = parse_inventory_file(files[name]) if key else None
        if not data:
            continue
        account = result[key]
        if "roster" in data:
            if data["updated"] >= account["roster_updated"]:
                account["roster"], account["roster_updated"] = data["roster"], data["updated"]
            continue
        known = account["places"].get(data["who"])
        if known is None or data["updated"] >= known["updated"]:
            account["places"][data["who"]] = data
    for account in result.values():
        # A deleted or renamed character must not keep its items in the totals.
        if account["roster"]:
            for who in [w for w in account["places"] if w != INVENTORY_STORAGE and w not in account["roster"]]:
                if account["places"][who]["updated"] < account["roster_updated"]:
                    del account["places"][who]
    return result


def describe_item(row):
    """Everything the tab shows and searches for one snapshot row (shared between equal rows: do not change it)."""
    return _describe_item(tuple([0, 0] + list(row[2:13])))


@lru_cache(maxsize=20000)
def _describe_item(row):
    bag, slot, model, kind, rarity, quantity, extra, flags, customized, equipped, code, name, owner = row
    decoded = decode_mods(code) if kind in WEAPON_TYPES or kind == 8 else {"mods": [], "stat": "", "requirement": None}
    requirement = decoded["requirement"]
    details = []
    if requirement and kind in WEAPON_TYPES:
        details.append("Req. " + str(requirement[0]) + " " + requirement[1])
    details += decoded["mods"]
    if decoded["stat"]:
        details.append(decoded["stat"])
    category = ""
    if kind == 11 and model != MODEL_ECTOPLASM:
        category = "Materials"
    elif 21786 <= model <= 21805:
        category = "Tomes"
        elite = model < 21796
        details.append(("Elite skills" if elite else "Regular skills") + ", " + re.sub(r"^Elite | Tome$", "", name))
    elif model in MODELS_DOA_GEMS:
        category = "DoA Gems"
    elif kind in (9, 31):
        category = "Consumables"
    blocked = "Equipped" if equipped else ("Customized for " + owner if owner else "Customized") if customized else "Not tradable" if flags & ITEM_UNTRADABLE else ""
    item = {
        "model": model, "extra": extra, "code": code, "quantity": max(1, quantity), "name": name or "Item " + str(model),
        "type": ITEM_TYPES.get(kind, ""), "rarity": ITEM_RARITIES.get(rarity, ""), "stackable": bool(flags & ITEM_STACKABLE),
        "details": details, "blocked": blocked, "equipped": bool(equipped), "customized": bool(customized), "owner": owner if customized else "", "category": category,
        "base": base_item_name(name, code) if kind in WEAPON_TYPES and name else name or "Item " + str(model), "weapon": kind in WEAPON_TYPES,
        "unidentified": kind in WEAPON_TYPES and not flags & ITEM_IDENTIFIED,
    }
    mods = " ".join(details)
    if requirement:
        mods += " r{0} q{0} req{0} req {0} requires {0}".format(requirement[0])
    item["search"] = {"names": _search_text(item["name"]), "mods": _search_text(mods)}
    item["search"]["all"] = " ".join((item["search"]["names"], item["search"]["mods"],
                                      _search_text(item["type"] + " " + item["rarity"] + " " + blocked)))
    return item


def _search_text(text):
    return " " + re.sub(r"[^a-z0-9]+", " ", text.lower().replace("'", "")) + " "


def search_tokens(query):
    """Words of a search. Numbers match whole ('10' is not '100'); words match anywhere, singular or plural."""
    tokens = []
    for token in _search_text(query).split():
        if re.fullmatch(r"[rq]?\d+|req\d+", token):
            tokens.append(" " + token + " ")
        else:
            tokens.append(token[:-1] if len(token) > 3 and token.endswith("s") and not token.endswith("ss") else token)
    return tokens


def matching_first(details, tokens):
    """The mods that were searched for lead, so a narrow column still shows them."""
    return sorted(details, key=lambda text: -sum(token in _search_text(text) for token in tokens))


def matches_search(item, tokens, scope="all"):
    text = item["search"].get(scope, item["search"]["all"])
    return all(token in text for token in tokens)


def inventory_groups(inventory, query="", scope="all", account=None):
    """Rows for the Stored list: one per stackable item and account (with its places), one per other item.

    Each is {'account','item','quantity','places': [(who, quantity)]}; characters come first, the chest last."""
    tokens = search_tokens(query)
    groups = []
    for key, data in inventory.items():
        if account and key != account:
            continue
        stacks = {}
        for who in sorted(data["places"], key=lambda w: (w == INVENTORY_STORAGE, w)):
            for row in data["places"][who]["rows"]:
                # Customized for the character that carries it: it never moves, so it only clutters the list.
                if row[8] and row[12] and row[12].casefold() == who.casefold():
                    continue
                item = describe_item(row)
                if not matches_search(item, tokens, scope):
                    continue
                if not item["stackable"]:
                    groups.append({"account": key, "item": item, "quantity": item["quantity"], "places": [(who, item["quantity"])], "value": row[13]})
                    continue
                identity = (item["model"], item["extra"], item["code"], item["blocked"])
                group = stacks.get(identity)
                if group is None:
                    group = stacks[identity] = {"account": key, "item": item, "quantity": 0, "places": {}, "value": row[13]}
                    groups.append(group)
                group["quantity"] += item["quantity"]
                group["places"][who] = group["places"].get(who, 0) + item["quantity"]
        for group in stacks.values():
            group["places"] = list(group["places"].items())
    groups.sort(key=lambda g: (g["item"]["name"].lower(), g["account"]))
    return groups


# ----- sell posts: game-style tooltips and the matching text -----
RARITY_TEXT = {"Gold": "#f8d060", "Green": "#00ff00", "Purple": "#bb88ee", "Blue": "#99eeff"}
TIP_STAT, TIP_MOD, TIP_NOTE = "#ffffff", "#f0d486", "#a2a2a2"
SHORT_ATTRIBUTES = {"Tactics": "tac", "Strength": "str", "Leadership": "lead"}
SHORT_CONDITIONS = {"while Enchanted": "we", "while Hexed": "wh", "while in a Stance": "ws"}


def item_stats(item):
    """decode_mods() of weapons and upgrades. Other items (food, materials) carry codes that mean nothing here."""
    decoded = decode_mods(item["code"] if item["weapon"] or item["type"] == ITEM_TYPES[8] else "")
    # The game names the damage type in the damage line: "Slashing Dmg: 15-22". An elemental upgrade comes last and counts.
    kinds = [mod[:-7] for mod in decoded["mods"] if re.fullmatch(r"\w+ Damage", mod)]
    if kinds and decoded["stat"].startswith("Damage "):
        decoded["mods"] = [mod for mod in decoded["mods"] if not re.fullmatch(r"\w+ Damage", mod)]
        decoded["stat"] = kinds[-1] + " Dmg " + decoded["stat"][7:]
    # A staff has base energy besides its damage; decode_mods() keeps only the latter as its main line.
    decoded["energy"] = 0
    if item["type"] == ITEM_TYPES[26]:
        for start in range(0, len(item["code"]) - 7, 8):
            _, amount, low, high = bytes.fromhex(item["code"][start:start + 8])
            if ((high << 8 | low) >> 4) & 0x3FF == 0x22C:
                decoded["energy"] = amount
    return decoded


def tooltip_lines(item, value=None):
    """[[(text, color), ...], ...]: name, armor/damage with the requirement, mods in the item's order, value."""
    lines = [[(item["name"], RARITY_TEXT.get(item["rarity"], TIP_STAT))]]
    decoded = item_stats(item)
    requirement = decoded["requirement"]
    needs = " (Requires {} {})".format(*requirement) if requirement else ""
    if decoded["stat"]:
        lines.append([(re.sub(r" (?=\S+$)", ": ", decoded["stat"]), TIP_STAT), (needs, TIP_NOTE)])
    elif needs:
        lines.append([(needs.strip(), TIP_NOTE)])
    if decoded["energy"]:
        lines.append([("Energy +" + str(decoded["energy"]), TIP_MOD)])
    for mod in decoded["mods"]:
        text, bracket, note = mod.partition(" (")
        lines.append([(text, TIP_MOD), (bracket + note, TIP_NOTE)])
    if value is not None:
        lines.append([("Value: {:,} gold".format(value), TIP_NOTE)])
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
    match = re.fullmatch(r"(.+): (\d+)", main)
    if match and note.startswith("if your rank is lower"):
        return match.group(1).lower() + " " + match.group(2)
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


def post_line(code, item, quantity=1):
    decoded = item_stats(item)
    level, attribute = decoded["requirement"] or (None, "")
    needs = " q{} {}".format(level, SHORT_ATTRIBUTES.get(attribute, attribute)) if level is not None else ""
    count = " x{:,}".format(quantity) if quantity > 1 else ""
    kind = decoded["stat"].partition(" Dmg ")
    element = [kind[0].lower() + " dmg"] if kind[1] and kind[0] not in ("Slashing", "Blunt", "Piercing") else []
    return "{}: {}{}{} {}".format(code, item["name"], count, needs, ", ".join(element + list(map(short_mod, decoded["mods"])))).rstrip()


def post_codes(items):
    """B1, B2, D1...: the first letter of the name, counted per letter."""
    counts, result = {}, []
    for item in items:
        letter = item["name"][0].upper()
        counts[letter] = counts.get(letter, 0) + 1
        result.append(letter + str(counts[letter]))
    return result


def sell_post(entries):
    """[(item, quantity, value)] sorted by name and requirement -> [(code, item, value, line of text)].

    A buyer does not care which account holds a consumable, so equal stackable items become one entry."""
    merged, stacks = [], {}
    for item, quantity, value in entries:
        identity = (item["model"], item["extra"], item["code"], item["name"])
        if item["stackable"] and identity in stacks:
            stacks[identity][1] += quantity
            continue
        merged.append([item, quantity, value])
        if item["stackable"]:
            stacks[identity] = merged[-1]
    entries = sorted(merged, key=lambda e: (e[0]["name"].lower(), item_stats(e[0])["requirement"] or (99, "")))
    return [(code, item, value, post_line(code, item, quantity))
            for code, (item, quantity, value) in zip(post_codes([entry[0] for entry in entries]), entries)]


def available_quantity(inventory, account, who, item):
    """How many of exactly this item one place holds (what a trade line may ask for)."""
    place = inventory.get(account, {}).get("places", {}).get(who)
    if not place:
        return 0
    return sum(max(1, row[5]) for row in place["rows"]
               if row[2] == item["model"] and row[6] == item["extra"] and row[10] == item["code"]
               and not row[8] and not row[9] and not row[7] & ITEM_UNTRADABLE)


def deletable_quantity(inventory, account, who, item):
    """How many of exactly this item one place holds, also when it cannot be traded. Worn items do not count."""
    place = inventory.get(account, {}).get("places", {}).get(who)
    if not place:
        return 0
    return sum(max(1, row[5]) for row in place["rows"]
               if row[2] == item["model"] and row[6] == item["extra"] and row[10] == item["code"] and not row[9]
               and bool(row[8]) == item["customized"] and (row[12] if row[8] else "") == item["owner"])


def without_characters(inventory, away):
    """The inventory without the bags of these (account, character) pairs. The shared chest always stays."""
    return {account: dict(data, places={who: place for who, place in data["places"].items()
                                        if who == INVENTORY_STORAGE or (account, who) not in away})
            for account, data in inventory.items()}


def hidden_key(account, item):
    """What Hide remembers: this item on this account, wherever it moves and however many there are."""
    return (account, item["model"], item["extra"], item["code"])


def inventory_job_text(job):
    """The job file the bot reads at its next start (AddOns.au3, Inv_TakeJob)."""
    clean = lambda value: re.sub(r"[\x00-\x1f]+", " ", str(value))
    lines = [("id", job["id"]), ("kind", job["kind"]), ("after", job["after"])]
    if job["kind"] in ("trade", "receive", "collect"):
        lines += [("partner", job["partner"]), ("district", *job["district"])]
    if job.get("now"):  # a running bot leaves its run for this job
        lines += [("now", 1)]
    if job.get("once"):  # not a registered trader: only this very character, and no friend entry
        lines += [("once", 1)]
    if any(i.get("op") for i in job.get("items", ())):  # a step of the layout: never customized items
        lines += [("item", i["who"], i["model"], i["extra"], i["quantity"], i["code"], i["name"], 0, "", i["op"]) for i in job["items"]]
    elif job["kind"] == "trade":
        lines += [("item", i["who"], i["model"], i["extra"], i["quantity"], i["code"], i["name"]) for i in job["items"]]
    elif job["kind"] == "delete":
        lines += [("item", i["who"], i["model"], i["extra"], i["quantity"], i["code"], i["name"], int(i["customized"]), i["owner"]) for i in job["items"]]
    return "".join("\t".join(clean(cell) for cell in line) + "\r\n" for line in lines)


def parse_job_status(text):
    status = {"errors": [], "scanned": [], "items": {}}
    for line in text.replace("\r", "").split("\n"):
        cells = line.split("\t")
        if len(cells) < 2:
            continue
        if cells[0] in ("id", "state", "text", "updated"):
            status[cells[0]] = cells[1]
        elif cells[0] == "error":
            status["errors"].append(cells[1])
        elif cells[0] == "scanned":
            status["scanned"].append(cells[1])
        elif cells[0] == "item" and len(cells) > 2 and cells[1].isdigit() and cells[2].isdigit():
            status["items"][int(cells[1])] = int(cells[2])
    return status


# ----- Organize: one kind of item per character ---------------------------------------------------------------------------
STACK = 250
CHEST_SLOTS = 125
TRADE_SLOTS = 7
# The bots use or craft these out of the bags and the chest: Armor of Salvation, Essence of Celerity, Grail of Might,
# Scroll of Resurrection, Ministerial Commendation, Imperial Guard Requisition Order.
SUPPLY_MODELS = (24859, 24860, 24861, 26501, 36985, 29108)
# Of these the bots only make and store the conset items and the scrolls; they never take them back out. So they may go to a
# character that is assigned to store them, and move only then.
CRAFTED_MODELS = SUPPLY_MODELS[:4]
CRAFTED_NAMES = ("Armor of Salvation", "Essence of Celerity", "Grail of Might", "Scroll of Resurrection")  # always on the Assign Storage list
# Kits are in use, quest items and armor do not change hands.
STAYING_TYPES = ("Kit", "Quest Item", "Headpiece", "Chestpiece", "Gloves", "Leggings", "Boots", "Costume", "Costume Headpiece", "Bundle")


def kind_key(item):
    return "{}-{}-{}".format(item["model"], item["extra"], item["code"])


STACKED = ("Consumables", "DoA Gems", "Tomes", "Materials")


def counts_stacks(item):
    """These and ectos are counted in stacks as well."""
    return item["category"] in STACKED or item["model"] == MODEL_ECTOPLASM


def with_stacks(quantity, show=True):
    stacks = quantity // STACK
    return f"{quantity:,}" + (f" ({stacks:,} stack{'' if stacks == 1 else 's'})" if show and stacks else "")


def by_stacks(item):
    """White consumables, gems, tomes and materials are picked in full stacks, everything else one by one."""
    return bool(item["stackable"]) and item["category"] in STACKED and (item["category"] != "Consumables" or item["rarity"] == "White")


def amount_text(quantity, stacks):
    """750 -> "3 stacks", 300 -> "1 stack + 50"; without stacks just the number."""
    full, rest = divmod(quantity, STACK) if stacks else (0, quantity)
    parts = ([f"{full:,} stack{'' if full == 1 else 's'}"] if full else []) + ([f"{rest:,}"] if rest or not full else [])
    return " + ".join(parts)


def amount_of_item(name, quantity, stacks):
    return amount_text(quantity, stacks) + (" of " if stacks and quantity >= STACK else " × ") + name


def job_contents(items):
    """What a trade or delete job is about: (one short text, one line per kind of item)."""
    kinds = {}
    for item in items:
        kind = kinds.setdefault((item["model"], item["extra"], item["code"], item["name"]), [0, bool(item.get("stacks"))])
        kind[0] += item["quantity"]
    lines = [amount_of_item(key[3], quantity, stacks) for key, (quantity, stacks) in kinds.items()]
    return (lines[0] if len(lines) == 1 else f"{len(lines):,} items"), lines


def stacked_here(inventory, account, who, item):
    """by_stacks for a request that only names the item."""
    place = inventory.get(account, {}).get("places", {}).get(who) or {"rows": ()}
    row = next((row for row in place["rows"] if row[2] == item["model"] and row[6] == item["extra"] and row[10] == item["code"]), None)
    return row is not None and by_stacks(describe_item(row))


def item_theme(item):
    """(key, label, family) of what a character is filled with. Families say what counts as similar."""
    if item["weapon"]:
        return "Weapons", "Weapons", "gear"
    if item["type"] == "Rune or Upgrade":
        return "Upgrades", "Runes and upgrades", "gear"
    if item["category"] == "Consumables":
        return kind_key(item), item["name"], "consumables"
    if item["category"]:
        return item["category"], item["category"], "valuables"
    if item["type"] == "Miniature":
        return "Miniatures", "Miniatures", "valuables"
    return kind_key(item), item["name"], "valuables"


# What a character can be assigned to store: single items by name, and these groups.
WEAPON_GROUPS = {"Shield": "Shields", "Staff": "Staffs", "Sword": "Swords", "Axe": "Axes", "Bow": "Bows", "Daggers": "Daggers", "Focus Item": "Focus Items",
                 "Hammer": "Hammers", "Scythe": "Scythes", "Spear": "Spears", "Wand": "Wands"}
RIFT_WARDEN = "item:Miniature Rift Warden"


def storage_keys(item):
    """The entries of the Assign Storage list an item belongs to, the most exact one first."""
    group = "type:" + item["type"] if item["weapon"] else item["category"] if item["category"] in ("Tomes", "DoA Gems") else ""
    return ["item:" + item["base"]] + [group] * bool(group)


def storage_label(key):
    if key == RIFT_WARDEN:
        return "Mini Rift Warden"
    kind, _, name = key.partition(":")
    return WEAPON_GROUPS.get(name, name) if kind == "type" else name if kind == "item" else key


def storage_choices(inventory, custom=()):
    """[(key, label, slots in use, added by hand)] for the Assign Storage list: consumables, tomes, gems, the miniature, weapons, then what was added."""
    slots, consumables = {}, {"item:" + name for name in CRAFTED_NAMES}
    for data in inventory.values():
        for place in data["places"].values():
            for row in place["rows"]:
                item = describe_item(row)
                keys = storage_keys(item)
                if stays_put(row, item, "", (), (), keys):
                    continue
                for key in keys:
                    slots[key] = slots.get(key, 0) + 1
                if item["category"] == "Consumables":
                    consumables.add(keys[0])
    listed = sorted(consumables, key=lambda k: storage_label(k).lower()) + ["Tomes", "DoA Gems", RIFT_WARDEN] + ["type:" + kind for kind in WEAPON_GROUPS]
    added = sorted({key for key in custom if key not in listed}, key=lambda k: storage_label(k).lower())
    return [(key, storage_label(key), slots.get(key, 0), key in added) for key in listed + added]


def assigned_storage(options):
    """{(account, character): [storage keys, the most important first]}, without ignored characters."""
    ignored = {(a, w) for a, w, on in (options or {}).get("use", []) if not on}
    return {(a, w): keys for a, w, keys in (options or {}).get("storage", []) if keys and (a, w) not in ignored}


def estimated_slots(rows):
    """Bag size of a character no scan has measured yet: small bags, unless a slot beyond them is in use."""
    last = {bag: max([row[1] for row in rows if row[0] == bag] or [0]) for bag in (2, 3, 4)}
    return 20 + (10 if last[2] > 5 else 5) + sum(15 if last[bag] > 10 else 10 for bag in (3, 4))


def free_spaces(inventory, mains, ignored=()):
    """Open bag slots of the storage characters: [(account, who, free)]. Main and ignored characters and the shared chests do not
    count, and neither does somebody no scan has seen."""
    return [(account, who, max(0, (place.get("slots") or estimated_slots(place["rows"])) - sum(1 <= row[0] <= 4 for row in place["rows"])))
            for account, data in inventory.items() for who, place in data["places"].items()
            if who not in (INVENTORY_STORAGE, mains.get(account)) and (account, who) not in ignored]


def released_items(options):
    """Storage keys of single items somebody is assigned to store: what the bots craft moves only then."""
    return {key for keys in assigned_storage(options).values() for key in keys if key.startswith("item:")}


def stays_put(row, item, account, hidden, crafters, released=()):
    """Items no layout moves, wherever they are."""
    return bool(item["blocked"] or item["type"] in STAYING_TYPES or item["name"].startswith("Starter ")  # the chest refuses these
                or row[2] in SUPPLY_MODELS and not (row[2] in CRAFTED_MODELS and storage_keys(item)[0] in released) or hidden_key(account, item) in hidden
                or account in crafters and row[3] == 11)


def pack_slots(place):
    """Size of the equipment pack: as scanned, else the smallest pack (5, 10, 15 or 20) its items fit in."""
    if place.get("pack") is not None:
        return place["pack"]
    return -(-max([row[1] for row in place["rows"] if row[0] == 5] or [0]) // 5) * 5


def plan_layout(inventory, mains, options=None, hidden=(), crafters=()):
    """Who should hold what: each character is filled up with one kind of item, the kind it mostly holds already.

    mains is {account: character}: these are emptied and never filled. options may hold use ([account, who, bool]) and
    pins ({theme: [[account, who], ...]}), homes ({theme: account that should hold most of it}) and delete ([theme]).
    storage ([account, who, [storage key, ...]]) goes before everything else: those characters get these items first, in this
    order, whatever has to leave for it; only the space left after that is filled as usual. A main character can be assigned too.
    Free equipment pack slots of every used character take weapons; what is in the packs already stays. crafters are accounts whose bot crafts out of the chest: their materials stay.
    What does not fill a character shares the space left (overflow); what fits nowhere goes to its account's chest.
    Only works things out; nothing is moved."""
    options = options or {}
    use = {(a, w): on for a, w, on in options.get("use", [])}
    homes, doomed = options.get("homes", {}), set(options.get("delete", []))
    assigned, released = assigned_storage(options), released_items(options)
    characters, chests, have, kinds, themes, deletions = {}, {}, {}, {}, {}, []
    for account, data in inventory.items():
        for who, place in data["places"].items():
            where, chest = (account, who), who == INVENTORY_STORAGE
            main = who == mains.get(account) and use.get(where) is not False  # an ignored main character is not emptied
            used = use.get(where, who != mains.get(account) or where in assigned) if not chest else False
            fixed = before = 0
            for row in place["rows"]:
                if not (8 <= row[0] <= 21 if chest else 1 <= row[0] <= 4):
                    continue  # material storage, equipment pack and worn items are left alone
                before += 1
                item = describe_item(row)
                if stays_put(row, item, account, hidden, crafters, released) or not (chest or used or main):
                    fixed += 1
                    continue
                key = kind_key(item)
                theme, label, family = item_theme(item)
                kinds.setdefault(key, {"name": item["name"], "theme": theme, "stacks": counts_stacks(item), "barred": {a for a in inventory if hidden_key(a, item) in hidden or a in crafters and row[3] == 11}, "stack": STACK if item["stackable"] else 1, "keys": storage_keys(item), "weapon": item["weapon"]})
                themes.setdefault(theme, {"label": label, "family": family})
                if theme in doomed:
                    deletions.append({"kind": key, "where": where, "quantity": item["quantity"], "item": item})
                    continue
                places = have.setdefault(key, {})
                places[where] = places.get(where, 0) + item["quantity"]
            record = {"used": used, "main": main, "fixed": fixed, "before": before, "measured": bool(place.get("slots")), "items": {},
                      "slots": chest_slots(place) if chest else place.get("slots") or estimated_slots(place["rows"])}
            record["room"] = max(0, record["slots"] - fixed - TRADE_WINDOW * main) if used else 0  # a main character has to be able to trade
            record["size"] = record["room"]
            record["pack"] = 0 if chest else pack_slots(place)
            record["pack_before"] = sum(row[0] == 5 for row in place["rows"])
            record["pack_room"] = max(0, record["pack"] - record["pack_before"]) if used else 0
            record["packed"] = {}
            (chests if chest else characters)[where] = record

    size = lambda key, quantity: -(-quantity // kinds[key]["stack"])
    left = {key: sum(places.values()) for key, places in have.items()}
    totals = dict(left)
    members = {}
    for key, kind in kinds.items():
        if key in have:
            members.setdefault(kind["theme"], []).append(key)
    planned = [theme for theme in themes if theme in members]
    need = lambda theme: sum(size(key, left[key]) for key in members[theme])
    holds = {}  # slots of each theme every place has now
    for key, places in have.items():
        for where, quantity in places.items():
            holding = holds.setdefault(where, {})
            holding[kinds[key]["theme"]] = holding.get(kinds[key]["theme"], 0) + size(key, quantity)

    def fill(theme, where, pack=False, only=None):
        """Puts as much of a theme on a character as fits: what it has already, then its own account's, then the rest."""
        character = characters[where]
        space = "pack_room" if pack else "room"
        account_has = lambda key: sum(q for (account, _), q in have[key].items() if account == where[0])
        for key in sorted(members[theme] if only is None else only, key=lambda k: (-have[k].get(where, 0), -account_has(k), -left[k], kinds[k]["name"], k)):
            quantity = 0 if where[0] in kinds[key]["barred"] else min(left[key], character[space] * kinds[key]["stack"])
            if quantity > 0:
                character[space] -= size(key, quantity)
                if pack:
                    character["packed"][key] = character["packed"].get(key, 0) + quantity
                character["items"][key] = character["items"].get(key, 0) + quantity
                left[key] -= quantity

    # An item that would be left alone on an account (hidden there, or its crafting material) is not sent to it.
    takes = lambda where, theme: any(left[key] and where[0] not in kinds[key]["barred"] for key in members[theme])
    free = lambda: [w for w, c in characters.items() if c["used"] and c["size"] and c["room"] == c["size"]]
    # Assigned storage: everybody's first choice, then everybody's second one, and so on. Exact items go before whole groups.
    wishes = {key: [k for k, kind in kinds.items() if k in have and key in kind["keys"]] for wanted in assigned.values() for key in wanted}
    holding = lambda key, where: sum(size(k, have[k].get(where, 0)) for k in wishes[key])
    given = {}
    for level in range(max(map(len, assigned.values()), default=0)):
        turn = [(keys[level], where) for where, keys in assigned.items() if len(keys) > level and characters.get(where, {}).get("used")]
        for key, where in sorted(turn, key=lambda t: (not t[0].startswith("item:"), -holding(*t), t)):
            before = {k: left[k] for k in wishes[key]}
            fill("", where, True, [k for k in wishes[key] if kinds[k]["weapon"]])
            fill("", where, False, wishes[key])
            given.setdefault(where, []).append((key, sum(size(k, before[k] - left[k]) for k in before)))
    short = {key: sum(size(k, left[k]) for k in members_) for key, members_ in wishes.items()}
    for where in given:
        characters[where]["size"] = characters[where]["room"]  # what is left counts as a smaller empty character
    for theme, places in options.get("pins", {}).items():
        for where in map(tuple, places):
            if theme in themes and characters.get(where, {}).get("room"):
                fill(theme, where)

    def fill_packs(accounts):
        """Weapons into free equipment pack slots; nothing else fits in there."""
        packs = [w for w, c in characters.items() if c["pack_room"] and w[0] in accounts]
        for where in sorted(packs, key=lambda w: (-holds.get(w, {}).get("Weapons", 0), -characters[w]["pack_room"], w)):
            if "Weapons" in members:
                fill("Weapons", where, pack=True)

    # Themes with a home account go there first, onto characters that are not mostly something else.
    home = homes.get("Weapons")
    fill_packs({home} if home else set(inventory))
    for account in dict.fromkeys(homes.values()):
        here = sorted((theme for theme in planned if homes.get(theme) == account), key=lambda t: (need(t), t))
        mine = lambda where: sum(holds.get(where, {}).get(theme, 0) for theme in here)
        rooms = [w for w in free() if w[0] == account and max([slots for t, slots in holds.get(w, {}).items() if t not in here] or [0]) * 2 < characters[w]["size"]]
        for theme in here:
            for where in sorted(rooms, key=lambda w: (-holds.get(w, {}).get(theme, 0), -mine(w), w)):
                if need(theme) and characters[where]["room"]:
                    fill(theme, where)
    fill_packs(set(inventory))
    # Characters that already hold most of something get all of it, as long as enough is left to fill most of the bags.
    pairs = sorted(((slots, where, theme) for where, held in holds.items() if where in characters for theme, slots in held.items()),
                   key=lambda pair: (-pair[0], pair[1], pair[2]))
    for _, where, theme in pairs:
        character = characters[where]
        if character["used"] and character["size"] and character["room"] == character["size"] and need(theme) * 2 >= character["size"]:
            fill(theme, where)
    # A character that is home to several smaller kinds keeps them all: a ready-made overflow character.
    homes = {}
    for where in free():
        small = [(slots, theme) for theme, slots in holds.get(where, {}).items() if 0 < need(theme) <= slots * 2 and need(theme) <= characters[where]["size"]]
        homes[where] = sorted(small, reverse=True)
    for where in sorted(homes, key=lambda w: (-sum(slots for slots, _ in homes[w]), w)):
        if sum(slots for slots, _ in homes[where]) * 2 >= characters[where]["size"]:
            for _, theme in homes[where]:
                fill(theme, where)
    # Large leftovers open another character, in the account that has most of it.
    account_slots = lambda theme, account: sum(held.get(theme, 0) for (a, _), held in holds.items() if a == account)
    while True:
        large = [(need(theme), theme) for theme in planned if any(takes(w, theme) for w in free())]
        slots, theme = max(large, default=(0, ""))
        candidates = [w for w in free() if slots * 2 >= characters[w]["size"] and takes(w, theme)]
        if not candidates:
            break
        fill(theme, min(candidates, key=lambda w: (-holds.get(w, {}).get(theme, 0), -account_slots(theme, w[0]), w)))
    # The rest shares what is left: next to similar items, without splitting where possible.
    def lead(where):
        slots, bags = {}, characters[where]
        for key, quantity in bags["items"].items():
            theme = kinds[key]["theme"]
            slots[theme] = slots.get(theme, 0) + size(key, quantity - bags["packed"].get(key, 0))
        return max(((count, theme) for theme, count in slots.items() if count), default=(0, ""))[1]

    def similarity(theme, where):
        first = lead(where)
        return 0 if first == theme else 1 if first and themes[first]["family"] == themes[theme]["family"] else 2

    for furthest in (1, 2):  # similar items get the space first, then anything
        for theme in sorted(planned, key=lambda t: (-need(t), t)):
            while need(theme):
                slots = need(theme)
                candidates = [w for w, c in characters.items() if c["room"] > 0 and similarity(theme, w) <= furthest and takes(w, theme)]
                if not candidates:
                    break
                fill(theme, min(candidates, key=lambda w: (
                    characters[w]["room"] < slots, similarity(theme, w), -holds.get(w, {}).get(theme, 0), -account_slots(theme, w[0]),
                    characters[w]["room"] if characters[w]["room"] >= slots else -characters[w]["room"], w)))

    moves = []
    for key in sorted(have, key=lambda k: (kinds[k]["name"], k)):
        goal = {w: c["items"][key] for w, c in characters.items() if key in c["items"]}
        surplus = {w: q - goal.get(w, 0) for w, q in have[key].items() if q > goal.get(w, 0)}
        missing = {w: q - have[key].get(w, 0) for w, q in goal.items() if q > have[key].get(w, 0)}
        for same in (True, False):  # inside an account first, trades only for the rest
            for to in missing:
                for source in sorted(surplus, key=lambda w: (-surplus[w], w)):
                    amount = min(surplus[source], missing[to])
                    if amount and (source[0] == to[0]) == same:
                        moves.append({"kind": key, "from": source, "to": to, "quantity": amount, "trade": not same})
                        surplus[source] -= amount
                        missing[to] -= amount
        for source, amount in surplus.items():
            if not amount:
                continue
            chest = (source[0], INVENTORY_STORAGE)
            if source != chest:
                moves.append({"kind": key, "from": source, "to": chest, "quantity": amount, "trade": False})
            if chest in chests:
                chests[chest]["items"][key] = chests[chest]["items"].get(key, 0) + amount
    for character in list(characters.values()) + list(chests.values()):
        groups = {}
        for key, quantity in character["items"].items():
            group = groups.setdefault(kinds[key]["theme"], [0, 0])
            group[0] += size(key, quantity)
            group[1] += quantity
        character["themes"] = dict(sorted(groups.items(), key=lambda pair: (-pair[1][0], pair[0])))
        character["after"] = character["fixed"] + sum(slots for slots, _ in groups.values())
        in_pack = sum(size(key, quantity) for key, quantity in character["packed"].items())
        character["after"] -= in_pack
        character["pack_after"] = character["pack_before"] + in_pack
        character["single"] = sum(slots > (in_pack if theme == "Weapons" else 0) for theme, (slots, _) in character["themes"].items()) == 1
        first = max([slots - (in_pack if theme == "Weapons" else 0) for theme, (slots, _) in character["themes"].items()] or [0])
        character["overflow"] = bool(character["themes"]) and first * 2 < character["slots"] - character["fixed"]
    pairs = {}
    for move in moves:
        if move["trade"]:
            pair = (move["from"][0], move["to"][0])
            pairs[pair] = pairs.get(pair, 0) + size(move["kind"], move["quantity"])
    return {"characters": characters, "chests": chests, "kinds": kinds, "themes": themes, "totals": totals, "moves": moves, "deletions": deletions,
            "assigned": given, "released": sorted(released), "short": {key: slots for key, slots in short.items() if slots},
            "windows": sum(-(-slots // TRADE_SLOTS) for slots in pairs.values())}


def valid_plan_options(options):
    """The saved edits of the layout window, checked before they are stored."""
    place = lambda p, n: isinstance(p, list) and len(p) == n and isinstance(p[0], str) and isinstance(p[1], str)
    return (isinstance(options, dict) and set(options) <= {"use", "pins", "homes", "delete", "storage", "custom"}
            and isinstance(options.get("storage", []), list) and all(isinstance(s, list) and len(s) == 3 and place(s[:2], 2) and isinstance(s[2], list)
                                                                     and all(isinstance(k, str) for k in s[2]) for s in options.get("storage", []))
            and isinstance(options.get("custom", []), list) and all(isinstance(k, str) for k in options.get("custom", []))
            and isinstance(options.get("homes", {}), dict) and all(isinstance(x, str) for pair in options.get("homes", {}).items() for x in pair)
            and isinstance(options.get("delete", []), list) and all(isinstance(x, str) for x in options.get("delete", []))
            and isinstance(options.get("use", []), list) and all(place(u, 3) and type(u[2]) is bool for u in options.get("use", []))
            and isinstance(options.get("pins", {}), dict)
            and all(isinstance(k, str) and isinstance(v, list) and all(place(p, 2) for p in v) for k, v in options.get("pins", {}).items()))


# ----- Carrying the layout out --------------------------------------------------------------------------------------------
# Characters only ever move items to and from their own account's chest; only main characters trade, out of one chest and
# into another. Every round is worked out from what the bots last saw, so a step that failed is simply planned again.
CHEST_RESERVE = 7  # chest slots left free for what other accounts send
TRADE_ITEMS = 35  # slots of one trade job (5 windows)
TRADE_WINDOW = 7  # free bag slots the receiving bot insists on


def chest_slots(place):
    """Chest slots that surely take items. The game also lists a fifth pane on accounts that cannot use it, so from there on
    a pane counts only when something lies in it."""
    slots = place.get("slots") or CHEST_SLOTS
    return min(slots, 25 * max(4, max([row[0] for row in place["rows"] if 8 <= row[0] <= 21] or [0]) - 7))


def layout_goal(inventory, plan, mains, hidden=(), crafters=()):
    """What plan_layout decided, in a form that can be stored and compared with later snapshots."""
    goal = {"kinds": {}, "places": {}, "mains": dict(mains), "hidden": [list(h) for h in hidden], "crafters": sorted(crafters), "released": plan["released"]}
    for where, place in list(plan["characters"].items()) + list(plan["chests"].items()):
        if where[1] != INVENTORY_STORAGE and not (place["used"] or place["main"]):
            continue
        wanted = dict(place["items"])
        for row in inventory[where[0]]["places"][where[1]]["rows"]:
            item = describe_item(row)
            if row[0] == 5 and where[1] != INVENTORY_STORAGE and not stays_put(row, item, where[0], set(hidden), crafters, plan["released"]):
                key = kind_key(item)  # what is in an equipment pack already stays
                wanted[key] = wanted.get(key, 0) + item["quantity"]
        goal["places"].setdefault(where[0], {})[where[1]] = wanted
    for account in goal["places"]:
        for who in goal["places"][account]:
            for row in inventory[account]["places"][who]["rows"]:
                item = describe_item(row)
                goal["kinds"].setdefault(kind_key(item), {"model": item["model"], "extra": item["extra"], "code": item["code"], "name": item["name"],
                                                          "stack": STACK if item["stackable"] else 1, "weapon": item["weapon"]})
    return goal


class LayoutState:
    """Stacks and free slots of every place in a goal, as last seen; the planned steps are played on it."""

    def __init__(self, inventory, goal):
        self.goal, self.kinds = goal, goal["kinds"]
        self.places = {}
        hidden = {tuple(h) for h in goal["hidden"]}
        for account, wanted in goal["places"].items():
            for who in wanted:
                place = inventory.get(account, {}).get("places", {}).get(who)
                if not place:
                    continue
                chest = who == INVENTORY_STORAGE
                stacks, used, packed = {}, 0, {}
                for row in place["rows"]:
                    if not (8 <= row[0] <= 21 if chest else 1 <= row[0] <= 5):
                        continue
                    used += row[0] != 5
                    item = describe_item(row)
                    key = kind_key(item)
                    if key not in self.kinds or stays_put(row, item, account, hidden, goal["crafters"], goal.get("released", ())):
                        continue
                    stacks.setdefault(key, []).append(item["quantity"])
                    if row[0] == 5:
                        packed[key] = packed.get(key, 0) + 1
                slots = chest_slots(place) if chest else place.get("slots") or estimated_slots(place["rows"])
                pack = 0 if chest else pack_slots(place) - sum(row[0] == 5 for row in place["rows"])
                self.places[(account, who)] = {"stacks": stacks, "packed": packed, "free": slots - used, "pack": max(0, pack)}

    def has(self, where, key):
        return sum(self.places[where]["stacks"].get(key, ())) if where in self.places else 0

    def wants(self, where, key):
        if list(where) in self.goal.get("loose", ()) and key not in self.goal["places"][where[0]][where[1]]:
            return self.has(where, key)  # not part of the plan: stays there
        return self.goal["places"].get(where[0], {}).get(where[1], {}).get(key, 0)

    def missing(self):
        """Items that are not where they belong yet."""
        return sum(max(0, quantity - self.has((account, who), key)) for account, places in self.goal["places"].items()
                   for who, wanted in places.items() for key, quantity in wanted.items())

    def room(self, where, key, reserve=0):
        """How many more of a kind fit."""
        place, stack = self.places[where], self.kinds[key]["stack"]
        partial = sum(stack - quantity for quantity in place["stacks"].get(key, ()))
        slots = max(0, place["free"] - reserve) + (place["pack"] if self.kinds[key]["weapon"] else 0)
        return partial + slots * stack

    def take(self, where, key, quantity):
        place = self.places[where]
        stacks = place["stacks"][key]
        stacks.sort()  # small stacks first, so that slots get free; the bot does the same
        while quantity:
            part = min(quantity, stacks[0])
            stacks[0] -= part
            quantity -= part
            if not stacks[0]:
                stacks.pop(0)
                if place["packed"].get(key, 0) > len(stacks):  # bags before the equipment pack
                    place["packed"][key] -= 1
                    place["pack"] += 1
                else:
                    place["free"] += 1

    def add(self, where, key, quantity):
        place, stack = self.places[where], self.kinds[key]["stack"]
        stacks = place["stacks"].setdefault(key, [])
        while quantity:
            partial = max((q for q in stacks if q < stack), default=0)
            part = min(quantity, stack - partial)
            if partial:
                stacks[stacks.index(partial)] += part
            else:
                stacks.append(part)
                if self.kinds[key]["weapon"] and place["pack"]:
                    place["pack"] -= 1
                    place["packed"][key] = place["packed"].get(key, 0) + 1
                else:
                    place["free"] -= 1
            quantity -= part

    def merge(self, where, key):
        """Slots saved by putting the partial stacks of a kind together."""
        place, stacks = self.places[where], self.places[where]["stacks"].get(key, [])
        best = -(-sum(stacks) // self.kinds[key]["stack"])
        saved = len(stacks) - best
        if saved > 0:
            total = sum(stacks)
            stack = self.kinds[key]["stack"]
            place["stacks"][key] = [min(stack, total - i * stack) for i in range(best)]
            place["free"] += saved
        return max(0, saved)

    def line(self, who, key, quantity, op):
        kind = self.kinds[key]
        return {"who": who, "op": op, "quantity": quantity, **{k: kind[k] for k in ("model", "extra", "code", "name")}}


def _visit(state, where):
    """Everything one login of a character can do between its bags and the chest."""
    account, who = where
    chest, lines = (account, INVENTORY_STORAGE), []
    account_places = [w for w in state.places if w[0] == account]
    for place in (where, chest):
        for key in sorted(state.places[place]["stacks"]):
            if state.merge(place, key):
                lines.append(state.line(who if place == where else INVENTORY_STORAGE, key, 0, "merge"))
    for key in sorted(state.places[where]["stacks"]):  # weapons that stay here make room in the bags
        place = state.places[where]
        if state.kinds[key]["weapon"] and state.wants(where, key) >= state.has(where, key):
            count = min(place["pack"], len(place["stacks"][key]) - place["packed"].get(key, 0))
            if count > 0:
                place["pack"] -= count
                place["free"] += count
                place["packed"][key] = place["packed"].get(key, 0) + count
                lines.append(state.line(who, key, count, "pack"))
    wanted_here = lambda key: sum(max(0, state.wants(w, key) - state.has(w, key)) for w in account_places)
    progress = True
    while progress:
        progress = False
        surplus = [key for key in state.places[where]["stacks"] if state.has(where, key) > state.wants(where, key)]
        # What this account needs itself goes first: it leaves the chest again soon.
        for key in sorted(surplus, key=lambda k: (not wanted_here(k), -(state.has(where, k) - state.wants(where, k)), k)):
            quantity = min(state.has(where, key) - state.wants(where, key), state.room(chest, key, CHEST_RESERVE))
            if quantity > 0:
                state.take(where, key, quantity)
                state.add(chest, key, quantity)
                lines.append(state.line(who, key, quantity, "put"))
                progress = True
        for key in sorted(state.goal["places"][account][who], key=lambda k: (-state.has(chest, k), k)):
            quantity = min(state.wants(where, key) - state.has(where, key), state.has(chest, key), state.room(where, key))
            if quantity > 0:
                state.take(chest, key, quantity)
                state.add(where, key, quantity)
                lines.append(state.line(who, key, quantity, "take"))
                progress = True
    return lines


def next_layout_jobs(state):
    """The next jobs towards the goal, played on the state: moves inside accounts, or trades when no move is left.
    An empty list means that nothing more can be done."""
    jobs = []
    for account in state.goal["places"]:
        characters = [w for w in state.places if w[0] == account and w[1] != INVENTORY_STORAGE]
        if (account, INVENTORY_STORAGE) not in state.places:
            continue
        lines, main = [], state.goal["mains"].get(account)
        for _ in range(3):
            before = len(lines)
            for where in sorted(characters, key=lambda w: (w[1] != main, -sum(max(0, state.has(w, k) - state.wants(w, k)) for k in state.places[w]["stacks"]), w)):
                lines += _visit(state, where)
            if len(lines) == before:
                break
        if any(line["op"] != "merge" for line in lines):
            jobs.append({"kind": "move", "account": account, "items": lines})
    if jobs:
        return jobs
    # First only what the characters over there have room for: it leaves their chest again in the next round. When nobody has
    # room, what is in the way has to go to a chest with space.
    return _trades(state, True) or _trades(state, False)


def _trades(state, only_with_room):
    """One round of trades. The hub runs them in any order, except that a job with "after_gifts" counts on chest slots that
    earlier trades of the receiving account empty."""
    jobs = []
    emptied = {}
    accounts = [a for a in state.goal["places"] if (a, INVENTORY_STORAGE) in state.places]
    total = lambda account, key: sum(state.has(w, key) - state.wants(w, key) for w in state.places if w[0] == account)
    balance = {(account, key): total(account, key) for account in accounts for key in state.kinds}
    free = {w: place["free"] + place["pack"] for w, place in state.places.items() if w[1] != INVENTORY_STORAGE}
    promised = {}

    def welcome(target, key, limit):
        """How much of a kind the target's characters can pick up right away; reserves that room."""
        stack, count = state.kinds[key]["stack"], 0
        for where in sorted(w for w in free if w[0] == target):
            lacks = state.wants(where, key) - state.has(where, key) - promised.get((where, key), 0)
            partial = 0 if promised.get((where, key)) else sum(stack - q for q in state.places[where]["stacks"].get(key, ()))
            slots = free[where] if state.kinds[key]["weapon"] else max(0, min(free[where], state.places[where]["free"]))
            part = min(limit - count, lacks, partial + slots * stack)
            if part > 0:
                free[where] -= max(0, -(-(part - partial) // stack))
                promised[where, key] = promised.get((where, key), 0) + part
                count += part
        chest = (target, INVENTORY_STORAGE)
        return count + max(0, min(limit - count, state.wants(chest, key) - state.has(chest, key)))

    for source in accounts:
        for target in accounts:
            chest, lines, slots, waits = (source, INVENTORY_STORAGE), [], 0, False
            if source == target:
                continue
            main = state.places.get((target, state.goal["mains"].get(target)))
            if main and main["free"] < TRADE_WINDOW:
                continue  # full bags: this account can only give until its chest takes some of it
            reserve = 0 if only_with_room else CHEST_RESERVE
            for key in sorted(state.places[chest]["stacks"]):
                stack = state.kinds[key]["stack"]
                quantity = min(balance[source, key], -balance[target, key], state.has(chest, key), (TRADE_ITEMS - slots) * stack,
                               state.room((target, INVENTORY_STORAGE), key, reserve))
                if quantity > 0 and only_with_room:
                    quantity = welcome(target, key, quantity)
                if quantity <= 0:
                    continue
                waits = waits or quantity > state.room((target, INVENTORY_STORAGE), key, reserve + emptied.get(target, 0))
                balance[source, key] -= quantity
                balance[target, key] += quantity
                slots += -(-quantity // stack)
                before = state.places[chest]["free"]
                state.take(chest, key, quantity)
                emptied[source] = emptied.get(source, 0) + state.places[chest]["free"] - before
                state.add((target, INVENTORY_STORAGE), key, quantity)
                lines.append(state.line(INVENTORY_STORAGE, key, quantity, "give"))
            if lines:
                jobs.append({"kind": "trade", "account": source, "to": target, "items": lines, "after_gifts": waits})
    return jobs


def open_space_goal(inventory, mains, options=None, hidden=(), crafters=(), low=15, every=False):
    """Stacks of nearly full shared chests -> free slots of the storage characters, without rearranging anything else.

    every is the Organize button: whatever lies loose in any chest or on a main character goes to a character that already
    collects it, on any account, and what has no such home into open slots of its own account. Without it only a chest with
    fewer than low free slots gives what fits to the characters of its own account. If a chest is then still low, characters of other accounts take some too, and at last the chests of other accounts that have plenty of room. Returns {"goal", "slots" freed, "open": {account: (free chest
    slots, open character slots)}, "moves": [(kind, from, to, quantity, stacks)]}; the goal is what LayoutRun carries out and holds only the places involved."""
    options = options or {}
    use = {(a, w): on for a, w, on in options.get("use", [])}
    pinned = {(theme, tuple(where)) for theme, places in options.get("pins", {}).items() for where in places}
    homes = options.get("homes", {})
    hidden, crafters = set(hidden), set(crafters)
    assigned = assigned_storage(options)
    loose = [(a, w) for a, w in mains.items() if every and (a, w) not in assigned and use.get((a, w), True) and w in inventory.get(a, {"places": {}})["places"]]
    goal = {"kinds": {}, "places": {}, "mains": dict(mains), "hidden": [list(h) for h in hidden], "crafters": sorted(crafters), "released": sorted(released_items(options))}
    items = {}
    for account, data in inventory.items():
        if INVENTORY_STORAGE not in data["places"]:
            continue
        for who, place in data["places"].items():
            if who != INVENTORY_STORAGE and (account, who) not in loose and (who == mains.get(account) and (account, who) not in assigned or not use.get((account, who), True) or not place.get("slots")):
                continue  # by itself it leaves the main characters out: what they pick up while farming is none of this
            goal["places"].setdefault(account, {})[who] = {}
            for row in place["rows"]:
                item = describe_item(row)
                items[kind_key(item)] = item
                goal["kinds"].setdefault(kind_key(item), {"model": item["model"], "extra": item["extra"], "code": item["code"], "name": item["name"],
                                                          "stack": STACK if item["stackable"] else 1, "weapon": item["weapon"]})
    state = LayoutState(inventory, goal)
    for (account, who), place in state.places.items():
        goal["places"][account][who] = {key: sum(stacks) for key, stacks in place["stacks"].items() if stacks}
    takers = [w for w in state.places if w[1] != INVENTORY_STORAGE and w not in loose]
    for where in takers:
        if where[1] == mains.get(where[0]):
            state.places[where]["free"] -= TRADE_WINDOW  # assigned as storage, but it still has to be able to trade
    opened = {account: (state.places[account, INVENTORY_STORAGE]["free"], sum(max(0, state.places[w]["free"]) for w in takers if w[0] == account)) for account in goal["places"]}
    themes = {w: {item_theme(items[key])[0] for key, stacks in state.places[w]["stacks"].items() if stacks} for w in state.places}
    involved, changed, moves = set(), set(), []
    theme_of = {key: item_theme(item)[0] for key, item in items.items()}
    collects = {}  # slots of each theme on every storage character, before anything moves
    for where in takers:
        for key, stacks in state.places[where]["stacks"].items():
            collects[where, theme_of[key]] = collects.get((where, theme_of[key]), 0) + len(stacks)

    wanted_by = {(key, where): 1000 - min(places) for where, keys in assigned.items() for key, item in items.items()
                 for places in [[keys.index(k) for k in storage_keys(item) if k in keys]] if places}

    def at_home(key, target, fitting):
        """The character is assigned to store this item, or already collects it: a full stack of it, or several slots of its kind."""
        if (key, target) in wanted_by or fitting == "assigned":
            return (key, target) in wanted_by
        kind = goal["kinds"][key]
        return ((theme_of[key], target) in pinned or collects.get((target, theme_of[key]), 0) >= 5
                or kind["stack"] > 1 and state.has(target, key) >= kind["stack"])

    def best(chest, targets, limit, fitting=False):
        """The move that keeps equal and similar items together: (rank, key, target, quantity, stacks)."""
        found = None
        for key, stacks in state.places[chest]["stacks"].items():
            if chest in loose and state.places[chest]["packed"].get(key):
                continue  # equipment packs stay as they are
            for target in targets if stacks else ():
                if fitting and not at_home(key, target, fitting):
                    continue
                if hidden_key(target[0], items[key]) in hidden or target[0] in crafters and items[key]["type"] == "Material":
                    continue  # it could never leave that account's bags again
                room, count, quantity = state.room(target, key, max(25, low + 10) if target[1] == INVENTORY_STORAGE else 0), 0, 0
                for stack in sorted(stacks):  # whole stacks only: a split one frees no slot
                    if count >= limit or quantity + stack > room:
                        break
                    count, quantity = count + 1, quantity + stack
                if not count:
                    continue
                rank = (wanted_by.get((key, target), 0), state.has(target, key) > 0, theme_of[key] in themes[target], count, quantity)
                if fitting:
                    theme = theme_of[key]
                    rank = (wanted_by.get((key, target), 0), homes.get(theme) == target[0], (theme, target) in pinned, target[0] == chest[0], collects.get((target, theme), 0), count, quantity)
                if found is None or rank > found[0]:
                    found = (rank, key, target, quantity, count)
        return found

    def move_out(source, targets, limit, going=lambda: True, fitting=False):
        while going():
            move = best(source, targets, limit(), fitting)
            if not move:
                break
            _, key, target, quantity, count = move
            state.take(source, key, quantity)
            state.add(target, key, quantity)
            for where, change in ((source, -quantity), (target, quantity)):
                wanted = goal["places"][where[0]][where[1]]
                wanted[key] = wanted.get(key, 0) + change
            themes[target].add(theme_of[key])
            involved.update((source, target, (source[0], INVENTORY_STORAGE), (target[0], INVENTORY_STORAGE)))
            changed.add(key)
            moves.append((key, source, target, quantity, count))

    if every:  # good homes first, for everything, before other things take the room
        for fitting in ("assigned", True):
            for account in list(goal["places"]):
                fits = sorted(w for w in takers if w[0] == account or state.places[w[0], INVENTORY_STORAGE]["free"] >= CHEST_RESERVE)
                for source in [w for w in loose if w[0] == account] + [(account, INVENTORY_STORAGE)]:
                    move_out(source, fits, lambda: 999, fitting=fitting)
        for source in loose:
            if source[0] in goal["places"]:
                move_out(source, sorted(w for w in takers if w[0] == source[0]), lambda: 999)
    for account in list(goal["places"]):
        chest = (account, INVENTORY_STORAGE)
        others = [w for w in takers if w[0] != account and state.places[w[0], INVENTORY_STORAGE]["free"] >= CHEST_RESERVE]
        chests = sorted((w for w in state.places if w[1] == INVENTORY_STORAGE and w != chest), key=lambda w: -state.places[w]["free"])[:1]
        for own, targets in ((True, sorted(w for w in takers if w[0] == account)), (False, sorted(others)), (False, chests)):
            move_out(chest, targets, lambda: 999 if own else low - state.places[chest]["free"], lambda: (every and own) or state.places[chest]["free"] < low)
    # Of a chest or a main character only the kinds that move matter: the bots go on using the rest.
    goal["loose"] = [list(w) for w in loose if w in involved]
    goal["places"] = {a: {w: {k: n for k, n in wanted.items() if w != INVENTORY_STORAGE and (a, w) not in loose or k in changed} for w, wanted in places.items() if (a, w) in involved}
                      for a, places in goal["places"].items() if any(w[0] == a for w in involved)}
    return {"goal": goal, "slots": sum(move[4] for move in moves), "open": opened, "moves": moves}


# ----- Trade requests by whisper: "Trade me 7 pie" ----------------------------------------------------------------------
# What players call these. Names, words, beginnings of words and initials (GitB) are understood without being listed.
SHORTHAND = {
    "apple": "Candy Apple", "corn": "Candy Corn", "pie": "Slice of Pumpkin Pie", "egg": "Golden Egg", "gegg": "Golden Egg",
    "cupcake": "Birthday Cupcake", "bday": "Birthday Cupcake", "bday cake": "Birthday Cupcake", "bcake": "Birthday Cupcake",
    "lunar": "Lunar Fortune", "gitb": "Ghost-in-the-Box", "ghost": "Ghost-in-the-Box", "kabob": "Drake Kabob", "kebab": "Drake Kabob",
    "soup": "Bowl of Skalefin Soup", "salad": "Pahnai Salad", "cookie": "Pumpkin Cookie", "cider": "Hard Apple Cider",
    "absinthe": "Vial of Absinthe", "abs": "Vial of Absinthe", "tot": "Trick-or-Treat Bag", "tot bag": "Trick-or-Treat Bag",
    "totbag": "Trick-or-Treat Bag", "war supply": "War Supplies", "warsup": "War Supplies", "war sup": "War Supplies", "transmo": "Transmogrifier Tonic", "tmog": "Transmogrifier Tonic", "clover": "Four-Leaf Clover", "bunny": "Chocolate Bunny",
    "res scroll": "Scroll of Resurrection", "rez scroll": "Scroll of Resurrection", "rez": "Scroll of Resurrection", "res": "Scroll of Resurrection",
    "essence": "Essence of Celerity", "bu": "Essence of Celerity", "armor": "Armor of Salvation", "grail": "Grail of Might",
    **dict.fromkeys(("turtle", "turtle stone", "turtle summon", "turtle summoning stone", "jadeite", "jadeite stone", "jadeite summon"), "Jadeite Summoning Stone"),
    **dict.fromkeys(("seal", "dragon seal", "seal summon"), "Seal of the Dragon Empire"),
    **dict.fromkeys(("guard", "imperial guard", "guard order", "guard summon", "reinforcement"), "Imperial Guard Reinforcement Order"),
    **dict.fromkeys(("tengu", "tengu flare", "tengu summon"), "Tengu Support Flare"),
}
SINGLES = {"Jadeite Summoning Stone": "Turtle Stone", "Seal of the Dragon Empire": "Seal", "Imperial Guard Reinforcement Order": "Imperial Guard Order"}  # asked for one by one, not in full stacks: {name: what the answers call it}


class Stacks(int):
    """A number of which the player said "stacks"; that matters for the items counted one by one."""


def request_unit(name):
    return 1 if name in SINGLES else STACK


REQUEST = re.compile(r"trade\s+(?:me\s+)?(?!me\b)(?:(\d{1,4}|an?|one)\s*x?\s+)?((?:full\s+)?stacks?\s+(?:of\s+)?)?(?:the\s+)?(\S.*?)\s*[.!?]*", re.I)


def _plain(text):
    text = re.sub(r"[^a-z0-9]+", " ", str(text).lower().replace("'", ""))
    return tuple(w[:-1] if len(w) > 2 and w.endswith("s") and not w.endswith("ss") else w for w in text.split())


TAKE_FILLER = {"this", "these", "that", "those", "my", "all", "everything", "of", "stuff", "items", "item", "things", "please", "pls", "to", "on", "onto", "with", "for", "by",
               "from", "me", "it", "the", "account", "acc", "character", "and", "thanks", "ty", "now", "here", "again", "loot"}


def taker_name(text):
    """Whom "take this stuff" is meant for: "Take this Fifty" -> "fifty", "take these on account 3" -> "3"; '' for anyone."""
    return " ".join(word for word in re.findall(r"[^\W_]+", text.lower())[1:] if word not in TAKE_FILLER)


TAKE_ALL = re.compile(r"take\s+(?:this|these|that|my|all|everything)\b.*", re.I | re.S)


def parse_request(text):
    """("Trade me 7 pie") -> (7, "pie"); without a number one is meant. None when it is not a request."""
    match = REQUEST.fullmatch(" ".join(str(text).split()))
    if not match:
        return None
    count = match[1] or "1"
    count = int(count) if count.isdigit() else 1
    return (Stacks(count) if match[2] else count), match[3]


def parse_requests(text):
    """("Trade me 2 cupcake, 2 egg and 1 warsup") -> [(2, "cupcake"), (2, "egg"), (1, "warsup")]; [] when it is not a request.
    Commas, "and" or just the next number begin a new item; what stands in brackets is only an explanation."""
    body = re.fullmatch(r"trade\b\s*(?:me\b)?(.*)", re.sub(r"\([^)]*\)?", " ", " ".join(str(text).split())), re.I)
    parts = re.split(r"[,;&+/]|\band\b|(?<=[a-z!.])\s+(?=\d+\s*x?\s*[a-z])", body[1], flags=re.I) if body else []
    found = [parse_request("trade me " + part) for part in parts if part.strip(" .!?")]
    return found if all(found) else []


def without_year(name):
    """Lunar Fortunes of every year answer to the same name."""
    return re.sub(r"\s*\[[^\]]*\]$", "", name)


def named_items(query, names):
    """Which of these item names the player can mean, the closest kind of match only."""
    words = _plain(query)
    if not words:
        return []
    short = {_plain(k): v for k, v in SHORTHAND.items()}.get(words)
    if short:
        return [short]
    names = sorted(set(names) | set(SHORTHAND.values()))
    split = {name: _plain(name) for name in names}
    joined = "".join(re.sub(r"[^a-z0-9]+", "", str(query).lower()))
    tests = (lambda have: have == words,
             lambda have: len(have) > 1 and joined in ("".join(w[0] for w in have), "".join(w[0] for w in have) + "s"),
             lambda have: all(w in have for w in words),
             lambda have: all(len(w) > 2 and any(h.startswith(w) for h in have) for w in words))
    for test in tests:
        found = [name for name in names if test(split[name])]
        if found:
            return found
    return []


def request_stock(inventory, hidden=(), reserved=None):
    """Full stacks of tradable consumables: {name: {(account, who): {kind: stacks}}}; a kind is (model, extra, code, full name).
    The SINGLES are counted one by one instead.
    reserved: {(account, who, model, extra, code): quantity} already promised to other trades."""
    stock = {}
    for account, data in inventory.items():
        for who, place in data["places"].items():
            stacks = {}
            for row in place["rows"]:
                item = describe_item(row)
                unit = request_unit(without_year(item["name"]))
                if row[5] < unit or item["blocked"] or not item["stackable"] or item["type"] not in ("Consumable", "Scroll") or \
                        hidden_key(account, item) in hidden:
                    continue
                kind = (item["model"], item["extra"], item["code"], item["name"])
                stacks[kind] = stacks.get(kind, 0) + row[5] // unit
            for kind, count in stacks.items():
                count -= -(-(reserved or {}).get((account, who, *kind[:3]), 0) // request_unit(without_year(kind[3])))
                if count > 0:
                    stock.setdefault(without_year(kind[3]), {}).setdefault((account, who), {})[kind] = count
    return stock


def pick_stacks(places, stacks, bases, used=()):
    """Where to take this many stacks from, with as few accounts and character switches as possible: [(account, who, kind, stacks)].
    used holds the (account, who) that trade other items of the same request anyway."""
    at_hand = lambda where: where in used or where[1] in (INVENTORY_STORAGE, bases.get(where[0]))
    new = lambda account: bool(used) and all(account != u[0] for u in used)
    held = {where: sum(kinds.values()) for where, kinds in places.items()}

    def within(account, need):
        mine = [w for w in held if w[0] == account]
        enough = [w for w in mine if held[w] >= need]
        if enough:  # one place will do: no switch if possible, else the smallest pile
            return [min(enough, key=lambda w: (not at_hand(w), held[w], w))]
        chosen, got = [], 0
        for where in sorted(mine, key=lambda w: (not at_hand(w), -held[w], w)):
            if got < need:
                chosen.append(where)
                got += held[where]
        return chosen

    total = {}
    for (account, _), count in held.items():
        total[account] = total.get(account, 0) + count
    whole = [a for a in total if total[a] >= stacks]
    if whole:
        plan = lambda a: within(a, stacks)
        accounts = [min(whole, key=lambda a: (new(a), sum(not at_hand(w) for w in plan(a)), len(plan(a)), a))]
    else:
        accounts = sorted(total, key=lambda a: (new(a), -total[a], a))
    result, left = [], stacks
    for account in accounts:
        for where in within(account, min(left, total[account])) if left else ():
            for kind, count in sorted(places[where].items(), key=lambda k: (-k[1], k[0])):
                take = min(count, left)
                if take:
                    result.append((*where, kind, take))
                    left -= take
    return result


def pick_items(wanted, bases):
    """pick_stacks for several items at once, {name: (places, stacks)}, sharing accounts and characters where possible."""
    result, used = {}, set()
    for name in sorted(wanted, key=lambda n: (len({w[0] for w in wanted[n][0]}), len(wanted[n][0]), n)):  # least choice first
        result[name] = pick_stacks(*wanted[name], bases, used)
        used |= {(account, who) for account, who, _, _ in result[name]}
    return [entry for name in wanted for entry in result[name]]


def pile_sizes(inventory, account, who, item, quantity, stacks):
    """The slots one place needs for its tradable copies of an item; with stacks only what makes full ones."""
    if stacks:
        return [STACK] * (quantity // STACK)
    place = inventory.get(account, {}).get("places", {}).get(who) or {"rows": ()}
    piles = []
    for row in place["rows"]:
        if row[2] == item["model"] and row[6] == item["extra"] and row[10] == item["code"] and not row[8] and not row[9] and not row[7] & ITEM_UNTRADABLE:
            full, rest = divmod(max(1, row[5]), STACK)  # material storage holds more than one stack per slot
            piles += [STACK] * full + [rest] * bool(rest)
    if sum(piles) != quantity:
        piles = [STACK] * (quantity // STACK) + [quantity % STACK] * bool(quantity % STACK)
    return piles


def trade_load(taken, bases):
    """[(account, who, slots)] -> {(account, character): slots}. The chest's items go with the first character the bot plays
    (AddOns.au3, Inv_JobOrder): the farming one if it trades at all, else the first by name."""
    load, chests = {}, {}
    for account, who, slots in taken:
        where = chests if who == INVENTORY_STORAGE else load
        key = account if who == INVENTORY_STORAGE else (account, who)
        where[key] = where.get(key, 0) + slots
    for account, slots in chests.items():
        host = _chest_host(account, load, bases)
        load[host] = load.get(host, 0) + slots
    return load


def _chest_host(account, characters, bases):
    base, mine = bases.get(account) or "", [c for c in characters if c[0] == account]
    return (account, base) if (account, base) in mine or not mine else min(mine)


def spread_amount(places, amount, bases, used=None):
    """Where to take an amount from, with as few characters and then as few 7-slot trades as possible: {(account, who): quantity}.

    places: {(account, who): [size of each pile]}; bases: the character each account is logged in with;
    used: {(account, character): slots} that trade something else anyway (trade_load), so they cost no extra character."""
    used = dict(used or {})
    if amount >= sum(map(sum, places.values())):
        return {where: sum(piles) for where, piles in places.items() if piles}
    chests = {where[0]: piles for where, piles in places.items() if where[1] == INVENTORY_STORAGE and piles}
    bags = {where: piles for where, piles in places.items() if where[1] != INVENTORY_STORAGE and piles}
    for account in chests:
        bags.setdefault((account, bases.get(account) or ""), [])
    own = {where: sum(piles) for where, piles in bags.items()}
    chest = {account: sum(piles) for account, piles in chests.items()}
    busy = {account for account, _ in used}
    always = [where for where in bags if where in used]
    candidates = sorted(where for where in bags if where not in used)
    trades = lambda slots: -(-slots // TRADE_SLOTS)

    def capacity(chosen):
        return sum(own[w] for w in (*always, *chosen)) + sum(chest.get(a, 0) for a in busy | {w[0] for w in chosen})

    def plan(chosen):
        """(score, quantities) when exactly these characters may be used; None when they do not hold enough."""
        surplus = capacity(chosen) - amount
        if surplus < 0:
            return None
        active = {*used, *chosen}
        # Smallest piles are left behind first, those in the chest before those in the bags.
        load = {w: [(size, True, w) for size in bags.get(w, ())] for w in active}
        for account in {w[0] for w in active} & set(chests):
            load[_chest_host(account, active, bases)] += [(size, False, (account, INVENTORY_STORAGE)) for size in chests[account]]
        for piles in load.values():
            piles.sort()
        while True:  # leave out what saves a whole trade, the cheapest first
            best = None
            for w, piles in load.items():
                spare = (used.get(w, 0) + len(piles)) % TRADE_SLOTS or TRADE_SLOTS
                if len(piles) >= spare:
                    cost = sum(pile[0] for pile in piles[:spare])
                    if cost <= surplus and (best is None or (cost, w) < best[:2]):
                        best = (cost, w, spare)
            if best is None:
                break
            surplus -= best[0]
            del load[best[1]][:best[2]]
        for w in sorted(load):
            while load[w] and load[w][0][0] <= surplus:
                surplus -= load[w].pop(0)[0]
        quantities = {}
        for w in sorted(load):
            for size, _, where in load[w]:
                part = min(surplus, size - 1)
                surplus -= part
                quantities[where] = quantities.get(where, 0) + size - part
        new = [w for w in load if load[w] and w not in used]
        count = sum(trades(used.get(w, 0) + len(piles)) - trades(used.get(w, 0)) for w, piles in load.items())
        switches = sum(w[1] != (bases.get(w[0]) or "") for w in new)
        return (len(new), count, len({w[0] for w in new} - busy), switches, len(quantities), sum(map(len, load.values())), sorted(quantities)), quantities

    chosen = []
    while capacity(chosen) < amount:  # the most each step: this finds the smallest number of characters
        chosen.append(max((w for w in candidates if w not in chosen), key=lambda w: (capacity([*chosen, w]), w)))
    best = plan(chosen)
    if chosen and math.comb(len(candidates), len(chosen)) <= 4000:
        found = [plan(group) for group in combinations(candidates, len(chosen))]
        return min((p for p in found if p), key=lambda p: p[0])[1]
    better = bool(chosen)
    while better:  # too many combinations: exchange one character at a time while that helps
        better = False
        for i in range(len(chosen)):
            for w in candidates:
                if w in chosen:
                    continue
                group = [*chosen[:i], w, *chosen[i + 1:]]
                other = plan(group)
                if other and other[0] < best[0]:
                    chosen, best, better = group, other, True
    return best[1]


def trading_characters(items, base):
    """The order in which the bot plays one account's characters for a trade (AddOns.au3, Inv_JobOrder)."""
    names = list(dict.fromkeys(i["who"] for i in items if i["who"] != INVENTORY_STORAGE))
    return sorted(names, key=lambda name: name != base) or [base]
