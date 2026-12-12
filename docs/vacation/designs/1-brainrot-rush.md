# Design #1: Brainrot Rush (BrainTok swipes stop paying)

## 1. Bottom line
BrainTok swipes pay nothing any more. Instead you play a 30-second "tap the dumbest clip" round with combos, a big result screen and a clear stop. Gain gets the same thing for BrainTalks ("Focus Rush"), animals get a picture-only version, and the Dog still comes at about 3 minutes.

## 0. Every feed or "watch" reward in the code today (what we found)

| # | Where | What pays | Risk under the Aug 2026 feed rule | What we do |
|---|---|---|---|---|
| 1 | `LoseService.lua:382-394` `scroll_swipe` (client `Stations.scroller`, `Stations.lua:438-556`, phone swipe at `:551`) | **0.25 brain points per swipe**, 0.25 s floor = up to 1 point a second. The best-paying Lose action (Fun review #4). | **High.** This is exactly an endless feed that pays per scroll. | Swipes pay 0. Rush rounds pay. |
| 2 | `BrainTalksService.lua:102-150` `talks_act` (client `Stations.braintalks`, `Stations.lua:567`) | Gain: watch a smart talk = 0.6 points × streak (up to ×2.5) + 12 stress drop; skip brainrot = 2 stress drop. A new clip every 3 s, forever. | **High.** Same shape: an endless clip feed that pays. | Clips pay 0. Focus Rush rounds pay. |
| 3 | `Config.Quests.Pools` (`Config.lua:1550-1551`) | Daily quest "📱 Swipe 10 BrainTok videos" and "watch 3 BrainTalks" pay 30 coins each. | Medium (coins for scrolling). | Goal becomes "Finish 2 Rush rounds". |
| 4 | `BrainrotTVService.lua:115-131` (the square's TV) | Lose: 0.6 points per press, 30 s cooldown. Gain: changes the channel, −4 stress. | Low. One press, one show, a 30 s wait. Not a feed. | Keep. Rename the prompt "📺 Watch one show". |
| 5 | `LoseService.lua:155-257` ClickNews | 3 headlines, pick one, result. Can be fetched again and again. | Low to medium. Each pick has its own result, but there is no end. | Add a stop: after `ClickNewsPerPaper` = 6 articles, an "You read the whole paper" card (small extra, same group 4). |
| 6 | `QuickPlayService.lua` | 3-question quiz rounds, 2 points per answer, 6 s cooldown. | None. Already rounds with a result. | Keep. |
| 7 | `Hud.lua:601` tutorial step "DOOMSCROLL!", `Hud.lua:289/296` and `PhoneOS.lua:688` (Lose progress GO button opens BrainTok) | No reward, but they push players to scroll. | Wording only. | Point them at "Brainrot Rush". |

Not feeds (checked): Comments (word builder, one post = one result), Steal A, `LoseFX` joke ads, `FeedScenes.lua` (drawing only), Jack B theater (one fun fact).

## 2. What the player sees (phone, landscape)

**Lose player (human).** Taps 📱 → BrainTok. At the top is a big pink button: "⚡ BRAINROT RUSH · 30 s". Below it the old feed still scrolls for laughs, but a small line says "Swiping is just for fun (0 🧠)". After 25 swipes the feed shows an end card: "You reached the end of BrainTok 🙃 Try a Rush?" (a natural stop even when nothing pays).
In the Rush: a timer bar across the top, three clip cards side by side (picture + 3-word title), and a big combo counter on the right ("COMBO ×7 🔥"). Tap the dumbest clip. Right = pop + ding and the next three slide in. Wrong = bonk, combo back to 0. At 30 s the round stops by itself.
Result screen, full width: "BRAIN MELTED: 38%!", a brain icon that drips, best combo, "🧠 −38% cells", and the stage bar ("🐶 Dog: 71%"). Two buttons: "Again" and "Go outside 🚶". Nothing auto-starts.
After every 4 rounds in a row: a "Go outside? 🌤" card for 15 s with three big buttons (ClickNews, Comments, Brain Road). "Again" is greyed with a countdown.
After 15 rounds in a day, before the round starts: "Tired thumbs: rounds give half until tomorrow." (Shown up front, never a surprise.)

**Gain player.** 📱 → BrainTalks. Big blue button "🎯 FOCUS RUSH · 30 s". Same layout, but you tap the **smart talk** among two brainrot clips. Result: "FOCUS: 92%! +IQ, −stress". Same 4-round rest card ("Take a walk? 🌳") and same daily soft cap. The clip list can still be browsed, but pays nothing.

**Animal (dog / fly / worm, Lose path).** 🐾 menu → 🛍 stands → 📱. No words at all: three huge pictures (dog: 🎾 among 📚 🧮; fly: 🍌 among 🧼 📏; worm: 🍂 among 🧱 🔩). Tap the fun one. Combo shows as a row of paw prints. Result is pictures only: 🧠💧💧💧 and the next animal's emoji with a bar. Rest card is a picture of a sun and a door 🚪.

**Brand-new player.** The tutorial step "DOOMSCROLL!" becomes "BRAINROT RUSH! Tap the dumbest clip for 30 seconds." The first round ever has a 3-second picture how-to (👆 + "the dumbest one!") and the clips move a bit slower (`FirstRoundSlow`).

## 3. Config and Content

```lua
-- 1.9.9 (design #1): Brainrot Rush / Focus Rush. Feeds pay nothing; short rounds pay (RushService.lua).
-- Roblox Aug 2026 rule: no rewards for a continuous feed without natural stopping points.
Config.Rush = {
	Seconds = 30, -- one round
	Grace = 4, -- lag allowance before the server closes the round
	MinTapGap = 0.3, -- seconds between taps the server accepts (no auto-clickers)
	FirstRoundSlow = 1.5, -- the very first round deals new cards this much slower
	-- Lose (and animals): points are Config.Rates.LoseRate points, paid once at the end
	LosePointsPerHit = 1.0,
	LoseRoundMax = 42, -- a perfect round; 42 x 0.022 ~ -60% of your cells
	-- Gain: points are normal BrainService.gain points (Gain multipliers still apply)
	GainPointsPerHit = 0.25,
	GainRoundMax = 6,
	GainStressPerHit = 1.5,
	GainStressMax = 25,
	Combo = { { from = 10, mult = 1.5 }, { from = 5, mult = 1.25 }, { from = 0, mult = 1 } }, -- highest first
	AnimalMult = 1, -- animals earn the same as humans
	RestEvery = 4, -- rounds in a row before the "Go outside?" card
	RestSeconds = 15,
	DailyFullRounds = 15, -- after this many rounds today, rounds pay SoftCapMult (shown before you start)
	SoftCapMult = 0.5,
	FeedEndAfter = 25, -- swipes per open before the free feed shows its end card
	ClickNewsPerPaper = 6, -- articles before "You read the whole paper"
	QuestGoal = 2, -- daily quest: finish 2 rounds
}
```
Also: `Config.Features.BrainrotRush = true` (kill switch, next to `Scroller` at `Config.lua:781`); Quest pools change `{ key = "scroll", goal = 10 }` and `{ key = "braintalks", goal = 3 }` to `goal = Config.Rush.QuestGoal` (keys stay, so the quest text changes only). `Config.BrainTalks.GainPoints`, `StressDrop`, `SkipRotCalm`, `RotPenaltyPoints` become 0. `Config.Rates.LoseRate` stays **0.022**.

Content (preset text only), new `Content.Rush`:
```lua
Content.Rush = {
	LoseButton = "⚡ BRAINROT RUSH · 30 s", GainButton = "🎯 FOCUS RUSH · 30 s",
	LoseHow = "Tap the DUMBEST clip!", GainHow = "Tap the SMART talk!",
	FreeFeed = "Swiping is just for fun (0 🧠)", FeedEnd = "You reached the end of BrainTok 🙃 Try a Rush?",
	LoseResult = "BRAIN MELTED: %d%%!", GainResult = "FOCUS: %d%%!",
	Combo = "COMBO ×%d 🔥", Again = "Again", Outside = "Go outside 🚶",
	Rest = { Lose = "Go outside? 🌤", Gain = "Take a walk? 🌳" },
	SoftCap = "Tired thumbs: rounds give half until tomorrow.",
	Paper = "📰 You read the whole paper.",
	AnimalPics = { dog = { good = "🎾", bad = { "📚", "🧮" } }, fly = { good = "🍌", bad = { "🧼", "📏" } }, worm = { good = "🍂", bad = { "🧱", "🔩" } } },
}
```
Clips: add `dumb = 1..3` to each `Content.Videos` entry (`Content.lua:370`) and reuse `Content.BrainTalks.Smart` titles as the "smart" cards. `Content.Quests.Text.scroll` (`Content.lua:2250`) → "⚡ Finish %d Brainrot Rush rounds". Tutorial line in `Hud.lua:601`. One `Content.Updates` entry; bump `Config.Version`.

## 4. Files that change

- **New `ServerScriptService/Services/RushService.lua`**: `rush_start`, `rush_tap`, `rush_end`. Deals each trio, knows the right card, keeps combo, pays once at the end with `BrainService.lose(player, pts, "scroll")` (Lose) or `BrainService.gain(player, pts, "braintalks")` + `BrainService.stress` (Gain). Same reason keys, so `QuestService` keeps counting.
- **New `Client/Rush.lua`**: the round, result and rest screens (uses `UI.modal`, `UI.isPhone()`, `UI.reducedMotion()`, 48 px buttons).
- `LoseService.lua:382`: `scroll_swipe` returns `{ ok = true }` and pays 0 (or delete it and make swipes client-only).
- `BrainTalksService.lua:102`: `talks_act` stops paying (numbers to 0); browsing stays.
- `Stations.lua:438` and `:567`: add the Rush button, the "just for fun" line and the feed end card; call `Rush.open("lose"|"gain")`.
- `AnimalUI.lua:133-150`: the 📱 stand opens the picture Rush.
- `Hud.lua:601`, `Hud.lua:289/296`, `PhoneOS.lua:688`: wording and GO target.
- `QuestService.lua:33-47` `ensure`: clamp an old saved goal to the pool's goal (a today-quest "scroll 10" becomes 2).
- `LoseService.lua:155` ClickNews: count articles per open; end card after 6.
- `AdminService.lua`: new `H.rushreset` (clears today's round count).
- `BrainrotTVService.lua`: prompt text only (`Content.BrainrotTV.Action`).
- `Main.server.lua`: require RushService.

## 5. Save fields
`data.rush = { day = 0, rounds = 0, best = 0, bestCombo = 0 }`, made on demand (`data.rush = data.rush or {...}`), so old saves are fine. `rounds` resets when `day ~= today()` (same `today()` as `QuestService.lua:19`). "Rounds in a row" and the rest timer are session-only, not saved. No settings change.

## 6. Server checks (server decides everything)
- The client never learns which card is right; it sends `{ round, trio, pick }`. The server checks the trio id is the current one.
- Taps faster than `MinTapGap` are ignored; at most ~100 taps a round.
- The round clock is server time. Taps after `Seconds + Grace` are ignored; `rush_end` pays even if the client never calls it (server timer closes the round).
- Payment is once per round, capped at `LoseRoundMax` / `GainRoundMax`, then × `SoftCapMult` if over the daily count.
- Path and stage checked at start (`guard`-style like `LoseService.lua:76`); a Gain player cannot start a Lose round. A new round can't start during the rest card.
- Feature flag `BrainrotRush` turns it off live.

## 7. Kid-safety and Roblox policy
- **Reward-driven feeds (Aug 2026):** feeds pay nothing; rewards come only from fixed 30 s rounds with a result screen, a manual "Again", a rest card every 4 rounds, and a daily soft cap. The free feed even has an end card.
- **Paid random items (May 2026):** nothing here is random-for-money. Never sell extra rounds or a way past the soft cap or rest card.
- **Honest money:** no money involved. The soft cap is shown before the round.
- **Notifications / invites:** no "come back and Rush" messages, no rewards for sharing results.
- **Preset text:** all titles are from Content; no typing.
- **No jump scares / flashing:** the brain "melt" is a slow drip; respect `reduceFlashing` and reduced motion.
- **No romance:** check new clip titles (no dating jokes).
- **Both paths + animals:** Lose, Gain and animal versions with equal rules.

## 8. Build order
1. **RushService + bare Lose round** (server, plain client screen). Test: `setpath Lose`, `setcells 86000000000`; play rounds; check cells drop only at the end and swipes now pay 0. Count rounds to the Dog. PC first.
2. **Real Rush look + result/rest/soft-cap screens.** Test on phone (iPhone 17 Pro simulator, landscape) and PC: cards fit, 48 px buttons, combo readable. `rushreset` to test the soft cap again.
3. **Gain Focus Rush + BrainTalks stops paying.** Test: `setpath Gain`, `setcells 78000000000`; IQ goes up and stress down per round; browsing pays nothing.
4. **Animals + ClickNews end card + quests/tutorial wording.** Test: `setcells 1000000000` (dog), `100000` (fly), `250` (worm), open the 🐾 stand; then `resettutorial` and check the new step; put cells back to `70000000000`.

## 9. Lose pacing math (the Dog at about 3 minutes)
Points to the Dog: 86B → 2B. Each point keeps 97.8% of your cells, so points = ln(86/2) / −ln(0.978) = 3.76 / 0.0222 ≈ **169 points** (FirstWow gives 3 for free).

| | Old (swipes) | New (Rush) |
|---|---|---|
| Fast player | 4 swipes/s × 0.25 = 1.0 pt/s → 169 s ≈ **2.8 min** | 42 pts/round, round + result ≈ 38 s. 4 rounds = 168 + 3 = 171 → **152 s ≈ 2.5–2.8 min** |
| Normal player | 3 swipes/s → 0.75 pt/s → 225 s ≈ **3.75 min** | ~24 hits: 4×1 + 5×1.25 + 15×1.5 ≈ 30 pts/round → 6 rounds + one 15 s rest ≈ **243 s ≈ 4.0 min** |

So pacing stays the same within ~15 seconds. If play-tests show normal players above 4 minutes, raise `LosePointsPerHit` to 1.1 (no change to `LoseRate`).

Gain check: BrainTalks paid at most ~0.6 pts per 3.45 s clip cycle at full streak (≈0.17 pt/s). Focus Rush: 6 pts / 38 s ≈ 0.16 pt/s. Equal.

## 10. Risks and open questions
1. One remote call per tap: on slow phones the card change may lag ~0.1 s. Fallback: send the whole round's trios with a server-checked answer list at the end.
2. A 60% cell drop in one round is a big jump. Is that fun ("BRAIN MELTED!") or too fast? Could split payment into 3 chunks during the round.
3. Should the free feed exist at all, or only the Rush? (Kept for the joke, with an end card.)
4. The browser version (`web/src/game.src.html`, `v16.js`) has the same paid swipes: port this after Roblox.
5. Quest text change mid-day: players with a half-done "swipe 10" quest get it clamped to 2 rounds (the count from swipes is kept).
