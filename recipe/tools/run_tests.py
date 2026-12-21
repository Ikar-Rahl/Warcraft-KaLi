"""Run KaLi Recipe's Lua checks outside the game, on Lua 5.1 as the game uses.

The checks of 1, 2, 5, 6, 7, 11 and 13, and the enums' of 9, are the family's (tools/kali/checks.py, first written for
KaLi Quest):
1. Every .lua file under recipe/addon/ compiles.
2. Each addon loads in its TOC's order on the fake WoW API (tools/lua/fakewow.lua, then this addon's
   recipe/tools/lua/fakewow_recipe.lua). A global written that isn't on the allowed list is reported.
3. KaLiRecipe_Tests runs: the same tests as /kr test in game.
4. recipe/tools/lua/smoke.lua starts the addon and its probe as the game would, plays a session and runs
   every slash command of both; then tools/lua/smoke_shared.lua checks the shared code's copy (shared/) the same
   way in every addon.
5. Every C_ function, bare global function and :Method( the addons call exists in this build's API docs or
   Blizzard's own code.
6. KaLiRecipe's folder is a complete package: the TOC's fields, an icon the game can read, every listed file
   present, every file its code names inside the addon (the minimap button's icon) there, no stray file.
7. KaLiRecipe/Data/Needs.lua, what the addon takes from the game for its in-game API check, is the one its code gives
   today. --write-needs writes it.
8. The generated data holds together: its build is the tables', every recipe item teaches a recipe in it, every
   category a recipe names is in it.
9. What the fake would otherwise invent comes from this build: every Enum table the addons name is the API docs' own,
   member for member (the bank's bag numbers were invented once, and wrong), or one Blizzard's own code reads; the
   modified clicks' keys are Forever's defaults (Bindings_Camelot.xml); the addon's XML templates are built as the
   game builds them (mixin, mouse, scripts), so the world map's own checks on a pin run offline; the French game
   strings the fake defines are the client's (BlizzardInterfaceResources' frFR.lua).
10. Each sound the options offer (Core/Sounds.lua) is a kit of this build's SoundKit table, with a file, under the name
   Blizzard's SOUNDKIT gives it or playing the file the addon names; one stopped early stops within its shortest take;
   the bench's list (recipe/bench/js/sounds.js, recipe/tools/bench_sounds.py) is the same.
11. No code of the shipped addon tests a value against itself, the usual test for nan, which the game's Lua doesn't
   honour (ns.Finite does).
12. The sessions after the smoke's start from the files it wrote, as the game reads them (restart_problems).
13. Every call of a game function whose result the API docs say may come as a secret value (a unit's GUID or name
   where identities are restricted) reads it through ns.Plain.
14. Every text of the options window and of the options page fits the room its frame gives it, in each language the
   addon speaks, measured with the game's own font (tools/kali/labels.py).
15. What the addon allocates on its hot paths stays under its budgets (recipe/tools/lua/lean.lua, a game of its own): a
   tooltip, a loot, the log's and the bags' events, made again and again in play.

Run with: python -I recipe/tools/run_tests.py
--addons <dir> runs on a copy, for experiments: recipe/addon is linked into the game.
--only <part>[,<part>] runs parts of it alone, after the compile (tools/kali/checks.py, "The parts of a run"): static
(5 to 11, 13 and 16, --at <check> one of them: api, globals, methods, enums, needs, package, nan, secret, data,
strings, sounds, auctionator), tests (3), smoke (4 with the shared code's, the labels' and the restarts' checks after it; --at <text> the
smoke's one block whose check says that text), shared (the shared code's checks after a login alone), labels (14 after
a login alone), restart (12, after the whole smoke, less than a second), lean (15). tools/breaks.py runs each
deliberate break against the part linked to it, in seconds.
"""
import csv
import json
import re
import sys
import xml.etree.ElementTree as ET
from functools import cache
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from kali import checks, game  # noqa: E402
from kali.paths import GAME, RECIPE, REFERENCE  # noqa: E402

ADDON = "KaLiRecipe"
RECIPE_LUA = RECIPE / "tools/lua"
SMOKE = RECIPE_LUA / "smoke.lua"
LEAN = RECIPE_LUA / "lean.lua"
NEEDS_FILE = "KaLiRecipe/Data/Needs.lua"
ALLOWED_GLOBALS = {
    "KaLiRecipeDev", "KaLiRecipeDB", "KaLiRecipeDevDB", "KaLiRecipeCopyDB", "SLASH_KALIRECIPE1", "SLASH_KALIRECIPE2",
    "KaLiRecipeTests", "KaLiRecipeProbeDB", "SLASH_KRPROBE1", "SLASH_KRPROBE2",
    "KaLiRecipe_OnAddonCompartmentClick", "KaLiRecipe_OnAddonCompartmentEnter", "KaLiRecipe_OnAddonCompartmentLeave",
    "KaLiRecipeMapPinMixin", "KaLiRecipeMinimapButton",
}
# GameTooltip's own methods, which neither the docs nor Blizzard's Lua define but Blizzard's Lua calls (SetItemByID in
# 23 files, SetSpellByID in 33, AddDoubleLine in the achievement UI and others).
checks.configure(ADDONS=RECIPE / "addon", NEEDS_FILE=NEEDS_FILE, ALLOWED_GLOBALS=ALLOWED_GLOBALS,
                 ENGINE_METHODS={"AddDoubleLine", "SetItemByID", "SetSpellByID"})
lupa, ADDONS, rel = checks.lupa, checks.ADDONS, checks.rel
# The dialog whose texts the labels' check measures, and what opens it and the options page after a login alone.
DIALOG = "KaLiRecipeOptions"
OPENS = "KaLiRecipeDev.ns.Options.Open(); FakeWoW.RunTimers()"

FRENCH = REFERENCE / "BlizzardInterfaceResources/Resources/GlobalStrings/frFR.lua"
BENCH_SOUNDS = RECIPE / "bench/js/sounds.js"
UI_NS = "{http://www.blizzard.com/wow/ui/}"


def to_lua(lua, value):
    """A Python value as a Lua one, nested tables included."""
    if isinstance(value, dict):
        t = lua.table()
        for k, v in value.items():
            t[k] = to_lua(lua, v)
        return t
    if isinstance(value, (list, tuple)):
        return to_lua(lua, {i + 1: v for i, v in enumerate(value)})
    return value


# The family's enum check (tools/kali/checks.py); the fake gets the docs' own tables for those the addons name: read
# again at each run's start (main), a break's worker running the code changed each time.
ENUMS = game.documented_enums()
USED_ENUMS = checks.addon_enums(sorted(ADDONS.rglob("*.lua")))


def xml_templates(path):
    """The virtual templates an XML file defines, as the fake builds them: { name: { kind, mixin, mouse, scripts,
    textures } }, textures being { parentKey: atlas } for each texture of its layers with a parentKey, as the game
    makes them."""
    out = {}
    for el in ET.parse(path).getroot():
        if el.get("virtual") == "true" and el.get("name"):
            scripts = {s.tag.replace(UI_NS, ""): s.get("method") or s.get("function") or "(inline)"
                       for s in el.findall(f"{UI_NS}Scripts/*")}
            textures = {t.get("parentKey"): t.get("atlas") or "" for t in el.findall(f"{UI_NS}Layers/{UI_NS}Layer/{UI_NS}Texture")
                        if t.get("parentKey")}
            out[el.get("name")] = {"kind": el.tag.replace(UI_NS, ""), "mixin": el.get("mixin") or "",
                                   "mouse": el.get("enableMouse") == "true", "scripts": scripts, "textures": textures}
    return out


def runtime():
    """The fake API, KaLi Quest's and this addon's, and a loader for an addon's files: Lua files run, XML files give
    their virtual templates to the fake's CreateFrame. The Enum tables the addons name are put in from this build's
    docs before the recipe fake loads."""
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(checks.FAKE.read_text(encoding="utf-8"))
    checks.fake_from_build(lua)
    enum = lua.globals().Enum
    for name in USED_ENUMS:
        if name in ENUMS:
            enum[name] = to_lua(lua, ENUMS[name])
    lua.execute((RECIPE_LUA / "fakewow_recipe.lua").read_text(encoding="utf-8"))
    loader = lua.execute(checks.LOADER)
    allowed = lua.table_from({name: True for name in ALLOWED_GLOBALS})
    templates = lua.globals().FakeWoW.xmlTemplates

    def load_addon(addon, namespace=None):
        ns = namespace if namespace is not None else lua.table()
        for path in checks.toc_files(addon):
            if path.suffix.lower() == ".lua":
                loader(rel(path), path.read_text(encoding="utf-8"), addon, ns, allowed)
            elif path.suffix.lower() == ".xml":
                for name, t in xml_templates(path).items():
                    templates[name] = to_lua(lua, t)
        return ns

    return lua, load_addon


@cache
def french_strings():
    """The French client's global strings: { name: text }."""
    out = {}
    for name, text in re.findall(r'^(\w+) = "((?:[^"\\]|\\.)*)";$', FRENCH.read_text(encoding="utf-8"), re.M):
        out[name] = text.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
    return out


def string_problems(lua, read_by_addon):
    """The fake's French game strings, those it defines and those the addon reads, against the client's."""
    french = french_strings()
    defined = set(re.findall(r'^([A-Z][A-Z0-9_]+) = "', (RECIPE_LUA / "fakewow_recipe.lua").read_text(encoding="utf-8"), re.M))
    problems = []
    for name in sorted(defined | set(read_by_addon)):
        fake = lua.globals()[name]
        if name not in french:
            if name in defined:
                problems.append(f"strings: the fake's {name} isn't a French client string")
        elif isinstance(fake, str) and fake != french[name]:
            problems.append(f"strings: the fake's {name} is {fake!r}, the client's {french[name]!r}")
    return problems, len(defined | set(read_by_addon))


@cache
def sound_tables():
    """This build's sounds: SOUNDKIT's names, each kit's volume, each kit's files."""
    names = {k: int(v) for k, v in re.findall(r"^\s*([A-Z0-9_]+)\s*=\s*(\d+)", game.SOUNDKITS.read_text(encoding="utf-8"), re.M)}
    with open(game.tables() / "SoundKit.csv", encoding="utf-8", newline="") as f:
        kits = {int(r["ID"]): float(r["VolumeFloat"]) for r in csv.DictReader(f)}
    files = {}
    with open(game.tables() / "SoundKitEntry.csv", encoding="utf-8", newline="") as f:
        for r in csv.DictReader(f):
            files.setdefault(int(r["SoundKitID"]), set()).add(int(r["FileDataID"]))
    return names, kits, files


def sound_problems(lua):
    """Core/Sounds.lua's choices against this build's sound tables, and the bench's copy."""
    names, kits, files = sound_tables()
    own = lua.eval("KaLiRecipeDev.ns.Sounds.KIT_VOLUME")
    choices = lua.eval("KaLiRecipeDev.ns.Sounds.CHOICES")
    problems, listed = [], {}
    for kind in ("recipe", "place"):
        keys = set()
        for c in choices[kind].values():
            key, kit, check, stop = c[1], c[2], c[3], c[4]
            listed.setdefault(kind, []).append([key, kit, stop])
            if key in keys:
                problems.append(f"sounds: {kind} {key} twice")
            keys.add(key)
            if isinstance(check, str):
                if names.get(check) != kit:
                    problems.append(f"sounds: {key}: SOUNDKIT.{check} is {names.get(check)}, the addon plays {kit}")
            elif check not in files.get(kit, ()):
                problems.append(f"sounds: {key}: kit {kit} doesn't play file {check}")
            if kit not in kits:
                problems.append(f"sounds: {key}: kit {kit} isn't in this build's SoundKit table")
            elif kit not in files:
                problems.append(f"sounds: {key}: kit {kit} has no file in this build")
            # « Volume des sons » asks a share of the kit's own volume: a wrong one and 95 % may be louder than 100 %.
            if kit in kits and (own[kit] is None or abs(own[kit] - kits[kit]) > 1e-6):
                problems.append(f"sounds: {key}: Sounds.KIT_VOLUME[{kit}] is {own[kit]}, the SoundKit table's {kits[kit]}")
            if stop is not None and not 0 < stop < 2:
                problems.append(f"sounds: {key}: stopped after {stop} s, not within the quill's shortest take (2.2 s)")
    if not BENCH_SOUNDS.exists():
        problems.append("sounds: no bench/js/sounds.js: run python -I recipe/tools/bench_sounds.py")
    else:
        bench = json.loads(BENCH_SOUNDS.read_text(encoding="utf-8").split("=", 1)[1].strip().rstrip(";"))
        if {k: [[c["key"], c["kit"], c.get("stop")] for c in v] for k, v in bench["kinds"].items()} != listed:
            problems.append("sounds: bench/js/sounds.js isn't the addon's list: run python -I recipe/tools/bench_sounds.py")
    return problems, sum(len(v) for v in listed.values())


def data_problems():
    """Data/Recipes.lua: made from the tables on disk, and whole."""
    text = (ADDONS / "KaLiRecipe/Data/Recipes.lua").read_text(encoding="utf-8")
    problems = []
    build = re.search(r'ns\.DATA_BUILD = "([^"]+)"', text)
    newest = game.tables().name
    if not build or build.group(1) != newest:
        problems.append(f"data: Data/Recipes.lua is from {build and build.group(1)}, the tables are {newest}: run gen_addon_data.py")
    recipes_part, rest = text.split("ns.RECIPE_ITEMS", 1)
    items_part, cats_part = rest.split("ns.CATEGORIES", 1)
    recipes = {int(a): [int(x) for x in b.split(",")] for a, b in re.findall(r"^\s+\[(\d+)\] = \{ ([\d, ]+) \},$", recipes_part, re.M)}
    items = {int(a): int(b) for a, b in re.findall(r"^\s+\[(\d+)\] = (\d+),$", items_part, re.M)}
    cats = {int(a) for a in re.findall(r"^\s+\[(\d+)\] = \{", cats_part.split("ns.CATEGORY_NAMES")[0], re.M)}
    problems += [f"data: recipe item {i} teaches {s}, not in RECIPES" for i, s in items.items() if s not in recipes]
    problems += [f"data: recipe {s} names category {r[4]}, not in CATEGORIES" for s, r in recipes.items() if r[4] and r[4] not in cats]
    problems += [f"data: recipe {s} has an odd reagent list" for s, r in recipes.items() if (len(r) - 6) % 2]
    problems += [f"data: recipe {s} takes none of a reagent it lists" for s, r in recipes.items() if 0 in r[7::2]]
    return problems, len(recipes), len(items)


SAID_RESTORED = """(function()
    local head = KaLiRecipeDev.ns.L.DB_RESTORED:match("^[^%%]*")
    for _, line in ipairs(FakeWoW.printed) do
        if line:find(head, 1, true) then
            return true
        end
    end
    return false
end)()"""


def restart_problems(lua, load_addon):
    """The sessions after the smoke's, each in a new Lua state as each login is, from the files it wrote at logout,
    written and read back as the game does (KaLiRecipe_Tests' Saved): the client sets the saved variables after the
    addon's files run, then fires ADDON_LOADED.
    1. Both files: the notebook opens as it was saved: nothing repaired, set aside or taken from the copy.
    2. The account's file gone: the character's copy brings the notebook back and says so once; written at logout,
       the notebook opens again from its own file with nothing more to take.
    3. A copy from a newer version: the notebook opens from the account's file, and the copy isn't written over.
    4. An account file from a newer version: refused, both files left as they are, the API check still made at login."""
    if not lua.globals().KaLiRecipeTests:
        load_addon("KaLiRecipe_Tests")
    g = lua.globals()
    saved = lua.eval("KaLiRecipeTests.Saved")
    if not g.KaLiRecipeCopyDB:
        return ["restart: the smoke session wrote no character copy"], 0
    account = saved("KaLiRecipeDB", g.KaLiRecipeDB)
    copy = saved("KaLiRecipeCopyDB", g.KaLiRecipeCopyDB)
    sightings = saved("sightings", g.KaLiRecipeDB.sightings)
    options = saved("options", g.KaLiRecipeDB.options)
    problems, sessions = [], []

    def start(texts, before=""):
        sessions.append(before)
        lua2, load2 = runtime()
        load2("KaLiRecipe")
        load2("KaLiRecipe_Tests")
        for text in texts:
            lua2.execute(text)
        lua2.execute(before)
        lua2.execute('FakeWoW.Fire("ADDON_LOADED", "KaLiRecipe")')
        return lua2, lua2.eval("KaLiRecipeDev.ns.dbInfo"), lua2.eval("KaLiRecipeTests.Saved")

    def login(lua2, what):
        lua2.execute('FakeWoW.Fire("PLAYER_LOGIN"); FakeWoW.RunTimers()')
        error = lua2.eval("next(KaLiRecipeDevDB.errors or {})")
        if error:
            problems.append(f"restart, {what}: error at login: {error}")

    def logout(lua2, sv):
        lua2.execute('FakeWoW.Fire("PLAYER_LOGOUT")')
        g2 = lua2.globals()
        return sv("KaLiRecipeDB", g2.KaLiRecipeDB), sv("KaLiRecipeCopyDB", g2.KaLiRecipeCopyDB)

    def diff(lua2, text, name):
        expected = lua2.eval("KaLiRecipeTests.ReadSaved")(text)[name]
        return lua2.eval("KaLiRecipeTests.Diff")(expected, lua2.globals()[name], name)

    s, info, sv = start([account, copy])
    if not info:
        problems.append(f"restart, both files: refused: {s.eval('KaLiRecipeDev.ns.disabled')}")
    else:
        if sv("KaLiRecipeDB", s.globals().KaLiRecipeDB) != account:
            problems.append(f"restart, both files: not the notebook saved: {diff(s, account, 'KaLiRecipeDB')}")
        if (info.fixed, info.setAside, info.recovered) != (0, 0, 0) or info.restored or info.copyRefused:
            problems.append(f"restart, both files: repaired {info.fixed}, set aside {info.setAside}, from the copy "
                            f"{info.recovered}, restored {info.restored is not None}, copy refused {info.copyRefused}")
        login(s, "both files")

    s, info, sv = start([copy])
    if not (info and info.restored):
        problems.append("restart, no account file: the copy didn't bring the notebook back")
    else:
        if sv("sightings", s.globals().KaLiRecipeDB.sightings) != sightings:
            problems.append("restart, no account file: the sightings brought back aren't the ones saved")
        if sv("options", s.globals().KaLiRecipeDB.options) != options:
            problems.append("restart, no account file: the options brought back aren't the ones saved")
        login(s, "no account file")
        if not s.eval(SAID_RESTORED):
            problems.append("restart, no account file: nothing said in chat")
        restored, recopied = logout(s, sv)
        s, info, sv = start([restored, recopied])
        if not info or (info.fixed, info.setAside, info.recovered) != (0, 0, 0) or info.restored:
            problems.append("restart, after a restore: the notebook's own file doesn't open as it was saved")

    s, info, sv = start([account, copy], "KaLiRecipeCopyDB.data.version = 99")
    if not (info and info.copyRefused):
        problems.append("restart, a newer copy: not refused")
    else:
        login(s, "a newer copy")
        _, kept = logout(s, sv)
        if "[\"version\"] = 99" not in kept or sv("sightings", s.globals().KaLiRecipeCopyDB.data.sightings) != sightings:
            problems.append("restart, a newer copy: written over")

    # An account file from a newer version: refused, and both files are left as they are; the API check still runs at
    # login, as KaLi Quest's does.
    s, info, sv = start([account, copy], "KaLiRecipeDB.version = 99")
    if info or not s.eval("KaLiRecipeDev.ns.disabled"):
        problems.append("restart, a newer account file: not refused")
    else:
        login(s, "a newer account file")
        if not s.eval("type(KaLiRecipeDevDB.apiChecks) == 'table' and #KaLiRecipeDevDB.apiChecks > 0"):
            problems.append("restart, a newer account file: no API check at login")
        kept_account, kept_copy = logout(s, sv)
        if "[\"version\"] = 99" not in kept_account or sv("sightings", s.globals().KaLiRecipeDB.sightings) != sightings:
            problems.append("restart, a newer account file: written over")
        if kept_copy != copy:
            problems.append("restart, a newer account file: the character's copy written over")
    return problems, len(sessions)


PARTS = ("static", "tests", "smoke", "shared", "labels", "restart", "lean")


# 16. What UI/Detail.lua copies of Auctionator for the recipe's « Coût » and « Gains », against the installed
# Auctionator's own files (Ikar 2026-12-02: "Ease of maintainance ?"): each rule as its code says it, and every function,
# option and word the page reads of it (ns.Detail.AUCTIONATOR). After an Auctionator update, what it changed fails here,
# named: read its code again, change Detail.CraftPrices to match, then the line below. Not installed: nothing compared.
AUCTIONATOR_RULES = [
    ("Source/Constants/Main.lua", "AfterAHCut = 0.95,", "the house's cut (AFTER_CUT)"),
    ("Source_Mainline/CraftingInfo/Main.lua", "local unitPrice = vendorPrice or auctionPrice",
     "a reagent at its vendor price, else its auction price"),
    ("Source_Mainline/CraftingInfo/Main.lua",
     "if Auctionator.Constants.IsForever and vendorPrice and auctionPrice and vendorPrice > auctionPrice then",
     "on Forever, the auction price when lower"),
    ("Source_Mainline/CraftingInfo/Professions.lua", "return currentAH * count * Auctionator.Constants.AfterAHCut - toCraft",
     "Forever's gains: the auction price times the count, less the cut, less the cost"),
    ("Source_Mainline/CraftingInfo/Professions.lua", "local count = schematicForm.recipeSchematic.quantityMin",
     "the count, what one craft makes at least (ns.MADE)"),
    ("Source/CraftingInfo/Main.lua", "elseif age == nil then", "the warning for no price"),
    ("Source/CraftingInfo/Main.lua", "elseif age > 10 then", "the warning for a price 10 days old"),
    ("Source_Mainline/CraftingInfo/Mixins/Professions.lua",
     "Auctionator.Config.Get(Auctionator.Config.Options.CRAFTING_INFO_SHOW)", "its crafting lines shown by its option"),
]


def auctionator_problems(lua, root=None):
    """Returns the problems, the installed version (None: not installed) and how many things were compared."""
    root = root or GAME / "Interface/AddOns/Auctionator"
    if not (root / "Auctionator.toc").exists():
        return [], None, 0

    def text(rel):
        path = root / rel
        return path.read_text(encoding="utf-8", errors="replace") if path.exists() else ""

    version = re.search(r"^## Version: (\S+)", text("Auctionator.toc"), re.M)
    problems = [f"auctionator: {why} changed: {rel} no longer says « {line} »" for rel, line, why in AUCTIONATOR_RULES
                if line not in text(rel)]
    spec = lua.eval("KaLiRecipeDev.ns.Detail.AUCTIONATOR")
    api = "\n".join(path.read_text(encoding="utf-8", errors="replace") for path in root.glob("Source*/API/v1/*.lua"))
    config = text("Source/Config/Main.lua")
    compared = len(AUCTIONATOR_RULES)
    for name in spec["api"].values():
        compared += 1
        if f"function Auctionator.API.v1.{name}(" not in api:
            problems.append(f"auctionator: Auctionator.API.v1.{name}, which the page reads, is gone")
    for key in spec["options"].values():
        compared += 1
        if f"{key} = " not in config:
            problems.append(f"auctionator: its option {key}, which the page follows, is gone")
    for key in spec["words"].values():
        for locale in ("enUS", "frFR"):
            compared += 1
            if f'L["{key}"]' not in text(f"Locales/{locale}.lua"):
                problems.append(f"auctionator: its word {key}, which the page shows, is gone from its {locale}")
    return problems, version and version.group(1), compared


def part_static(sources, at):
    needs_path = ADDONS / NEEDS_FILE
    # What the shipped code takes from the game, its nan and its secret values: Data/ left out, the needs list and
    # Recipes.lua, the tables gen_addon_data.py made from the build's: numbers and names, calling nothing of the game's
    shipped = [p for p in sorted((ADDONS / ADDON).rglob("*.lua")) if p != needs_path and "Data" not in p.parts]
    found = checks.static_checks(ADDON, sources, shipped, needs_path, "recipe/tools/run_tests.py")
    loaded = {}

    def lua():
        if "lua" not in loaded:
            loaded["lua"], load_addon = runtime()
            load_addon(ADDON)
        return loaded["lua"]

    def data():
        problems, n_recipes, n_items = data_problems()
        print(f"data: {n_recipes} recipes, {n_items} recipe items, {len(problems)} problems")
        return problems

    def strings():
        problems, n_strings = string_problems(lua(), found.found()["strings"])
        print(f"strings: {n_strings} French game strings against the client's, {len(problems)} problems")
        return problems

    def sounds():
        problems, n_sounds = sound_problems(lua())
        print(f"sounds: {n_sounds} offered, against this build's tables and the bench's list, {len(problems)} problems")
        return problems

    def auctionator():
        problems, version, compared = auctionator_problems(lua())
        if version is None:
            print("auctionator: not installed in the game, nothing compared")
        else:
            print(f"auctionator: version {version}, {compared} things the page copies or reads of it, {len(problems)} problems")
        return problems

    return checks.run_static(found + [("data", data), ("strings", strings), ("sounds", sounds), ("auctionator", auctionator)],
                             at)


def restarts_of(lua, load_addon):
    restart, sessions = restart_problems(lua, load_addon)
    print(f"restart: {sessions} sessions from the files the smoke wrote, {len(restart)} problems")
    return restart


def part_smoke(at):
    lua, load_addon, problems, blocks = checks.smoke_part(runtime, ADDON, SMOKE, at)
    if blocks is not None:
        return problems
    return problems + checks.after_smoke(lua, ADDON, DIALOG, runtime) + restarts_of(lua, load_addon)


def part_restart():
    """The sessions after the smoke's: the whole smoke first, less than a second here, to write their files."""
    lua, load_addon, problems, _ = checks.smoke_part(runtime, ADDON, SMOKE)
    return problems + restarts_of(lua, load_addon)


def main():
    global USED_ENUMS
    USED_ENUMS = checks.addon_enums(sorted(ADDONS.rglob("*.lua")))
    run = checks.Run(PARTS)
    problems, sources = checks.compile_problems()
    run.problems += problems
    run.part("static", lambda: part_static(sources, run.at))
    run.part("tests", lambda: checks.tests_part(runtime, ADDON))
    run.part("smoke", lambda: part_smoke(run.at))
    # in a whole run, all three after the smoke, on what it left (part_smoke)
    if run.only:
        run.part("shared", lambda: checks.shared_part(runtime, ADDON))
        run.part("labels", lambda: checks.labels_part(runtime, ADDON, DIALOG, OPENS))
        run.part("restart", part_restart)
    run.part("lean", lambda: checks.lean_part(runtime, ADDON, LEAN))
    run.end()


# read_saved.py check imports runtime() from here, to open the player's files with the addon's own code.
if __name__ == "__main__":
    main()
