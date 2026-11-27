"""KaLi HUD's profile, offline, in the fake game (Ikar 2026-11-26: "Let's work a bit on optimization. You will need
instrumentation"; 2026-11-27: "Do a full in depth analysis. Piece by piece ... Ideally, every allocation should be
marked, known"): what each of its files keeps in memory once loaded, then each piece of its life (hud/tools/lua/
profile.lua: login, a second passing, each event it listens to, the bar's tooltips, the folders, a fight, the menu,
the attributes), what each allocates, line by line, the collector stopped: the line's text, its KB, how many times it
ran. The family's profile (tools/kali/profile.py) says its options and what the fake game's figures mean:

    python -I hud/tools/profile.py                  each piece's whole and its 12 lines that allocate the most
    python -I hud/tools/profile.py --piece second   the pieces whose name holds the word, every line that allocates
    python -I hud/tools/profile.py --last ...       the last run's figures again, nothing run (tools/.cache/profile.json)
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import run_tests as rt  # noqa: E402
from kali import profile  # noqa: E402

ADDON = "KaLiHUD"
# (each run's figures, kept to be read again with --last: a run takes over a minute)
LAST = HERE.parent.parent / "tools" / ".cache" / "profile.json"


def make():
    """The fake game, the HUD's part of it, the addon loaded file by file, and every piece of profile.lua run."""
    lua = rt.lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(rt.checks.FAKE.read_text(encoding="utf-8"))
    rt.checks.fake_from_build(lua)
    lua.execute((rt.HUD_LUA / "fakewow_hud.lua").read_text(encoding="utf-8"))
    rt.icons_from_build(lua)
    loader = lua.execute(rt.checks.LOADER)
    allowed = lua.table_from({name: True for name in rt.ALLOWED_GLOBALS})

    def load_file(path, ns):
        loader(rt.rel(path), path.read_text(encoding="utf-8"), ADDON, ns, allowed)

    return profile.run(lua, ADDON, load_file, rt.HUD_LUA / "profile.lua", rt.PRELUDE)


if __name__ == "__main__":
    profile.main(ADDON, make, LAST)
