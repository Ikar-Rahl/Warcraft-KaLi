"""The sentences of an emote aimed at you, for the folded chat shown for a message (UI/Windows.lua; Ikar 2026-12-01:
"for emote, the trigegr worlds rule shoudl be replaced by the "emote targeting you"", then, its test in game: "emote I
am targeted do not open the chat"). Writes Data/Emotes.lua.

The game tells an addon nothing of a text emote's target: its message's second name came empty in Ikar's test
(« Lilium Rahl vous fait signe. », its sender « Lilium Rahl », its target « »). What tells it is the sentence: the
game builds each from EmotesTextData, one sentence an emote and a way it goes (RelationshipFlags: 0 aimed at someone,
1 at you, 4 at no one, 2 and 6 the player's own, 8, 9 and 12 the same three said of a woman). The ones aimed at you, 1
and 9, are kept, the sender's place in each the game's %s; one the game also says of an emote aimed at someone else
or at no one (« %s vous fait signe de suivre. », said to everyone too) tells nothing, and is left out, as one without
its sender's place.

Each language of the client has its own (GetLocale), only its own built at load: the five the addon speaks and the
game's six others (Ikar 2026-12-02: "yes, go, as long as we do not have to support the translations": they are the
game's own sentences). Italian's are the English ones, as the game has them.

A sentence may hold a code the game fills in as it writes it. Korean's particle after the name, « %s|1이;가; »
(이 after a consonant, 가 after a vowel; 은 or 는 the same): each form is kept. A name declined (Russian's « |3-3(%s) »)
or a French elision (« |2 %s », de or d'), which only the game's own grammar can rebuild: the sentence is left out,
ten in all, so those few emotes don't show the chat.

The tables come from wago.tools, this build's, into tools/.cache/db2/<build>/ (git leaves it out; the reference copies
stay as they are): --fetch downloads the missing ones. Without them, the static check says it couldn't measure.
Run with: python -I hud/tools/make_emotes.py [--fetch]
"""
import csv
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from kali.art import BUILD  # noqa: E402

ADDON = ROOT / "hud/addon/KaLiHUD"
TARGET = ADDON / "Data/Emotes.lua"
DB2 = ROOT / "tools/.cache/db2" / BUILD
# The client's languages, each its table's file (English's without its name), in the order written: the five the addon
# speaks, then the game's others, whose sentences are the game's own, nothing of the addon's to translate (Ikar
# 2026-12-02: "yes, go, as long as we do not have to support the translations").
LANGUAGES = ("enUS", "frFR", "deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW")
# EmotesTextData's RelationshipFlags: aimed at you (his, hers); said otherwise to someone else's eyes (aimed at
# someone, at no one, his and hers). The player's own (2, 6) never come from another.
AT_YOU, OTHERWISE = {"1", "9"}, {"0", "4", "8", "12"}


def table_file(lang):
    return DB2 / ("EmotesTextData.csv" if lang == "enUS" else f"EmotesTextData.{lang}.csv")


def missing():
    return [lang for lang in LANGUAGES if not table_file(lang).exists()]


def fetch():
    """The tables missing, downloaded for this build."""
    DB2.mkdir(parents=True, exist_ok=True)
    for lang in missing():
        locale = "" if lang == "enUS" else f"&locale={lang}"
        url = f"https://wago.tools/db2/EmotesTextData/csv?build={BUILD}{locale}"
        # (a client's name, as kali/art.py's: the site refuses Python's own, 403)
        req = urllib.request.Request(url, headers={"User-Agent": "wow-addon-testbench"})
        with urllib.request.urlopen(req, timeout=120) as r:
            table_file(lang).write_bytes(r.read())
        print(f"fetched: EmotesTextData {lang}")


# Korean's particle after the name, its forms between |1 and the last ; (« |1이;가; », « |1;이;가; »).
PARTICLE = re.compile(r"\|1((?:[^;|\s]{0,2};){2,3})")


def written(text):
    """A sentence as the game may write it: each form of its particles; none where it holds another code."""
    found = PARTICLE.search(text)
    if found:
        forms = found.group(1).split(";")[:-1]
        return [w for form in forms for w in written(text[:found.start()] + form + text[found.end():])]
    return [] if "|" in text else [text]


def sentences(lang):
    """A language's sentences of an emote aimed at you that tell it, as the game writes them, sorted."""
    with open(table_file(lang), encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    at_you = {w for r in rows if r["RelationshipFlags"] in AT_YOU for w in written(r["Text_lang"])}
    otherwise = {w for r in rows if r["RelationshipFlags"] in OTHERWISE for w in written(r["Text_lang"])}
    return sorted(t for t in at_you - otherwise if t.count("%s") == 1)


def quoted(text):
    assert "\n" not in text and "\r" not in text, text
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def build():
    lines = [
        f"-- Generated by hud/tools/make_emotes.py from Forever's game data ({BUILD}): the sentences of an emote aimed at",
        "-- you, in the client's language, the sender's place in each the game's %s (EmotesTextData, RelationshipFlags 1",
        "-- and 9); one the game also says of an emote aimed at someone else or at no one is left out. Only the client's",
        "-- language is built; another falls back to English. Don't edit.",
        "local _, ns = ...",
        "",
    ]
    counts = {}
    for i, lang in enumerate(LANGUAGES[1:] + LANGUAGES[:1]):
        found = sentences(lang)
        counts[lang] = len(found)
        if lang == "enUS":
            lines.append("else")
        else:
            lines.append(f'{"if" if i == 0 else "elseif"} ns.LOCALE == "{lang}" then')
        lines.append("    ns.EMOTES_AT_YOU = {")
        lines += [f"        [{quoted(t)}] = true," for t in found]
        lines.append("    }")
    lines += ["end", ""]
    return "\n".join(lines), counts


def main():
    if "--fetch" in sys.argv:
        fetch()
    gone = missing()
    if gone:
        sys.exit(f"tables missing ({', '.join(gone)}): run python -I hud/tools/make_emotes.py --fetch")
    text, counts = build()
    TARGET.write_text(text, encoding="utf-8", newline="\n")
    print("written: Data/Emotes.lua, " + ", ".join(f"{lang} {n}" for lang, n in counts.items()))


if __name__ == "__main__":
    main()
