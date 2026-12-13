# Design #2: Play in 10 seconds, read later

## 1. Bottom line
Cut the first-join intro into the door pick, so a door opens, you drop into town and a big number pop lands by second 10. After that, tips are one line each and only show when you need them. A visible, first-run-only "Starter boost" makes the first unlock land at ~45 s and the Dog (Lose) or the Smart city look after the first job (Gain) by ~3 min.

**Already built (don't redo, per the CLAUDE.md rule):** the tutorial is already 3-4 steps (`Tutorial.lua` `SEQ`, batch 2 #3). Touch controls are already hidden on cards (`setTouch`). There is a 3D door scene (`DoorChoice.lua`), a goal line with ground arrows (`Guide.lua`), the path strip with GO, the Brain Road, Golden Brains and the Lose "Dog: 70%" strip. What is still wrong:
- **The intro plays before the doors.** `ClientMain.client.lua:199-205` plays `Cutscenes3.intro` (about 7 s on a phone, 9 s on PC). It ends "down behind you" on an empty plaza, and on the same update `Hud.lua:1411` opens the door scene too.
- **The game still opens on a reading card.** `gainWelcome` / `loseWelcome` is a full-screen note card with a reading timer (`Tutorial.lua:559`).
- **FirstWow is only a toast.** It comes 8 s after the pick (`Config.FirstWow.Delay`, `ClientMain:284`).
- **The "moment" notes are still big takeovers.** `flashy`, `stress` and `money` (`Tutorial.moment`) stop the game with a full-screen card.
- **The pacing is too slow.** The Dog needs about 169 Lose points from 86B (`Brain.Stages` dog max = 2e9, `Rates.LoseRate = 0.022`). Spamming the scroller tops out at 1 point a second, so a normal player becomes the Dog at 5+ min.
- **Nothing is measured.** There is no `AnalyticsService` call anywhere in `roblox/src`.

## 2. What the player sees (phone, landscape)

### Brand-new player, Gain door (second by second)
| Time | What happens |
|---|---|
| 0-1 s | The place loads straight into the sky door stage (`DoorChoice.show`). The title "LOSE A BRAIN CELL …or GAIN a brain cell?" sits on the stage as a 3D sign. Music plays. |
| 1-4 s | Two big buttons: 🤓 GET SMARTER and 🤪 GET DUMBER. If the player hasn't tapped by 6 s, both doors pulse. |
| ~4 s | Tap. The door swings open (1.1 s). |
| 5-8 s | **The dive (the big moment).** The camera falls through the door and sweeps over the smart side, then lands behind your character in the plaza, facing the Brain Tower. This is the old intro's shots 1→4, shortened to 3 s and skippable. |
| 8-9 s | You land with a thump and the town flashes into its look. **FirstWow fires now, as a real pop:** "+3.9B (+7 IQ)" by the counter, LevelUp sound, confetti. |
| 10 s | The goal line reads "🎯 Next: 📱 Cozy phone at IQ 95". A chip appears: "⚡ Starter boost ×1.25 · 3:50". |
| 12 s | **Hint** (one line, top-centre, with a bouncing arrow on ⚡ Quick Play): "⚡ Tap Quick Play for fast brain cells". Nothing pauses. |
| 15-40 s | A Quick Play round: 3 big answers, with a number pop and a ding on every right answer. |
| ~35 s | **First unlock:** IQ 95 → "UNLOCKED: 📱 Cozy phone!" (the `Cutscenes3.milestone`, 2.5 s, no camera move). |
| 45 s | Hint with an arrow on GO: "▶ GO always takes you to your next thing". GO goes to the Job Center. |
| 50-65 s | Pick Cashier from a preset list. Hint: "💼 Go to the job's building to work. GO takes you there." |
| 75 s | **A guaranteed first Golden Brain** appears 25 studs ahead, on your route. Hint: "✨ A Golden Brain! Walk into it". It gives a pop and +15 coins. |
| 85-130 s | **The first job round** (Scan & bag, about 40 s). Pay pop: coins and brain. |
| ~130 s | IQ 100 → "UNLOCKED: 🏙 Smart city look!" The town re-skins around you (`Style` already swaps it on the look change). **This is the first new look.** |
| 150-180 s | The goal line moves on to "📲 Real phone at IQ 120". The boost chip ends with: "Starter boost over. You're on your own now! 💪". The first life-event invite comes at 200 s. |

### Brand-new player, Lose door
| Time | What happens |
|---|---|
| 0-8 s | Same as Gain, but through the pink door. The dive sweeps over the silly side. |
| 8-9 s | Thump. FirstWow pops "−11B (−13%)" with a boing, and the town wobbles. |
| 10 s | The strip reads "🥴 Barely Human: 40%". Chip: "🔥 Starter melt ×4 · 3:50". |
| 12 s | Hint on ⚡ Quick Play: "⚡ Quick Play: here the WRONG answer wins!" |
| 15-40 s | A Quick Play round. **First unlock at ~35 s:** Barely Human. The town turns toon / cel-shaded (style 4). This is the Lose path's first new look. |
| 45 s | The first boring text pops up (the existing practice box). Hint: "Don't read it! Tap SKIP." |
| 50 s | Hint on GO. GO opens ClickNews. Every clickbait tapped in under 10 s gives a big pop. |
| 75 s | The guaranteed Golden Brain. |
| ~90 s | The 😳 meter reaches 30 for the first time. Hint: "😳 Too embarrassed = you hide. Keep it under half." |
| 90-170 s | Clickbait, comments, Quick Play. The strip counts up: "🐶 Dog: 70%… 90%". |
| ~170 s | **"YOU ARE NOW A 🐶 DOG!"** The transform, then NEW FORM UNLOCKED and +25 coins (both already built). Hint: "🐾 Tap the paw (or F) to BARK". |

### Animals (dog, fly, worm)
No new cards. The first time you become each animal, you get a one-line hint for its power: Bark, Buzz up or Dig. The Starter boost is gone by then, except for a very fast player. Quests and the Golden Brain hint work the same way for animals.

### Returning players
No dive, no boost, no hints they have already seen. The 🆘 and GO hints can come back if a player is stuck (see H12).

## 3. Config and Content

```lua
-- Design #2: the first 3 minutes (docs/vacation/designs/2-first-10-seconds.md)
Config.Onboarding = {
	IntroBeforeDoors = false, -- false = no flyover before the doors; the dive plays after the pick instead
	DiveSeconds = 3, -- door -> plaza camera dive (0 with Reduced Motion)
	DoorPulseAfter = 6, -- doors pulse if nobody has tapped yet
	FirstWowDelay = 1, -- seconds after landing (replaces FirstWow.Delay = 8 for new runs)
	-- Starter boost: first run only, shown as a chip with a countdown, ends on its own
	StarterSeconds = 240,
	StarterMult = { Gain = 1.25, Lose = 4 }, -- Lose needs ~169 points to reach the Dog
	StarterReasons = { firstWow = true, quickplay = true, clickbait = true, comment = true, reading = true,
		golden = true, library = true, job = true, steal = true }, -- NOT "scroll": mashing stays slow
	FirstGoldenAt = 75, -- a guaranteed Golden Brain this many seconds after landing (first run only)
	FirstGoldenDist = 25,
	-- One-line hints
	HintSeconds = 5, -- on screen this long
	HintGap = 8, -- at least this many seconds between two hints
	IdleHintAfter = 8, -- no stick input this long after landing -> the "move" hint
	StuckHintAfter = 25, -- no reward and no movement -> the "GO / 🆘" hint
}
Config.Events.FirstAfter = 200 -- was 120: it landed in the middle of the first job round
```

New `Content.Hints` (preset text only):
```lua
Content.Hints = {
	move = { phone = "🕹 Move with the stick on the left", pc = "🕹 Move with WASD" },
	quickplay = { Gain = "⚡ Tap Quick Play for fast brain cells", Lose = "⚡ Quick Play: here the WRONG answer wins!" },
	go = "▶ GO always takes you to your next thing",
	skip = "Don't read it! Tap SKIP.",
	golden = "✨ A Golden Brain! Walk into it",
	job = "💼 Go to the job's building to work. GO takes you there.",
	phone = "📱 Map, Store and Settings are in your Phone",
	road = "🛣 Tap the bar to see your whole Brain Road",
	embarrass = "😳 Too embarrassed = you hide. Keep it under half.",
	stress = "😰 Stressed? Try ☕ Coffee, 😴 Nap or 🐦 Pigeons",
	flashy = "👓 Boring names = smarter glasses",
	money = { Gain = "💰 Passes never buy brain cells", Lose = "🎟 Passes make you lose MORE. Free to finish." },
	stuck = "Lost? Tap GO. Stuck? Tap 🆘",
	bark = "🐾 Tap the paw (or F) to BARK", buzz = "🪽 Tap the wings (or F) to buzz up", dig = "🕳 Tap the shovel (or F) to dig",
	starterEnd = "Starter boost over. You're on your own now! 💪",
	StarterChip = { Gain = "⚡ Starter boost ×%s · %s", Lose = "🔥 Starter melt ×%s · %s" },
}
```

**When each hint shows:**

| Hint | Shows when |
|---|---|
| H1 move | No stick input for 8 s after landing |
| H2 quickplay | 3 s after landing, if there's no reward yet |
| H3 go | After the first Quick Play round ends |
| H4 skip | The first reading pop-up (Lose) |
| H5 golden | The first Golden Brain spawns |
| H6 job | You open the Job Center for the first time |
| H7 phone | The first unlock that names the phone, or at 120 s |
| H8 road | The strip passes 50% for the first time |
| H9 embarrass | The meter reaches 30 or more for the first time |
| H10 stress | Stress reaches 40 or more |
| H11 flashy | The first pair of glasses |
| H12 money | The Store opens for the first time |
| H13 stuck | 25 s with no reward and no movement (can repeat, at most every 2 min) |
| H14 bark / buzz / dig | The first time you become each animal |

Hints H10 to H12 replace the `stress`, `flashy` and `money` full-screen moment cards. Their longer card text moves into the Tip book (see section 4).

## 4. Files that change
- **`ClientMain.client.lua:199-205`:** don't call `Cutscenes3.intro` before the doors any more. Instead, on `firstWow`, call `Hints.show` and an upgraded pop (confetti and a big number via `Hud.delta`), not a toast.
- **`Client/DoorChoice.lua`:**
  - add the 3D title sign and the pulse after 6 s;
  - after the pick (around line 300), play the new `Cutscenes3.dive(path, onDone)` instead of only gliding through the door.
- **`Client/Cutscenes3.lua`:** add `dive()`. It reuses the intro's shots 1 and 4 (one side only), lasts `DiveSeconds`, and is skippable. It ends behind the character, looking at the Brain Tower.
- **`Client/Tutorial.lua`:**
  - `SEQ` loses its `note` steps. The `go` / `phone` / `skip` steps become hints.
  - `Tutorial.moment` and `onShop` call `Hints.show` instead of `showNote`.
  - `NOTES` stays, as pages of the new **Tip book**.
  - `Tutorial.replay()` becomes **"📖 How to play (40 s)"**: 4 practice steps (Quick Play, GO, Phone, then Skip for Lose or the job for Gain). It runs as an overlay that gives no rewards and can always be skipped.
- **`Client/Stations.lua:1799`:** Settings gets two buttons: "📖 How to play (40 s)" and "📜 Tip book" (every hint and note card, readable any time). There is also a "Reset tips" button.
- **New `Client/Hints.lua`:**
  - a queue that shows one hint at a time (`HintGap`), in a top-centre pill under the `Guide` line, at 14 pt minimum;
  - an optional arrow on a `Hud.target(key)` button;
  - it never covers the jump button and never pauses the game.
- **`Client/Hud.lua`:** the Starter chip next to the counter, with a countdown.
- **`Services/BrainService.lua`:**
  - In `gain` / `lose` (lines 581, 624), add `starterMult(data, reason)` next to `castleMult(data)`.
  - In `startPath` (line 668): start the starter window, use `Onboarding.FirstWowDelay` measured from the landing (the client sends `landed`; the server caps the wait at 12 s), and log the funnel steps.
- **`Services/GoldenBrainService.lua`:** add the one guaranteed spawn at `FirstGoldenAt`.
- **`Main.server.lua:337-345`:** when restoring a saved position, keep the player facing the plaza (`CFrame.lookAt(pos, Vector3.new(0, pos.y, 0))`). This fixes "spawned facing a wall" (playtest #18).
- **New `Services/OnboardingService.lua`:** the funnel logging (section 8).

## 5. Save fields (all nil-safe)
- `settings.hintsSeen` (number bitmask, default `0`).
- `data.starterDone` (bool, default `nil`). Old saves count as already done if `data.path ~= nil` or `settings.introSeen`, so only truly new players get the boost.
- `data.onboardStep` (number, default `0`): the highest funnel step already logged.
- The starter window is runtime only (not saved). Rejoining after 4 min means no boost, which is fine.

## 6. Server checks
- The boost is applied only on the server, only for listed reasons, and only while `os.clock() < r.starterUntil`. It is never applied to `scroll`, and it still respects `gateCap`.
- The client's `landed` message only *moves FirstWow earlier*. The server fires FirstWow anyway after 12 s, at most once per run (`runStart` check, as today).
- The guaranteed Golden Brain is spawned and paid by `GoldenBrainService` (same touch checks as now).
- "How to play" practice steps send no reward events. The server ignores Quick Play and minigame results while a player is flagged `practice`.
- Funnel steps are logged from server events only (path chosen, reward received, stage reached), never from a client "I did step 5" message.

## 7. Kid-safety and Roblox policy
- **Preset text only:** every hint and chip is fixed text from `Content.Hints`.
- **Honest money (CLAUDE.md):** the boost is free, shown with its number and a timer, and can't be bought or extended. The `money` hint keeps the honest Store line, so it's never hidden.
- **Reward-driven feeds rule (Aug 2026):** the boost doesn't reward watching the feed (scroll is excluded), and clickbait stays parody news.
- **Paid random items (May 2026):** nothing random costs anything. The Golden Brain is free.
- **No jump scares:** the dive is a smooth camera move with no loud sting. With Reduced Motion it cuts straight to the plaza.
- **No invites or notifications** are sent by onboarding.
- **No romance:** none.
- **Both paths matter equally:** both doors get the same beats (big moment, pop, unlock at ~35 s, a big change by ~3 min).

## 8. Build order
1. **Doors first, dive after.** Change `ClientMain` and `DoorChoice`, add `Cutscenes3.dive`, and fix the facing direction.
   - Test: run admin `resettutorial`, clear `introSeen` from the client, then rejoin. Phone (iPhone 17 Pro) and PC, both doors. Check: no camera fight, the pop by 10 s (time it in Output), and you land facing the plaza.
2. **The Hints module, with the tutorial turned into hints.** Add `Hints.lua`, the `Content.Hints` text, and the `Tutorial.lua` changes.
   - Test: each hint's trigger. Use admin `setcells` to get Barely Human / Dog, give glasses for H11, and open the Store for H12. Check that the pill never covers the jump button.
3. **The Starter boost and the guaranteed Golden Brain.** Change `BrainService` and `GoldenBrainService`, and add the chip.
   - Test with a stopwatch on a fresh run: Lose Dog at 150-200 s, Gain IQ 100 after the first shift at 120-180 s.
   - Tune `StarterMult` if needed.
   - Check that `scroll` gets no boost, and that `admin golden` still works.
4. **Settings: How to play and the Tip book.**
   - Test that the replay gives 0 brain cells (watch the counter), that Skip works, and that it works as a 🐶 Dog (`setcells 1000000000`, then back to `70000000000`).
5. **Measuring.** `OnboardingService` calls `AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)` once per new player, in order:

   | Step | Name |
   |---|---|
   | 1 | Loaded |
   | 2 | DoorShown |
   | 3 | DoorPicked |
   | 4 | Landed + pop |
   | 5 | FirstReward |
   | 6 | FirstUnlock |
   | 7 | FirstJobDone (Gain) or FirstClickbait×3 (Lose) |
   | 8 | BigChange (IQ 100 or Dog) |
   | 9 | Played 5 min |

   - Add `AnalyticsService:LogCustomEvent(player, "DoorPicked_" .. path)` to split the funnel by door.
   - Where to read it: Creator Hub → Analytics → Onboarding funnel (drop-off per step), and the **Home Recommendations** tab (first-play bounce, and the quits under 60 s and in 61-180 s).
   - Compare 7 days before and 7 days after. Goal: steps 3→5 at 90% or more, and fewer quits under 60 s.
   - Test in Studio: Output shows each step once; on a second join, nothing is logged.

## 9. Risks and open questions
1. **Fast Dog vs a long Lose path:** ×4 for 4 minutes could make the Lose run feel short. Keep the boost's end visible, and tune it after real data.
2. **Two scripted cameras:** `Cutscenes3.intro` and `DoorChoice` can start in the same update today (`Hud.lua:1411`). Build group 1 must prove only one owns the camera.
3. **FirstWow points vs the config comment:** the config says about +2%, but the code gives about +4% on Gain (because of the ×2 learning bonus). Decide the real target.
4. **The analytics API in Studio:** funnel events may not show up from Studio. Check on a private published test place first, and ask the owner before publishing.
5. **Should old players see the new hints once?** Proposed: no. The bitmask starts empty, but the hints only fire on their triggers, and old players rarely hit the early ones.
