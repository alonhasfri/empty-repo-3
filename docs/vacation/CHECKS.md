# Game checks report (Dec 12, 2026, Roblox 1.9.8)

Written by the "game checks" chat while you were away. I looked only at the Roblox code (not the browser game), with no Studio. **Nothing here has been play-tested.** Please test the fixes in Studio before publishing. Everything is on the branch `claude/vacation-checks`. Nothing was published and the live game wasn't touched.

## What matters most (top 10)

1. **Cheaters could get unlimited brain cells by spamming the Journalist "publish headline" button.** That means the smart ending in under a minute, plus a permanent spot on the World's Smartest list. **FIXED**: one headline a minute.
2. **Cheaters could farm the chaos ending's 1,000 coins every ~40 seconds** by spamming the Lose apps (comments, clickbait, Steal A). **FIXED**: at most one of those actions every 2 seconds, which a real player never notices.
3. **The whole map (about 30,000 parts) is sent to every phone, because StreamingEnabled isn't set.** This is the biggest reason weak phones lag or crash. *Not fixed* (it's a big job that needs Studio).
4. **A big freeze each time the look changes** (joining, brain thresholds, Low detail switching on). Up to 1.5 s of freeze plus stutter. *Not fixed* (it needs Studio testing). The plan is below.
5. **The Library is far too strong.** Only 8 facts, no cooldown: a kid can reach the smart ending in 12 minutes just tapping quiz answers, and jobs become pointless. *Suggested:* a cooldown and many more facts.
6. **The animal half of the Lose path is long and the Lose jobs are weak.** A normal kid needs ~85 minutes for the chaos ending, ~70 of them as an animal, and the Lose jobs give 20× less than scrolling. *Suggested numbers below.*
7. **Saves: a late autosave could undo a "Reset my progress" or a data-deletion wipe.** **FIXED.** The rest of the save system is safe: no way found to get a blank save over a real one.
8. **Smart-ending bug:** after the smart ending, walking through the Lose door instead of using Prestige meant you could **never get the smart ending again**. **FIXED.**
9. **Kid-safety text:** a joke ad copied the adult "hot singles near you" spam, there was an "OOGA BOOGA" line, "eat a crayon" and "microwaved a fork". Staff kick and warn reasons were shown to kids without Roblox's text filter. **FIXED.**
10. **Honest money:** the R$5 "BUY BRAIN" pass actually takes away 10B brain cells (which is progress on the Lose path), and its name suggests it sells brains. The scam phone didn't say what it does. **Scam phone FIXED.** *Suggested:* make the Lose passes cosmetic only and rename them.

## What I changed (all small, all marked "vacation checks" in the code)

| File | Change |
|---|---|
| SocialService.lua | Journalist headline: one per minute (anti-cheat) |
| LoseService.lua | Comments / clickbait / Steal A: one action per 2 s (anti-cheat) |
| InventionLab.lua | At most one finished invention per 30 s per player (anti-cheat, and stops one player flooding the shared invention save) |
| AdminService.lua | Staff quiz: one try per player; kick and warn reasons go through the text filter |
| Config.lua | Testers can use "Golden Brain" and "School Bell" only on themselves |
| DataService.lua | A late autosave can't undo a reset or wipe; a broken (NaN) brain-cell count is repaired on load |
| BrainService.lua | A new run clears the old World's Smartest title (smart-ending bug); the state is resent less often while embarrassment fades (less phone/network work) |
| WorldService.lua | No hidden light inside the ~110 closed buildings (GPU) |
| LowGraphics.lua | Low detail also switches off Bloom / SunRays / blur |
| Content.lua, Narration.lua | Kid-safety text fixes (sock ad, crayon, ugg, "chat is this fr", scam phone note, a typo) |

The code still parses with no errors (I checked with the selene linter). Please run a normal Studio play-test.

---

## 1. Balance: how long things take

I wrote a small simulator, `docs/vacation/balance_sim.py`. It copies the brain-cell maths from the Roblox code (Config.lua, Brain.lua, BrainService, GainService, LoseService) and "plays" different kinds of players second by second. Run it with `python3 docs/vacation/balance_sim.py`.

**Minutes of play to reach each milestone (first time):**

| Gain path | Library spammer | Job worker only | Normal kid (jobs + some Library, 70% active) | Came back smart from 1 cell |
|---|---|---|---|---|
| IQ 100 | 1 | 4 | 5 | 75 |
| Top of the first job ladder (Genius Crossroads opens) | (no job) | 11 | 12 | 12 (Sweeper) |
| IQ 120 | 4 | 15 | 15 | 87 |
| IQ 140 | 6 | 21 | 23 | 97 |
| Astronaut (IQ 160) | 8 | 28 | 32 | 110 |
| **World's Smartest = smart ending (IQ 200)** | **12** | **43** | **50** | **125** |

| Lose path | Fast scroller | Dumb-comment poster | Normal kid (mixed) | Only the Lose joke jobs |
|---|---|---|---|---|
| Barely Human (45B) | 0.7 | 0.5 | 3 | 6 |
| Dog | 4 | 3 | 14 | 29 |
| Mouse | 8 | 6 | 29 | 55 |
| Fruit Fly | 15 | 12 | 53 | 103 |
| Worm | 22 | 17 | 76 | 148 |
| **Rock = chaos ending** | **25** | **20** | **86** | **170** |

**What the numbers say:**

1. **The Library is far too strong (too fast).** One Library answer = 2 brain points every ~6 seconds, with no cooldown, and there are only **8 Library facts**, so kids learn the answers in a minute. A Library spammer reaches the smart ending in **12 minutes** and never touches a job. Jobs give 2.5 points per ~30-second shift, so the Library is about 4× better than working. The Jack B Movies theater is the same (2 points every 5.5 s). *What it does to players:* the best part of the game (jobs, promotions, minigames) is the slow way to get smart, and the "smart" path turns into tapping the same 8 quiz answers. *Suggested fix:* give the Library a cooldown (e.g. one book per 20 s), or halve the points for a fact you've already answered, and add 30+ more facts. (Not done: it's a design choice.)
2. **Lose joke jobs are far too weak.** They take 1–1.5 points per ~35-second round. Scrolling takes 0.25 points every 0.25 s (up to 1 point a second), so one round of scrolling is worth ~20 Lose jobs. *Suggested fix:* raise the jobs' `lose` in `Config.LoseJobs` to about 4–6, so a Lose job is as good as the Gain job's 2.5 points relative to the faster Lose rate.
3. **The animal half of the Lose path is long.** Each Lose point removes 2.2% of your cells, so going from 86B to Dog takes ~170 points but Dog to Rock takes ~800 more. A normal kid becomes a Dog at 14 minutes but needs about **70 more minutes** to finish. Fruit Fly → Worm alone is ~20 minutes. *Suggested fix:* a bigger loss below 1 billion cells (like the Gain path's ×10 / ×100 boosts at low cells), e.g. ×3 below 1B and ×6 below 1M.
4. **"Come back smart" is much slower than just picking the Gain door.** Starting from 1 cell needs about 600 points (2.5 hours for a normal kid), while a fresh Gain run needs 254 points (50 minutes). The 1B → 50B stretch alone is ~200 points. Both give the same ending, so a kid who chose the "special" comeback is punished. *Suggested fix:* start comeback players at ~45B ("barely human") or raise the ×10 boost below 50B to ×25.
5. **Endings and Prestige are fair.** Both endings pay the same 1,000 coins and +1 Prestige. The fastest Prestige loop (≈20 min per ending) earns less than a top job (a Scientist at level 4 earns ~100 coins per shift), so Prestige can't be farmed for money.
6. **Coins are generous.** A normal kid earns ~3,500 coins by the smart ending; the most expensive in-game item is 600 coins. Fine for kids, but there's little to save up for late in the game.
7. **Bug found and FIXED: the smart ending could be lost forever.** If a player who already had the smart ending walked through the Lose door (instead of the phone's Prestige button), their old "World's Smartest" title stayed saved. Reaching IQ 200 again then showed the title screen but gave no party, no coins and no Prestige, forever. Fix: a new run now clears that title (BrainService.startPath), exactly like the Prestige button already did.


## 2. Weak-phone performance (worst first)

| # | Problem | What it does to players | Fix |
|---|---|---|---|
| 1 | **StreamingEnabled is never set** (not in the Rojo project or the place builder). About 28,000–32,000 parts, including ~19,000 old-map parts, ~3,400 filler buildings and ~2,250 fake-skyline parts, all go to every phone. | Slow joins, low FPS, crashes on 2–3 GB phones. | Suggested (big): turn on StreamingEnabled (radius ~400–512, Opportunistic). Build the decorative skyline on the client. The code that assumes everything is already loaded needs updating first (MapSync, DayNight, Ride, teleports). Needs Studio. |
| 2 | **Freeze when the look changes.** Style.lua restyles 6,000–9,000 parts in one go, BuildingShapes builds parts for 150 buildings, AutoTexture scans the whole map, and MapSync recolours 19,000 parts. All of it starts at once. | 0.5–1.5 s freeze plus stutter on join, at brain thresholds, and when Low detail turns on. | Suggested: do the work in small chunks with pauses. MapSync can skip ~19,000 parts when switching between the 3 realistic looks (only the pavement differs). |
| 3 | The server resent the whole state every 0.5 s while embarrassment fades (up to ~3 minutes), and each time the client re-styles every sign. | Network use and 2–5 ms of work twice a second. | **Partly FIXED**: now once per whole point (every 2 s). Suggested: only re-style signs when the look or brain level changed. |
| 4 | Toon look: up to 24 outline Highlights near you (Highlights are very expensive on phone GPUs). | Low FPS during the whole 86B→45B Lose stage. | Suggested: max 6 on touch devices (a one-line change in Style.lua:347). |
| 5 | Low detail works and switches on by itself, but it measures FPS during the start-up freeze, isn't remembered next time, and left glow effects on. | Every session starts at full detail and freezes again when it switches. | **Glow effects FIXED.** Suggested: remember the automatic choice in settings. |
| 6 | ~110 point lights inside closed buildings. | GPU cost for nothing. | **FIXED.** |
| 7 | Whole-map scans repeat: DumbSigns every 30 s (while dumb), NpcReact every 20 s, DayNight at dusk and dawn. Each costs 15–40 ms. | Small stutters every 20–30 s. | Suggested: tag those things once and use the tag list; or set `Config.NpcReact.RescanSeconds = 120`. |
| 8 | Brain rain: 10 loose physics balls with emoji labels every second. | A lag spike during the event. | Suggested: 2–3 per tick, no label. |
| 9 | "$K/s" money tags are re-picked at random on every restyle, so up to ~120 piled up. | Slowly more memory. | Suggested: pick the same parts every time. |
| 10 | Per-frame loops (Guide arrow, TownMood, pets) are cheap. **No connection leaks found.** | — | — |

Also noticed: shadows are on and real trees force shadows on every part. Consider turning tree shadows off in Low detail.

## 3. Cheating (every remote handler checked)

**The base is solid.** Every request goes through one place (Net.lua), which checks the types, limits each player to 25 requests a second and catches errors. Prices always come from the server. The bank, rides, shift pay, cosmetics, pets, phones and homes all check what you can afford. The Daily Spin uses the server's day. Admin rank comes only from the server.

| # | Hole | Status |
|---|---|---|
| 1 | **Journalist headline spam = unlimited brain cells** (CRITICAL) | **FIXED** (1 a minute) |
| 2 | **Lose apps had no cooldown** → 86B to 0 in 30 s → farm 1,000 ending coins again and again (HIGH) | **FIXED** (2 s cooldown). Suggested too: pay ending coins only for runs longer than a few minutes |
| 3 | Inventions Lab rebuild loop: +6 brain points per loop and floods the save shared by every server (HIGH) | **FIXED** (30 s) |
| 4 | Minigame scores: the server checks time and the maximum score (good), but a bot can still finish every round at the fastest allowed time, about 3× faster than a person (MEDIUM) | Suggested: a ~5 s wait between rounds |
| 5 | Staff quiz: try all 4 answers and win (MEDIUM) | **FIXED** |
| 6 | Testers could spawn Golden Brains for friends (MEDIUM) | **FIXED** (self only) |
| 7 | The "Perelman" badge can be claimed by anyone at any time (LOW) | Suggested: only after a prize was offered |
| 8 | The castle code is checked only on the phone (LOW, it's a secret, not loot) | OK as is |
| 9 | Project test day could complete twice in a rare case (LOW) | Suggested fix in ProjectService |
| 10 | Position checks trust the player's position (normal for Roblox; nothing valuable depends on it) | OK |

Still open from the last audit: Robux prices come from Config instead of Roblox; a game pass is granted without re-checking ownership; chat commands match the first name prefix (a moderator could hit the wrong player); admin logs are only in memory; the save "version" is never used.

## 4. Saves: can anyone lose progress?

**Overall the save system is in good shape.** If loading fails, the player is kicked rather than given a blank save, so a real save is never overwritten with an empty one. All player saves use the safe "update" method, leave/shutdown saves retry 3 times, and every new field (cosmetics, spin day, endings, Prestige, Konami, career, bank, settings) is filled in safely for old saves. Nothing unsaveable (3D positions, objects, broken numbers) goes into a save.

| # | Problem | What it does to players | Fix |
|---|---|---|---|
| 1 | An autosave that was already on its way could land **after** a "Reset my progress" or a staff data wipe and write the old data back. | The reset is silently undone (and the daily reset is used up). A data-deletion request could come back, which is a Roblox rules problem. | **FIXED**: a save is now skipped if the player was reset, wiped or has left (DataService.save). |
| 2 | Old saves with a broken (NaN) brain-cell number were never repaired. | That player's counter stays broken. | **FIXED**: repaired on load (to the path's start number), like coins already were. |
| 3 | When a player jumps to a new server, the new server takes their save after ~15 s even if the old server is still using it. | Up to 1 minute of progress lost in rare cases. | **FIXED (Dec 13)**: the lock is only taken over once it's 70+ s old, and the old server stops saving and tells the player. |
| 4 | When the server shuts down it doesn't wait for saves started by players who just left. | Rare: the last minute of progress lost during an update. | **FIXED (Dec 13)**: shutdown waits for every save in progress (max 25 s). |
| 5 | The smart-ending reward is given 4 s after the title is chosen, but the title is saved at once. | Leaving within those 4 s loses the ending's coins, Prestige and trophy forever. | **FIXED (Dec 13)**: the reward is given at once; only the party screen waits. |
| 6 | Some lists grow forever (events done, high-five friends, staff warnings). | Nothing yet (far below the size limit). | Suggested: cap them. |
| 7 | A pass is granted straight from the purchase pop-up without re-checking ownership; the save "version" number is never used for upgrades. | Low risk. | Suggested for later. |


## 5. Kid-safety and ease of use

**Good already:** no free typing for players; the Daily Spin is free with odds shown; the fortune teller shows odds; every Robux purchase shows the price, the effect and "You can finish the game without it"; no loans or gambling; scrambled Lose text never touches prices, odds or confirm buttons; the 0-brain ending is a cartoon "POOF" that can be skipped; no gore, dating, alcohol or drugs found.

| # | Problem | Status / fix |
|---|---|---|
| 1 | Staff kick / warn / ban reasons were shown to kids without Roblox's text filter (moderators may be kids too) | Kick and warn **FIXED**. Ban reason: suggested to filter it too, or use a fixed list of reasons |
| 2 | "BUY BRAIN 🧠🔥" (R$5) sounds like it sells brains and is always on the Lose HUD; "📢 LOUD DEATH" pass name | Suggested: rename to "Dunce Cap (joke pass) 🎩" and "Extra Loud Ending"; hide HUD pass buttons for passes with no ID or already owned |
| 3 | Scam phone said "What it does: the seller won't say" (breaks "show the effect before buying") | **FIXED** (adds a game note saying what it is) |
| 4 | Joke ad "🔥 HOT SOCKS – lonely odd SOCKS near you" copies adult spam | **FIXED** ("🧦 SOCK ALERT") |
| 5 | Text smaller than the 14 pt rule: `Config.UI.MinPhoneText = 12`, conversation choices down to 9, the progress strip at 10, and others | Suggested: set it to 14 everywhere (needs a Studio look) |
| 6 | Ending text "U DROPED DED…" celebrates dying; the default avatar falls apart after the cutscene | Suggested: "U TURND IN2 A ROK 🗿…" and respawn without the death |
| 7 | Roblox's normal chat is still on (Roblox filters it) | Your decision: keep it, or switch it off (the `;` staff chat commands would then stop working) |
| 8 | Horror: no jump scares anywhere (good). But the creepy Perfectly Average lines show even with horror Off, and the default is "spooky" | Suggested: use only the non-creepy lines when Off; consider Off as the default |
| 9 | "OOGA BOOGA??" (has a racist history), "chat is he fr" (assumes a boy) | **FIXED** |
| 10 | Things kids might copy: "microwaved a fork", "eat a crayon" | **FIXED**. Suggested: rename the "Mystery drink" to "🌈 Rainbow slushie" |
| 11 | Real names: "Tesla's pigeons" (also a car brand), Einstein; the badge "Perelman" means nothing to kids | Suggested: "Nikola's pigeons", badge "No Thanks, Prize" |
| 12 | School: "truant officer" (hard word, a police officer chasing kids), "You escaped… Legend." | Suggested: "🦺 hall monitor", "You dodged the hall monitor! (Class still counts.)" |
| 13 | Preset mean comments ("who asked", "ratio") can go under "Has anyone seen my dog Biscuit?" | Suggested: swap that post for a neutral one |
| 14 | An old What's new entry still describes warm brick and terracotta roofs; the Life Pack card is 312 characters | Suggested: update the entry; split the card into bullets |
| 15 | Group name "Cult of the 39" shows in the credits; "cult" may worry parents | Your call |

## 6. A fair plan for game passes and badges (plan only, nothing created)

Rules followed: "honest money, nothing paid is required", show the price and effect before buying, passes never buy brain cells, odds shown for anything random.

**Clean up first (before any pass gets a real ID):**
- **BUY BRAIN (5 R$) and Golden Skip (75 R$) take away 10B / 1B brain cells on the Lose path.** On the Lose path losing cells *is* progress, so these quietly sell progress (the shop does warn about it). Make them purely cosmetic (set `cellsLost = 0`).
- **Extra Hints (99 R$)** is for Skill Gates, which were removed. The shop already hides it; delete it from Config so nobody ever gives it an ID by mistake.
- **4 gate badges** (Average / Coder's / Gifted / Genius Gate) can no longer be earned because gates are off. Either don't create them on Roblox, or award them at IQ 100/115/130/145.
- The price shown comes from Config, not from Roblox. Read the real price with `MarketplaceService:GetProductInfo` so the shop never shows the wrong number.

**Passes worth selling (all optional, none change brain cells):**

| Pass | Price idea | What it gives | Why it's fair |
|---|---|---|---|
| Life Pack (exists) | 100 R$ | Life stages, birthdays, 5 extra buildings | Extra content; the base game is complete |
| VIP Library Card (exists) | 149–199 R$ | Gold [VIP] tag, a VIP reading chair | Pure show-off |
| Wardrobe+ | 99 R$ | 3 extra hats/trails, a second outfit slot | Cosmetic; spin items stay free |
| Extra Loud Death (exists) | 25 R$ | Funny ending sounds | Cosmetic joke |
| Astronaut Early Access (exists) | 100 R$ | Astronaut job now | Already free once anyone invents Space Travel, and the shop says so |
| Pet Outfit Pack | 75 R$ | Costumes for your animal form (dog bandana, bee crown) | Fun for the Lose path; cosmetic |
| Private server | 50–100 R$ | Play with friends only | Standard on Roblox |

**Don't sell:** brain cells, extra Daily Spins (paid random boxes are risky for kids and in some countries illegal), skips of endings, coin packs (coins are easy to earn, so they'd be poor value).

**Badges to add (free, for playing):**
- Path milestones: Became a Dog / Became a Worm / Reached IQ 140 / First Promotion / Top of a career ladder.
- Endings: "Utopia Launch" (smart ending), "Maximum Chaos" (chaos ending), "Both Sides" (got both endings), "Prestige 5".
- Fun: "Meteor Catcher" (10 meteors), "Lucky Spin" (got a legendary), "Konami Kid" (the secret code), "Built an Invention" (Inventions Lab), "Rode the Bus".
- Kindness (good for a kid game): "Good Friend" (high-five 10 players), "Adopted" (adopted an animal player).
- Keep it to about 30–40 badges in total; the 30 in Badges.lua minus the 4 gate badges plus about 12 new ones fits.

## 7. Store page kit (parodies only)

**Title options** (keep it short, the live name is "Lose/Gain a Brain Cell"):
1. Lose/Gain a Brain Cell 🧠 (keep: it's clear and already known)
2. 🧠 Lose or Gain a Brain Cell [Animals!]
3. Brain Cell Simulator 🧠 Get Smart or Go Dumb
4. 86 Billion Brain Cells 🧠
Tip: adding a short tag in brackets for each update ("[Brain Road!]") helps players notice updates.

**Description (ready to paste):**
> You have 86 billion brain cells. What will you do with them? 🧠
>
> 📈 GAIN: read, work real jobs, get promoted, invent things and become the World's Smartest Person. The town turns into a shiny modern city as you get smarter.
> 📉 LOSE: scroll, click silly headlines and watch brainrot until you turn into a dog… a bee… a worm… and finally a rock! Being dumb changes the game: wrong signs, fake shortcuts and scrambled menus.
>
> ✅ Both endings are equal: party, trophy, then switch sides with Prestige.
> 🎡 Free Daily Spin (cosmetics only, odds shown) and Brain Meteor Showers every hour at :30.
> 🐶 Become an animal, adopt friends, ride the bus, build inventions far outside town.
>
> No free chat typing, no gore. Everything can be finished without buying anything.

**Icon ideas:** a cartoon brain split down the middle, one half glowing blue with a graduation cap, the other half pink with a little dunce cap and swirly eyes, on a bright two-colour background. Big shape, no small text (it must read at phone size). The existing `marketing/icon_512.png` can be a starting point.

**Thumbnail ideas** (the user's favourite is thumbnails-v2 #1, the split town):
1. Split town: shiny glass city on the left, cartoon chaos town on the right, the player in the middle choosing.
2. The countdown: a big counter "86,000,000,000 → 0" with a player turning into a dog.
3. "Become a dog": the dog form running through town with a bandana.
4. Golden brain catch: a meteor shower with a player jumping for a golden brain.
5. The Utopia vs Chaos endings side by side with "Which ending will you get?"
All parodies (Jack B Movies, BigReactz, Noble Prize style), no real brands or other games' characters.

---

# Round 2 (Dec 13)

Everything new in this round is **switched off by default**, except the cheat/save fixes in point 4. Turning things on is a Studio job: see `docs/vacation/STUDIO_TESTS.md`.

1. **Streaming (the biggest phone-lag fix) is ready to turn on.** The code now copes with far parts not being loaded yet:
   - teleports load the destination first;
   - looks, signs, lamps and building tops are applied when parts arrive;
   - the guide arrow and the animal sniff trail use saved positions.

   It does nothing until streaming is switched on in Studio and in `Config.Streaming`. How-to and checklist: `docs/vacation/STREAMING_PLAN.md`. Known risk: cutscene shots far from the player could show empty ground.
2. **No more freeze when the look changes.** The restyle work is spread over many frames instead of happening all at once (`Config.SmoothRestyle.Enabled`). When switching between the realistic looks, only the pavement is repainted. Low detail now measures the phone's speed after the restyle has finished. Details: `docs/vacation/SMOOTH_RESTYLE.md`.
3. **Balance: exact new numbers.** They're in `Config.Balance` (live values unchanged), with before/after tables in `docs/vacation/BALANCE_2.md`. With the proposal, a normal kid takes about 55 min to the smart ending and about 47 min to the chaos ending (now 48 and 86), and the Library spammer goes from 13 to 40 min. **Live now:** the Library has 52 facts instead of 8.
4. **Deeper cheat/save pass, fixed (live):**
   - **Career resets on a new run.** Before, switching path kept your top career level, so Genius jobs and the Inventions Lab stayed open at the starting IQ. *Design change: easy to undo, see the test list.*
   - **Daily quests pay once a day.** Switching path used to reset them for a second payout.
   - **Gadget cooldowns survive a path switch.**
   - **One pet per player.**
   - **Fewer hits on the save shared by all servers.** Building an invention that's already been invented no longer writes to it.
   - **Staff-boosted accounts stay off the weekly pay board.**
   - **A rock can't catch meteors.**

   **Still open (suggested):**
   - Cap minigame bonus scores near the goal.
   - Only take over a save lock that's 70+ s old.
   - Wait for leave-saves at shutdown.
   - Give the smart-ending reward at once.
   - Check the real Robux price with Roblox.
5. **Studio checklist** for everything on this branch: `docs/vacation/STUDIO_TESTS.md`.
