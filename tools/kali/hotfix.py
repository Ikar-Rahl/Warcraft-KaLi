"""The game's live hotfixes: what the servers have changed since the build, which the build's tables (wago.tools') don't
hold. First read for KaLi HUD's attributes, of which five values had gone out of date (the research of 2026-12-15).

The servers send each client the records they change; it keeps them in Cache/ADB/<language>/DBCache.bin, and Raidbots
mirrors one (MIRROR), the same form: a header (« XFTH », the version, the build, a hash), then an entry a change: « XFTH »,
the region, the push, a unique id, the table (a hash of its name), the record, its data's size, its status, the data. The
last push of a record counts; a server's push is over 0 and under SERVER_PUSHES (the others are what the client asked for).

A record's data is its columns in the table's order, packed, each of the width its kind has: nothing in the file says
which. The build's own table does: most records pushed are the build's own, so the widths that read the most of them back
right are the table's (learn). A table they can't be learnt for stops the run: nothing is guessed.

changes(cache, folder, reads) gives what differs from the build's tables in the columns a generator reads, as their CSV
files write it: what it lays over its rows (overlaid), from a file kept in the repository, so that what it makes is the
same until someone takes the hotfixes anew.
"""
import csv
import json
import struct
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

from kali.paths import GAME

MIRROR = "https://storage.googleapis.com/raidbots-static/wow/forever/enUS/DBCache.bin"
MAGIC = b"XFTH"
SERVER_PUSHES = 0x01000000
VALID, REMOVED = 1, 2
# How a column may stand in the data: a kind of number by struct's letter; "s" a text, to its zero byte.
NUMBERS = {"i": 4, "I": 4, "f": 4, "h": 2, "H": 2, "b": 1, "B": 1, "q": 8, "Q": 8}
# At least so many of the values of the records the build has too must read back as the build's, and by how many of them
# each column is learnt.
AGREE = 0.9
SAMPLE = 16

# The table's hash is the game's own of a file's name (the one its archives use), of the name in capitals.
KEYS = (0x486E26EE, 0xDCAA16B3, 0xE1918EEF, 0x202DAFDB, 0x341C7DC7, 0x1C365303, 0x40EF2D37, 0x65FD5E49, 0xD6057177,
        0x904ECE93, 0x1C38024F, 0x98FD323B, 0xE3061AE7, 0xA39B0FA1, 0x9797F25F, 0xE4444563)


def table_hash(name):
    v, x = 0x7FED7FED, 0xEEEEEEEE
    for c in name.upper().encode():
        v = (v + x) & 0xFFFFFFFF
        v ^= (KEYS[(c >> 4) & 15] - KEYS[c & 15]) & 0xFFFFFFFF
        x = (x * 33 + v + c + 3) & 0xFFFFFFFF
    return v


def read(path):
    """A cache's build, and the servers' last push of each record: { table's hash: { record: (push, status, data) } }."""
    data = Path(path).read_bytes()
    if data[:4] != MAGIC:
        raise ValueError(f"{path}: not a hotfix cache")
    build = struct.unpack_from("<I", data, 8)[0]
    found, at = defaultdict(dict), 44
    while at + 32 <= len(data):
        if data[at:at + 4] != MAGIC:
            raise ValueError(f"{path}: no entry where one should start, at {at} of {len(data)}")
        _, push, _, table, record, size = struct.unpack_from("<iiiIii", data, at + 4)
        status = data[at + 28]
        at += 32
        if 0 < push < SERVER_PUSHES and push >= found[table].get(record, (0,))[0]:
            found[table][record] = (push, status, data[at:at + size])
        at += size
    return build, found


def same(text, value):
    """Whether a value read is the one a CSV file writes: a number by the 7 figures a float of 4 bytes holds, 0 by
    nothing but 0 (another column's bytes read as a float are often a hair off it)."""
    if isinstance(value, str):
        return text.replace("\r\n", "\n") == value.replace("\r\n", "\n")
    try:
        was = float(text or 0)
    except ValueError:
        return False
    return was == value or (was != 0 and abs(was - value) <= 1e-6 * abs(was))


def telling(columns, shared):
    """The records to learn a table's columns by: SAMPLE of each column whose value there isn't 0 (a 0 reads as 0 in
    any width), and the columns that no record tells."""
    chosen, untold = {}, set()
    for name in columns:
        rows = [i for i, (_, row) in enumerate(shared) if row[name] not in ("", "0")]
        if not rows:
            untold.add(name)
        for i in rows[::max(1, len(rows) // SAMPLE)]:
            chosen[i] = True
    return [shared[i] for i in sorted(chosen)] or shared[:SAMPLE], untold


def learn(table, columns, records, base):
    """The kinds of the columns of a table's data (NUMBERS' letters, "s"), by the records the build has too: the one
    sequence of widths that takes each record's data to its last byte and reads back the most of the build's values.
    The record's own id is in the data of some tables only (tried without, then with). Gives the share read back, the
    columns, their kinds, and those no record tells: 0 in each of the build's."""
    shared = [(data, base[record]) for record, (_, status, data) in sorted(records.items())
              if status == VALID and data and record in base]
    if not shared:
        raise ValueError(f"{table}: no record of the build's among its hotfixes to learn its columns by")
    sample, untold = telling(columns, shared)
    best = None
    for names in ([c for c in columns if c != "ID"], columns):
        # (by how many bytes of numbers so far: where each record is then, its texts counted apart)
        states = {0: (0, (), tuple(0 for _ in sample))}
        for name in names:
            after = {}
            text = name.endswith("_lang")
            for used, (score, kinds, texts) in states.items():
                for kind in ("s",) if text else NUMBERS:
                    width = 0 if text else NUMBERS[kind]
                    hits, ends = 0, []
                    for (data, row), skipped in zip(sample, texts):
                        at = used + skipped
                        if text:
                            end = data.find(b"\0", at)
                            if end < 0:
                                break
                            hits += same(row[name], data[at:end].decode("utf-8", "replace"))
                            ends.append(skipped + end + 1 - at)
                        else:
                            if at + width > len(data):
                                break
                            hits += same(row[name], struct.unpack_from("<" + kind, data, at)[0])
                            ends.append(skipped)
                    if len(ends) == len(sample):
                        new = (score + hits, kinds + (kind,), tuple(ends))
                        if used + width not in after or new[0] > after[used + width][0]:
                            after[used + width] = new
            states = after
        whole = [s for used, s in states.items()
                 if all(used + skipped == len(data) for (data, _), skipped in zip(sample, s[2]))]
        for score, kinds, _ in whole:
            share = score / (len(sample) * len(names))
            if best is None or share > best[0]:
                best = (share, names, kinds, untold)
    if best is None or best[0] < AGREE:
        raise ValueError(f"{table}: its hotfixes' columns can't be told"
                         + (f" ({best[0]:.0%} of the build's values read back)" if best else ""))
    return best


def decode(data, names, kinds):
    out, at = {}, 0
    for name, kind in zip(names, kinds):
        if kind == "s":
            end = data.index(b"\0", at)
            out[name] = data[at:end].decode("utf-8", "replace")
            at = end + 1
        else:
            out[name] = struct.unpack_from("<" + kind, data, at)[0]
            at += NUMBERS[kind]
    return out


def written(value):
    """A value as a CSV file writes it: a number whole without its point, one of 4 bytes by its 7 figures."""
    if isinstance(value, str):
        return value
    if isinstance(value, float):
        return str(int(value)) if value == int(value) else f"{value:.7g}"
    return str(value)


def changes(cache, folder, reads):
    """What the hotfixes of a cache change of the build's tables (folder: their CSV files), in the columns read of each
    (reads: { table: columns }), as the files write it: { "build", "push": the last, "tables": { table: { "set":
    { record: { column: value } }, "gone": [record] } } }, a record the build hasn't whole, one it has by the columns
    that differ."""
    build, found = read(cache)
    out, last = {}, 0
    for table, wanted in reads.items():
        records = found.get(table_hash(table), {})
        last = max([last] + [push for push, _, _ in records.values()])
        if not records:
            continue
        with open(folder / f"{table}.csv", encoding="utf-8", newline="") as f:
            reader = csv.DictReader(f)
            columns, base = reader.fieldnames, {int(r["ID"]): r for r in reader}
        share, names, kinds, untold = learn(table, columns, records, base)
        differs, gone = {}, []
        for record, (_, status, data) in sorted(records.items()):
            if status == REMOVED and record in base:
                gone.append(record)
            elif status == VALID and data:
                new, old = {**decode(data, names, kinds), "ID": record}, base.get(record)
                changed = {k: written(new[k]) for k in wanted if old is None or not same(old[k], new[k])}
                if any(k in untold and v != "0" for k, v in changed.items()):
                    raise ValueError(f"{table}: {record}: a column 0 in each of the build's records now says "
                                     f"{ {k: v for k, v in changed.items() if k in untold} }: its kind can't be told")
                if changed:
                    differs[str(record)] = changed
        if differs or gone:
            out[table] = {"set": differs, "gone": gone}
        print(f"hotfixes: {table}: {len(records)} pushed, {len(differs)} differ from the build in what is read, "
              f"{len(gone)} gone from it ({share:.1%} of the values read back)")
    return {"build": build, "push": last, "tables": out}


def overlaid(kept, table, rows):
    """A table's rows (dicts of texts, as csv gives them) with the hotfixes kept laid over them."""
    over = kept.get("tables", {}).get(table)
    if not over:
        return rows
    gone, differs = set(over["gone"]), dict(over["set"])
    out = []
    for row in rows:
        if int(row["ID"]) in gone:
            continue
        new = differs.pop(row["ID"], None)
        out.append({**row, **new} if new else row)
    return out + [new for _, new in sorted(differs.items(), key=lambda p: int(p[0]))]


def caches(build, folder):
    """The caches there are for a build: the mirror's, downloaded into the folder, and the client's own, the newest
    last."""
    folder.mkdir(parents=True, exist_ok=True)
    mirror = folder / "mirror.bin"
    request = urllib.request.Request(MIRROR, headers={"User-Agent": "wow-addon-testbench"})
    with urllib.request.urlopen(request, timeout=120) as response:
        mirror.write_bytes(response.read())
    found = []
    for path in [mirror, *sorted((GAME / "Cache/ADB").glob("*/DBCache.bin"))]:
        of, records = read(path)
        if of == build:
            found.append((max(push for t in records.values() for push, _, _ in t.values()), path))
    return [path for _, path in sorted(found)]


def keep(path, kept):
    path.write_text(json.dumps(kept, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8",
                    newline="\n")


def load(path):
    """The hotfixes kept in a file; none where there's none."""
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
