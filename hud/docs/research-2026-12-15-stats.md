# How the attributes are read: is it too fragile, and what would be better

Research of 2026-12-15. Ikar: "I find it suspicious that you find constantly issues with stats. Making me think that the
approach we have is too fragile. Can you take a pause and do some reasearch and analysis on the topic ? Is there a
fundamentally better way to handle stats ? See also what other mods and tools are doing, download and parse their code
if necessary, take all your time."

Nothing in the addon was changed by it. Each fact says where it comes from: **measured** (KaLiHUD_Probe and the cards
kept by StatCheck, in Ikar's play), **game data** (this build's tables, the live hotfixes), **code** (another project's,
read, never run), **my count** (my own reading, to be taken as such).

## 1. The answer

Yes, too fragile, but not where it looks.

Reading the game's data by kind of effect is sound. **Measured**, it gives the game's own figure for 27 of the 29 buffs
and debuffs that moved a value on Ikar's two characters, and for the 5 enchantments. The best tools read the same way.
What is fragile is that nothing corrects it:

1. The game says when we are wrong, and nothing listens (section 3).
2. 13 lines show our own sum though the game gives no figure (section 4).
3. Part of the rules is in no table: scripts, server rules, live hotfixes (section 5).
4. A rule read at one point is used everywhere: the spirit's mana, `known = "measured"` on one shaman above 50 spirit,
   is wrong for every class under 50.

The better way: **the game decides, the data explains.** What the values did when a buff came or went beats what the
tables say, and a figure the game confirms nowhere is listed, not counted.

## 2. The reading, held against the game

The probe keeps, since 2026-11-27, what 34 of the sheet's values did when one single thing came or went out of a fight
(`effects`). In the file of 2026-12-15: 64 buffs and debuffs measured 603 times, 24 items and swaps, 2 weapon
enchantments. No tool compared them with what KaLi HUD says of the same things; done here by hand and by a replay of
the addon in the fake game, each aura alone.

| | Moved a value | KaLi HUD gives the same | Doesn't |
|---|---|---|---|
| Buffs and debuffs | 29 | 27 | 2: Rallying Cry of the Dragonslayer (22888), Might of Stormwind (460939) |
| Enchantments (24, 41, 66, 8204, Rockbiter) | 5 | 5 | 0 |

- Rockbiter at level 30 with Elemental Weapons: 129 + 8.1 × 6, by 1.2, is 213; the game's 213.
- A drink (432) and a meal (435) measured 174 and 115 where build 71427 says 218 and 144: builds 71037 and 71139, played
  then, say 174 and 115.
- Three of the 27 are checked in part: Sunder Armor (11971), one measure of two (-448 is two stacks; -580 is no whole
  number of them); Pierce Armor (6016), a share of an armour the probe didn't keep; the camp's (1229739), read from its
  tooltip, which the replay hadn't.

Against a second, independent reading of the same data (SpellCoda's generated data, build 71427 with the hotfixes of
the day): 3,746 spells in both, 6,925 values compared, 6,869 the same; the players' ones that differ are live hotfixes.
The meaning of the kinds of aura agrees.

## 3. What the game had already told us

| What the game did | Where it was written | What KaLi HUD says |
|---|---|---|
| Might of Stormwind: 300 health, 15 % haste, 10 mana in 5 s | the probe, 8 measures; cards kept since 2026-11-26 | « Autres » |
| Dragonslayer: 10 % crit, 140 attack power, 80 spell power and healing | the probe, 1 measure; cards kept since 2026-12-11 | « Autres » |
| The mage's base health: 32, 47, 52, 67, 82, (6 not kept), 102, 117, 132, 137 at levels 1 to 10 | the probe, 9 levels; 2 cards kept | 31, then 10 less at each level |
| Under 50 spirit, a point gives 0.25 mana a second (a Blessing of Kings: +3 spirit, +0.75) | the probe | 0.125 at any spirit |
| The health the spirit gives a second: up to 50 points a rate by level (0.079 at level 1, 0.102 at 10, 0.167 at 30), 1/14 a point past 50 | the probe, 26 readings, exact to the sixth decimal | the mage's 0.055, marked as an estimate; the shaman's 1/14, right past 50 alone |
| The mage's own dodge: 3.2 % | the probe, 9 levels | asked |

- 23 cards are kept as not adding up. 16 come from the two buffs above: with their hidden effects (section 5) 14 add up
  to the point, and the 2 others, of the health, leave the mage's missing 10. 5 were mended in November. 2 stay
  unexplained: the health regeneration of 2026-11-30 (45 and 47 where 33 and 35 are named), exactly a third more than
  standing, as sitting would give; but the probe's three tests of 2026-12-02 found the game's figure not following
  sitting.
- Nobody read any of it: `probe_report.py` prints 1,680 lines and says nowhere what contradicts the addon; AGENTS.md
  asks no one to read the kept cards before touching the attributes.

## 4. Where the game gives no figure

13 lines: the healing done by a share, the healing taken, the six spell schools' shares, the damage taken, the threat,
the thorns, the stealth and its detection; and 16 values against the eight creature types. A mistake there shows
nowhere: the wand's +13 % on every school (mended in 0.9.10) and the healing taken (section 8) were both there.

The original server sends the client each school's share (`PLAYER_FIELD_MOD_DAMAGE_DONE_PCT`); no call gives it to an
add-on. Whether the game's own spell texts follow it isn't known: if they do, they are the missing judge (section 7,
step 4).

## 5. What is in no table

- **Scripts.** 13 world buffs (Songflower, Warchief's Blessing, Fengus, Mol'dar, Slip'kik, the Dragonslayer, Might of
  Stormwind, six of Sayge's) are a « dummy » effect (aura 4): the server puts a hidden aura of the same name beside it,
  and the figures are there. All are in Data/Effects.lua already, linked to nothing: 15366 → 1304690, 16609 → 1304594,
  22817 → 1304759, 22818 → 1304753, 22820 → 1304751, 22888 → 1304452, 460939 → 1304678, 23735 → 1304782,
  23736 → 1304780, 23737 → 1304778, 23738 → 1304775, 23767 → 1304771, 23769 → 1304767. Tiger's Fury 5217 → 1312152 and
  Savage Roar 407988 → 407989 the same way. The rule: the same name, the hidden flag, and the words' figures equal to
  the hidden one's points (the name alone pairs « Enrager » with a wrong one). Their words say « No effect while in a
  raid instance ». design.md's review of 2026-11-21 had left the dummies out on purpose.
- **Server rules.** A point of stamina past 20 went from 10 to 15 health on 2026-12-01 at about 21:40 UTC, while people
  played (wowsims/forever's EV-0245; our cards followed, reading `UnitHPPerStamina`).
- **Live hotfixes.** wago.tools' tables don't hold them. Today they change 80 spells, 5 of them the attributes':
  « Poids du devoir » 1307762 (8 → 10), « Jambards des flammes grandissantes » 1309241 and 1309243 (25 and 8 → 44 and
  15), « Boucle d'échos retentissants » 1318328 (36 → 38), Power Infusion 10060 (20 % of healing and of spell damage,
  new). The class changes of 16 December come this way, and are in Raidbots' file already.
- **The builds.** Of the 6,361 spells we read, 71139 changed 13 and 71427 changed 69, gave 67 a new effect and took one
  from 13.

## 6. Why the reviews didn't see it

- The references copy each other. Our base health comes from MaNGOS Zero; CMaNGOS has the same 540 figures. Two sources
  that agree, and the game says otherwise for the mage.
- The fake game and its tests are written from the same references as the code (design.md said it on 2026-11-22).
- Where the game gives a total, what we can't name goes to « Autres », which reads as normal.

28 mistakes since November, **my count** from the changelog and design.md: the game's own figures contradict 20 of them
(a haste doubled, Mental Dexterity at 150 for 100 %, the tauren's health, the armour's shares, the attack power's bases,
Rockbiter, the block value...); a second reading of the data or of the words would have shown 7 others (the wand's
share, 19 talents one casts, 57 bonuses with a condition, Lone Wolf, Spirit Weapons, 56 spells that give mana by
themselves, the healing taken); the hotfixes or the live words the last one (five values out of date).

## 7. What others do, and what to do

| Tool | How it reads | What corrects it |
|---|---|---|
| wowsims/forever (simulator, updated the same day) | the data by kind of aura, as ours | what it can't read is « skipped and reported »; « the tooltip wins » over the data; « an in-game measurement beats both »; 287 evidence files, 64 rulings; the hotfixes looked for each hour. 37 of its files rest on StatLedger, its testers' add-on that writes the sheet down at each change |
| SpellCoda (spells' damage, updated the same day) | the data, generated with the hotfixes | exceptions by hand, 7 of the scripted buffs among them |
| SpellCalc (March 2024, not Forever) | the data by kind of aura | its generator stops on a kind it doesn't know; crit, spell power, attack power and haste left to the game's totals. A weapon's share counted on the spells, our wand's mistake |
| RatingBuster (StatLogic) | tables by class, by hand, some measured by its users | reports (#310: Forever's stamina) |
| ExtendedCharacterStats | the game's totals, hand tables for the rest | reports, of the same families as ours. No sources: « I am unsure tbh if it is worth the invest » (#389) |
| CharacterStatsClassic, ExtraStats, StatSheet | the game's totals | nothing to correct |
| StatsMe | sources | the rest named « Unattributed rating » |

No add-on found says where each attribute comes from and checks it against the game. (The StatLedger on CurseForge is
another add-on; the testers' wasn't found.)

| Way | For | Against |
|---|---|---|
| A. As now, with more reviews | nothing to build | the reviews share the code's blind spots |
| B. Tables by class, by hand | simple | the same mistakes, more upkeep |
| C. The game's totals alone | never wrong | no sources, no « what would be »: what the cards are for |
| D. The game's words alone | live, hotfixes included | many languages; 4 passives in 10 have no words |
| E. Measures alone | right by nature | nothing to say of what wasn't seen yet |
| **F. The data proposes, the game decides** | keeps the cards; corrects itself | a measure needs one thing to change alone, out of a fight |

F, in steps, each useful alone:

1. **Listen to what is measured already.** The probe sets each single change beside what KaLi HUD says of it and keeps
   the disagreements alone, first in `probe_report.py`; AGENTS.md has them and the kept cards read before any work on
   the attributes; the measures become the tests' cases, the first that don't come from the code's references. With it
   the faults of section 8, and in `make_effects.py`: the hotfixes over the build, the hidden effect of a scripted
   buff, a stop on a kind of effect that touches the sheet and that nothing reads.
2. **The same in the public addon.** Out of a fight, when one thing comes or goes alone, the values' change is compared
   with what the card says; where they differ, the card says the measured figure, kept for the next time. A buff no
   table knows gets its name and its figures by itself.
3. **The 13 lines.** A bonus counts there only if the game's own sentence for it states the figure and nothing we can't
   read conditions it; the others are listed, not counted. Feasible: the sentence states the very figure for 2,516 of
   the 2,970 sources that can carry one (97 % of the 2,584 that have a sentence), by digits alone, in any language.
4. **One question to the game.** The probe keeps one spell's text for each school as one more value: the next share that
   comes or goes says whether the texts follow it. If so, the six schools have a judge.

What it won't do: a thing seen for the first time, two things changing at once, a fight (the game hides its figures), a
condition no text says.

Built, all four, by 2026-12-17: [design.md](design.md), « The attributes reworked ».

## 8. Faults found today, none mended yet (all since: [MISTAKES.md](../../MISTAKES.md))

| Fault | How it is known | Where |
|---|---|---|
| 13 world buffs named nowhere | measured for 2, game data for the others | `tools/make_effects.py` (`HIDDEN_PARTS`) |
| Two reductions of the healing taken multiply (two -50 % say -75 %); the original server counts the strongest raise and the strongest reduction alone | code of two servers; not measured in Forever | `Stats/Base.lua` `SOURCES.HEALTAKEN`, `Stats/State.lua` `Stats.HealShare`, `Stats/Shares.lua` |
| Base health 10 short: the mage from level 2, the priest at 60 at least | measured (mage, 1 to 10); the logs wowsims read at 60 (1,370 and 1,397 for our 1,360 and 1,387) | `Data/BaseStats.lua`, `tools/make_basestats.py` |
| The spirit's mana under 50: what would be is too low (33 to 36 spirit: 0.30 a second more, where the game gave 0.75) | measured; wowsims' EV-0253 (7 characters under 50, 5 above) | `Stats/Rules.lua` `SPIRIT_MANA`, `Stats/Parts.lua` |
| The spirit's health: the rule is known now | measured; the same 50 points in TrinityCore 3.3.5's `OCTRegenHPPerSpirit` | `Stats/Rules.lua` `SPIRIT_HEALTH`, `Stats/Parts.lua` |
| 5 spells changed by hotfix | game data | `Data/Effects.lua` |
| 7 talents that touch the sheet and that nothing reads: « Résistance des arcanes » 28574 (mage, armour), « Maître d'armes » 1290261 (warrior, crit), « Taillader et trancher » 13960 (rogue, crit), « Peau épaisse » 16929 (druid, armour in forms), « Feu focalisé » 1223755 (hunter, damage with a pet), « Pistage amélioré » 24293 (hunter, damage to what is tracked), « Passe-passe » 30892 (rogue, crits taken) | game data | `tools/make_effects.py` |
| The mage's own dodge, 3.2 %, still asked | measured; the same in wowsims | `Stats/Rules.lua` `CLASS_PART` |

To look at: several elixirs, of which each attribute counts the strongest alone while a losing one's tooltip still says
its points (wowsims' EV-0185); the off-hand talents 13715, 23584 and 1310627 (aura 122); the attack speed by aura 138.

## 9. Not verified

- No fault of section 8 was seen on a card in game today; they come from the saved files and the code.
- The two servers' code is a reconstruction of the original game, not Forever's.
- The rates of the spirit's health between levels 11 and 27 and past 30, and for the other classes.
- The other classes' base health: only the mage's and the shaman's (right at 26, 28, 29, 30) were measured. At 60 the
  seven classes but the mage and the priest have wowsims' figures.

## 10. The hotfix file

Raidbots mirrors the game's cache, https://storage.googleapis.com/raidbots-static/wow/forever/enUS/DBCache.bin ; the
client's own is `Cache/ADB/<language>/DBCache.bin`, the same form. Header, 44 bytes: « XFTH », version 9, build, a hash
of 32 bytes. Then each entry: « XFTH », region, push, unique id, table hash (the upper-case table name's), record id,
data size, status (1 valid), 3 bytes of padding, the data. The last push of a record counts; a server's push is over 0
and under 0x01000000.

- SpellEffect, 136 bytes: 0 aura (u16), 4 index, 8 effect, 20 period, 24 coefficient (f), 52 points a level (f), 56
  trigger, 84 base points (f), 96 and 100 misc, 112 to 124 class mask, 132 spell.
- CurvePoint, 28 bytes: 4 floats, its id, its curve's, its order. TraitDefinitionEffectPoints, 20 bytes: its id, the
  definition's, the effect's index, the operation, the curve's id.

## Sources

Read on 2026-12-15.

- wowsims/forever: https://github.com/wowsims/forever (docs/evidence EV-0176, EV-0185, EV-0245, EV-0253;
  docs/spell_data/talents-and-auras.md and weapon-requirements.md; .github/workflows/check_hotfixes.yml; pull request
  1613 for the class changes of 16 December)
- SpellCoda: https://github.com/jezzi23/SpellCoda ; its data: https://github.com/jezzi23/spellcoda-generated
- SpellCalc: https://github.com/coolmodi/SpellCalc
- RatingBuster: https://github.com/raethkcj/RatingBuster (issue 310)
- ExtendedCharacterStats: https://github.com/BreakBB/ExtendedCharacterStats (issue 389)
- CharacterStatsClassic: https://github.com/getov/CharacterStatsClassic ; ExtraStats:
  https://github.com/wuild/extrastats ; StatSheet: https://www.curseforge.com/wow/addons/statsheet ; StatsMe:
  https://www.curseforge.com/wow/addons/statsme
- gunba's simulator, stopped on 2026-11-01: https://github.com/gunba/wow-forever-sim
- The original game's servers, rebuilt: CMaNGOS, https://github.com/cmangos/mangos-classic (src/game/Entities/Unit.cpp,
  SpellHealingBonusTaken and the spells' damage) and https://github.com/cmangos/classic-db (player_classlevelstats);
  TrinityCore, https://github.com/TrinityCore/TrinityCore (master's Unit.cpp, 3.3.5's Player.cpp)
- Our own files: KaLiHUD_Probe.lua and KaLiHUD.lua (`statChecks`) of 2026-12-15, 21:40
