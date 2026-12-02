"""What the probe measured in play (KaLiHUD_Probe's KaLiHUDProbeDB, the account's KaLiHUD_Probe.lua after a /reload or
a logout), set against what the game's code and the original game say, for the questions the attributes' cards still
mark (Ikar 2026-11-27: "Add probes. For everything that you are still unsure.").

- Your blows on your target (UNIT_COMBAT, alone or with no groupmate on it, no pet): by its level against yours and
  its defence over your weapon skill, how often they miss, are dodged, parried, blocked, glance, strike critically;
  each rate with its 95 % range,
  and what each rule says it should be: the game's own code (0.04 % a point, the Skills tab), the original game's
  (0.1 % a point, 0.2 % past ten), the game's own glancing chance, the sheet's critical strike.
- The blows on you, the same against your sheet's dodge, parry and block; your spells' misses by school.
- What each aura, oil or stone, item, talent rank or form changed, measured.
- The health regained standing and sitting (/khprobe regen), the block value against the strength, the class's shares,
  the bases by level, what a rating point is worth, the spirit's health, the fists, what a fight keeps secret.

A rule is "in" when its figure lies within the measure's 95 % range; with fewer than 100 blows a range is wide and
says little. Writes nothing.
Run with: python -I hud/tools/probe_report.py [path to KaLiHUD_Probe.lua]
"""
import math
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from kali.paths import use_pylib  # noqa: E402

use_pylib()
sys.stdout.reconfigure(encoding="utf-8")
from lupa.lua51 import LuaRuntime  # noqa: E402

DEFAULT = Path(r"c:\devel\World of Warcraft\_forever_\WTF\Account")
BLOCKERS = {"WARRIOR", "PALADIN", "SHAMAN"}


def saved_file():
    if len(sys.argv) > 1:
        return Path(sys.argv[1])
    found = sorted(DEFAULT.glob("*/SavedVariables/KaLiHUD_Probe.lua"), key=lambda p: p.stat().st_mtime)
    if not found:
        sys.exit("no KaLiHUD_Probe.lua: play with KaLiHUD_Probe enabled, then /reload")
    return found[-1]


def plain(t):
    """A Lua table as Python dicts and lists (its keys as Python values), recursively."""
    if not hasattr(t, "items"):
        return t
    return {k: plain(v) for k, v in t.items()}


def wilson(k, n):
    """The 95 % range of a rate seen k times in n (Wilson's), in percent."""
    if n <= 0:
        return 0.0, 100.0
    z, p = 1.96, k / n
    centre = (p + z * z / (2 * n)) / (1 + z * z / n)
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / (1 + z * z / n)
    return max(0.0, (centre - half) * 100), min(100.0, (centre + half) * 100)


def rate(bucket, *keys):
    n = bucket.get("n", 0)
    k = sum(bucket.get(key, 0) for key in keys)
    low, high = wilson(k, n)
    return k, n, (k / n * 100 if n else 0.0), low, high


def verdict(low, high, rules):
    """Each rule's figure, "in" where it lies within the range."""
    return ", ".join(f"{name} {v:.2f} {'in' if low - 1e-9 <= v <= high + 1e-9 else 'out'}" for name, v in rules)


def line(label, bucket, keys, rules):
    k, n, p, low, high = rate(bucket, *keys)
    text = f"    {label:<10} {k:>5}/{n:<5} {p:6.2f} % [{low:5.2f} - {high:5.2f}]"
    return text + ("   " + verdict(low, high, rules) if rules else "")


def figure(bucket, name):
    """A sheet's figure summed beside the blows: its average over its own readings, and what says how many of them a
    fight kept secret, read before it (the probe's since the review of 2026-11-27); None where it was never read."""
    total, count = bucket.get(f"{name}Sum"), bucket.get(f"{name}N", bucket.get("n", 0))
    if total is None or not count:
        return None, ""
    kept = bucket.get(f"{name}Kept", 0)
    return total / count, (f" ({kept} of {count} as read before the fight, kept secret in it)" if kept else "")


def shown(v):
    return "unread" if v is None else f"{v:.2f} %"


def blows(db):
    out = (db.get("combat") or {}).get("out") or {}
    if not out:
        print("  none yet: auto-attack your target alone, or in a party with no one else on it, no pet")
        return
    for diff in sorted(out, key=lambda d: (d == 99, d)):
        for d in sorted(out[diff]):
            b = out[diff][d]
            n = b.get("n", 0)
            if not n:
                continue
            # (a figure the fight kept secret and that was never read plain: its rules left out)
            hit, hit_kept = figure(b, "hit")
            crit, crit_kept = figure(b, "crit")
            glance, glance_kept = figure(b, "glance")
            level = "raid boss (level unknown)" if diff == 99 else f"level {diff:+d}"
            print(f"  {level}, its defence {'unknown' if d == -999 else format(d, '+d')} over your skill: {n} blows, "
                  f"your hit {shown(hit)}{hit_kept}, the sheet's crit {shown(crit)}{crit_kept}")
            if d != -999:
                rules = []
                if hit is not None:
                    rules = [("game 0.04/pt", max(0.0, 5 + 0.04 * d - hit)),
                             ("original", max(0.0, (5 + 0.1 * d if d <= 10 else 5 + 0.2 * d) - hit)),
                             ("original +1", max(0.0, (5 + 0.1 * d if d <= 10 else 6 + 0.2 * d) - hit))]
                print(line("miss", b, ["MISS"], rules))
                print(line("dodge", b, ["DODGE"], [("game 0.04/pt", 5 + 0.04 * d), ("original 0.1/pt", 5 + 0.1 * d)]))
            else:
                rules = [("game 9 %", max(0.0, 9 - hit)), ("original 8 %", max(0.0, 8 - hit))] if hit is not None else []
                print(line("miss", b, ["MISS"], rules))
                print(line("dodge", b, ["DODGE"], [("raid boss 6.5 %", 6.5)]))
            print(line("parry", b, ["PARRY"], [("raid boss 14 %", 14.0), ("16.5 %", 16.5)] if d == -999 else []))
            print(line("block", b, ["BLOCK", "BLOCK_REDUCED"], []))
            print(line("glancing", b, ["GLANCING"], [("the game's", glance)] if glance is not None else [])
                  + glance_kept)
            print(line("crit", b, ["CRITICAL"], [("the sheet's", crit)] if crit is not None else []))
            normal, glancing = b.get("dmgN NORMAL", 0), b.get("dmgN GLANCING", 0)
            if normal and glancing:
                less = (1 - (b["dmg GLANCING"] / glancing) / (b["dmg NORMAL"] / normal)) * 100
                said, _ = figure(b, "penalty")
                print(f"    glancing blows' damage {less:.1f} % less (the game's {shown(said)}), "
                      f"{glancing} glancing and {normal} plain blows read")


def wand(db):
    """A wand's shots while its auto-shot repeats (magic, of its school): their misses, full resists and critical
    strikes against the sheet's ranged critical strike and its school's spell one, which says which is a wand's."""
    shots = (db.get("combat") or {}).get("wand") or {}
    if not shots:
        print("  none yet: a wand's auto-shot on your target, alone")
        return
    for diff in sorted(shots, key=lambda d: (d == 99, d)):
        for d in sorted(shots[diff]):
            b = shots[diff][d]
            n = b.get("n", 0)
            if not n:
                continue
            hit, hit_kept = figure(b, "hit")
            ranged, ranged_kept = figure(b, "crit")
            spell, spell_kept = figure(b, "spellCrit")
            schools = ", ".join(str(k)[len("school "):] for k in b if str(k).startswith("school "))
            level = "raid boss (level unknown)" if diff == 99 else f"level {diff:+d}"
            print(f"  {level}, its defence {'unknown' if d == -999 else format(d, '+d')} over your wand skill: {n} shots "
                  f"(school mask {schools}), your hit {shown(hit)}{hit_kept}; the sheet's ranged crit "
                  f"{shown(ranged)}{ranged_kept}, its spell crit of the school {shown(spell)}{spell_kept}")
            rules = []
            if hit is not None and d != -999:
                rules = [("game 0.04/pt", max(0.0, 5 + 0.04 * d - hit))]
            print(line("miss", b, ["MISS"], rules))
            print(line("resist", b, ["RESIST"], []))
            print(line("crit", b, ["CRITICAL"], [(name, v) for name, v in (("ranged", ranged), ("spell", spell))
                                                if v is not None]))


def struck(db):
    incoming = (db.get("combat") or {}).get("incoming") or {}
    if not incoming:
        print("  none yet: blows on you while your target attacks you")
        return
    for diff in sorted(incoming, key=lambda d: (d == 99, d)):
        for d in sorted(incoming[diff]):
            b = incoming[diff][d]
            n = b.get("n", 0)
            if not n:
                continue
            (dodge, dodge_kept), (parry, parry_kept), (block, block_kept) = (figure(b, k) for k in
                                                                             ("dodge", "parry", "block"))
            level = "raid boss (level unknown)" if diff == 99 else f"level {diff:+d}"
            defence = b.get("defenseKept", 0)
            defence = f" ({defence} of them by your defence as read before the fight, kept secret in it)" if defence else ""
            print(f"  {level}, its skill {'unknown' if d == -999 else format(d, '+d')} over your defence: {n} blows{defence}; "
                  f"your sheet's dodge {shown(dodge)}{dodge_kept}, parry {shown(parry)}{parry_kept}, "
                  f"block {shown(block)}{block_kept}")
            # (the sheet's dodge, parry and block already count your defence against your level's own skill: less
            # 0.04 % a point of its skill over your level's, 5 a level, a raid boss 3 levels up)
            over = 15 if diff == 99 else 5 * max(0, diff)
            # (a raid boss's skill over your defence unknown, its level unknown: the rules by it left out)
            known = d != -999

            def sheet(v):
                return [("the sheet's", v), ("less 0.04/pt above", v - 0.04 * over)] if v is not None else []
            print(line("miss", b, ["MISS"], [("5 % - 0.04/pt", max(0.0, 5 - 0.04 * d))] if known else []))
            print(line("dodge", b, ["DODGE"], sheet(dodge)))
            print(line("parry", b, ["PARRY"], sheet(parry)))
            # (a block: the game's BLOCK where the block value took the whole blow, a wound's BLOCK_REDUCED where
            # the rest got through, « 12 (Block) »; with a shield and without apart, where the probe counted them so,
            # since 2026-11-29)
            print(line("block", b, ["BLOCK", "BLOCK_REDUCED"], sheet(block)))
            if b.get("shieldN"):
                shielded, blocked = b["shieldN"], b.get("shieldBlocks", 0)
                print(line("  with shield", {"n": shielded, "x": blocked}, ["x"], sheet(block)))
                print(line("  no shield", {"n": n - shielded, "x": b.get("BLOCK", 0) + b.get("BLOCK_REDUCED", 0)
                                           - blocked}, ["x"], [("none", 0.0)]))
                # (the shield on the back, the weapons not drawn, a cast's too: the original game blocked none then;
                # counted apart since 2026-11-30, the earlier blows all among the drawn)
                if "sheathedN" in b:
                    back, backBlocked = b["sheathedN"], b.get("sheathedBlocks", 0)
                    print(line("    shield drawn", {"n": shielded - back, "x": blocked - backBlocked}, ["x"],
                               sheet(block)))
                    print(line("    shield on the back", {"n": back, "x": backBlocked}, ["x"], [("none", 0.0)]))
            print(line("crit", b, ["CRITICAL"], [("5 % + 0.04/pt", max(0.0, 5 + 0.04 * d))] if known else []))
            # (crushing: its skill over your defence, a defence above your level's own counting as your level's)
            crush = max(15 if diff == 99 else 5 * diff, d)
            print(line("crushing", b, ["CRUSHING"], [("2 %/pt past 15", max(0.0, 2 * crush - 15))] if crush >= 15 else []))


def odd(db):
    """What the probe left out or kept to be looked at: a player's blows, the blocks with no shield read."""
    combat = db.get("combat") or {}
    players = combat.get("playerBlows")
    blocks = combat.get("oddBlocks") or {}
    if not (players or blocks):
        return
    print("\n== Left out, or kept to be looked at")
    if players:
        print(f"  {players} blows of a player on you, left out (no crushing blow, its own hit and crit)")
    for k in sorted(blocks, key=lambda k: int(k) if str(k).isdigit() else 0):
        print(f"  a block with no shield read: {blocks[k]}")


def spells(db):
    spell = (db.get("combat") or {}).get("spell") or {}
    if not spell:
        print("  none yet: your spells on your target, alone")
        return
    texts = {0: 4, 1: 5, 2: 6, 3: 17}
    for diff in sorted(spell, key=lambda d: (d == 99, d)):
        for school in sorted(spell[diff]):
            b = spell[diff][school]
            n = b.get("n", 0)
            if not n:
                continue
            hit, hit_kept = figure(b, "hit")
            want = texts.get(diff)
            rules = [("the game's texts", max(0.0, want - hit)), ("at least 1 %", max(1.0, want - hit))] \
                if want and hit is not None else []
            level = "raid boss" if diff == 99 else f"level {diff:+d}"
            print(f"  {level}, school {school}: {n} spells, your spell hit {shown(hit)}{hit_kept} (yours, your totems' "
                  "and your weapon's procs alike)")
            print(line("miss", b, ["RESIST", "MISS"], rules))


def effects(db):
    found = db.get("effects") or {}
    if not found:
        print("  none yet: a buff, an oil or a stone, an item, a talent or a form changed alone, out of a fight")
        return
    for kind in sorted(found):
        print(f"  {kind}:")
        for key in sorted(found[kind], key=str):
            e = found[kind][key]
            n = e.get("n", 0) or 1
            avg = {name: v / n for name, v in (e.get("sum") or {}).items()}
            said = ", ".join(f"{name} {v:+.2f}" for name, v in sorted(avg.items())) or "nothing"
            points = f" (points {e['points']})" if e.get("points") else ""
            print(f"    {key} {e.get('name', '')}{points}, level {e.get('level')}, seen {e.get('n')}: {said}")


def target_gear(db):
    """What the game told of the players targeted: their main hand, off hand and chest, with and without an inspection."""
    found = db.get("targetGear") or {}
    if not found:
        print("  none yet: target players, some of them inspected, then /reload")
        return
    for state in sorted(found):
        for when in sorted(found[state]):
            counts = found[state][when]
            said = ", ".join(f"{k} {counts[k]}" for k in sorted(counts))
            print(f"  {state}, {when}: {said}")
    print("  (an off hand untold while the main hand is told: an empty off hand. Everything untold while not inspected:"
          " the game tells a player's gear only once inspected.)")


def regen(db):
    found = db.get("regenMeasures") or {}
    rows = [found[k] for k in sorted(found)] if isinstance(found, dict) else found
    if not rows:
        print("  none yet: lose a quarter of your health, then /khprobe regen (don't move for 22 s)")
        return
    for m in rows:
        # (the health the game keeps secret: its own figures alone, standing and sitting, nothing measured)
        secret = m.get("health") == "secret"
        if secret:
            same = m.get("standing game") is not None and m.get("standing game") == m.get("sitting game")
            print(f"  {m.get('at')} {m.get('class')} level {m.get('level')}, spirit {m.get('spirit')}: nothing measured, "
                  f"the game hides the health from add-ons; its own figure standing {m.get('standing game')}, sitting "
                  f"{m.get('sitting game')}{' (it does not follow sitting)' if same else ''}, the spirit's "
                  f"{m.get('standing spirit')} and {m.get('sitting spirit')}")
            continue
        standing, sitting = m.get("standing"), m.get("sitting")
        ratio = sitting / standing if standing and sitting and standing > 0 else None
        spoiled = " SPOILED: " + str(m.get("spoiled")) if m.get("spoiled") else ""
        full = " (the health full meanwhile: short)" if m.get("standing full") or m.get("sitting full") else ""
        buffs = m.get("buffs")
        buffs = ", ".join(str(v) for v in buffs.values()) if isinstance(buffs, dict) else buffs
        print(f"  {m.get('at')} {m.get('class')} level {m.get('level')}, spirit {m.get('spirit')}: standing "
              f"{standing}, sitting {sitting} a second, ratio {ratio and round(ratio, 3)} (4/3 = 1.333 the game's "
              f"sheet, 1.5 the original server){full}{spoiled}; the game's own figure standing {m.get('standing game')}, "
              f"sitting {m.get('sitting game')}, the spirit's {m.get('standing spirit')} and {m.get('sitting spirit')}; "
              f"buffs {buffs}")


def block(db):
    found = db.get("block") or {}
    if not found:
        print("  none yet")
        return
    for cls in sorted(found):
        for key, value in sorted(found[cls].items()):
            # ("<strength> str, shield <its block>, gear <the items' own block value>"; the gear's since 2026-11-27)
            parts = re.match(r"(-?\d+) str, shield (-?\d+)(?:, gear (-?\d+))?$", key)
            if not parts:
                print(f"  {cls} {key}: the game's {value}, unread")
                continue
            strength, shield, gear = (int(x or 0) for x in parts.groups())
            whole = shield + gear + strength / 20
            rule = math.floor(whole - 1) if cls in BLOCKERS else math.floor(whole)
            rule = max(0, rule)
            print(f"  {cls} {key}: the game's {value}, the HUD's rule {rule}{'' if rule == value else '  DIFFERS'}")


def table(db, name, fmt):
    found = db.get(name) or {}
    if not found:
        print("  none yet")
        return
    for key in sorted(found, key=str):
        for level in sorted(found[key], key=lambda v: (isinstance(v, str), v)):
            print("  " + fmt(key, level, found[key][level]))


def main():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(saved_file().read_text(encoding="utf-8"))
    raw = lua.globals().KaLiHUDProbeDB
    if raw is None:
        sys.exit("no KaLiHUDProbeDB in the file")
    db = plain(raw)
    combat = db.get("combat") or {}
    print("== The units the game told outcomes for (UNIT_COMBAT): whether it tells your target's at all")
    print("  " + (", ".join(f"{u} {n}" for u, n in sorted((combat.get("units") or {}).items())) or "none yet"))
    print("\n== Your blows on your target, by its level and its defence over your weapon skill")
    blows(db)
    print("\n== Your wand's shots on your target (magic): which critical strike is theirs, the ranged or the spells'")
    wand(db)
    print("\n== The blows on you, by the enemy's level and its weapon skill over your defence")
    struck(db)
    print("\n== Your spells on your target: their misses (« RESIST »), by level and school")
    odd(db)
    spells(db)
    print("\n== What each thing changed, measured (an average of each time it came alone)")
    effects(db)
    print("\n== The health regained standing and sitting (/khprobe regen)")
    regen(db)
    print("\n== A player target's gear, as the game tells it (its main hand, off hand, chest)")
    target_gear(db)
    print("\n== The block value against the strength and the shield")
    block(db)
    print("\n== The class's own share of the dodge and the critical strike (what the game's figure leaves), by level")
    table(db, "classShare", lambda c, lvl, s: f"{c} level {lvl}: dodge {s.get('dodge')}, crit {s.get('crit')} "
          f"({s.get('critChannel')})")
    print("\n== The bases by level (UnitStat's first, the most health and mana)")
    table(db, "bases", lambda rc, lvl, b: f"{rc} level {lvl}: " + ", ".join(str(b.get(i)) for i in range(1, 6))
          + f"; health {b.get('health')}, mana {b.get('mana')}")
    print("\n== What a rating point is worth, by level")
    table(db, "ratings", lambda cr, lvl, r: f"{cr} level {lvl}: " + ", ".join(
        f"{rating} gives {bonus} ({bonus / rating:.4f} a point)" for rating, bonus in sorted(r.items())))
    print("\n== The health the spirit regenerates, a second, by class and level")
    table(db, "spirit", lambda c, lvl, s: f"{c} level {lvl}: " + ", ".join(
        f"spirit {sp} {v:.3f}" for sp, v in sorted(s.items())))
    print("\n== The fists' damage, no weapon in the main hand")
    table(db, "fists", lambda lvl, c, f: f"level {lvl} {c}: {f.get('low')} - {f.get('high')} at {f.get('speed')}, "
          f"attack power {f.get('power')}")
    print("\n== What a fight keeps secret, a second in (each call: plain or secret)")
    secrets = db.get("secrets") or {}
    print("  " + ("; ".join(f"{k} {dict(v)}" for k, v in sorted(secrets.items())) or "none yet: fight once"))
    errors = db.get("measureErrors") or {}
    if errors:
        print("\n== The measures' errors")
        for k in sorted(errors):
            print("  " + str(errors[k]))


if __name__ == "__main__":
    main()
