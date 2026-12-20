"""MISTAKES.md held to its word: every entry says what it must, and every guard it names is there.

The register keeps what went wrong, why nothing said so and what would say so now (Ikar 2026-12-15: "we need to keep
track of our mistakes, we need to develop a process"). A guard that goes, a scenario taken out or a break renamed,
leaves its mistake free to come back unseen: the run says it. tools/run_tests.py asks problems() each time.

An entry is a heading, what was wrong in a few lines, then two bullets, each on as many lines as it takes:

    ### 2026-12-16 · What was wrong, in a line
    What was shown, what is right, since when.
    - Found: <one of FOUND>, how. Missed: why nothing else had said it.
    - Kind: <one of the register's kinds>. Guard: `a guard`, `another`.

A guard, in backquotes, is a deliberate break by its whole name (tools/breaks/), a scenario of KaLi HUD's by its name,
`static <check>`, or `<file>: <text>`, a file of the repository and a text it holds. A mistake nothing can guard says
« none, » and why.
"""
import re
import runpy
from collections import Counter

from kali.paths import HUD, ROOT

REGISTER = ROOT / "MISTAKES.md"
SCENARIOS = HUD / "tools/lua/scenarios"
RUNNERS = [ROOT / f"{key}/tools/run_tests.py" for key in ("quest", "recipe", "hud")] + [ROOT / "tools/kali/checks.py"]
# Who or what found a mistake, as an entry begins its « Found », and as the count says it. The process works when the
# first two go down.
FOUND = {"Ikar": "Ikar", "A player": "a player", "A review": "the reviews", "The probe": "the probe",
         "The tests": "the tests", "The lists": "the data's lists", "The simulated server": "the simulated server",
         "The sweep": "the sweep of the breaks"}
HEADING = re.compile(r"^### (\d{4}-\d{2}-\d{2}) · (\S.*)$")
FIELDS = re.compile(r"Found: (?P<found>.+?)\s+Missed: (?P<missed>.+?)\n- Kind: (?P<kind>[\w-]+)\. Guard: (?P<guard>.+)",
                    re.S)


def entries(text):
    """The register's entries, in its order: (line, date, title, its text)."""
    found, lines = [], text.splitlines()
    for at, line in enumerate(lines):
        heading = HEADING.match(line)
        if heading:
            end = next((i for i in range(at + 1, len(lines)) if lines[i].startswith("#")), len(lines))
            found.append((at + 1, heading[1], heading[2], "\n".join(lines[at + 1:end]).strip()))
        elif line.startswith("### "):
            found.append((at + 1, None, line[4:], ""))
    return found


def break_names():
    return {b[0] for file in (ROOT / "tools/breaks").glob("*.py") for b in runpy.run_path(str(file))["BREAKS"]}


def guard_problem(guard, names):
    """Why a guard isn't there (None: it is)."""
    if guard in names or (SCENARIOS / f"{guard}.lua").exists():
        return None
    if guard.startswith("static "):
        said = re.compile(rf'def {re.escape(guard[7:])}\(|"{re.escape(guard[7:])}"')
        return None if any(said.search(r.read_text(encoding="utf-8")) for r in RUNNERS) else "no such static check"
    path, _, held = guard.partition(": ")
    if "/" not in path and not (ROOT / path).is_file():
        return "no break, scenario or file of that name"
    if not (ROOT / path).is_file():
        return f"no file {path}"
    return None if held and held in (ROOT / path).read_text(encoding="utf-8") else f"{path} doesn't say « {held} »"


def problems(names=None):
    """(what is wrong, the line that counts them)."""
    text = REGISTER.read_text(encoding="utf-8")
    kinds = set(re.findall(r"^\| ([a-z-]+) \|", text, re.M))
    names = names or break_names()
    wrong, by, last = [], Counter(), None
    kept = entries(text)
    for line, date, title, said in kept:
        where = f"MISTAKES.md:{line}: « {title[:60]} »"
        fields = FIELDS.search(said)
        if not date or not fields:
            wrong.append(f"{where}: not an entry's form (tools/kali/mistakes.py): its date, Found, Missed, Kind, Guard")
            continue
        if last and date > last:
            wrong.append(f"{where}: after one of {last}, the newest come first")
        last = date
        who = next((w for w in FOUND if re.match(rf"{w}\b", fields["found"])), None)
        by[who] += 1
        if not who:
            wrong.append(f"{where}: found by none of {', '.join(FOUND)}")
        if fields["kind"] not in kinds:
            wrong.append(f"{where}: no kind « {fields['kind']} » in the table")
        guards = [" ".join(g.split()) for g in re.findall(r"`([^`]+)`", fields["guard"])]
        if not guards and not fields["guard"].startswith("none, "):
            wrong.append(f"{where}: no guard, nor « none, » and why")
        for guard in guards:
            why = guard_problem(guard, names)
            if why:
                wrong.append(f"{where}: its guard « {guard} »: {why}")
    if not kept:
        wrong.append("MISTAKES.md: no entry")
    counted = ", ".join(f"{said} {by[who]}" for who, said in FOUND.items() if by[who])
    return wrong, f"{len(kept)} mistakes kept since {last}; found by {counted}"
