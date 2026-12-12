# Balance, round 2: exact new numbers (Dec 12)

**In short:** all the new numbers are ready in `Config.Balance` (Config.lua), but they are **switched OFF**: the live values keep the game exactly as it is today. To try the new balance, copy the "proposed" value from the comment next to each line, then play-test in Studio.

| Setting (`Config.Balance`) | Live (today) | Proposed | Why |
|---|---|---|---|
| `LibraryCooldown` | 0 | **15** s | No wait + only 8 facts = smart ending in 12 min by tapping quiz answers |
| `LibraryRepeatFactor` | 1 | **0.5** | A fact you already answered right this session gives half points |
| `TheaterCooldown` | 0 | **15** s | Same problem in the Jack B Movies theater |
| `LoseJobMult` | 1 | **3** | Lose joke jobs gave 1–1.5 points; scrolling gives ~20× more |
| `AnimalLose` | {} (off) | **×2 below 1M cells, ×1.5 below 2B (Dog)** | The animal half of the Lose path was ~70 of 85 minutes |
| `ComebackStartCells` | 1 | **50e9** (just above "barely human") | "Come back smart" took ~2 hours, more than twice a fresh Gain run |

**Also done (live now):** the Library has **52 facts** instead of 8 (44 new kid-friendly science and animal facts in `Content.Library`). That's content, not a balance change, and it makes repeat answers rarer.

**What the proposal does (normal kid):**
- Gain: smart ending about 55 min (was 48). The Library spammer drops from 13 min to 40 min, so jobs are the best way again.
- Lose: chaos ending about 47 min (was 86). Both paths now take about the same time.
- Come back smart: 78 min (was 113).
- Fast spammers on the Lose path get a bit faster (scroller 16 min, was 25). That's acceptable because the 2 s anti-cheat cooldown stops scripts.

How the code uses them:
- `GainService.lua`: library_get/library_answer and theater_get (cooldown, repeat factor). With the live values nothing changes.
- `LoseJobService.lua`: the Lose job payout × `LoseJobMult`.
- `BrainService.lose`: the Lose-path loss × the first matching `AnimalLose` step.
- `BrainService.startPath`: the comeback start cells.

Note: Focus Goggles still set a Library answer to 4 points, even for a repeated fact.

Re-run with `python3 docs/vacation/balance_sim.py` (or `--table` for the tables below).

## Before / after (minutes of play, simulated)

**GAIN - Library spammer (only the Library)**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| job: chef | 0.0 | 0.0 |
| IQ 100 | 1.4 | 2.8 |
| IQ 120 | 4.0 | 9.0 |
| IQ 140 | 6.6 | 16.5 |
| Genius Crossroads opens (IQ 140 or ladder top) | 6.6 | 16.5 |
| Astronaut (IQ 160) | 8.8 | 24.5 |
| World's Smartest = smart ending (IQ 200) | 12.9 | 39.8 |
| (coins earned) | 0 | 0 |

**GAIN - Worker (only job shifts, ~30 s per shift)**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| job: chef | 0.0 | 0.0 |
| IQ 100 | 4.0 | 4.0 |
| top of a ladder (chef) | 11.0 | 11.0 |
| Genius Crossroads opens (IQ 140 or ladder top) | 11.0 | 11.0 |
| job: lawyer | 11.0 | 11.0 |
| IQ 120 | 14.5 | 14.5 |
| top of a ladder (lawyer) | 21.0 | 21.0 |
| IQ 140 | 21.0 | 21.0 |
| job: scientist | 21.0 | 21.0 |
| Astronaut (IQ 160) | 28.0 | 28.0 |
| top of a ladder (scientist) | 32.0 | 32.0 |
| World's Smartest = smart ending (IQ 200) | 43.0 | 43.0 |
| (coins earned) | 4494 | 4494 |

**GAIN - Normal kid (jobs + some Library, 70% active)**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| job: chef | 0.0 | 0.0 |
| IQ 100 | 6.8 | 6.4 |
| top of a ladder (chef) | 13.7 | 14.3 |
| Genius Crossroads opens (IQ 140 or ladder top) | 13.7 | 14.3 |
| job: lawyer | 13.7 | 14.3 |
| IQ 120 | 16.2 | 16.8 |
| IQ 140 | 23.2 | 27.1 |
| top of a ladder (lawyer) | 30.2 | 30.4 |
| job: scientist | 30.2 | 30.4 |
| Astronaut (IQ 160) | 31.2 | 37.3 |
| top of a ladder (scientist) | 44.0 | 45.1 |
| World's Smartest = smart ending (IQ 200) | 48.1 | 54.6 |
| (coins earned) | 3094 | 3594 |

**GAIN - Come back smart after dying (normal kid)**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| job: sweeper | 0.0 | 0.0 |
| top of a ladder (sweeper) | 13.7 | 14.3 |
| Genius Crossroads opens (IQ 140 or ladder top) | 13.7 | 14.3 |
| job: cashier | 56.0 | 14.8 |
| IQ 100 | 69.9 | 29.9 |
| top of a ladder (cashier) | 72.8 | 30.4 |
| job: engineer | 72.8 | - |
| IQ 120 | 79.2 | 40.5 |
| IQ 140 | 88.5 | 49.8 |
| top of a ladder (engineer) | 89.3 | - |
| job: scientist | 89.3 | 45.1 |
| Astronaut (IQ 160) | 96.6 | 60.5 |
| top of a ladder (scientist) | 106.2 | 60.5 |
| World's Smartest = smart ending (IQ 200) | 113.1 | 78.0 |
| (coins earned) | 4130 | 4462 |
| job: professor | - | 30.4 |
| top of a ladder (professor) | - | 45.1 |

**LOSE - Fast scroller**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| Barely Human (45B) | 0.7 | 0.7 |
| Dog | 4.1 | 4.1 |
| Octopus | 5.6 | 5.1 |
| Mouse | 7.7 | 6.6 |
| Honeybee | 12.4 | 9.5 |
| Fruit Fly | 14.6 | 10.6 |
| Worm | 21.5 | 14.1 |
| Rock = chaos ending | 24.7 | 15.7 |

**LOSE - Dumb comment poster**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| Barely Human (45B) | 0.5 | 0.5 |
| Dog | 3.2 | 3.2 |
| Octopus | 4.3 | 3.9 |
| Mouse | 6.0 | 4.8 |
| Honeybee | 9.6 | 7.4 |
| Fruit Fly | 11.6 | 8.1 |
| Worm | 17.1 | 10.6 |
| Rock = chaos ending | 19.9 | 11.9 |

**LOSE - Normal kid (mixed)**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| Barely Human (45B) | 2.7 | 2.2 |
| Dog | 13.8 | 11.9 |
| Octopus | 19.5 | 15.1 |
| Mouse | 28.8 | 19.1 |
| Honeybee | 46.2 | 28.6 |
| Fruit Fly | 53.2 | 31.8 |
| Worm | 75.7 | 42.5 |
| Rock = chaos ending | 85.8 | 46.7 |

**LOSE - Only the Lose joke jobs**

| Milestone | Now (min) | Proposed (min) |
|---|---|---|
| Barely Human (45B) | 5.8 | 3.5 |
| Dog | 29.2 | 17.5 |
| Octopus | 39.7 | 21.6 |
| Mouse | 54.8 | 27.4 |
| Honeybee | 86.3 | 39.1 |
| Fruit Fly | 102.7 | 43.2 |
| Worm | 148.2 | 56.0 |
| Rock = chaos ending | 170.3 | 63.0 |
