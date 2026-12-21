"""What the game did in play as one thing alone came or went (a buff, an item, an enchantment, a talent, a form), held
against what KaLi HUD's cards say of it: today's code judged by the game itself. Ikar 2026-12-15: "I want a more solid,
robust base for this addon. With all kind of tests you may figure out, using as much game file as possible to validate."

Three things are read of the live files, which the game writes at a /reload or a logout:
- KaLiHUD_Probe's changes: each single change of what the character holds, all it read before and after. Played again
  here through the addon's own judge (UI/Hub/Infos/Stats/Measure.lua) in the scenario `measured`, in the tests' game.
- The stat cards KaLi HUD kept with something left over (StatCheck.lua), read again from what each one read.
- What KaLi HUD learned by itself in play (KaLiHUDDevDB.measures): what the data had wrong there and then.
And one question is answered, once a change has moved it: do the spells' own words follow the share of their school's
damage (the probe's `schoolWords`)? If so, the six schools' shares, which no figure of the game's gives, have a judge.

Said first: what today's cards don't explain. Nothing is written without --keep, which adds what they do explain to the
tests' own cases, hud/tools/lua/corpus.lua: the scenario `measured` plays them at every run from then on, so that what
was once right stays right. One they don't explain is never added: the fix first. (A case can't be explained and never
will be: its line's reason in the corpus, `unexplained`, by hand.)
Run with: python -I hud/tools/measures.py [--keep]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "hud/tools"))
from kali.paths import GAME, use_pylib  # noqa: E402

use_pylib()
from lupa.lua51 import LuaRuntime  # noqa: E402

import run_tests  # noqa: E402

HEAD = """-- What the game did in play, kept as the tests' cases: KaLi HUD's cards must explain each (the scenario `measured`
-- plays them through the addon's own judge, UI/Hub/Infos/Stats/Measure.lua). Written by hud/tools/measures.py --keep
-- from the live files; but the facts and the reasons, by hand.
-- `states`: what the character was, as Stats.ReadState reads it, by a name; one `like` another holds what differs.
--   `made`: before 2026-12-16 the probe kept the values' changes alone: the state around them is made of what is known
--   of the character then (its gear, its attributes at that level, what the game gives for each of their points).
-- `changes`: one thing come, `before` a state's name, `after` what differs then (`calls` the game's own answers, by
--   the call; false: none any more).
-- `cards`: the stat cards kept in play (StatCheck.lua), each with its value's own figures.
-- `facts`: what was read of a class or a level, with nothing come or gone.
-- `unexplained`, on any of them: by line, why its card can't say what the game did.
"""


def number(v):
    if v == int(v) and abs(v) < 1e15:
        return str(int(v))
    return repr(round(v, 10))


def literal(v):
    """A value as the Lua that makes it: the keys sorted, a list's without them."""
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return number(v)
    if isinstance(v, str):
        text = v.replace("\\", "\\\\").replace('"', '\\"').replace("\r", "\\r").replace("\n", "\\n")
        return f'"{text}"'
    if isinstance(v, (list, tuple)):
        return "{" + ",".join(literal(x) for x in v) + "}"
    if v and all(isinstance(k, int) for k in v) and sorted(v) == list(range(1, len(v) + 1)):
        return literal([v[k] for k in sorted(v)])

    def key(k):
        if isinstance(k, str) and re.fullmatch(r"[A-Za-z_]\w*", k):
            return k
        return f"[{literal(k)}]"
    order = sorted(v, key=lambda k: (isinstance(k, str), k))
    return "{" + ",".join(f"{key(k)}={literal(v[k])}" for k in order if v[k] is not None) + "}"


def plain(t):
    """A Lua table as Python dicts, recursively."""
    return {k: plain(v) for k, v in t.items()} if hasattr(t, "items") else t


def read(path, *names):
    """The globals of a saved file or of the corpus, as data: nothing of the runtime's within its reach."""
    lua = LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    env = lua.execute("""
        return function(text)
            local env = {}
            local chunk = assert(loadstring(text))
            setfenv(chunk, env)
            local given = chunk()
            return given or env
        end
    """)(path.read_text(encoding="utf-8"))
    return [plain(env[name]) if env[name] is not None else {} for name in names]


def name_order(text):
    """"mage 2" before "mage 10"."""
    return [int(p) if p.isdigit() else p for p in re.split(r"(\d+)", str(text))]


def write(corpus, path=run_tests.CORPUS):
    """The corpus as its file has it, one state, one change, one card, one fact a line, in an order of their own."""
    out = [HEAD + "return {", "states = {"]
    out += [f"[{literal(k)}]={literal(v)}," for k, v in sorted(corpus["states"].items(), key=lambda x: name_order(x[0]))]
    for part, order in (("changes", lambda c: (c["kind"], c["id"], c.get("n") or 0, c["level"], str(c["before"]))),
                        ("cards", lambda c: (c["state"], c["stat"]))):
        out += ["},", part + " = {"]
        out += [literal(c) + "," for c in sorted(listed(corpus.get(part)), key=order)]
    out += ["},", "facts = {"]
    out += [f"{k}={literal(v)}," for k, v in sorted((corpus.get("facts") or {}).items())]
    out += ["},", "}"]
    path.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")


def listed(t):
    return list(t.values()) if isinstance(t, dict) else list(t or [])


def over(state, diff):
    """A state with a difference over it, as the scenario `measured` makes it."""
    out = {**state, **{k: v for k, v in diff.items() if k not in ("calls", "like") or v is False}}
    if diff.get("calls"):
        out["calls"] = {**(state.get("calls") or {}), **diff["calls"]}
    return {k: v for k, v in out.items() if v is not False}


def difference(a, b):
    """What `over(a, it)` takes to be `b`."""
    out = {k: False for k in a if k not in b}
    out.update({k: v for k, v in b.items() if k != "calls" and literal(v) != literal(a.get(k))})
    calls = {k: v for k, v in (b.get("calls") or {}).items() if literal(v) != literal((a.get("calls") or {}).get(k))}
    return {**out, **({"calls": calls} if calls else {})}


def whole(states, name):
    state = states[name]
    return over(whole(states, state["like"]), state) if "like" in state else state


def kept_state(states, state):
    """A state's name in the corpus, put there when it isn't: by its class, its level and how many there are; like the
    one it differs the least from where that is shorter than all of it."""
    who = f"{state['class'][2].lower()} {state['level']}"
    best = None
    for name in states:
        diff = difference(whole(states, name), state)
        if not diff:
            return name
        if "like" not in states[name] and (best is None or len(literal(diff)) < len(literal(best[1]))):
            best = name, diff
    number_ = next(n for n in range(1, len(states) + 2) if f"{who} #{n}" not in states)
    name = f"{who} #{number_}"
    short = best and len(literal(best[1])) < len(literal(state)) * 0.6
    states[name] = {"like": best[0], **best[1]} if short else state
    return name


# The cards' old keys, one value for the three kinds of attack.
LINES = {"HITCHANCE": "HIT", "CRITCHANCE": "CRIT", "HASTE": "HASTE"}
KINDS = {"m": "MELEE", "r": "RANGED", "s": "SPELL"}


def live():
    """The live files' changes and cards, as a corpus of their own, and what the addon learned by itself."""
    found = {name: sorted((GAME / "WTF/Account").glob(f"*/SavedVariables/{name}.lua"), key=lambda p: p.stat().st_mtime)
             for name in ("KaLiHUD", "KaLiHUD_Probe")}
    if not found["KaLiHUD"]:
        sys.exit("no KaLiHUD.lua under the game's WTF folder: /reload in game first")
    dev, = read(found["KaLiHUD"][-1], "KaLiHUDDevDB")
    probe = read(found["KaLiHUD_Probe"][-1], "KaLiHUDProbeDB")[0] if found["KaLiHUD_Probe"] else {}
    changes, checks = probe.get("changes") or {}, dev.get("statChecks") or {}
    corpus = {"states": {**(changes.get("states") or {}), **(checks.get("states") or {})},
              "changes": listed(changes.get("list")), "cards": [], "facts": {}}
    for card in listed(checks.get("cards")):
        value, stat = card.get("value") or {}, card["stat"]
        if stat in LINES and value.get("channel"):
            stat = f"{KINDS[value['channel']]}_{LINES[stat]}"
        corpus["cards"].append({"stat": stat, "state": card["state"], "value": value, "last": card.get("last"),
                                "version": card.get("version"), "build": card.get("build"),
                                "left": [g["points"] for g in listed(card.get("gaps"))]})
    return corpus, dev.get("measures") or {}


def bare(states, name):
    """A state's content, whatever it is like, its reasons and how it was made aside: what makes two the same."""
    return literal({k: v for k, v in whole(states, name).items() if k not in ("unexplained", "made")})


def carry(corpus, found):
    """The reasons the corpus has (`unexplained`) on the live files' same cards, changes and states (a state by all it
    holds): known, not said again."""
    reasons = {bare(corpus["states"], name): s["unexplained"]
               for name, s in corpus["states"].items() if s.get("unexplained")}
    for name, state in found["states"].items():
        why = reasons and reasons.get(bare(found["states"], name))
        if why:
            state["unexplained"] = why
    for change in found["changes"]:
        for c in corpus["changes"]:
            if c.get("unexplained") and same(c, change):
                change["unexplained"] = c["unexplained"]
    for card in found["cards"]:
        for c in corpus["cards"]:
            if c.get("unexplained") and all(literal(c.get(k)) == literal(card.get(k)) for k in ("stat", "version", "left")):
                card["unexplained"] = c["unexplained"]
    return sum("unexplained" in e for e in found["changes"] + found["cards"] + list(found["states"].values()))


def same(a, b):
    """The same thing measured on the same class: the change of the live files in the place of the kept one."""
    keys = ("kind", "id", "n", "from", "class")
    return [a.get(k) for k in keys] == [b.get(k) for k in keys]


def keep(corpus, found, outcomes):
    """What today's cards explain, among the tests' cases: the changes new to them, or whose state was only made; the
    cards that once left something and leave nothing now. None read in a state whose cards leave something themselves:
    what is right of it is seen again in another. How many."""
    added = 0
    bad = {o["label"].split(",")[0].removeprefix("state ") for o in outcomes if o["kind"] == "state" and o["wrong"]}
    for change, outcome in zip(listed(found["changes"]), (o for o in outcomes if o["kind"] == "change")):
        old = [c for c in corpus["changes"] if same(c, change)]
        if (outcome["wrong"] or change["before"] in bad or "unexplained" in change
                or old and not corpus["states"][old[0]["before"]].get("made")):
            continue
        state = whole(found["states"], change["before"])
        corpus["changes"] = [c for c in corpus["changes"] if c not in old]
        corpus["changes"].append({**{k: v for k, v in change.items() if k != "off"},
                                  "before": kept_state(corpus["states"], state)})
        added += 1
    for card, outcome in zip(found["cards"], (o for o in outcomes if o["kind"] == "card")):
        if outcome["wrong"] or not card["left"] or card["state"] in bad or "unexplained" in card:
            continue
        case = {**card, "state": kept_state(corpus["states"], whole(found["states"], card["state"]))}
        if literal(case) not in [literal(c) for c in corpus["cards"]]:
            corpus["cards"].append(case)
            added += 1
    used = {c["before"] for c in corpus["changes"]} | {c["state"] for c in corpus["cards"]}
    for name in list(used):
        while "like" in corpus["states"][name]:
            name = corpus["states"][name]["like"]
            used.add(name)
    # (one kept for its reason alone stays: a state the cards can't explain, by hand)
    corpus["states"] = {k: v for k, v in corpus["states"].items()
                        if k in used or v.get("made") or v.get("unexplained")}
    return added


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    found, learned = live()
    corpus = dict(zip(("states", "changes", "cards", "facts"), read(run_tests.CORPUS, "states", "changes", "cards",
                                                                    "facts")))
    corpus["changes"], corpus["cards"] = listed(corpus["changes"]), listed(corpus["cards"])
    known = carry(corpus, found)
    outcomes = []
    problems = run_tests.scenario_run(run_tests.SCENARIOS / "measured.lua", corpus="return " + literal(found),
                                      outcomes=outcomes)
    wrong = [o for o in outcomes if o["wrong"]]
    print(f"{len(found['changes'])} single changes and {len(found['cards'])} stat cards in the live files, read again by "
          f"today's addon: {len(wrong)} it doesn't explain" + (f", {known} of known reasons" if known else ""))
    for o in wrong:
        print(f"  {o['label']}: {o['wrong']}")
    # (an error of the scenario's own, beside what it found wrong)
    said = [f"{o['label']}: {o['wrong']}" for o in wrong]
    for problem in problems:
        if not any(problem.endswith(s) for s in said):
            print("  " + problem)
    things, swaps = listed(learned.get("things")), listed(learned.get("swaps"))
    print(f"In play, {learned.get('agreed', 0)} changes were as the cards said, {len(things) + len(swaps)} otherwise")
    for label, e in sorted((learned.get("things") or {}).items()):
        lines = ", ".join(f"{key} {m['own']:g} said, {m['gave']:g} given (seen {m['n']}x)"
                          for key, m in sorted((e.get("lines") or {}).items()))
        print(f"  {label} ({e.get('name')}), level {e.get('level')} {e.get('class')}, v{e.get('version')}: {lines}")
    for e in swaps:
        lines = ", ".join(f"{key} {d:+g}" for key, d in sorted((e.get("lines") or {}).items()))
        print(f"  {e.get('from')} > {e.get('to')} ({e.get('names')}), level {e.get('level')}: {lines}")
    words = [o for o in outcomes if o["kind"] == "words"]
    print("Do the spells' words follow their school's share? "
          + ("Seen:" if words else "Not seen yet: no change kept has moved a school's share"))
    for o in sorted(words, key=lambda o: name_order(o["label"])):
        print(f"  {o['label']}: {o['said']}")
    if "--keep" in sys.argv[1:]:
        added = keep(corpus, found, outcomes)
        write(corpus)
        print(f"{added} added to {run_tests.CORPUS.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
