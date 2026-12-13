# Vacation bug hunt log (Roblox code only, no Studio)

Written by the "vacation bug hunter" chat on branch `claude/vacation-fixes` (started from `claude/vacation-checks`).
Nothing here is play-tested: please test the fixes in Studio before publishing. Nothing was published.
Fixes are marked "vacation fixes" in the code.

Severity: **URGENT** = breaks the game, loses progress or lets cheaters farm; **normal** = a real bug players will hit; **small** = minor.

## Areas covered
| Run | Date | Area |
|---|---|---|
| 1 | Dec 13 | Batch 3-4: Ride (bus), minigames, Konami, Cutscenes3 / Cine / Cutscene, BuildingShapes, MapSync, Inventions Lab, CosmeticService (wardrobe, Daily Spin, meteors), EndgameService / Prestige, Brain Road. Plus the list from the earlier lost run. |

---

## Run 1 (Dec 13): newest features (Batch 3-4) + the lost run's list

How: 4 read-only reviewers in parallel + my own checks; selene (with a Roblox globals list) finds no unknown names; every changed file compiles with `luau-compile`.

### Fixed (15 bugs, one commit each)
| # | Where | What broke for the player | Severity |
|---|---|---|---|
| 1 | GainService.lua `GainService.reset` | Switching path wiped gadget recharges, so the Pigeon Launcher gave endless coins. Timers now survive a path switch. | URGENT (cheat) |
| 2 | ProjectService.lua `project_answer` / `project_step` | An invention's test day could be finished again and again during its 6 s countdown (brain cells, server-wide broadcasts, cross-server messages each time). | URGENT (cheat) |
| 3 | BrainService.lua `startPath` + LoseService.lua `switch_path` | The first-minute bonus (+10 points) stacked if you switched path several times in one second. Each run now has its own token, and switching has a 5 s wait with a friendly message. | URGENT (cheat) |
| 4 | LoseService.lua `clickbait_ignore` | "Ignore clickbait" could be spammed. Now it only counts if there were cards, max once per 2 s. | normal |
| 5 | CosmeticService.lua `cosmetic_wear` | Wardrobe said "tap again to take off" but nothing came off (`x and nil or y` bug). Tapping a worn hat/trail now removes it. | normal |
| 6 | CosmeticService.lua `start`, Main.server.lua `onPlayerAdded` | Hats, trails and the gadget hotbar were often missing after joining (character spawned before the save loaded) and vanished after the first death for early joiners. | normal |
| 7 | Config.lua `Meteors.PlayerCooldown` 3 -> 5 | Two meteor bounces within 4 s left a Lose player permanently faster. | normal |
| 8 | CosmeticService.lua + PhoneOS.lua (Daily Spin) | "Next free spin in 24h 00m" was always shown; now the real time to the reset. A network hiccup no longer uses up the button. | small |
| 9 | ClientMain.client.lua | Tapping the Brain Road strip said "⛔ Not available". | normal |
| 10 | Cine.lua `fov` / `finish`, Cutscene.lua | Skipping a cutscene during a zoom left the camera zoomed in for the rest of the session; a Brain Road pop-up during a conversation snapped the conversation camera away; the HUD could stay hidden; a blocked cutscene dropped what should happen after it; camera could aim at the old body after a respawn. | normal |
| 11 | Ride.lua | A bus ride cut short (death, another cutscene) left the bus parked with its engine sound forever; after a ride you kept walking for seconds (the "walk to the door" order was never cancelled). | normal |
| 12 | MinigameService.lua `mg_go` | Reading a minigame's start screen for over a minute made the round an automatic "too late" fail. | normal |
| 13 | SpaceService.lua + EndgameService.lua + Main | Leaving within 4 s of picking your World's Smartest title lost the ending's coins, Prestige and trophy forever. Reward is now given at once; only the party screen waits. | normal |
| 14 | Client/InventionLab.lua, Services/InventionLab.lua, GainService `invention_choose` | Phone taps in the Lab aimed too high (wrong screen maths); the "tap to look" hint was hidden behind the arrival cutscene; a second build within 30 s silently gave nothing (now says "cooling down"); an unknown Eureka choice crashed after wiping your choices. | normal |
| 15 | BuildingShapes.lua, LowGraphics.lua | Building shapes never appeared if the town loaded after the first look update; Low detail mode slowly filled memory with old effects. | small |

### Written up only (bigger or a design choice)
| Where | What happens | Severity | Suggested |
|---|---|---|---|
| MinigameService.lua `mg_finish` + GainService job bonus, GeniusService job pay | A cheating client can wait out the round and send the highest allowed score: e.g. Scan & bag 37 instead of 6, so about +31 bonus coins a round (Genius jobs pay per point too). Normal kids are not affected. | normal (cheat) | Cap the paid score near the goal: `score = math.min(score, round.pass + ceil(AutoFinishDelay * maxPerSecond) + 1)`. Not done: some games might allow real scores above the goal; needs a Studio check. |
| Minigames.lua ~line 1737 | Phone landscape (844x390): 10 older games (scan, colors, pipes, files, grade, xray, order, dash, dishes, serve) use a fixed 260 px play area, so their bottom buttons are below the fold during a timed round. | normal | Shrink the play area on phones like the batch-3 games, then check each game in the Studio phone emulator. |
| GainService.lua `ride_skip` | The free bus + Skip is a free instant teleport every 10 s, which makes the paid Hoppr pointless. | small (design) | Only allow Skip after boarding. |
| Ride.lua | Bus door jitters when you get off (from the lost run; not confirmed in code). | small | Check in Studio. |
| PhoneOS.lua Daily Spin wheel | 12 equal slices, 3 of them legendary (looks like 25%), but the real and shown odds are 10%. The text is honest and the spin is free, but the picture misleads. | small | Size slices by odds, or show per-item odds. |
| MapSync.lua ~285 | Every look change walks ~19k parts (1500 per frame, ~13 frames of work), also in Low detail. | small (phone lag) | Smaller batches, or skip in Low detail. |
| PhoneOS.lua Brain Road | GO as an animal closes the screen and does nothing. | small | Add a toast "use the 🐾 menu". |
| Balance | The chaos ending is a much faster Prestige/coin loop than the smart ending (same 1,000 coins). | design | Already noted in CHECKS.md. |
