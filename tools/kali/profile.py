"""The family's profile, offline, in the fake game (Ikar 2026-11-26: "You will need instrumentation"; 2026-11-27: "Do a
full in depth analysis. Piece by piece ... Ideally, every allocation should be marked, known"; "Take a look now more in
depth for the 2 other add-ons"): what each of an addon's files keeps in memory once loaded, then each piece of its
life, played by its own <addon>/tools/lua/profile.lua, what each allocates, line by line, the collector stopped
(F.Trace, tools/lua/fakewow.lua's): the line's text, its KB, how many times it ran. Each addon's tools/profile.py says
how its game is made:

    python -I <addon>/tools/profile.py                  each piece's whole and its 12 lines that allocate the most
    python -I <addon>/tools/profile.py --top 40         more lines a piece
    python -I <addon>/tools/profile.py --piece second   the pieces whose name holds the word, every line that allocates
    python -I <addon>/tools/profile.py --min 1          the lines of 1 KB and more alone (default 0.05)
    python -I <addon>/tools/profile.py --last ...       the last run's figures again, nothing run (tools/.cache/)

The fake game is not the game: its global lookups go through an environment's metatable, its frames are tables, its
timers run as fast as they can, its game functions are Lua (what they allocate is charged to the addon's line that
called them, as the game's C allocates for it). What it says is where the addon allocates, line by line, and how much
against itself before and after a change; the game's own figures are the Performance item's, in game.
"""
import json
import sys
import time

from kali import checks

COUNT = 'function() collectgarbage("collect"); collectgarbage("collect"); return collectgarbage("count") end'


def option(name, default):
    if name in sys.argv:
        return type(default)(sys.argv[sys.argv.index(name) + 1])
    return default


def run(lua, addon, load_file, pieces, prelude=None):
    """The addon's files loaded one by one in `lua` (load_file(path, ns): the runner's way with a file, Lua or XML),
    what each kept, then its pieces (pieces: its profile.lua, after prelude, Lua run first when given): the lines they
    print (PROFILE_OUT) and each piece's figures (PROFILE_RESULTS: { name, total, attributed, lines })."""
    count = lua.eval(COUNT)
    ns = lua.table()
    by_file, before = [], count()
    started = time.perf_counter()
    for path in checks.toc_files(addon):
        load_file(path, ns)
        now = count()
        by_file.append((now - before, checks.rel(path)))
        before = now
    loaded = time.perf_counter() - started
    if prelude:
        lua.execute(prelude)
    lua.execute(pieces.read_text(encoding="utf-8"))
    g = lua.globals()
    return {"loaded": loaded, "files": by_file, "out": list(g.PROFILE_OUT.values()),
            "pieces": [{"name": p.name, "total": p.total, "attributed": p.attributed,
                        "lines": [{"key": e.key, "kb": e.kb, "runs": int(e.runs)} for e in p.lines.values()]}
                       for p in g.PROFILE_RESULTS.values()]}


def source(folder, key, cache={}):
    """The text of the line a key names ("UI/Rows.lua:544"), in the addon's folder."""
    path, _, line = key.rpartition(":")
    if (folder, path) not in cache:
        file = folder / path
        cache[folder, path] = file.read_text(encoding="utf-8").splitlines() if file.exists() else []
    lines = cache[folder, path]
    n = int(line)
    return lines[n - 1].strip() if 0 < n <= len(lines) else ""


def main(addon, make, last):
    """The profile's figures, made (make(): run()'s result) or, with --last, read again from where the last run kept
    them (last), then printed as the options ask."""
    top, word, least = option("--top", 12), option("--piece", ""), option("--min", 0.05)
    if "--last" in sys.argv:
        result = json.loads(last.read_text(encoding="utf-8"))
    else:
        result = make()
        last.parent.mkdir(parents=True, exist_ok=True)
        last.write_text(json.dumps(result), encoding="utf-8")
    folder = checks.ADDONS / addon
    if not word:
        print(f"== Memory kept by each file once loaded, KB (load {result['loaded'] * 1000:.0f} ms)")
        by_file = result["files"]
        for kb, path in sorted(by_file, reverse=True)[:15]:
            print(f"  {kb:9.1f}  {path}")
        print(f"  {sum(kb for kb, _ in by_file):9.1f}  all {len(by_file)} files")
        for line in result["out"]:
            print(line)
    for piece in result["pieces"]:
        name = piece["name"]
        if word and word not in name:
            continue
        lines = sorted((e for e in piece["lines"] if e["kb"] >= least), key=lambda e: -e["kb"])
        print(f"\n== {name}: {piece['total']:.1f} KB ({piece['attributed']:.1f} KB on the addon's lines)")
        for e in lines if word else lines[:top]:
            print(f"  {e['kb']:8.2f} KB {e['runs']:6d}x  {e['key']:<42} {source(folder, e['key'])[:90]}")
        if not word and len(lines) > top:
            print(f"  ... {len(lines) - top} lines more (--piece to see them all)")
