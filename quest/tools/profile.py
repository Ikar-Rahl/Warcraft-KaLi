"""KaLi Quest's profile, offline, in the fake game (Ikar 2026-11-27: "Take a look now more in depth for the 2 other
add-ons"): what each of its files keeps in memory once loaded, then each piece of its life (quest/tools/lua/
profile.lua: login, the log's events, an objective's progress, a second passing, a row hovered, a group closed and
opened, a fight, the wheel, each event it listens to), what each allocates, line by line, the collector stopped. The
family's profile (tools/kali/profile.py) says its options and what the fake game's figures mean:

    python -I quest/tools/profile.py                  each piece's whole and its 12 lines that allocate the most
    python -I quest/tools/profile.py --piece second   the pieces whose name holds the word, every line that allocates
    python -I quest/tools/profile.py --last ...       the last run's figures again, nothing run
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import run_tests as rt  # noqa: E402
from kali import checks, profile  # noqa: E402

LAST = HERE.parent.parent / "tools" / ".cache" / "profile-quest.json"


def make():
    """The fake game, the addon loaded file by file, and every piece of profile.lua run."""
    lua = checks.lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(checks.FAKE.read_text(encoding="utf-8"))
    checks.fake_from_build(lua)
    loader = lua.execute(checks.LOADER)
    allowed = lua.table_from({name: True for name in checks.ALLOWED_GLOBALS})

    def load_file(path, ns):
        loader(checks.rel(path), path.read_text(encoding="utf-8"), rt.ADDON, ns, allowed)

    return profile.run(lua, rt.ADDON, load_file, HERE / "lua" / "profile.lua")


if __name__ == "__main__":
    profile.main(rt.ADDON, make, LAST)
