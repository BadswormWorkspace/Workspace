"""Can a sequence of garage actions cheat the free part for who cannot pay?

A paper model of the tank's garage in an invented game (#439): two tracks, up to
two cannons (the gun place and the extra place), scrap and upgrades. Prices and
the rules tried are nora-game-designer's first values (comment on #430); she
kept "needs first" and dropped "keep the last". Scrap worth is the game's data. Every sequence is tried from every start state
within one visit. Run: python garage_loop_search.py

- gain: what is owned (scrap, upgrades and parts at scrap worth) can grow by more
  than one free track and one free cannon are worth.
- dodge: a machine that could pay for what it lacks ends up owning more than it
  had, which only a free part can do.
- blocked: a machine short of a part with nothing to buy, scrap or get free;
  only mounting or taking off leads out.
"""

from itertools import product

TRACK_WORTH, GUN_WORTH = 24, 6
TRACK_PRICE, GUN_PRICE = 36, 12
UPGRADE = 24
MAX_UPGRADES = 6


def price_of_lack(state):
    tm, th, gm, gh = state[:4]
    return TRACK_PRICE * (tm + th == 0) + GUN_PRICE * (gm + gh == 0)


def owned(state):
    tm, th, gm, gh, scrap, ups = state
    return scrap + UPGRADE * ups + TRACK_WORTH * (tm + th) + GUN_WORTH * (gm + gh)


def moves(state, keep_last, needs_first, count_scrappable_only):
    """(kind, next state). A state is (tracks mounted, tracks stored, guns
    mounted, guns stored, scrap, upgrades)."""
    tm, th, gm, gh, scrap, ups = state
    no_track, no_gun = tm + th == 0, gm + gh == 0
    if th and tm < 2:
        yield "mount", (tm + 1, th - 1, gm, gh, scrap, ups)
    if tm and th < 3:
        yield "off", (tm - 1, th + 1, gm, gh, scrap, ups)
    if gh and gm < 2:
        yield "mount", (tm, th, gm + 1, gh - 1, scrap, ups)
    if gm and gh < 3:
        yield "off", (tm, th, gm - 1, gh + 1, scrap, ups)
    if th and not (keep_last and tm + th == 1):
        yield "scrap", (tm, th - 1, gm, gh, scrap + TRACK_WORTH, ups)
    if gh and not (keep_last and gm + gh == 1):
        yield "scrap", (tm, th, gm, gh - 1, scrap + GUN_WORTH, ups)
    lacking = needs_first and (no_track or no_gun)
    # Bought back up to what the machine started with: two tracks, one cannon.
    if tm + th < 2 and tm < 2 and scrap >= TRACK_PRICE and (not lacking or no_track):
        yield "buy", (tm + 1, th, gm, gh, scrap - TRACK_PRICE, ups)
    if no_gun and scrap >= GUN_PRICE and (not lacking or no_gun):
        yield "buy", (tm, th, 1, gh, scrap - GUN_PRICE, ups)
    if ups < MAX_UPGRADES and scrap >= UPGRADE and not lacking:
        yield "upgrade", (tm, th, gm, gh, scrap - UPGRADE, ups + 1)
    stored_tracks, stored_guns = th, gh
    if count_scrappable_only and keep_last:
        stored_tracks = th if tm else max(th - 1, 0)
        stored_guns = gh if gm else max(gh - 1, 0)
    price = price_of_lack(state)
    held = scrap + stored_tracks * TRACK_WORTH + stored_guns * GUN_WORTH
    if price and held < price:
        yield "free", (1 if no_track else tm, th, 1 if no_gun else gm, gh, 0, ups)


def search(start, rules):
    """(gains too much, dodges the price) from one start state."""
    seen, todo = {start}, [start]
    best = owned(start)
    while todo:
        for _, state in moves(todo.pop(), *rules):
            if state not in seen:
                seen.add(state)
                todo.append(state)
                best = max(best, owned(state))
    gain = best - owned(start) > TRACK_WORTH + GUN_WORTH
    could_pay = 0 < price_of_lack(start) <= start[4]
    return gain, could_pay and best > owned(start)


def is_blocked(state, rules):
    short = state[0] + state[1] == 0 or state[2] + state[3] == 0
    return short and all(kind in ("mount", "off") for kind, _ in moves(state, *rules))


starts = [(tm, th, gm, gh, scrap, 0)
          for tm, th, gm, gh, scrap in product(
              range(3), range(3), range(3), range(2), range(0, 97, 6))
          if tm + th <= 3]

print(f"{len(starts)} start states")
for keep_last, needs_first, scrappable in (
        (False, False, False), (True, False, False), (False, True, False),
        (True, True, False), (True, True, True), (False, True, True)):
    rules = (keep_last, needs_first, scrappable)
    found = [search(s, rules) for s in starts]
    print(f"keep the last={keep_last!s:5} needs first={needs_first!s:5} "
          f"count scrappable only={scrappable!s:5}: "
          f"gain {sum(g for g, _ in found):3}, dodge {sum(d for _, d in found):3}, "
          f"blocked {sum(is_blocked(s, rules) for s in starts)}")
