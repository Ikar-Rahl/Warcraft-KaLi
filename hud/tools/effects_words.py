"""What the game's own sentences say of a spell's effect, against how make_effects.py reads it. The data says an effect by
numbers, a kind and a misc, and the meaning of each number is ours, taken from the original game's servers; the spell's
description says the same in English, where the figure stands (« $s1 »). So for each effect that has one, its sentence is
asked six things: does it name the value the effect is counted in (« Strength », « attack power », « threat »); is the
figure a share where the kind is one (« % »); does it raise or lower as its sign does; are the schools it names the
misc's; the creatures; and the attacks it names « with » the ones it counts for (« with Wands »: the mage's talent had
counted for every spell, Ikar 2026-12-15).

A sentence that says otherwise is read by a person, and stands in effects_read.py's SAID_OTHERWISE with the reason, or
the build stops. Of the build 71427's 2,500 such sentences, 13 spells' say otherwise.
"""
import re

ATTRIBUTES = ("strength", "agility", "stamina", "intell", "spirit")
SCHOOLS = {1: "physical", 2: "holy", 4: "fire", 8: "nature", 16: "frost", 32: "shadow", 64: "arcane"}
CREATURES = {1: "beast", 2: "dragonkin", 4: "demon", 8: "elemental", 16: "giant", 32: "undead", 64: "humanoid",
             128: "critter", 256: "mechanical"}
RATINGS = {2: "defense", 3: "dodge", 4: "parry", 5: "block", 6: "hit", 7: "hit", 8: "hit", 9: "crit", 10: "crit", 11: "crit",
           18: "haste|speed", 19: "haste|speed", 20: "haste|speed", 24: "expertise|dodged or parried"}
SKILLS = (r"skill|defense|fishing|mining|herb|skinning|lockpicking|combat|swords|axes|maces|daggers|bows|guns|staves|polearms|"
          r"fist|wands|thrown")
POWER, SPEED, MOVES, HEAL = "attack power", r"speed|haste|faster|time", r"speed|mov|slow|run|swim", "heal"
# The words that name each kind's value; those whose misc says which, a function of it.
NAMES = {
    **dict.fromkeys((99, 102, 124, 131, 166, 167, 580, 598), POWER),
    **dict.fromkeys((268, 280, 466, 674), "armor"), **dict.fromkeys((83, 101, 142), "armor|resist"),
    123: r"resist|armor|pierc|penetrat", 22: lambda misc: "armor" if misc == 1 else "armor|resist" if misc & 1 else "resist",
    **dict.fromkeys((30, 98), SKILLS),
    **dict.fromkeys((34, 133, 230, 250), "health|hit points"), **dict.fromkeys((35, 178, 418), "mana|rage|energy"),
    **dict.fromkeys((13, 174, 317), "damage|spell"), **dict.fromkeys((14, 15, 59, 79, 87, 180), "damage"),
    **dict.fromkeys((115, 118, 135, 136, 175), HEAL),
    **dict.fromkeys((54, 55), r"\bhit\b|miss"), **dict.fromkeys((52, 57, 290), "crit"),
    49: "dodge", 47: "parry", 51: "block", 274: "block", 272: "block|absorbed by your shield",
    **dict.fromkeys((9, 65, 140, 192, 193, 216, 319, 342, 557), SPEED),
    **dict.fromkeys((85, 110, 134), "mana"), **dict.fromkeys((88, 116, 161), "health|regenerat"),
    **dict.fromkeys((31, 32, 33, 58, 129, 130, 171, 172), MOVES), 240: "expertise|dodged or parried", 10: "threat",
    154: "stealth", 17: r"stealth|detect|\bsee\b",
    29: lambda misc: "stats|attributes" + (f"|{ATTRIBUTES[misc]}" if misc >= 0 else ""),
    80: lambda misc: "stats|attributes" + (f"|{ATTRIBUTES[misc]}" if misc >= 0 else ""),
    137: lambda misc: "|".join(["stats|attributes"] + [w for i, w in enumerate(ATTRIBUTES) if misc & 1 << i]),
    189: lambda misc: "|".join(w for cr, w in RATINGS.items() if misc & 1 << cr - 1),
}
# The kinds whose figure is a share, in percent; the others points. The combat ratings' either, « +14 », « 1% ».
SHARES = {9, 10, 31, 32, 33, 47, 49, 51, 52, 54, 55, 57, 58, 65, 79, 80, 87, 88, 101, 110, 116, 118, 129, 130, 133, 134, 136,
          137, 140, 142, 166, 167, 171, 172, 174, 175, 178, 192, 193, 216, 240, 268, 272, 280, 290, 317, 319, 342, 466, 557,
          580, 598}
EITHER = {189}
OF_SCHOOLS, OF_CREATURES = {10, 13, 14, 22, 79, 83, 87, 101, 123, 142}, {102, 131, 180}
# The attacks a kind counts for, the addon's own (UI/Hub/Infos/Stats/Base.lua's SOURCES): m melee, r ranged, s spells.
ATTACKS = {**dict.fromkeys((9, 99, 166, 319, 598), "m"), **dict.fromkeys((124, 140, 167, 557, 580), "r"),
           **dict.fromkeys((55, 57, 65, 216), "s"), **dict.fromkeys((52, 54, 192, 342), "mr"),
           **dict.fromkeys((193, 290), "mrs")}
DAMAGE = 79
RANGED_WEAPONS, ANY_MELEE = (2, 3, 16, 18, 19), 173555

UP = re.compile(r"\b(increas\w*|improv\w*|rais\w*|gain\w*|restor\w*|additional|faster|grants?|adds?|regenerat\w*|higher|more)\b"
                r"|\+\s?\$", re.I)
DOWN = re.compile(r"\b(reduc\w*|decreas\w*|lower\w*|slow\w*|less|los\w*|drain\w*|penalty)\b", re.I)
# What the sheet counts the other way: the time between two attacks or of a cast, the chance to be dodged or seen; the
# penetration, the resistance taken off.
TURNED = re.compile(r"time between|casting time (?:of|by|increased)|dodged or parried|enemies have to detect|piercing", re.I)
WITH = re.compile(r"\b(?:with|of your|your|all)\s+((?:all |your |non-|an? |the |equipped |currently |and |or |off[- ]hand |two-handed "
                  r"|one-handed |melee |ranged |magic |harmful |spells and |,)*)(attacks|weapons?|wands?|spells|shots)\b", re.I)
FIGURE = re.compile(r"\$(?:\{[^}]*\}|[\w/;]+)(?:\.\d)?%?")
VERB = re.compile(r"\b(?:increas(?:es?|ing)|reduc(?:es?|ing)|decreas(?:es?|ing)|improv(?:es?|ing)|lower(?:s|ing)?|rais(?:es?|ing)|"
                  r"slow(?:s|ing))\b", re.I)


def sentences(text):
    """A text's sentences, its aura's after its own; of a branch (« $?s12792[...][...] ») what it says without."""
    text = re.sub(r"\$\?[^\[\]]*\[([^\[\]]*)\]\[([^\[\]]*)\]", lambda x: x[2] or x[1], text)
    return [s for s in re.split(r"(?<=[.;!])\s+|\|\|", text) if s.strip()]


def placed(spell, index):
    """Where a sentence writes an effect's figure: $s1, $m1, $/10;s1, ${$s1/5}."""
    return re.compile(rf"\$(?:\{{[^}}]*?)?(?:[/*]-?\d+;)?\$?(?:{spell})?[swmMSWoO]{index + 1}(?!\d)")


def clause(sentence, at, end):
    """The part of a sentence a figure is in, and what of it stands before the figure: from the last verb that raises or
    lowers, else what follows the figure before it; to a comma, or to what the next figure is of."""
    before = max([0] + [x.end() for x in FIGURE.finditer(sentence[:at])])
    verbs, first = list(VERB.finditer(sentence[before:at])), re.search(r", | and ", sentence[before:at])
    start = before + (verbs[-1].start() if verbs else first.end() if before and first else 0)
    then = FIGURE.search(sentence[end:])
    after = re.search(r", | and " if then else r", ", sentence[end:end + then.start() if then else None])
    return sentence[start:end + (after.start() if after else then.start() if then else len(sentence))], sentence[start:at]


def needed(need):
    """The attacks a weapon a spell needs makes, as the addon's (OtherSources.lua's Tried.AttacksOf)."""
    found = re.search(r"(?:^|;)i:2:(\d+)", need)
    mask = int(found[1]) if found else 0
    if not mask:
        return "mrs"
    melee = mask
    for kind in RANGED_WEAPONS:
        melee &= ~(1 << kind)
    return "r" if not melee else "mrs" if melee != mask else "ms" if mask == ANY_MELEE else "m"


def counted_for(kind, misc, need, buff):
    """The attacks an effect counts for; a buff's the game's to say, whatever it needs."""
    attacks = ATTACKS.get(kind, "")
    if kind == DAMAGE:
        # (a wand's shot is of a magic school)
        attacks = ("mr" if misc & 1 else "") + ("rs" if misc & ~1 else "")
    return set(attacks) if buff else set(attacks) & set(needed(need))


def attacks_said(sentence):
    """The attacks a sentence says a figure is for, « with melee attacks », « with Wands »; none where it says none."""
    if re.search("spells and attacks|attacks and spells", sentence, re.I):
        return {"m", "r", "s"}
    out = set()
    for kinds, what in WITH.findall(sentence):
        kinds, what = kinds.lower(), what.lower()
        if what.startswith("wand") or "ranged" in kinds or what.startswith("shot"):
            out.add("r")
        if re.search("melee|hand", kinds):
            out.add("m")
        if what.startswith("spell") or re.search("spell|magic", kinds):
            out.add("s")
        if what.startswith("attack") and not re.search("melee|ranged|hand|spell|magic", kinds):
            out |= {"m", "r"}
    return out


def disagreements(spell, parts, text, buff):
    """Where the sentences of one spell (`text`) say otherwise than its effects as they are read (`parts`: kind, misc, index,
    the figure as written, what it needs to count): a line each. `buff` an aura the game applies, its needs no matter."""
    out = []
    for kind, misc, index, fixed, need in parts:
        pattern = placed(spell, index)
        told = [(s, x) for s in sentences(text) for x in [pattern.search(s)] if x]
        if not told:
            continue
        what = f"{kind}:{misc}, {fixed}"

        def say(why, s):
            out.append(f"its words {why} ({what}): {s.strip()[:220]}")
        name = NAMES[kind](misc) if callable(NAMES[kind]) else NAMES[kind]
        if not any(re.search(name, s, re.I) for s, _ in told):
            say("don't name the value", told[0][0])
            continue
        same = [(k, m) for k, m, _, f, _ in parts if f == fixed]
        for s, x in told:
            near, before = clause(s, x.start(), x.end())
            value = re.match(r"-?[\d.]+", fixed)
            if value and not float(value[0]):
                continue
            share = re.match((r"[^}]*\}" if "{" in x[0] else "") + r"(?:\.\d)?\s?%(?! of your level)", s[x.end():]) is not None
            if share != (kind in SHARES) and kind not in EITHER:
                say("say a share" if share else "say points", s)
            ups = [y.start() for y in UP.finditer(s[:x.end()])]
            downs = [y.start() for y in DOWN.finditer(s[:x.end()])]
            if value and float(value[0]) and (ups or downs):
                raises = max(ups or [-1]) > max(downs or [-1])
                turned = TURNED.search(before) is not None
                if (raises != turned) != (float(value[0]) > 0):
                    say("raise it" if raises else "lower it", s)
            if kind in OF_SCHOOLS:
                said = {k for k, w in SCHOOLS.items() if k > 1 and re.search(rf"\b{w}\b", near, re.I)}
                mine = {k for k in SCHOOLS if k > 1 and any(m & k for n, m in same if n == kind)}
                if said and said != mine:
                    say("name other schools", s)
            if kind in OF_CREATURES:
                said = {k for k, w in CREATURES.items() if re.search(rf"\b{w}", s, re.I)}
                if said != {k for k in CREATURES if misc & k}:
                    say("name other creatures", s)
            if kind in ATTACKS or kind == DAMAGE:
                said, mine = attacks_said(near), counted_for(kind, misc, need, buff)
                others = {a for k, m in same for a in counted_for(k, m, "", True)}
                if said and not (mine <= said and said <= mine | others):
                    say("say attacks it isn't counted for, or not those it is, " + "".join(sorted(said)) + " for "
                        + "".join(sorted(mine)), s)
    return out
