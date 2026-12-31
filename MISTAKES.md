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
| case | A case nobody had played: two events in one frame or in an order of their own, something kept for the session that was true once, a text, a file or a value that isn't what the code took it for | The fakes do there what the game does (its Escape, its pools, its hidden interface, its data come late), each case has its check and its break, and the shared check plays a login with the saved data refused |

## The entries

### 2026-12-30 · A hidden spell's own name and icon on a card
The game keeps half of some passives apart, hidden: the night elves' Quickness (20582) has its stealth in 21009,
« Rapidité (passif) », with Shadowmeld's icon. The card wrote that name and « (Passif) » after it; the druids' forms and
the warriors' stances the same, and a rogue's « Rogue Passive (DND) » in English. A row names the spell the spellbook
shows now (`PASSIVE_OF`). The stealth's own ability had the line's name, « Camouflage 100 », and nothing that said what
it is.
- Found: Ikar, in game, on 0.9.14 ("why it write rapiditer passif passif ?", "what is this camoufflage ?").
  Missed: the tests give the spells names of their own, never the game's, and the new card was read with « Sort 1785 »
  on it.
- Kind: said. Guard: `passives: a racial's hidden half named as itself`,
  `stealth: the ability's part not said to be one`.

### 2026-12-30 · A talent that adds to the stealth's own spell unread
The druids' Feral Instinct adds 5, 10 or 15 points to Prowl itself (a flat modifier of a spell, 107), not to the
stealth's level as the rogues' does (154): the new total left it out until one prowled, whose aura holds it. Not
published.
- Found: A review, before the release, by a list of all that modifies the stealth's spells. Missed: the talents were
  looked for by the kinds that change the line, not by the spells the line now stands on.
- Kind: unread. Guard: `stealth: a talent that adds to the ability itself unread`,
  `stealth: what a talent adds counted twice while hidden`.

### 2026-12-30 · A poison's stealth taken for the stealth itself
The Touch of Zanzil takes 50 off the stealth by kind 16, the stealth's own spells' kind, which the data's reader left
out whole as « the stealth itself »: « Camouflage » said nothing. Below 0 it is read now, as the line's own points; two
spells of the game are such, this one and « Repéré » (-100).
- Found: Ikar, in game ("toucher de zanzil show nothing in camo stat, why is that ?"). Missed: a kind was left out by
  its name, its spells not looked at one by one, and no figure of the game's stands against the stealth.
- Kind: unread. Guard: `stealth: what a poison takes off it left out`.

### 2026-12-30 · Slower attacks said as so many points of haste
« Temps entre les attaques augmenté de 25 % » (Transi) is -20 % of haste, 100 for 125: the game's figure went to -20
from 0 and to -8 from 15. The card said -25, for every slow of attacks or casts, and the simulated server had the same
sum.
- Found: The probe: `measures.py` left it unexplained three times on a paladin. Missed: no slow had been read in play
  before, and the server was written from the card's rule, not from the game's.
- Kind: rule. Guard: `haste: slower attacks counted as so many points`.

### 2026-12-30 · A skill of 1 taken for the rule, the fists' of one character
With nothing to shoot with, the game counts the fists' skill for the ranged critical strike. The paladin's was 1 at
every level read, and 1 was written as the rule; at 2 the card asked its question again, and a shaman's 82 had stood
unexplained.
- Found: The probe, once a state kept the fists' skill and the paladin's had moved. Missed: one character's constant
  isn't a rule; the shaman's reading said so and was set aside.
- Kind: rule. Guard: `ranged: the skill counted with nothing to shoot with isn't the fists'`,
  `ranged: the shaman's ranged share isn't known`.

### 2026-12-28 · A feature taken away for a fault nobody had seen
KaLi Quest 0.9.7 opened the map on the quest's zone, no longer on its details, to keep the addon's traces off
Blizzard's map. The traces are real; no error in the records ever came from them. The details are back.
- Found: Ikar, in game ("Kali quest stopepd showing quest detail when clicking o naquest, why is that ?"). Missed: the
  choice was asked, not answered, and taken anyway; and a check held the zone alone as right.
- Kind: said. Guard: `menus: a click opens the map without the quest's details`.

### 2026-12-28 · What the addon tracks heard by Blizzard's tracker as the addon
The game sends QUEST_WATCH_LIST_CHANGED, TRACKED_RECIPE_UPDATE and CONTENT_TRACKING_UPDATE inside the call that causes
them, so Blizzard's frames answered KaLi Quest's own tracking as KaLi Quest. Ten quests put in groups at 10:44 to
10:46 left Blizzard's tracker the addon's for the session, and at 10:53:02, at a level-up, its aura read failed
(« Auras cannot be accessed when secret while tainted by 'KaLiQuest' »): it stops updating till a reload. Blizzard's
sections, its map and the map's quest list don't hear the events of the addon's own calls any more. The map opened by
KaLi HUD's zone and coordinates ran as the addon too: the game opens it now (`C_Map.OpenWorldMap`), which `/kqprobe
map` saw come clean. A click on a quest still does, with no error seen from it: the clean way hasn't its details.
- Found: The probe: its sweeps and the game's log, read on 2026-12-28. Missed: the README said « No taint » and I had
  told Ikar so after two sessions with two quests tracked; the fake game sent the quests' event to no frame of
  Blizzard's, and nothing at all when a recipe or an achievement was no longer tracked.
- Kind: guard. Guard: `taint 12-28: Blizzard's frames hear the quest the addon tracks`,
  `taint 12-28: Blizzard's frames hear the quest the addon stops tracking`,
  `taint 12-28: Blizzard's frames hear the recipe the addon stops tracking`,
  `taint 12-28: Blizzard's frames hear the achievement the addon stops tracking`,
  `taint 12-28: the map hears what the addon tracks`, `map: opened as the addon`.

### 2026-12-28 · A retired attribute's line shown beside the one in its place
KaLi HUD 0.9.4 gave the bonuses against a kind of creature two lines, the attack power's and the spells', and retired
the one line of 0.9.2 and 0.9.3. A locked folder is cleared at each login of what the code no longer puts in it, by the
hub's list, which leaves out what the character doesn't have then: no bonus against humanoids at login, so the old line
kept its place, and came back with the new one once a cloak gave the bonus (« Humanoïdes » twice). The clearing goes
by the saved places now.
- Found: Ikar, in game ("why do I have humanboide buff duplicated ?"). Missed: the old lines were tested alone, under
  their own names, never left in the folder; the hit's, the crit's and the haste's, always there, had gone as meant.
- Kind: case. Guard: `folders: what an earlier build left in a locked one stays while the character doesn't have it`,
  `folders: a retired line on the bar taken off it at a login`.

### 2026-12-28 · The guild's message asked of a function the game refuses to addons
KaLi HUD read the guild's message of the day with `C_GuildInfo.GetMOTD` at login and at each of the roster's events.
The game's docs mark it restricted, without saying when; refused, it gives no error, blames the addon (« KaLiHUD tried
to use the protected function "UNKNOWN()" ») and the item showed « — ». The text is now the game's own event's; the
function is asked only until that has come, never in a fight nor under a restriction, and no more once refused.
The first fix, read again before its release, still asked at any member's change, kept a message once out of date and
told one it didn't know as « Aucun message ».
- Found: A player, by an error addon's report of 2026-12-27. Missed: the design notes had « readable (its docs mark it
  restricted) » to see in play since 2026-11-16, and no character of Ikar's is in a guild: it never ran, and nothing
  said the question was still open.
- Kind: case. Guard: `guild: its message asked for while the game restricts addons`,
  `guild: its message asked for again once refused`, `guild: its message not taken from the game's event`,
  `guild: any member's change forgets the message`, `guild: an old message told once a new one can't be known`,
  `guild: a message not known told as none`.

### 2026-12-28 · A tooltip's id used as a key while the game hides it
KaLi Recipe checked a tooltip's id with `type(id) == "number"` and looked it up in its recipes: hidden, it is still a
number to `type()`, and an error as a table's key. One error, a spell hovered in a fight; an item's id and a trainer's
service had the same. Each is read through `ns.Plain` now.
- Found: The probe: the error Ikar's game kept on 2026-12-24, read on 2026-12-28. Missed: the fake game's hidden value
  is a table to `type()`, so a check of a number never let one by. The three suites, run once with hidden values
  numbers then texts to `type()`, found no other. The fake's hidden values say the type of what they hide since.
- Kind: guard. Guard: `tooltips: a hidden spell's id looked up`, `tooltips: a hidden item's id looked up`,
  `trainer: a hidden service's id looked up`.

### 2026-12-21 · The friend icon in the place of a slot's count, in Baganator's bags
Baganator shows one widget per corner of a slot, the first of the corner's list with something to show, and KaLi
Recipe's friend icon went in ahead of the count, bottom right. No recipe stacks, but Baganator's category view groups
identical items under one count: two of a recipe another character holds too showed the icon and no number. With a
count the number keeps its corner, and the icon goes to the slot's bottom left, by a widget of its own. The first fix
had the state's widget draw it there, which covered a count the player had moved to that corner.
- Found: Ikar, in game ("alt icon conflict with numbers"). Missed: the tests had no Baganator at all, so its corners
  were never played; and « no recipe stacks » was taken for « no recipe's slot has a number ».
- Kind: case. Guard: `Baganator: the friend icon in the count's place on a grouped slot`,
  `Baganator: the friend icon not drawn beside a slot's count`,
  `Baganator: the friend icon in the place of a count the player moved`.

### 2026-12-21 · A release could go out over failing tests
Publishing checked the package and nothing else: neither `tools/release.py` nor the workflow ran the suite, and a tag
pushed over failing tests would have published them. None did. The dry run now runs the whole suite and stops where it
fails; GitHub hasn't the reference copies and can't, so a tag pushed without its dry run still goes out as it is.
- Found: A review, reading what a tag's run does. Missed: the suite before a commit and the dry run before a tag were
  each a line of the recipe, by hand, and nothing tied the one to the other.
- Kind: guard. Guard: `tools/release.py: would go out with the tests failing`.

### 2026-12-21 · A chance the game holds at 0, said to stay there whatever is tried
A critical strike or a dodge at 0 is held there by the game (a weapon's skill far under the level's, nothing to shoot
with), from how far below nobody says. The card said what would raise one left it at 0, as a parry one doesn't have:
a ranged critical strike « 0 » with a bow tried, where it came to 0.55 %. What would raise one is asked now, by its own
question; what lowers it, and a parry or a block at 0, as before.
- Found: The simulated server, one character of three thousand, once it counted a skill of 1 with nothing to shoot
  with. Missed: the rule « a chance one doesn't have, raised by nothing » was written for the parry and held every
  chance at 0; the model left the dodge, the parry and the block at 0 out, and no critical strike stood at 0 there.
- Kind: hidden. Guard: `review 12-21: what would raise a chance held at 0 said without its question`,
  `review 12-21: what would lower a chance held at 0 asked too`,
  `review 12-21: the dodge isn't among the chances everyone has`,
  `review 12-21: a parry at 0 asked as a chance everyone has`.

### 2026-12-21 · Rules read on a shaman and a mage, wrong on a paladin's first levels
Four, all since the cards were made. The base health of a level 1 paladin is 18, the original table's 28: « Erreur de
l'add-on -10 ». The block value is never below 1: the point less was taken from a strength's one, « Autres 1 » at nine
levels with no shield; the first fix went by the game's figure, which what is tried hasn't, and four « would be » were
a point off in three thousand characters. With nothing to shoot with the ranged critical strike counts a skill of 1:
« Paladin 0.54 ? » at level 1, « Erreur de l'add-on » from level 4, -1.26 at 10. With a fishing pole in hand the
melee's follows the fishing skill late and in part: « Erreur de l'add-on -0.22 ». The skill of 1 is named where the
class's share was read with it; elsewhere, and with a pole, what is left is named the class's and that skill's
together, asked, never the addon's mistake.
- Found: The probe: a paladin's states and changes of 2026-12-20, 42 that `measures.py` didn't explain when the review
  read them. Missed: every reading before was a shaman's or a mage's, where 2 points or more were named, something
  stood in the ranged slot and a pole's skill didn't move; the records of that play had not been read yet.
- Kind: rule. Guard: `measured`, `review 12-21: the paladin's first level of health as the original table has it`,
  `review 12-21: the block value's point less taken from a sum of 1`,
  `review 12-21: a blocker with nothing named isn't given the game's least`,
  `review 12-21: an item's own block value isn't counted before the point less`,
  `review 12-21: what is tried's block value isn't settled by its own sum`,
  `review 12-21: a kept card's own point less counted a second time`,
  `review 12-21: nothing to shoot with, no skill counted where the class's share was read`,
  `ranged: the skill counted with nothing to shoot with isn't the fists'`,
  `review 12-21: the paladin's ranged share isn't known`,
  `review 12-21: a fishing pole's skill counted as any weapon's`,
  `review 12-21: what a skill unread leaves below 0 is the addon's mistake`,
  `review 12-21: nothing to shoot with, the leftover that isn't the class's share is the addon's mistake`.

### 2026-12-21 · What the judge learned in play, against cards that were wrong
The judge keeps what the game did otherwise than a card said, and the card shows it from then on. Three were learned
against cards that were themselves wrong: two shields' point of block value, and with a fishing pole in hand a lure's
1.32 % of critical strike and a world buff's 9.28 for 10. The cards mended, the corrections would have made them wrong
the other way. The store has an epoch now: behind today's, the lines whose cards changed are emptied, once; and
nothing is judged with a pole in hand.
- Found: The probe (`measures.py`: « 116 changes were as the cards said, 7 otherwise »). Missed: a measure lasts while
  the data's own figure stays the same; nothing said the card's own rule could change under it.
- Kind: stale. Guard: `measure`, `review 12-21: what was measured against the cards of before is kept as it is`,
  `review 12-21: the melee's critical strike measured against the cards of before is kept`,
  `review 12-21: what is measured is emptied at every reading, the store's epoch never written`,
  `review 12-21: a thing with other lines measured goes whole with one that changed`,
  `review 12-21: the judge speaks of the melee's critical strike with a fishing pole in hand`.

### 2026-12-21 · A creature's debuff played again at the character's level
A state kept in play didn't say whose an aura was. Played again offline, two creatures' Faerie Fire and a Decayed
Strength, whose figures grow with their caster's level, were worked out at the character's (192 of armour where the
game's was 216, 2 of strength where it was 5) and counted among what the cards don't explain; in play the card holds
them against the aura's own words. A state keeps the caster's flag and a creature's aura's words now, and the fists'
skill; the four records kept before carry their reason.
- Found: The tests: `measures.py` playing the live records again, 2026-12-21. Missed: the state was made of what a
  card reads, and the fake gave every aura played again as the character's own.
- Kind: guard. Guard: `debuff`, `review 12-21: a state doesn't keep whether an aura is a creature's`,
  `review 12-21: a state keeps a creature's aura without its own words`,
  `review 12-21: a state keeps a creature's debuff as a buff`, `review 12-21: a state doesn't keep the fists' skill`.

### 2026-12-21 · A character kept under a realm's name the game no longer gives
KaLi HUD keeps a character's gold, plate, trigger words and own settings under its realm and name, and the game
changed the realm's name it gives (« CAMWOW EU4 Realm 2 PvP », then none, in December 2026): what was the character's
stayed under the old key, its gold counted a second time, the rest no longer found. And nothing could forget a
character, in KaLi HUD or in KaLi Recipe: a deleted one's gold and recipes stayed for good. A gold entry carries the
character's GUID now, and what an older key of its own holds comes under today's at login; the gold's menu and KaLi
Recipe's options forget a character, asked first, KaLi Recipe's with a mark no copy of the notebook undoes.
- Found: A review, reading the saved file: an entry under a realm's name beside one under none. Missed: the key was
  taken for the character's for good; no fake's realm ever changed, and no test held two keys of one character.
- Kind: outside. Guard: `characters`, `review 12-21: a character under its old key isn't taken in as it logs in`,
  `review 12-21: a character's gold kept without its GUID`,
  `review 12-21: an entry without a GUID taken for this character's`,
  `review 12-21: today's own replaced by what an older key held`,
  `review 12-21: the character playing can be forgotten`, `review 12-21: a character forgotten without being asked`,
  `review 12-21: a character forgotten comes back with a copy of the notebook`,
  `review 12-21: a character forgotten leaves no mark`.

### 2026-12-21 · Frames the game's own code, or another addon's, keeps changing
Seven places took a frame for theirs to set once, where the code that owns it sets it again. The game hides its
special windows at every loading screen, death and loss of control: KaLi HUD's open lists shut each time, though the
design says a login keeps them. The damage meter's rows are buttons of their own, new ones made as a fight goes: folded
and see-through, they took the mouse over the world; and the game writes the window's alpha at login, so it came back
at full strength. The bags' dividers go back to Blizzard's pool with the alpha they had: made transparent, they stayed
so after the option was off. The game's map hides its zoom buttons as the pointer leaves it: shown « always », they
blinked off each time. The game's auto-hide takes a list's whole set anew at each registration: placed again by a
layout with its button alone, a list shut under the pointer on a list opened from it. Blizzard's tracker anchors its
title to the title's parent: given back from KaLi Quest's hidden frame, it stood nowhere until the next quest event.
Questie builds its menu's entries its own way: KaLi Quest's copies took no right click and missed what Questie does
to each as it is drawn.
- Found: A review, reading Blizzard's code beside ours; none was reported from play. Missed: each fake kept a frame as
  the addon had set it (its special windows were looked for in the list, never hidden; no pool, no rows, no map of its
  own hiding anything).
- Kind: unread. Guard: `escape: a loading screen or a death shuts the open lists`,
  `escape: not ready again once the game hid its windows itself`,
  `review 12-21: the folded damage meter's rows still take the mouse`,
  `review 12-21: a row the folded damage meter gets later takes the mouse`,
  `review 12-21: the damage meter's window keeps the alpha it folded with, whatever the game set since`,
  `review 12-21: the bags' dividers put away while transparent stay so`, `zoom`,
  `review 12-21: a list placed anew by a layout registered with its button alone`,
  `review 12-21: Blizzard's frames given back hang from the hidden frame`,
  `review 12-21: Questie's entry doesn't take its right click`.

### 2026-12-21 · Kept for the session, though true only once
Seven things remembered past the moment they were true. KaLi HUD: an element whose drawing failed once kept the
question mark until a reload; the plate's freeze, asked while the whole interface was out of sight, held no frame and
was never made again, the plate taking no bar, chat nor map session after session; « Suite », made while the player's
own folder for what doesn't fit stood hidden, was flagged beside it, and the hidden one kept being asked. KaLi Quest:
one error while drawing turned its tracker off for the session; a turn-in come late was kept, and a later abandon of
the same quest was taken for a turn-in; a character's first run took the auto-tracking it found for the game's own,
which after a crash was the addon's "0", put back at every logout from then on. KaLi Recipe: a wrapper kept for each
function given to its scanner's deferred calls, a new function at each skill point gained and each spell learned:
230 bytes each, never freed.
- Found: A review: by reading, and for KaLi Recipe by a measure (the game's events played sixty times, what stays
  counted). Missed: each test played its case once, from a fresh login; none came back after the failure, the hidden
  interface, the crash or the hundredth event.
- Kind: case. Guard: `uihidden`, `overflowfirst`,
  `review 12-21: an element whose drawing failed once never tried again`,
  `review 12-21: the freeze that waited for the interface never made`,
  `review 12-21: two folders flagged for what doesn't fit kept at load`,
  `review 12-21: one error while drawing turns the tracker off`,
  `review 12-21: an error while drawing never gives Blizzard's tracker back`,
  `review 12-21: a late turn-in kept for the session`,
  `review 12-21: another character's first run takes the auto-tracking it finds`,
  `lean: a function made anew at each skill point gained`,
  `lean: a wrapper kept at each of the scanner's deferred calls`.

### 2026-12-21 · Two events closer than a frame, or in an order nobody had played
Six. KaLi HUD: once a layout was asked during a fight (a folder's list opened or shut, mail come, another addon's
button shown), nothing was drawn in place until the fight's end: the clock, the coordinates and the bags' count stood
still; a macro or an action dragged ran again on the frame after its drop, and a fight starting in that frame left it
running nothing until the fight's end. KaLi Quest: the game gives an objective before its creature's name, then with
it: read as progress, the row glowed and the player's spot was kept as the quest's; an item whose link came late left
its button nothing to use, and nothing drew the rows again; a quest gone from the log since its menu opened was shared
or abandoned from it, the game then acting on no quest or naming another in its question; a popup the game offers
with an empty log wasn't shown.
- Found: A review, reading; the bar's by a run (the bags' count in a fight, after a layout asked in it). Missed: each
  event had its test alone; none played the second one inside the first's wait.
- Kind: case. Guard: `review 12-21: what changes in a fight not drawn once a layout was asked in it`,
  `review 12-21: a macro dragged as a fight starts waits a frame to run again`,
  `review 12-21: an objective named late read as progress`,
  `review 12-21: an item's link come late leaves its button nothing to use`,
  `review 12-21: a quest gone from the log shared from its menu`,
  `review 12-21: a quest gone from the log abandoned from its menu`,
  `review 12-21: a popup offered with an empty log not shown`.

### 2026-12-21 · A text, a file or a value that isn't what the code took it for
Four. A text was cut by bytes: half an accented letter drawn as a broken character on a round button, in a macro's
commands, and a folder's or macro's name too long to save refused without a word. Debug records saved as anything but
a table stopped every event of the three addons, the one that loads the saved data too. With KaLi HUD's saved data
refused, three of its handlers still heard the game, and each fight's start raised an error beside the refusal. The
folded chat's count compared the sender of a line, which the game may hide in a fight: an error in game that no
offline test can raise; and it counted the player's own lines and those no window of the chat shows.
- Found: A review: 1,100 saved files damaged one field at a time, a login with the saved data refused, and reading.
  Missed: the tests wrote in English and unaccented French, damaged the settings and never the debug records, and
  fired no event after a refusal; Lua offline compares a hidden value without a word.
- Kind: case. Guard: `chat`, `static raw`, `review 12-21: a text's letters counted by bytes`,
  `review 12-21: a text cut to its bytes inside a letter`,
  `review 12-21: a name too long to save refused without a word`,
  `review 12-21: a macro's commands cut inside a letter`,
  `debug: saved records that aren't a table taken as they are`,
  `debug: an error list that isn't a table fails the recorder`,
  `review 12-21: the folders' handlers hear the game with the saved data refused`,
  `message: a value compared before it is made plain`,
  `message: a sender that never came taken for one the game hid`,
  `review 12-21: the player's own line counted as unread`,
  `review 12-21: a line no window of the chat shows counted as unread`.

### 2026-12-21 · A quest's object made in Blizzard's cache from the addon's code
KaLi Quest's rows asked Blizzard's own button for a quest's kind, which makes the quest's object in Blizzard's cache
the first time: made from an addon's code, it is the addon's, and Blizzard's tracker and map reading it later would
run as the addon, their protected calls refused in a fight. The README says « No taint »; the probe's « taintLog »
had never been run in game. Nothing of it shows in the records kept, and it isn't proven either way. The kind is
asked of the game itself now, and the probe sweeps what the addons wrote on: after login, as each fight starts, when
the game blocks an action, at logout.
- Found: A review, reading Blizzard's button and its cache. Missed: the offline game has no taint, and the claim stood
  on the code as read in November; the probe's check waited for a command nobody typed.
- Kind: unread. Guard: `review 12-21: the map button asks Blizzard's cache of quest objects`,
  `probe taint: not swept after login`, `probe taint: a fight's start not swept`,
  `probe taint: a blocked action not kept with what is written then`.

### 2026-12-21 · Two timers outside the handlers' guard
The plate's settling and the map's zoom timer ran as the game calls them: an error there went to the game's own
handler alone, never to the addon's records nor its bug report.
- Found: A review, reading. Missed: the scenario `guards` and the runner's check of the handlers held what the game
  runs on the player's doing (a click, a hover, a menu's entry), not what it runs later on a timer.
- Kind: guard. Guard: `review 12-21: the plate's settling runs outside the guard`,
  `review 12-21: the map's zoom timer runs outside the guard`.

### 2026-12-20 · Blizzard's map opened from the addons' code while the game restricts addons
Blizzard's map plays the reading emote as it opens, which the game refuses to an addon's code while it restricts
addons; Blizzard's chat then says an addon's action failed, once a session. KaLi Quest's click on a quest and its menu's
« Ouvrir la carte des quêtes » opened the map so, and so did KaLi HUD's zone, coordinates, PvP state and levels.
- Found: The probe: four « PerformEmote() » blocked under KaLiQuest on 2026-12-08, read on 2026-12-20 when Ikar asked
  what else was forgotten. Missed: after play, only the HUD's records were read; the design's risk 15 named the calls in
  and out of a fight, not under the game's other restrictions; the fake opened the map whatever the game restricted.
- Kind: unasked. Guard: `menus: a click opens the map while the game restricts addons`, `menus: the quest's menu offers
  the map while the game restricts addons`, `menus: a map already open not gone to while the game restricts addons`,
  `map: opened from the bar while the game restricts addons`.

### 2026-12-20 · A timed quest's time hidden with Blizzard's tracker
KaLi Quest placed Blizzard's « Temps » panel on its own frame but left it in Blizzard's tracker, which hides when it
tracks nothing; with the addon, the game tracks only the quests in the player's groups. A timed quest's time showed
only while something was tracked, since KaLi Quest 0.9.0.
- Found: Ikar, in game (« Une livraison de thé brûlant » "did not trigger the timer"). Missed: the design's risk « Keeping
  the host shown with nothing tracked » was answered for the rows alone; the panel's place, built offline on
  2026-11-08, waited for an in-game test that never came, nothing carrying it forward; the fake's panel gave its
  height while it could not be seen, and no test hid Blizzard's tracker under it.
- Kind: guard. Guard: `host: the "Temps" panel left in Blizzard's tracker when it hides`, `host: the "Temps" panel
  kept from Blizzard's tracker given back`.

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
