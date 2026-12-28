# Recipe notebook: design

Now **KaLi Recipe** (see "The addon" below); first called the recipe notebook. An addon for WoW Forever (interface 16001, French client) that remembers every recipe Ikar comes across and shows how many they don't know, without spoiling recipes they have never met. Started 2026-11-09, after no existing addon fitted (see "Why not an existing addon").

## Decided

Ikar's rulings, 2026-11-09:

- **Count only what was seen.** "12 unknown" means: recipes met somewhere (vendor, trainer, auction house, drop, quest reward) that this character doesn't know. No built-in list of recipes, so nothing never met can show.
- **Every profession**, including ones the character doesn't have, and the gathering ones: on Forever they have recipes too (Minage's smelting, « Barres fondues »; « Campement » camp items for all four, with « Plan : … » recipe items).
- **Sources scanned:** vendors, trainers, the auction house, recipes that enter the bags, quest rewards.
- **Auction house:** ~~one query on the Recipes category each time the auction house opens~~. Replaced 2026-11-10: the addon never searches by itself ("it should never take control over the user"); a button, « Relever les recettes », sends that search on a click. Whatever the game lists is read, with its date.
- **"Used in" on a material's tooltip:** recipes a character knows, plus recipes met somewhere (marked as such). Never a recipe not met.
- **Display:** researched, then mocked as an HTML bench before any Lua (options below). Ikar's picks, 2026-11-09, after the first bench:
  - **The count:** « Carnet : 7 à apprendre · 4 vues » under the rank bar of the professions window (A1) and under each profession in the professions book (A2), shown at zero too: two separate numbers, learnable now and seen (Ikar, later that evening). A profession the character doesn't have counts only « vues ».
  - **Spotting goes to the chat**, nowhere else: every recipe noted at a vendor, a trainer, the auction house or on loot gets a chat line in the crafting blue, the SKILL chat type's colour (so the player's own chat colour setting). No lines in Blizzard's windows. One line per visit (decided later that evening). An in-game option turns it off.
  - **Auction house:** no prices kept (changed the same evening: Auctionator and the like already do it, and they add their lines to any item tooltip, so the addon shows a recipe's real item tooltip and they appear). The auction house is still a place where recipes are seen. On its rows, a plain white eye (`GM-icon-visible`, decided later that evening) marked a recipe this character doesn't know that a vendor seen before also sells: **gone on 2026-11-13**, with every mark on its rows (see « No marks at the auction house »).
  - **Markers**, all in the game's own art, each an in-game option:
    - state, top left: known (the objective tracker's small check, `Tracker-Check`), to learn at the current rank (required rank in its difficulty colour), or rank too low (in red). Nothing for a profession the character doesn't have (dropped the same evening);
    - possession, along the bottom: this character holds it, bags or bank alike (the minimap's banker, `Banker`, on a small dark disc, bottom left, decided later that evening: the backpack was too loud, and a bare brown bag vanishes on the beige recipe scrolls), and another character holds it (the friend icon, bottom right). Both can show at once;
    - no check where a list already says it: the notebook's « Appris » and the trainer's « Déjà connu ».
    - crafted items (asked by Ikar, later that evening): an item a known recipe makes carries the profession's small icon (the world quest pins' `worldquest-icon-cooking`, `-mining`…) top left, the corner that says what an item means for your professions, as retail puts its crafting marks there. Bright when this character can make it; dimmed when only another character can, or (an option) a recipe was only seen. The item's tooltip gets « Fabriqué par » before « Utilisé dans ». An in-game option, on by default;
    So the addon tracks every character's bags and bank.
  - **Loot:** record the mob's name and zone, and show them in the notebook.
  - **The addon's tooltip lines are blue** (Ikar, end of the evening: blue is the crafting colour, as in the chat): the light blue the game itself gives « Composant d'artisanat » in item tooltips, because the chat's darker SKILL blue is hard to read on a tooltip.
  - **The add-ons button entry shows no total** (Ikar, end of the evening): « Carnet de recettes », nothing more. Not an option.
  - **A recipe's tooltip:** detailed, one line or none, an in-game option, detailed by default: who knows it, who holds it, where it was seen, learned recipes included (Ikar). No auction price.
  - **« Utilisé dans »** on a material: by profession, as a list, up to N lines (default 10), with recipes seen and where each was seen, all in-game options.
    - **The N lines shared between the professions** (Ikar 2026-12-07: "the limit shoudl be divided evenly (more or less) by the profession, so we can always see at least what profession count"): one line each in turn, the character's own professions first, a profession with fewer recipes leaving the rest to the others. Every profession's heading shows, even with no line left for it, and « … et N autres » under each says what it leaves out (it was one line at the end, and the last professions went unnamed).
  - **The notebook is D1**, a WoW-style window, colours toned down (not a Christmas tree):
    - **Not the others:** D2 (book) was close; D3 (side panel) is out.
    - **Rows:** by recipe, with the required rank as a level badge, as KaLi Quest shows quest levels.
    - **Sections:** « À apprendre » (seen, learnable at the current rank), « Vues » (seen, rank too low, or a profession the character doesn't have), then « Appris » (the game's own word, `TRADE_SKILLS_LEARNED_TAB`), collapsed by default and kept so the information can be shared. Two separate counts follow: « 7 à apprendre · 4 vues » (Ikar, later that evening). A row shows who holds the recipe, this character's banker and another character's friend icon on the same line.
    - **Search and filters:** the game's own filters, plus the notebook's.
    - **Categories** (asked by Ikar, later that evening): inside each section, recipes sit under the professions window's own categories, in its order: enchanting by piece (« Enchantements de brassards », « de bottes »…), tailoring by garment, cooking by what the food raises. The data is the game's (`TradeSkillCategory`, `SkillLineAbility.TradeSkillCategoryID`); in game, `C_TradeSkillUI.GetRecipeInfo(id).categoryID` and `GetCategoryInfo`. A recipe outside its profession's tree goes under the game's « Divers » (`MISCELLANEOUS`). The filter menu offers the categories too.
    - **Two buttons in the header** (asked by Ikar, later that evening): the hammer opens Blizzard's professions window on the profession shown (`OpenProfessionUIToSkillLine(skillLineID)`, Blizzard's own entry point), for the character's own professions; « Suivre » is a toggle, one switch for all professions (not per profession): on, the notebook opens with the professions window, hangs on its side and moves with it, shows the profession open there and follows when it changes, and closes with it (`TRADE_SKILL_SHOW`, `TRADE_SKILL_CLOSE`, `C_TradeSkillUI.GetBaseProfessionInfo`; listening only). It hangs against the window's right edge, past Forever's profession side tabs, or on its left when the screen runs out: a `SetPoint` on the notebook relative to `ProfessionsFrame`, nothing written to Blizzard's frame. The button is Forever's own arrow button alone, no word (`Profession-button-arrow-right`; its pressed art, in colour, while on; gray while off); its tooltip says what it does and whether it's on. Also an in-game option. Off by default.
    - **Two styles, one layout** (Ikar, later that evening), an in-game option « Style du carnet »: « Épuré » (Clean, the game window D1) and « Livre » (Book, the profession's quest page). Same places in both: header (profession, the rank as the classic skill bar, `UI-Character-Skills-Bar` in blue in its border, the two counts, the two buttons), search and filter, the list, a footer; profession tabs down the right edge (the classic spellbook's side tabs), own professions first. No portrait in the corner. Buttons: retail's dark Settings button (decided). Width and height are in-game sliders, « Largeur » (460 to 900) and « Hauteur » (600 to 1080), 560 by 820 by default; the rank bar gives way when narrow, and Book's parchment covers the page, cropped rather than stretched.
    - **The recipe's detail, below the list** (Ikar, later that evening: "I forgot we have a per item window. I would integrate it to the carnet. Maybe below as a section?"): a left click on a row shows the recipe under the list, as the classic professions window and quest log laid theirs out. It holds the made item (its real tooltip on hover, so Auctionator's price), the category and required rank, the reagents with have/need (hover: the material's tooltip, with « Utilisé dans »), every sighting with its date and a pin that places a waypoint, who holds it and who knows it. Click the row again or × to close. It takes only the room its content needs, up to half the notebook, then scrolls (Ikar: "minimal space, no need to waste it"): short sections sit on one line beside their label, components wrap as many to a line as fit, and « Connue de » shows only when a character knows it. The list keeps its top and the selected row stays in view. It replaces opening Blizzard's recipe window.
    - **Who holds it, in the notebook** (Ikar): the notebook's own options, apart from the item markers: the banker on rows of recipes this character holds, the friend icon for another character's, with the counts in the detail. All on by default. The words under the icons (« votre banque · Elorah ») went on 2026-11-10 (Ikar: "useless"), and the bag lost the dark square behind it in the rows: where is the detail's.
  - **D4 map pins** in the game's own icons.
- **Robust only, no fragile tinkering** ("I want robust solutions"). The addon never writes into Blizzard's frames or data: no rows of its own inside Blizzard's recipe list, and no recipe pushed into the professions window's detail pane. It draws its own pieces beside Blizzard's, and asks the game to show things through Blizzard's own entry points, such as `OpenProfessionUIToSkillLine`.

## Principles

- **Store numbers, never names.** Item, spell, NPC and map numbers only; the client names everything in its own language. ForeverArtisan and Profession Tracker both fail on the French client because they key data by English names.
- **Name places as the world map does** (`C_Map.GetMapInfo(uiMapID).name`). This build's French zone table writes some zones with their English name in parentheses (« Sombrivage (Darkshore) », « Marche de l'Ouest (Westfall) », 8 zones); the map's own names don't.
- **No spoilers.** Forever's own professions window hides unlearned recipes on purpose: its Camelot override forces "show unlearned" off and removes the filter (`Blizzard_ProfessionsTemplates/Camelot/Blizzard_Professions.lua`). The addon follows the same line.
- **Account-wide memory** (proposed): a recipe an alt saw counts as seen; "known" is per character.

## What the client gives (API dump 1.60.1)

| Need | How |
| --- | --- |
| Recipe at a vendor | `MERCHANT_SHOW`, `GetMerchantItemID`, `C_Item.GetItemInfoInstant` (class Recipe, subclass = profession) |
| Recipe at a trainer | `TRAINER_SHOW`, `GetTrainerServiceInfo`, `GetTrainerServiceSkillReq`, `GetTrainerServiceItemLink` |
| Recipe at the auction house | `C_AuctionHouse.SendBrowseQuery`, `AUCTION_HOUSE_BROWSE_RESULTS_UPDATED`, `C_AuctionHouse.GetBrowseResults` (item numbers) |
| Drops, quest rewards | Recipe items entering the bags; `GetQuestItemInfo`, and the log's `GetQuestLogRewardInfo` |
| Known or not | Own professions: `C_TradeSkillUI.GetRecipeInfo(...).learned`. A recipe item: the tooltip's "Déjà connu" (`ITEM_SPELL_KNOWN`) |
| Reagents, for "Used in" | Own professions: `C_TradeSkillUI.GetRecipeSchematic` (item numbers). Other professions: the recipe's tooltip text, in the client's language |
| Where it was | `UnitGUID("npc")` for the NPC number, `C_Map.GetBestMapForUnit`, `C_Map.GetPlayerMapPosition` |
| Taking the player there | `C_Map.SetUserWaypoint`, the game's own map pin |
| Opening the professions window | `OpenProfessionUIToSkillLine(skillLineID)` (Blizzard_Professions_Bootstrap), which calls `C_TradeSkillUI.OpenTradeSkill` |
| Following it | `TRADE_SKILL_SHOW` and `TRADE_SKILL_CLOSE`, `C_TradeSkillUI.GetBaseProfessionInfo().professionID` |
| Categories | `C_TradeSkillUI.GetRecipeInfo(id).categoryID`, `C_TradeSkillUI.GetCategoryInfo(id)` (name, parent) |
| Tooltip lines | `TooltipDataProcessor` or `OnTooltipSetItem`, both guarded (as ForeverArtisan does on this client) |

To probe in game before building: whether a trainer lists its recipes to someone without the profession; whether `GetRecipeSchematic` answers for unlearned recipes; whether `GetRecipeInfo` gives a category for recipes not learned and for other professions (if not, the addon keeps the category it saw last, or « Divers »); which skill line number `OpenProfessionUIToSkillLine` wants on Forever (185 or the expansion's 2939).

**Showing a recipe as the game does** (asked by Ikar, 2026-11-09). Blizzard has its own read-only recipe window: `Professions.InspectRecipe(recipeID)` opens `InspectRecipeFrame` (`Blizzard_Professions/Blizzard_ProfessionsInspectRecipe.lua`), the one the tracked-recipe list opens when a tracked recipe is clicked. It fills Blizzard's schematic form from `C_TradeSkillUI.GetRecipeInfo` and `GetRecipeSchematic`: the result item, the reagents with have/need counts, and the description. Any addon row can call it (notebook, map pin, our own section), so a seen recipe opens exactly like a game recipe without touching Blizzard's list. To probe: whether `GetRecipeInfo` answers for an unlearned recipe of the character's profession, for a profession the character doesn't have, and with the professions window closed. `Blizzard_Professions` loads on demand, so the addon loads it first; out of combat only. If it doesn't answer for other professions, those recipes fall back to the addon's own detail, built from the recipe item's tooltip. Superseded later that evening: Ikar folded the recipe window into the notebook, as a detail section below the list (see "Decided"). The detail needs the same data and the same probes; where `GetRecipeSchematic` doesn't answer, the reagents come from the recipe item's tooltip.

**Rejected by Ikar, 2026-11-09:** rows inside Blizzard's list (the bench's former "list section"). A click there would go through Blizzard's own selection and show the recipe in the professions window's detail pane, but only by writing into Blizzard's data provider, which Forever regenerates with unlearned recipes forced off (`Camelot/Blizzard_Professions.lua`): taint risk and a fight with Forever on every refresh. Also rejected on the same grounds: pushing a seen recipe into the professions window's own detail pane. A seen recipe shows in the notebook's own detail instead.

Found while building the bench's data (build 1.60.1.70790):

- Gathering professions have recipes on this build: Minage smelts (« Barres fondues »), and Minage, Herboristerie, Dépeçage and Pêche all make camp items (« Campement »), some from recipe items (« Plan : serre », « Plan : guide de terrain », « Plan : jardin de pierres »).
- `SkillLineAbility.MinSkillLineRank` is 1 on most rows. A recipe item's real requirement is `ItemSparse.RequiredSkillRank`. The column holds the rank for the 32 recipes the game teaches on its own (`AcquireMethod` 1, such as Forever's minor elixirs, taught with Alchemy at 1) and for 13 trainer recipes; the other 474 trainer recipes have no rank anywhere in the data (their yellow thresholds run from 20 to 250, so they aren't starting recipes): the addon reads it from the trainer with `GetTrainerServiceSkillReq`.
- Recipe item → recipe spell goes through `ItemXItemEffect` (this export of `ItemEffect` has no item column). Every recipe item also carries a learning spell (483 or 402265) to skip.
- The professions window lists recipe names, not item names: "De poussière à granules" makes "Granule de magie", and "Feu de camp basique" makes "Kit de feu de camp basique".

## Notebook looks (explored 2026-11-09)

Ikar asked for "a notebooky style, but with all the icons and other information we discussed", in five variations, then kept two: D1 as « Épuré » and the profession quest page as « Livre » (see "Decided"), and had the others deleted from the bench. Explored and dropped: Forever's two-page spellbook (`spellbook-Page-Left/Right-C60`), a ruled notebook in the quest log's leather (`book-bg`, `QuestLogBackground`), an illustrated spellbook with each recipe's result in a bronze frame (`spellbook-background-evergreen-*`, `spellbook-item-iconframe`), and a narrow pocket notebook.

« Livre » draws the profession's own quest parchment (`QuestBG-cooking`, `-enchanting`, `-tailoring`…, all twelve since 2026-11-10; `QuestBG-Parchment` only if one goes missing), with the profession sketched faintly behind the list. « Épuré » shows Forever's profession card in its inset (2026-11-10). Its text is the game's parchment ink (`PARCHMENT_MATERIAL_TEXT_COLOR`, #2E1F0F), its titles black in Morpheus, the quest-title font (file 615962).

## Display options (to mock in HTML)

The exploration bench, [bench/README.md](../bench/README.md), was built 2026-11-09 at Ikar's request ("Go for an exploration bench of the possibilities"). Ikar chose the same day (see "Decided"), and the bench now shows the chosen design. Its switches are the in-game options. Nothing is left open.

The list below is the full set that was explored.

Sorted by the three tiers of the wow-addon-ui skill: glance, hover, click.

**Glance: where the count lives.**

- A1. One line in the professions window, under the rank bar: "12 recettes vues ailleurs". An addon line beside Blizzard's frame, no Blizzard rows touched. Click opens the notebook.
- A2. In the professions book ("Métiers"): the same count under each profession. Only covers professions the character has.
- A3. Nothing at rest; reached on demand only (compartment, slash command).

**On the spot: when talking to someone or browsing.**

- B1. Vendor: one line at the bottom of the merchant window, "3 recettes ici que vous ne connaissez pas", plus a small mark on those rows.
- B2. Trainer: the same.
- B3. Auction house: the same mark on recipe rows in the results.
- B4. A recipe's tooltip, anywhere (vendor, bag, chat link): "Inconnue de vos personnages", or which character knows it, and where it was seen.

**Hover: a material.**

- C1. "Utilisé dans :" under the material's tooltip: known recipes, then recipes seen (with where).

**Click: the notebook.**

- D1. A standard window like the professions window (`ButtonFrameTemplate`), one tab per profession.
- D2. A book page, like reading a book in game (parchment `ItemTextFrame` style): a handwritten "carnet de recettes".
- D3. A side panel docked to the professions window, open only with it.
- D4. World map: a pin where recipes were seen, as an entry in the map's filter menu; a notebook line can place the game's waypoint there.

**Entry points.** The addon compartment and a slash command (the skill's default), plus A1's line.

## Why not an existing addon

Checked 2026-11-09 in game by Ikar and in code:

- **Mastercraft:** well made and translated, but built around levelling fast: the opposite of the immersion wanted.
- **ForeverArtisan:** looks like a debug menu. On a French client it never finds a vendor recipe: it looks for `"Recipe: " .. name` (`ForeverArtisan_Core/RecipeFinds.lua:222`), and French recipe items are "Recette : …". Trainer recipes work.
- **Profession Tracker:** its data is keyed by English recipe names (`Data.lua`), so on French every known recipe shows "new?" and the summary says "No recipes known yet": what remains is a copy of the vanilla list.

## The addon: KaLi Recipe

Ikar's go-ahead on 2026-11-10: "full implementation of the first version", following KaLi Quest's procedures (testing approach, style, architecture), under the name "Kali Receipe", spelled here as KaLi Quest's family: **KaLi Recipe**. Built the same day, **offline only: nothing has run in the game yet.**

**Where it is.** `recipe/addon/` in the [Warcraft-KaLi](https://github.com/Ikar-Rahl/Warcraft-KaLi) repository (until 2026-11-11, `recipe-notebook/addon/`, in no repository): `KaLiRecipe` (the addon), `KaLiRecipe_Tests` (`/kr test`, load on demand), `KaLiRecipe_Probe` (`/krprobe`, development only, not for players). Linked into the game on 2026-11-10, with Ikar's go-ahead ("add the addon to my game"): three junctions in `Interface\AddOns`, `KaLiRecipe`, `KaLiRecipe_Tests` and `KaLiRecipe_Probe`, made now by `tools\link_addons.cmd` with KaLi Quest's; `unlink` removes them. Saved data: `KaLiRecipeDB` (account-wide: characters, sightings, options), `KaLiRecipeCopyDB` (per character: a copy of the notebook, written at logout), `KaLiRecipeDevDB` (debug log, errors, API checks), `KaLiRecipeProbeDB`. Its format and rules: [saved-data.md](saved-data.md). Slash command `/kr` (`/kalirecipe`).

**Architecture**, as KaLi Quest's: every file starts with `local _, ns = ...`; events go through `ns.On` and `ns.SafeCall`, so an error is kept, sent to the game's handler for BugSack and said once per session; frames are made without a parent, then given one; nothing is written into Blizzard's frames or tables (post-hooks and post-calls only read, and the addon's own frames ride on Blizzard's or anchor to them); decisions sit in a pure model tested on a fake game.

| File | What it holds |
| --- | --- |
| `Core/Init.lua`, `Locale.lua` | Who the addon is for the shared code, `ns.Changed` (one redraw per frame); French strings first and the game's own through `ns.G` |
| `Shared/` | The code the KaLi addons share, copied from the repository's `shared/` (its [README](../../shared/README.md)): events, deferred work, guarded calls, the combat refusal, saved data's finite numbers, copies and logout sweep, the debug log and errors, the API check's machinery, the bug report, the slash command dispatcher |
| `Data/Recipes.lua` | Made by `recipe/tools/gen_addon_data.py` from the game's tables, numbers only: recipe item to recipe spell; each recipe's skill line, required rank, thresholds, category, product and reagents; the categories and their order; the professions' icons and names |
| `Data/Needs.lua` | Made by `recipe/tools/run_tests.py --write-needs`: what the addon takes from the game, for the API check |
| `Core/DB.lua` | Loading on a copy, upgrade steps, the bench's defaults, ranges, repair; a per-language cache of NPC and quest names, keyed by number |
| `Core/Model.lua` | Pure: states, the two counts, the three sections, categories in the game's order, who knows and who holds, « Utilisé dans », « Fabriqué par », search and filters, a sighting noted once per place |
| `Core/Text.lua` | Pure: dates, where a recipe was seen, where it's held |
| `Core/Game.lua` | The client as the model sees it, and the current character: professions and ranks, known recipes, recipe items in bags and bank |
| `Core/Scan.lua` | Vendors, trainers, the auction house, loot, quest rewards, bags and bank, the professions window, learned recipes |
| `Core/Sounds.lua` | The two sounds (2026-11-10): the quill and its shorter strokes, the parchments, the pick, the quiet gap |
| `Core/Commands.lua`, `SelfCheck.lua`, `Main.lua` | `/kr`; the API check and its assumptions; startup |
| `UI/Widgets.lua`, `Chat.lua`, `Tooltips.lua`, `Markers.lua`, `CountLines.lua` | Shared pieces; the chat line; tooltip lines; marks; « Carnet : … » |
| `UI/Notebook.lua`, `Detail.lua`, `Follow.lua` | The notebook, its recipe detail, « Suivre » |
| `UI/MapPins.xml`, `MapPins.lua`, `Options.lua`, `Report.lua` | Map pins; the options window, its page under AddOns and the compartment; the bug report |

**Testing**, KaLi Quest's procedure. `python -I tools/run_tests.py`, from the repository's root, must end in `ALL PASS` (`recipe/tools/run_tests.py` runs this addon alone). It runs the family's checks (`tools/kali/checks.py`, first written for KaLi Quest) on this addon:
- the code compiles; its C_ functions, global functions and methods exist in this build's docs or Blizzard's own code; no stray global; the package is whole; the needs list is current; the data holds together;
- what the fake would otherwise invent comes from this build (added by the review of 2026-11-10, after an invented bag table hid a real fault): every `Enum` table the addons name is put into the fake from the API docs, member for member; the addon's XML templates are built as the game builds them, so the world map's own assertions on a pin run offline; the French game strings the fake defines are the client's (`frFR.lua`); each sound on offer is a kit of this build's `SoundKit` table with a file, under its `SOUNDKIT` name, and the bench lists the same ones;
- the 59 tests of `KaLiRecipe_Tests`, the same as `/kr test` in game (the sound tests only pick, so `/kr test` makes no sound);
- the restart sessions: new Lua states started from the files the smoke session wrote at logout (both files; the account file gone; a newer copy), see [saved-data.md](saved-data.md);
- `recipe/tools/lua/smoke.lua`, a whole session on the family's fake API (`tools/lua/fakewow.lua`) plus `recipe/tools/lua/fakewow_recipe.lua`: a vendor, a trainer, the auction house, loot, a quest reward, bags and bank, the professions window and book, « Suivre », the notebook in both styles and sizes, tooltips, pins (hovered and clicked through the map's own handlers), options, the sounds at each visit, every command, the report and the probe.

117 deliberate breaks, each on a copy, are all caught (`mutate_recipe2.py`, `mutate_data.py`, `mutate_new.py`, `mutate_art.py` and `mutate_grip.py` in the session's scratchpad: the first build's 24, the review's faults put back, the sounds' rules broken, the strokes' stop and fade among them, the first in-game session's changes undone, each rule of the saved data broken once, and the second session's changes undone). The nan check written with comparisons is the one break no offline run can catch: only the game's Lua compares nan wrongly, and `/kr test` in game catches it; the first run missed one, which gave a new test. The first runs also found two faults the game would have shown: `C_TradeSkillUI.GetAllRecipeIDs` doesn't exist in this build (the addon now reads `GetFilteredRecipeIDs`, as Blizzard's own list does), and Book's parchment crop failed on an atlas without coordinates.

**My calls, not confirmed by Ikar:**
- **The generated data.** No game function says which recipe a recipe item teaches (the item's spell is the learning spell, 402265), so the addon carries the game's own links, as KaLi Quest carries `Data/Sorts.lua`. It's read only for recipes met, known or held, so nothing never met can show: that's how I read Ikar's "no built-in list". Where the game answers (a trainer's required rank, the window's categories), its answer wins. After a patch, `gen_addon_data.py` makes it again, and the API check notes any recipe item the data doesn't know.
- **The sounds** (Ikar, 2026-11-10: "one for a new recipe discovered, and a smaller one for a new source"). The game's own sound kits, played by number: they follow the player's effects volume and mute, and the addon ships no file. « Son d'une nouvelle recette » plays when a visit notes a recipe that wasn't in the notebook at all (never seen, known by none of the characters); « Son d'un nouvel endroit » when it notes a new place for one that was. One sound per visit, the same visits and recipes as the chat line (so not for recipes arriving in the bags, nor for recipes this character knows; quest rewards too since 2026-11-15), and at least 3 seconds after the last, so an auction house's pages or a run of loot make one and the quill ends before another starts; the bigger may still follow the smaller when a later page brings a recipe never met. Each sound is its own option, apart from the chat line, and can be « Aucun ». Ikar listened on the bench, 2026-11-10, and kept only the quest log's quill (`IG_WRITE_QUEST`, three takes of 2.2 to 3 seconds), for a new recipe; for a new place, "any other sounds like a pencil? shorter?". The game has no other writing sound (searched in the community list of its file names: the three quill takes are the only ones), so the shorter ones are the same quill stopped early: `PlaySound` returns a handle, and `StopSound(handle, 200)` fades it out (as Blizzard's talking heads do), after 0.9 seconds (« Quelques mots ») or 0.4 (« Trait de plume », Ikar's pick for a new place, 2026-11-10). The quill is one continuous scribble with no pause, so any of its takes stops cleanly there. The other short ones are two parchments, the bags' own sounds for a paper item laid down (kit 1209) or picked up (kit 1192), which have no SOUNDKIT name: the offline checks hold them against the file each plays. Both settings offer the same five.
- **« Volume des sons »** (Ikar, 2026-11-12: "is it linked to wow settings? Add a volume slider in the options"). Both sounds were already under the game's « Principal » and « Effets » volumes and its mute; the slider sets them against those, without touching the player's settings. **Louder, 200 % by default** (Ikar, 2026-11-13: "sounds is at 100 percent by default? we barely hear it"): the slider runs from 0 to 300 % in steps of 10, and what the addon asks never passes full (1), so the quill can reach 0.9 of full and the parchments stop at full from 200 % and 167 %. This build's `C_Sound.PlaySoundWithOptions` takes a `volumeOverride` (Blizzard's combat audio alerts use it, with their own 0 to 100 sliders). Its documentation doesn't say what the number means, and each kit has its own volume in the `SoundKit` table: the quill plays at 0.3 of full, the parchments at 0.5 and 0.6. Read as replacing the kit's own, which its name suggests, a plain 0.5 would play the quill louder than the game does. So the addon asks a share of the kit's own volume (`Sounds.KIT_VOLUME`, which the offline checks hold against the table), and at 100% asks nothing: the sound plays exactly as the game plays it. At 0% it plays nothing. The slider looks like the game's own Audio sliders (a percentage, silent while dragged, « Écouter » plays at the new volume), and shows only on a game that takes a volume. Above 100% depends on the assumption: if the asked volume multiplies the kit's own instead, the game may cap it and 200 % sound like 100 %. `/krprobe volume` measures the assumption in game: three short quills, read back with `C_Sound.GetSoundScaledVolume`. If the asked volume multiplies the kit's own instead, the addon must ask the share alone.
- **Chat, only what's new:** a recipe never seen, or a new place for it. A second visit to the same vendor says nothing. Recipes arriving in the bags are noted silently, as the ruling lists vendors, trainers, the auction house and loot. Quest rewards were too, until Ikar's "same behaviour as the rest" (2026-11-15): a quest window is a visit now, and a quest accepted this session.
- **Known** comes from the professions window (the only source allowed to take a recipe off), a trainer's « Déjà connu », a recipe item's « Déjà connu » tooltip line, `NEW_RECIPE_LEARNED`, and the spellbook (`C_SpellBook.IsSpellKnown`, which only adds).
- **Held:** recipe items only; the bank is read while it's open: this character's bank tabs. The account's tabs are left out, as what every character shares would show as one character's.
- **The compartment entry** shows the addon's title, « KaLi Recipe »; the window keeps « Carnet de recettes ». Click opens the notebook; right click, the options.
- **Map pins** use the world map's own data provider, with no entry in the map's filter menu, as that would write into Blizzard's menu. Only recipes this character doesn't know get a pin. A click places the waypoint.
- **The tooltip blue** is read from the game's own « Composant d'artisanat » line, the first time a tooltip shows one (`KaLiRecipeDevDB.reagentColor`); until then, a close light blue.
- **The icon** was the game's `INV_Scroll_03` until 2026-11-11. Now it's F2, « Plume fendue », on the bench's `icons.html`.
  KaLi Quest's « Noir et or » tile and gold K, with a split feather where KaLi Quest has its « ! ». Ikar's favourite
  from the exploration ("F2 still is the better so far"), confirmed as the pick later the same day.
  `python -I recipe/tools/make_icon.py kr-plume-fendue` writes `Media/Icon.tga`. The TOC names that file, and so do
  the minimap button and the bars' launcher (`UI/MinimapButton.lua`). The package check fails if a file the code
  names inside the addon is missing.
- **MIT**, as KaLi Quest. **No report address** yet, since there's no repository.
- **The footer** counts everything in the notebook. **A profession** the game gives under another number is recognised by its parent's number or its name.

**Assumptions about the game, and their test** (KaLi Quest's rule: each assumption is covered). The API check, `Core/SelfCheck.lua`, runs at login, when the professions window shows and when the auction house closes. It keeps its result per build, goes in each report, and says once in chat when something isn't as assumed.

| Assumption | Checked by |
| --- | --- |
| Every function, event, atlas, template and game string the addon names exists | The needs list, at login |
| `Enum.ItemClass.Recipe` is 9; tooltip data types are Item 0 and Spell 1 | "game numbers" |
| The data's product is the game's own (`GetRecipeSchematic`), and its reagents can be read; also how many recipes it answers for, learned or not, and how many amounts it corrected since the data (not a fault) | "schematics", on 25 noted recipes |
| A recipe item's required rank is the data's (`ITEM_MIN_SKILL` in its tooltip) | "required ranks" |
| Every recipe item met is in the data | "recipe items" |
| `GetProfessionInfo` gives the base professions' numbers | "skill lines" |
| A trainer's recipes are recognised: by its tooltip's spell, the item it makes, or its name | "trainers", with how each was |
| The search sent by « Relever les recettes » is taken and answered | "auction house" |
| The window's profession is one of the addon's, and the spellbook agrees with its learned recipes | "professions window" |
| The chosen sound kits play: `PlaySound` says it will, while the game's sound is on; `StopSound` stops a stroke (`/krprobe sounds` notes both) | "sounds" |
| The bank is this character's bank tabs (`Enum.BagIndex.CharacterBankTab_1` on) | `/kr test`, "the bank's numbers", on the client's own enum |

**Not testable by code, to try in game:**
- where « Carnet : … » sits under the rank bar and in the book;
- the marks on vendor slots, bags, Baganator and auction rows;
- Book's parchment crop, and « Suivre »'s gap past Forever's side tabs (48);
- whether the addon's auction search fills Blizzard's browse list (Ikar's screenshot of 2026-11-10 says it does), and the marks at the quantity's end;
- the chat colour and the map pins;
- Blizzard's own bags on Forever: their code is split by game type, and the hooks only attach where `UpdateItems` exists;
- how loud the sounds are next to the game's own, at Ikar's volume settings.

**To try in game, in order:**
1. Linked on 2026-11-10 (now `tools\link_addons.cmd`); a full restart of the game, as the addons are new.
2. Log in with `KaLiRecipe` and `KaLiRecipe_Probe`; `/kr test`; `/reload`. Then `python -I recipe/tools/read_saved.py` reads the probe and the API check.
3. Visit a vendor with recipes, a trainer (`/krprobe trainer` there), the auction house (`/krprobe ah`), the professions window (`/krprobe window`, then `/krprobe spellbook`), look at a recipe item's tooltip (`/krprobe tooltip <item>`), and open the bank (`/krprobe bank` there: the tab bank's numbers and what the addon read). `/krprobe sounds` plays every sound on offer, one every 3.5 seconds, and notes whether the game played it. `/krprobe volume` plays three short quills and says how the game takes a volume asked with a sound. `/reload`, and I read them.
4. Open the notebook (`/kr`) in both styles, try « Suivre » with the professions window, open the world map, and send screenshots, so I can see what the bench only approximated.
5. Listen to the sounds on the bench first (panel « Sounds »), pick in Options › KaLi Recipe › « Annonces » (each plays when picked), then visit a vendor with a recipe never seen.

**Review of 2026-11-10** (Ikar: "a full, thorough and in depth review"). Every file read, Blizzard's code checked for each frame and function the addon relies on. Fixed, each with a test or a smoke check that fails without the fix:
- **The bank was never read.** The code looked for `Enum.BagIndex.Bank` and `BankBag_N`, which this build doesn't have: Forever loads the tab bank (`Blizzard_UIPanels_Game/Camelot/BankFrame.lua`), `CharacterBankTab_1` to `_9` (6 to 14), and -1 is the keyring. The fake had invented the same names, so the tests passed. Now the character's tabs are read, and the fake's enums come from the docs.
- **Map pins would have broken.** The pin template had OnEnter and OnLeave scripts; Blizzard's `AcquirePin` asserts a pin template has none (it sets its own, which call the mixin's `OnMouseEnter`), and without `enableMouse` the pin takes no mouse at all. Now as Blizzard's pins: `enableMouse`, no scripts. The pins also grew with the map's zoom (no `SetScalingLimits`; now 1 to 1.2, as the quest offer pins). And the provider's refresh runs inside the map's loop over all providers: an error there would have stopped the map's own pins refreshing; it's now contained.
- **Errors at login and with refused data.** The scan's handlers ran on events that fire while the game loads, before `PLAYER_LOGIN` makes the model (`SKILL_LINES_CHANGED`, `BAG_UPDATE_DELAYED`), and after saved data was refused: an error each time. They now wait for the model; `Scan.AtLogin` reads what they'd have read.
- **A misread profession forgot its recipes.** A profession the game listed under a number and name the addon didn't recognise counted as given up, and its known recipes were wiped. Now none is taken as given up while one is unread.
- **The category filter** dropped a recipe whose category the professions window gave but the data doesn't hold: listed under « Divers », filtered by its raw number.
- **The detail's long lines** (a long NPC or zone name in a narrow notebook) ran past the right edge: cut with the game's ellipsis, whole on hover.
- **The « Déjà connu » check** of a recipe item in the bags was made once per session even when the tooltip hadn't loaded: now again until it has.
- **Wording:** `/kr` with an unknown command said "type /kr for help", which opens the notebook (now `/kr help`); the marks' options said « niveau » where the rest says « rang »; two English options read badly; an option's tip named the bench's invented Elorah. The bench's options page said pins were also in the map's filter menu, which they aren't.
- **Smaller:** the categories' collapse now plays the same click as the sections'; the badge falls back to the current character.

Looked at and left as they are: post-hooks and HookScript only read; frames are the addon's own, parented or anchored to Blizzard's; the compartment's call signature matches Blizzard's `AddonCompartment.lua`; Baganator's corner widget API matches the installed version's; the French game strings the fake uses are the client's.

Left for Ikar or the game:
- Blizzard's bank window gets no marks (the bags and Baganator do): Forever's tab bank has its own buttons, to hook once seen in game.
- The account's bank tabs aren't read (see "Held").
- A trainer that hides its unavailable services lists fewer recipes to note; the addon doesn't change the trainer's filter, as that's Blizzard's state.
- The notebook draws every row of the open sections at each refresh: fine for hundreds; a virtual list if it ever gets slow.
- The count lines in the professions book are at the bar's strata (HIGH, Blizzard's own for the rank bar), so they may show over a bag frame placed over the book.

**Ikar's first session in game, 2026-11-10.** `/kr test` passed and the probe found no fault. What Ikar asked for, and what changed:
- **Known recipes showed « ? » for their rank** ("a recipe already known should be in the book fully"). A trainer's recipe has no rank in the game's tables, and the trainer's list hides recipes already known unless its filter's « Déjà connu » (`USED`) is ticked; the professions window gives no rank either (`TradeSkillRecipeInfo` has none). Now the data carries the game's own rank where it has one (above), so the recipes it teaches by itself show 1; a trainer read with « Déjà connu » ticked gives the rest, since the scan already keeps the rank of every service listed; and the detail of a recipe still without one says so, in a line « Rang requis : pas encore lu : chez un maître, cochez « Déjà connu » dans son filtre ». Ikar asked whether such recipes are the starting ones, rank 0 by default: only those the game teaches by itself, so no default. Not done: ticking the trainer's filter for the player and putting it back, which would change Blizzard's state and its list's selection; Ikar's call.
- **Two « Élixir de Force mineure »** in « Appris »: two recipes of the game, 2329 (grey at 95) and Forever's 1245250 (grey at 15), both known.
- **A settings gear, top right** of the notebook, beside the close button: Blizzard's own (`questlog-icon-setting`, its highlight added at 0.4 as `UIPanelIconDropdownButtonTemplate` does); it opens the options. Ikar's next screenshot didn't show it: `ButtonFrameTemplate`'s border is a child frame at level 500 (its close button and title at 510), so a button at the frame's own level sits under the title bar. Now at the close button's level; the fake builds the template's border and close button, and the smoke test holds the gear above the border.
- **The gear opens a menu,** Ikar's ask on 2026-11-11 ("an option to report a bug"): « Options », then « Signaler un bug », as KaLi Quest's gear menu ends with it. One more click to the options, which Ikar accepted for it. Without Blizzard's menu (`MenuUtil`), the gear opens the options as before.
- **« Suivre » was a bit off** (Ikar's screenshot, measured): drawn at 24 for art of 22 (`Profession-button-arrow-right` resolves to Forever's `-c60` art, 22 by 22), its right edge 3 units past « Filtrer » below, and 5 above the middle of the title and skill bar. Now 22, in line with « Filtrer », centred on the header.
- **A tiny scroll bar in the detail** with nothing to scroll: the bar now hides when it isn't needed (`SetHideIfUnscrollable`, Blizzard's), and the detail takes 6 more pixels.
- **The rows' bag in a square, words under it:** both gone (above).
- **« Écouter » under each sound list** in the options, as Blizzard puts an action under a setting (a button row, `CreateSettingsButtonInitializer`).
- **« Fabriqué par » and « Utilisé dans » name the recipe, not where it was seen** (Ikar: "should carry the recipe, but not the source"): « vue » on the right, or who knows it. The option that put the place there went.
- **The vendor's price** ("store the cost on the vendors"): what the merchant asks, read at each visit (`C_MerchantFrame.GetItemInfo`, and `GetMerchantItemCostItem` for tokens or items), kept with the sighting and updated by the next visit, since a reputation's discount changes it; shown after the vendor in the detail and on the right of the recipe's tooltip, in the game's own coins (`GetMoneyString`).

**Saved data, format 2, 2026-11-10.** Ikar: "are the data saved coherent? This is the most critical piece. I want any future update to work well with previous data. People will also need to export and import (don't implement it now). We need the data to be upgradable, and robust. Resilient, recoverable." Their own file was coherent, and opens unchanged. Three weaknesses were found and fixed, all in [saved-data.md](saved-data.md), which is now the format's reference:
- Repair deleted what it didn't understand. Now it keeps anything from a later version and ignores it, and sets aside anything it can't read. The option pruning added earlier that day went too.
- Every default was written into the options, so a later change of a default never reached a player. Now only changes are saved.
- One file held everything, with only the game's `.bak` behind it. Now each character's file keeps a copy of the notebook, which brings it back or completes it.

The sighting's place is now a rule of the format, the same one merging uses. A forgotten recipe leaves a mark. The notebook records which version wrote it and when, and keeps a history. `/kr data` and `read_saved.py check` show its state. Ikar went ahead with "do it".

**Ikar's second session in game, 2026-11-10, evening.**
- **`/kr test` failed in game, one check:** "a nan and an inf taken out: expected 2, got 1". The game's Lua compares nan as equal to everything, so `v == v` and `v < math.huge` let it through; offline Lua compares as it should, so only the game could show it. Numbers are now judged by how they print (`DB.Finite`: digits, a point, e and signs only; nan and inf print with letters or #), and a test checks nan, inf and IDs without comparing them. Before this, a nan in the saved data would have been written, and the file would have failed to read.
- **« Suivre » still looked off, down and to the right.** Its "on" art was the button's pressed art, `Profession-button-arrow-right-pressed`, whose inner panel and arrow sit 2 pixels right and 2 down at the art's 44 (measured on the sheet). That's the look of a button held down. Now the normal art always, in colour when on and grey when off; the pressed art only while the mouse holds it, as a game button does; a highlight on hover.
- **Recipes still with « ? »**, such as « Potion de mana mineur » (2331): the trainer's recipes, as in the first session. None of Ikar's saved ranks is alchemy's, so no alchemy trainer has been read with « Déjà connu » ticked. Unchanged; whether the addon may tick that filter itself is still Ikar's call.
- **A minimap button, "ideally something that will be caught by Titan Panel"** (`UI/MinimapButton.lua`). The bars find addons through LibDataBroker-1.1, which each bar loads itself (Titan does), so no library is shipped: at login, if LibDataBroker is there, the addon registers a launcher, "KaLi Recipe", icon and name only (a data source would show a total, against the ruling of 2026-11-09). The minimap button is the addon's own, built like the common ones (the tracking border, the round background, the icon at their sizes), named `KaLiRecipeMinimapButton` so collectors such as MinimapButtonButton find it, and it goes round the edge of a round or square minimap (`GetMinimapShape`, which SexyMap defines). Both do what the compartment does: click, the notebook; right click, the options; the same tooltip. Options, a section « Minicarte »: « Bouton sur la minicarte » (on) and « Verrouiller sa place » (off); its place is `ui.minimap`, in degrees.
- **The trainer's price** ("Enseigner should have prices, dedicated option to show them or not too"): what the trainer asks, read at each visit (`GetTrainerServiceCost`), kept and updated as the vendor's, shown after « Enseignée par » in the detail and the tooltip. Its own option, « Prix des recettes enseignées », in « Infobulles », on by default. The vendor's price has no switch.
- The options said « entraîneur »; the game says « maître ».
- **"So impossible to get the level from something already trained?"** From the game, yes: no function gives a recipe's required rank (the one `requiredSkillRank` in the docs is an optional reagent slot's), the tables have none for 656 recipes, and the colour thresholds don't give it (yellow minus 25 is right for 16 of Ikar's 24 tailoring ranks, wrong for 8). WhatsTraining, installed, carries Forever's trainer ranks (MIT; all 24 of Ikar's matched, 11 of their 13 missing ones found), but Ikar ruled: **"no external data, as much as possible."** So the rank comes only from the game: its tables, or a trainer read with « Déjà connu » ticked.
- **Every profession's art, in both styles** ("add the arts to missing professions in the tabs, also add them to the minimalist design"). Book had no quest page for first aid, herbalism, mining and skinning, which got the plain one: the build has all four (`QuestBG-FirstAid`, Forever's own art, and `QuestBG-herbalism`, `-mining`, `-skinning`). Clean now shows, inside its inset, the card Forever's professions window puts behind a recipe (`Profession-background-card-<profession>`, Camelot's `GetProfessionBackgroundFormat`): dark brown, the profession sketched faintly in its bottom right, so the window keeps its dark look. It covers the inset at any size, cropped from the top and left so the drawing stays; a card the build lacks leaves the inset as it was. All 24 names are checked against the build's atlas tables.
- **The width and height can't be watched** ("the option close all others"): Blizzard's options panel is a centre window (`area = "center"`), and showing one runs `CloseWindows`, which hides every window in `UISpecialFrames`, the notebook among them. Ikar asked for Edit Mode: this build's Edit Mode manages Blizzard's own systems only (`Enum.EditModeSystem`), with no entry for an addon's window; the addons that appear there hook Blizzard's manager, through a library. Instead, at Ikar's go-ahead, a **corner grip**: Blizzard's own (`PanelResizeButtonTemplate`, the chat windows' grip), bottom right, above the window's border. The notebook is laid out again as it's dragged, held within the ranges of « Largeur » and « Hauteur », and the size is kept there in whole units when let go; docked, the notebook goes back on the professions window. The sliders stay, for exact values and the reset. Since 2026-11-13 they're in the options' own window, which leaves the notebook open (below).
- **The auction house with Auctionator** (Ikar's two screenshots). Both faults were the addon's own, not Auctionator's: the marks went after the first cell's text, and in Blizzard's browse list the first column is the price (`GetBrowseListLayout`: price, item, quantity, favourite), whose cell has a `Text` too. The marks now go after the item's name, in the cell with an icon and a text (`AuctionHouseTableCellItemDisplayTemplate`). The fake had the same wrong row, one cell with a text, which is why the tests passed; it now builds Blizzard's four cells. « Relever les recettes » sat at the top right, over « Filtrer » and « Recherche »: it's now in the empty strip along the bottom, right of the money, and shows only with the browse list (an item's auctions, selling and Auctionator's tabs have their own buttons there). Why it showed: the addon's query went one second after opening, while Auctionator's own queries held the game's throttle, so it was refused. Now it waits until the house is quiet (no query in the throttle, nothing sent, queued, answered or listed for 2 seconds), so it never cuts into Auctionator's scans, whose results are read all the same; the button shows only if the game refuses the query, gives no answer, or is still busy after a minute.
- **"I see no button, and the addon constantly opening his page, it should never take control over the user"** (with a screenshot of the browse list, every row a recipe). The addon's search replaced whatever the house showed: it waited for 2 quiet seconds, and a quiet house is also a player reading their own results, so their search was swapped for the Recipes category. Ikar's ruling of 2026-11-09 (one search each time the house opens) is replaced: **the addon never searches by itself.** « Relever les recettes » is now always there with the browse list, bottom right, and sends the search on a click; it stays for another. It's a child of the auction house, so the house's dialogs cover it. Like the game's own search button, it doesn't wait for the throttle: the game queues what's sent. What the game lists, by the player's searches, Auctionator's scans or the button, is read as before. The whole waiting machinery went with it.
- **The marks sat over long names** (the same screenshot): after the name, held 60 short of the column's end, which on a long name is its middle. The name column fills the row and a long name runs to its end, so nothing can sit after it. The one space Blizzard leaves empty is the end of the quantity's column: its cell is 50 wide with the game's copper prices (60 less 10 of padding), the count is written from the left in a few digits, and 10 more are free before the favourite's star. The marks go there, from the right: the state at the edge, so it reads as a column, then the eye, then the bags' marks, as many as fit beside the count (with three digits, the state only); the item's tooltip says it all.
- **"Will it work as well with Auctionator and Classic? Can a user disable the auction integration?"** Auctionator, as installed (version 344): on Forever it loads its code for the modern auction house, and its searches, shopping lists and scans go through `C_AuctionHouse.SendBrowseQuery`, so the recipes they list are noted as the player's own searches are. Its result lists are its own frames, with no API to mark rows (its `Auctionator.API.v1` gives prices, searches and shopping lists), so they get no marks and no button; marking them would mean hooking its frames, against the ruling of 2026-11-09. Hovering one of its rows shows the game's item tooltip (`SetHyperlink`), with the notebook's lines. The button shows on Blizzard's « Acheter » tab, which Auctionator opens by default. Classic: the addon is built for Forever only (`## Interface: 16001`) and doesn't load on Blizzard's Classic clients; Era and its kin have the old auction house (`AuctionFrame`), Cata and Mists Classic the modern one, and the professions window, art and APIs differ more widely. A port would be its own project. (Ikar then said they meant Blizzard's own auction house, without Auctionator, by "classic": that's the one the addon is built on, Blizzard's browse list and frame, so the Classic clients part answers a question not asked.) The switch: **« À l'hôtel des ventes »**, in « Fenêtres et carte », on by default, takes away the button and the marks there; the recipes listed are still noted, since the auction house is one of the places of the ruling of 2026-11-09.
- **No marks at the auction house** (Ikar, 2026-11-13: "let's remove the tips from the hotel des vente, both vanilla and auctionator. They conflict with existing features functionaly. Let's keep the info in the toolitip and the button to scan. remove also corresponding options"). The state, the bags' marks and the vendor's eye no longer go on Blizzard's browse rows (Auctionator's own lists never had any). What they said is in the recipe's tooltip, which both lists show on hover. « Relever les recettes » stays, with the browse list, on a click only. Gone with them: the options « Vue chez un marchand » (`mVendor`) and « À l'hôtel des ventes » (`ah`), which took the button away with the marks; the button now has no switch. A saved file that holds either keeps it, unread, as for any option this version doesn't know. The model's vendor check (`AtVendor`) and its test went too: nothing else asked it.
- **The options in a window of their own** (Ikar, 2026-11-13). Asked whether KaLi Recipe should be set in Edit Mode too, as KaLi Quest now is, I advised against it: the notebook is a window opened on a click, as the professions window is, which Blizzard leaves out of Edit Mode; opening Edit Mode closes every window, the notebook among them; and with « Suivre » its place is the professions window's side. Ikar: "Peux etre lui donner les option dans une fenetre separer ?", then "comme dans flare". Built, tested offline only:
  - **The window** (`UI/Options.lua`) is the shared settings window, `Shared/Dialog.lua`, made the same day from KaLi Quest's dialog in Edit Mode, so both addons' look and behave alike: the title, the folding sections of the game's Keybindings page (one open at a time), the rows and buttons of Blizzard's Edit Mode dialog. It opens beside the notebook, on the side with room for it, else in the middle of the screen; it can be dragged, and Escape closes it as it closes the game's windows. The notebook stays open, so its width and height, and everything else, can be watched as they're set; the corner grip stays.
  - **Its sections**, the old page's, in its order and under its names: Annonces (the chat line, both sounds with « Écouter » under each, the volume), Marques sur les recettes, Infobulles, **Carnet**, open first (style, « Suivre », width, height, the rows' two icons), Fenêtres et carte, Minicarte, and Diagnostic, with the bug report.
  - **Its buttons**, Edit Mode's: « Annuler les modifications » puts back what was set when the window opened; « Par défaut » puts back every option, with no question asked, since « Annuler les modifications » gives them back. Neither plays a sound: a sound plays only when it's picked. The reset row at the end of each section went with the page.
  - **The page under AddOns**, as FlareUI's is to FlareUI's own window, holds no setting: « Options », whose button « Ouvrir » closes the game's options the way Blizzard's own buttons there do (`SettingsPanel:Close(true)`, which keeps what was set and asks first when a change waits for « Appliquer », and then the window waits), and opens the window; then the bug report's row.
  - My calls: the gear's « Options », a right click on the compartment, the minimap button or an information bar, and `/kr options` all open the window. It opens in a fight, since nothing in it is held by the game's combat rules. The notebook's « Suivre » button and its grip update the window while it's open. The « Suivre » tooltip's « Aussi dans Options › Add-ons » now says the options are behind the gear.
  - **Then, the same day,** Ikar, having seen it: "Pas besoin de option et signaler un bug, ca peux directement ouvrir les option. Stylise un peux la fetre d'ailleur, similaire a celle des recette (pas d'option, style minimaliste)." **The gear opens the window straight away**, and closes it on a second click: no menu, since the bug report is the window's last section. **The page under AddOns is one button.** **The window takes the notebook's « Épuré » look**, whatever the notebook's style, with no option for it: ButtonFrameTemplate without its portrait (the title bar, its close button, the dark inset under the rows), the notebook's own section headers (the gold name, a + or a –, the thin gold rule), and the two buttons along the bottom, « Annuler les modifications » at the left and « Par défaut » at the right. The shared window takes it as `look = "window"`; KaLi Quest's dialog keeps Edit Mode's look, being in Edit Mode. The page under AddOns can't open the window by itself when shown: the game's options reopen on the last page picked, so they'd close themselves each time.
  - **A vendor's limited stock** (Ikar: "est ce que le vendeur a un stock limiter ou pas de la recette. il faudrait un petit indicateur, quelle sont les option ?"). The game gives each item's stock at every visit (`C_MerchantFrame.GetItemInfo(i).numAvailable`: −1 unlimited, the count left, 0 sold out) but never when it comes back. The options were put on the bench's `stock.html` (five forms, five places; I'd suggested the word « stock limité »). Ikar's ruling: "we shoudl store the full information when visiting. But, we should show only the icon, and always when we show the name of the vendor, no special logic. We do not care about the stock now, we want to know if it is limited or not, and for storage, we shoudl store the higher number in case of update. Again, the moment to moment has no value. ... gray clock icon will suffice." Built, tested offline only:
    - **Stored:** each vendor sighting's `stock`, as the game gives it, the highest of all visits there and of two copies merged (see [saved-data.md](saved-data.md)). A sold-out visit doesn't lower it.
    - **Shown:** the auction house's clock (`auctionhouse-icon-clock`, my pick among the build's clocks: plain white, so it takes the grey; the quest log's yellow one is KaLi Quest's timed-quest marker), tinted grey (`|A:…:128:128:128|a`), 12 by 12, right after the vendor's name, in every line that names a vendor with a limited stock: the notebook's detail and rows, the recipe's tooltip, the map's pins, the waypoint message and `/kr seen`, through `Text.Where` and `Text.At`. No count, no « épuisé », nothing for a vendor without limit or one noted before this.
    - **My call, the chat line:** it names the vendor once for every recipe noted at that visit, each with its own stock, so there the clock goes after each limited recipe's link.
    - The bench's scenes don't show the clock: their invented vendors have no stock.
  - **Quest rewards as the rest** (2026-11-15). Ikar thought the addon didn't handle recipes from quests, and proposed noting one "as soon as we talk to the quest giver ... even if we do not take the quest". It did, on the offer (`QUEST_DETAIL`) and the turn-in, but silently, by my reading of the ruling of 2026-11-09 (the chat line for vendors, trainers, the auction house and loot), so nothing showed it happening; Ikar's notebook held two (« Brouet de trotteur », « Les boudins de Thelsamar »). Ikar: "same behaviour as the rest, sound, log line, harden the logic, and we need an icon to show that theses are special receipes, like the exclamation quest icon. with quest giver, and zone." Built, tested offline only:
    - **The line and the sound,** as at a vendor: one visit per quest window, the first time a recipe or a new place for it is seen. One quest's recipe gets the single form, as loot does: « Carnet : [Recette : Brouet de trotteur] notée, ! en récompense de « Brouet de trotteur », quête donnée par Alanndarian Nightsong (Sombrivage). »
    - **The giver and the zone:** on an offer, the quest's giver (the `questnpc` unit, Blizzard's quest window's) and where the player stands, so the map gets a pin and the detail a waypoint. An object's offer, as a wanted poster, keeps its place, with no NPC; an item's or a party member's share, neither. A turn-in names no place, the one who ends a quest being often another: the offer's stays. The words: « Récompense de « … », quête donnée par …, Sombrivage », « Récompense de « … », Sombrivage », or the quest alone.
    - **The mark:** the world map's own for a quest offered, the yellow « ! » (`QuestNormal`, as `QuestOfferDataProvider` draws it), 14 by 14, first in each line that names the quest (detail, rows, tooltip, chat, waypoint message, `/kr seen`), and the pin's own art on the map in place of the plain one. My call where it goes: first, as the line is the quest's and a list is read by its starts; the vendor's clock qualifies the vendor, so it follows the name.
    - **Harder:** the reward's item is read by its number (the sixth thing `GetQuestItemInfo` gives, as Blizzard's quest window reads it), its link only when that's missing; and read again on `QUEST_ITEM_UPDATE`, when the game sends a reward's data after the window opened, as Blizzard's quest window shows its rewards again then. The quests of the log are read too (`GetQuestLogRewardInfo`, `GetQuestLogChoiceInfo`, Blizzard's QuestUtils' pair), at login and as the log changes, each until every reward named its item: offers never seen, as quests taken before the addon or shared, are noted, with no place. Silently, but for a quest accepted this session: no line at login.
    - **Not done:** an NPC offering several quests shows their rewards only once one is opened; opening them would act in the player's place, against the ruling of 2026-11-10.
  - **The vendors visited, on hover** (2026-11-21). Ikar: "when hovering a vendor we see vu (gray) or jamais visite) green", then "also there shoudl a vu ailleur, white, for when it was visited by an alt", then "show no receipe (gray), or has receipe (white). with icon if from alt. never visited in green, and if alt already visisted but alt discoverability is diabled shoudl be green for local character"; the option for alts, "there is the sur un autre personnage". Built, tested offline only:
    - **Stored:** each vendor opened, by character, its last time (`visits`, [saved-data.md](saved-data.md)), from `MERCHANT_SHOW`. Nothing kept them before: the names cache holds every NPC met, vendors among trainers and quest givers. A vendor known by the recipes it sold, before, counts as another character's until this one opens it.
    - **Telling a vendor never opened:** no function says an NPC sells. The game's own icon for it does, the one its nameplate would show (`SetUnitCursorTexture`, as Blizzard's nameplates and gamepad bar use it), set on a texture of the addon's, never shown, and its file read back. Ikar's probe, the same day: « Crosshair_Pickup_64 » for a plain vendor, « Innkeeper » for an innkeeper, « Taxi » and « Quest » for a flight master and a quest giver, « Unable » before the kind out of reach, and those two only with the lower priority icons asked. The game gives one icon: a vendor that talks or gives quests shows that, and says nothing until opened (Ikar: "I am fine with the limit"). Repairers' and the merchant cursor's own (`repairnpc`, `buy`, as `Cursormode` names them) count too, not seen.
    - **Shown:** one line in the NPC's tooltip, after the game's: « Carnet : visité, 3 recettes » in white, « Carnet : visité, aucune recette » in grey, the friend icon first when only another character opened it, « Carnet : marchand jamais visité » in the game's green. With « Sur un autre personnage » off, another's visit doesn't count: green for this one. Forever has no game option for it: retail's « Afficher les quêtes achevées sur le compte » isn't in its settings (Camelot's), and that filter is always on there.

**In the family's repository, 2026-11-11.** At Ikar's request, KaLi Recipe joins KaLi Quest in one public repository, [Ikar-Rahl/Warcraft-KaLi](https://github.com/Ikar-Rahl/Warcraft-KaLi): `recipe-notebook/` became `recipe/`, and its probe is in git: players install the addon's own folder only, and a release package, once there is one, must leave it out. What both addons run the same way is in `shared/`, copied into each addon's `Shared/` folder: the event core, the debug log, the API check's machinery (this addon's assumptions stay in `Core/SelfCheck.lua`), the bug report and its window (its sections stay in `UI/Report.lua`), the slash command dispatcher with the commands for debugging, and the in-game test harness. Visible changes: the API check also looks for the two sound CVars this addon reads (`Sound_EnableAllSound`, `Sound_EnableSFX`, both in this build), the report names what a patch broke since the last other build seen, as KaLi Quest's did, and its address is the repository's issues (my call, as Ikar ruled for KaLi Quest: the report's address is the repository's new-issue page). The runner's checks were KaLi Quest's runner, loaded; they are now the family's (`tools/kali/checks.py`), with the same results line for line. Each move was checked: both addons' tests and smoke sessions pass, and the generators give the same files. The shared code's 25 deliberate breaks (`tools/breaks/shared.py`) are all caught by both addons' tests. Before its own checks existed (`tools/lua/smoke_shared.lua`, played by each addon's runner on its copy), most of them went unseen by one addon's tests or both: each addon had tested its copy only where its smoke session happened to use it.

**The review of 2026-11-11.** At Ikar's request, a review, then "Fix all". On build 70862 the API check had told Ikar in chat that the game didn't answer as assumed: "skill line 0", which is the game's own "no profession" (the professions window answers it until it knows its profession, and Blizzard's code reads 0 so); now nothing to note. The fake had answered nil there, which hid it; it answers 0 now, as the game does. The API check runs at login with the saved data refused too, as KaLi Quest's: a fifth restart session holds it, and that both files are then left as they are. An empty list of professions while the character had some may be the game not ready: none is given up then (giving one up forgets its recipes), and the list is read again 10 seconds later, believed only if still empty. The notebook's saved place is checked for its anchor names too, which `SetPoint` would refuse. The hammer says why in a fight, as the other buttons do. This addon's own copies of the saved data's helpers (a copy, a count, a finite number, the sweep before saving) are the shared ones now, which KaLi Quest's saved data uses too, and its debug table is swept of nan and inf at logout as well. Every fix has its deliberate break in `tools/breaks/recipe.py`. The in-game tests last ran on 2026-11-10 and failed on nan, fixed offline since: they wait for the game's links to point at this repository.

**The review of 2026-11-16.** At Ikar's request, a review of the three addons ("I want them to be flawless"), then "Fix all". Every offline check passed before it: what it found had got past the tests, mostly because the fake game answered what the game doesn't. The fake changed first each time, then the code, and every fix has its deliberate break in `tools/breaks/recipe.py` or `shared.py`. Tested offline only.

- **The map's pins in a fight.** The world map asks each pin it hands out to let right clicks through to it (`CheckMouseButtonPassthrough`, then `SetPassThroughButtons`), a call the game refuses an addon's code in a fight: with the map opened then, each pin was a blocked action against KaLi Recipe. Read in Blizzard's source, not seen in Ikar's records. In a fight the pin now waits, keeping what it had, and is told once the fight ends. The fake's map never asked; it asks now, and what the game blocks is listed.
- **Units the game hides.** In a dungeon or a battleground a unit's GUID and name can come as secret values: comparing one, or turning it to text, is an error, and a recipe's sighting was lost with it. Every read (a vendor, a trainer, the looted mob's name off the target, a quest's giver, a tooltip's line) goes through `ns.Plain`, which gives nil for one: the recipe is still noted, without the NPC nobody could name. An offline check fails a call the API docs mark so that isn't read that way.
- **The auction house's list.** Each page the game adds comes with its own rows (`AUCTION_HOUSE_BROWSE_RESULTS_ADDED`); they are read, and the whole list no longer is for every page, which made a long search cost the square of its length.
- **No false alarm from a search closed on.** « the query had no answer » was said whenever the house closed before the answer came. Only a search the game was free to take (none of another addon's going), still unanswered after the house stayed open 15 seconds, is one it didn't answer; else the API check notes how soon the house closed and says nothing.
- **The page under AddOns is a frame of the addon's own** (`Shared/Page.lua`), with its one row, the button to the window: nothing in Blizzard's own list of settings, where the game blamed KaLi Quest on 2026-11-12 for what its Social page did (KaLi Quest's record has the account).
- **The notebook's place** stays in the addon's data alone: dragged or sized, it leaves nothing in the game's own layout file.
- **Every label fits its room, in each language.** The options window's label for a list is 100 wide and two lines, and the game cuts a longer text with an ellipsis. « Son d'une nouvelle recette » took three lines: measured with the game's own font, not seen in game. It is « Son : nouvelle recette », and its pair « Son : nouvel endroit ». Ikar accepted both on 2026-11-16, with the before and after in hand. An offline check (`tools/kali/labels.py`, "labels:" in the runner) measures every text of the window and of the options page in every language, with the font file kept in a bench's art folder. **To see in game:** the options, « Annonces ».
- **The languages reviewed, 2026-11-21** (Ikar: "Review the transition in detail, make sure everything make sense, clear, in each language"; the three addons' findings in `hud/docs/review-2026-11-21-languages.md`). French names a trainer « Maîtres de métier » in the sources' filter, as the game and the tips do (it never says « entraîneur »), and « add-on » as the game. The options button's tip said « opens it » for the window or the notebook, in English and German: « that window ». English spells as the game (« color », « gray »). Then (Ikar: "make the translation correct in each language, with each language it own rules", "each language in it own file", "About icons, yes. As much as possible."): each language's own quotes (« », “ ”, „ “), French's no-break spaces and ’, one language a file under `Locale/`, the mouse buttons as icons in « [left] ouvrir le carnet » and the minimap button's tip; hud/docs/design.md's « The languages, 2026-11-21 » has the rules. A chat line after « KaLi Recipe: » that is a whole sentence starts with a capital in German; « Zeilen höchstens » is « Maximale Zeilenzahl ».
- **An event the game refuses** as the addon registers it, by an error or by answering no, is named by the API check: its handlers never run, and nothing said so.

**Its tests in parts, the night of 2026-11-24.** `recipe/tools/run_tests.py` runs parts alone (`--only static`, `tests`, `smoke`, `shared`, `labels`, `restart`; `--at` one block of the smoke or one static check), and each of this addon's 84 deliberate breaks is linked to the part that catches it (`tools/breaks/links/recipe.json`): all 84 run in about 9 seconds, where each had run the whole runner, 14 seconds a break. The record is in hud/docs/design.md, « The breaks made quick, the night of 2026-11-24 ».

**Lean, 2026-11-27** (Ikar, after the same work on KaLi HUD: "Take a look now more in depth for the 2 other add-ons. You
know the drill"). Every allocation of the addon's hot paths traced to its line (`recipe/tools/profile.py`, the family's
profile and tracer, `tools/kali/profile.py` and `F.Trace` in `tools/lua/fakewow.lua`), on an account as in play: five
characters knowing some hundred recipes each, three hundred recipes seen at forty vendors, five bags full, a full quest
log. The fake first made to give what the game gives: `C_QuestLog.GetInfo` a table of 27 fields at each call, the bags'
`GetContainerItemInfo` one of twelve, the professions window's `GetRecipeInfo` one of 42 fields with three lists, its
list a new table; the fake's three fields had hidden the largest cost of all. Then what changes nothing made to make
nothing, held by the runner's `lean` part (`recipe/tools/lua/lean.lua`, a second) and a deliberate break for each
saving. Offline only: nothing seen in game.

- **A hovered item's tooltip** is set again by the game every 0.2 s (its bag button's `UpdateTooltip`,
  `ContainerFrame.lua`), and each time the lines were made again: 56 KB a time for a material of 310 recipes, a
  function and a list for each recipe it goes into. The lines are kept with the model's cache, by item and by recipe,
  until the notebook changes, an option they read does, or the colour; a name that loads, or a name the notebook takes
  anew, lets them go. Now nothing, for every kind of tooltip. The model keeps what it worked out the same way (who knows
  a recipe, who holds it, what an item is used in and made by, the names), with no key nor function made at each
  asking.
- **The quest log** was read whole at each `QUEST_LOG_UPDATE` (42 KB of the game's tables for 25 quests) for the
  rewards of quests not read yet: a row is known by its quest's ID, and only a quest not read yet is read whole. Now
  nothing.
- **The professions window's list**, which comes again at each craft and each change of the bags while it shows, read
  each of its recipes whole (in the game some 3 KB each, a few hundred KB for a profession): each is read once a session,
  while it stays known (Forever lists learned recipes alone; one learned after comes with `NEW_RECIPE_LEARNED`; one given
  up is read again). Its profession, its count line's text and the functions asked for at each update are kept too.
  Now the game's list alone, a table.
- **A loot** (`BAG_UPDATE_DELAYED`): the bags' numbers, the counts' and the read's tables kept, the player's place read
  only for a recipe that arrived unseen: now the game's table for each recipe's slot alone. **The open bags' marks**,
  drawn again at each of the bags' updates: nothing (the atlases asked once a name, the marks' lists kept).
- **The index of the data** (which items teach, make or use what), made at login and kept: an entry of one value holds
  the value, not a list, some 400 KB less, a login's 1064 KB on the addon's lines now 719.
- The API check at a window shown and at the house closed no longer lists every recipe to keep 25; a vendor's slot is
  read once for its price and its stock.

**Found on the way, fixed the same day** (Ikar: "Yes, fix it"): `ns.Call` gives back three results, so the item's
class read through it (`GetItemInfoInstant`'s sixth) had always been nil: a recipe item the data doesn't know was never
noted, from the bags nor at a vendor (`Game.unknownRecipeItems`, for the API check). Read directly now, once an item
(`Game.ItemClass`), with its subclass: a book (`Enum.ItemRecipeSubclass.Book`, 0, added to the API check's numbers)
teaches no profession's recipe and isn't noted (`Game.UnknownRecipe`). The smoke notes a recipe the data lacks at a
vendor and in the bags, not a book; four breaks.

**The notebook open while names load, 2026-11-27.** Ikar, after his in-game run: "kali receipt 18mb when opened. Maybe
it is expected, but I want to be sure of it." It wasn't: each item's name the game sent (`GET_ITEM_INFO_RECEIVED`, many
of them while the notebook asks for names: its detail, its search, a row's tooltip, and any other addon's) had let the
model's whole cache go (Tooltips.lua's handler), and the notebook, open, drew itself again at the next frame with every
recipe of the profession worked out again: in the profile, thirty names loading one a frame made 21.4 MB, 8.3 MB of it
the recipes' info tables alone (19,020 of them).
- A name that loads lets go only what holds names, or an order by them (`M:NamesChanged`: the tooltips' lines,
  « Utilisé dans », « Fabriqué par », the map's spots); the recipes' info, the lists and the counts stand on none. The
  thirty names: 0.43 MB on the addon's lines with the drawings lighter as below (in the lean account, a name 13.2 KB,
  from 728.6 KB); a drawing with nothing changed 15 KB (24), the search's two letters typed and taken back 21 KB (30).
- Each drawing lighter: the lists themselves when nothing is searched or filtered, not copies; the groups sorted by one
  comparison made once, the model's names kept by it, no list of names nor function for each group; the colours made
  once; a place's name (`C_Map.GetMapInfo`) and a category's (`C_TradeSkillUI.GetCategoryInfo`, once the professions
  window gives it) read once, each a table of the game's at each row and each heading before.
- Held: the smoke, a name that loads lets go what holds names and keeps the info and the lists; `lean`, the notebook
  open and a name loading, to the byte (13,824), and no place or category asked of the game again; ten breaks, one
  moved onto the new code.
- Left (the ledger): a drawing makes a group's table and list for each category and a row's sub-line pieces, about
  13 KB for the lean account's cooking, made at each name that loads while the notebook shows (one drawing a frame,
  however many came in it); after any change of the notebook (a recipe noted, learned, an item moved), the open
  notebook works its profession's recipes' info out again, about 1 KB a recipe, kept until the next change; the frames
  and their rows, made once. What the game's figure for the addon shows once the notebook is open: not measured in game.

**What will be needed again, kept, 2026-11-27.** Ikar, of the lean work: "check that you do not agresaivly clean other data that will need to recalculated most probably. Sacrificing speed and CPU to get memory is not a good deal."
- The recipes' info (`M:Info`) kept past the notebook's changes, none of which changes it: it stands on the data and on
  the rank and the category noted for the recipe (`db.reqs`, `db.cats`), compared at each reading and read again where
  either is another. Each change (a recipe noted, learnt, an item moved) had let every one go, about 1 KB a recipe, and
  an open notebook made its profession's all again: in the lean account a change with the notebook open makes 97 KB
  (742 KB).
- An item's name that loads lets go what holds names, and draws the open notebook again, for an item the data names
  alone (`M:HasItem`: a recipe's own, what one makes, what one uses): the game sends one for every item any addon asks
  about. Another's: nothing.
- Left as it is: a change lets the rest go (the lists, the counts, who knows and holds what, the tooltips' lines), each
  standing on what changed; the names the game gave, read again after a change (a call of the game's each, no table).
- Held: the smoke (the info kept past a change, a rank and a category noted each read at once, another item's name
  keeping the tooltips' lines); `lean` (a change with the notebook open, to the byte; another item's name, nothing);
  five breaks, one moved onto the new code.

**Left, known.** Login, the frames made (once); the API check at a window shown and at the house closed, by design (a
recipe's schematic, the game's table, for each of its 25); the world map open, its pins made again at each change; the
notebook open, its list at each change and keystroke (lighter since, the entry below); a unit's tooltip, a few bytes for
the NPC's number read from its GUID.

**The filter by currency, 2026-12-02.** Ikar: "could we add in the filter by currency ? (colg, merchant, honor etc)".
The notebook already kept each vendor's and trainer's price (2026-11-10: "store the cost"): copper, and each currency or
item of an extended cost. His notebook that day: 557 trainer and 195 vendor sightings in gold, 312 in « Faveur
marchande » (currency 3402, the « merchant » he named), one in « Bon de Sombrelune » (515), none in items. The build's
currencies (`CurrencyTypes`, in `tools/.cache/db2/1.60.1.71139/`) also hold « Points d'honneur » (1792).
- **The section:** « Monnaies » (the game's `CURRENCY`), between « Sources » and « Possession ». Listed: what the shown
  profession's recipes were seen asking, never a fixed list: « Or » (`BONUS_ROLL_REWARD_MONEY`, the money frame's coin)
  first, then each currency, then each item given in exchange, each by name, with the merchant window's icon. A
  currency's name is the game's (`C_CurrencyInfo.GetCurrencyInfo`).
- **What passes:** a recipe one of whose prices takes a checked one; several checked, any of them, as « Sources ». A
  trainer's gold counts, whatever the option that shows its price. The auction house's price isn't kept: its recipes
  are under « Sources », « Hôtel des ventes ».
- **One checked stays listed** in a profession none of whose recipes asks it, with the game's icon, so it can be
  unchecked; unchecked there, it goes.
- **My call:** the filter button, when it isn't the game's own dropdown, opens the menu as a context menu on a click,
  whichever button it is (the fake's is neither): the smoke opens the real menu.
- Held: a model test (each payment, the trainer's gold, the profession's list with icons), a smoke block (the order,
  each payment checked in the list, a checked one in another profession, « Or » absent where no gold was seen), twelve
  breaks, all caught.

**Auctionator's « Coût » and « Gains » in the recipe's page, 2026-12-02.** Ikar: "In KaLi Receipe, when selecting a
receipe, we don't see it price from auction house, as we do in the main crafting view, who is responsible for that ?
auctionator ?"; then "the hover give you the auctionator price item by item, not the summ of componant that we see in
the craft journal". Auctionator hangs a frame of its own on the professions window's recipe
(`AuctionatorCraftingInfoProfessionsFrameTemplate`, its `Source_Mainline/CraftingInfo`, loaded on Forever): « Coût : »
and « Gains : ». The page shows the same two lines, under « Composants : », read through Auctionator's public API
(`Auctionator.API.v1`, caller « KaLiRecipe »), as SkillUpForever does.
- **Worked out as Auctionator does on Forever:** a reagent at its vendor price, else its auction price, the auction one
  when lower; « Gains »: the product's auction price, times what one craft makes at least, times 0.95 (the house's cut),
  less the cost; a loss in red after a minus. Its warnings after it: no price, or a price at least 10 days old.
- **What one craft makes:** the professions window's `quantityMin`, from the game's tables now (`ns.MADE`, by
  `gen_addon_data.py`: SpellEffect 24's points less half its variance, 100 recipes over one: Crafted Light Shot 200,
  Seasoned Wolf Kabob 3 on this build, Coarse Dynamite's 2 ± 1 at least 1).
- **Auctionator's words and options:** its `AUCTIONATOR_L_` strings, so the page says what its frame says in each
  language; nothing when its crafting lines are off (« crafting_info_show », and each line its own option), nor without
  it.
- **Drawn again** when Auctionator says its prices changed (`RegisterForDBUpdate`, once at login), with a recipe shown.
- **Left:** an enchantment's « Gains », which Auctionator works out from a scroll its table maps the enchantment to,
  plus a vellum; the page shows its « Coût » alone. Auctionator's « Rechercher » button, at the house, isn't copied.
- Held: a smoke block (both lines and their place, the lower price, the cut, a craft of three, both warnings, a loss,
  the redraw after a scan, each option off, no Auctionator) and eight breaks, all caught.
- **When Auctionator changes** (Ikar, the same day: "do you have integration check ? gracefull failure if it break ?
  robustness ? Ease of maintainance ?"). Its README (`Source/API/v1/README.md`) documents `GetAuctionPriceByItemID`
  alone; the vendor price, the age and the call back are in the same API, undocumented; its options and words aren't an
  API. Everything the page reads of it is one list, `Detail.AUCTIONATOR`, that three checks share:
  - **On the page:** a function missing, failing, or answering anything but a number or nil: no line rather than a sum
    short of a price; its ages missing: the gains without its age warning, the missing price's still; a word missing:
    that line alone goes. Every call through `pcall`, nothing in the error log.
  - **In game:** at login, each function, option and word there, each price function asked Linen Cloth's price
    (`Detail.CheckAuctionator`). Something wrong is said in chat by a sentence of its own, naming Auctionator, what
    changed and « Signaler un bug », once for a version of each (kept with the debug data); the bug report has a
    section « auctionator » with its version and what is missing. Not installed: nothing looked at, « not loaded » in
    the report. It was among the API check's assumptions at first: their sentence says « le jeu ne répond pas tout à
    fait comme l'add-on le prévoit », the game's fault for another addon's change (the release review of 2026-12-02;
    Ikar: "Fix the 2"). KaLi Quest says Questie's the same way.
  - **Offline, for maintenance:** `--only static --at auctionator` reads the installed Auctionator's files (version
    358 today, 23 things): each rule copied from it, as its code says it (the cut, the lower price, Forever's gains,
    the count, both warnings, its option), and each function, option and word of the list. After an Auctionator update,
    a changed one fails there by name: read its code again, change `Detail.CraftPrices`, then the rule's line. Tried
    once on a copy of its files with the cut, a function and a word changed: each named.
  - Held: the smoke (a reagent's price failing, a price that isn't a number, its ages gone, a word gone, its check
    naming each; its sentence said once, never the game's, the bug report's section; nothing looked at without it)
    and eleven more breaks, all caught.

**What a craft takes, from the game, 2026-12-15.** Blizzard cut many crafting costs in December: the data, of build
71139, had 221 recipes' reagents wrong, and with them « Coût » and « Gains ». Ikar, after KaLi HUD 0.9.10: "you said
there was updates for kali receipe ?". The tables of build 71427 correct 195 of them; the other 26 (flasks, Major Mana
Potion...) Blizzard corrected live, in the client's hotfixes alone, which no table holds.
- **The data** made again from 71427: 195 recipes corrected, six new (1277779 to 1277784, one a profession, their
  recipe items 266132 to 266137).
- **The game first:** the page's amounts, its « Coût » and « Gains » and the filter on what can be made read
  `C_TradeSkillUI.GetRecipeSchematic` (`Game.World:Reagents`, `M:Reagents`), asked for a recipe shown or filtered
  alone and kept for the session; the data's where the game gives nothing, says a reagent by half, or requires
  something else than plain items. The search and « Utilisé dans » stay on the data: a call for each recipe otherwise.
- **The API check** no longer says a corrected amount is a fault: it counts them, and says reagents it can't read.
- Held: a model test, a smoke block's checks, ten breaks « corrections: ».
- **In play, 2026-12-16** (the probe, at login): the game answered for all 1,289 recipes noted, learned or not, and said
  54 otherwise than the data: 24 of the 26 corrected live, each at the corrected amounts (the two others weren't noted),
  and 30 tailoring recipes that the build no longer asks an essence for (11082, 11175). The table keeps the essence with
  a count of 0, and the data listed it, so « Utilisé dans » named them on it. Left out since, never published: the data
  is the game's but for the 26.
- **Build 71542, 2026-12-20** (Ikar: "Check the latest game update, anything we need to update on our side in any of
  the 3 addons ?"): its tables hold the 26, each record as the servers had sent it, so the data made again from it is
  the game's for all 221. It also moves one Leatherworking recipe (23703) to another category.

**The review of 2026-12-21.** Ikar: "Do a full review of all 3 addons, how robust they are ? Bugged ? Stable ?", then
"fix all". Three things were mended in KaLi Recipe.
- **A character forgotten.** A deleted character's known recipes and bags stayed on the others' lists, with nothing to
  take them off. The options' « Personnage supprimé » lists the other characters in a menu at the pointer, each asked
  first (`UI/Options.lua`). What it knows, holds and visited goes (`Model:ForgetChar`), with its time in
  `forgottenChars` so that no character's copy of the notebook brings it back ([saved-data.md](saved-data.md), rule
  6). Logging in again, it is noted anew. Never the character playing.
- **Memory kept for the session.** The scanner's deferred readers were kept by their function, and two callers gave
  one made anew at each event: 230 bytes more at each skill point gained or spell learned (`Core/Scan.lua`). They are
  kept by their key; the `lean` part holds it.
- **Damaged debug records.** A `KaLiRecipeDevDB` holding anything but a table stopped every event before its handlers
  ran, the one that loads the notebook too. One is made anew, and the recorder writes over what it can't use
  (`shared/addon/Core.lua` and `Debug.lua`, the three addons').
- Held: the saved data's and the model's tests, a smoke block, three checks of `lean`, the breaks « review 12-21 »
  and « lean ».
- In play, 2026-12-21 (Ikar: "done"): `/kr test` passes, 81 of 81 on build 71542; the API check's 290 with none
  failing; no error kept. The probe at login: the game answered for all 1,289 recipes noted, none otherwise than the
  data. Forgetting a character wasn't tried.

**Baganator's count, 2026-12-21.** Ikar: "kali receipe bug, alt icon conflict with numbers", and, asked where: the
friend icon in the place of the item count, in Baganator's bags. Baganator shows one widget per corner of a slot, the
first of the corner's list with something to show (its `ItemViewCommon/ItemButton.lua`, version 877), and a slot's count
is one of them, « quantity ». The addon's two widgets go in at the head of their corners: the state's top left, the
friend icon's bottom right, ahead of the count. No recipe stacks (the game's item table: a stack of 1 and a vendor's
count of 1 for each), so the icon and a number never met in the game's own bags. But Baganator's category view groups
identical items under one count (« Group identical items », its default, and Ikar's setting): two of a recipe another
character holds too showed the friend icon and no number.
- **With a count, the number keeps its corner.** The friend icon's widget shows nothing then, whatever the corners'
  order, and a second one, `kalirecipe_alt_counted`, shows it at the slot's bottom left (`UI/Markers.lua`), as long as
  the first is among the player's corners. Each gives way to a count in its own corner, wherever the player has put
  either (`Baganator.API.GetCurrentCornerForWidget`). Until 2026-12-28 the state's widget drew it, over a count moved
  to that corner, and in the place of Baganator's own mark.
- Held: a fake of Baganator's corners, which the tests never had (`recipe/tools/lua/fakewow_recipe.lua`), a smoke
  block, the breaks « Baganator ».
- Of the same family, read in the code and left as they are (Ikar was asked about each and named the count alone):
  - the state's widget goes in ahead of Baganator's item level, top left: on crafted gear the profession's icon shows
    and the level doesn't. The corners' order is the player's, in Baganator's settings;
  - at a vendor, the state's mark is drawn where the game writes a limited stock, « (1) », top left. Not seen in game;
  - in the game's own slots the friend icon is where a count would be written, and no recipe has one.
- Not seen in game yet.

**A hidden id, 2026-12-28.** The one error in Ikar's records since 0.9.6 (2026-12-24 09:42:12, in a fight): a hovered
spell's tooltip whose id the game hid, looked up in `ns.RECIPES`: "attempted to index a table that cannot be indexed
with secret keys". `type()` says « number » of a hidden number, so the check before it let it by. An item's id
(`UI/Tooltips.lua`) and a trainer's service's (`Core/Scan.lua`) had the same; the three go through `ns.Plain`, and the
tooltip gets no line then. Held: a smoke block, where `type()` and the tables answer as the game's do, and three breaks.
