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

---

## 2. Play in 10 seconds (`Config.Onboarding.Enabled`, default OFF)

What it changes when ON: no flyover before the doors, no welcome reading card, the first "wow" comes 3 s after the door
(was 8 s), a free first-run **Starter boost** (Gain ×1.25, Lose ×4 for 4 minutes, never on swipes, shown as a chip
with a countdown), a guaranteed Golden Brain 75 s after the door, one-line hints instead of the stress / glasses /
store cards, you come back facing the plaza, and the Roblox onboarding funnel is logged.

**Not built (needs Studio to get right):** the camera "dive" through the door, the pulsing doors / 3D title sign,
the "📖 How to play" replay and the Tip book in Settings, the Brain Road "tap the bar" hint (text is ready, nothing
triggers it yet).

Setup: set `Config.Onboarding.Enabled = true` in `Config.lua` (client and server both read it at start, so the admin
`feature` command does NOT switch this one). To be a brand-new player again: admin `resetme` (Reset My Progress).

1. **Doors first.** Reset your progress, rejoin. Check: no flyover cutscene; the door choice is the first thing. Output: no red errors.
2. **Starter boost.** Pick the Gain door. Check: toast "⚡ Free Starter boost: brain gains ×1.25 for 4 minutes!", a gold chip under the goal line "⚡ Starter boost ×1.25 · 3:59" counting down. At 0 the chip goes and a hint says "Starter boost over…".
3. **First wow in time.** Count from the door: the big "+…" number pop comes about 3 s after (not 8).
4. **No welcome card.** The tutorial starts straight on the GO / Phone steps (Lose: the Skip practice box first).
5. **Hints** (one at a time, top centre under the goal line, never over a menu or the jump button):
   - stand still 8 s → "🕹 Move with the stick on the left" (phone) / "WASD" (PC)
   - 3 s after the first wow → "⚡ Tap Quick Play…" (Lose: "here the WRONG answer wins!")
   - finish a Quick Play round → "▶ GO always takes you to your next thing"
   - Lose: the first boring text pop-up → "Don't read it! Tap SKIP."
   - 75 s after the door: a Golden Brain spawns near you + "✨ A Golden Brain! Walk into it"
   - take a job → "💼 Go to the job's building…"; open the Store → the honest money line (no full-screen card)
   - Gain: stress ≥ 40 → the stress hint (no full-screen card); first glasses → "👓 Boring names = smarter glasses"
   - Lose: 😳 ≥ 30 → the embarrassment hint
   - 2 minutes in → "📱 Map, Store and Settings are in your Phone"
   - stand still with no rewards 25 s → "Lost? Tap GO. Stuck? Tap 🆘" (can come back, at most every 2 min)
   - become a dog / fly / worm (`setcells 1000000000` / `100000` / `250`) → the Bark / Buzz / Dig hint, once each
   - Rejoin: hints already seen don't come back (saved in settings.hintsSeen).
6. **Lose pacing with the boost.** New run, Lose door, play normally (Quick Play, clickbait, comments). Stopwatch: the Dog should come around 2.5–3.5 minutes. Swiping BrainTok must NOT be boosted (it pays nothing anyway).
7. **Old players get nothing new.** On your normal account (already has a path): no boost chip, no golden-at-75 s, no funnel logs.
8. **Facing the plaza.** Walk somewhere outdoors, leave, rejoin: you face the town centre, not a wall.
9. **Funnel.** Output should show no "[Onboarding] … not logged" warnings in a published test place (Studio may not send analytics). Creator Hub → Analytics → Onboarding funnel: steps Loaded, DoorPicked, LandedPop, FirstReward, BigChange, Played5Min.
10. **Switch OFF again:** the old start comes back exactly (flyover, welcome card, 8 s wow, full-screen moment cards, no chip).

Files: `Services/OnboardingService.lua` (new), `Client/Hints.lua` (new), `BrainService.lua` (starter boost, wow delay, hooks),
`GoldenBrainService.lua` (hint event), `Main.server.lua` (hintsSeen setting, facing the plaza, require), `ClientMain.client.lua`,
`Client/Tutorial.lua`, `Config.lua` (`Config.Onboarding`), `Content.lua` (`Content.Hints`).

---

## 3. Bring a Brain Buddy (`Config.Buddy.Enabled`, default OFF)

What it does when ON: a 🤝 Buddies phone app (on the "More" page) with Roblox's own INVITE prompt, an invite button
on the Vs Mode screen and a wordless 🤝➕ button in the 🐾 animal menu. A friend who joins from your invite and plays
5 minutes with you → you BOTH get the free Brain Buddies Cap, and you get 100 coins (first 3 friends only).
Real Roblox friends in the server: +10 coins per friend every 5 minutes (max 150 a day) and "buddy days"
(day 1 = cap, day 3 = 🤝 trail, day 7 = 🏅 gold cap). A Gain player standing near a Lose player (or an animal)
for 1 minute: a blue-pink beam and a 🧠⚡ spark (Gain brain up, Lose brain down, animals get 20 coins, never cells).
3 sparks a day, one per pair every 10 minutes.

**Not built:** the 8-second "🤝 Invite a friend" pill after big moments. Before going live the owner must make the
Notification asset (put its id in `Config.Buddy.InviteMessageId`) and the Referral Rewards banner in Creator
Dashboard, with text that matches: "Both get the Brain Buddies Cap; the inviter gets 100 coins, up to 3 friends".

Setup: `Config.Buddy.Enabled = true` (client and server read it at start). For 2 players: Studio → Test → Clients and
Servers → Local Server with 2 players. Admin commands (Testing; `buddyfake` and `buddyfriend` need Head Moderator or higher so testers can't farm coins): `buddyfake` (the selected player counts as invited
by you), `buddyfriend` (you two count as Roblox friends in this server), `buddyreset`.

1. **App.** Phone → More → 🤝 Buddies on Gain (cozy and real phone) and Lose (toy phone). Screen shows the bar, INVITE, the free-reward line, the 3 rewards. Nothing is scrambled on the Lose phone.
2. **Invite.** Tap INVITE. In Studio expect "Invites aren't available on this device." (or Roblox's picker) and NO red error. Tap it 6 times within 10 min: the 6th says "Give it a minute…".
3. **Animal.** `setcells 1000000000` (dog), open 🐾 menu: a 🤝➕ tile. Tap: same prompt/toast. Put cells back.
4. **Vs Mode.** The Vs Mode screen has the INVITE button.
5. **Together cap.** 2 local players. Player 1 runs `buddyfake` on Player 2 → toasts "You joined…" / "… is here!". Both pick a door. Wait 5 min (or set `TogetherSeconds = 30` for the test): both get "🤝 Brain Buddies! You both got the cap.", Player 1 gets "+100 coins". Wardrobe (Daily Spin app) lists the cap; wearing it shows the blue-pink cap.
6. **Referral limit.** `buddyreset` Player 2 and repeat with fake friends 2–4 (or the same one reset): Player 1 never gets coins for the same friend twice, and at most 3 friends ever pay.
7. **Friend coins + days.** `buddyfriend` on Player 2. After 5 min (or `FriendTick = 30`, `DayNeedsSeconds = 30`): "+10 coins" toast; buddy day 1 → cap. Coins stop at 150 a day.
8. **Split beam.** Player 1 Gain, Player 2 Lose, stand close (< 15 studs): a curved blue→pink beam between them. Walk apart: it goes. After 60 s close: both get "🧠⚡ Split brain!"; Gain brain up, Lose brain down. Try Lose as dog (`setcells 1000000000`): the dog gets coins, cells don't change. Fourth spark in a day: no reward.
9. **Low detail:** the beam is a thin straight line.
10. **Animal badge:** a worm (`setcells 250`) wearing the Buddy cap shows a small 🤝 over its head, no hat.
11. **Daily Spin never gives buddy items** (spin a few times with the admin `freespin`).
12. **Switch OFF:** no app, no 🤝➕ tile, no beams, no rewards.

Files: `Services/BuddyService.lua` (new), `Client/Buddy.lua` (new), `CosmeticService.lua` (2 hats, animal badge),
`AdminService.lua` (3 commands), `Main.server.lua`, `Client/PhoneOS.lua`, `Client/Stations.lua`, `Client/AnimalUI.lua`,
`Config.lua` (`Config.Buddy`, 3 cosmetic items, phone app list, commands), `Content.lua` (`Content.Buddy`, names).

---

## 4. The weekly Brain Storm (`Config.Features.BrainStorm`, default OFF)

What it does when ON: a ⛈ Storm Board in the plaza (next storm in your own time + this week's free prize). Every
Saturday 18:00 UTC for 15 minutes (all servers): a giant pink brain floats down in the plaza, meteors fall twice as
fast, and a checklist shows 3 tasks; any 2 = the week's free prize (a hat or trail) + 1 ⛈ stamp + 50 coins.
Gain: 3 meteors · enter the brain (Brain Attic) · fix the Thinking Machine (circuit minigame).
Lose: 3 meteors · the Attic · bounce on the jelly brain 5×. Animals: 3 meteors · the Attic · sniff 3 snacks in the Attic.
The Storm Shelf (prompt on the board): 1 stamp = any OLD prize. Prizes rotate every 6 weeks.

**Not built:** the slightly darker sky, the MessagingService "stormall" command, the notification opt-in, a Storm
tab in the Daily Spin app (the Shelf is on the board instead), the weekly drop list (`Config.WeeklyDrops`).
**Check in Studio:** `Config.BrainStorm.BrainPos` (-45, 0.6, 10) and `BoardPos` (-52, 8, -44) were guessed from the
code: make sure the brain isn't on spawn, a tree or a road, and the board isn't inside something.

Setup: turn it on with the admin `feature` command (`BrainStorm`) or in `Config.lua`. Admin: `stormnow` (15-min storm in
this server), `stormstop`, `stormweek` (week number, prize, next start), `stormreset` (clears your storm data).

1. **Board.** Feature ON: the board appears in the plaza within ~5 s. It says "Next storm: Saturday 19:00 (your time)" (your PC's time zone), the prize and "Every prize comes back…". Feature OFF: the board disappears.
2. **Pill.** It shows "⛈ Brain Storm in mm:ss" only in the last hour before a storm (test by temporarily setting `Starts` to a time 30 min from now in UTC). Calm colours, no flashing.
3. **Start.** `stormnow`: toast "⛈ The Brain Storm is here!", the brain floats down, the pill says "⛈ BRAIN STORM! 14:59 left", the checklist appears on the left (not over the thumbstick on a phone, not over menus).
4. **Meteors.** Meteors fall even if it isn't :30, about twice as often. Touching 3 ticks the first task (Gain "Scan", Lose "Bounce", animal 🌠×3).
5. **Attic.** "Enter the brain" prompt → you're in a pink room; toast; the 🧠 task ticks. "Back to town" door works.
6. **Gain machine.** In the Attic, "Fix the machine" → the circuit minigame. Win → the 🔧 task ticks. Lose it → nothing.
7. **Lose jelly.** `setpath Lose`: jump on the pink glass pad next to the brain 5× (1.5 s apart) → 🍮 5/5.
8. **Animals.** `setcells 1000000000` (dog): checklist is icons. Sniff the 3 glowing snacks in the Attic → 🦴×3. Try fly (`100000`) and worm (`250`). Put cells back to 70000000000.
9. **Prize.** After any 2 tasks: "🎉 You earned the Storm Prize: … (+1 ⛈ stamp, 💰 +50)". Wardrobe (Daily Spin app) has it. Doing the 3rd task gives nothing more. AFK players don't count.
10. **Shelf.** Board prompt "⛈ Storm Shelf": stamps shown; this week's prize can't be taken; an old prize costs exactly 1 stamp; with 0 stamps → "You need a ⛈ stamp…". `stormreset` to try again.
11. **End.** `stormstop` (or wait 15 min): toast "The storm is over", the brain goes, anyone in the Attic is sent back, the checklist hides.
12. **Daily Spin never gives storm items** (`freespin` a few times).
13. Rejoin: prize and stamps are kept (save field `data.storm`).

Files: `Services/BrainStormService.lua` (new), `Client/StormHud.lua` (new), `CosmeticService.lua` (meteor hooks, 2 hats),
`AdminService.lua` (4 commands), `Main.server.lua`, `ClientMain.client.lua`, `Config.lua` (`Config.BrainStorm`, 6 prize
items, `Features.BrainStorm`, commands), `Content.lua` (`Content.BrainStorm`, prize names).

---

## 5. The Server Brain (`Config.Features.ServerBrain`, default OFF)

What it does when ON: one shared meter per server, shown as a thin pill at the top (🌀 ━━●━━ 🧠). Gain rewards push it
toward 🧠, Lose rewards and animal powers (Bark / Buzz / Dig) toward 🌀. Bigger teams count a bit less per player, so a
small team still matters; the meter drifts back to the middle when nobody plays. At an end (and with at least 2
active players, 2 of them on that side in the last 3 min) a 10 s countdown, then a 2.5-minute town event:
🧠 Genius Hour (glowing idea orbs) or 🌀 Brainrot Storm (rubber ducks). Everyone can grab both: Gain small brain up,
Lose small brain down, animals coins only, plus coins for humans. The winning side's own gains are ×1.2 during
its event. It waits for the meteor shower to end. 15-minute cooldown after. A plaza board and the tap card show this
week's global score (all public servers) and last week's winner. A floating pink↔blue brain over the plaza.

**Not built:** flying cars, holograms, falling cosmetic ducks, the wobble, the "+1 🧠" float, the weather pause, a
phone app (the tap card shows the same info), the "Duck Bin". **Check in Studio:** the board at (0, 7, -40) — it
was guessed; move `Config.ServerBrain.BoardPos` if it stands inside something.

Setup: admin `feature` command with `ServerBrain` (live) or `Config.lua`. Admin: `sbset` (e.g. 90 or -90),
`sbgenius`, `sbstorm`, `sbend` (end + no cooldown).

1. **Pill.** Feature ON, with a path: the pill shows under the meteor pill and doesn't cover it (iPhone 17 Pro + PC). It hides while a pop-up is open and before you pick a door.
2. **Smart push.** `setpath Gain`, do Library / Quick Play: the dot moves right a little each 10 s. First push ever: toast "Your choices push the whole town's brain!" (once).
3. **Silly push.** `setpath Lose`, clickbait / comments: the dot moves left. Dog (`setcells 1000000000`), press F (Bark) a few times: moves left. Pill's left icon becomes 🐶.
4. **Not counted:** meteors, Golden Brains, event pickups, first wow don't move it.
5. **Hold rule.** Alone in Studio: `sbset 99`, push once more: the meter stops at 95 and the tap card says "Need one more teammate…".
6. **Event.** 2-player local server, both Gain, both push, `sbset 99` → countdown banner "🧠 GENIUS HOUR in 10…", then the event: blue orbs appear around town, banner with a timer, a slight cool tint. Grab orbs: Gain +coins & brain, Lose (`setpath Lose`) "Popped an idea", dog coins only. `sbstorm`: yellow ducks; same checks.
7. **Meteor wait.** Start a countdown during the :30 meteor shower (or admin `meteors`): banner "Waiting for the meteor shower to end…".
8. **Lighting.** During the event: `timeofday 22` then `timeofday 12` — after the event ends the look's own lighting comes back exactly (the tint is a separate effect that is removed). Go to the Moon/castle: no tint there. Effects slider at 0: no tint.
9. **Cooldown.** After the event the bar is faded for 15 min and pushes don't count; tap card shows "Recharging". `sbend` clears it.
10. **Low detail:** no floating sky brain.
11. **Weekly score.** With DataStore access on, after ~2 min the board shows "🧠 N% vs 🌀 M%" (Studio uses STUDIO_ keys). No red errors if MemoryStore is unavailable.
12. **Switch OFF:** pill, board, sky brain and pickups disappear within ~10 s; any running event ends.

Files: `Services/ServerBrainService.lua` (new), `Client/ServerBrainHud.lua` (new), `BrainService.lua` (onPush hook,
eventBoost), `AnimalService.lua` (power push), `AdminService.lua` (4 commands), `Main.server.lua`, `ClientMain.client.lua`,
`Config.lua` (`Config.ServerBrain`, `Features.ServerBrain`, commands), `Content.lua` (`Content.ServerBrain`).

---

## Screen layout note (all features on at once)
Top-centre column, from the top: goal line, meteor pill (~50), Server Brain pill (84), Server Brain banner (124),
storm pill (118 — only around a storm), Starter chip (148 — first 4 minutes only), hint pill (180, 5 s at a time).
The storm pill and the Server Brain banner can overlap if a town event happens during the weekly storm: check it,
and move `StormHud` pill lower if needed.
