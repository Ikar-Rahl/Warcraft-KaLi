"""The tests of make_effects.py itself: a game of a few spells of our own, its tables written as the game's are (their real
columns), on which the file made must say what it should, and the build must stop at each thing nobody has read. Every
mistake of the attributes' figures up to 2026-12-16 went in by one of these doors in silence (MISTAKES.md): a kind of
effect nothing reads, a script's figure, a condition in the words alone, a sentence that says otherwise, a column or a
flag of the tables nobody had looked at, an enchantment's stat of a new number, a hotfix.

Each case adds a few rows to the same small game (BASE), and says the line the file must have, or what the stop must
say. tools/breaks.py plants its faults in the addon's code alone, so these stand for it here. Last, a hotfix cache of our
own, read by tools/kali/hotfix.py.

problems() is the static check « generator » of hud/tools/run_tests.py. Alone: python -I hud/tools/effects_cases.py
"""
import contextlib
import csv
import importlib.util
import io
import re
import struct
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
sys.path.insert(0, str(HERE))
from kali import hotfix  # noqa: E402

PASSIVE, HIDDEN = 0x40, 0x80
TALENT, WORN, SETS, GLOVES, DRINK = 1000, 1001, 1002, 1003, 1004


def generator():
    """A make_effects.py of our own: its game, its lists and what it keeps in memory are not the runner's."""
    spec = importlib.util.spec_from_file_location("make_effects_tried", HERE / "make_effects.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def effect(spell, index, aura, misc=0, points=0, **more):
    return ("SpellEffect", {"SpellID": spell, "EffectIndex": index, "EffectAura": aura, "EffectMiscValue_0": misc,
                            "EffectBasePointsF": points, **more})


def spell(number, words, *effects, name=None, aura="", **flags):
    """A spell's rows: its words, its name, its flags (a0=0x40: Attributes_0), each effect (aura, misc, points[, more])."""
    flags = {"a0": PASSIVE, **flags}
    rows = [("Spell", {"ID": number, "Description_lang": words, "AuraDescription_lang": aura}),
            ("SpellName", {"ID": number, "Name_lang": name or f"Sort {number}"}),
            ("SpellMisc", {"SpellID": number, **{f"Attributes_{k[1:]}": v for k, v in flags.items()}})]
    for i, (kind, misc, points, *more) in enumerate(effects):
        rows.append(effect(number, i, kind, misc, points, **(more[0] if more else {})))
    return rows


def talent(definition, number, values, node=True):
    """A talent's rows: its definition's spell, its values by rank (its first effect's, set), its place in a tree."""
    rows = [("TraitDefinition", {"ID": definition, "SpellID": number}),
            ("TraitDefinitionEffectPoints", {"TraitDefinitionID": definition, "EffectIndex": 0, "CurveID": definition})]
    rows += [("CurvePoint", {"CurveID": definition, "Pos_0": rank, "Pos_1": v}) for rank, v in enumerate(values, 1)]
    if node:
        rows += [("TraitNode", {"ID": definition}), ("TraitNodeEntry", {"ID": definition, "TraitDefinitionID": definition}),
                 ("TraitNodeXTraitNodeEntry", {"TraitNodeID": definition, "TraitNodeEntryID": definition})]
    return rows


def item(number, of, trigger):
    return [("ItemEffect", {"ID": number, "SpellID": of, "TriggerType": trigger}),
            ("ItemXItemEffect", {"ItemEffectID": number, "ItemID": number})]


def worn(number, words, *effects, **more):
    """A spell an item gives while it is worn, the item of the same number."""
    return spell(number, words, *effects, **more) + item(number, number, 1)


# The small game: a talent of three ranks, an item's « Equip: », a set's two pieces, an enchantment, an elixir.
BASE = [
    ("SkillLine", {"ID": 95, "DisplayName_lang": "Défense"}),
    *spell(TALENT, "Increases your Strength by $s1.", (29, 0, 5)), *talent(1, TALENT, (5, 10, 15)),
    *worn(WORN, "Increases your attack power by $s1.", (99, 0, 20)),
    *spell(SETS, "Increases your Stamina by $s1.", (29, 2, 7)),
    ("ItemSetSpell", {"SpellID": SETS, "ItemSetID": 40, "Threshold": 2}), ("ItemSet", {"ID": 40}),
    ("SpellItemEnchantment", {"ID": 60, "Name_lang": "Strength +9", "Effect_0": 5, "EffectArg_0": 4, "EffectPointsMin_0": 9}),
    *spell(DRINK, "Increases your Agility by $s1 for $d.", (29, 1, 25), aura="Agility increased by $s1.", a0=0),
    *item(DRINK, DRINK, 0),
]
BOW = ("SpellEquippedItems", {"SpellID": 2000, "EquippedItemClass": 2, "EquippedItemSubclass": 4})


# Each case: what it is, its rows over the small game's, then "has" the lines the file must have, "hasn't" those it must not,
# "stops" what the build must say as it stops; "lists" what a person has read for it.
CASES = [
    ("the small game itself", [], {"has": (
        '    [1000] = "1,1;29:0:0:0:5",', '    [1000] = "0:0:5,10,15",', '    [1001] = "1,1;99:0:0:0:20",', '    [40] = "2:1002",',
        '    [60] = "STRENGTH:9",', '    [1001] = "1001",', '    [1004] = "1004",')}),
    # what the file says of an amount
    ("an amount at random", worn(2000, "Increases your Strength by $s1.", (29, 0, 12, {"Variance": 0.1})),
     {"has": ('    [2000] = "1,1;29:0:0:0:",',)}),
    ("an amount by combo points", worn(2000, "Increases your Strength by $s1.", (29, 0, 12, {"EffectPointsPerResource": 4})),
     {"has": ('    [2000] = "1,1;29:0:0:0:",',)}),
    ("an amount by its caster's scaling", worn(2000, "Increases your Strength by $s1.", (29, 0, 12, {"Coefficient": 1.5})),
     {"has": ('    [2000] = "1,1;29:0:0:0:",',)}),
    ("an amount that grows with the level", [
        *worn(2000, "Increases your Strength by $s1.", (29, 0, 12, {"EffectRealPointsPerLevel": 0.5})),
        ("SpellLevels", {"SpellID": 2000, "SpellLevel": 10, "BaseLevel": 10, "MaxLevel": 20})],
     {"has": ('    [2000] = "1,1;29:0:0:0:12@0.5,10,10,20",',)}),
    ("an amount of nothing", worn(2000, "Increases your Strength by $s1.", (29, 0, 0)),
     {"has": ('    [2000] = "1,1;29:0:0:0:0",',)}),
    ("what lowers the stealth, by the stealth's own kind", spell(2000, "", (29, 1, -15), (16, 0, -50), a0=0),
     {"has": ('    [2000] = "2,2;29:1:0:0:-15;154:0:1:1:-50",',)}),
    ("the stealth itself, its own kind, what the line stands on", spell(2000, "", (29, 1, 4), (16, 0, 50), a0=0),
     {"has": ('    [2000] = "2,2;29:1:0:0:4;16:0:1:1:50",',)}),
    ("its place among the auras", worn(2000, "Increases your Strength by $s2.", (0, 0, 0), (29, 0, 4)),
     {"has": ('    [2000] = "2,1;29:0:1:0:4",',)}),
    # what it says of a condition, of stacks, of a raid
    ("a bow asked", [*worn(2000, "Increases your Strength by $s1 with bows.", (29, 0, 4)), BOW],
     {"has": ('    [2000] = "i:2:4",',)}),
    ("a form asked, its mask written below 0", [
        *worn(2000, "Increases your Strength by $s1 in Bear Form.", (29, 0, 4)),
        ("SpellShapeshift", {"SpellID": 2000, "ShapeshiftMask_0": -2147483648})],
     {"has": ('    [2000] = "f:2147483648:0:0:0",',)}),
    ("a form named that isn't needed", [
        *worn(2000, "Increases your Strength by $s1.", (29, 0, 4), a2=0x80000),
        ("SpellShapeshift", {"SpellID": 2000, "ShapeshiftMask_0": 16})], {"hasn't": ('    [2000] = "f:',)}),
    ("outdoors alone", worn(2000, "Increases your run speed by $s1%.", (31, 0, 15), a0=PASSIVE | 0x8000),
     {"has": ('    [2000] = "o:0:0",',)}),
    ("not in a battleground", worn(2000, "Increases your run speed by $s1%.", (31, 0, 15), a8=0x10000000),
     {"has": ('    [2000] = "b:0:0",',)}),
    ("a talent one casts", [*spell(2000, "Increases your Strength by $s1 for $d.", (29, 0, 4), a0=0), *talent(2, 2000, (4, 8))],
     {"has": ('    [2000] = "a:0:0",',)}),
    ("a set of a trade", [
        *spell(2000, "Increases your Strength by $s1.", (29, 0, 4)),
        ("ItemSetSpell", {"SpellID": 2000, "ItemSetID": 41, "Threshold": 3}),
        ("ItemSet", {"ID": 41, "RequiredSkill": 197, "RequiredSkillRank": 300})], {"has": ('    [41] = "s:197:300",',)}),
    ("stacks", [*spell(2000, "", (22, 1, -90), a0=0), ("SpellAuraOptions", {"SpellID": 2000, "CumulativeAura": 5})],
     {"has": ("    [2000] = true,",)}),
    ("stacks that count once", [*spell(2000, "", (22, 1, -90, {"EffectAttributes": 0x40}), a0=0),
                                ("SpellAuraOptions", {"SpellID": 2000, "CumulativeAura": 5})],
     {"hasn't": ("    [2000] = true,",)}),
    ("stacks of which one effect counts once", [
        *spell(2000, "", (22, 1, -90), (29, 0, 4, {"EffectAttributes": 0x40}), a0=0),
        ("SpellAuraOptions", {"SpellID": 2000, "CumulativeAura": 5})], {"stops": "an effect adds up and another doesn't"}),
    ("a raid's own figure", [*spell(2000, "", (22, 4, -75), a0=0),
                             effect(2000, 0, 22, 4, -100, DifficultyID=186)],
     {"has": ('    [2000] = "1,1;22:4:0:0:-75",', '    ["186:2000"] = "1,1;22:4:0:0:-100",')}),
    ("a talent's old definition beside the one its tree shows", [
        *spell(2000, "Increases your Strength by $s1.", (29, 0, 4)), *talent(2, 2000, (2, 4, 6), node=False),
        *talent(3, 2000, (1, 2, 3))], {"has": ('    [2000] = "0:0:1,2,3",',)}),
    ("a buff of a script's hidden one", [
        *spell(2000, "Increases your Strength by $s1.", (4, 0, 15), name="Faveur", a0=0),
        *spell(2001, "", (29, 0, 15), name="Faveur", a0=HIDDEN)], {"has": ('    [2000] = "2001;1,1;0:0:0",',)}),
    # the stops
    ("a kind of effect nothing reads", worn(2000, "Increases your Strength by $s1.", (777, 0, 4)),
     {"stops": "an effect of kind 777"}),
    ("a script's effect whose words give a value", worn(2000, "Increases your armor by $s1%.", (4, 0, 4)),
     {"stops": "a script's effect 1, 4 (SCRIPTS, ASIDE)"}),
    ("a figure its words don't state", worn(2000, "Greatly increases your healing done.", (136, 127, 4)),
     {"stops": "words that don't state its 4 of kind 136"}),
    ("a condition in the words alone", worn(2000, "Increases your healing done by $s1% while in Westfall.", (136, 127, 4)),
     {"stops": "a condition in its words (WORDED, READ)"}),
    ("a condition in a buff's own words", spell(2000, "", (136, 127, 4), aura="Healing done increased by $s1% against Undead.", a0=0)
     + item(2000, 2000, 0), {"stops": "a condition in its words (WORDED, READ)"}),
    ("a sentence of another value", worn(2000, "Increases your Agility by $s1.", (29, 0, 4)), {"stops": "(SAID_OTHERWISE)"}),
    ("a share where the words say points", worn(2000, "Increases your attack power by $s1.", (166, 0, 4)),
     {"stops": "say points"}),
    ("a wand's share counted for all", worn(2000, "Increases your damage with Wands by $s1%.", (79, 126, 13)),
     {"stops": "say attacks it isn't counted for"}),
    ("a weapon's share of the spells' damage, by the game's flag", [
        *worn(2000, "Increases the Physical and Holy damage you deal by $s1% with two-handed weapons.", (79, 3, 2), a5=0x10000),
        ("SpellEquippedItems", {"SpellID": 2000, "EquippedItemClass": 2, "EquippedItemSubclass": 2})],
     {"has": ('    [2000] = "1,1;79:3:0:0:2",', '    [2000] = "i:2:2",')}),
    ("a weapon's share of the spells' damage without it", [
        *worn(2000, "Increases the Physical and Holy damage you deal by $s1% with two-handed weapons.", (79, 3, 2)),
        ("SpellEquippedItems", {"SpellID": 2000, "EquippedItemClass": 2, "EquippedItemSubclass": 2})],
     {"stops": "not counted on the spells by the game"}),
    ("a flag nobody has read", worn(2000, "Increases your Strength by $s1.", (29, 0, 4), a7=0x2),
     {"stops": "flags 0x2 of Attributes_7"}),
    ("an aura one asks", [*worn(2000, "Increases your Strength by $s1.", (29, 0, 4)),
                          ("SpellAuraRestrictions", {"SpellID": 2000, "CasterAuraSpell": 99})],
     {"stops": "asks {'CasterAuraSpell': '99'}"}),
    ("a value nobody has read in a column held for none", worn(
        2000, "Increases your Strength by $s1.", (29, 0, 4, {"PvpMultiplier": 0.5})),
     {"stops": "SpellEffect.PvpMultiplier: not ['1'] on 1 kept"}),
    ("a column nobody has read", [("SpellEffect", "NewColumn")], {"stops": "SpellEffect.NewColumn: a column nothing reads"}),
    ("an enchantment's stat of a new number", [
        ("SpellItemEnchantment", {"ID": 61, "Name_lang": "New +9", "Effect_0": 5, "EffectArg_0": 150, "EffectPointsMin_0": 9})],
     {"stops": "a stat of number 150"}),
    ("an enchantment's effect of a new kind", [("SpellItemEnchantment", {"ID": 61, "Name_lang": "New", "Effect_0": 9})],
     {"stops": "an effect of kind 9 (ENCHANT_ASIDE)"}),
    ("a stat's number that says another", [
        ("SpellItemEnchantment", {"ID": 61, "Name_lang": "Spirit +9", "Effect_0": 5, "EffectArg_0": 7, "EffectPointsMin_0": 9})],
     {"stops": "stat 7 isn't Stamina"}),
    ("slots nobody has read", [*worn(2000, "Increases your Strength by $s1.", (29, 0, 4)),
                               ("SpellEquippedItems", {"SpellID": 2000, "EquippedItemClass": 2, "EquippedItemInvTypes": 512})],
     {"stops": "needs inventory types 512"}),
    ("what a person read that nothing meets any more", [], {"lists": {"READ": {2000: "gone"}},
                                                            "stops": "READ 2000: nothing meets it any more"}),
    ("a kind left aside that the sheet shows none of", worn(2000, "", (777, 0, 4)),
     {"lists": {"IGNORED": {"a test's": (777,)}}, "hasn't": ("    [2000] = ",)}),
]


class World:
    """The small game's tables in a folder of their own, under the real ones' columns."""

    def __init__(self, folder):
        self.make, self.folder = generator(), Path(folder)
        real = self.make.DB2
        self.heads, self.neutral = {}, {}
        for table in self.make.READS:
            with open(real / f"{table}.csv" if (real / f"{table}.csv").exists() else real / f"{table}.frFR.csv",
                      encoding="utf-8", newline="") as f:
                self.heads[table] = next(csv.reader(f))
            # (a column held to have some values alone: the first of them)
            self.neutral[table] = {c[0]: c[1] for columns in self.make.COLUMNS.get(table, {}).values() for c in columns
                                   if not isinstance(c, str)}
        self.make.DB2, self.make.HOTFIXES = self.folder, self.folder / "hotfixes.json"
        self.files = {table: [table] for table in self.make.READS}
        self.files["Spell"] = [self.make.spell_table(lang) for lang in self.make.LANGUAGES]
        self.files["SpellName"], self.files["SkillLine"] = ["SpellName.frFR"], ["SkillLine.frFR"]

    def build(self, rows, lists):
        """What the generator makes of the small game with these rows more (a column's name: the table has it too), the
        lists of what a person has read these alone; or what it says as it stops."""
        heads = {table: list(head) for table, head in self.heads.items()}
        lines = {table: [] for table in heads}
        for table, row in rows:
            if isinstance(row, str):
                heads[table].append(row)
            else:
                given = {c: "" if c.endswith("_lang") else "0" for c in heads[table]}
                given |= self.neutral[table] | {"ID": str(len(lines[table]) + 1)} | {k: str(v) for k, v in row.items()}
                unknown = set(given) - set(heads[table])
                assert not unknown, (table, unknown)
                lines[table].append(given)
        for table, names in self.files.items():
            for name in names:
                with open(self.folder / f"{name}.csv", "w", encoding="utf-8", newline="") as f:
                    out = csv.DictWriter(f, heads[table], restval="0")
                    out.writeheader()
                    out.writerows(lines[table])
        for name in ("SCRIPTS", "ASIDE", "UNSAID", "READ", "SAID_OTHERWISE", "IGNORED", "WORDED"):
            setattr(self.make, name, lists.get(name, {}))
        for value in vars(self.make).values():
            if hasattr(value, "cache_clear"):
                value.cache_clear()
        self.make._LEVELS.clear()
        try:
            return self.make.build()[0], None
        except (AssertionError, SystemExit) as stop:
            return None, str(stop)


def case_problems():
    found = []
    with tempfile.TemporaryDirectory(prefix="kali-effects-") as folder:
        world = World(folder)
        for name, rows, asked in CASES:
            text, stop = world.build([*BASE, *rows], asked.get("lists", {}))
            if "stops" in asked:
                if not stop or asked["stops"] not in stop:
                    found.append(f"{name}: not stopped by « {asked['stops']} »: {(stop or 'the file made')[:300]}")
                continue
            if stop:
                found.append(f"{name}: stopped: {stop[:300]}")
                continue
            found += [f"{name}: no line {line!r}" for line in asked.get("has", ()) if line not in text]
            found += [f"{name}: a line {line!r}" for line in asked.get("hasn't", ()) if line in text]
    return found


def entry(table, record, push, data, status=hotfix.VALID):
    return hotfix.MAGIC + struct.pack("<iiiIii", 0, push, 0, hotfix.table_hash(table), record, len(data)) \
        + bytes([status, 0, 0, 0]) + data


def hotfix_problems():
    """A cache of our own, over a table of twenty records: a value changed twice (its last push), a record gone, one new,
    a push of the client's own asking left out; then a table whose columns nothing tells."""
    found = []

    def packed(record, points, name):
        return struct.pack("<ifb", record * 3, points, record % 5) + name.encode() + b"\0"
    with tempfile.TemporaryDirectory(prefix="kali-hotfix-") as at:
        folder = Path(at)
        rows = [(r, r * 3, r * 1.5, r % 5, f"Thing {r}") for r in range(1, 21)]
        for table in ("Thing", "Other"):
            with open(folder / f"{table}.csv", "w", encoding="utf-8", newline="") as f:
                csv.writer(f).writerows([("ID", "Of", "Points", "Kind", "Name_lang"), *rows])
        entries = [entry("Thing", r, 5, packed(r, points, name)) for r, _, points, _, name in rows[:12]]
        entries += [entry("Thing", 3, 9, packed(3, 99.25, "Thing 3")), entry("Thing", 3, 7, packed(3, 50, "Thing 3")),
                    entry("Thing", 4, 8, b"", hotfix.REMOVED), entry("Thing", 30, 8, packed(30, 12, "New")),
                    entry("Thing", 5, hotfix.SERVER_PUSHES + 4, packed(5, 77, "Thing 5"))]
        cache = folder / "cache.bin"
        cache.write_bytes(hotfix.MAGIC + struct.pack("<II", 9, 4242) + bytes(32) + b"".join(entries))
        reads = {"Thing": ("ID", "Points", "Name_lang")}
        with contextlib.redirect_stdout(io.StringIO()):
            kept = hotfix.changes(cache, folder, reads)
        want = {"build": 4242, "push": 9, "tables": {"Thing": {
            "set": {"3": {"Points": "99.25"}, "30": {"ID": "30", "Points": "12", "Name_lang": "New"}}, "gone": [4]}}}
        if kept != want:
            found.append(f"a hotfix cache isn't read as it is written: {kept}")
        base = [{"ID": str(r), "Points": str(p), "Name_lang": n} for r, _, p, _, n in rows]
        over = {r["ID"]: r for r in hotfix.overlaid(kept, "Thing", base)}
        if over.get("3", {}).get("Points") != "99.25" or "4" in over or over.get("30", {}).get("Name_lang") != "New" \
                or over["5"]["Points"] != "7.5" or len(over) != 20:
            found.append(f"a table's rows with its hotfixes over them: {over}")
        cache.write_bytes(hotfix.MAGIC + struct.pack("<II", 9, 4242) + bytes(32)
                          + b"".join(entry("Other", r, 5, struct.pack("<iii", r * 7, r * 31, 1)) for r in range(1, 12)))
        try:
            with contextlib.redirect_stdout(io.StringIO()):
                hotfix.changes(cache, folder, {"Other": ("ID", "Points")})
            found.append("a table whose columns nothing tells is guessed")
        except ValueError as error:
            if not re.search("can't be told", str(error)):
                found.append(f"a table whose columns nothing tells: {error}")
    return found


def problems():
    return [f"generator: {p}" for p in case_problems() + hotfix_problems()]


def main():
    found = problems()
    for p in found:
        print(p)
    print(f"generator: {len(CASES)} cases and a hotfix cache, {len(found)} problems")
    sys.exit(1 if found else 0)


if __name__ == "__main__":
    main()
