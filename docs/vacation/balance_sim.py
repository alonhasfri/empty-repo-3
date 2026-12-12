#!/usr/bin/env python3
"""Balance simulator for "Lose/Gain a Brain Cell" (Roblox 1.9.8).

Copies the brain-cell maths from roblox/src (Config.lua, Brain.lua, BrainService.gain/lose,
GainService, LoseService) and plays different kinds of players second by second.
Run:  python3 docs/vacation/balance_sim.py
Nothing here talks to Roblox; it only prints a table of "minutes to reach each milestone".
If Config.lua numbers change, update the CONFIG block below.
"""
import math
import random

# ---------------- CONFIG (copied from Config.lua, 1.9.8) ----------------
AVG = 86e9
PER_SD = 8e9
GAIN_START = 78e9
LOSE_START = 86e9
GAIN_RATE = 0.002
LOSE_RATE = 0.022
MIN_LOSS = 1
MAX_CELLS = 1e15
GAIN_MULTS = [(1e6, 999), (1e9, 100), (50e9, 10), (86e9, 2), (110e9, 1.1), (140e9, 1.01), (math.inf, 999)]
XP_NEED = [0, 4, 10, 18]
START_IQ, IQ_PER_LEVEL, TOP_BONUS = -14, 7, 1
JOB_POINTS = 2.5          # Config.Minigames.JobBrainPoints
LIBRARY_POINTS = 2        # GainService library_answer
LIBRARY_READ = 4          # Config.LibraryReadSeconds
GOLDEN_POINTS = 3         # Config.FunFixes2.GoldenPoints, every 60-90 s
EVENT_POINTS = 3          # ChoicePoints 1 + MinigamePoints 2, every 300-480 s (first after 120 s)
JOBS = [  # id, minIQ, coinsPerMinute  (Content.Jobs, the Gain path)
    ("cashier", 75, 4), ("courier", 80, 5), ("server", 85, 6), ("office", 90, 6), ("chef", 95, 8),
    ("teacher", 105, 9), ("professor", 115, 12), ("engineer", 118, 13), ("doctor", 120, 14),
    ("lawyer", 125, 15), ("scientist", 135, 20),
]
COMEBACK_JOBS = [("janitor", -999, 2), ("sweeper", -999, 3)]  # comebackOnly jobs
# Config.Balance switches (vacation checks). LIVE = today's game, PROPOSED = the suggested new numbers.
LIVE = dict(LibraryCooldown=0, LibraryRepeatFactor=1, LibraryFacts=8, LoseJobMult=1, AnimalLose=[], ComebackStartCells=1)
PROPOSED = dict(LibraryCooldown=15, LibraryRepeatFactor=0.5, LibraryFacts=52, LoseJobMult=3,
                AnimalLose=[(1e6, 2), (2e9, 1.5)], ComebackStartCells=50e9)
BAL = dict(LIVE)
STAGES = [  # Lose path milestones (Brain.Stages max cells)
    ("Barely Human (45B)", 45e9), ("Dog", 2e9), ("Octopus", 500e6), ("Mouse", 70e6),
    ("Honeybee", 1e6), ("Fruit Fly", 140000), ("Worm", 302), ("Rock = chaos ending", 0),
]


def iq(c):
    if c <= 140e9:
        return 100 + 15 * (c - AVG) / PER_SD
    return 100 + 15 * 54 / 8 + math.log(c / 140e9) / math.log(1e12 / 140e9)


def cells_for_iq(q):
    return AVG + (q - 100) / 15 * PER_SD


def gain_mult(c):
    for below, m in GAIN_MULTS:
        if c < below:
            return m
    return 1


def gain(c, pts):  # BrainService.gain on the Gain path
    return min(MAX_CELLS, c + max(1, c * GAIN_RATE) * gain_mult(c) * pts)


def lose(c, pts):  # BrainService.lose on the Lose path
    amt = max(c * LOSE_RATE * pts, MIN_LOSS * pts)
    for below, m in BAL["AnimalLose"]:
        if c < below:
            amt *= m
            break
    return max(0.0, c - min(c, amt))


def level_iq(min_iq, lvl):
    return min_iq + START_IQ + (lvl - 1) * IQ_PER_LEVEL + (TOP_BONUS if lvl == 4 else 0)


# ---------------- GAIN players ----------------
def sim_gain(name, start, library_share, job_cycle, active=1.0, success=0.85, limit_min=600, seed=1, comeback=False):
    """library_share: share of active time spent in the Library (rest = job shifts).
    job_cycle: seconds per job shift (minigame + start/result screens + walking)."""
    rnd = random.Random(seed)
    c, t = start, 0.0
    hits = {}
    job, lvl, xp, coins = None, 1, 0, 0
    next_golden, next_event = 75, 120
    seen = set()
    ms = [(f"IQ {q}", cells_for_iq(q)) for q in (100, 120, 140)] + [
        ("Astronaut (IQ 160)", cells_for_iq(160)), ("World's Smartest = smart ending (IQ 200)", cells_for_iq(200))]

    def mark(key):
        hits.setdefault(key, t / 60)

    while t < limit_min * 60:
        # take the best job you qualify for (level 1 needs minIQ + StartIQ); a new job restarts the ladder
        best = None
        for jid, miq, cpm in (COMEBACK_JOBS + JOBS if comeback else JOBS):
            if iq(c) >= level_iq(miq, 1):
                best = (jid, miq, cpm)
        if best and (job is None or (best[0] != job[0] and lvl == 4)):
            job, lvl, xp = best, 1, 0
            mark(f"job: {best[0]}")
        if rnd.random() > active:  # idle / walking / chatting
            t += 10
        elif rnd.random() < library_share:
            t += max(LIBRARY_READ + 2, BAL["LibraryCooldown"])
            if rnd.random() < 0.95:
                fact = rnd.randrange(BAL["LibraryFacts"])
                c = gain(c, LIBRARY_POINTS * (BAL["LibraryRepeatFactor"] if fact in seen else 1))
                seen.add(fact)
        elif job:
            t += job_cycle
            if rnd.random() < success:
                c = gain(c, JOB_POINTS)
                xp += 1
                coins += job[2] * 2 * (1 + (lvl - 1) * 0.5)
                if lvl < 4 and xp >= XP_NEED[lvl] and iq(c) >= level_iq(job[1], lvl + 1):
                    lvl += 1
                    if lvl == 4:
                        mark(f"top of a ladder ({job[0]})")
        else:
            t += 10
        if t >= next_golden:
            next_golden += rnd.uniform(60, 90)
            if rnd.random() < 0.5 * active:
                c = gain(c, GOLDEN_POINTS)
        if t >= next_event:
            next_event += rnd.uniform(300, 480)
            if rnd.random() < active:
                c = gain(c, EVENT_POINTS)
        for k, v in ms:
            if c >= v:
                mark(k)
        if iq(c) >= 140 or lvl == 4:
            mark("Genius Crossroads opens (IQ 140 or ladder top)")
        if c >= cells_for_iq(200):
            break
    hits["(coins earned)"] = int(coins)
    return name, hits


# ---------------- LOSE players ----------------
def sim_lose(name, mode, limit_min=600, seed=2):
    rnd = random.Random(seed)
    c, t, emb = LOSE_START, 0.0, 0.0
    hits = {}
    next_golden, next_reading = 75, 35
    while t < limit_min * 60 and c > 0:
        dt = 0
        if emb >= 50:  # hide behind a bush (Config.Embarrassment)
            dt = 10
            emb = 0
        elif mode == "scroll":  # swipe as fast as allowed: 0.25 pts every 0.25 s (kid ~2.5 swipes/s)
            dt = 0.4
            c = lose(c, 0.25)
        elif mode == "comments":  # pick 5 dumbest words (dumb 4) and post: 1 + 20/3 pts, ~8 s per post
            dt = 8
            c = lose(c, 1 + 20 / 3)
            if rnd.random() < 0.5:
                emb += 40  # viral
        elif mode == "lose_jobs":  # only the Lose joke jobs (1-1.5 pts per ~35 s round)
            dt = 35
            c = lose(c, 1.2 * BAL["LoseJobMult"])
        elif mode == "mixed":  # a normal kid: jobs, apps, clickbait, a bit of scrolling
            r = rnd.random()
            if r < 0.3:
                dt = 35; c = lose(c, 1.2 * BAL["LoseJobMult"])
            elif r < 0.55:
                dt = 15; c = lose(c, 3); emb += 8  # clickbait
            elif r < 0.75:
                dt = 10; c = lose(c, 1 + 8 / 3)  # a casual comment
            else:
                dt = 10; [c := lose(c, 0.25) for _ in range(8)]  # a few swipes
        t += dt
        emb = max(0, emb - 0.5 * dt)
        if t >= next_golden:
            next_golden += rnd.uniform(60, 90)
            if rnd.random() < 0.5:
                c = lose(c, GOLDEN_POINTS)
        if t >= next_reading:  # skip the reading pop-up
            next_reading += rnd.uniform(25, 45)
            c = lose(c, 1.5)
        for k, v in STAGES:
            if c <= v:
                hits.setdefault(k, t / 60)
    return name, hits


def show(name, hits):
    print(f"\n== {name}")
    for k, v in hits.items():
        print(f"   {k:<52} {v:>8.1f}" if isinstance(v, float) else f"   {k:<52} {v:>8}")


def run_all():
    out = []
    out.append(sim_gain("GAIN - Library spammer (only the Library)", GAIN_START, 1.0, 30))
    out.append(sim_gain("GAIN - Worker (only job shifts, ~30 s per shift)", GAIN_START, 0.0, 30))
    out.append(sim_gain("GAIN - Normal kid (jobs + some Library, 70% active)", GAIN_START, 0.25, 32, active=0.7))
    out.append(sim_gain("GAIN - Come back smart after dying (normal kid)", BAL["ComebackStartCells"], 0.25, 32, active=0.7, comeback=True))
    out.append(sim_lose("LOSE - Fast scroller", "scroll"))
    out.append(sim_lose("LOSE - Dumb comment poster", "comments"))
    out.append(sim_lose("LOSE - Normal kid (mixed)", "mixed"))
    out.append(sim_lose("LOSE - Only the Lose joke jobs", "lose_jobs"))
    return out


if __name__ == "__main__":
    import sys
    BAL.update(LIVE)
    before = run_all()
    BAL.update(PROPOSED)
    after = run_all()
    if "--table" in sys.argv:  # markdown before/after table
        for (name, b), (_, a) in zip(before, after):
            print(f"\n**{name}**\n\n| Milestone | Now (min) | Proposed (min) |\n|---|---|---|")
            for k in list(dict.fromkeys(list(b) + list(a))):
                f = lambda v: "-" if v is None else (f"{v:.0f}" if isinstance(v, int) else f"{v:.1f}")
                print(f"| {k} | {f(b.get(k))} | {f(a.get(k))} |")
    else:
        print("Minutes of play to reach each milestone (first time). NOW = live numbers, NEW = proposed.")
        for (name, b), (_, a) in zip(before, after):
            print(f"\n== {name}")
            for k in list(dict.fromkeys(list(b) + list(a))):
                print(f"   {k:<52} now {str(round(b[k], 1)) if k in b else '-':>7}   new {str(round(a[k], 1)) if k in a else '-':>7}")
