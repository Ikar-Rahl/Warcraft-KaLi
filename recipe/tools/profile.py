"""KaLi Recipe's profile, offline, in the fake game (Ikar 2026-11-27: "Take a look now more in depth for the 2 other
add-ons"): what each of its files keeps in memory once loaded, then each piece of its life (recipe/tools/lua/
profile.lua: login, the tooltips, the bags, the log, a vendor, the professions window, each event it listens to), what
each allocates, line by line, the collector stopped. The family's profile (tools/kali/profile.py) says its options and
what the fake game's figures mean:

    python -I recipe/tools/profile.py                  each piece's whole and its 12 lines that allocate the most
    python -I recipe/tools/profile.py --piece tooltip  the pieces whose name holds the word, every line that allocates
    python -I recipe/tools/profile.py --last ...       the last run's figures again, nothing run
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import run_tests as rt  # noqa: E402
from kali import checks, profile  # noqa: E402

LAST = HERE.parent.parent / "tools" / ".cache" / "profile-recipe.json"


def make():
    """The fake game as the runner makes it (its enums, its part of the fake), the addon loaded file by file, its XML
    templates given to the fake, and every piece of profile.lua run."""
    lua, _ = rt.runtime()
    loader = lua.execute(checks.LOADER)
    allowed = lua.table_from({name: True for name in rt.ALLOWED_GLOBALS})
    templates = lua.globals().FakeWoW.xmlTemplates

    def load_file(path, ns):
        if path.suffix.lower() == ".lua":
            loader(checks.rel(path), path.read_text(encoding="utf-8"), rt.ADDON, ns, allowed)
        else:
            for name, t in rt.xml_templates(path).items():
                templates[name] = rt.to_lua(lua, t)

    return profile.run(lua, rt.ADDON, load_file, HERE / "lua" / "profile.lua")


if __name__ == "__main__":
    profile.main(rt.ADDON, make, LAST)
