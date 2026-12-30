"""What a person has read of the spells' effects, for make_effects.py. The game's data says an effect by a number, which a
program can follow; what its words alone say, or a script of the server's, it can't. Each is read once here, and
make_effects.py stops on one that isn't: a kind of effect nothing reads, a scripted effect whose words give a value, a
condition in the words, words that don't state the figure or say otherwise than the effect. So a new build, or a hotfix,
can bring nothing that goes unnoticed (the research of 2026-12-15: seven talents and thirteen world buffs had been missing
from the cards, none of them said to be).

Each list is held to the game's data too: an entry nothing meets any more stops the build as well.
"""

# The classes' forms by the bit of their number (GetShapeshiftFormID) less one.
CAT, BEAR, DIRE_BEAR, MOONKIN = 1 << 0, 1 << 4, 1 << 7, 1 << 30
BATTLE, DEFENSIVE, BERSERKER = 1 << 16, 1 << 17, 1 << 18
# The main hand's weapon alone (its INVTYPE_WEAPONMAINHAND, 21): the sheet's critical strike is its own.
MAIN_HAND = 1 << 21
AXES, MACES, FISTS, DAGGERS, POLEARMS, STAVES = 1 << 0 | 1 << 1, 1 << 4 | 1 << 5, 1 << 13, 1 << 15, 1 << 6, 1 << 10

# What a spell's words alone ask, the data having no field for it: no pet (Lone Wolf); the stance or the form whose
# passive it is (Defensive, Berserker and Battle Stance's, the bear's threat).
WORDED = {415370: "p:0:0", 7376: f"f:{DEFENSIVE}:0:0:0", 7381: f"f:{BERSERKER}:0:0:0", 21156: f"f:{BATTLE}:0:0:0",
          21178: f"f:{BEAR | DIRE_BEAR}:0:0:0"}
# The words of a spell that counts nowhere in a raid instance (the world buffs').
NOT_IN_RAIDS = "No effect while in a raid instance"

# The auras of the values no figure of the game's stands against, their sources' sum their only figure: the damage by a
# share, the healing done and taken, the damage taken, the threat, the stealth and its detection. A condition missed
# there shows nowhere (the others leave « Autres » on their card): each such permanent bonus whose words hold a
# condition and which needs nothing is read by someone, and stands in READ with what was read; each such buff whose
# aura's words hold one too.
SUMMED = {79, 136, 118, 115, 87, 14, 10, 154, 17}
READ = {
    11083: "the Fire spells' threat alone, its misc's school",
    13958: "the stealth's own level",
    16268: "the other way with Rockbiter in hand: OtherSources.lua's Tried.TalentValue",
    **dict.fromkeys((16902, 16903, 16904, 16905, 16906), "ranks of the original talent, none learnt in Forever"),
    30894: "the detection's own level",
    400014: "a Season of Discovery rune, none in Forever",
    411115: "all the time, more as a bear by another spell",
    428490: "Judgement's alone, its misc no school: counted nowhere",
    1311083: "all the time, more against demons and undead by its second effect, not kept",
    # buffs
    19480: "« as if so many levels higher »: no condition",
    19746: "spells not set back when damaged: no share of the healing taken, its effect worth 0",
    22812: "all the while it lasts; its condition is of the spells' setbacks",
    1217084: "Season of Discovery's, none in Forever: against some zones' enemies alone",
    1218485: "the same, of the rank before",
    1250889: "its detection all the while, the trails when one stands still",
}

# The talents a script of the server's gives the values of: in the data a « dummy » (aura 4), which says a figure and
# nothing of what it changes; the words do. Each by its effect's index: the aura it comes to as the data would write it,
# that aura's misc, what it needs beside what the spell needs (None: nothing), and how its figure is meant (HOW; None: as
# it is). None for an effect of the data's own that the script fills (Predatory Strikes' 99, of 0 points). `instead`: the
# spells of the same name the data still has for each weapon, left out of the passives (their ranks' figures the last's).
HOW = {"percent of the level": 2, "a level": 3, "a hundredth a point of defence past the level's most": 4}
SCRIPTS = {
    # Master of Arms: critical strike with an axe or a polearm, armour ignored with a mace or a staff
    1290261: {0: (290, 0, f"i:2:{AXES | POLEARMS}:{MAIN_HAND}", None),
              1: (280, 0, f"i:2:{MACES | STAVES}:{MAIN_HAND}", None), "instead": (12284,)},
    # Hack and Slash: the same with a dagger or a fist weapon, a mace
    13960: {0: (290, 0, f"i:2:{DAGGERS | FISTS}:{MAIN_HAND}", None),
            1: (280, 0, f"i:2:{1 << 4}:{MAIN_HAND}", None), "instead": (13706,)},
    # Thick Hide: base armour in a form, so much a level and so much a point of defence
    16929: {0: (83, 1, f"f:{CAT | BEAR | DIRE_BEAR | MOONKIN}:0:0:0",
                "a hundredth a point of defence past the level's most"),
            1: (83, 1, f"f:{CAT | BEAR | DIRE_BEAR | MOONKIN}:0:0:0", "a level")},
    # Predatory Strikes: attack power in a form (the spell's own need)
    16972: {0: (99, 0, None, "percent of the level"), 1: None},
    # Feline Swiftness, Heart of the Wild: by the form
    17002: {1: (31, 0, f"f:{CAT}:0:0:0", None)},
    17003: {1: (137, 4, f"f:{BEAR | DIRE_BEAR}:0:0:0", None), 2: (137, 1, f"f:{CAT}:0:0:0", None)},
    # Focused Fire: all damage with a pet there; Demonic Knowledge: the spells' by the level, with a demon
    1223755: {0: (79, 127, "h:0:0", None)},
    412732: {0: (13, 126, "h:0:0", "percent of the level")},
    # The tier 1 sets' « damage done by your spells » against a kind of enemy (aura 59, which is every attack's)
    **{spell: {0: (180, None, None, None)} for spell in (1301073, 1301079, 1301087, 1301092, 1301094)},
}

# The kinds of effect that change no line of the sheet, by why: those met on the spells a player can have (talents,
# passives, the gear's, the buffs of their own spells and items).
IGNORED = {
    "a script's: its words are read (SCRIPTS, ASIDE)": (4, 112, 226),
    "its own abilities changed: cost, time, range, effect, button, another in its place":
        (72, 73, 94, 107, 108, 109, 259, 275, 332, 341, 406, 443, 470, 601),
    "a spell cast at an event or every so often: what it gives is an aura, read as one":
        (23, 42, 86, 227, 231, 395, 428, 468, 495, 542),
    "what ends or shortens a hold, an immunity, a resistance to a mechanic":
        (37, 39, 40, 41, 77, 117, 149, 232, 245, 255),
    "a hold, a fear, a silence, a change of side": (5, 12, 25, 26, 27, 60, 66, 67, 93, 121, 241, 243, 321),
    "health or mana given or taken every few seconds: PERIODIC's, where it is the character's":
        (3, 8, 20, 21, 24, 53, 64, 84, 89),
    "energy's or rage's regeneration (these kinds on mana are read)": (85, 110),
    "the most energy by a share: the pets' only": (132,),
    "a shield, a reflection, damage passed on": (28, 69, 74, 97, 562),
    "damage done back at an event of a fight": (43,),
    "damage against a kind of creature or one at low health, a critical strike's own damage or healing: no line":
        (50, 59, 163, 168, 183, 271, 547),
    "the off hand's share of its damage: in the game's own figure of that hand": (122,),
    "an enemy's chance to hit, a few spells' for a few seconds: no line counts it": (184, 185, 186),
    "one kind of blow taken, the ranged ones": (113,),
    "the threat of critical hits alone, or a share of it all for a while (Fade)": (103, 572),
    "a pet's, on its own sheet": (563,),
    "experience, rest, reputation, gold, craft, durability, flights":
        (139, 156, 200, 291, 338, 349, 386, 388, 447, 620, 656, 657),
    "sight, tracking, languages, looks, size": (1, 19, 44, 45, 56, 61, 75, 76, 106, 120, 151, 152, 244, 260, 299, 635),
    "the invisibility, and a mark that keeps one in sight: no line": (18, 68),
    "a form, a mount, the body in water or the air: what they give is another effect":
        (36, 78, 82, 104, 105, 144, 155, 201, 305, 409, 527),
    "the reach of a blow, combo points, a room's preparation": (153, 215, 311, 560, 668),
}

# The scripted effects whose words give a value, and that are no source of a line: by why. « Read as one »: the spell they
# give is on the character as an aura when it counts, and its own effects are read.
ASIDE = {
    "a figure of some of its own abilities alone": (
        # talents
        11119, 11124, 11170, 17804, 18182, 19572, 23584, 400588, 400624, 408248, 408438, 408498, 408510, 425280, 426065, 440870,
        1223246, 1225139, 1225228, 1309969, 1310076, 1310315, 1310533, 1310905, 1311074, 1316697, 1328548, 1328550, 1328621,
        # passives, sets, worn items: Healthstones, weapon totems, Seal of Fury, one spell's healing or damage, potions
        18692, 18693, 29192, 29193, 1314103, 28809, 1301715, 17619, 27853, 27855, 28847, 28849, 28851, 28854, 28857,
        1307400, 1308939, 1309062, 1322312,
        # buffs: wards, seals, Consecration, soulstones, Dark Sacrifice, a priest's ward, what an item throws
        6143, 8461, 8462, 10177, 28609, 24389, 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293, 21084, 20163, 20419,
        20421, 20422, 20423, 1311649, 1311656, 20116, 20922, 20923, 20924, 26573, 20707, 20762, 20763, 20764, 20765,
        1277324, 1277325, 1277326, 1277327, 1277328, 1277462, 1277634, 1277638, 1277639, 1277640, 11826, 13183, 1251986,
        1254546, 1302066, 1326475),
    "a chance at an event of a fight, the aura it gives read as one": (
        9452, 9799, 11129, 11180, 11185, 12317, 12319, 13983, 14144, 14186, 14892, 15286, 16176, 16256, 16487, 16958, 17793,
        18073, 20127, 20177, 20210, 27811, 29074, 29441, 30160, 415405, 417051, 426316, 431622, 437032, 1223031, 1223987,
        1225214, 1225472, 1310728, 1323967, 1326159, 1329328, 18096, 1260189, 1260201, 1226981, 23686, 27539, 1277872,
        1291698, 1292706, 1293433, 1294477, 1294794, 1300435, 1306676, 1308128, 1309550, 1311505, 1325509),
    "another spell gives it, read as one: the form's passive, the group's aura, the demon's": (
        5487, 9634, 17007, 23785, 24858, 1259918, 1306433, 1307760),
    "the figure another of its effects gives too, or what its words divide it by": (
        415370, 20925, 20927, 20928, 1239570, 1291749, 16268),
    "dead": (20608, 23701, 1225500),
    "in some places, at night, while bleeding: the game's figure has it then, its card « Autres » or a measure": (
        1248688, 1294007, 1293740, 1293741, 1293742, 1293743, 1314784, 1315339),
    "while not moving, the enemies in stealth near": (1250889,),
    "against an enemy at low health": (1306900,),
    "health every few seconds with a pet there (Spirit Bond): no row says it yet": (19578,),
    "Season of Discovery's last items, none in Forever": (
        370831, 1213238, 1213398, 1213405, 1213407, 1213411, 1213967, 1214125, 1214143, 1214155, 1214300, 1215404, 1215508,
        1219073, 1219539, 1219548, 1220514, 1223341, *range(1223348, 1223356), 1223357, 1223367, 1223368,
        *range(1223370, 1223377), *range(1223379, 1223388), 1231417, 1231586, 1231604, 1231612, 1231620, 1231624, 1231681,
        1232103, 1232181, 1232184, 1232322, 1232946, 1234040, 1234318, 1234805, 1235320, 1235351),
}

# The spells whose own sentence says otherwise than the effect it states the figure of (effects_words.py), read by a
# person: by why, the effect kept as the data has it.
SAID_OTHERWISE = {
    "« with melee attacks », the data's kind every weapon's: a ranged card that counts it wrong says so live (Measure.lua)": (
        7597, 7598, 7599, 7600, 9405, 30165),
    "« all attacks », « spells and melee attacks »: the data's kind every critical strike's": (14138, 19370, 19426, 1223082),
    "its aura's words are of an effect it no longer has, its own of this one: the damage taken": (12328,),
    "« 2% » for 2 points, « 15 » for 15 %": (1327736, 1213922),
}

# The permanent bonuses of SUMMED whose words don't state the figure, read by a person: by why.
UNSAID = {
    "no words of its own, the data's figure alone: a form's, Rockbiter's, an enchantment's": (
        3025, 10400, 13418, 13840, 15567, 15568, 15569, 16311, 16312, 16313, 21009, 21178, 24905, 25063, 25070),
    "« Tamed Pet »: the pets', on no character": (
        7000, 17206, 17208, 17209, 17210, 17211, 17212, *range(17214, 17224), 18727, 18728, 18729, 18730),
    "words without it: traps found, Berserker Stance's threat, « increases your effective stealth level »": (
        2836, 7381, 1220707),
}

# The columns of the tables make_effects.py reads that it doesn't, by why: each of the game's is read or stands here, so that
# none that changes a figure goes unnoticed (four had till 2026-12-16: an aura's stacks, an amount at random or by combo
# points, a raid's own figures, the trade a set asks). One with values after it has those alone on what the file keeps:
# another stops the build, to be read.
COLUMNS = {
    "SpellEffect": {
        "how the effect reaches its target, an aura on the character all the same (119 a pet's and its master's)": (
            ("Effect", "6", "27", "35", "65", "119"), "EffectChainTargets", "EffectChainAmplitude", "EffectRadiusIndex_0",
            "EffectRadiusIndex_1", "EffectPos_facing"),
        "what a heal or a blow gains by its caster: no aura kept has one of its own": (
            ("EffectBonusCoefficient", "0", "1"), ("BonusCoefficientFromAP", "0"), ("ResourceCoefficient", "0")),
        "a share of the amount between players, or by a group's size: none kept has one": (
            ("PvpMultiplier", "1"), ("GroupSizeBasePointsCoefficient", "1")),
        "a leech's or a drain's share (Health Funnel's 2.2)": (("EffectAmplitude", "0", "1", "2.20000004768"),),
        "the kind of hold it is; the item it makes": ("EffectMechanic", "EffectItemType"),
        "without a name yet": (("Node__Field_12_0_0_63534_001", "0"),),
    },
    "SpellClassOptions": {"the next spell of a combination": ("ModalNextSpell",)},
    "TraitDefinition": {"its icon": ("OverrideIcon",),
                        "another spell in its place: none": (("OverridesSpellID", "0"), ("VisibleSpellID", "0"))},
    "TraitDefinitionEffectPoints": {},
    "CurvePoint": {"the order of the points and what they were before the levels were squeezed": (
        "OrderIndex", "PosPreSquish_0", "PosPreSquish_1")},
    "TraitNode": {"its place in its tree: the game says who has which talent": (
        "TraitTreeID", "PosX", "PosY", "Type", "Flags", ("TraitSubTreeID", "0"))},
    "TraitNodeXTraitNodeEntry": {"the order of a choice": ("_Index",)},
    "TraitNodeEntry": {"its ranks: the game says them": ("MaxRanks", "NodeEntryType", ("TraitSubTreeID", "0"))},
    "SpellItemEnchantment": {
        "how long it lasts, its charges, its looks, what it costs: the game says what is on an item": (
            "Duration", "Charges", "Flags", "IconFileDataID", "ItemVisual", ("TransmogUseConditionID", "0"), ("TransmogCost", "0")),
        "its points by the item's level, a class, a condition, a skill: none kept has one": (
            ("EffectScalingPoints_0", "0"), ("EffectScalingPoints_1", "0"), ("EffectScalingPoints_2", "0"), ("ScalingClass", "0"),
            ("ScalingClassRestricted", "0"), ("Condition_ID", "0"), ("RequiredSkillID", "0"), ("RequiredSkillRank", "0"),
            ("MinLevel", "0"), ("MaxLevel", "0", "60"), ("ItemSquishEraID", "0"), ("ItemLevel", "1")),
        "the items it can be put on": ("ItemLevelMin", "ItemLevelMax"),
    },
    "ItemSetSpell": {"a specialisation: none": (("ChrSpecID", "0"), ("TraitSubTreeID", "0"))},
    "ItemSet": {"its pieces: the game says each item's set": ("SetFlags", *(f"ItemID_{i}" for i in range(17)))},
    "ItemEffect": {
        "how often and how many times it is used": (
            "LegacySlotIndex", "Charges", "CoolDownMSec", "CategoryCoolDownMSec", "SpellCategoryID"),
        "a condition on who wears it: none of an item's kept": (("ChrSpecializationID", "0"), ("PlayerConditionID", "0")),
    },
    "ItemXItemEffect": {},
    "SpellMisc": {
        "its casting, its looks, its reach, how long it lasts": (
            "CastingTimeIndex", "DurationIndex", "PvPDurationIndex", "RangeIndex", "SchoolMask", "Speed", "LaunchDelay",
            "MinDuration", "SpellIconFileDataID", "ActiveIconFileDataID", "ContentTuningID", "SpellVisualScript",
            "ShowFutureSpellPlayerConditionID", "ActiveSpellVisualScript"),
    },
    "SkillLineAbility": {"who learns it and how: the game says which the character knows": (
        "SkillLine", "MinSkillLineRank", "ClassMask", "SupercedesSpell", "AcquireMethod", "TrivialSkillLineRankHigh",
        "TrivialSkillLineRankLow", "Flags", "NumSkillUps", "UniqueBit", "TradeSkillCategoryID", "SkillupSkillLineID",
        "CharacterPoints_0", "CharacterPoints_1", "RaceMasks_0", "RaceMasks_1")},
    "SpellEquippedItems": {},
    "SpellShapeshift": {"its place on the bar": ("StanceBarOrder",)},
    "SpellLevels": {"a level past which it counts no more: none kept": (("MaxPassiveAuraLevel", "0"),)},
    "SpellAuraOptions": {"the chance, the events and the charges of what it sets off": (
        "ProcCategoryRecovery", "ProcChance", "ProcCharges", "SpellProcsPerMinuteID", "ProcTypeMask_0", "ProcTypeMask_1")},
    "SpellAuraRestrictions": {},
    "SpellCastingRequirements": {
        "asked to use it, no more once it is there": ("FacingCasterFlags", "RequiresSpellFocus"),
        "a reputation, a sight: none kept": (("MinFactionID", "0"), ("MinReputation", "0"), ("RequiredAuraVision", "0")),
    },
    "PlayerExpectedStat": {"the game says each itself (GetCritChanceFromStat, UnitHPPerStamina)": (
        "HPPerStamina", "BaseItemLevel", "CritPerAgility", "SpellCritPerIntellect")},
}

# SpellMisc's flags met on the permanent bonuses that are passive, by their column, each looked at on a spell that has it
# (2026-12-16): none is an amount, two are a condition, which make_effects.py writes (FLAG_NEEDS). Another stops the build.
FLAGS = {0: 0xA98789D0, 1: 0x10020C30, 2: 0x81084105, 3: 0x55180002, 4: 0x2108000, 5: 0x70008, 6: 0x1000, 8: 0x10001020,
         9: 0x4400800, 10: 0x1408000, 11: 0x4000010, 12: 0x8000000, 13: 0x50000002, 14: 0x50, 15: 0x2004}
