"""What each spell's auras change among the character sheet's attributes, from Forever's game data (DB2 SpellEffect),
for the attributes' tooltips to name each change's source (UI/Hub/Infos/Stats/; Ikar 2026-11-16: "there is no
list of modificators on each, from where the +10 or -2 come from", "I don't see the effect of my elixirs and buffs";
2026-11-17: "Can we extend to include all sources?"). Writes Data/Effects.lua.

Kept: a spell's effects on its difficulty 0 that apply an aura of one of these kinds (the game's own numbers):
29 an attribute by points, 80 an attribute's base by a share (their misc the attribute's index from 0, -1 all), 137
an attribute by a share, written with its second misc, a mask of the attributes, 0 all, as the modern server reads it
(TrinityCore's HandleModTotalPercentStat: its first misc is 0 on eighteen spells of other attributes, Heart of the
Wild's intellect, Lightning Reflexes' agility; the review of 2026-11-20); 99 and 124 the melee and ranged attack power by points, 166 and 167 by a share; 674 the armour
by points (its misc 1); 22 the armour or resistances by points, 101 by a share (its misc a mask of the schools, 1 the
armour, 2 holy to 64 arcane); 30 and 98 a skill by points (its misc the skill line, SkillLine's: defence's 95 for
its attribute, every other for the skills' own tooltips, UI/Hub/Infos/Skills.lua; Ikar 2026-11-18: "for fishing, I
see only bonus +5, not the source");
34, 230 and 250 the health by points, 133 by a share; 35 a power by points (its misc the power's kind, 0 mana); 13
the damage by points (its misc its schools: the spells', and the weapons' physical, which the weapons' lines follow
under the pointer, Ikar 2026-11-26: "Everything should follow, every, single, line"), 79 by a share (the same misc),
135 their healing; 123 the targets' resistances (the spell penetration, its points below 0), on one magic school at least; 54
and 55 the chance to hit with weapons and spells, 52 and 57 to strike critically with them, 290 with both, 49 to
dodge, 47 to parry, 51 to block, by points of a percent; the haste by a share, each kind its attacks' (Ikar
2026-11-19: "the haste value seems doubled": one buff's melee and ranged haste are two effects, not twice the
haste): 319 the melee one, 140 the ranged one, 192 and 342 both, 65 and 216 the spells', 193 all three; 189 a combat
rating by points (its misc a mask of the ratings, the bit of the game's CR_ number less one: kept with one the sheet
shows, defence, dodge, parry, block, hit, critical strike, haste or expertise); 85 the mana in five seconds (its misc
0), 110 and 134 its regeneration by a share, the second while casting (their misc 0, mana); 142 the armour's or the resistances'
base by a share (its misc the schools, as 22's); the speed by a share (the original server's rule): 31, 129 and 171
running, 32, 130 and 172 mounted, 58 swimming, 33 lowered. The full review of 2026-11-20 (Ikar: "Do a full review of
the characteristic and it calculation"), each kind checked against the spells this build has of it: 240 the
expertise by points of a percent; 83 the armour's or resistances' base by points (misc as 22's); 123 on the armour
too (misc 1: armour ignored, the armour penetration); 174 and 175 the spells' damage and healing by a share of an
attribute, written with the attribute as its misc (174's own misc the schools, kept on all six magic ones, its second
the attribute; 175's the attribute); 317 the spell power by a share. 598 the melee attack power by a share
of an attribute (its misc the attribute's index from 0): the shaman's Mental Dexterity, of the intellect (Ikar
2026-11-21: "dexteriter mental seem not to be shown in attack power"), Cat Form's of the agility; 580 the ranged one's, the
hunter's Careful Aim with both (2026-12-15: the shaman's, 598 alone, gives its ranged attack power nothing).
The review of every kind left out, the same day (Ikar: "review all others"): 9 the melee attack speed by a share (Juju
Flurry), 557 the ranged one (the quivers' and ammo pouches' « Hâte »), 466 the armour from items by a share, where the
spell has no 142 (the bear's and moonkin's forms and Toughness have both, the same share: two debuffs, « Brèche
furieuse » and « Condamnation à mort », have it alone), 178 a power's most by a share (its misc the power's kind: the gnome's Expansive Mind).
The health's regeneration, once it had a value of its own (Ikar 2026-11-21: "health regen ?"): 161 the health in five
seconds, in a fight or not (Demon Skin and Armor, the Troll's Blood elixirs, items' « Rend x points de vie »), 88 its
regeneration out of a fight by a share (Pure Water, Rage, Drain Life's -100 %); 116, the share kept in a fight
(Combat Endurance, the troll's Regeneration), since the regeneration's card has a column for a fight (Ikar 2026-11-23:
"A, a table, and everything per 5s"). The block value, once it had a card (the same day): 274 by points (« Augmente de
x la valeur de blocage de votre bouclier »), 272 by a share.
The others change nothing the sheet's values show: spells' modifiers, procs, damage done or taken, against a creature
kind, threat, crowd control. 593, the
chance to be dodged and parried lowered (sets' « Expertise augmentée »), left out: whether the game's expertise holds it
isn't known.
For each: its index among the spell's effects and its place among the spell's auras, since the game's aura data
(AuraData's points) may number either way, with the spell's count of each, which tells them apart in game; and its
points as the data gives them where they're the aura's own whoever casts it (no points by level, no scaling), for when
the game gives none.

The sources that aren't auras on the player (Ikar 2026-11-17, "all sources"), from the same data:
- TALENT_POINTS: a talent's value at each of its ranks (Forever's talents are trait nodes: TraitDefinition's spell,
  TraitDefinitionEffectPoints' curve for an effect, CurvePoint's rank and value), the game giving no points for a
  talent; "<effect index>:<operation, 0 set, 1 multiply>:<rank 1's>,<rank 2's>,...".
- ENCHANTS: what an enchantment on an item gives (SpellItemEnchantment): a stat by the game's own name for it, the
  part between ITEM_MOD_ and _SHORT that C_Item.GetItemStats keys an item's by ("STRENGTH:7"), a resistance by its
  RESISTANCE<n>_NAME ("RESISTANCE2:10"), the armour as an item's bonus armour ("EXTRA_ARMOR:24"), an empty amount
  where the game scales it to the item's level; or the spell it puts on its wearer ("s:12345"), kept in EFFECTS.
- SPELL_SHARES: such a spell whose points a talent raises by a share (aura 108, its first misc an effect's points; the
  talent's class codes, SpellClassOptions', taking the spell in): Elemental Weapons on Rockbiter. The talent's share by
  rank in TALENT_POINTS, which keeps these talents too.
- ITEM_SETS: the spells a set gives from so many of its pieces worn (ItemSetSpell), "<pieces>:<spell>;...".
- ITEM_SPELLS: an item's own spells while it's worn, its « Équipé : » lines (ItemXItemEffect's ItemEffect, on equip:
  trigger 1), kept in EFFECTS, "<spell>;...". C_Item.GetItemStats gives an item's stats, not those (Ikar 2026-11-19,
  of the review's 186 such bonuses that nothing named: "They shoudl show").
- ITEM_USES: the spells an item puts on whoever uses it (the same tables, on use: trigger 0), kept in EFFECTS: an
  elixir's, a scroll's, a flask's. What the card kept open tries when one is under the pointer (Ikar 2026-11-19:
  "update with a different color on an item, talent, consumable hover"). A meal's buff isn't its use's own spell:
  eating is, which gives the buff after a while by one of its effects (SpellEffect's EffectTriggerSpell); the spells
  a use gives rise to that way are followed, twice at most, and kept with it (Ikar, of meals said not to work: "wait,
  why meal does not work ?").
- PASSIVES: the race's and class's passive spells (SkillLineAbility's, SpellMisc's passive attribute) kept in EFFECTS,
  talents' left out: the game says which the character knows (C_SpellBook.IsSpellKnown).
- EFFECT_NEEDS: what one of those spells needs to count, not being an aura the game applies (SpellEquippedItems,
  SpellShapeshift): "i:<item class>:<subclass mask>" a weapon or armour of a kind worn (a weapon specialisation, a
  shield), ":<inventory types>" after it for the off hand's alone (Furious Precision), "f:<forms mask>:<forms mask
  past 32>:<forms left out>:<past 32>" a form (or none of some), "p:0:0" no pet (Lone Wolf), "a:0:0" never of itself,
  only where the game has it on the character as an aura (Ikar 2026-12-15, after the wand's +13 %: "any other mistake
  like that ?"): a talent one casts (Mortal Strike's -50 % of healing is its victim's, Bestial Wrath's +50 % the
  pet's, Death Wish's +20 % its 30 seconds'), an effect on another than its wearer, an item's bonus in some zones alone
  (« In a Forest or Grassland area... », SpellCastingRequirements); from the data's flags (FLAG_NEEDS), "o:0:0" outdoors
  alone and "b:0:0" not in a battleground. What only its words say is held by READ, below.
- SET_NEEDS: what a set asks beside its pieces, a trade's skill at a rank, "s:<skill line>:<rank>" (ItemSet's
  RequiredSkill: the Bloodvine's, of a tailor at 300).
- STACKS: the spells whose points are one stack's (SpellAuraOptions' CumulativeAura, 286 of them: Sunder Armor), as many
  times as the aura has stacks where the game gives none of its figures.
- IN_DIFFICULTY: a spell's figures in an instance of another difficulty (SpellEffect's DifficultyID: 11 spells in the
  raids of 40), in place of its EFFECTS' there.
- BASE_MANA: a class's base mana by level, what its mana stands on before the intellect (PlayerExpectedStat's, the
  game's own; Ikar 2026-11-21, of the bases: "what is the logic from 24 to 40 ? same for everything"). The game's
  data has no such table of the attributes or the health: the server sends their sum.

- HIDDEN_PARTS: the hidden auras a visible one's text names, each by the start of its line in each language: the
  camp's « Avantages du camp » 1229741 and its benefits (Ikar 2026-11-22: "we see it in avantages de feux de camps").
  The client gives addons none of them (GetPlayerAuraBySpellID: nothing for any, Ikar's fish bowl's included, Ikar's
  check of the same day). But it writes each one's line, "$?a<spell>[<line>][]" in the visible one's text, in that
  aura's tooltip while the character has it (C_TooltipInfo.GetUnitBuffByAuraInstanceID: « Bocal à poisson :
  augmentation de toutes les caractéristiques de 8 %. », the same check). Its figures there are the aura's own
  ("$<spell>w<n>"), which can be less than the data's: each effect's `w` says which of them is its. The camp's mana
  well among them since 2026-11-23, its `every` the seconds between two of its gains: the game's regeneration figure
  doesn't count it, so the card says it on top (Ikar: "the mana regen do not takeinto account buff camp, why ?").
- XP_BONUSES: the spells that change the experience gained, from creatures (aura 200) and from quests (291), with the
  data's figures; XP_PARTS, those of them hidden, by the visible aura whose tooltip writes their line, as
  HIDDEN_PARTS (a meal's « Bien nourri » writes « Expérience gagnée en éliminant des adversaires augmentée de 5 % »).
  The XP bar's tooltip lists them (Ikar 2026-11-23: "the xp bar shoudl also have all the bonuses listed (and the
  total) this include any buff to xp, sleeping bag, rewsted, camp, food etc.").
- PERIODIC: what an aura gives by itself every few seconds, which the game's regeneration figures don't count (the
  review of 2026-11-23: Blessing of Wisdom, Mana Spring Totem, Mana Tide and the soups give mana so, as the camp's
  well, and no card said it): 24 mana (its misc 0), 8 health, 20 a share of the most health, each with its period;
  84 the health in 5 s while eating. Its points as EFFECTS' (none where they grow with the caster's power: a HoT's).
  An item used counts its own (ITEM_USES): a meal tried on a card kept open.
- REP_BONUSES: the spells that change the reputation gained (Ikar 2026-11-23: "Reputation bonuses to the rep bar"):
  156 with every faction (the human's Diplomacy), 190 with one, its misc the faction (Cenarion Favor).

- SCRIPTED: a visible buff whose effects a script of the server's gives by a hidden one (the world buffs, Savage Roar):
  its own in the data are « dummies », figures of nothing; the hidden one's, of the same name, say what each changes, and
  the visible one's points how much.
- PART_NEEDS: what one effect of a spell needs, beside EFFECT_NEEDS' for the whole of it (a talent's critical strike with
  an axe, its armour ignored with a mace): "r:0:0" not in a raid instance, "h:0:0" a pet there, the others the same.

- UNSTATED: the spells whose English description doesn't state their figure as it is (« significantly increase your run
  speed », « ${$s1/5} », a drink's whole over its time), or not for everyone. The addon holds every other set's, enchantment's, item's and
  passive's figure against the game's own description of it, live, hotfixes in it (UI/Hub/Infos/Stats/Words.lua).

What a person has read stands in hud/tools/effects_read.py: the talents a script gives the values of (SCRIPTS), and what is
left out with its reason. The build stops on what isn't there: on each spell a player can have (its talents, passives, sets,
enchantments, gear, the buffs of its own spells and items), each kind of effect is kept here or in IGNORED, each « dummy »
whose words give a value in SCRIPTS or ASIDE, each figure no figure of the game's stands against in the spell's own words or
in UNSAID, each condition in the words of one such, a buff's too, in READ, each sentence that says otherwise than the effect
it states the figure of (hud/tools/effects_words.py) in SAID_OTHERWISE (the research of 2026-12-15). And every column of
each table it reads is read, or in COLUMNS with what it says and why that changes nothing here; every flag a spell of
these has, in FLAGS the same; and the game's flag of a weapon's bonus that counts for more than its blows
(MORE_THAN_ITS_BLOWS) agrees with how the addon counts it, on a ranged weapon's shots alone or on the spells too. Each
of these stops is tried on a game of a few spells of its own: hud/tools/effects_cases.py.

The values are the build's with the game's live hotfixes over them (tools/kali/hotfix.py), kept in
hud/tools/hotfixes.json so that the file is the same until they are taken anew: --hotfixes.

The tables beyond SpellEffect, SkillLine and SkillLineAbility come from wago.tools: --fetch downloads those missing
into the reference copies' db2 folder for this build, the Spell table in each language HIDDEN_PARTS speaks.

Run with: python -I hud/tools/make_effects.py [--fetch] [--hotfixes]; it says what differs from the file it replaces.
"""
import csv
import datetime
import functools
import re
import sys
import urllib.request
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "hud/tools"))
from effects_read import (ASIDE, COLUMNS, FLAGS, HOW, IGNORED, NOT_IN_RAIDS, READ, SAID_OTHERWISE,  # noqa: E402
                          SCRIPTS, SUMMED, UNSAID, WORDED)
from effects_words import disagreements  # noqa: E402
from kali import hotfix  # noqa: E402
from kali.art import BUILD  # noqa: E402
from kali.paths import REFERENCE  # noqa: E402

ADDON = ROOT / "hud/addon/KaLiHUD"
TARGET = ADDON / "Data/Effects.lua"
DB2 = REFERENCE / "db2" / BUILD
# The game's live hotfixes over the build's tables, as last taken (--hotfixes), and where their cache is downloaded.
HOTFIXES, CACHES = ROOT / "hud/tools/hotfixes.json", ROOT / "tools/.cache/hotfixes"
# What is read of each table: its rows have nothing else, and a hotfix of nothing else is kept.
READS = {
    "SpellEffect": ("ID", "SpellID", "DifficultyID", "EffectIndex", "EffectAura", "EffectMiscValue_0", "EffectMiscValue_1",
                    "EffectBasePointsF", "EffectRealPointsPerLevel", "ScalingClass", "Coefficient",
                    "EffectSpellClassMask_0", "EffectSpellClassMask_1", "EffectSpellClassMask_2",
                    "EffectSpellClassMask_3", "ImplicitTarget_0", "ImplicitTarget_1", "EffectTriggerSpell",
                    "EffectAuraPeriod", "EffectPointsPerResource", "Variance", "EffectAttributes"),
    "SpellClassOptions": ("ID", "SpellID", "SpellClassSet", "SpellClassMask_0", "SpellClassMask_1", "SpellClassMask_2",
                          "SpellClassMask_3"),
    "TraitDefinition": ("ID", "SpellID"),
    "TraitDefinitionEffectPoints": ("ID", "TraitDefinitionID", "EffectIndex", "CurveID", "OperationType"),
    "CurvePoint": ("ID", "CurveID", "Pos_0", "Pos_1"),
    "TraitNode": ("ID",),
    "TraitNodeXTraitNodeEntry": ("ID", "TraitNodeID", "TraitNodeEntryID"),
    "TraitNodeEntry": ("ID", "TraitDefinitionID"),
    "SpellItemEnchantment": ("ID", "Name_lang", "Effect_0", "Effect_1", "Effect_2", "EffectArg_0", "EffectArg_1",
                             "EffectArg_2", "EffectPointsMin_0", "EffectPointsMin_1", "EffectPointsMin_2"),
    "ItemSetSpell": ("ID", "SpellID", "ItemSetID", "Threshold"),
    "ItemSet": ("ID", "RequiredSkill", "RequiredSkillRank"),
    "ItemEffect": ("ID", "SpellID", "TriggerType"),
    "ItemXItemEffect": ("ID", "ItemEffectID", "ItemID"),
    "SpellMisc": ("ID", "SpellID", "DifficultyID", *(f"Attributes_{i}" for i in range(17))),
    "SkillLineAbility": ("ID", "Spell"),
    "SpellEquippedItems": ("ID", "SpellID", "EquippedItemClass", "EquippedItemSubclass", "EquippedItemInvTypes"),
    "SpellShapeshift": ("ID", "SpellID", "ShapeshiftMask_0", "ShapeshiftMask_1", "ShapeshiftExclude_0",
                        "ShapeshiftExclude_1"),
    "SpellLevels": ("ID", "SpellID", "DifficultyID", "SpellLevel", "BaseLevel", "MaxLevel"),
    "SpellAuraOptions": ("ID", "SpellID", "DifficultyID", "CumulativeAura"),
    "SpellAuraRestrictions": ("ID", "SpellID", "DifficultyID", *(
        f"{who}Aura{what}" for who in ("Caster", "Target", "ExcludeCaster", "ExcludeTarget")
        for what in ("State", "Spell", "Type"))),
    "SpellCastingRequirements": ("ID", "SpellID", "RequiredAreasID"),
    "PlayerExpectedStat": ("ID", "ClassID", "ContentSetID", "Level", "BaseMana"),
    "Spell": ("ID", "Description_lang", "AuraDescription_lang"),
    "SpellName": ("ID", "Name_lang"),
    "SkillLine": ("ID", "DisplayName_lang"),
}
# The tables read for their words alone, no column of theirs a figure.
WORDS = {"Spell", "SpellName", "SkillLine"}
# (as the hotfixes' file keeps it: taken for other columns, they would lack these)
READ_OF = {table: list(columns) for table, columns in READS.items()}
DEFENSE = 95
ARMOR_AND_SCHOOLS = 1 | 2 | 4 | 8 | 16 | 32 | 64
MAGIC = 2 | 4 | 8 | 16 | 32 | 64
ANY = {133, 135, 34, 230, 250, 54, 55, 52, 57, 290, 49, 47, 51, 319, 192, 140, 342, 65, 216, 193, 31, 129, 33, 171,
       32, 130, 172, 58, 240, 317, 9, 557, 466, 178, 161, 88, 116, 272, 274,
       # the healing taken, 118 by a share, 115 by points on each heal (Ikar 2026-11-24: "add the healing taken"); the
       # healing done by a share, 136 (Power Infusion), with the talents of HEAL_TALENTS
       118, 115, 136,
       # the panel of 2026-11-26 (Ikar: "add the threat and damage reduction", "add camo", "add epine", "a whole row
       # maybe for attack againt a type"): 10 the threat by a share (its misc the schools), 87 the damage taken by a
       # share and 14 by points (the same misc), 15 the damage done back to who strikes (thorns, spikes), 154 the
       # stealth's level and 17 its detection, 102 and 131 the melee and ranged attack power against a creature type
       # (its misc a mask of the types), 180 the spells' damage against one
       10, 87, 14, 15, 154, 17, 102, 131, 180}
# The classes' main heals, by their first rank, under their class's number in SpellClassOptions (6 the priest's, 7 the
# druid's, 11 the shaman's, 10 the paladin's): a talent that raises healing by a share (108, on the amount, misc 0, or
# over time, 22) counts as healing done (136) when its effects' spell codes take in every one of them (Ikar 2026-11-24:
# "heal power should count only when it affect all spels. Or the main spells at least"): Spiritual Healing,
# Purification, Gift of Nature, Healing Light; not those of one spell (Improved Renew) or some (Twin Disciplines).
MAIN_HEALS = {6: (2050, 2054, 2060, 2061, 139, 596), 7: (5185, 8936, 774, 740), 11: (331, 8004, 1064),
              10: (635, 19750)}
HEAL_SHARE, HEALING_DONE = 108, 136
# The stealth itself, whose own spells give 5 points a level, and what raises its level, 5 points one too.
STEALTH, STEALTH_LEVEL = 16, 154
# The combat ratings the sheet shows a value of, as aura 189's mask has them: the bit of the game's CR_ number less
# one (defence 2, dodge 3, parry 4, block 5, hit 6 to 8, critical strike 9 to 11, haste 18 to 20, expertise 24: the
# tier 1 sets' four pieces of a tank).
RATINGS = sum(1 << (cr - 1) for cr in (2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 18, 19, 20, 24))
# The tables this needs from wago.tools, beyond those the family's tools already keep.
FETCHED = ("SpellItemEnchantment", "ItemSetSpell", "ItemSet", "SpellMisc", "SpellEquippedItems", "SpellShapeshift",
           "TraitDefinition", "TraitDefinitionEffectPoints", "CurvePoint", "SpellLevels", "PlayerExpectedStat",
           "SpellClassOptions", "SpellCastingRequirements", "SpellAuraOptions", "SpellAuraRestrictions", "TraitNode",
           "TraitNodeEntry", "TraitNodeXTraitNodeEntry")
# The classes by the game's number (ChrClasses), as UnitClass names them.
CLASS_FILES = {1: "WARRIOR", 2: "PALADIN", 3: "HUNTER", 4: "ROGUE", 5: "PRIEST", 7: "SHAMAN", 8: "MAGE", 9: "WARLOCK",
               11: "DRUID"}
# SpellMisc's Attributes_0: a passive spell (SPELL_ATTR0_PASSIVE); its Attributes_2: one that counts out of any form
# too, whatever forms it names (SPELL_ATTR2_NOT_NEED_SHAPESHIFT).
PASSIVE, NO_FORM_TOO = 0x40, 0x80000
# SpellMisc's flags that are a condition of a permanent bonus, by their column, as EFFECT_NEEDS says each: outdoors alone
# (SPELL_ATTR0_ONLY_OUTDOORS: a set's speed in a druid's forms), not in a battleground (two talents').
FLAG_NEEDS = {(0, 0x8000): "o:0:0", (8, 0x10000000): "b:0:0"}
# SpellEffect's EffectAttributes of an effect that counts once, whatever the stacks of its aura.
ONCE = 0x40
# What a spell or an effect needs, as the addon reads it (UI/Hub/Infos/Stats/OtherSources.lua's Tried.Met).
NEED = re.compile(r"[ifphrasob]:\d+:\d+(:\d+){0,2}")
# SpellEffect's ImplicitTarget_0 of an effect on who has the spell (0 none said); those on another alone: the pet, an
# enemy, the enemies of an area, a creature near (an area's second target 15, its enemies).
OWN_TARGETS, CASTER = {0, 1}, "1"
OTHERS, AREA, ENEMIES = {5, 6, 16, 28, 38}, 22, 15
# SpellEquippedItems' EquippedItemInvTypes of the off hand's weapons (INVTYPE_WEAPONOFFHAND, 22).
OFF_HAND = 1 << 22
# A condition in a spell's words (SUMMED, READ).
CONDITION = re.compile(r"\b(while|when|whenever|if|only|with|during|after|areas?|against|until)\b", re.I)
# A value of the sheet in a sentence of a spell's words; the auras that are a script's, « dummies »; Season of Discovery's
# spells, which Forever's data still has.
VALUE = re.compile(r"armor|attack power|critical|\bcrit\b|dodge|parry|block|\bhit\b|haste|speed|damage|healing|threat|"
                   r"stealth|health|\bmana\b|spirit|intellect|stamina|strength|agility|resist|defense|expertise|"
                   r"penetrat|spell power|stats|attributes", re.I)
DUMMIES = {4, 112, 226}
SEASON, SEASON_NAME = range(400000, 480000), re.compile(r"S0?3\b")
# SpellMisc's Attributes_0: an aura the client shows no one, addons included (SPELL_ATTR0_DO_NOT_DISPLAY).
HIDDEN = 0x80
# The auras of the experience gained, from creatures and from quests; a power gained every few seconds by itself.
XP_KILLS, XP_QUESTS, ENERGIZE = 200, 291, 24
# What an aura gives by itself every few seconds (PERIODIC): mana (24, misc 0), health (8), a share of the most health
# (20), eating's health in 5 s (84, its period the server's own five seconds).
PERIODIC_KINDS, EATING, EATING_PERIOD = {24, 8, 20, 84}, 84, 5000
# The auras of the reputation gained: with every faction, with one (its misc).
REP_ALL, REP_ONE = 156, 190
# The languages the addon speaks, for HIDDEN_PARTS' lines: the Spell table in each (Spell.csv the English one's).
LANGUAGES = ("enUS", "frFR", "deDE", "esES", "esMX")
# An item's stats by the game's number (the ItemModType the item and enchantment tables use), each by its name in
# ITEM_MOD_<name>_SHORT, the key C_Item.GetItemStats gives it; the resistances by RESISTANCE<school>_NAME's school. Those
# from 83 on are Forever's own, told by the items that have them (a two-handed mace's 91, Drakestone's 137): the damage of
# a school in the schools' order, a weapon's skill (the two-handed ones, then the others by the alphabet), a trade's, a
# school's resistance pierced, and what counts against a kind of creature, the attack power's then the spells' damage. An
# enchantment of another number stops the build: those from 84 on had been passed over in silence till 2026-12-16 (the
# gloves' « Holy Damage +20 », three of them, and Baleflame's fire pierced).
WEAPON_SKILLS = ("TWOHANDED_AXES", "TWOHANDED_MACES", "TWOHANDED_SWORDS", "AXES", "BOWS", "CROSSBOWS", "DAGGERS", "DUAL_WIELD",
                 "FIST_WEAPONS", "GUNS", "MACES", "POLEARMS", "STAVES", "SWORDS", "THROWN", "WANDS")
AGAINST = ("HUMANOID", "ELEMENTAL", "DEMON", "UNDEAD", "DRAGONKIN", "GIANT", "BEAST", "MECHANICAL")
STATS = {
    0: "MANA", 1: "HEALTH", 3: "AGILITY", 4: "STRENGTH", 5: "INTELLECT", 6: "SPIRIT", 7: "STAMINA",
    12: "DEFENSE_SKILL_RATING", 13: "DODGE_RATING", 14: "PARRY_RATING", 15: "BLOCK_RATING", 31: "HIT_RATING",
    32: "CRIT_RATING", 35: "RESILIENCE_RATING", 36: "HASTE_RATING", 37: "EXPERTISE_RATING", 38: "ATTACK_POWER",
    39: "RANGED_ATTACK_POWER", 41: "SPELL_HEALING_DONE", 42: "SPELL_DAMAGE_DONE", 43: "MANA_REGENERATION",
    44: "ARMOR_PENETRATION_RATING", 45: "SPELL_POWER", 46: "HEALTH_REGEN", 47: "SPELL_PENETRATION",
    48: "BLOCK_VALUE", 50: "EXTRA_ARMOR",
    **{83 + i: f"{school}_DAMAGE_DONE" for i, school in enumerate(("PHYSICAL", "HOLY", "FIRE", "NATURE", "FROST", "SHADOW",
                                                                  "ARCANE"))},
    **{90 + i: skill for i, skill in enumerate(WEAPON_SKILLS)},
    112: "HERBALISM", 113: "MINING", 114: "SKINNING", 115: "COOKING", 117: "FISHING",
    119: "FIRE_PENETRATION", 121: "FROST_PENETRATION", 124: "SPELL_RESISTANCE_ALL_SCHOOLS",
    **{125 + i: f"ATTACK_POWER_VS_{kind}" for i, kind in enumerate(AGAINST)},
    **{133 + i: f"SPELL_DAMAGE_VS_{kind}" for i, kind in enumerate(AGAINST)},
}
RESISTANCE_STATS = {51: 2, 52: 4, 53: 1, 54: 5, 55: 3, 56: 6}
# Each number's word in the enchantments' English names, where one names it: the list above checked against the
# game's own data, as the defence's skill line is.
STAT_WORDS = {3: "Agility", 4: "Strength", 5: "Intellect", 6: "Spirit", 7: "Stamina", 12: "Defense", 13: "Dodge",
              32: "Critical", 38: "Attack Power", 0: "Mana", 1: "Health", 51: "Fire Resistance",
              52: "Frost Resistance", 54: "Shadow Resistance", 55: "Nature Resistance", 56: "Arcane Resistance",
              84: "Holy Damage", 86: "Nature Damage", 89: "Arcane Damage", 114: "Skinning"}
# The kinds an enchantment's effect can be that aren't read here: what it does at a blow or once used, its weapon's own
# damage (the game's figure of it holds it).
ENCHANT_ASIDE = {1: "a spell at a blow", 2: "its weapon's damage", 7: "a spell of its use"}
SCHOOL_WORDS = {0: "Armor", 1: "Holy", 2: "Fire", 3: "Nature", 4: "Frost", 5: "Shadow", 6: "Arcane"}


def spell_table(lang):
    """The Spell table's file in a language, the English one's without its name."""
    return "Spell" if lang == "enUS" else f"Spell.{lang}"


def fetch():
    """The tables missing from the reference copies, downloaded for this build."""
    DB2.mkdir(parents=True, exist_ok=True)
    wanted = [(table, table, "") for table in FETCHED]
    wanted += [(spell_table(lang), "Spell", "" if lang == "enUS" else f"&locale={lang}") for lang in LANGUAGES]
    for name, table, locale in wanted:
        path = DB2 / f"{name}.csv"
        if not path.exists():
            url = f"https://wago.tools/db2/{table}/csv?build={BUILD}{locale}"
            # (a client's name, as kali/art.py's: the site refuses Python's own, 403)
            req = urllib.request.Request(url, headers={"User-Agent": "wow-addon-testbench"})
            with urllib.request.urlopen(req, timeout=120) as r:
                path.write_bytes(r.read())
            print(f"fetched: {name}")


def take_hotfixes():
    """The game's live hotfixes of this build, taken anew and kept (HOTFIXES): what they change of what is read."""
    build = int(BUILD.split(".")[-1])
    found = hotfix.caches(build, CACHES)
    if not found:
        sys.exit(f"no hotfix cache of build {build}, the mirror's nor the client's")
    tables = {table: reads for table, reads in READS.items() if (DB2 / f"{table}.csv").exists()}
    kept = hotfix.changes(found[-1], DB2, tables)
    hotfix.keep(HOTFIXES, {"taken": str(datetime.date.today()), "reads": READ_OF, **kept})
    live_hotfixes.cache_clear()
    rows.cache_clear()


@functools.cache
def live_hotfixes():
    """The hotfixes kept, this build's and of what is read now, or none."""
    kept = hotfix.load(HOTFIXES)
    if kept and (kept["build"] != int(BUILD.split(".")[-1]) or kept["reads"] != READ_OF):
        sys.exit(f"{HOTFIXES} is of build {kept['build']} or of other columns: run python -I hud/tools/make_effects.py "
                 "--hotfixes")
    return kept


@functools.cache
def rows(table):
    """A table's rows, what is read of them alone (READS), the hotfixes over them; read once, no caller writes in them."""
    path = DB2 / f"{table}.csv"
    if not path.exists():
        sys.exit(f"{path} is missing: run python -I hud/tools/make_effects.py --fetch")
    with open(path, encoding="utf-8", newline="") as f:
        lines = csv.reader(f)
        head = next(lines)
        at = [(name, head.index(name)) for name in READS[table.split(".")[0]]]
        found = [{name: line[i] for name, i in at} for line in lines]
    return hotfix.overlaid(live_hotfixes(), table, found)


@functools.cache
def attributes(column=0):
    """Each spell's flags of one column (SpellMisc's Attributes_<n>)."""
    return {int(r["SpellID"]): int(r[f"Attributes_{column}"] or 0) & 0xFFFFFFFF for r in rows("SpellMisc")
            if r["DifficultyID"] in ("", "0")}


@functools.cache
def formless():
    """The spells that count out of any form too (NO_FORM_TOO)."""
    return {s for s, flags in attributes(2).items() if flags & NO_FORM_TOO}


@functools.cache
def by_spell():
    """Each spell's effects (of its difficulty 0), in order."""
    out = defaultdict(list)
    for r in rows("SpellEffect"):
        if r["DifficultyID"] == "0":
            out[int(r["SpellID"])].append(r)
    for found in out.values():
        found.sort(key=lambda r: int(r["EffectIndex"]))
    return out


@functools.cache
def words():
    """Each spell's words in English, its own and its aura's."""
    return {int(r["ID"]): " ".join(f"{r['Description_lang']} || {r['AuraDescription_lang']}".split()) for r in rows("Spell")}


@functools.cache
def names():
    """Each spell's name in French (the one language the reference copies have it in)."""
    return {int(r["ID"]): r["Name_lang"] for r in rows("SpellName.frFR")}


def kind_of(aura, points):
    """An effect's kind as the file has it: what takes points off the stealth itself (the Touch of Zanzil's -50) is the
    stealth's level's, a change of the line; the stealth taken, above 0, stays the stealth, what the line's total
    stands on. Any other its own."""
    aura = int(aura)
    return STEALTH_LEVEL if aura == STEALTH and float(points or 0) < 0 else aura


def kept(aura, misc, second=0):
    """Whether an aura of this kind on this misc (and its second) changes one of the sheet's attributes or a skill the
    tooltips name sources of."""
    if aura in (29, 80, 137):
        return -1 <= misc <= 4
    if aura in (99, 124, 166, 167):
        return True
    if aura == 674:
        return misc == 1
    if aura in (22, 83, 101, 142):
        return misc & ARMOR_AND_SCHOOLS != 0
    if aura in (30, 98):
        return misc > 0
    if aura in (13, 79):
        return misc & (MAGIC | 1) != 0
    if aura == 123:
        return misc & (MAGIC | 1) != 0
    if aura == 280:
        # the armour ignored by a share (Serrated Blades, Weapon Mastery): named on the armour penetration's card
        return True
    if aura == 174:
        return misc & MAGIC == MAGIC and 0 <= second <= 4
    if aura in (175, 598, 580, 268):
        # (268 the armour by a share of an attribute: the mage's Arcane Resilience)
        return 0 <= misc <= 4
    if aura in (35, 418):
        # (418 the same on this build's newer spells: the Flask of Distilled Wisdom's 2,000 mana)
        return True
    if aura in (85, 110, 134, STEALTH):
        return misc == 0
    if aura == 189:
        return misc & RATINGS != 0
    return aura in ANY


_LEVELS = {}


def levels(spell):
    """A spell's levels (SpellLevels): the level it is of, the lowest and the highest its caster's counts at (0: none);
    (0, 0, 0) for a spell with none."""
    if not _LEVELS:
        for r in rows("SpellLevels"):
            if r["DifficultyID"] == "0":
                _LEVELS[int(r["SpellID"])] = (int(r["SpellLevel"] or 0), int(r["BaseLevel"] or 0),
                                              int(r["MaxLevel"] or 0))
    return _LEVELS.get(spell, (0, 0, 0))


def fixed(row):
    """The effect's points as the data gives them, when they're the aura's own whoever casts it; else "". A 0 written
    "0": a blank is a figure missing, which the card marks, and 0 points are none (the audit of 2026-11-19: Berserker
    Stance's attack power, 0, was marked as unknown). Points that grow with the caster's level written as their sum,
    "<base>@<a level's>,<spell's level>,<lowest>,<highest>": the server's, base + a level's × (the caster's level held
    between lowest and highest, less the spell's), its product cut to a whole; the card works it out at the
    character's (Ikar 2026-11-19: "questio nmark shoudl be present only when there is a question. And the description
    should give an answer"; a druid's forms, a shaman's Rockbiter, checked: Dire Bear Form 120 + 3 a level from 40,
    180 at 60, 3 a level as the original game's)."""
    per = float(row["EffectRealPointsPerLevel"] or 0)
    # (its points by its caster's scaling, at random, or by the combo points spent: no one's to know but the game)
    if row["ScalingClass"] not in ("", "0") or any(
            float(row[c] or 0) for c in ("Coefficient", "Variance", "EffectPointsPerResource")):
        return ""
    v = float(row["EffectBasePointsF"] or 0)
    if per != 0:
        spell_level, lowest, highest = levels(int(row["SpellID"]))
        return f"{number(v) or 0}@{number(per)},{spell_level},{lowest},{highest}"
    return "0" if v == 0 else number(v)


def number(v):
    """A value as the file writes it: whole without its point, else as Python writes it; "" for 0."""
    return "" if v == 0 else (str(int(v)) if v == int(v) else repr(v))


def heal_talents():
    """The talents whose healing share takes in all their class's main heals (MAIN_HEALS): each one's effect kept as
    the healing done's, its share on the amount first."""
    def masks(r, prefix):
        return [int(r[f"{prefix}{i}"] or 0) & 0xFFFFFFFF for i in range(4)]
    options = {int(r["SpellID"]): (int(r["SpellClassSet"]), masks(r, "SpellClassMask_"))
               for r in rows("SpellClassOptions")}
    talents = {int(d["SpellID"] or 0) for d in rows("TraitDefinition")}
    shares = defaultdict(list)
    for r in rows("SpellEffect"):
        if (r["DifficultyID"] == "0" and r["EffectAura"] == str(HEAL_SHARE) and r["EffectMiscValue_0"] in ("0", "22")
                and int(r["SpellID"]) in talents):
            shares[int(r["SpellID"])].append(r)
    out = {}
    for spell, found in sorted(shares.items()):
        main = MAIN_HEALS.get(options.get(spell, (None,))[0])
        codes = [masks(r, "EffectSpellClassMask_") for r in found]

        def covered(heal, codes=codes):
            own = options.get(heal)
            return own is not None and any(any(a & b for a, b in zip(code, own[1])) for code in codes)
        if main and all(covered(heal) for heal in main):
            first = min(found, key=lambda r: (r["EffectMiscValue_0"] != "0", int(r["EffectIndex"])))
            out[spell] = int(first["EffectIndex"])
    return out


# A spell modifier's operations on an effect's points (aura 108, a share; its first misc SpellModOp's): the first
# effect's, the second's, the third's (PointsIndex0 to 2), every effect's (Points).
POINTS_OPS = {3: "0", 12: "1", 23: "2", 8: "*"}
SPELL_SHARE, SPELL_POINTS = 108, 107


def spell_shares(imbues, aura=SPELL_SHARE):
    """The talents that raise an enchantment's spell's points by a share (aura 108 on them, the talent's class codes
    taking the spell in): Elemental Weapons on Rockbiter, 7 % a rank (Ikar 2026-11-28: "Check talents. Some raise
    rockbitter values."; the probe: 193 at level 28, 203 at 29, the data's 161.4 and 169.5 by 1.2). By the spell,
    "<talent>:<its effect index raised, * every one>:<the talent's effect index>;...". Or by so many points (`aura`
    107: Feral Instinct on Prowl)."""
    def masks(r, prefix):
        return [int(r[f"{prefix}{i}"] or 0) & 0xFFFFFFFF for i in range(4)]
    options = {int(r["SpellID"]): (int(r["SpellClassSet"]), masks(r, "SpellClassMask_"))
               for r in rows("SpellClassOptions")}
    talents = {int(d["SpellID"] or 0) for d in rows("TraitDefinition")}
    out = defaultdict(set)
    for r in rows("SpellEffect"):
        spell, op = int(r["SpellID"]), int(r["EffectMiscValue_0"] or 0)
        if (r["DifficultyID"] != "0" or r["EffectAura"] != str(aura) or op not in POINTS_OPS
                or spell not in talents):
            continue
        code, kind = masks(r, "EffectSpellClassMask_"), options.get(spell, (None,))[0]
        for imbue in imbues:
            own = options.get(imbue)
            if own and own[0] == kind and any(a & b for a, b in zip(code, own[1])):
                out[imbue].add(f"{spell}:{POINTS_OPS[op]}:{r['EffectIndex']}")
    return {spell: ";".join(sorted(found)) for spell, found in sorted(out.items())}


def effects():
    """Each spell with an effect kept: its effects' count, its auras' count, and those effects."""
    skills = {row["ID"]: row["DisplayName_lang"] for row in rows("SkillLine.frFR")}
    assert skills.get(str(DEFENSE)) == "Défense", f"skill {DEFENSE} isn't defence in {BUILD}: {skills.get(str(DEFENSE))}"
    healers = heal_talents()
    out = {spell: effects_of(spell, found, healers) for spell, found in sorted(by_spell().items())}
    return {spell: text for spell, text in out.items() if text}


def effects_of(spell, found, healers):
    """What one spell's effects (`found`, its rows) change of the sheet, as EFFECTS has it; "" for nothing."""
    auras = [r for r in found if r["EffectAura"] != "0"]
    script = SCRIPTS.get(spell, {})
    missing = {i for i in script if i != "instead"} - {int(r["EffectIndex"]) for r in auras}
    assert not missing, f"spell {spell} has no effect {sorted(missing)} in {BUILD} (effects_read.py's SCRIPTS)"
    parts, given = [], {}
    for place, r in enumerate(auras):
        aura, misc = kind_of(r["EffectAura"], r["EffectBasePointsF"]), int(r["EffectMiscValue_0"] or 0)
        second = int(r["EffectMiscValue_1"] or 0)
        if int(r["EffectIndex"]) in script:
            # (a scripted talent's: what its words say it comes to, its own misc where none is given)
            said = script[int(r["EffectIndex"])]
            if said:
                parts.append(f"{said[0]}:{misc if said[1] is None else said[1]}:{r['EffectIndex']}:{place}:{fixed(r)}")
            continue
        if aura == HEAL_SHARE and healers.get(spell) == int(r["EffectIndex"]):
            # (a healing talent that takes in its class's main heals: as the healing done's, on every school)
            parts.append(f"{HEALING_DONE}:127:{r['EffectIndex']}:{place}:{fixed(r)}")
            continue
        # (466 beside a 142 of the same spell its twin, the same share: the forms', Toughness'; alone on two
        # debuffs only)
        twin = aura == 466 and any(x["EffectAura"] == "142" for x in auras)
        if kept(aura, misc, second) and not twin:
            # (174's attribute is its second misc, its first the schools, all of them; 137's attributes its
            # second, a mask, 0 all)
            if aura == 174:
                misc = second
            elif aura == 137:
                misc = second or 31
            # (the same effect for its caster and for its target, once on each of them: Power Infusion's since the
            # hotfix of 2026-12, « the Priest and their target »; a toast's)
            target = r["ImplicitTarget_0"]
            met = given.setdefault((aura, misc, fixed(r)), target)
            if met == target or CASTER not in (met, target):
                parts.append(f"{aura}:{misc}:{r['EffectIndex']}:{place}:{fixed(r)}")
    if not parts:
        return ""
    return f"{max(int(r['EffectIndex']) for r in found) + 1},{len(auras)};" + ";".join(parts)


def in_difficulties(found):
    """The spells whose effects are others in an instance of some difficulty (SpellEffect's rows of it, over those of
    none): { "<difficulty>:<spell>": its text there, "" for nothing }."""
    own = defaultdict(dict)
    for r in rows("SpellEffect"):
        if r["DifficultyID"] != "0":
            own[int(r["DifficultyID"]), int(r["SpellID"])][int(r["EffectIndex"])] = r
    out, healers = {}, heal_talents()
    for (difficulty, spell), changed in sorted(own.items()):
        whole = {int(r["EffectIndex"]): r for r in by_spell().get(spell, [])} | changed
        text = effects_of(spell, [whole[i] for i in sorted(whole)], healers)
        if text != found.get(spell, ""):
            out[f"{difficulty}:{spell}"] = text
    return out


def stacking(spells):
    """Those of these spells that add up on a character, one stack's points as many times as there are stacks
    (SpellAuraOptions' CumulativeAura): Sunder Armor's five."""
    by = {int(r["SpellID"]): int(r["CumulativeAura"] or 0) for r in rows("SpellAuraOptions") if r["DifficultyID"] == "0"}
    out = []
    for spell in sorted(spells):
        if by.get(spell, 0) > 1:
            once = [int(r["EffectAttributes"] or 0) & ONCE != 0 for r in by_spell()[spell]
                    if kept(kind_of(r["EffectAura"], r["EffectBasePointsF"]), int(r["EffectMiscValue_0"] or 0),
                            int(r["EffectMiscValue_1"] or 0))]
            assert not any(once) or all(once), f"spell {spell}: an effect adds up and another doesn't"
            if not any(once):
                out.append(spell)
    return out


def in_a_tree():
    """The talents' definitions a talent tree shows: Blizzard leaves a changed talent's old one in the tables beside the
    new (build 71427: the hunter's Lightning Reflexes at 0 a rank, the rogue's dodge at 2, 4, 6 for 1 to 5)."""
    nodes = {r["ID"] for r in rows("TraitNode")}
    entries = {r["TraitNodeEntryID"] for r in rows("TraitNodeXTraitNodeEntry") if r["TraitNodeID"] in nodes}
    return {r["TraitDefinitionID"] for r in rows("TraitNodeEntry") if r["ID"] in entries}


def talent_points(kept_spells):
    """Each talent's spell kept, its values by rank: effect index, operation, the curve's values from rank 1; by the
    definition its tree shows, another's where none does. A scripted talent's operation how its figure is meant (HOW)."""
    curves = defaultdict(list)
    for r in rows("CurvePoint"):
        curves[r["CurveID"]].append((float(r["Pos_0"]), float(r["Pos_1"])))
    by_definition = defaultdict(list)
    for r in rows("TraitDefinitionEffectPoints"):
        by_definition[r["TraitDefinitionID"]].append(r)
    out, talents, shown = {}, set(), in_a_tree()
    for d in sorted(rows("TraitDefinition"), key=lambda d: d["ID"] not in shown):
        spell = int(d["SpellID"] or 0)
        if not spell:
            continue
        talents.add(spell)
        if spell not in kept_spells:
            continue
        parts = []
        for p in sorted(by_definition.get(d["ID"], []), key=lambda p: int(p["EffectIndex"])):
            points = sorted(curves.get(p["CurveID"], []))
            ranks = [v for rank, v in points if rank >= 1]
            script = SCRIPTS.get(spell, {}).get(int(p["EffectIndex"]))
            if ranks:
                how = HOW[script[3]] if script and script[3] else p["OperationType"]
                parts.append(f"{p['EffectIndex']}:{how}:" + ",".join(number(v) or "0" for v in ranks))
        if parts and spell not in out:
            out[spell] = ";".join(parts)
    return out, talents


def enchants(kept_spells):
    """Each enchantment that gives a sheet's value: its stats by the game's names, a resistance, its spells."""
    found = defaultdict(set)
    names = {}
    out = {}
    for r in rows("SpellItemEnchantment"):
        parts = []
        for i in range(3):
            kind, arg = int(r[f"Effect_{i}"] or 0), int(r[f"EffectArg_{i}"] or 0)
            points = number(float(r[f"EffectPointsMin_{i}"] or 0))
            assert kind in (0, 3, 4, 5) or kind in ENCHANT_ASIDE, \
                f"enchantment {r['ID']} « {r['Name_lang']} »: an effect of kind {kind} (ENCHANT_ASIDE)"
            if kind == 5:
                assert arg in STATS or arg in RESISTANCE_STATS, \
                    f"enchantment {r['ID']} « {r['Name_lang']} »: a stat of number {arg} (STATS)"
                parts.append(f"{STATS[arg]}:{points}" if arg in STATS else f"RESISTANCE{RESISTANCE_STATS[arg]}:{points}")
                found[arg].add(r["Name_lang"])
            elif kind == 4:
                parts.append(f"EXTRA_ARMOR:{points}" if arg == 0 else f"RESISTANCE{arg}:{points}")
                found[("school", arg)].add(r["Name_lang"])
            elif kind == 3 and arg in kept_spells:
                parts.append(f"s:{arg}")
        if parts:
            out[int(r["ID"])] = ";".join(parts)
            names[int(r["ID"])] = r["Name_lang"]
    # The stats' numbers checked against the enchantments' own English names
    for arg, word in STAT_WORDS.items():
        if arg in found:
            assert any(word in n for n in found[arg]), f"stat {arg} isn't {word} in {BUILD}: {sorted(found[arg])[:5]}"
    for school, word in SCHOOL_WORDS.items():
        if ("school", school) in found:
            assert any(word in n for n in found[("school", school)]), \
                f"school {school} isn't {word} in {BUILD}: {sorted(found[('school', school)])[:5]}"
    return dict(sorted(out.items()))


def set_needs(sets):
    """What a set asks of its wearer beside its pieces (ItemSet's RequiredSkill): the Bloodvine's three for a tailor of
    300 alone."""
    return {int(r["ID"]): f"s:{r['RequiredSkill']}:{r['RequiredSkillRank']}" for r in rows("ItemSet")
            if int(r["RequiredSkill"] or 0) and int(r["ID"]) in sets}


def item_sets(kept_spells):
    """Each set whose pieces give a sheet's value: the pieces needed and the spell, fewest first."""
    out = defaultdict(list)
    for r in rows("ItemSetSpell"):
        spell = int(r["SpellID"] or 0)
        if spell in kept_spells:
            out[int(r["ItemSetID"])].append((int(r["Threshold"] or 0), spell))
    return {s: ";".join(f"{n}:{spell}" for n, spell in sorted(set(v))) for s, v in sorted(out.items())}


@functools.cache
def triggered():
    """Each spell's effects' other spells (EffectTriggerSpell)."""
    out = defaultdict(set)
    for spell, found in by_spell().items():
        out[spell] = {int(r["EffectTriggerSpell"]) for r in found if int(r["EffectTriggerSpell"] or 0)}
    return out


def reached_from(spells, gives):
    """These spells with those they give rise to, two steps away at most."""
    reached, edge = set(spells), set(spells)
    for _ in range(2):
        edge = {t for s in edge for t in gives.get(s, ())} - reached
        reached |= edge
    return reached


def item_effects(trigger):
    """Each item's own spells of a trigger: 1 while it's worn, 0 once used."""
    on = {int(r["ID"]): int(r["SpellID"] or 0) for r in rows("ItemEffect") if r["TriggerType"] == trigger}
    out = defaultdict(set)
    for r in rows("ItemXItemEffect"):
        spell = on.get(int(r["ItemEffectID"]))
        if spell:
            out[int(r["ItemID"])].add(spell)
    return out


def item_spells(kept_spells, trigger="1", twins=None):
    """Each item whose own spells while worn (or, trigger 0, once used) give a sheet's value, by item. A use's spell
    with those it gives rise to (a meal's buff, by the eating's periodic effect), two steps away at most, and the hidden
    ones of a scripted buff among them (`twins`)."""
    gives = triggered() if trigger == "0" else {}
    out = defaultdict(set)
    for item, spells in item_effects(trigger).items():
        reached = reached_from(spells, gives)
        reached |= {twins[s][0] for s in reached if s in (twins or {})}
        out[item] = reached & set(kept_spells)
    return {i: ";".join(str(spell) for spell in sorted(v)) for i, v in sorted(out.items()) if v}


def learnt():
    """The spells a class or a race learns."""
    return {int(r["Spell"]) for r in rows("SkillLineAbility")}


def passives(kept_spells, talents):
    """The passive spells a race or a class learns, kept, talents' left out, and what a scripted one's (SCRIPTS) has for
    each weapon: its figures are the talent's, by rank."""
    passive = {s for s, a in attributes().items() if a & PASSIVE}
    instead = {s for script in SCRIPTS.values() for s in script.get("instead", ())}
    assert instead <= passive, f"effects_read.py's SCRIPTS: {sorted(instead - passive)} no passive spells in {BUILD}"
    return sorted((passive & learnt() & set(kept_spells)) - talents - instead)


def halves(known):
    """The hidden half of a passive, a form or a stance the spellbook shows, by the game's own names, « Rapidité
    (passif) » of « Rapidité »: what a row names in its place (Ikar 2026-12-30: "the icon for elfe rapiditer is wrong,
    also, why it write rapiditer passif passif ?"). The one spell learnt of that name."""
    said, out = names(), {}

    def plain(spell):
        return said.get(spell, "").replace("’", "'")
    for spell in known:
        whole = re.sub(r"\s*\(passi[fv]\w*\)$", "", plain(spell), flags=re.IGNORECASE)
        if whole != plain(spell):
            shown = sorted(s for s in learnt() if plain(s) == whole)
            assert len(shown) == 1, f"passive {spell} « {plain(spell)} »: {shown} named « {whole} » in {BUILD}, not one"
            out[spell] = shown[0]
    return out


def stealths(found):
    """The stealth a class can take, each rank of it (the rogues' and the druids'), kept with its points: what a
    character's whole stealth stands on while none is on (Ikar 2026-12-30: "why can't we just show total camo level ?";
    not a race's, Shadowmeld: "no need for night elves."). A class's spell has a code of its own among its spells
    (SpellClassOptions' masks): Shadowmeld and the pets' have none."""
    coded = {int(r["SpellID"]) for r in rows("SpellClassOptions")
             if any(int(r[f"SpellClassMask_{i}"] or 0) for i in range(4))}
    return sorted(s for s in learnt() & coded & set(found)
                  if any(p.startswith(f"{STEALTH}:") for p in found[s].split(";")[1:]))


def stealth_adds(hides, found):
    """The talents that add points to a class's stealth itself, by its spell, as spell_shares writes them: the druids'
    Feral Instinct on Prowl, 5 a rank (« comme si vous aviez gagné 1 niveau »). The rogues' own is a level's (154)."""
    def own(spell, part):
        index = part.split(":")[1]
        return index == "*" or any(p.startswith(f"{STEALTH}:0:{index}:") for p in found[spell].split(";")[1:])
    adds = {spell: ";".join(p for p in text.split(";") if own(spell, p))
            for spell, text in spell_shares(set(hides), SPELL_POINTS).items()}
    return {spell: text for spell, text in adds.items() if text}


def targets():
    """Each spell's auras' targets, by effect index: SpellEffect's two ImplicitTargets."""
    return {spell: {r["EffectIndex"]: (int(r["ImplicitTarget_0"] or 0), int(r["ImplicitTarget_1"] or 0))
                    for r in found if r["EffectAura"] != "0"} for spell, found in by_spell().items()}


def elsewhere(target):
    """Whether an effect of such targets is never on who uses its spell."""
    return target[0] in OTHERS or target[0] == AREA and target[1] == ENEMIES


def on_others(spell, aimed):
    """Whether none of a spell's auras can be on who uses it: a net's, a grenade's, a pet's treat."""
    all_of = aimed.get(spell, {}).values()
    return bool(all_of) and all(elsewhere(target) for target in all_of)


def auras_alone(spells, talents, kept_spells, aimed):
    """Those of these spells that count only as an aura the game has on the character: a talent one casts, an effect on
    another, a bonus of some zones."""
    cast = {s for s, a in attributes().items() if not a & (PASSIVE | HIDDEN)}
    zones = {int(r["SpellID"]) for r in rows("SpellCastingRequirements") if int(r["RequiredAreasID"] or 0)}

    def on_another(spell):
        return any(aimed[spell].get(part.split(":")[2], (0, 0))[0] not in OWN_TARGETS
                   for part in kept_spells[spell].split(";")[1:])
    return {s for s in spells & set(kept_spells) if s in talents & cast or s in zones or on_another(s)}


def needs(spells, alone, twins):
    """What each of these spells needs to count when it isn't an aura the game applies: an item worn, a form, no pet, or
    nothing it can have of itself (`alone`); a scripted buff's hidden one (`twins`), what the visible one's words ask."""
    out = defaultdict(list)
    for s in alone:
        out[s].append("a:0:0")
    for visible, (hidden, _) in twins.items():
        if NOT_IN_RAIDS in words().get(visible, ""):
            out[hidden].append("r:0:0")
    spells = spells - alone
    for s in spells & set(WORDED):
        out[s].append(WORDED[s])
    for (column, flag), need in FLAG_NEEDS.items():
        for s in spells:
            if attributes(column).get(s, 0) & flag:
                out[s].append(need)
    for r in rows("SpellEquippedItems"):
        spell, cls = int(r["SpellID"]), int(r["EquippedItemClass"] or -1)
        if spell in spells and cls >= 0:
            kinds = int(r["EquippedItemInvTypes"] or 0)
            assert kinds in (0, OFF_HAND), f"spell {spell} needs inventory types {kinds} in {BUILD}"
            out[spell].append(f"i:{cls}:{int(r['EquippedItemSubclass'] or 0)}" + (f":{kinds}" if kinds else ""))
    for r in rows("SpellShapeshift"):
        spell = int(r["SpellID"])
        # (the table writes a mask with its last bit below 0)
        masks = [int(r[k] or 0) & 0xFFFFFFFF for k in ("ShapeshiftMask_0", "ShapeshiftMask_1", "ShapeshiftExclude_0",
                                                       "ShapeshiftExclude_1")]
        if spell in formless():
            masks[:2] = 0, 0
        if spell in spells and any(masks):
            out[spell].append("f:" + ":".join(str(m) for m in masks))
    unread = {s: n for s, found in out.items() for n in found if not NEED.fullmatch(n)}
    assert not unread, f"needs the addon can't read: {unread}"
    return {s: ";".join(sorted(set(v))) for s, v in sorted(out.items())}


def conditions(spells, kept_spells, wants):
    """The permanent bonuses to a value no figure of the game's stands against (SUMMED) whose words hold a condition
    nothing above takes: each with its words, to be in READ. (A scripted talent's words were read for its script.)"""
    def own(s):
        return words().get(s, "").split(" || ")[0]
    return {s: own(s) for s in sorted(spells & set(kept_spells) - set(wants) - set(SCRIPTS)) if CONDITION.search(own(s))
            and any(int(part.split(":")[0]) in SUMMED for part in kept_spells[s].split(";")[1:])}


def alike(name):
    """A spell's name with its apostrophes, spaces and capitals the same: two spells of one name differ by them."""
    return re.sub(r"[\s\u00a0\u202f]+", " ", name.replace("\u2019", "'")).strip().lower()


def scripted(kept_spells):
    """The visible buffs whose effects a script gives by a hidden one, { visible: (hidden, { hidden's effect index:
    (visible's index, its place among its auras) }) }: the hidden one of the same name, each of its effects kept of the
    points of one of the visible one's « dummies » (the world buffs since they count nowhere in a raid, Savage Roar). None
    where two hidden ones would do: which is its words' to say."""
    hidden = defaultdict(list)
    for s, a in attributes().items():
        if a & HIDDEN and not a & PASSIVE and s in kept_spells and s in names():
            hidden[alike(names()[s])].append(s)
    out = {}
    for s, a in sorted(attributes().items()):
        if a & (HIDDEN | PASSIVE) or s not in names() or alike(names()[s]) not in hidden:
            continue
        auras = [r for r in by_spell().get(s, []) if r["EffectAura"] != "0"]
        dummies = [(float(r["EffectBasePointsF"]), int(r["EffectIndex"]), place) for place, r in enumerate(auras)
                   if int(r["EffectAura"]) in DUMMIES and float(r["EffectBasePointsF"] or 0)]
        pairs = []
        for twin in hidden[alike(names()[s])]:
            parts = {}
            for part in kept_spells[twin].split(";")[1:]:
                index = int(part.split(":")[2])
                own = next(r for r in by_spell()[twin] if int(r["EffectIndex"]) == index)
                of = [(i, place) for v, i, place in dummies if v == float(own["EffectBasePointsF"] or 0)]
                if of:
                    # (two of the same points: the one at the same place, its own)
                    parts[index] = min(of, key=lambda at: at[0] != index)
            if dummies and len(parts) == len(kept_spells[twin].split(";")) - 1:
                pairs.append((twin, parts))
        if len(pairs) == 1:
            out[s] = pairs[0]
    return out


def reachable(talents):
    """The spells a player can have on them, each by how: a talent of a tree, a passive learnt, a set's, an
    enchantment's, an item's while it's worn; « buff » what their own spells and their items' uses give, two steps away
    at most. Season of Discovery's left out, which the data still has and Forever doesn't."""
    trees = {int(d["SpellID"] or 0) for d in rows("TraitDefinition") if d["ID"] in in_a_tree()}
    gives = triggered()
    worn = {s for spells in item_effects("1").values() for s in spells}
    used = {s for spells in item_effects("0").values() for s in spells}
    out = {}
    for how, spells in (
            ("talent", trees), ("passive", {s for s in learnt() if attributes().get(s, 0) & PASSIVE} - talents),
            ("set", {int(r["SpellID"] or 0) for r in rows("ItemSetSpell")}),
            ("enchant", {int(r[f"EffectArg_{i}"]) for r in rows("SpellItemEnchantment") for i in range(3)
                         if r[f"Effect_{i}"] == "3"}),
            ("worn", worn)):
        for s in spells:
            if s and (how == "talent" or s not in SEASON and not SEASON_NAME.search(names().get(s, ""))):
                out.setdefault(s, how)
    buffs = reached_from(learnt() | used | set(out), gives)
    for s in buffs - set(out):
        if not attributes().get(s, 0) & PASSIVE and s not in SEASON and not SEASON_NAME.search(names().get(s, "")):
            out[s] = "buff"
    return out


def states(spell, r):
    """Whether a spell's words state an effect's figure: by its own place in them ($s1, $/10;m1), by another effect's of
    the same points, or written out; None where it has no words."""
    text = words().get(spell, "").strip("| ")
    if not text:
        return None

    def placed(index):
        return re.search(rf"\$(?:[/*]-?\d+;)?(?:{spell})?[swmMSWoO]{index + 1}(?!\d)", text) is not None
    v = abs(float(r["EffectBasePointsF"] or 0))
    return (placed(int(r["EffectIndex"]))
            or v != 0 and re.search(rf"(?<![\d.$;a-zA-Z]){re.escape(f'{v:g}')}(?!\d)", text) is not None
            or v != 0 and any(abs(float(e["EffectBasePointsF"] or 0)) == v and placed(int(e["EffectIndex"]))
                              for e in by_spell()[spell]))


def own_words(spell):
    """A spell's description in English (Description_lang), without its aura's."""
    return words().get(spell, "").partition("||")[0].strip()


def unstated(sources, kept_spells):
    """Of these spells, those whose description gives one of their kept figures none of its own, or otherwise than it is:
    in words, divided, a whole over its time, by a branch (Defensive Stance's threat, another figure for who has Defiance).
    « ${$s1}.1% » is the figure, a decimal after it; one without a description has nothing to be held against."""
    def said(spell, r, text):
        def placed(index):
            return re.search(rf"\$(?:{spell})?[smwMSW]{index + 1}(?!\d)", text) is not None
        v = abs(float(r["EffectBasePointsF"] or 0))
        return (placed(int(r["EffectIndex"]))
                or v != 0 and re.search(rf"(?<![\d.$;a-zA-Z]){re.escape(f'{v:g}')}(?!\d)", text) is not None
                or any(abs(float(e["EffectBasePointsF"] or 0)) == v and placed(int(e["EffectIndex"]))
                       for e in by_spell()[spell]))
    out = []
    for spell in sorted(sources & set(kept_spells)):
        text = re.sub(r"\$\{[^}]*\}", "", re.sub(r"\$\{\$((?:\d+)?[smw]\d)\}(?:\.\d)?", r"$\1", own_words(spell)))
        by_index = {r["EffectIndex"]: r for r in by_spell()[spell]}
        kept_rows = [by_index[part.split(":")[2]] for part in kept_spells[spell].split(";")[1:]]
        if own_words(spell) and ("$?" in text or not all(said(spell, r, text) for r in kept_rows)):
            out.append(spell)
    return out


def part_need(spell, index):
    """What one effect of a spell needs, beside the whole of it (SCRIPTS), or None."""
    said = SCRIPTS.get(spell, {}).get(index)
    return said[2] if said else None


def said_otherwise(spell, how, kept_spells, wants, aimed):
    """Where a spell's own sentences say otherwise than its effects kept (effects_words.py), a line each; a buff's but for
    what it does to others."""
    parts = []
    for part in kept_spells[spell].split(";")[1:]:
        kind, misc, index, _, points = part.split(":")
        if how != "buff" or not elsewhere(aimed[spell].get(index, (0, 0))):
            need = ";".join(n for n in (wants.get(spell), part_need(spell, int(index))) if n)
            parts.append((int(kind), int(misc), int(index), points, need))
    return disagreements(spell, parts, words().get(spell, ""), how == "buff")


def to_read(kept_spells, reach, twins, asked, wants):
    """What a person has to read before the file is right, beyond what effects_read.py holds: of each spell a player can
    have (`reach`), a kind of effect neither kept nor in IGNORED, a script's whose words give a value, a figure of SUMMED's kinds
    its words don't state, a condition in them (`asked`), a sentence that says otherwise than its effect (`wants` what
    each needs); and what that file holds which nothing meets any more. A line each."""
    ignored = {kind: why for why, kinds in IGNORED.items() for kind in kinds}
    aside, unsaid, otherwise = ({s: why for why, spells in held.items() for s in spells}
                                for held in (ASIDE, UNSAID, SAID_OTHERWISE))
    aimed, lines, met = targets(), [], defaultdict(set)

    def line(spell, what):
        lines.append(f"{spell} {names().get(spell)} ({reach.get(spell, 'kept')}): {what}: {words().get(spell, '')[:300]}")
    for spell, how in sorted(reach.items()):
        said = said_otherwise(spell, how, kept_spells, wants, aimed) if spell in kept_spells else []
        if said:
            met["SAID_OTHERWISE"].add(spell)
            lines += [f"{spell} {names().get(spell)} ({how}): {what} (SAID_OTHERWISE)" for what in said
                      if spell not in otherwise]
        for r in by_spell().get(spell, []):
            aura, index = kind_of(r["EffectAura"], r["EffectBasePointsF"]), int(r["EffectIndex"])
            if not aura or how == "buff" and elsewhere(aimed[spell].get(r["EffectIndex"], (0, 0))):
                continue
            if aura in DUMMIES and index not in SCRIPTS.get(spell, {}) and spell not in twins:
                figure = re.compile(rf"\$(?:\{{[^}}]*)?[*/\d;]*\$?[smwMo]{index + 1}\b")
                if any(figure.search(s) and VALUE.search(s) for s in re.split(r"(?<=[.;])\s|\|\|", words().get(spell, ""))):
                    met["ASIDE"].add(spell)
                    if spell not in aside:
                        line(spell, f"a script's effect {index + 1}, {r['EffectBasePointsF']} (SCRIPTS, ASIDE)")
            if not kept(aura, int(r["EffectMiscValue_0"] or 0), int(r["EffectMiscValue_1"] or 0)) and \
                    index not in SCRIPTS.get(spell, {}):
                met["IGNORED"].add(aura)
                if aura not in ignored:
                    line(spell, f"an effect of kind {aura}, misc {r['EffectMiscValue_0']}, {r['EffectBasePointsF']} "
                                "(make_effects.py's kept, IGNORED)")
            elif how != "buff" and aura in SUMMED and not states(spell, r):
                met["UNSAID"].add(spell)
                if spell not in unsaid:
                    line(spell, f"words that don't state its {r['EffectBasePointsF']} of kind {aura} (UNSAID)")
    # (a buff's, in its aura's own words)
    asked = set(asked) | {s for s, how in reach.items() if how == "buff" and any(
        int(r["EffectAura"]) in SUMMED and not elsewhere(aimed[s].get(r["EffectIndex"], (0, 0)))
        for r in by_spell().get(s, [])) and CONDITION.search(words().get(s, "").partition("||")[2])}
    for spell in sorted(asked):
        met["READ"].add(spell)
        if spell not in READ:
            line(spell, "a condition in its words (WORDED, READ)")
    for name, held in (("IGNORED", ignored), ("ASIDE", aside), ("UNSAID", unsaid), ("READ", READ),
                       ("SAID_OTHERWISE", otherwise)):
        lines += [f"{name} {entry}: nothing meets it any more, to be taken out" for entry in sorted(set(held) - met[name])]
    return lines


def unread_columns(of):
    """The columns of the tables read that nothing says what becomes of (READS, effects_read.py's COLUMNS), and those said
    to have some values alone that have another on what a player can have of the file (`of`, each table's column and its
    values there; else by the spell, or every one): a line each."""
    lines = []
    for table in COLUMNS:
        with open(DB2 / f"{table}.csv", encoding="utf-8", newline="") as f:
            records = csv.reader(f)
            head = next(records)
            held = [c for columns in COLUMNS[table].values() for c in columns]
            neutral = {c[0]: set(c[1:]) for c in held if not isinstance(c, str)}
            known = {c for c in held if isinstance(c, str)} | set(neutral) | set(READS[table])
            lines += [f"{table}.{c}: a column nothing reads (COLUMNS)" for c in head
                      if c not in known and not c.endswith("_lang")]
            lines += [f"{table}.{c}: no such column any more (COLUMNS)" for c in sorted(known - set(head))]
            at = [(head.index(c), c) for c in neutral if c in head]
            by, keep = of.get(table, ("SpellID", of["spells"]) if "SpellID" in head else ("ID", None))
            where, odd = head.index(by), defaultdict(list)
            for line in records if at else ():
                if (keep is None or int(line[where]) in keep) and (table != "SpellEffect" or of_a_kind_kept(head, line)):
                    for i, c in at:
                        if line[i] not in neutral[c]:
                            odd[c].append((line[where], line[i]))
            lines += [f"{table}.{c}: not {sorted(neutral[c])} on {len(found)} kept, {by} and value {found[:3]}: to be read"
                      for c, found in odd.items()]
    assert set(READS) - set(COLUMNS) == WORDS, f"tables without their columns' list: {set(READS) - set(COLUMNS) - WORDS}"
    return lines


def of_a_kind_kept(head, line):
    """Whether a line of SpellEffect is an effect kept."""
    misc, second = (int(line[head.index(c)] or 0) for c in ("EffectMiscValue_0", "EffectMiscValue_1"))
    aura = kind_of(line[head.index("EffectAura")] or 0, line[head.index("EffectBasePointsF")])
    return kept(aura, misc, second)


# SpellMisc's flag (Attributes_5) of a bonus that asks a weapon and counts for more than that weapon's blows; and the
# weapons whose shots are no spell's (bows, guns, thrown, crossbows, wands: Tried.AttacksOf's).
MORE_THAN_ITS_BLOWS, RANGED_WEAPONS = 0x10000, 1 << 2 | 1 << 3 | 1 << 16 | 1 << 18 | 1 << 19


def unread_flags(spells):
    """The flags of these passive bonuses nobody has read (effects_read.py's FLAGS), and an aura one of them asks or
    refuses (SpellAuraRestrictions: none had one on 2026-12-16): a line each."""
    lines = []
    for column in range(17):
        for s in sorted(spells):
            new = attributes(column).get(s, 0) & ~FLAGS.get(column, 0)
            if new and attributes().get(s, 0) & PASSIVE:
                lines.append(f"{s} {names().get(s)}: flags {new:#x} of Attributes_{column} (FLAGS): {words().get(s, '')[:200]}")
    # (a share of the damage of a school of magic that asks a weapon: the addon counts a ranged weapon's on its shots
    # alone, any other's on the spells too, Shares.lua's Tried.AttacksOf; the game's own flag says which)
    magic = {int(r["SpellID"]) for r in rows("SpellEffect") if r["EffectAura"] == "79"
             and int(r["EffectMiscValue_0"] or 0) & 0x7E}
    for r in rows("SpellEquippedItems"):
        s, kinds = int(r["SpellID"]), int(r["EquippedItemSubclass"] or 0)
        if s in spells & magic and r["EquippedItemClass"] == "2":
            more = bool(attributes(5).get(s, 0) & MORE_THAN_ITS_BLOWS)
            if more != bool(kinds & ~RANGED_WEAPONS):
                lines.append(f"{s} {names().get(s)}: a weapon's share of the magic damage, {'' if more else 'not '}counted on "
                             f"the spells by the game: {words().get(s, '')[:200]}")
    for r in rows("SpellAuraRestrictions"):
        asked = {c: v for c, v in r.items() if c not in ("ID", "SpellID", "DifficultyID") and v != "0"}
        if int(r["SpellID"]) in spells and asked:
            lines.append(f"{r['SpellID']} {names().get(int(r['SpellID']))}: asks {asked} (SpellAuraRestrictions)")
    return lines


def base_mana():
    """Each class's base mana by level, from 1 on, for one that has some."""
    by = defaultdict(dict)
    for r in rows("PlayerExpectedStat"):
        token = CLASS_FILES.get(int(r["ClassID"]))
        if token and r["ContentSetID"] == "0":
            by[token][int(r["Level"])] = int(r["BaseMana"])
    out = {}
    for token, levels in sorted(by.items()):
        assert sorted(levels) == list(range(1, max(levels) + 1)), token
        if any(levels.values()):
            out[token] = ",".join(str(levels[n]) for n in range(1, max(levels) + 1))
    return out


def energizers():
    """The spells that give mana by themselves every few seconds (a periodic gain of it, aura 24 on mana), by the
    seconds between two: the camp's mana well, 29 every 5 s, which the game's regeneration figure doesn't count (Ikar
    2026-11-23: "the mana regen do not takeinto account buff camp, why ?")."""
    out = {}
    for r in rows("SpellEffect"):
        if (r["DifficultyID"] in ("", "0") and r["EffectAura"] == str(ENERGIZE) and r["EffectMiscValue_0"] == "0"
                and int(r["EffectAuraPeriod"] or 0) > 0):
            out.setdefault(int(r["SpellID"]), int(r["EffectAuraPeriod"]) / 1000)
    return out


def xp_bonuses():
    """The spells that change the experience gained, "k:<effect index>:<points>" from creatures, "q:..." from quests,
    the data's points, a share in percent (Ikar 2026-11-23: "the xp bar shoudl also have all the bonuses listed (and
    the total) this include any buff to xp, sleeping bag, rewsted, camp, food etc.")."""
    out = defaultdict(list)
    for r in rows("SpellEffect"):
        if r["DifficultyID"] in ("", "0") and r["EffectAura"] in (str(XP_KILLS), str(XP_QUESTS)):
            kind = "k" if r["EffectAura"] == str(XP_KILLS) else "q"
            points = float(r["EffectBasePointsF"] or 0)
            out[int(r["SpellID"])].append((int(r["EffectIndex"]), f"{kind}:{r['EffectIndex']}:{points:g}"))
    return {spell: ";".join(text for _, text in sorted(parts)) for spell, parts in sorted(out.items())}


def periodic():
    """Each spell giving mana or health by itself every few seconds: its effects' count, its auras' count, and those
    effects, "<kind>:<effect index>:<place among its auras>:<period, ms>:<points>", the points as EFFECTS' (none where
    they grow with the caster's power). Eating's period the server's five seconds; a gain without a period none."""
    out = {}
    for spell, found in sorted(by_spell().items()):
        auras = [r for r in found if r["EffectAura"] != "0"]
        parts = []
        for place, r in enumerate(auras):
            aura = int(r["EffectAura"])
            if aura not in PERIODIC_KINDS or (aura == ENERGIZE and r["EffectMiscValue_0"] not in ("", "0")):
                continue
            period = EATING_PERIOD if aura == EATING else int(r["EffectAuraPeriod"] or 0)
            if period > 0:
                parts.append(f"{aura}:{r['EffectIndex']}:{place}:{period}:{fixed(r)}")
        if parts:
            count = max(int(r["EffectIndex"]) for r in found) + 1
            out[spell] = f"{count},{len(auras)};" + ";".join(parts)
    return out


def rep_bonuses():
    """The spells that change the reputation gained, "a:<effect index>:<percent>" with every faction,
    "f:<effect index>:<percent>:<faction>" with one, the data's figures."""
    out = defaultdict(list)
    for r in rows("SpellEffect"):
        if r["DifficultyID"] in ("", "0") and r["EffectAura"] in (str(REP_ALL), str(REP_ONE)):
            points = float(r["EffectBasePointsF"] or 0)
            text = f"a:{r['EffectIndex']}:{points:g}" if r["EffectAura"] == str(REP_ALL) else \
                f"f:{r['EffectIndex']}:{points:g}:{int(r['EffectMiscValue_0'] or 0)}"
            out[int(r["SpellID"])].append((int(r["EffectIndex"]), text))
    return {spell: ";".join(text for _, text in sorted(parts)) for spell, parts in sorted(out.items())}


def hidden_parts(wanted, every=None):
    """The hidden auras, among `wanted`, that a visible one's text names, each with the start of its line in each
    language: what its "$?a<spell>[<line>][]" holds before its first figure, the line the client writes in the visible
    one's tooltip while the character has that aura (its start anywhere in that line: a meal's experience follows its
    attribute's sentence). And which of the line's figures each of its effects has: the line writes them as
    "$<spell>w<n>", the aura's own amount on the character, not the data's (Forever gives less at a low level: Ikar's
    incense candle, +25 in the data, 2026-11-22). An effect the line doesn't write takes the figure of an earlier one
    of the same aura and points (the lute's resistances but the first), else none (0). With `every` (energizers'), the
    seconds between two of its gains."""
    every = every or {}
    hidden = {s for s, a in attributes().items() if a & HIDDEN and not a & PASSIVE and s in wanted}
    texts = {lang: {int(r["ID"]): r["AuraDescription_lang"] for r in rows(spell_table(lang))} for lang in LANGUAGES}
    out = {}
    for spell, text in sorted(texts["enUS"].items()):
        if attributes().get(spell, 0) & HIDDEN:
            continue
        parts = []
        for part in dict.fromkeys(int(p) for p in re.findall(r"\$\?a(\d+)\[", text)):
            starts = {}
            for lang in LANGUAGES:
                said = re.search(r"\$\?a" + str(part) + r"\[([^\]$]+)", texts[lang].get(spell, ""))
                if said and said.group(1).strip():
                    starts[lang] = said.group(1)
            if part in hidden and starts:
                # the n-th figure of its line is its "w<n>" in every language, or the addon can't tell them apart
                written = set()
                for lang in LANGUAGES:
                    line = re.search(r"\$\?a" + str(part) + r"\[([^\]]*)\]", texts[lang].get(spell, ""))
                    order = [int(n) for n in re.findall(r"\$" + str(part) + r"w(\d)", line.group(1))] if line else []
                    assert order == list(range(1, len(order) + 1)), (spell, part, lang, order)
                    written.update(order)
                which, same = [], {}
                for e in by_spell().get(part, []):
                    n = int(e["EffectIndex"]) + 1
                    key = (e["EffectAura"], e["EffectBasePointsF"])
                    which.append(n if n in written else same.get(key, 0))
                    same.setdefault(key, which[-1])
                parts.append((part, starts, which, every.get(part)))
        if parts:
            out[spell] = parts
    return out


def lua_string(text):
    """The text as a Lua string."""
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def build():
    found = effects()
    twins = scripted(found)
    gives = enchants(found)
    shares = spell_shares({int(p[2:]) for v in gives.values() for p in v.split(";") if p.startswith("s:")})
    hides = stealths(found)
    adds = stealth_adds(hides, found)
    raisers = {int(p.split(":")[0]) for v in [*shares.values(), *adds.values()] for p in v.split(";")}
    points, talents = talent_points(set(found) | raisers)
    sets = item_sets(found)
    trades = set_needs(sets)
    worn = item_spells(found)
    timed = periodic()
    elsewhere_too = in_difficulties(found)
    stacks = stacking(set(found) | set(timed) | set(twins) | {int(key.split(":")[1]) for key in elsewhere_too})
    aimed = targets()
    used = item_spells({s for s in set(found) | set(timed) if not on_others(s, aimed)}, "0", twins)
    known = passives(found, talents)
    sources = set(points) | set(known) | {int(s.split(":")[1]) for v in sets.values() for s in v.split(";")}
    sources |= {int(p[2:]) for v in gives.values() for p in v.split(";") if p.startswith("s:")}
    sources |= talents & set(found)
    sources |= {int(spell) for v in worn.values() for spell in v.split(";")}
    sources |= {hidden for hidden, _ in twins.values()}
    wants = needs(sources, auras_alone(sources, talents, found, aimed), twins)
    reach = reachable(talents)
    left = unread_columns({"spells": set(found) & set(reach), "SpellItemEnchantment": ("ID", gives), "ItemSet": ("ID", sets),
                           "ItemSetSpell": ("ItemSetID", sets)})
    left += unread_flags(sources & set(found))
    left += to_read(found, reach, twins, conditions(sources, found, wants), wants)
    assert not left, f"{len(left)} to read, then hud/tools/effects_read.py:\n" + "\n".join(left)
    lines = [
        f"-- Generated by hud/tools/make_effects.py from Forever's game data ({BUILD}): what each spell's auras change",
        "-- among the character sheet's attributes, for their tooltips' sources (UI/Hub/Infos/Stats/). Each spell:",
        '-- "<its effects' + "'" + ' count>,<its auras' + "'" + ' count>;<aura>:<misc>:<effect index>:<place among its auras>:',
        "-- <its points when they're its own whoever casts it>;...\", an aura by the game's number (hud/tools/make_effects.py",
        "-- lists them: 29 an attribute, 99 and 124 the attack powers, 674 the armour, 22 the resistances, 13 the spells'",
        "-- damage...). Don't edit.",
        "local _, ns = ...",
        "",
        "ns.EFFECTS = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in found.items()]
    lines += ["}", ""]
    lines += [
        "-- The same in an instance of some difficulty (GetInstanceInfo's third), where it has figures of its own:",
        "-- [\"<difficulty>:<spell>\"], nothing for a spell that changes none of them there.",
        "ns.IN_DIFFICULTY = {",
    ]
    lines += [f'    ["{key}"] = "{text}",' for key, text in elsewhere_too.items()]
    lines += ["}", ""]
    lines += [
        "-- Those that add up on a character, whose points are one stack's (Sunder Armor's five): as many times as the",
        "-- aura has stacks, where the game gives none of its figures.",
        "ns.STACKS = {",
    ]
    for i in range(0, len(stacks), 8):
        lines.append("    " + " ".join(f"[{s}] = true," for s in stacks[i:i + 8]))
    lines += ["}", ""]
    lines += [
        "-- A talent's values by rank: \"<effect index>:<how>:<rank 1's>,<rank 2's>,...;...\", set (0) or the spell's own",
        "-- multiplied (1); a percent of the level (2), so much a level (3), a hundredth of it a point of defence past the",
        "-- level's most (4).",
        "ns.TALENT_POINTS = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in sorted(points.items())]
    lines += ["}", ""]
    lines += [
        "-- An enchantment's stats, by the game's names (ITEM_MOD_<name>_SHORT, RESISTANCE<n>_NAME; the armour as bonus",
        "-- armour), \"<name>:<amount>\", no amount where it follows the item's level; its spells, \"s:<spell>\".",
        "ns.ENCHANTS = {",
    ]
    lines += [f'    [{e}] = "{text}",' for e, text in gives.items()]
    lines += ["}", ""]
    lines += [
        "-- An enchantment's spell whose points a talent raises by a share (Elemental Weapons on Rockbiter): \"<talent>:",
        "-- <the spell's effect index raised, * every one>:<the talent's effect index>;...\", the share by rank in",
        "-- TALENT_POINTS.",
        "ns.SPELL_SHARES = {",
    ]
    lines += [f'    [{s}] = "{text}",' for s, text in shares.items()]
    lines += ["}", ""]
    lines += [
        "-- A set's spells from so many pieces worn: \"<pieces>:<spell>;...\".",
        "ns.ITEM_SETS = {",
    ]
    lines += [f'    [{s}] = "{text}",' for s, text in sets.items()]
    lines += ["}", ""]
    lines += ["-- What a set asks of its wearer beside its pieces, as EFFECT_NEEDS: a trade's skill.", "ns.SET_NEEDS = {"]
    lines += [f'    [{s}] = "{text}",' for s, text in trades.items()]
    lines += ["}", ""]
    lines += [
        "-- An item's own spells while it's worn (its « Équipé : » lines): \"<spell>;...\".",
        "ns.ITEM_SPELLS = {",
    ]
    lines += [f'    [{i}] = "{text}",' for i, text in worn.items()]
    lines += ["}", ""]
    lines += [
        "-- The spells an item puts on whoever uses it (an elixir's, a scroll's): \"<spell>;...\".",
        "ns.ITEM_USES = {",
    ]
    lines += [f'    [{i}] = "{text}",' for i, text in used.items()]
    lines += ["}", ""]
    lines += ["-- The passive spells a race or a class learns, the talents' left out.", "ns.PASSIVES = {"]
    for i in range(0, len(known), 12):
        lines.append("    " + " ".join(f"{s}," for s in known[i:i + 12]))
    lines += ["}", ""]
    lines += ["-- The hidden half of a passive, a form or a stance: the spell the spellbook shows."]
    lines += ["ns.PASSIVE_OF = {"]
    lines += [f"    [{spell}] = {shown}," for spell, shown in halves(known).items()]
    lines += ["}", ""]
    lines += ["-- The stealth a class can take, by rank: its points in EFFECTS (16).", "ns.STEALTHS = {"]
    lines.append("    " + " ".join(f"{s}," for s in hides))
    lines += ["}", ""]
    lines += [
        "-- A stealth's spell whose points a talent adds to, as SPELL_SHARES: the points by rank in TALENT_POINTS.",
        "ns.STEALTH_ADDS = {",
    ]
    lines += [f'    [{s}] = "{text}",' for s, text in adds.items()]
    lines += ["}", ""]
    # (the talents' words are read at their rank, in their own tooltip)
    silent = unstated((sources | {int(s) for v in used.values() for s in v.split(";")}) - talents, found)
    lines += [
        "-- Those of the sets', the enchantments', the items' and the passives' spells whose description doesn't state",
        "-- their figure as it is here: the others are held against it, the game's own now (UI/Hub/Infos/Stats/Words.lua).",
        "ns.UNSTATED = {",
    ]
    for i in range(0, len(silent), 8):
        lines.append("    " + " ".join(f"[{s}] = true," for s in silent[i:i + 8]))
    lines += ["}", ""]
    lines += [
        "-- What such a spell needs to count: \"i:<item class>:<subclass mask>\" an item of a kind worn (\":<inventory",
        "-- types>\" the off hand's alone), \"f:<forms>:<forms past 32>:<forms left out>:<past 32>\" a form, masks by the",
        "-- form's number less one, \"p:0:0\" no pet, \"h:0:0\" a pet there, \"r:0:0\" not in a raid instance, \"o:0:0\"",
        "-- outdoors, \"b:0:0\" not in a battleground, \"a:0:0\" never of itself: as an aura on the character alone;",
        "-- and \"s:<skill line>:<rank>\" a skill, SET_NEEDS'.",
        "ns.EFFECT_NEEDS = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in wants.items()]
    lines += ["}", ""]
    lines += [
        "-- What one effect of a spell needs, by its index, beside EFFECT_NEEDS' for the whole of it.",
        "ns.PART_NEEDS = {",
    ]
    for spell, script in sorted(SCRIPTS.items()):
        wanted = {i: part_need(spell, i) for i in script if i != "instead" and part_need(spell, i)}
        if wanted:
            lines.append(f"    [{spell}] = {{ " + ", ".join(f'[{i}] = "{n}"' for i, n in sorted(wanted.items())) + " },")
    lines += ["}", ""]
    lines += [
        "-- A visible buff whose effects a script gives by a hidden one: \"<hidden>;<the visible one's effects' count>,<its",
        "-- auras' count>;<the hidden one's effect index>:<the visible one's with its points>:<that one's place among its",
        "-- auras>;...\".",
        "ns.SCRIPTED = {",
    ]
    for spell, (hidden, parts) in sorted(twins.items()):
        own = by_spell()[spell]
        count = max(int(r["EffectIndex"]) for r in own) + 1, sum(r["EffectAura"] != "0" for r in own)
        lines.append(f'    [{spell}] = "{hidden};{count[0]},{count[1]};'
                     + ";".join(f"{i}:{of[0]}:{of[1]}" for i, of in sorted(parts.items())) + '",')
    lines += ["}", ""]
    mana = base_mana()
    lines += [
        "-- A class's base mana by level, from 1 on: \"<level 1's>,<level 2's>,...\".",
        "ns.BASE_MANA = {",
    ]
    lines += [f'    {token} = "{text}",' for token, text in mana.items()]
    lines += ["}", ""]
    gains = energizers()
    hidden = hidden_parts(set(found) | set(gains), gains)

    def parts_lines(table):
        out = []
        for spell, parts in table.items():
            out.append(f"    [{spell}] = {{")
            for part, starts, which, seconds in parts:
                said = ", ".join(f"{lang} = {lua_string(start)}" for lang, start in starts.items())
                then = f", every = {seconds:g}" if seconds else ""
                out.append(f"        {{ {part}, {said}, w = {{ {', '.join(str(n) for n in which)} }}{then} }},")
            out.append("    },")
        return out
    lines += [
        "-- The hidden auras a visible one's text names, which the client gives no addon but writes a line of in the",
        "-- visible one's tooltip while the character has it (the camp's « Avantages du camp »): by visible spell,",
        "-- { <hidden spell>, <the start of its line> by language, w = { which of the line's figures each effect has,",
        "-- in the effects' order, 0 for none }, every = <the seconds between two gains of mana it gives by itself> }.",
        "ns.HIDDEN_PARTS = {",
    ]
    lines += parts_lines(hidden)
    lines += ["}", ""]
    xp = xp_bonuses()
    xp_hidden = hidden_parts(set(xp))
    lines += [
        "-- The spells that change the experience gained, from creatures \"k:<effect index>:<percent>\", from quests",
        "-- \"q:...\", the data's figures.",
        "ns.XP_BONUSES = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in xp.items()]
    lines += ["}", ""]
    lines += [
        "-- Those hidden, by the visible aura whose tooltip writes their line (a meal's « Bien nourri »), as",
        "-- HIDDEN_PARTS.",
        "ns.XP_PARTS = {",
    ]
    lines += parts_lines(xp_hidden)
    lines += ["}", ""]
    lines += [
        "-- What an aura gives by itself every few seconds, which the game's regeneration figures don't count: \"<its",
        "-- effects' count>,<its auras' count>;<kind>:<effect index>:<place among its auras>:<period, ms>:<points>;...\",",
        "-- 24 mana, 8 health, 20 a share of the most health, 84 the health in 5 s while eating; no points where they",
        "-- grow with the caster's power.",
        "ns.PERIODIC = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in timed.items()]
    lines += ["}", ""]
    rep = rep_bonuses()
    lines += [
        "-- The spells that change the reputation gained, with every faction \"a:<effect index>:<percent>\", with one",
        "-- \"f:<effect index>:<percent>:<faction>\", the data's figures.",
        "ns.REP_BONUSES = {",
    ]
    lines += [f'    [{spell}] = "{text}",' for spell, text in rep.items()]
    lines += ["}", ""]
    counts = {"of difficulties": len(elsewhere_too), "stacking": len(stacks), "talents": len(points),
              "enchants": len(gives), "raised": len(shares), "sets": len(sets), "sets of a trade": len(trades),
              "items": len(worn),
              "uses": len(used),
              "passives": len(known), "unstated": len(silent), "needs": len(wants), "scripted buffs": len(twins),
              "mana classes": len(mana),
              "hidden parts": sum(len(parts) for parts in hidden.values()), "xp bonuses": len(xp),
              "xp parts": sum(len(parts) for parts in xp_hidden.values()), "timed gains": len(timed),
              "rep bonuses": len(rep)}
    build.counts = counts
    return "\n".join(lines), len(found)


def entries(text):
    """The file's tables of one line an entry, { table: { key: value } }; the passives each a key."""
    out = {}
    for name, body in re.findall(r"^ns\.(\w+) = \{\n(.*?)^\}", text, re.S | re.M):
        out[name] = dict(re.findall(r'^    \[?"?([\w:]+)"?\]? = (.+),$', body, re.M))
    for name in ("PASSIVES", "UNSTATED", "STACKS"):
        body = re.search(rf"^ns\.{name} = \{{\n(.*?)^\}}", text, re.S | re.M)
        out[name] = dict.fromkeys(re.findall(r"\d+", body[1] if body else ""), "")
    return out


def differences(old, new):
    """What the file made says that the one before it didn't, a line each: what a build or the hotfixes change."""
    lines = []
    for name, now in entries(new).items():
        was = entries(old).get(name, {})
        changed = [k for k in {**was, **now} if was.get(k) != now.get(k)]
        if changed:
            lines.append(f"{name}: {sum(k not in was for k in changed)} new, {sum(k not in now for k in changed)} gone, "
                         f"{sum(k in was and k in now for k in changed)} others")
            spells = name not in ("ENCHANTS", "ITEM_SETS", "SET_NEEDS", "ITEM_SPELLS", "ITEM_USES", "BASE_MANA")
            lines += [f"    {k} {names().get(int(k), '') if spells and k.isdigit() else ''}: {was.get(k)} -> {now.get(k)}"
                      for k in changed]
    return lines


def main():
    if "--fetch" in sys.argv:
        fetch()
    if "--hotfixes" in sys.argv:
        take_hotfixes()
    text, count = build()
    for line in differences(TARGET.read_text(encoding="utf-8"), text):
        print(line)
    TARGET.write_text(text, encoding="utf-8", newline="\n")
    extra = ", ".join(f"{n} {k}" for k, n in build.counts.items())
    print(f"written: Data/Effects.lua, {count} spells, {extra}")


if __name__ == "__main__":
    main()
