# Mistakes

What went wrong in the addons, why nothing said so, and what says so now. Kept since 2026-12-16 (Ikar, the day before:
"we need to keep track of our mistakes, we need to develop a process"): the attributes' since their first day,
2026-11-19, everything else's from 2026-12-15 on. What came before is in each addon's `docs/design.md`.

- **One entry a cause**, its instances in it, the newest first; written with the fix, in the same change, whoever found
  it and however small. A mistake caught before any release counts too: the next of its kind may not be.
- **What to do with a mistake** is a recipe of [AGENTS.md](AGENTS.md), « A wrong figure, or any mistake ».
- **`python -I tools/run_tests.py` holds this file to its word** (`tools/kali/mistakes.py`, where the form of an entry
  is): one without its cause, or whose guard is no longer there, fails the run. It counts who found them. The process
  works when Ikar's share goes down.

## The kinds

| Kind | What it is | What stops it now |
| --- | --- | --- |
| misread | The game's data read wrong: a mask, a rank, a sign, one column for another | When the data is made, each effect is held against its spell's own words (`hud/tools/effects_words.py`); in play, against the game's words of the moment (`Stats/Words.lua`) |
| unread | A source, a flag or a column nobody had read, passed over in silence | `hud/tools/make_effects.py` stops on any kind, flag, column or condition that `effects_read.py` doesn't say what to do with |
| condition | A bonus counted where its condition isn't met | The conditions come from the data's flags and the spells' words; scenarios `conditions`, `parts`, `columns` |
| rule | A sum or a figure of another version of the game, or a guess | `Stats/Rules.lua` says where each figure comes from and whether it is known; static `rules` holds them against Blizzard's files |
| sum | The right parts put together wrong: twice, added for multiplied, cut elsewhere, a sign | Scenario `model`: two hundred characters on a simulated server, every line to the unit, and thousands with `--deal` once a sum changed; scenario `sheet`: Blizzard's own character sheet run beside ours |
| hidden | A gap the card swallowed: in « Base », in « Autres », an unknown given as known | Each base has a source of its own, what is left over is said and kept (`StatCheck.lua`), and the live judge holds each thing that comes or goes against its card (`Stats/Measure.lua`) |
| stale | Data older than the game | `tools/kali/fresh.py`, at each whole run and before each release |
| outside | Another addon, or Blizzard's interface, changed under us | The HUD's self-check says at login what it no longer recognises |
| guard | A test that guards nothing, or a fake that answers what the game doesn't | Every deliberate break of the files changed, once (`tools/breaks.py --in`) |
| unasked | The answer was in the game's records, and nobody had read them | `hud/tools/measures.py`, the recipe's first step |
| said | Something untrue told to Ikar or to the players | `tools/release.py --dry-run` refuses while something known is pending |

## The entries

### 2026-12-17 · What heals every few seconds, among the buffs alone
A debuff that slows and heals (462467, 5,000 health every 2 s) gave nothing on « Régénération de santé », since
2026-11-23; tried, it did.
- Found: The simulated server, one character of sixteen thousand. Missed: a check and its break had held the debuffs out
  since 2026-11-27, written from what the code did, not from what the game does. A check says where its rule comes from.
- Kind: guard. Guard: `model: what a debuff heals every few seconds not counted`.

### 2026-12-17 · Thirty recipes that take none of an essence
KaLi Recipe's data of build 71427, made on 2026-12-15 and not published: a reagent Blizzard takes out of a recipe keeps
its place in the table with a count of 0, and the data listed it: « Utilisé dans » named the recipe on it.
- Found: The probe: the game's own amounts of 1,289 recipes. Missed: no recipe had a count of 0 before this build,
  and the data was held to its generator and to its form, not to the game.
- Kind: misread. Guard: `data: a reagent taken out of a recipe, kept with none of it`.

### 2026-12-17 · A set's next bonus, kept among the sources, counted as had
A row « (2/3) » says what one piece more would give. It stood marked in the list of what one has, where every sum had
to leave it out, and two didn't: the speed (« Erreur de l'add-on »), and the mana kept while casting, 15 % one doesn't
have on two pieces of a set, since 2026-11-23. It now has a list of its own, which no sum reads.
- Found: The simulated server, the first at its first run, the second over three thousand characters. Missed: the first
  was mended where it showed, not where it came from; and few of two hundred characters are a piece short of such a set.
- Kind: condition. Guard: `next pieces: counted as had, among the sets' bonuses`,
  `next pieces: what one would keep of the mana while casting counted as kept`, `hud/tools/run_tests.py: --deal <n>`.

### 2026-12-17 · The live judge's own faults, none of them released
What it measures goes onto the cards, and seven cases of it were wrong: a thing that gives nothing forgotten as it
goes; the same thing worn twice; a gift the game has in its own base and the data doesn't, two errors that hid each
other; its own rounding, « -1 » on a right card; a figure the game holds at 0 taken for a measure; a haste in place of
another; a buff the game hides from addons, in a battleground's match, taken for one gone.
- Found: A review for the first two and the last, then the simulated server made to give otherwise than the data, over
  thousands of characters. Missed: `model` held the judge to say nothing where the data is right, and no test had made
  the data wrong to see what it would say, nor hidden a buff while its figures stayed.
- Kind: guard. Guard: `corrected`, `judge: a thing that gives nothing forgotten as it goes`,
  `judge: a thing worn twice corrected once for both`, `judge: an attack power's base moved not heard`,
  `judge: a measure's own cut said a mistake`, `judge: a value held at 0 measured`,
  `judge: a haste in place of another judged by its own alone`, `judge: the auras the game hides taken for gone`.

### 2026-12-16 · Blizzard's interface read five builds behind
The static checks (the API's names, the needs, the sheet's texts) read a copy of build 71037, of 20 November, while the
game went from 71091 to 71427. Nothing of the addons was broken by it: checked since against 71427.
- Found: A review, writing `fresh.py`. Missed: nothing compared the copy's build with the game's; each check said « this
  build's » of whatever it read.
- Kind: stale. Guard: `tools/kali/fresh.py: wow-ui-source/version.txt`.

### 2026-12-16 · The game cuts a value to a whole, the cards did not
« Erreur de l'add-on -1 », in red, on about half the values under a share: the game cuts them after their shares, the
card held its own sum uncut against it. Since the shares are worked out, 2026-11-20.
- Found: The simulated server, at its first run. Missed: the fake's figures were round ones written by hand, and no kept
  card had a share on an odd sum.
- Kind: sum. Guard: `model`, `model: a point lost in the game's cut the addon's mistake`,
  `judge: a share's cut a measure`.

### 2026-12-16 · A value the game holds at 0 said to miss something
A spell damage lowered past 0, a chance one doesn't have (a parry without a weapon), an avoidance past 100 %, stacks
that leave nothing: « Autres +N » or « Erreur de l'add-on » for what the game had simply not given or taken.
- Found: The simulated server. Missed: no test had a character weakened below its own bonuses.
- Kind: sum. Guard: `model: a figure held at 0 said to miss something`,
  `model: a chance one hasn't said to miss its rating`, `model: the avoidance past all the blows the addon's mistake`,
  `model: a share past all of it turns the figure over`.

### 2026-12-16 · Shares of a base, and weaknesses to a school
Two shares of the same base were added where the game multiplies them; the attack power's base was cut before a share of
an attribute was added, a point off; a resistance lowered by a share of its base (142), or by points (83), wasn't read.
- Found: The lists, then the simulated server. Missed: each share had been tested alone, never two on one value.
- Kind: sum. Guard: `columns: the shares of a base added`,
  `model: the attack power's base cut beneath a share of the whole`,
  `model: a resistance lowered by a share of its base unread`, `model: a resistance's base points unread`.

### 2026-12-16 · Mana kept while casting, without its source
An item that only keeps a share of the regeneration while casting had no row; what Innervate keeps was said without its
raise; more than all of it could be kept.
- Found: The simulated server. Missed: no character played or kept had such an item, nor Innervate on.
- Kind: sum. Guard: `model: an item that only keeps regeneration without a row`,
  `model: what is kept casting not raised with the spirit's`, `model: more kept casting than there is`.

### 2026-12-16 · Counted for the wrong hand
A critical strike bound to a weapon counted with that weapon in the off hand alone.
- Found: The simulated server. Missed: no character played or kept held such a weapon in the off hand alone.
- Kind: condition. Guard: `model: a critical strike of the off hand's weapon counted for the main's`.

### 2026-12-16 · The armour ignored, « -9 % » in red
Serrated Blades' share of the armour ignored is a gain, and was written and coloured as a loss.
- Found: The simulated server. Missed: the sign is turned for the points (the data lowers the enemy's armour), and the
  share went through the same line.
- Kind: sum. Guard: `model: a share of the armour ignored said lowered`.

### 2026-12-16 · What would be, with an item, a talent or a potion tried
Up to 15 health off (an attribute's fraction not cut), haste raises added where they multiply, figures below 0, a buff
dropped with one of two items that give it, a heal worth a share of the health not following the stamina tried, and
(2026-12-17, over thousands of characters) a weapon skill left out when an enchantment gives it and not the item, and
an enchantment's bonus the game shows as a buff kept once its item is taken off (two enchantments of 1,384); the world
buffs of a scroll tried in a raid, where they count for nothing; what would bring back a value held at 0, given as sure
beside a source whose amount isn't known.
- Found: The simulated server, which plays the change and reads the character again. Missed: the estimate was tested
  against sums written by hand, one source at a time.
- Kind: sum. Guard: `model: what would be not cut as the game cuts it`, `model: a haste tried added to the others`,
  `model: a value tried goes below 0`, `model: a buff its twin gives gone with what one takes off`,
  `model: a heal of the most health by the health as it is`,
  `model: a regeneration's spirit raised by no share in what would be`,
  `gaps: a weapon skill an enchantment gives not followed`,
  `gaps: the buff of a worn item's enchantment kept with another item tried in its place`,
  `model: a world buff tried counted in a raid`,
  `model: what would bring a value held at 0 back said for sure beside a source of no figure`.

### 2026-12-16 · Columns and flags of the game's tables nobody had read
Enchantments' bonuses numbered 84 and more (gloves, oils), stacks counted once (286 spells), the 40-player raids' own
figures (11 spells), the trade four sets ask, a bonus of the outdoors alone, two talents off in battlegrounds.
- Found: The lists: every column and flag of the tables read, written out. Missed: the generator read what it knew and
  passed over the rest without a word.
- Kind: unread. Guard: `static generator`, `hud/tools/effects_cases.py: a column nobody has read`,
  `hud/tools/effects_cases.py: a flag nobody has read`,
  `hud/tools/effects_cases.py: an enchantment's stat of a new number`, `columns: an aura's stacks count for one`,
  `columns: a raid's own figures not read`, `columns: a set's trade not asked`,
  `columns: a bonus of outdoors counts within`, `columns: a talent off in battlegrounds counts in one`.

### 2026-12-16 · Amounts nobody can know, given as known
Eighteen spells whose amount is drawn at random, or goes by the combo points spent, were said with the data's middle
figure and no asterisk.
- Found: The lists (the same). Missed: the columns that say so (`Variance`, `EffectPointsPerResource`) weren't read.
- Kind: hidden. Guard: `hud/tools/effects_cases.py: an amount at random`,
  `hud/tools/effects_cases.py: an amount by combo points`, `columns`.

### 2026-12-16 · Twenty-one breaks that nothing caught any more
Twenty of the 750 on the attributes, then one more once a hundred were added; behind one of them a real fault: a copy of
« Soins reçus par soin » on the bar hadn't followed what is under the pointer since 2026-11-27. Twelve more, new ones,
showed talents no test had ever held.
- Found: The sweep. Missed: a break was run when it was written and never again, while the code and the tests moved.
- Kind: guard. Guard: `tools/breaks.py: --in <part of a path>`, `healing`, `parts`.

### 2026-12-16 · A question left open that the game had answered
Which way Blessing of Kings stands in the game's figures had been « to see in game » since 2026-11-20, the cards
choosing the reading that left less unexplained. Twenty attributes in the records already kept gave one answer.
- Found: A review of the kept records. Missed: the questions were written in the design record, the answers in the saved
  files, and nothing read the one against the other.
- Kind: unasked. Guard: `measured`, `hud/tools/measures.py: what today's cards don't explain`.

### 2026-12-16 · The rework's own, none of them released
Power Infusion doubled by a correction laid over it, two forms' masks read below 0, what is eaten counted twice, the
seated health taken for the standing one, the haste held at 0 as a spell's damage is, the spirit's rate of a shaman
nearly every class's, 47 KB more at each reading of the sheet, the health kept in a fight held at 100 % as the mana is.
- Found: The tests, each the same day, the last over nine thousand characters. Missed: not missed; here for the guards
  that worked.
- Kind: misread. Guard: `measured`, `model`, `lean`, `static generator`,
  `regen: a seated figure taken for the standing one`,
  `regen: the health's shares kept in a fight held at all of it, as the mana's`.

### 2026-12-15 · A release that kept quiet about what was pending
KaLi HUD 0.9.10 went out with the tables of 71139, replaced the day before; the new ones were known and not said until
Ikar asked. Then « nothing is wrong with 0.9.10 » was said, and it wasn't so. (Ikar: "you seems quite confused, why did
you missed it ?")
- Found: Ikar. Missed: what was known stood in a working note, and no step of a release asked for it.
- Kind: said. Guard: `tools/release.py: --behind`.

### 2026-12-15 · Talents read from an old definition, and five figures corrected live
Lightning Reflexes at 2 % a rank for 1 %; five values the servers had corrected since the build, which no table of the
build holds.
- Found: The lists (every talent's definitions), and the client's own cache. Missed: the tables were taken for the game.
- Kind: stale. Guard: `hud/tools/effects_cases.py: a talent's old definition beside the one its tree shows`,
  `tools/kali/fresh.py: def corrected`, `words: another figure than the data's not believed`.

### 2026-12-15 · « +13 % » to every school of spells: the wand's talent
Wand Specialization raises all schools in the data, and says « with Wands » in its words; the hunter's Ranged Weapon
Specialization and a scope's chance to hit the same. And the wand's own damage, which the game's figure gives without
it, didn't name it.
- Found: Ikar, in game ("I see +13% damage to all school spells, why ?"; "why I don't see it in my wand damage ?").
  Missed: the weapon a spell asks for was read to know whether it counts, not for which attacks.
- Kind: condition. Guard: `spells' share: a wand's or a bow's talent counted for the spells`,
  `wand's talent: the game's figure taken as it is`, `conditions: a scope's hit counted for the melee`,
  `hud/tools/effects_cases.py: a wand's share counted for all`.

### 2026-12-15 · Bonuses one doesn't have, counted all the time
Nineteen talents one casts counted for being learnt (Mortal Strike gave its own warrior -50 % of healing), and 57
bonuses whose words set a condition: Lone Wolf with a pet, Spirit Weapons with Rockbiter, an item's in one zone.
- Found: A review, on Ikar's "any other mistake like that ?". Missed: a talent learnt was taken for one that is always
  on; the data's flag for those, and the words of the others, weren't read.
- Kind: condition. Guard: `conditions: a talent one casts, an item's bonus of some zones, counted all the time`,
  `conditions: Lone Wolf counted with a pet`, `conditions: Spirit Weapons the same with Rockbiter`,
  `hud/tools/effects_cases.py: a condition in the words alone`.

### 2026-12-15 · World buffs and talents a script gives, without a row
Thirteen world buffs (what they give is on a hidden spell) and seven talents whose amounts are in their words alone.
- Found: The lists. Missed: a script's effect has no value in the data, and was left out as having none.
- Kind: unread. Guard: `effects: a world buff's hidden spell not read`, `parts`,
  `hud/tools/effects_cases.py: a script's effect whose words give a value`.

### 2026-12-15 · Figures taken from the original game that Forever changed
The mage's and the priest's base health 10 short, the spirit's mana and health under 50 points at the rate past it, a
fishing pole's skill, two reductions of the healing taken multiplied where the strongest counts.
- Found: The probe's records, and the original server's code read again for the healing. Missed: the rules were written
  as known from what one shaman had shown, above 50 of spirit.
- Kind: rule. Guard: `static rules`, `effects: a mage's base health ten short`,
  `regen: the mana past 50 of spirit at its first rate`, `effects: a fishing pole's skill unread`,
  `effects: two reductions of the healing taken multiplied`.

### 2026-12-15 · The map gone from the plate with FlareUI 7.3.10
FlareUI began to answer for the minimap's shape even with its own map off; the HUD took any addon that answers for one
that has the map.
- Found: Ikar, in game ("we have just lost the map from kali hud ..."). Missed: every addon read until then answered
  only when it had the map.
- Kind: outside. Guard: `map away: an addon that says the map is round taken for one that has it`.

### 2026-12-02 · A creature's debuff at the character's own level
« Blessure infectée +6 » for 10: the points grow with the caster's level, and the caster isn't the character. The raise
of a damage taken was written in green, too.
- Found: Ikar, in game ("the game tooltip say +10"). Missed: the game gave no figure for the aura, and the card worked
  one out without an asterisk.
- Kind: hidden. Guard: `debuff`.

### 2026-11-28 · Rockbiter's attack power, a part of it without a name
Elemental Weapons raises what the enchantment gives; the card gave the whole to « Autres ».
- Found: The probe. Missed: a talent that changes another spell's points had no reader.
- Kind: unread. Guard: `probe 2026-11-28: Rockbiter's talent share not named`.

### 2026-11-24 · « Erreur de l'add-on -20 » on every druid, -10 on every caster
Their class's own attack power is below 0, and every base below 0 was named the addon's mistake. In the same days, the
block value's missing point was taken off with a shield alone, then off every class.
- Found: A player, by issue #5. Missed: the one character played was a shaman, whose base is above 0.
- Kind: rule. Guard: `issue 5: a class's own attack power below 0 read as the addon's mistake`,
  `block value: the point taken off with a shield alone`, `block value: the point taken off every class`.

### 2026-11-23 · What gives mana by itself, and what is kept while casting
Fifty-six spells that give mana every few seconds were on no card; Innervate's two shares were added in one; a share
kept while casting was read as a raise out of it.
- Found: A review, after Ikar's "the mana regen do not takeinto account buff camp, why ?". Missed: the generator knew
  these spells and left them out, and the card had no line to say so.
- Kind: unread. Guard: `regen: an aura's gain every few seconds left out`, `regen: Innervate's two shares added in one`,
  `regen: a share kept while casting counted out of it too`.

### 2026-11-22 · The camp's benefits in « Autres », then at another level's figures
The game hides them from addons; its tooltip says them, at the character's level (+15 for the data's +25).
- Found: Ikar, in game. Missed: « Autres » was taken for an answer.
- Kind: hidden. Guard: `camp: the camp's benefits left to « Autres », its tooltip unread`,
  `camp: the data's figures, not the ones the item's line writes`.

### 2026-11-21 · Mental Dexterity missing, then at 150 % for 100 %, and « Base » taking the rest
The shaman's talent wasn't read at all; once read, its third rank was the data's 150 % where the game counts 100 %.
« Base » was what the rest left, so any figure added up.
- Found: Ikar, twice ("puissance d' ataque, base = 5, where do this come from ?"). Missed: a remainder had a name that
  looked like a source.
- Kind: hidden. Guard: `ap share: Mental Dexterity's intellect not named on the attack power`,
  `talent words: the data's value by rank believed`, `ap base: the addon's mistake not shown`,
  `bases: the class's own named « Base »`.

### 2026-11-21 · A ranged attack power for classes that shoot nothing
« Erreur de l'addon -35 » on a shaman's: the original server's sum, which Forever doesn't have.
- Found: Ikar, in game ("Why error on distance power ?"). Missed: the rule was taken as the same.
- Kind: rule. Guard: `bases: a shaman's ranged attack power the original server's`,
  `bases: Mental Dexterity on a shaman's ranged attack power`.

### 2026-11-21 · Starting attributes from players' guides
A human's spirit 21 for 20, a gnome's intellect 24 for 23: the guides count their racial in.
- Found: A review, against the original server's own table. Missed: a guide was taken for a source.
- Kind: rule. Guard: `static basestats`, `bases: an attribute's without its race`.

### 2026-11-21 · Shares and kinds of effect left out
A tauren's health by a share, the armour's shares of a bear or a moonkin, the melee's and the ranged attack speed, a
power's most by a share, the expertise's, the energy's and the rage's sources, the armour ignored.
- Found: A review. Missed: what the generator didn't keep, it didn't say.
- Kind: unread. Guard: `review: the health's share of the whole not worked out`,
  `review: the armour's shares not worked out`, `review: the expertise's sources not read`,
  `review: the energy's sources not read`, `hud/tools/effects_cases.py: a kind of effect nothing reads`.

### 2026-11-20 · A share of an attribute given to strength
Eighteen spells (Divine Intellect, Heart of the Wild, Lightning Reflexes) raised the strength: their attributes are a
mask in the second column, and the first was read.
- Found: A review. Missed: the column read is 0 on each of them, and 0 is the strength's number.
- Kind: misread. Guard: `review: a share of the attributes read by its first misc, not its mask`, `said`.

### 2026-11-20 · Fourteen points of critical strike said « +14 % »
A rating tried on a character that has none yet counted a percent a point.
- Found: A review. Missed: the game gives no worth of a point to who has none, and one was made up in its place.
- Kind: rule. Guard: `review: a rating not had yet one percent a point`.

### 2026-11-20 · Speeds added, and a mount's and a swim's not read
Of two raises of a kind the strongest alone counts; riding and swimming have kinds of their own.
- Found: A review. Missed: each raise had been read, and not how they go together.
- Kind: sum. Guard: `review: two speed raises of a kind both counted`, `review: a mount's speed read as running`.

### 2026-11-20 · Parts of the chances and of the spells' power unnamed
The defence's share of the dodge said above the level's most alone, the weapon skill missing from the critical strike,
the spells' power from the spirit (174, 175) and the orc's Blood Fury (317) left in « Autres ».
- Found: A review, against the original server's sums. Missed: « Autres » said « something », and nobody asked what.
- Kind: unread. Guard: `review: the defence's share of the dodge said above its most alone`,
  `review: the weapon skill not named on the critical strike`,
  `review: a share of the spirit not named on the spells' power`,
  `review: Blood Fury's share of the spell power left as « Autres »`.

### 2026-11-19 · A buff's haste counted twice
Its melee and its ranged haste, hit and critical strike were added up: 10 % read 20 %. And Berserker Stance's attack
power of 0, a placeholder, wore the mark of an unknown.
- Found: Ikar, in game ("the haste value seems doubled"). Missed: the sheet's line is the best of three kinds of attack,
  and the sources were summed over all three.
- Kind: sum. Guard: `best of three: a buff's melee haste and its ranged haste added up`,
  `sources: an effect of 0 points named, marked as unknown`.
