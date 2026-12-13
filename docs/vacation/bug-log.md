# Vacation bug hunt log (Roblox code only, no Studio)

Written by the "vacation bug hunter" chat on branch `claude/vacation-fixes` (started from `claude/vacation-checks`).
Nothing here is play-tested: please test the fixes in Studio before publishing. Nothing was published.
Fixes are marked "vacation fixes" in the code.

Severity: **URGENT** = breaks the game, loses progress or lets cheaters farm; **normal** = a real bug players will hit; **small** = minor.

## Areas covered
| Run | Date | Area |
|---|---|---|
| 1 | Dec 13 | Batch 3-4: Ride (bus), minigames, Konami, Cutscenes3 / Cine / Cutscene, BuildingShapes, MapSync, Inventions Lab, CosmeticService (wardrobe, Daily Spin, meteors), EndgameService / Prestige, Brain Road. Plus the list from the earlier lost run. |
| 2 | Dec 13 | Every server service: jobs/shifts/school/bank, brain cells + animals + Golden Brains, social/shops/homes/pets/quests/events/boards, castle/space/horror/machines/conversations/Life Pack/weather/genius. |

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

---

## Run 2 (Dec 13): every server service

(Paused ~6 hours by the usage limit, then finished.) 4 read-only reviewers + my own checks. Every changed file compiles.

### Fixed (11 commits)
| # | Where | What broke for the player | Severity |
|---|---|---|---|
| 1 | LifeStageService.lua `applyBody` | **Animals grew back to human size after every respawn** (reset, fall, school catch): the Life Pack code scaled everyone to 1. | URGENT |
| 2 | LoseService.lua `death` | The death ending's delayed kill (24 s) also killed the NEXT run's character if the kid skipped the ending and pressed "Do it again" / "come back smart" quickly (plus a fake "fell over" embarrassment). | normal |
| 3 | Main.server.lua | Hats and hair that finished loading late poked through animal bodies. | normal |
| 4 | SocialService.lua `social_join` / `sued_accept` / end of session | Two players could farm ~2.5 brain points a second with Vs activities (debates end in ~2 s). Now a 20 s break between activities. "Accept being sued" could be called any time and start a 2nd paid activity at once. | URGENT (cheat) |
| 5 | AdoptService.lua | One human could end up owning two animal players (two asks answered yes). | small |
| 6 | SocialService.lua `exp_answer` | A scientist and an animal friend could farm ~1,000 coins an hour from lab experiments. Now paid once per 5 min per pair. | normal (cheat) |
| 7 | ConversationService.lua `conv_pick` | Replaying the same conversation paid each choice's brain points in full (~3× the Library). Repeats within the cool-down now give the same reduced amount as the end reward. | normal (cheat) |
| 8 | LifeService.lua + Main + LifeStageService + GainService | After switching path / a new life you **stayed clocked in**: couldn't clock in at the new job, the wage loop paid without a clock-in, and the payslip counted all coins since. The old "WORK HERE" marker also stayed forever. | normal |
| 9 | WorldService.lua + Client/RoomGuide.lua | **User report "even at a restaurant it says it's your workplace"**: every restaurant's work desk was shown to every player with a ring and "📍 Work: Pizza Kitchen". Now only shown to people with that job (restaurant workers see all restaurants). Note: the Work prompt (range 12) may still overlap the "Eat here" spot; if pressing E still says "This isn't your workplace", lower its range to ~7 in `workplace()`. | normal |
| 10 | LifeStageService.lua + BrainService.lua | Life Pack babies (speed 8) and grandparents (12) went back to full speed after any brain change. | normal |
| 11 | Main.server.lua | Invented machines missing from the hotbar after joining (same "save not loaded yet" problem as run 1's gadgets). | normal |
| 12 | BoardService, PetFriendService, HomeService | A failed name lookup showed "?" on the plaza boards forever; two small per-player leaks. | small |

### Written up only
| Where | What happens | Severity | Suggested |
|---|---|---|---|
| QuestService.lua:~140 | Daily quests (and the all-done bonus) reset when you switch path on the same day, so quest coins can be earned twice a day. | small | Only reset on a new day. |
| EventService.lua | Leaving between life-event steps loses the event for good (invite already cleared). | small | On leave, put the invite back. |
| HomeService.lua:30-40 | Home slots are never reused: in a long server each new player's home is built 120 studs further out, forever. A visitor can also fall out when a home is rebuilt bigger/smaller. | small | Reuse free slots; move visitors to the lobby on rebuild. |
| ConversationService.lua:~91 | Two quick triggers can start two conversations at once (a wait between the check and the save). | small | Placeholder session before `Rooms.standUp`. |
| WeatherService.lua:~306 | Halloween pumpkins only appear if the server started during spooky week, and never go away. | small | Add/remove them when the season changes. |
| BrainService.lua:302 | The dead "Rock" keeps walking at normal speed behind the death screen. | small | Speed 0 at 0 cells. |
| AnimalLifeService.lua:44-57 | The animal climb bar counts hidden secret stages (wrong progress, shows the secret tardigrade icon). | small | Skip secret stages when they're off. |
| DumbWorldService.lua | The dead Rock counts as an animal for the ball pit; the pit exit always sends to the Lose side; tiny leak. | small | — |
| AnimalForms | Octopus, tardigrade and microbe have no animal body, so the human avatar shows again (small) for those stages. | check | Intended? |
| LifeService payslip | "Wages" count every coin gained during the shift (quests, bank…). Display only. | small | Track shift pay separately. |
| Castle/Space/Machine | A few tiny per-player tables never cleared. | small | — |
