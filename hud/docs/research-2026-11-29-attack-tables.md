# Your blows and the enemy's: what decides them, and how others show it

Research of 2026-11-29. Ikar: "No, I liked your bars by level. But I think you are oversimplifying no? Spells have
schools... Do a more serious investigation on website or addon visualisation for such data. What kind of
visualisation is liked, what ways there is to show it. Don't oversimplify, think of all cases."

Sources were read on 2026-11-29 (list at the end). Each fact says where it comes from: **Forever** (Blizzard's client,
Blizzard's words, the Forever hunter community's tests), **probe** (KaLiHUD_Probe in Ikar's play), **original** (the
original game, Classic Era, as its players measured it), or **from memory** where no page read today says it.

## 1. How Forever's own interface shows it

- **Skills tab** (Camelot `SkillsFrame.lua`, `AddWeaponSkillRows`): per weapon skill, two headers, « same level » and
  « raid boss »; under each, one sentence: the change to hit, dodge and parry and the change to crit, as signed
  percents (`GetHitDodgeParryChance`, `GetCriticalHitChance`); against a raid boss, for melee only, the glancing
  chance and its damage penalty (`GetGlancingBlowChance`, `GetGlancingBlowPenalty`). A ranged weapon gets hit and crit
  alone, no glancing.
- **Character sheet's Hit tooltip** (`CharacterHitFrame_OnEnter`): melee hit, the off hand's when it differs while
  dual wielding, ranged hit for warriors, hunters and rogues only, spell hit (one figure, not by school), then a
  sentence per class on the hit to cap. Its own code holds miss tables by level (melee 5.0 / 5.2 / 5.4 / 9.0, spells
  4 / 5 / 6 / 17) that it never shows.
- So the game shows text, at two reference levels, as changes, never the whole outcome of a blow.

## 2. What addons and sites show, and how

| Where | Game | What | Against | Form |
|---|---|---|---|---|
| Forever Extended Character Stats | Forever | attributes; melee, ranged, spell crit and hit; armour, dodge, parry, block | nothing said | an expandable panel of plain values; « Protected » or « — » when the game hides them |
| CharacterStatsClassic, ExtendedCharacterStats | Classic | Base, Melee, Ranged, Spell, Defenses | nothing said | two columns of dropdowns, plain values |
| SinStats | Classic to Midnight, « wow forever compatible » | crit cap, crit against bosses, crit immunity, avoidance, expertise, spell power by school, per hand | **your target**: values « react to your current target », its level and debuffs | text, coloured caps (green when reached), gradients to caps, bars that can show « the missing portion », a Simulate button, percent or rating |
| Uncrushable Helper (TBC) | TBC | miss, dodge, parry, block, their sum against 102.4 %; anti-crit | a +3 raid boss | a verdict first: « UNCRUSHABLE (green) » or « CRUSHABLE — short by X.XX% (red) », ✓; planned buffs turn their rows blue; per-source tooltip |
| TankCaps (TBC) | TBC | uncrushable, crit immunity | raid boss; a target square: green, it can't crit you | two pass/fail readouts, « colour is the verdict », « numbers never round up »; hover lists every level 70 to 73 |
| Dejus Warrior Stats (TBC) | TBC | defence, miss, dodge, parry, block, crush-immune flag, hit, expertise | not said | green, yellow, red against thresholds |
| TankPoints | Wrath era | the whole table on you, « Hit < Crushing < Crit < Block < Parry < Dodge < Miss », pushed off past 100 % | mob level adjustable −20 to +20, default +3 | text and tooltips |
| Skada Avoidance and Mitigation | retail | measured: dodge, parry, miss, reflect, immune, block, absorbs, hits, crit, crush | real attacks | a meter window and breakdown |
| Damage meters (Details!, Skada) | all | per ability, measured | real attacks | bars, tooltips, a breakdown window (its outcome columns not read today; **from memory**: hits, crits, misses, dodges, parries, glancing and blocks per ability, with shares) |
| Theory pages (Magey's attack table, the Forever hunter wiki, Warcraft Wiki) | Classic/TBC, Forever | the roll | by level difference | the **stacked roll**: each outcome a slice of 1–1000 in its order (Magey: miss 1–80, dodge 81–145, parry 146–285, glance 286–525, block 526–575, crit 576–625, hit 626–1000); tables by level difference; « crit cap » as what the table leaves |

**What is liked.** No comment thread could be read (sign-in walls); the signals are what authors built on request:
values that follow the target (SinStats), a verdict before the figure with what is short (the tank tools), what-if
toggles (planned buffs, Simulate), bars to caps. No one shows every kind of attack, by level, as bars.

## 3. All the cases

**Melee, white hits** (original; Forever's glancing confirmed by the probe): one roll, in this order: miss, dodge,
parry, glancing, block, crit, hit.
- Per hand: each hand its own weapon skill (its kind's line); the off hand's hit apart on Forever's sheet; two weapons
  +19 % miss on white hits.
- From behind: no parry, no block (dodge stays).
- Against defence over your skill: miss 5 % + 0.1 % a point up to 10, 0.4 % a point past (the Forever hunter wiki's
  rule for ranged, the same), 8 % against a +3 boss at 300 and 1 % of hit suppressed (9 % to cap); dodge 5 % + 0.1 %
  a point; glancing 10 % + 2 % a point (the probe: 30 % and 42 % at 10 and 16 points, the game's own figure);
  crit lowered against higher levels (Forever hunter wiki: 1 % a level, 1.8 % more against +3, not on the crit from
  agility).
- The « crit cap »: what miss, dodge, parry, glancing and block leave; past it a crit takes a hit's place no more.
- Blizzard lists Forever's melee glancing penalty against higher levels as a known issue.

**Melee, special attacks (yellow)** (original): two rolls, landing first, then crit; no glancing; **from memory**: no
two-weapon penalty.

**Ranged: bow, gun, crossbow, thrown** (Forever hunter wiki, tested): miss, block (from the front, ~4–5 % seen),
crit, hit; never dodged, parried or glancing; two rolls (crit after it lands); the same for Auto Shot and the shots.
Warcraft Wiki says one roll and no block: the pages disagree, the Forever one is tested.

**Wand** (Forever): magic of its school, its own skill; which hit and which crit apply is the probe's to measure.

**Spells, by school** (arcane, fire, frost, nature, shadow, holy; original unless said):
- Hit by level: 4 / 5 / 6 / 17 % at +0 to +3, then 11 % more a level (PvP 13 % at +3); never below 1 % (**from
  memory**, the original server's floor). Hit from talents can be one school's.
- Crit by school (the game gives each: `GetSpellCritChance(school)`), rolled after it lands.
- The target's resistance in that school: partial resists of 0, 25, 50, 75 or 100 %, their average resistance / (caster
  level × 5) × 0.75, at most 75 %; 5 more a level the target is above you by the page's formula, 8 by its note
  (2026-12-01: section 9), which penetration can't take; spell penetration takes off the rest. Holy has no
  resistance.
- Binary spells (a debuff, a snare: all or nothing): resistance makes them miss whole.
- Damage over time: partial resists per tick in later versions; disputed for Classic.

**Your pets, totems and procs**: their own rolls (Forever: pets inherit the higher of your melee or ranged crit, and
expertise).

**The enemy on you, melee**: one roll: miss (5 % ± 0.04 % a point of your defence against its skill), your dodge, your
parry and block (from the front, the block with a shield), its crit, its crushing blows (three or more levels above),
hit. The probe: its crit 5 in 2,126 blows (0.24 %) where the rule says 5 %; 5 crushing blows from enemies 13 levels
above.

**The enemy's spells on you**: hit by level, your resistances by school, its crit.

**What the enemy is**: its level (below you too: fewer misses; under level 10 scaled down), a boss (?? counts +3), a
player (PvP: 0.04 % a point for all, no glancing, crit not lowered), its shield (it blocks you), its resistances by
school (unknown unless measured), where you stand (front or behind), its state (sitting: every blow a crit), its
debuffs (resistance and armour lowered).

**What is known of each figure**: the game's own rule, Blizzard's word, measured by the probe, the original game's,
or unknown (Data/Rules.lua's `known`).

## 4. Ways to show it

1. **Lines of text** per kind (the game, the stats addons): compact, no level, « obscure ».
2. **Changes at two reference levels** (the game's Skills tab): readable, partial.
3. **A verdict first**, green reached, red « short by X », ✓ (tank tools, SinStats' caps).
4. **Bars to a cap**, or of what is missing (SinStats).
5. **One stacked bar is one roll**, outcomes in their order (theory pages): the whole blow, what's left for crits,
   « no room for crushing ».
6. **One stacked bar per enemy level** (Ikar's pick of the sketches): the levels side by side, the target's row
   marked.
7. **A matrix** of outcomes by level or by kind (theory tables): dense, for a card.
8. **Following the target** (SinStats, TankCaps' square).
9. **What-if** in another colour (planned buffs; KaLi HUD's blue « would be » already).
10. **Measured beside computed** (Skada, the probe): the counts under the rule's bar.

## 5. What it means for KaLi HUD

Ikar's bars by level, for every kind, the same way: a stacked bar per enemy level (yours, +1, +2, a raid boss, your
target), its segments in the roll's order, each outcome one colour everywhere; front-only outcomes (parry, block)
marked, « from behind: none »; each segment's figure with what is known of it, and the probe's count where it has
one.
- Melee: the main hand; the off hand apart with two weapons; special attacks apart (two rolls, no glancing).
- Ranged: miss, block, crit, hit.
- Wand: as its school's spells or as ranged, asked till measured.
- Spells: a bar per school at the level chosen: missed by level, then crit; the target's resistance as partial
  resists only where it is known.
- On you: the enemy's table, miss, your dodge, parry and block, its crit, crushing; its spells by your resistances.

## 6. The first version, case by case (2026-11-30)

Ikar: "Implement the first version, we will iterate on the game after. Do not butcher the task. Do carefull analysis of
all the cases." What `UI/Hub/Infos/Rolls.lua` does with each case, and what it leaves to an asterisk (its question's
key). Rows: the character's level (I), +1 (II), +2 (III), a raid boss +3 (IV), the target (◎).

Since the same day's research some rows no longer hold (the miss, the dodge and the parry by level, the weapon skill,
the crit above, the spells' floor, the blows taken's crit): section 7 replaces them.

| Case | What the bars do | Asterisk |
|---|---|---|
| White hit, main hand | one roll: miss, dodge, parry, glancing (the game's own `GetGlancingBlowChance` at the hand's skill), crit, hit what's left, each within what those before it leave (two weapons against a « ?? » fill the roll before the glancing blows); a crit past the room lost, said in the bar's tooltip | — |
| Two weapons | each hand's white hits +19 % misses (27/28 % at +3); the off hand its own card, its own skill, hit and expertise, its crit the sheet's moved by the two skills' gap, a source row of its own under the crit's | `BOSS_HIT` at +3 |
| Special attacks | two rolls: miss, dodge, parry, then crit on what lands; no glancing, no two-weapon misses; a line for the warrior, rogue, hunter and druid, the shaman with Stormstrike learned, the paladin with Holy Strike (any of its eight ranks) or Crusader Strike | `SPECIAL` |
| Ranged weapon | miss, then crit on what lands (the Forever hunter wiki's two rolls); no dodge, parry, glancing | `RANGED`, `SHIELD` (its shots blocked from the front) |
| Wand | the ranged weapons' table and crit, its skill Wands; its magic resisted by the target's level as a spell's, an average in the tooltip (holy none) | `WAND` (spells' hit and crit the other possibility) |
| Miss by level | 5, 5.5, 6 % (Blizzard's word, unasked), +3 the pair 8/9 % drawn at 9; +4 and more the original sums (0.1 % a point to 10, then 0.4 %, the first point of the hit counting for nothing) | `BOSS_HIT`, `FAR` |
| Dodge by level | 5, 5.5, 6, 6.5 %; +4 and more 5 % + 0.1 % a point | `FAR` |
| Parry by level | 5 % (the game's), 5.5 and 6 % (the original's), +3 the pair 14/16.5 % drawn at 16.5, +4 and more the same pair | `PARRY_NEAR`, `BOSS_PARRY` |
| Weapon skill short or past its most | +0.04 % a point short to miss, dodge and parry, as much less a point past it (a race's, an item's: the Skills tab's, either way); unread: its most, asked | `SKILL_UNREAD` |
| Crit above | the larger of the Skills tab's 0.04 % a point and the original's 0.2 % a point past the skill | `CRIT_ABOVE` |
| Enemy's shield | none in the bars (no addon can see one) | `SHIELD` |
| From behind | the bars are the front's; the panels say no parry, no block behind | — |
| Target below you | 0.04 % a point less miss, dodge, parry; more crit | — |
| Target « ?? » | ten levels above (a world boss at the cap: a raid boss) | `SKULL` |
| Target a player | 5 % ± 0.04 % a point; no glancing; its dodge, parry, block its own, none drawn; never a raid boss's figures nor a creature's questions, three levels above or more | `PLAYER` |
| Spells, every school at once (Ikar's, 2026-11-30) | miss 4, 5, 6, 17 %, +11 % a level past +3 (PvP 13 % then +7 %), below 3, 2, 1 %; less the spell hit, never under 1 %; the crit a second roll on what lands, the sheet's one spell crit in the bars and the sources as the blows' (Ikar the same day: "why not show crit as for phisical ?"), each school's under them (one figure where all are the same); the level's resistance (5 a level above) as an average in the tooltip, holy none; the talents of one school's hit (Focalisation des arcanes, de l'ombre) not counted | `SPELL_FLOOR`, `FAR`, `SPELL_RESIST` |
| Blows taken | one roll: its miss 5 % ± 0.04 % a point, your dodge, parry and block 0.04 % a point lower above, as much higher below (block with a shield alone, none where the sheet gives none), its crit 5 % ± 0.04 %, crushing 2 % a point of its skill past your defence (at most its most) less 15 (15 % at +3, nearer with a defence short of its most: the game's own sum, Camelot's `GetEnemyCrushingBlowChance`, never shown), hit what's left, each within what those before it leave; a player crushes none, its crits its own, none counted | `AVOID_LEVEL`, `ENEMY_CRIT` (probe 0.24 %) |
| Enemy spells on you | no bars: they land by the levels alone, whatever their school, no gear moving it; each resistance's card says level by level what it takes off on average (5 or 8 more a level you stand above the caster: section 9), at most 75 % | `ENEMY_SPELL`, `RESIST` where the 75 % holds (the sheet counts on past it) |
| A row's rating (Ikar's, 2026-11-30) | what a blow comes to on average, a plain hit's damage the 100: misses, dodges, parries 0, a glancing blow less the game's cut (`GetGlancingBlowPenalty`), crits 200 % with weapons and 150 % with spells, less what the level resists; the blows taken: crits 200 %, crushing blows 150 %, a blocked blow whole, then the armour's cut against that level (`GetArmorEffectiveness`); on the line, after each bar, in the card's effects, its sum in the tooltip | `CRIT_DAMAGE` (talents raising a crit's damage not counted) |
| A bar's tooltip | each figure in the bar's order, the plain hits before the crits (Ikar's), its stretch of the roll for a kind that rolls once where the game's roll has it (the crits' before the plain hits'), where it comes from (the game, Blizzard's word, the original game, measured in play, two figures) | — |
| A fight | the game hides its figures: nothing drawn | — |

An item, a talent or a consumable under the pointer: each line says what would land with it, in the blue; a card kept
open draws its rows as they would be, a row that would change with its numeral in the blue, its tooltip each figure as
it is and as it would be (an off hand tried or emptied, a weapon of another skill, a shield, each value's own change).

Not in this version: a binary spell's whole resists and the partial resists' bands (the panels say them), damage over
time, the pets and totems, an enemy's techniques and dual wielding, an enemy's shield (no addon can see it).

## 7. The rules after the research of 2026-11-30

Ikar, of the probe's blows pooled (3,781 on his shaman of levels 28 to 30, 890 of his mace's, 570 spells): "the enemy
miss me also seems suspicious. Could you do a more in depth reasearch on the web about theses numbers 8 cases ? or 10 if
you find anything. Take your time."; then: "Ok, update everything with all theses informations." Ten cases. The rows of
section 6 they replace: the miss, the dodge and the parry by level, the weapon skill short or past its most, the crit
above, the spells' floor, the blows taken's crit.

First, what is the game's and what is not. The Skills tab's 0.04 % a point (`SkillsFrame.lua`'s `GetHitDodgeParryChance`
and `GetCriticalHitChance`) and the sheet's `GetEnemy*` (`PaperDollFrameStats.lua`) are sums written in the interface's
Lua, not calls of the game's: they say what Blizzard's interface shows, not what the server rolls.
`GetGlancingBlowChance` and `GetGlancingBlowPenalty` alone are the game's own, and return the original game's sums
exactly.

| Case | Seen in play (the probe) | What the sources say | What the HUD does | Left open |
|---|---|---|---|---|
| 1. The enemy's blows that miss you | 221 of 3,781 blows (5.85 %); the sum gives 5.46 %, inside the count's range. At +2: 8 of 214; at -3 and below: 25 of 269. | The sheet's own code (`GetEnemyChanceToMiss`: 5 % and 0.04 % a point of defence past its skill), the original game's the same. | Kept. Solved. | — |
| 2. The enemy's critical strikes on you | 6 of 3,781 blows (0.16 %) where the rule gives 4.5 %, at five gaps from 33 points under the defence to 57 past it. | forever-bugs #620 (2026-11-24, open): 0.1 to 0.9 % of 196,769 logged blows, whatever the level and the defence (non-tank shamans 51 of 10,746, 0.47 %). Two threads of the official forums, 2026-11-08 and 09, "Mobs can't crit", no answer of Blizzard's. The pets' same 0 % fixed on 2026-11-24 and 25 (#556). | « Critiques subis » and the enemy's bars 0.3 %, « Vu en jeu », asked (`ENEMY.critSeen`, `ENEMY_CRIT`). The Défense card's thresholds the rule's 5 %, asked. | A fix of Blizzard's brings the 5 % back: the tracker's issue to read again. |
| 3. Crushing blows | 5 of 34 three levels above (14.7 %), none below. | The sheet's `GetEnemyCrushingBlowChance` (2 % a point of its skill past the defence, less 15); #620: "Crushing blows look correct". | Kept. Solved. | — |
| 4. Your blocks | With a shield 60 of 1,519 (3.95 %) for the sheet's 5.4 %; with none read, 3 of 815. | The original game blocked nothing with the shield on the back, till its patch 2.1.0 (Warcraft Wiki's undocumented changes; vmangos #2157's test; a Season of Discovery thread). Not verified in Forever. | The HUD unchanged. The probe now counts the blows taken with the weapons on the back apart, and keeps a block with no shield read whole. | Not solved: the next readings tell whether the shield on the back is it. |
| 5. Your blows that miss | 7 of 890, the enemy's defence from 37 points under the mace's skill to 20 past it; 5 of the 142 past 10 points, all five in the 41 blows at 20 points, with 6 % of hit. | Magey's attack-table wikis (Beaza's sums): 5 % and 0.1 % a point of the enemy's defence past the skill, 0.2 % a point once past 10, where 0.2 % of hit a point past 10 counts for nothing. They give 4.6 of the 890; the Skills tab's 0.04 % a point 0.2. forever-bugs #192 (Magey, Forever's beta, two levels above at a full skill, 3,835 blows): 5.89 % missed for the sums' 6. | The original's sums from the real skill (`WEAPON`), the hit ignored asked (`HIT_IGNORED`: two figures). | The hit ignored: the raids, from 2026-12-09, and more blows. |
| 6. Your blows parried | 56 of 890; past 10 points 24 of 142 (the sums' 20.4, the tab's 8); one level above 9 of 82, two above 15 of 67. | The same wikis: 5 % and 0.1 % a point, 0.6 % a point once past 10 (a raid boss's 14 %), the skill counted to the level's most. #192: 413 of 3,835 parried two levels above at a full skill, 10.77 %, where the sums give 6 (open, « Seen »). | The original's sums; two levels above Forever's 10.8 % where they give less (`PARRY_FOREVER`), asked (`PARRY_NEAR`). A raid boss's 14 or 16.5 % as before. | One level above (5.5 % by the sums, 9 of 82 seen) and what Forever does past 10 points. |
| 7. Your blows dodged | 44 of 890: the sums give 48.8, the tab's 46.2. Both fit. | The same wikis: 5 % and 0.1 % a point. | The original's sums. Solved as far as the count tells. | — |
| 8. Your critical strikes | 62 of 890 for the sums' 82 (the tab's 91); past 10 points 2 of 142 for 11. | The same wikis: 0.2 % less a point of the enemy's defence past the skill (capped at the level's most), 0.04 % more a point the other way; 1.8 % more off against a raid boss. #192: 2.97 % two levels above at a full skill for the sums' 2.72 (the tab's 4.32). | The original's 0.2 % a point from the real skill, asked past 10 points (`CRIT_ABOVE`: fewer still seen). | In conflict still at a skill short: a crit rolled on the plain hits alone would give 56.5 of the 890. The 1.8 % and the cap at the level's most not counted. |
| 9. Your spells that miss | None of 570 with 6 % of hit, at the character's level to two above (a floor of 1 % would have missed some 6). | The game's own text, `CR_DEFAULT_HIT_CAP_TOOLTIP`: « To never miss » 4 % at the character's level and 17 % against a raid boss, the whole of the tables' misses (the original game kept 1 %: 3 and 16 %). The Forever guides read it so; Blizzard unconfirmed. | No floor (`SPELL_FLOOR` gone): one figure a level. | A raid boss's 17 %: the raids. |
| 10. Glancing blows | The chance seen at every gap the game's own (24 to 50 % at 7 to 20 points); the cut unmeasured, a fight hiding the amounts. | The game's two calls return the original game's sums (10 % and 2 % a point; the cut the mean of 1.3 less 0.05 a point, 0.91 at most, and 1.2 less 0.03 a point, 0.2 to 0.99). Blizzard's known issues of the beta (Kaivax, 2026-09-17): the chance right for melee characters, the cut wrong against higher targets, the sheet's figures "not accurate (work in progress)"; never seen marked fixed. | Kept: the game's own calls. | The cut: the game's word alone. |

The sums, by the gap of the enemy's defence (five points a level) to the weapon skill (Rules.lua's `WEAPON`): missed 5 %
+ 0.1 % x gap to 10 points, 5 % + 0.2 % x gap past them, less the hit, of which 0.2 % x (gap - 10) counts for nothing;
dodged 5 % + 0.1 % x gap; parried 5 % + 0.1 % x gap to 10 points, 5 % + 0.6 % x gap past them, the skill no more than
the level's most; the crit the sheet's less 0.2 % x gap, or more by 0.04 % a point of skill past the defence.

## 8. What a technique is (2026-12-01)

Ikar: "and what about the application of phisical techniques ? I didn't see them. How does the game separate techniques
from spells ? Are they even separate ?", then "Again. What is a technique ? How it is defined ?" What the game's own
tables say, what the original game did with it, what stays open.

- **The game's data, certain.** Every ability is a spell, one table. Each carries how its target defends against it,
  `SpellCategories.DefenseType` of build 71139: 0 none, 1 magic, 2 melee, 3 ranged (checked on Heroic Strike 78 and
  Sinister Strike 1752, melee; Frostbolt 116 and Earth Shock 8042, magic; Auto Shot 75 and Aimed Shot 19434, ranged).
  Its school is another field, `SpellMisc.SchoolMask`, and the two cross: Lava Lash 408507 melee of fire, the paladin's
  Holy Strike melee of holy, most of its judgements ranged of holy, Arcane Shot 3044 ranged of arcane, the warrior's
  Thunder Clap 6343 magic of the physical school. The automatic shot is itself a spell marked ranged; the melee's
  automatic blow is no spell (its button, 6603, carries no mark). A technique, as the HUD means it: a spell marked
  melee.
- **The classes, by that mark** (their lines' damaging spells, the talents' and the runes' among them, each rank
  counted): warrior 68 melee, 6 magic of the physical school; rogue 72 melee; hunter 42 melee, its shots ranged, 16 of
  the physical school, 21 arcane, nature or shadow; druid 55 melee; paladin 18 melee of holy, 1 melee physical, 16
  ranged of holy; priest, mage, warlock magic. The shaman: two, Stormstrike (17364, level 40) and Lava Lash (408507, its
  rune, the off hand's), the rest magic. Windfury: the weapon's enchantments (283 and its ranks) give a hidden aura
  (439431), and two spells of its name are marked melee, physical, the weapon's damage (439440, 439441): which the aura
  fires is the server's, not in the tables; the totem's enchantments fire 8516, 10608, 10610 themselves, marked melee.
  The HUD's list for the shaman (Tried.SPECIAL_SPELLS) holds Stormstrike alone: Lava Lash and Windfury asked to Ikar.
- **The original game's rules by the mark** (an emulator of its server, vmangos, `SpellCaster.cpp`, read 2026-12-01):
  none always lands; magic rolls the spells' table (`MagicSpellHitResult`), its crit the school's spell crit, 150 %;
  melee and ranged roll the blows' own (`RollMeleeOutcomeAgainst`, the spell given), their crit the weapon's, 200 %. The
  19 % of two weapons is the white hits' alone (`GetMeleeMissChance`: no spell), which section 3 had from memory. The
  armour cuts by the school, physical, whatever the mark.
- **Where the sources disagree.** A technique's crit: a second roll on what lands by the guides (Warcraft Wiki's attack
  table, Engadget's « Theorycraft 101 », seen as search summaries only; a talk page of 2008 disputes it), the same roll
  as its miss, dodge and parry by the emulator. The card draws two rolls and its panel says so as the original game's:
  5.4 % or 6.1 % of crits on the test character's bar against a target a level above. The glancing blows: none for a
  technique by the panel; the emulator lets one that takes the next swing's place (Heroic Strike) glance as a white hit.
  The crit's roll asked to Ikar; neither changed.
- **What can't be measured.** The game tells addons each blow's outcome and not which ability made it (UNIT_COMBAT; the
  combat log is the secure code's in this build): the probe can't tell a technique from a white hit.
- **The game's words.** « Techniques » is its French for any ability (`ABILITIES`); its hit tooltip names three kinds, «
  Techniques en mêlée », « Attaques automatiques en mêlée », « Sorts » (`DEFAULT_STAT_HIT_CHANCE_TOOLTIP`): the HUD's «
  Application, techniques », under Mêlée, is the first.
- **The lines, his list** ("technique application, shot application, spell application, right hand application, left
  hand application, ranged phisical application, wand application"): all there, the automatic shot and the shots one
  line, the same mark and the same roll (the Forever hunter wiki's); his "if they are the same data, keep them".

The table isn't among the reference copies: fetched from wago.tools for the build into a folder of the session's own,
read by a script of the session's (each class's lines by `SkillLineAbility`, the marks, the schools, `SpellEffect`'s
damage). `hud/tools/make_effects.py`'s list of fetched tables doesn't hold it.

## 9. The level's resistance: two figures (2026-12-01)

Found in the review of the round: `RESIST_PER_LEVEL` was 5, « known: original », and its panel said so as known. The
page it cites, Warcraft Wiki's Resistance (read 2026-12-01, a page it marks as outdated), gives both: its formula, «
effective resistance rating = Rb + max((Lt - Lc) * 5, 0) - min(P, Rb) », 5 a level; and a note, « For every level that a
mob had over the player, there was 8 resist (believed; the exact number may have been higher) added », « For boss
fights, this means there was 15-24 resistance added ». Both before Cataclysm, neither set apart for the original game;
spell penetration takes none of it by either. A Classic guide (Warcraft Tavern's fire resistance) uses 5, « generally
believed ». Nothing of Forever's says either, and the game tells addons no amount resisted (the combat log is the secure
code's): not measured. The HUD: both figures, asked (`LEVEL_RESIST`), the bars the higher; one level above a level 23,
3.3 % or 5.2 % of a spell's damage on average (5 or 8 points over 115, three quarters of it).

## Sources

- Forever's client: `reference/wow-ui-source`, Camelot `SkillsFrame.lua` and `PaperDollFrameStats.lua`.
- Forever Extended Character Stats: https://www.curseforge.com/wow/addons/forever-extended-character-stats
- CharacterStatsClassic: https://www.curseforge.com/wow/addons/characterstatsclassic ;
  ExtendedCharacterStats: https://github.com/BreakBB/ExtendedCharacterStats
- SinStats: https://wowinterface.com/downloads/info25939-SinStatsCharacterStatsClassicBCCMists.html ,
  https://www.wowinterface.com/downloads/info25978-SinStatsCharacterStatsMidnight.html
- TankPoints: https://www.curseforge.com/wow/addons/tank-points ; Uncrushable Helper:
  https://www.curseforge.com/wow/addons/uncrushable-helper-tbc ; TankCaps: https://www.curseforge.com/wow/addons/tankcaps ;
  Tanker Stats: https://www.curseforge.com/wow/addons/tankerstats ; Dejus Warrior Stats:
  https://www.curseforge.com/wow/addons/dejuswarriorstats-tank ; Skada Avoidance and Mitigation:
  https://www.curseforge.com/wow/addons/skadaavoidancemitigation
- Details!: https://www.curseforge.com/wow/addons/details ; Skada: https://www.curseforge.com/wow/addons/skada
- Forever hunter wiki, Ranged Attack Table:
  https://github-wiki-see.page/m/classic-hunter/forever-hunter/wiki/Ranged-Attack-Table
- Magey, attack table: https://github-wiki-see.page/m/magey/tbc-warrior/wiki/Attack-table
- Warcraft Wiki: https://warcraft.wiki.gg/wiki/Attack_table , https://warcraft.wiki.gg/wiki/Resistance ,
  https://warcraft.wiki.gg/wiki/Critical_strike , https://warcraft.wiki.gg/wiki/Crushing_blow
- Forever's community bug tracker: https://github.com/ClassicWoWCommunity/forever-bugs (#620 the creatures' crits and
  crushing blows, #192 Magey's 3,835 blows two levels above, #556 the pets' crits)
- The official forums: https://us.forums.blizzard.com/en/wow/t/bug-mobs-cant-crit/2406768 ,
  https://us.forums.blizzard.com/en/wow/t/mobs-arent-critting/2406456 ; the beta's known issues (Kaivax, 2026-09-17):
  https://us.forums.blizzard.com/en/wow/t/2352687
- Magey's attack tables (Beaza's sums): https://github.com/magey/classic-warrior/wiki/Attack-table ,
  https://github.com/magey/tbc-warrior/wiki/Attack-table
- A block with the shield on the back: https://warcraft.wiki.gg/wiki/Patch_2.1.0_(undocumented_changes) ,
  https://github.com/vmangos/core/issues/2157 ,
  https://eu.forums.blizzard.com/en/wow/t/block-only-works-when-weapon-is-unsheath/509663
- Guides that repeat the original game or the sheet, no measure of their own: warcrafttavern.com's stats,
  chaosboost.com, mmonster.co, rankedboost.com (its hit page: "still being checked"); the spells' floor read as gone by
  sheephappens.app and conquestcapped.com's hit guide.
- The marks of build 71139: https://wago.tools/db2/SpellCategories?build=1.60.1.71139 ; the original game's emulator,
  how a spell lands and crits by its mark:
  https://github.com/vmangos/core/blob/development/src/game/Objects/SpellCaster.cpp ; the techniques' two rolls, the
  guides: https://www.engadget.com/2010/05/10/theorycraft-101-the-melee-hit-table-page-2/ , disputed:
  https://warcraft.wiki.gg/wiki/Talk:Hit
- The level's resistance, its two figures: https://warcraft.wiki.gg/wiki/Resistance ; a Classic guide's 5:
  https://www.warcrafttavern.com/wow-classic/guides/fire-resistance/
- Not reachable today: Warcraft Logs (403), the wowsims Forever sim's page (scripted), the addons' comment pages.
