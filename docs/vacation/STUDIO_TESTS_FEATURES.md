# Studio tests for the vacation features (Dec 2026)

Written by the "build the top 5 ideas" chat. **None of this has been play-tested** (no Studio while you were away).
Every feature is behind its own switch in `Config.lua`, OFF by default, except the "feeds pay nothing" part of #1
(see below). Branch: `claude/vacation-features`. Nothing was published.

How to switch a feature on for a test: either change it in `Config.lua` (Rojo syncs), or in a running game as staff
use the admin `feature` command with the feature's name (it flips it in all servers; flip it back after).

After each test: Output must have no red errors. Put your test account back (Gain, 70B cells).

---

## 1. Brainrot Rush (`Config.Features.BrainrotRush`, default OFF)

**Always on, even with the switch OFF (Roblox's Aug 2026 rule against paid feeds):**
- BrainTok swipes pay nothing (no brain cells, no quest progress). `LoseService.lua` `scroll_swipe`.
- BrainTalks clips pay nothing (no brain cells, no stress change, no penalty). `BrainTalksService.lua` `talks_act`.
- The daily quests "Swipe BrainTok" / "Watch BrainTalks" are removed while Rush is off (they could never finish).
- To undo in an emergency: `Config.FeedPays = true` (do NOT do this on the live game).

### A. Switch OFF (what live players would get)
1. Play. `setpath Lose`, `setcells 86000000000`. Open 📱 → BrainTok.
2. Check: a yellow line "Swiping is just for fun (0 🧠)". No Rush button.
3. Swipe 5 times. Check: the brain counter does NOT drop, no red "−" pop.
4. Swipe until 25 swipes. Check: an end card "You reached the end of BrainTok 🙃" and swiping stops. Close and reopen: the feed works again.
5. Open 📋 Quests. Check: no "Swipe" / "Rush" quest. (If one was saved earlier today it is gone now.)
6. `setpath Gain`, `setcells 78000000000`. Open 📱 → BrainTalks. Check: the "Browsing is just for fun" line. Watch a smart talk: no brain-cell pop, stress unchanged, toast says "just for fun". Watch brainrot: no penalty.
7. After 25 skips/watches: "That's all the talks for now 📚" and the buttons stop.
8. Tutorial: `resettutorial`, Lose path. The step says "DOOMSCROLL!" and still ticks when you swipe.

### B. Switch ON — Lose round
1. Turn `BrainrotRush` on. `setpath Lose`, `setcells 86000000000`.
2. 📱 → BrainTok. Check: a big pink "⚡ BRAINROT RUSH · 30 s" button on top; the feed still fits on the phone (iPhone landscape 844×390: Swipe button visible without scrolling).
3. Tap it. Intro screen: "Tap the DUMBEST clip!", "Rounds today: 0 / 15 full", a big Start button. Nothing starts by itself.
4. Start. First round ever: a 3-second count before the clock starts (cards don't count before that).
5. Three cards: one brainrot clip and two smart talks. Tap the brainrot one → ding, "✅" then "COMBO ×2 🔥"… Tap a smart one → boing, "❌", combo back to 0.
6. Check: the brain counter does NOT move during the round.
7. At 30 s: "TIME!", then the result: "BRAIN MELTED: N%!", "🧠 −X brain cells", hits / misses, best combo, rounds today. The counter drops ONCE now.
8. A perfect-ish round (~40 hits) should drop about 60% of your cells, not 90%+ (it compounds).
9. Close the screen in the middle of a round: it pays what you had (or nothing) when the server closes it ~4 s after the clock. No error.
10. Press Again 3 more times (4 rounds within a minute of each other). After the 4th: "Go outside? 🌤" with ClickNews / Comments / Brain Road buttons, and Again is grey with "Again in 15 s". The buttons open those apps.
11. Count how many rounds a normal player needs to become a 🐶 Dog from 86B (design: 4–6 rounds, ~3–4 min).
12. Soft cap: play 15 rounds (or temporarily set `Config.Rush.DailyFullRounds = 2`). The intro then shows "Tired thumbs: rounds give half until tomorrow." BEFORE you start; the round pays half. `rushreset` clears it.
13. Quests: with Rush on, a "⚡ Finish 2 Brainrot Rush rounds" quest can appear (only on a new quest day: change it or use a fresh test account). Each paid round counts 1.
14. Tutorial: `resettutorial` → the step says "BRAINROT RUSH!" and a finished round ticks it.

### C. Switch ON — Gain round (Focus Rush)
1. `setpath Gain`, `setcells 78000000000`. 📱 → BrainTalks. Check: blue "🎯 FOCUS RUSH · 30 s" on top.
2. Play a round: tap the SMART talk among two brainrot clips.
3. Result: "FOCUS: N%!", "+X brain cells · −Y stress". IQ goes up once at the end; stress goes down (max 25).
4. Get stressed (stress ≥ 100 freezes you): Focus Rush still opens while stressed.
5. Rest card says "Take a walk? 🌳" with eBooks / Jobs / Brain Road.

### D. Switch ON — animals
1. `setpath Lose`, `setcells 1000000000` (dog). Go to the 📱 stand (🐾 menu → stands → 📱) or open BrainTok.
2. Rush button shows "⚡ ▶". Round: three big pictures, no words (dog: 🎾/🦴/🥩/🐿 among books, abacus…). Combo shows paw prints.
3. Result: "🧠💧💧💧", paw prints, a 🚪 button. Rest card: "🌤 🚪" and emoji-only buttons.
4. Repeat for fly (`setcells 100000`) and worm (`setcells 250`). Put cells back to 70000000000 afterwards.

### E. Cheating checks (server)
1. From the client (execute_luau): `Remotes.Request:InvokeServer("rush_tap", {round = 1, trio = 1, pick = 1})` with no round open → `{ok=false, over=true}`.
2. Spam `rush_tap` faster than 0.3 s → extra taps return "Too fast!" and don't count.
3. `rush_start` twice in a row → the second says "Finish the round you're in first."
4. `rush_start` during the rest card → "Take a short break first (N s)."
5. A Gain player can't get a Lose round (the server picks the mode from your path; there is no mode argument).
6. Turn the switch OFF in the middle: `rush_start` says "Rush rounds are turned off right now."

### Files
`Services/RushService.lua` (new), `Client/Rush.lua` (new), `LoseService.lua`, `BrainTalksService.lua`, `QuestService.lua`,
`AdminService.lua` (`rushreset`), `Main.server.lua`, `Client/Stations.lua`, `Client/Hud.lua` (tutorial line),
`Config.lua` (`Config.Rush`, `Config.FeedPays`, `Features.BrainrotRush`, quest goals), `Content.lua` (`Content.Rush`, BrainTalks lines).
Not changed: ClickNews (each article is one pick with its own result, so it's not an endless paid feed).
