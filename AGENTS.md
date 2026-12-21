# Working in this repository (AI agents)

The owner's time is what counts. Each minute they wait on a tool run is wasted. Work in seconds, not minutes.

## Rules

1. **Do only what changed.** Generators take names: run them on the new thing alone. A full rebuild only when a step
   they all share changed.
2. **Test the narrowest part that covers the change**, once. Each addon's runner, `python -I <addon>/tools/run_tests.py`,
   has parts, `--only <part>`: `static` (~4 s, ~20 s once after Blizzard's source, the build's tables or
   `tools/kali/game.py`, their reader, change: what it reads of them is kept in `tools/.cache/`; `--at <check>` one
   of its checks, `needs`, `api`...), `tests` and `shared` and `labels` (under a second), `smoke` (the HUD's ~5 s,
   the others' under a second; `--at <text>` the one block whose check says it, ~1 s), the HUD's `alone`,
   `scenarios` (~10 s) and each scenario by its name (~1 s), and the others' `lean` (what their hot paths allocate:
   Quest's ~5 s, Recipe's ~1 s; the HUD's is its scenario `lean`). `tools/run_tests.py` passes the same options to
   each runner. A new smoke check goes into a block (a line `do` alone, every line of it indented, to an `end` alone),
   never between them: what stands between them runs for every block's breaks:
   - code: the part that covers it, then `--only static` if it names something new of the game's;
   - art or a data table only: `--only static`;
   - breaks: only the new or changed ones, `python -I tools/breaks.py tools/breaks/<file>.py <word> [<word>...]`, all
     in one run: seconds (workers side by side, each on its own copy of the addon; the repository is never touched).
     A new break gets its link with `--link` (found once, kept in `tools/breaks/links/`) or names its own
     `"test:<part>"` (`"test:<part>@<at>"`); a check no quick part makes goes into a scenario or a smoke block. A break
     with no link, or one to the whole smoke, aborts the run before anything runs. After a change in the attributes'
     files, every break on them, once, in the background: `--in Infos/Stats` (~2.5 minutes);
   - what adds a card up, or the judge (`Stats/Measure.lua`): thousands of characters too, once, in the background,
     `python -I hud/tools/run_tests.py --only model,corrected --deal 3000`: what is rare shows in no two hundred;
   - the full suite once, at the end of a task, never after each step (~12 s: the HUD's parts run side by side, as
     long as its scenarios). A change's tests and breaks together stay under 5 minutes (Ikar 2026-11-23: "Tests for an
     addon shoudl be 5min max total").
3. **Never sit waiting** on a run over a minute: start it in the background and go on, or report.
4. **Timebox.** A run that takes twice its usual time is stopped, not waited out. Time one piece alone, find the cause,
   fix it once. Never relaunch the same slow run to see whether it passes.
5. **Look once.** One check of a result, at the size it ships. No series of probes for a cosmetic doubt.
6. **No extra scope.** No refactor, feature or clean-up nobody asked for; one line in the report instead.
7. **Ask only when the answer changes what you do.** Otherwise take the obvious choice and say which.
8. **Report short:** what changed, what was checked, what wasn't (nothing is seen in game until the owner does), links
   to the files. No account of dead ends. But what is known and left undone is said, always: a pending update, a doubt.
9. **Other sessions** may work in this tree: one message to them before editing `hud/tools` or the fakes; never two
   sessions on one file.
10. **The game decides, the data explains.** A figure measured in play beats the game's words, which beat its data,
    which beats any other source. What nobody knows wears its asterisk (`Stats/Rules.lua`'s `known`), never a guess as
    a fact.

## Recipes

### A wrong figure, or any mistake

1. **The records first.** `python -I hud/tools/measures.py` (the cards and the changes kept in play, what today's addon
   doesn't explain of them) and the entries of its kind in [MISTAKES.md](MISTAKES.md). What they answer isn't asked of
   the owner; an open question is looked up there each time they have played.
2. **See it fail offline** before any fix: `measures.py` names what isn't explained, or a case in a scenario holds it.
   Where the fake answers what the game doesn't, the fake first.
3. **Its siblings by a list, never from memory:** every spell of the kind, every column of the table, every value with
   the same sum.
4. The fix, its check (`measures.py --keep` adds what the game did to the tests' cases, once explained), its deliberate
   break and its entry in MISTAKES.md: one change. The suite holds each entry to a cause and a guard that is there.

### The game has a new build, or new corrections

`python -I tools/kali/fresh.py` says what is behind it, and so does every whole run.

1. `BUILD` in `tools/kali/art.py`; `git pull --ff-only` in `reference/wow-ui-source` and
   `reference/BlizzardInterfaceResources`.
2. Every generator it names (each table's head has its own), `--fetch` first where there is one; `hud/tools/make_effects.py
   --hotfixes`, then without. One that stops has met something new in the game: read what it is, and say in
   `hud/tools/effects_read.py` what becomes of it. Never around it.
3. `python -I tools/run_tests.py --only static`, then the whole suite, once.
4. Told to the owner, addon by addon: what changes for a player, what isn't published.

### A release

`python -I tools/release.py <addon>-<version> --dry-run` before the tag: it runs the whole suite and stops where it
fails, stops where the addon is behind the game, and names what is behind in the others. All of it is told before the
tag, not after. GitHub can't run the suite (no reference copies): a tag pushed without its dry run is published as it is.

### Add or replace a minimap ring (~1 minute)

1. Copy the art to `hud/art/minimap/rings-N.jpeg` ("downloaded": the newest image in Downloads).
2. In `hud/tools/cut_rings.py`, `GRIDS`: `"rings-N": (1, 1, ["Name"])`. Its ground coloured (a rim of it round the
   cut-out): add it to `TINTED`. Its ring as dark as its ground: `CIRCLE`.
3. `python -I hud/tools/cut_rings.py rings-N` (~6 s); look once at `hud/bench/art/rings/rings-N-1.png`.
4. In `hud/tools/make_rings.py`, `THEMES`: `("<id>", "rings-N-1")` in its theme. To replace a ring, change its source
   and keep its id, so whoever chose it gets the new one.
5. `python -I hud/tools/make_rings.py <id>` (~8 s).
6. A new ring: `RING_<id>` in each language's file, `hud/addon/KaLiHUD/Locale/frFR.lua`, `enUS.lua`, `deDE.lua` and
   `esES.lua` (one language a file since 2026-11-21).
7. `--only static`, then `--only smoke`.
8. One line in `hud/docs/design.md` (Minimap) and in the changelog.

### Regenerate a data table

`hud/tools/make_effects.py`, `make_zones.py`, `make_fishing.py`, `make_emotes.py`: run it, then `--only static`, which
checks the file against its generator. Every table names its build in its head (`tools/kali/fresh.py` reads it).
