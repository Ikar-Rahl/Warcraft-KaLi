"""What the simulated server (hud/tools/lua/server.lua) knows of Forever's things: the raw rows of the game's tables, live
hotfixes over them, for every aura, item, enchantment, set, talent and passive spell that changes a value of the sheet.
Nothing here says what an effect does, nor whether it counts: the server works that out by the original game's rules
from these rows, apart from the addon's code and from its generator (make_effects.py), and the scenario `model` holds
the addon's cards against it: two readings of the same tables that must agree (Ikar 2026-12-15: "With all kind of tests
you may figure out, using as much game file as possible to validate").

Left out: the spells whose own words alone say what they need or give (effects_read.py's WORDED and SCRIPTS, BY_HAND),
which the scenarios `conditions` and `cards` and the generator's own cases (effects_cases.py) stand for; and those of a
figure no character has (the test items' and spells').

Run with: python -I hud/tools/model.py: how many of each.
"""
import csv
import sys
from collections import Counter, defaultdict
from functools import cache
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parents[1] / "tools"), str(HERE)]
import effects_read as read  # noqa: E402
import make_effects as game  # noqa: E402
from kali.kept import files, kept, stamps  # noqa: E402

# The kinds of aura whose sum the server knows (server.lua's KINDS): a spell with none of them changes no value. Those
# whose points are a share of something, a percentage of -95 or of 1,000 being no character's.
SHARES = {80, 137, 166, 167, 598, 580, 101, 142, 466, 268, 79, 174, 175, 317, 136, 133, 178, 319, 9, 140, 557, 192, 342,
          65, 216, 193, 110, 88, 272, 31, 129, 171, 32, 130, 172, 58, 33, 118, 87, 10, 134, 116, 280}
KINDS = SHARES | {29, 99, 124, 674, 22, 83, 30, 98, 13, 135, 34, 230, 250, 35, 418, 54, 55, 52, 57, 290, 49, 47, 51, 189,
                  85, 161, 274, 240, 123, 115, 14, 15, 16, 154, 17, 102, 131, 180}
LEAST_SHARE, MOST_SHARE, MOST_POINTS = -90, 1000, 3000
# Spirit Weapons turns over with Rockbiter in hand (the scenario `lines`); Judgement's share, its misc of no school.
BY_HAND = {16268, 428490}
PASSIVE, RAID, BIG_TREE = 0x40, "186", 40
WORN, SPELL, RESISTANCE, STAT = "1", 3, 4, 5


def table(name):
    """A table's rows, what the generator doesn't read of it (the hotfixes it keeps are of what it reads)."""
    with open(game.DB2 / f"{name}.csv", encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def number(text):
    v = float(text or 0)
    return int(v) if v == int(v) else v


@cache
def effects():
    """Each spell's rows that apply an aura, in order: (kind, misc, second misc, points, index, its two targets, points a
    level, whether the game alone knows them, once whatever the stacks); how many effects the spell has; and the same of
    both in a raid of forty, for the spells that have rows of it: its row of an effect in place of the usual one."""
    usual, raid = defaultdict(dict), defaultdict(dict)
    for r in game.rows("SpellEffect"):
        if r["DifficultyID"] in ("0", RAID):
            hidden = r["ScalingClass"] not in ("", "0") or any(
                number(r[c]) for c in ("Coefficient", "Variance", "EffectPointsPerResource"))
            (raid if r["DifficultyID"] == RAID else usual)[int(r["SpellID"])][int(r["EffectIndex"])] = (
                int(r["EffectAura"] or 0), int(r["EffectMiscValue_0"] or 0), int(r["EffectMiscValue_1"] or 0),
                number(r["EffectBasePointsF"]), int(r["EffectIndex"]), int(r["ImplicitTarget_0"] or 0),
                int(r["ImplicitTarget_1"] or 0), number(r["EffectRealPointsPerLevel"]), hidden,
                int(r["EffectAttributes"] or 0) & 0x40 != 0)

    def auras(rows):
        return [rows[i] for i in sorted(rows) if rows[i][0]]
    raid = {spell: {**usual[spell], **rows} for spell, rows in raid.items()}
    return ({spell: auras(rows) for spell, rows in usual.items() if auras(rows)},
            {spell: max(rows) + 1 for spell, rows in usual.items() if rows},
            {spell: (auras(rows), max(rows) + 1) for spell, rows in raid.items()})


@cache
def by_hand():
    """The spells left to other tests: BY_HAND, those read by their words, and the talents whose share of what their
    class's own spells give is the healing done or raises an enchantment's spell (make_effects.py's MAIN_HEALS and
    spell_shares, its own cases')."""
    imbues = {int(r[f"EffectArg_{i}"]) for r in game.rows("SpellItemEnchantment") for i in range(3)
              if r[f"Effect_{i}"] == str(SPELL)}
    raisers = {int(part.split(":")[0]) for text in game.spell_shares(imbues).values() for part in text.split(";")}
    return BY_HAND | set(read.WORDED) | set(read.SCRIPTS) | set(game.heal_talents()) | raisers


def dealt(spell):
    """Whether the spell changes a value the server knows, by figures a character could have."""
    if spell in by_hand():
        return False
    usual, _, raid = effects()
    found = [e for e in [*usual.get(spell, ()), *raid.get(spell, ((), 0))[0]] if e[0] in KINDS]
    return bool(found) and all(LEAST_SHARE <= e[3] <= MOST_SHARE if e[0] in SHARES else abs(e[3]) <= MOST_POINTS
                               for e in found)


def whole(spells, wanted):
    """Whether all the spells of a thing are dealt, those that change nothing aside: one that isn't would be left over on
    the card, another thing's."""
    return all(s in wanted or s not in by_hand() and not any(e[0] in KINDS for e in effects()[0].get(s, ()))
               for s in spells)


def spells_of(wanted):
    """What each spell's rows say: its effects, and what it asks (server.lua's `asks`)."""
    by_spell, counts, raid = effects()
    flags = {i: game.attributes(i) for i in (0, 2, 8, 5)}

    def by(name, *columns):
        return {int(r["SpellID"]): [int(r[c] or 0) & 0xFFFFFFFF for c in columns] for r in game.rows(name)
                if r.get("DifficultyID", "0") == "0"}
    weapon = by("SpellEquippedItems", "EquippedItemClass", "EquippedItemSubclass", "EquippedItemInvTypes")
    forms = by("SpellShapeshift", "ShapeshiftMask_0", "ShapeshiftMask_1", "ShapeshiftExclude_0", "ShapeshiftExclude_1")
    states = by("SpellAuraRestrictions", "CasterAuraState", "ExcludeCasterAuraState", "CasterAuraSpell",
                "ExcludeCasterAuraSpell", "CasterAuraType", "ExcludeCasterAuraType")
    stacks = by("SpellAuraOptions", "CumulativeAura")
    areas = {int(r["SpellID"]) for r in game.rows("SpellCastingRequirements") if int(r["RequiredAreasID"] or 0)}
    return {s: {"effects": by_spell[s], "count": counts[s], "raid": raid.get(s),
                "flags": [column.get(s, 0) for column in flags.values()],
                "weapon": weapon.get(s), "forms": forms.get(s), "stacks": stacks.get(s, [0])[0],
                "levels": game.levels(s), "area": s in areas or None, "states": any(states.get(s, ())) or None}
            for s in sorted(wanted)}


def sets_of(wanted):
    """Each set whose bonuses are all dealt: the trade it asks and its rank, its spells by so many pieces."""
    sets = defaultdict(list)
    for r in game.rows("ItemSetSpell"):
        sets[int(r["ItemSetID"])].append((int(r["Threshold"] or 0), int(r["SpellID"] or 0)))
    trades = {int(r["ID"]): (int(r["RequiredSkill"] or 0), int(r["RequiredSkillRank"] or 0)) for r in game.rows("ItemSet")}
    return {s: {"trade": trades.get(s, (0, 0)), "spells": sorted(x for x in found if x[1] in wanted)}
            for s, found in sets.items() if whole([spell for _, spell in found], wanted)}


def items_of(wanted, sets):
    """Each weapon, armour and quiver that gives something: its class, its kind, its place, its set (of `sets`, 0 else),
    its spells while worn, its stats' names (make_effects.py's STATS; their amounts are the client's own sum, which no
    table has)."""
    worn = {r["ID"]: int(r["SpellID"] or 0) for r in game.rows("ItemEffect") if r["TriggerType"] == WORN}
    spells = defaultdict(list)
    for r in game.rows("ItemXItemEffect"):
        if worn.get(r["ItemEffectID"]):
            spells[int(r["ItemID"])].append(worn[r["ItemEffectID"]])
    out, kinds = {}, {r["ID"]: r for r in table("Item")}
    for r in table("ItemSparse"):
        item, kind = int(r["ID"]), kinds.get(r["ID"])
        if not kind or kind["ClassID"] not in ("2", "4", "11"):
            continue
        numbers = {int(r[f"StatModifier_bonusStat_{i}"]) for i in range(10)
                   if int(r[f"StatPercentEditor_{i}"] or 0) > 0} - {-1}
        unknown = numbers - set(game.STATS) - set(game.RESISTANCE_STATS)
        assert not unknown, f"item {item} « {r['Display_lang']} »: stats of number {sorted(unknown)} (make_effects.py's STATS)"
        in_set = int(r["ItemSet"] or 0)
        if "Test" in r["Display_lang"] or "TEST" in r["Display_lang"] or not whole(spells.get(item, ()), wanted):
            continue
        own = [s for s in spells.get(item, ()) if s in wanted]
        if own or numbers or in_set in sets:
            stats = sorted(f"ITEM_MOD_{game.STATS[n]}_SHORT" if n in game.STATS
                           else f"RESISTANCE{game.RESISTANCE_STATS[n]}_NAME" for n in numbers)
            out[item] = (int(kind["ClassID"]), int(kind["SubclassID"]), int(kind["InventoryType"] or 0),
                         in_set if in_set in sets else 0, own, stats)
    return out


def enchants_of(wanted):
    """Each enchantment's lines that give something: (3 a spell, 4 a resistance, 5 a stat; which; how much)."""
    out, known = {}, effects()[0]
    for r in game.rows("SpellItemEnchantment"):
        lines = [(int(r[f"Effect_{i}"] or 0), int(r[f"EffectArg_{i}"] or 0), int(r[f"EffectPointsMin_{i}"] or 0))
                 for i in range(3)]
        lines = [line for line in lines if line[0] in (RESISTANCE, STAT) or line[0] == SPELL and line[1] in known]
        if lines and whole([arg for kind, arg, _ in lines if kind == SPELL], wanted):
            lines = [(kind, arg, points) if kind != STAT else
                     (kind, game.STATS.get(arg) or f"RESISTANCE{game.RESISTANCE_STATS[arg]}", points)
                     for kind, arg, points in lines if kind != SPELL or arg in wanted]
            if lines:
                out[int(r["ID"])] = lines
    return out


def talents_of(wanted):
    """Each class's talents, by its mask (1 the warrior's...): (spell, ranks, {effect: (operation, {rank: value})})."""
    masks = defaultdict(set)
    for r in table("SkillLineAbility"):
        masks[int(r["Spell"])].add(int(r["ClassMask"] or 0))
    trees = {r["ID"]: r["TraitTreeID"] for r in table("TraitNode")}
    entries = {r["ID"]: (r["TraitDefinitionID"], int(r["MaxRanks"])) for r in table("TraitNodeEntry")}
    spells = {r["ID"]: int(r["SpellID"] or 0) for r in game.rows("TraitDefinition")}
    curves, points = defaultdict(dict), defaultdict(dict)
    for r in game.rows("CurvePoint"):
        curves[r["CurveID"]][int(float(r["Pos_0"]))] = number(r["Pos_1"])
    for r in game.rows("TraitDefinitionEffectPoints"):
        points[r["TraitDefinitionID"]][int(r["EffectIndex"])] = (int(r["OperationType"]), curves[r["CurveID"]])
    by_tree = defaultdict(list)
    for r in table("TraitNodeXTraitNodeEntry"):
        tree, entry = trees.get(r["TraitNodeID"]), entries.get(r["TraitNodeEntryID"])
        if tree and entry:
            by_tree[tree].append((spells.get(entry[0], 0), entry[1], points.get(entry[0], {})))
    out = {}
    for found in by_tree.values():
        of = Counter(mask for spell, _, _ in found for mask in masks[spell] if mask)
        if len(found) >= BIG_TREE:
            out[of.most_common(1)[0][0]] = sorted((t for t in found if t[0] in wanted), key=lambda t: t[0])
    return out


def raw():
    """{"spells", "items", "enchants", "sets", "talents", "passives", "stealths"}: the tables' own rows; the stealths
    each with the classes that learn it, their mask."""
    wanted = {s for s in effects()[0] if dealt(s)}
    sets, talents = sets_of(wanted), talents_of(wanted)
    taught = {int(r["SpellID"] or 0) for r in game.rows("TraitDefinition")} | {
        s for script in read.SCRIPTS.values() for s in script.get("instead", ())}
    return {"spells": spells_of(wanted), "items": items_of(wanted, sets), "enchants": enchants_of(wanted), "sets": sets,
            "talents": talents, "passives": sorted({
                int(r["Spell"]) for r in table("SkillLineAbility")
                if int(r["Spell"]) in wanted and game.attributes().get(int(r["Spell"]), 0) & PASSIVE} - taught),
            "stealths": sorted((int(r["Spell"]), int(r["ClassMask"] or 0)) for r in table("SkillLineAbility")
                               if int(r["Spell"]) in wanted and int(r["ClassMask"] or 0)
                               and any(e[0] == 16 for e in effects()[0][int(r["Spell"])]))}


def lua(v):
    if v is None or isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return f'"{v}"'
    if isinstance(v, dict):
        return "{" + ",".join(f"{k}={lua(x)}" if isinstance(k, str) else f"[{k}]={lua(x)}" for k, x in v.items()) + "}"
    return "{" + ",".join(lua(x) for x in v) + "}"


def source():
    """The raw rows as the Lua that gives them, kept while the tables, the hotfixes and their readers stay the same."""
    def make():
        # (a table each, read as it is asked for: they are too many for one main chunk's constants)
        lines = ["local raw = {}"]
        for name, value in raw().items():
            if isinstance(value, dict):
                lines.append(f"raw.{name} = {{")
                lines += [f"[{k}]=[[{lua(v)}]]," for k, v in value.items()]
                lines.append("}")
            else:
                lines.append(f"raw.{name} = {lua(value)}")
        return "\n".join([*lines, "return raw"])
    return kept("model", (stamps(game.DB2), files(__file__, game.__file__, game.HOTFIXES, read.__file__,
                                                  game.hotfix.__file__)), make)


def main():
    found = raw()
    print({name: len(v) for name, v in found.items()}, {mask: len(t) for mask, t in found["talents"].items()},
          f"{len(source()) // 1024} KB")


if __name__ == "__main__":
    main()
