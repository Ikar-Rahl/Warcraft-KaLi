"""What UI/Hub/Infos/Stats/Rules.lua takes from the game, held against Blizzard's own files: the character sheet's code
for Forever (Camelot's) and the game's strings. A rule whose `known` is "game" must have its figures here (SAID), found
there at the same values, and every name its `from` gives must be one of Blizzard's. A new build that changes a figure,
or takes it away, says so in hud/tools/run_tests.py's static check « rules ».
"""
import re

from kali import game
from make_icons import global_strings

CAMELOT = game.UI_SOURCE / "AddOns/Blizzard_UIPanels_Game/Camelot"
STATS, SHEET, SKILLS = "PaperDollFrameStats.lua", "PaperDollFrame.lua", "SkillsFrame.lua"
N = r"([\d.]+)"


def at(rule, points):
    """A weapon's rule (WEAPON's miss, dodge, parry) so many points of defence past the skill."""
    base, per, past, then = rule[1], rule[2], rule[3], rule[4]
    return base + points * (then if past and points > past else per)


# (the rule, its figures from Rules.lua's table, the file or the string, where they stand in it[, what theirs make])
SAID = [
    ("POWER_PER_DAMAGE", lambda r: [r[1]], STATS, rf"ATTACK_POWER_MAGIC_NUMBER = {N};"),
    ("PERCENT_PER_DEFENSE", lambda r: [r[1]], STATS, rf"STAT_PER_DEFENSE = {N};"),
    ("PERCENT_PER_DEFENSE", lambda r: [r[1]], SKILLS, rf"GetHitDodgeParryChance\(levelOffset, weaponSkill\)\s+return .*? -{N};"),
    ("STRENGTH_PER_BLOCK", lambda r: [r[1]], STATS, rf"BLOCK_VALUE_PER_STRENGTH = {N};"),
    ("ARMOR_PER_AGILITY", lambda r: [r[1]], STATS, rf"ARMOR_PER_AGILITY = {N};"),
    ("ENEMY", lambda r: [r.miss, r.crit], STATS, rf"BASE_ENEMY_MISS_CHANCE = {N};\s+local BASE_ENEMY_CRIT_CHANCE = {N};"),
    ("ENEMY", lambda r: [r.crushFrom, r.crush[1], r.crush[2]], STATS,
     rf"CRUSHING_BLOW_MIN_SKILL_DIFF = {N};.*?\(skillDiff \* {N}\) - {N}\)"),
    ("NEAR_SPELL_HIT", lambda r: [r[0], r[1], r[2]], STATS, rf"spellMissChances = {{ {N}, {N}, {N}, "),
    ("BOSS_SPELL_HIT", lambda r: [r[1]], STATS, rf"spellMissChances = {{ [\d.]+, [\d.]+, [\d.]+, {N} }}"),
    ("BOSS_SPELL_HIT", lambda r: [r[1]], "CR_DEFAULT_HIT_CAP_TOOLTIP", rf"Raid Bosses.*?{N}%% Spells"),
    ("BOSS_LEVELS", lambda r: [r[1]], STATS, rf'levelDiff == {N}\) then\s+enemyLevel = enemyLevel\.\." / \|T'),
    ("DUAL_MORE", lambda r: [r[1]], SHEET, rf"DUAL_WIELD_HIT_PENALTY = {N};"),
    ("DUAL_MORE", lambda r: [r[1]], "CR_WARRIOR_HIT_CAP_TOOLTIP",
     rf"Raid Bosses.*?{N}%% Melee.*?{N}%% Dual", lambda melee, dual: [dual - melee]),
    ("MOST", lambda r: [r[1]], STATS, rf"return {N} \* resistance / \(casterLevel \* 5\);"),
    ("MOST", lambda r: [r[1]], "ARMOR_MAX_EFFECTIVENESS_TOOLTIP", rf"cannot exceed {N}%%", lambda most: [most / 100]),
    # (the original game's sums, which the game's own texts and tables give too at the points they speak of)
    ("WEAPON", lambda r: [at(r.miss, 15), at(r.miss, 0)], "CR_DEFAULT_HIT_CAP_TOOLTIP",
     rf"Raid Bosses.*?{N}%% Melee.*?Targets/Players.*?{N}%% Melee"),
    ("WEAPON", lambda r: [at(r.dodge, 5 * level) for level in range(4)], STATS,
     r"BASE_ENEMY_DODGE_CHANCE = \{" + "".join(rf"\s+\[{level}\] = {N};" for level in range(4))),
    ("WEAPON", lambda r: [at(r.parry, 15), at(r.parry, 0)], "CR_RANGED_EXPERTISE_TOOLTIP", rf"{N}%% Parry.*?{N}%% Parry"),
    ("BOSS_PARRY", lambda r: [r.figures[1]], "CR_RANGED_EXPERTISE_TOOLTIP", rf"Raid Boss.*?{N}%% Parry"),
    ("BOSS_PARRY", lambda r: [r.figures[2]], "CR_EXPERTISE_TOOLTIP", rf"Raid Boss.*?{N}%% Parry"),
]
# What in a `from` is a name of Blizzard's: a file, a constant or a string, a function.
NAMES = re.compile(r"\b(?:\w+\.lua|[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+|[A-Z][a-z]+\w*(?:[A-Z][a-z]+|_On)\w*)\b")
NOT_NAMES = {"PaperDollFrame"}


def rules(lupa, addons):
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    load = lua.execute("""return function(text)
        local ns = {}
        assert(loadstring(text))("KaLiHUD", ns)
        return ns.RULES
    end""")
    return load((addons / "KaLiHUD/UI/Hub/Infos/Stats/Rules.lua").read_text(encoding="utf-8"))


def problems(lupa, addons):
    """The problems, and how many figures and names were held against Blizzard's files."""
    ours, words = rules(lupa, addons), global_strings("enUS")
    files = {name: (CAMELOT / name).read_text(encoding="utf-8") for name in (STATS, SHEET, SKILLS)}
    found, count, said = [], 0, set()
    for name, figures, where, pattern, *makes in SAID:
        text = files.get(where) or words.get(where)
        there = re.search(pattern, text or "", re.S)
        if not there:
            found.append(f"rules: {name}: {where} no longer says it: read it again")
            continue
        theirs = [float(x) for x in there.groups()]
        theirs = makes[0](*theirs) if makes else theirs
        mine = figures(ours[name])
        count += len(theirs)
        said.add(name)
        if len(mine) != len(theirs) or any(abs(a - b) > 1e-6 for a, b in zip(mine, theirs)):
            found.append(f"rules: {name}: {mine} where {where} says {theirs}")
    for name, rule in ours.items():
        if rule.known != "game":
            continue
        if name not in said:
            found.append(f"rules: {name} says the game says it, and nothing here holds it against the game (SAID)")
        for cited in NAMES.findall(rule["from"]):
            count += 1
            if cited not in words and not any(cited in text for text in files.values()) and not (CAMELOT / cited).exists():
                found.append(f"rules: {name}: {cited} isn't a name of Blizzard's")
    return found, count
