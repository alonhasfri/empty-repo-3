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
| 3 | Dec 13 | Client (phone side): HUD + UI kit + ClientMain (layout maths at 844x390), PhoneOS + Stations (every screen vs its server handler), Tutorial / Conversation / Effects / BrainEnding / scenes, every other client module, and a whole-project remote-name cross-check (no mismatches). |
| 4 | Dec 13 | Saves / DataStore (every store, lock, shutdown, boards), Config/Content consistency (2,457 references and 233 text formats checked by script), and a full review of every fix from runs 1-3. |
| 5 | Dec 13-14 | Second pass, real player flows: the whole Lose path (every animal, death, Do it again, Come back smart, Prestige), the whole Gain path (jobs, promotions, Genius, space, IQ 200, Prestige), a new player's first 10 minutes, the Life Pack, and two players together. |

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

---

## Run 3 (Dec 13): client (phone side)

(Paused ~3 hours by the usage limit, then finished.) 4 read-only reviewers + my checks. Whole-project check: every remote the client calls exists on the server and vice versa. Selene: 0 errors.

### Fixed (6 commits, 21 bugs)
| # | Where | What broke for the player | Severity |
|---|---|---|---|
| 1 | Main.server.lua (after the save loads) | **Leaving before picking your World's Smartest title lost the smart ending forever** (no title, reward or party; nothing ever asked again). The picker now comes back ~8 s after rejoining. | URGENT |
| 2 | ClientMain + Effects.lua | World's Smartest reached during a conversation: the whole scene and the title picker were invisible and the camera could get stuck. It now waits for the conversation/cutscene to end, and never restores a "stuck" camera. | normal |
| 3 | Effects.lua + ClientMain (Watchdog) | The stuck-camera watchdog snapped the World's Smartest scene's camera back after 4 s. | normal |
| 4 | ClientMain `death` + Conversation.lua | The death ending started with a conversation still open (fighting cameras, Backspace still bound). | normal |
| 5 | Conversation.lua `close` | Closing a Vs scene also deleted a brand-new conversation on the server (first choice failed, scene closed). | small |
| 6 | Tutorial.lua | An unfinished tutorial never came back after a death (until rejoining); a note cut off by a path switch blocked every later "moment" note for the session. | small |
| 7 | FeedScenes.lua, Effects.lua | Lightning flashes and the shredder's ~7 Hz blinking lights ignored "Reduce flashing". | small (safety) |
| 8 | ClientMain (LoseFX) | Lose-path joke ads popped up over cutscenes, the door scene, the tutorial and the endings. | normal |
| 9 | PhoneOS.lua (Daily Spin) | **My run-1 fix didn't work** (`Remote.call` never returns nil): after the 2 s throttle or a hiccup the button said "come back tomorrow". Now only "already spun today" locks it. | normal |
| 10 | Content + LifeService + PhoneOS (Brain Bank) | **Honest money:** the bank promised "+0.5% every 10 minutes" but the server caps it at 25 coins each time. The cap is now shown. | normal |
| 11 | PhoneOS.lua wardrobe, Stations.lua Steal A | Double taps: hat on and straight off again; Steal A's second tap closed the copycat game; the copycat timer pulled the phone over other screens. | small |
| 12 | PhoneOS.lua Items | The greyed "Wait Ns" gadget button still fired and closed the backpack. | small |
| 13 | QoL.lua sprint | If the server changed your speed while sprinting, letting go left you 8 slower than normal. | normal |
| 14 | UI.lua + ClientMain (M / P keys) | Pressing M or P closed pop-ups that must stay: the death screen, a Vs round, Steal A. | normal |
| 15 | PhotoMode.lua | If the screenshot never called back, all Photo mode buttons (including Close) stayed hidden. | small |

### Written up only
| Where | What happens | Severity | Suggested |
|---|---|---|---|
| UI.lua:605 toast position | Toasts sit over the lower half of the 📱 Phone button (top-right) and eat taps meant for it. | normal | Move the toast column (e.g. left of the corner buttons) and check in Studio at 844x390. |
| Hud.lua:1096 counter position setting | "bottomright" puts the brain counter half off the top of a phone screen; "topcenter" covers the stress meter. | normal | Positions relative to screen height; check in Studio. |
| Hud.lua:76 / ~1322 | Two UIScales on the brain counter card: one of them does nothing (bounce or device scale lost). | small | Bounce `topScale` instead. |
| Config.UI.PhoneHeight 0.92 | The in-game phone runs 3-14 px past the bottom edge on 390 px tall screens. | small | 0.85. |
| Config.UI.MinTouch 44 | Many buttons are 44 px (rule says 48); GO is 50x40; conversation Leave ~93x32; tutorial quiz buttons 24-36 px tall on phones. | small | 48 and re-check layouts in Studio. |
| Hud.lua:846 | The fallback 2D door picker (only if the 3D door scene fails) is cut off at the bottom. | small | 310 px tall. |
| BrainEnding.lua / GeniusIntro.lua | If either scene errors halfway, the camera, HUD and touch controls stay off and the watchdog thinks it's still playing. | normal (rare) | Always run the cleanup (xpcall). |
| Effects.lua banCutscene | The shredder overlay is never removed if the ban fails. | small (staff) | Destroy after 8 s. |
| LifeService payslip | Wages = any coin change during the shift (a purchase makes it 0). | small | Track shift pay. |
| Stations.lua clickbait Back | Back within 2 s of another Lose action silently loses the result. | small | Return a message; keep the card open. |
| PhotoMode / Weather | Small connection leaks (one per sticker; one per holder rebuild). Rain also falls on the Moon / castle. | small | — |
| Style.lua lowGravity | Always restores normal gravity, even on the Moon. | small | Skip on the Moon. |
| NpcReact.lua, DumbSigns.lua | `workspace:GetDescendants()` every 20-30 s: hitches on phones. | small | CollectionService tags. |
| Style.lua:409/420, TownMood.lua:150-174 | Warm colours (red/yellow/pink flowers, red banners, warm lamp) in the regular/smart looks break the Dec 4 "no warm colours" rule. | design | Swap to neutral colours. |
| SelfTest.lua | A throwing check leaves the self-test stuck "running" (staff only). | small | pcall. |

---

## Run 4 (Dec 13): saves, Config/Content, and a review of my own fixes

3 reviewers. The Config/Content check loaded the real Config/Content/Badges tables and resolved all 2,457 references: no missing keys, no text-format crashes. The review of runs 1-3 found **no crashes** in my fixes, only 5 small polish points (fixed below).

### Fixed (3 commits)
| # | Where | What broke for the player | Severity |
|---|---|---|---|
| 1 | DataService.lua `save` | **A staff data wipe was undone** if the player was in another server (its next autosave wrote the whole save back). A save is now never written over a deleted key. | URGENT (Roblox rules) |
| 2 | DataService.lua `release` / `load` / BindToClose | Leaving and quickly rejoining the same server could load an older copy (up to 1-2 min of progress lost). Load now waits for your leave-save (max 20 s); shutdown waits for leave-saves too (CHECKS #4). | normal |
| 3 | DataService.lua `load` | A save lock was taken over after ~15 s while the old server could still be saving (CHECKS #3). Now only after 70 s; before that the player is asked to rejoin in a minute. | normal |
| 4 | BoardService.lua `flush` / `submitBest` | A failed leaderboard write dropped that player's weekly pay / best time for good (now retried next flush); the speedrun board could show 0:00. | small |
| 5 | ProjectService.lua `claimWorldFirst` | A failed write still awarded the world-first badge and statue (and a 2nd player could claim it later). | small |
| 6 | Content.lua:1679, :1613 | **Kid-safety text:** a grown-up calculator joke ("58008") and a real brand name ("LEGO"). Replaced. | normal |
| 7 | Content.lua:388 + GainService.lua:626 | The scientist quiz list was silently replaced by the animal-experiment text (same overwrite bug as Content.Inventions once had). It only works today because the Scientist job uses a minigame; renamed to `Content.LabQuiz`. | small (latent crash) |
| 8 | TownBoardService.lua | Town board IQ cut off decimals instead of rounding. | small |
| 9 | Review polish (my own fixes) | Meteor coin pickups were slowed for everyone by my run-1 change (back to 3 s; only the Lose speed bounce waits now); Reduce flashing showed stray ✨ instead of lightning; sprint check now tolerant of decimal speeds; "try again" / "take a break" messages instead of a silent nothing or a wrong "already spun today". | small |

### Written up only
| Where | What happens | Severity | Suggested |
|---|---|---|---|
| Badges.lua:38 `FooledYou` | "Find the April Fools rubber chicken" can't be earned: the chicken (WorldService.spawnChicken) has no prompt and nothing awards it, so the badge counter can never be completed. | small | Add a "Find" prompt on the chicken that awards it, or hide event badges from the count. |
| AdminService (wipedata) | The wipe now can't be undone (fix 1), but the player isn't kicked from the other server. | small | Publish a "BrainWipe" message so every server forgets + kicks them. |
| AdminService shutdown commands | Save twice per player during shutdown (harmless now). | small | — |
| LowGraphics.lua | My run-1 change skips everything under the camera in Low detail (also Vs stage / Konami effects, which then aren't dimmed). | small | Use a weak-key table for `saved` instead. |
| CLAUDE.md | Still says Roblox 1.7; the game is 1.9.8. | doc | Update when you're back (I don't edit it from here). |

---

## Run 5 (Dec 13-14): second pass, following real players

(Paused ~3 hours by the usage limit.) 3 reviewers each followed one player through the code from joining to the end.

### Fixed (4 commits)
| # | Where | What broke for the player | Severity |
|---|---|---|---|
| 1 | Client/Hud.lua `wantDoors` | **Life Pack babies and little kids were trapped in the 3D door scene** (no HUD, no controls): the server refuses doors under age 8, and the scene reopened after every refusal, for ~16 minutes and on every rejoin. The paid Life Pack was unplayable at the start. | URGENT |
| 2 | BrainService.lua `startPath` | Your career level carried over into every new run (Scientist level 4 at once after Prestige: top title, +150% pay), and the Genius Crossroads opened at IQ ~0 on every later Gain run (even "come back smart" from 1 cell). A new run now starts its career and Genius choice fresh; Genius story chapters are kept. | normal |
| 3 | GeniusService.lua `isOpen` | Changing to a better job (back to level 1) locked the Genius branch you had already picked until IQ 140. | normal |
| 4 | GainService.lua `job_take` | Taking a new job while clocked in kept the old shift ("Already clocked in", wages without clock-in, lost bonus). | small |
| 5 | ProjectService.lua `project_step` | An unfinished project could be continued after quitting Scientist, or on the Lose path after Prestige (gaining cells the wrong way, inventing for the whole server). | small |
| 6 | Main.server.lua `onPathReset` | Hats and trails missing after "Do it again" or switching path as an animal (until a respawn); a leftover animal-job target stayed in town and still paid as a human. | normal |
| 7 | LoseService.lua `death_again` / `death_comeback` | The chaos-ending party played under the comeback scene / during the teleport. Now 1.5 s / 7 s later. | normal |
| 8 | BrainService.lua `startPath` | The death screen showed clickbait/skip counts and embarrassing moments from earlier runs. Reset for every new run now. | small |
| 9 | LoseService.lua `switch_path` | Refused while dead (cheat-only path that skipped the ending). | small |
| 10 | LifeStageService.lua `applyBody` | Animals inside a Life Pack life still grew back to human size on respawn (run 2's fix only covered players outside a life). | normal |
| 11 | Main.server.lua (rejoin position) | Leaving from inside a home (homes are deleted when the owner leaves) put you in the empty sky on rejoin: you fell to your death ("Fell over for no reason" on Lose). Now also needs ground below. | normal |
| 12 | AdoptService.lua loop | An owner who turned into an animal kept their pet; a pet that became the dead Rock stayed adopted and kept getting treat coins. | small |

### Written up only
| Where | What happens | Severity | Suggested |
|---|---|---|---|
| Main.server.lua:121 `stationProblem`, FunService.lua:46 | Life Pack babies/kids have no path, so Kindergarten, daycare, toy store and party all say "Pick a path first": the places made for them are closed to them. | normal | Let those stations through when `data.life.on`, with a small no-path reward. |
| ClientMain.client.lua:191-206 | A brand-new player's intro flyover and the 3D door scene start together and fight over the camera. | normal | Hold the door scene until the intro ends (check in Studio). |
| AnimalLifeService.lua:61-84 | On the Lose path, the animal menu's main activity (animal jobs) climbs you back UP a form and cheers it, against the Lose goal. | normal (design) | Lose path: coins only, or point the climb bar down. |
| AdoptService.lua:118-128, SocialService exp_answer | A second adopt/experiment request replaces the first; answering the first then silently does nothing. Old pop-ups (30 s+) also fail silently. Adopt prompt shows over a dead Rock. | small | Match the asker; "That question expired" message; skip dead. |
| Client/Guide.lua:125-138 | "What do I do now?" never points at a better job, the Lab, the Launch Pad at IQ 160 or the Genius app; comeback players under IQ 75 are told to read even though Janitor/Sweeper are open. | small | Add those steps. |
| GainService.lua `eureka` | Once every gadget is invented, Eureka only gives coins (a machine card is never offered). | small | — |
