# The attributes' texts, reviewed (2026-12-01)

Ikar, in play: "Spell application is weird, why do i see resisted on the tooltip of a +1 but not on the bar ? Also, a lot
of the tooltip have formula, which is good, but they don't explain how the formula is done, the readability is poor
overall. You seems to struggle to make clear and concise tooltip. Can you get a look of all the textes and all the
tooltip, and evaluate them ? Look critically, wil la player understand why the hell do we have a 0.97 here, and 50%
there..."

An evaluation, nothing rewritten yet: the rewrite waits for his word on the rules proposed at the end.

## How it was read

- Every card as the game shows it: the 60 attribute lines' cards kept open, each row's hover, each bar's hover and
  each asterisk's panel, dumped from the offline game in French for a shaman with a shield, a weapon skill 10 points
  short and a target one level above (1,567 lines; the words the fake has in English, « Hit », « Critical Strike »,
  are the game's own French in play).
- The French file whole: some 920 texts, 253 of them the attributes' (`STAT_*`, `ROLL_*`, the regenerations').

## Verdict

The trouble is in the attributes, not in the rest of the HUD.

| | Texts | Median | Over 25 words | Over 60 words | Longest |
|---|---|---|---|---|---|
| The bar, the menus, the options, the hints | 668 | 2 words | 24 | 1 | 63 words |
| The attributes | 253 | 8 words | 72 | 31 | 239 words |

The attributes' sources and their level rows read well (« II Ennemi de niveau 24 · votre cible », « Mêlée : 8 % — il
manque 5 % »). What fails is everything that explains: the bars' hovers, the « Comment, pourquoi… » hovers (up to 135
words), the 30 panels of the asterisks (a median of 91 words, up to 239) and the sentences under « À savoir ». A
melee bar's asterisk one level above is 776 words in 20 paragraphs, the same on each bar.

His two examples are both real: the « 0,97 » is what the target's level resists of a spell's damage, said two lines
lower in other words; the « 50 % » is a glancing blow's chance, written « 50 % · -55 % » with nothing saying which
figure is which.

## The spells' « résisté » (his first question)

Two different things wear one word.

- On the bar, « résisté » is a spell that fails outright, the spells' miss. One level above, the target misses 5 % of
  them; with 5 % of spell hit or more, none: no slice on the bar.
- In the bar's hover, « Son niveau résiste en moyenne à 3,3 % des dégâts de vos sorts » is something else: each level
  the target stands above the caster gives it 5 points of resistance to every school but holy, which takes a share
  off the damage of the spells that do land. It is no outcome of the roll, so it is no slice of the bar; it is the
  « × 0,97 » of the sum and why a bar that is all « touché » and « critique » ends on 97,5 %.

Nothing on the card says so. And the note under the spells' bars is the melee's (« ratés, esquives et parades n'en
font aucun »), which names three outcomes spells don't have and not the one thing that lowers their figure.

## Findings

Eight kinds of fault, each with what was found.

1. **One word, two things; two words, one thing.**
   - « résisté » (a spell fails) and « résiste … des dégâts » (a spell lands for less), above; the resistances' cards
     add a third, « Dégâts résistés en moyenne ».
   - « déviés » on a weapon's damage card (`STAT_SKILL_DAMAGE`) for what every other text calls « éraflés ».
   - « Raté » alone, the Défense's line: whose miss?
   - A weapon skill written « 105/150 », « 105 / 115 » and « 105 sur 115 » on three cards.
2. **A number with no name.**
   - The bars' sums: « 29,9 % + 40 % × 0,65 + 3,7 % × 2 », « (98,5 % + 1,5 % × 1,5) × 0,97 », « (78,1 % + 5,4 % +
     0,3 % × 2) × 0,64 »: 0,65 (what a glancing blow keeps), 2 and 1,5 (a crit's damage), 0,97 (the level's
     resistance), 0,64 (what the armour lets through) are never named where they stand.
   - « Éraflures 40 % · -35 % »: chance and cut, with no word for either on the card.
   - A source named by its formula: « Defense (143 - 115) x 0,04 % », « Compétence (Épées) (105 - 115) x 0,04 % ».
   - « Critical Strike : -2 % » in a weapon skill's rows: of what?
   - « Moyenne maximale : 75 % — il manque 115 », « Aucun critique : 240 — il manque 97 »: points of what?
   - « jet de 12,5 à 26,5 » after every figure of a bar's hover.
3. **The result last.** A bar's hover ends on what it is for (« 63,2 % des dégâts normaux ») after six lines and a
   formula; a panel says what the card shows in its fourth or fifth paragraph.
4. **A label that says something else than it means.**
   - « Plafond des coups blancs : 52,6 % — il manque 46,4 % »: « il manque » is a goal's word, on a ceiling; the same
     card's foot says « un plafond n'est pas un but à atteindre ».
   - « Aucun coup écrasant : 99,7 % évités ou bloqués — il manque 80,5 % ».
   - « de part et d'autre de 115 » for a rule that counts points above and below the level's most.
5. **Workshop talk.** Words of how the card was made, not of the game: « le code de la fiche (GetEnemyCritChance,
   qu'elle n'affiche pas) », « les textes du jeu », « sa propre question », « ce jeu-ci », « la table du code de la
   fiche ». « le jeu d'origine » stands in 27 texts, « la fiche » in 13, « jet » or « table » in 18.
6. **Evidence in a tooltip.** « 413 parades sur 3 835 coups (10,8 %) pendant la bêta », « 196 769 coups relevés par
   des joueurs du 15 au 23 novembre 2026 », two forum threads, a hotfix's date. A player needs what the card shows,
   how sure it is and what to do about it; the counts belong to `research-2026-11-29-attack-tables.md`.
7. **Length, and panels stacked.**
   - `STAT_HOW_DEFENSE` 135 words in one paragraph on four subjects; `STAT_HOW_HIT` 88; `STAT_HOW_CRIT` 71;
     `STAT_HEALDONE_TIP` and `STAT_BLOCK_WHAT` 58 each, the first one sentence of 45 words.
   - A panel's title is itself a paragraph: a median of 24 words, `STAT_WHY_AVOID_LEVEL` 73, `STAT_WHY_HIT_IGNORED` 62.
   - A bar's asterisk stacks every question of its row whole: hit, parry and crit, 776 words.
   - « Assis ou allongé : l'Esprit donne un tiers de plus (33 %), comme le jeu le compte : sa fiche en compte les
     trois quarts debout. » can't be followed at all.
8. **One figure written several ways.** « il manque 3,0 % » beside « Mêlée : 6 % »; « 36,27 % » on the armour's
   card and « 36,3 % » on the line it makes; « x » in a source's sum and « × » in a bar's; « 0,00 % » for a haste of
   none.

Not a fault of the texts, said for the record: the panels' five headings (« Ce qu'on sait », « Les possibilités »,
« Les cas », « Ce que montre la carte », « Ce qui le dira ») were built on his word of 2026-11-30 (« a separate panel
with all the details, extensive alternative cases and rational in it »). They carry the length; whether they stay is
his to say.

## Proposed rules

1. **The result first.** A hover or a panel opens on its figure and what it is; the sum that makes it comes after.
2. **Every number wears its name.** A factor of a sum is said on the line it comes from (« éraflé 40 % · 65 % des
   dégâts »), so the sum holds nothing new. A threshold says its unit and where the player stands (« · le vôtre :
   6,2 % »).
3. **The sum with the player's own numbers**, not the rule in general: « 5 %, plus 0,6 % pour chacun des 15 points
   dont sa défense (120) dépasse votre compétence d'arme (105) ».
4. **One word, one thing.** « résisté »: the spell fails. « atténué »: it lands for less. « éraflé », never
   « dévié ». A skill always « 105 sur 115 ».
5. **The game's words only.** No function's name, no « code », no « fiche » where « le jeu » will do; « le jeu
   d'origine » once in a panel, not in every line.
6. **No evidence in the game.** A panel says how sure a figure is in a sentence; the counts, the dates and the links
   stay in the docs.
7. **Short.** A line of a card 12 words at most; a hover 40; a question's panel 70, in three parts (« D'où vient ce
   chiffre », « Sûr ? », « À retenir »); a row's asterisk a block a question, no more.
8. **« Il manque » for goals only**; a ceiling says how far it goes and where the player is.
9. **One way to write a figure**: no decimal that says nothing (« 3 % », not « 3,0 % »), « × » for a product.

Sketched on four real examples, before and after: `Temp/kali-mockup/texts.png` (read in the session, not in the
repository).

## What it would take

Some 110 of the 253 texts in each of the four languages (the 30 panels and their titles, the 14 « Comment, pourquoi »,
some 25 sentences under « À savoir », the bars' words), and code: a bar's hover in three columns, a panel written with
the row's own figures, a ceiling's row. Nothing of the bar, the menus or the options.

Not judged here: how any of it reads in the game's own window, which only play shows.

## What was done (the same day)

Ikar: "Yes, go ahead."; the stretches and the sources out of a bar's hover: "yes"; the panels: "All the details, but
doesn't mean unreadable either. The probleme is clarity, not extend." Rules 1 to 5 and 7 to 9 as written; rule 6 by his
word: the counts and the dates stay in the panels, in a labelled line of their own, the words of how the card was made
alone gone. What changed, surface by surface: design.md's entry of the day. Some 130 texts in each of the four
languages.
