# KaLi HUD: saved data

What the HUD keeps between sessions: the format, its versions, the rules that protect it, and how they're checked. The code is [Core/DB.lua](../addon/KaLiHUD/Core/DB.lua). The rules are KaLi Recipe's ([its page](../../recipe/docs/saved-data.md)), since 2026-12-07 (Ikar: "I want it to be rock solid, best in class").

## The files

| Variable | File | Holds |
| --- | --- | --- |
| `KaLiHUDDB` | `WTF\Account\<account>\SavedVariables\KaLiHUD.lua` | The settings, what the bar holds, and each character's own settings and gold, for every character of the account |
| `KaLiHUDDevDB` | The same file | Debug log, errors, the last repair, what the attributes saw of the game ([below](#what-is-kept-of-the-game)). Not part of the settings |
| `KaLiHUDProbeDB` | `KaLiHUD_Probe.lua`, beside it | The probe's records, for development: never on a player's machine |

The game writes the file at logout, `/reload` and quit, never during play, and not on a crash. It keeps the previous one as `KaLiHUD.lua.bak`.

## Format 2

| Key | What |
| --- | --- |
| `version` | The format: 2 |
| `options` | Only the options the player changed. The others read their default (`DB.DEFAULTS`) |
| `items` | Where each element of the bar stands, `{ [name] = { side, order, slot, angle, pos, show, folder, last, label, icon, showName, showIcon, showValue } }` |
| `folders`, `macros`, `separators`, `copies` | What the hub made, each under its kind's id (`KaLiHUD_Folder3`...) |
| `seeds` | What was made once for the player, so a deleted one isn't made again |
| `buttonsLeft` | Other addons' minimap buttons left to them |
| `statusPlaces` | Where the status bars were dragged in Edit Mode |
| `gold` | Each character's gold, for the gold element: `{ money, class, name, realm, t, guid }`, its GUID since 2026-12-21 |
| `plates` | Each character's plate, frozen leaving Edit Mode |
| `cvars` | The game's settings the HUD turned off, as the player had them |
| `chatWords` | Each character's trigger words |
| `chars` | Each character's own settings, where it has some: `{ own, settings }` |
| `presets` | The sets of settings kept under a name: `{ name, at, by, backup, imported, settings }` |
| `setAside` | What loading couldn't use: `{ { t, at, why, v }, ... }` |
| `setAsideDropped` | How many entries of `setAside` went, the oldest first, past its most |

While a character plays on its own settings, they stand in the settings' place and the account's wait in `account`, under `live`. They're put back before the game writes the file, and when the file is opened, for one written without that (the game gone before its last event).

**A character's key** is its realm and name (`ns.CharKey`), and the realm's name is the game's to change: it gave one, then none, in December 2026, and what a character kept stayed under the old key. Since 2026-12-21 its gold's entry carries its GUID, and as it logs in what the file keeps under another key with that GUID (`DB.BY_CHARACTER`: `gold`, `plates`, `chatWords`, `chars`) comes under today's (`DB.Adopt`). Where today's key has its own already, that stays, and the other's trigger words and own settings are set aside (rule 3); what was set aside of its own settings follows it (rule 4). An entry without a GUID, written before that day, is nobody's to take. The gold's right-click menu forgets a character (`Sets.Forget`): what the file keeps under its key goes, its own settings are kept among the sets (`presets`), and the character playing is never offered.

A set as a text (Core/Sets.lua) carries `{ addon, db, settings }`: `db` is the format of its settings. A text without it was written in format 1.

A folder as a text (UI/Hub/FolderShare.lua, under `KaLiHUDFolder:1:`) carries `{ addon, db, folder, settings }`: `settings` holds the tables of a set with the folder's rows alone (`folders`, `macros`, `actions`, `separators`, `copies`, `items`), `folder` the id it starts from. It's read through `DB.Repaired` as a set's text is, then made anew under new ids.

## The rules

1. **Opening never changes the saved table.** `DB.Open` works on a copy: the steps from the file's version to this one, then the repairs. The copy is kept only if all of them succeed. A file from a newer format, one that fails a step or a repair, or one whose version isn't a whole number from 1 up, is refused. The HUD then stays off and says why, and the file is written back exactly as it was read.
2. **What this version doesn't know stays as it is, unread.** An option, an element's field, a key it never wrote.
3. **What it can't use is set aside, never deleted.** An option out of its range or a choice this version hasn't, a folder without a name, a macro's icon the library hasn't, a second folder flagged to take what doesn't fit on the bar: each goes into `setAside` with its value, where it was (`at`, as `options.reach` or `folders.KaLiHUD_Folder2.flow`) and why, at most 500 entries, the oldest going first. What a step takes out that nothing else keeps goes there too. Opening again sets nothing aside twice. A character's own settings are repaired when the character logs in, and what goes aside from them is filed under `chars.<character>.settings`.
4. **A value set aside comes back once a version can use it.** An option's value, the file's own or a character's, returns to its place when the HUD that opens the file can use it, if that option is still unset. So going back to an older HUD within a format, then forward again, loses no choice. If two values for one option are aside, the latest that can be used returns.
5. **Options hold only changes.** The defaults are read through a metatable. At logout an option back at its default is taken out, so a default changed later reaches every player who never touched it.
6. **No number the file can't hold.** At logout, nan and inf are taken out, everywhere: written as such, they would make the whole file unreadable.
7. **A released step never changes.** Step n turns format n − 1 into n: the file's options, each character's own and each kept set's alike. A step reads nothing that may change later (`DEFAULTS`, `CHOICES`): what it needs is written in it. A new format adds a step, a fixture in [Test_DB.lua](../addon/KaLiHUD_Tests/Test_DB.lua) that is never edited afterwards, and a line in the history below.

## What is kept of the game

Not settings, so in no format: each reader takes what has the shape it expects and makes the rest anew. `/kh clear` empties the first two with the errors, and the bug report gives them.

| Key | What |
| --- | --- |
| `KaLiHUDDevDB.statChecks` | The attributes' cards that couldn't account for the whole of the game's figure, and those of the last `/kh stats` ([StatCheck.lua](../addon/KaLiHUD/UI/Hub/Infos/Stats/StatCheck.lua)): `cards`, at most 40, each with the mark of the state it was read in; `states`, by their mark |
| `KaLiHUDDevDB.measures` | What the game did as one thing alone came or went, otherwise than the cards said ([Measure.lua](../addon/KaLiHUD/UI/Hub/Infos/Stats/Measure.lua)): `things`, at most 60, `{ ["aura 22888"] = { name, class, level, build, version, lines = { [a line's key] = { own, gave, n, base } } } }`, with `own` the data's figure when it was measured, `gave` the game's, `n` how many times running it was seen so and `base`, of the attack powers alone, whether the game has it in its own base or in its bonus; `swaps`, at most 20, one item or rank in another's place; `agreed`, how many times the cards were right; `epoch`, the cards it was all held against (`Measure.EPOCH`, 2 since 2026-12-21): a store behind it has the lines whose cards changed emptied, once. A measure counts only while the data's own figure is still `own`: a table put right since is heard first |
| `KaLiHUDProbeDB.changes` | Every such change, right or wrong, with the whole character before and after ([Probe.lua](../addon/KaLiHUD_Probe/Probe.lua)): `list`, at most 60, and `states`, each with the figures two damage spells of each school state then (`schoolWords`). `python -I hud/tools/measures.py` judges them with today's addon, and `--keep` adds them to the tests' cases ([corpus.lua](../tools/lua/corpus.lua)) |

**A state** is all a card is worked out from (`Stats.ReadState`, [State.lua](../addon/KaLiHUD/UI/Hub/Infos/Stats/State.lua)), so that it can be read again without the game: level, race, class, form, power, attributes, auras, gear, enchantments, talents, passives and ratings, and since 2026-12-15 also the game's own answers to each of its calls (`calls`), the weapons' and the sets' skills (`skills`), the shield's block (`shield`), the quiver (`quiver`), the kind of place and its difficulty (`place`, `difficulty`), whether one is indoors where a bonus asks it (`indoors`), and the figures of the game's descriptions that aren't the data's (`words`), and since 2026-12-21 whether each aura is the player's (`isFromPlayerOrPlayerPet`), a creature's aura's own words (`says`) and the fists' skill whatever is held. Never a character's or a realm's name.

## History

| Format | Since | What changed |
| --- | --- | --- |
| 1 | 0.9.0 | Every build up to 0.9.6. Old options were rewritten on every load. |
| 2 | 2026-12-07 | Step 2 does those rewrites once: the status bars' shared settings to each bar, the cartouches and rings no longer made to the ones in their place, the fold's animation as on or off, the info bar's one size, and the options that were tried and dropped set aside. `setAside` and `setAsideDropped` added; texts carry `db`. |

## What this protects against, and what it doesn't

| Case | Result |
| --- | --- |
| A damaged value or entry in the file | Set aside, the rest opens |
| A file from a later format | Refused, untouched; the HUD stays off |
| A bug in a step or a repair | Refused, untouched; the HUD stays off |
| Going back a version within a format, then forward | No choice lost |
| A text from an older HUD | Brought up to date as it's read |
| A crash or Alt-F4 | That session's changes are lost: the game writes nothing |
| The file lost | Only the game's `.bak`, put back with the game closed |

## How it's checked

- **The tests** ([Test_DB.lua](../addon/KaLiHUD_Tests/Test_DB.lua), also run in game with `/kh test`) cover every repair, step 2 on the format 1 fixture, a failing step and repair, bad versions, setting aside and its cap, values coming back, a character's own settings, and texts from format 1.
- **The smoke's next session** (`restart_problems` in `hud/tools/run_tests.py`, run with the smoke) writes the file as the game does, reads it back in a new game, and requires nothing repaired and the same data.
- **The share scenario** reads a format 1 text and refuses a newer one.
- **The refused login** (`refused_login_problems` in `tools/kali/checks.py`, with the smoke and the `shared` part) gives the addon a file from a later format, then every event it still listens to and its commands: it says so once, does nothing, and nothing is kept as an error.
- **The characters scenario** logs a character in under a new realm's name: its gold, plate, words and own settings come under today's key, and a character is forgotten from the gold's menu.
- **Breaks** (`tools/breaks/hud.py`, those named « saved data », « own settings », « shared sets ») undo each rule in turn, and a test must catch each one.
