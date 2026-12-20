"""What the addons are made of, against the game on this machine: what is behind it.

KaLi HUD 0.9.10 went out with the tables of a build already replaced, and nobody said so (MISTAKES.md, 2026-12-15). So
the whole suite says it each time (tools/run_tests.py), and a release isn't prepared until it is known
(tools/release.py --dry-run). Nothing of it is a fault of the code: a patch comes on its own day.

- The game's own build (its .build.info) against the one every table is made from (kali/art.py's BUILD), and against
  the one each addon's Data file names in its head: a generator that wasn't run again shows there.
- The corrections the servers sent since those KaLi HUD's attributes were made with (hud/tools/hotfixes.json): the client
  keeps them (Cache/ADB), each with the number of its push.
- The copy of Blizzard's interface the static checks read (reference/wow-ui-source) against the game's build.

Run with: python -I tools/kali/fresh.py
"""
import contextlib
import csv
import io
import re
import sys
from pathlib import Path

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from kali import hotfix  # noqa: E402
from kali.art import BUILD  # noqa: E402
from kali.paths import GAME, HUD, REFERENCE, ROOT  # noqa: E402
from kali.shared import ADDONS  # noqa: E402

NAMED = re.compile(r"\b\d+\.\d+\.\d+\.\d{5,}\b")
# The Data files that no build of the game makes, by what does.
NO_BUILD = {"Needs.lua": "the addon's own code", "Presets.lua": "written by hand", "Cartouches.lua": "Ikar's art",
            "Look.lua": "Ikar's art", "MinimapRings.lua": "Ikar's art",
            "BaseStats.lua": "the original game's table, and what was read of characters in play"}
HOTFIXES = HUD / "tools/hotfixes.json"


def game_build():
    """The build of the game on this machine, « 1.60.1.71427 »; None without it."""
    path = GAME.parent / ".build.info"
    if not path.is_file():
        return None
    rows = list(csv.reader(path.read_text(encoding="utf-8").splitlines(), delimiter="|"))
    names = [name.partition("!")[0] for name in rows[0]]
    for row in rows[1:]:
        found = dict(zip(names, row))
        if found.get("Product") == "wowf":
            return found.get("Version")
    return None


def tables():
    """Each addon's Data files that a build of the game makes: (the addon's key, its path, the build its head names)."""
    for key, (folder, addon) in ADDONS.items():
        for path in sorted((folder / addon / "Data").glob("*.lua")):
            if path.name not in NO_BUILD:
                with open(path, encoding="utf-8") as f:
                    named = NAMED.search(f.read(3000))
                yield key, path, named and named[0]


def corrected():
    """What the servers have corrected since the attributes' tables were made, by the client's own cache: { table: how many
    records }, of what is read of them. A table of texts is in the client's language, and can't be read against the
    English one: its records pushed since are counted whole."""
    kept, folder = hotfix.load(HOTFIXES), REFERENCE / "db2" / BUILD
    since, newest = {}, None
    for path in sorted((GAME / "Cache/ADB").glob("*/DBCache.bin"), key=lambda p: p.stat().st_mtime):
        build, found = hotfix.read(path)
        if build == kept.get("build"):
            newest = path
            since = {table: {str(r) for r, (push, _, _) in found.get(hotfix.table_hash(table), {}).items()
                             if push > kept["push"]} for table in kept["reads"]}
    plain = {}
    for table in since:
        path = folder / f"{table}.csv"
        if since[table] and path.exists():
            with open(path, encoding="utf-8", newline="") as f:
                if not any(name.endswith("_lang") for name in next(csv.reader(f))):
                    plain[table] = kept["reads"][table]
    if plain:
        with contextlib.redirect_stdout(io.StringIO()):
            now = hotfix.changes(newest, folder, plain)["tables"]
        for table in plain:
            new, old = (tables.get(table, {"set": {}, "gone": []}) for tables in (now, kept["tables"]))
            since[table] = {r for r in {*new["set"], *old["set"]} if new["set"].get(r) != old["set"].get(r)}
            since[table] |= {str(r) for r in {*new["gone"]} ^ {*old["gone"]}}
    return {table: len(records) for table, records in since.items() if records}


def behind():
    """What is behind the game, each with the addon it is of (None: all of them): [(key, text)]; none without the
    game."""
    installed = game_build()
    if not installed:
        return []
    found = []
    if installed != BUILD:
        found.append((None, f"the game is at {installed}, every table is made from {BUILD} (tools/kali/art.py's BUILD)"))
    for key, path, build in tables():
        name = path.relative_to(ROOT).as_posix()
        if not build:
            found.append((key, f"{name} names no build in its head: its generator writes it, or fresh.py's NO_BUILD says "
                               "what makes it"))
        elif build != BUILD:
            found.append((key, f"{name} is of {build}, not {BUILD}: run its generator, named in its head"))
    differ = corrected()
    if differ:
        found.append(("hud", "the servers have since corrected what the attributes are made of ("
                      + ", ".join(f"{table} {n}" for table, n in differ.items())
                      + "): python -I hud/tools/make_effects.py --hotfixes"))
    source = REFERENCE / "wow-ui-source/version.txt"
    copied = source.read_text(encoding="utf-8").strip() if source.is_file() else None
    if copied and copied != installed:
        found.append((None, f"the copy of Blizzard's interface the checks read is of {copied}, the game at {installed}: "
                            f"git -C {source.parent} pull, once its author has the new one"))
    return found


def report():
    """What tools/run_tests.py prints of it, in lines."""
    installed = game_build()
    if not installed:
        return [f"the game isn't on this machine ({GAME}): nothing held against it"]
    found = behind()
    return [text for _, text in found] or [f"nothing behind the game's build, {installed}, nor its corrections"]


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    print("\n".join(report()))
