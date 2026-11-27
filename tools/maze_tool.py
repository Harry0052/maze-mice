"""Lays out and checks the Maze Mice mazes (an authoring tool; the game never runs it).

    python3 tools/maze_tool.py > data/mazes.json

The first three mazes are drawn by hand below. The rest are laid out from a
seeded spanning-tree maze with a few loops, then placed and filtered against
each level's brief (size, cheese, hazards, how long and twisty the route is,
whether the hazards really have to be timed). Every candidate is solved with
the same rules as the game (scripts/game/maze_sim.gd), and the result is
frozen as data: the game's own tests and tools/maze_report.gd solve every
maze again. Re-running this script with the same seeds gives the same file.

The rules, mirrored from the game: the mouse moves one cell at a time,
up/down/left/right, never through a hedge. Hazards move one step each time
the mouse does. A yarn ball rolls back and forth along its track; a pounce
toy pops up for `up` steps, then hides for `down`. The mouse is caught if it
steps onto a yarn ball or a popped-up toy, or swaps cells with a yarn ball.
"""
import json
import random
import sys
from collections import deque
from math import gcd

DIRS = {"U": (0, -1), "D": (0, 1), "L": (-1, 0), "R": (1, 0)}


class Maze:
    def __init__(self, rows, yarn=(), pounce=()):
        self.rows = rows
        self.h = len(rows)
        self.w = len(rows[0])
        self.yarn = [dict(y) for y in yarn]
        self.pounce = [dict(p) for p in pounce]
        self.cheese = []
        self.goodies = []
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == "S":
                    self.start = (x, y)
                elif ch == "E":
                    self.exit = (x, y)
                elif ch == "C":
                    self.cheese.append((x, y))
                elif ch == "g":
                    self.goodies.append((x, y))

    def open(self, c):
        x, y = c
        return 0 <= x < self.w and 0 <= y < self.h and self.rows[y][x] != "#"

    def yarn_at(self, i, t):
        track = self.yarn[i]["track"]
        n = len(track)
        if n < 2:
            return tuple(track[0])
        p = 2 * (n - 1)
        k = (t + self.yarn[i].get("offset", 0)) % p
        if k >= n:
            k = p - k
        return tuple(track[k])

    def pounce_up(self, i, t):
        p = self.pounce[i]
        return (t + p.get("offset", 0)) % (p["up"] + p["down"]) < p["up"]

    def period(self):
        L = 1
        for y in self.yarn:
            n = len(y["track"])
            if n >= 2:
                q = 2 * (n - 1)
                L = L * q // gcd(L, q)
        for p in self.pounce:
            q = p["up"] + p["down"]
            L = L * q // gcd(L, q)
        return L

    def caught(self, a, b, t):
        for i in range(len(self.yarn)):
            if self.yarn_at(i, t + 1) == b or (self.yarn_at(i, t) == b and self.yarn_at(i, t + 1) == a):
                return True
        for i, p in enumerate(self.pounce):
            if tuple(p["cell"]) == b and self.pounce_up(i, t + 1):
                return True
        return False

    def dead_end(self, c):
        return sum(1 for dx, dy in DIRS.values() if self.open((c[0] + dx, c[1] + dy))) <= 1

    def solve(self, goodies=False, hazards=True, natural=True):
        """Shortest move string reaching the exit with every cheese (and every goodie), or None.
        natural: no turning back on the spot, except at a dead end or where something was just picked up."""
        L = self.period() if hazards else 1
        targets = self.cheese + (self.goodies if goodies else [])
        full = (1 << len(targets)) - 1
        start = (self.start, 0, 0, "")
        prev = {start: None}
        q = deque([start])
        back = {"U": "D", "D": "U", "L": "R", "R": "L"}
        while q:
            st = q.popleft()
            pos, tm, mask, last = st
            if pos == self.exit and mask == full:
                out = []
                while prev[st] is not None:
                    st, mv = prev[st]
                    out.append(mv)
                return "".join(reversed(out))
            for mv, (dx, dy) in DIRS.items():
                b = (pos[0] + dx, pos[1] + dy)
                if not self.open(b):
                    continue
                if natural and last and mv == back[last] and not self.dead_end(pos) and pos not in targets:
                    continue
                if hazards and self.caught(pos, b, tm):
                    continue
                m2 = mask
                if b in targets:
                    m2 |= 1 << targets.index(b)
                ns = (b, (tm + 1) % L, m2, mv)
                if ns not in prev:
                    prev[ns] = (st, mv)
                    q.append(ns)
        return None

    def turns(self, moves):
        return sum(1 for i in range(1, len(moves)) if moves[i] != moves[i - 1])

    def json(self, lid, name, world):
        sol = self.solve()
        full = self.solve(goodies=True)
        return {"id": lid, "name": name, "world": world, "map": self.rows,
                "yarn": self.yarn, "pounce": self.pounce, "solution": sol, "full": full}


# ---- generated mazes ---------------------------------------------------------------------------

def carve(w, h, loops, rng):
    g = [["#"] * w for _ in range(h)]
    rooms = [(x, y) for y in range(0, h, 2) for x in range(0, w, 2)]
    start = rng.choice(rooms)
    g[start[1]][start[0]] = "."
    stack = [start]
    seen = {start}
    while stack:
        x, y = stack[-1]
        nb = [(x + dx * 2, y + dy * 2, dx, dy) for dx, dy in DIRS.values() if (x + dx * 2, y + dy * 2) in rooms and (x + dx * 2, y + dy * 2) not in seen]
        if not nb:
            stack.pop()
            continue
        nx, ny, dx, dy = rng.choice(nb)
        g[y + dy][x + dx] = "."
        g[ny][nx] = "."
        seen.add((nx, ny))
        stack.append((nx, ny))
    walls = [(x, y) for y in range(h) for x in range(w) if g[y][x] == "#" and ((x % 2 == 1 and y % 2 == 0) or (x % 2 == 0 and y % 2 == 1))]
    rng.shuffle(walls)
    for (x, y) in walls[:loops]:
        g[y][x] = "."
    return g


def bfs_dist(g, w, h, s):
    d = {s: 0}
    q = deque([s])
    while q:
        x, y = q.popleft()
        for dx, dy in DIRS.values():
            n = (x + dx, y + dy)
            if 0 <= n[0] < w and 0 <= n[1] < h and g[n[1]][n[0]] != "#" and n not in d:
                d[n] = d[(x, y)] + 1
                q.append(n)
    return d


def straight_runs(g, w, h, length):
    runs = []
    for y in range(h):
        for x in range(w):
            for dx, dy in ((1, 0), (0, 1)):
                cells = [(x + dx * k, y + dy * k) for k in range(length)]
                if all(0 <= cx < w and 0 <= cy < h and g[cy][cx] != "#" for cx, cy in cells):
                    runs.append(cells)
    return runs


def generate(spec, seed):
    rng = random.Random(seed)
    w, h = spec["size"]
    for attempt in range(4000):
        g = carve(w, h, spec["loops"], rng)
        opens = [(x, y) for y in range(h) for x in range(w) if g[y][x] != "#"]
        s = rng.choice([c for c in opens if c[0] % 2 == 0 and c[1] % 2 == 0])
        d = bfs_dist(g, w, h, s)
        far = max(d.values())
        e = rng.choice([c for c, v in d.items() if v >= far - 1])
        de = bfs_dist(g, w, h, e)
        free = [c for c in opens if c not in (s, e) and d[c] >= 2 and de[c] >= 1]
        if len(free) < spec["cheese"] + 2 + 6:
            continue
        rng.shuffle(free)
        cheese = free[:spec["cheese"]]
        goodies = free[spec["cheese"]:spec["cheese"] + 2]
        rows = []
        for y in range(h):
            r = ""
            for x in range(w):
                c = (x, y)
                r += "S" if c == s else "E" if c == e else "C" if c in cheese else "g" if c in goodies else g[y][x]
            rows.append(r)
        yarn = []
        busy = {s, e}
        runs = straight_runs(g, w, h, spec.get("yarn_len", 3))
        rng.shuffle(runs)
        for run in runs:
            if len(yarn) >= spec["yarn"]:
                break
            if any(c in busy for c in run):
                continue
            yarn.append({"track": [list(c) for c in run], "offset": rng.randint(0, 2 * (len(run) - 1) - 1)})
            busy.update(run)
        if len(yarn) < spec["yarn"]:
            continue
        pounce = []
        cand = [c for c in opens if c not in busy and c not in cheese and c not in goodies and d[c] >= 2 and de[c] >= 2]
        rng.shuffle(cand)
        for c in cand[:spec["pounce"]]:
            pounce.append({"cell": list(c), "up": 2, "down": 2, "offset": rng.randint(0, 3)})
            busy.add(c)
        if len(pounce) < spec["pounce"]:
            continue
        m = Maze(rows, yarn, pounce)
        sol = m.solve()
        full = m.solve(goodies=True)
        if not sol or not full:
            continue
        free_sol = m.solve(hazards=False)
        lo, hi = spec["length"]
        if not (lo <= len(sol) <= hi) or m.turns(sol) < spec["turns"]:
            continue
        if len(full) > hi + 14:
            continue
        # with hazards, the hazard-free shortest route must be caught somewhere (timing matters)
        if (spec["yarn"] or spec["pounce"]) and not caught_on(m, free_sol):
            continue
        # every goodie needs at least a small detour (otherwise it isn't a choice)
        if len(full) <= len(sol):
            continue
        return m
    raise SystemExit("no maze for %s" % spec)


def caught_on(m, moves):
    pos = m.start
    for t, mv in enumerate(moves):
        dx, dy = DIRS[mv]
        b = (pos[0] + dx, pos[1] + dy)
        if m.caught(pos, b, t):
            return True
        pos = b
    return False


HAND = [
    ("first_nibble", "First Nibble", ["##S##", "##.##", "##g##", "##C##", "#g.##", "##.##", "##E##"]),
    ("one_turn", "Round the Corner", ["#####", "#S.C#", "#g#.#", "###.#", "###.#", "##g.#", "###E#"]),
    ("two_turns", "Zig and Zag", ["#S..#", "###C#", "#g..#", "#.###", "#..g#", "###.#", "###E#"]),
]

GEN = [
    # world 1: the garden (5 x 7) - the yarn ball arrives at the end
    ("bean_rows", "Bean Rows", 1, dict(size=(5, 7), loops=2, cheese=1, yarn=0, pounce=0, length=(8, 14), turns=3)),
    ("daisy_loop", "Daisy Loop", 1, dict(size=(5, 7), loops=3, cheese=2, yarn=0, pounce=0, length=(9, 16), turns=4)),
    ("rolling_yarn", "Rolling Yarn", 1, dict(size=(5, 7), loops=3, cheese=1, yarn=1, pounce=0, length=(8, 16), turns=3, yarn_len=3)),
    # world 2: the tunnels (7 x 7) - yarn balls
    ("root_hall", "Root Hall", 2, dict(size=(7, 7), loops=3, cheese=2, yarn=1, pounce=0, length=(10, 18), turns=4, yarn_len=3)),
    ("pebble_pass", "Pebble Pass", 2, dict(size=(7, 7), loops=3, cheese=2, yarn=1, pounce=0, length=(12, 20), turns=5, yarn_len=4)),
    ("worm_way", "Worm Way", 2, dict(size=(7, 7), loops=4, cheese=2, yarn=2, pounce=0, length=(12, 22), turns=5, yarn_len=3)),
    ("mushroom_ring", "Mushroom Ring", 2, dict(size=(7, 7), loops=4, cheese=3, yarn=2, pounce=0, length=(14, 24), turns=6, yarn_len=3)),
    ("lantern_bend", "Lantern Bend", 2, dict(size=(7, 7), loops=4, cheese=2, yarn=2, pounce=0, length=(14, 24), turns=6, yarn_len=4)),
    ("deep_burrow", "Deep Burrow", 2, dict(size=(7, 7), loops=5, cheese=3, yarn=2, pounce=0, length=(16, 26), turns=7, yarn_len=4)),
    # world 3: the pantry (7 x 9) - pounce toys, then both
    ("jam_jars", "Jam Jars", 3, dict(size=(7, 9), loops=4, cheese=2, yarn=0, pounce=1, length=(14, 24), turns=5)),
    ("cracker_crossing", "Cracker Crossing", 3, dict(size=(7, 9), loops=4, cheese=2, yarn=0, pounce=2, length=(14, 26), turns=6)),
    ("teacup_turns", "Teacup Turns", 3, dict(size=(7, 9), loops=5, cheese=3, yarn=1, pounce=1, length=(16, 28), turns=7, yarn_len=3)),
    ("biscuit_tin", "Biscuit Tin", 3, dict(size=(7, 9), loops=5, cheese=3, yarn=1, pounce=2, length=(16, 30), turns=7, yarn_len=4)),
    ("spice_shelf", "Spice Shelf", 3, dict(size=(7, 9), loops=6, cheese=3, yarn=2, pounce=1, length=(18, 32), turns=8, yarn_len=3)),
    ("big_cheese", "The Big Cheese", 3, dict(size=(7, 9), loops=6, cheese=3, yarn=2, pounce=2, length=(18, 34), turns=8, yarn_len=4)),
]


def main():
    seed = int(sys.argv[1]) if len(sys.argv) > 1 else 2121
    levels = []
    for lid, name, rows in HAND:
        m = Maze(rows)
        assert m.solve() and m.solve(goodies=True), lid
        levels.append(m.json(lid, name, 1))
    for i, (lid, name, world, spec) in enumerate(GEN):
        m = generate(spec, seed * 100 + i)
        levels.append(m.json(lid, name, world))
    for lv in levels:
        print("%-18s %-3s len %2d full %2d" % (lv["id"], lv["world"], len(lv["solution"]), len(lv["full"])), file=sys.stderr)
    json.dump({"_comment": "Generated and checked by tools/maze_tool.py, then frozen; see README 'Making mazes'. Rows are y = 0 at the top. # hedge, . path, S start, E mouse hole, C cheese (needed), g strawberry (an optional star). Yarn balls roll back and forth along 'track'; pounce toys at 'cell' pop up for 'up' steps then hide for 'down'. Both move one step each time the mouse does. 'solution' is the shortest route with every cheese; 'full' also takes every strawberry.",
               "levels": levels}, sys.stdout, indent=1)
    print()


if __name__ == "__main__":
    main()
