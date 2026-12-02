# Development queue (Roblox)

## Status of the cloud-chat list (Nov 27): built / tested / missing
| Item | Built? | Studio-tested? | Next step |
|---|---|---|---|
| 1.9.3 phone fixes (tags, arrow, Vs sign, sprint, walk with phone, restaurants) | yes | ✅ | done |
| Phone home on one screen + More page, icon fallback | yes | ✅ | done |
| Replace the friend's wedding event (Roblox bans romance) | yes: Sam's surprise party | ✅ | done |
| Next ⏭ button in work rounds | replaced: rounds end by themselves at the goal | ✅ | done |
| Job minigames short (20–35 s), end at goal, "3 / 6" goal | yes | ✅ (dishes) | done; emoji Roblox can't draw (🫧 🫠 🩻 🥹 🫣 🫘) replaced |
| Harsh review by tester agent | yes (docs/Harsh review.md) | ✅ | fixed #1 #2 #3 #5 #7 #8 #9; left: #6 two UI kits, #10 plaza |
| Icons + pop-ups polish | ❌ | – | after the harsh review |
| More real 3D models | ❌ | – | after the harsh review |
| UI.fitPanel on every screen + phone admin panel | ❌ | – | later |
| Admin test commands (pass gates, set IQ) | yes (32f9a18) | ❌ | test |
| Skill Gates | **removed (user, Nov 27)** | ✅ | done: no IQ cap, no gate app / stand / chip; Rubber Duck calms stress instead |
| Stuck fix: timeouts, watchdog, Unstuck | yes (1.8.8) | ✅ | done |
| Brain Shredder + 0-cell POOF animations | yes | ❌ | test |
| Intro cutscene + Cutscene player | yes | partly | test |
| Settings tabs, Reset my progress, Send feedback | yes | ❌ | test (feedback only works when published) |
| Better tutorial (60–90 s, learn by doing) | ❌ | – | later |
| Hebrew | ❌ | – | later |


The full list from the user (sent through the cloud chat on Nov 24). Work top to bottom, one item at a time.

For each item:
- Test in Studio on phone and PC.
- Text goes in Content.lua, numbers in Config.lua.
- Commit, push, save screenshots to `docs/screens/`, and add a What's new entry per release.

Never publish without the user's OK, never change permission settings, never print the API key. Tick items here as they land.

## Status key
- [x] done and pushed
- [~] partly done
- [ ] not started

## PRIORITY ORDER (user, Nov 24): build in THIS order, not by item number
Credits are low, so finish each one fully (tested, committed, pushed) before starting the next.

**Tier 1: makes the game good to play right now**
1. Item 3/16: finish and test the map, background and styles (already in progress).
2. Item 7 (part): **real music and sounds**. The game is silent now, so this is cheap with a huge effect.
3. Item 11: **Gain path fun.** Job minigames replace the work questions, and quizzes become fun facts (the user's biggest complaint).
4. Item 12: **100+ dialogue lines, with no repeats.**
4a. **Full Hebrew support** (user, Nov 24; after the UI and map fixes):
    - a language choice in Settings (English / עברית)
    - all of Content.lua in natural, kid-friendly Hebrew, keeping the parody names
    - right-to-left layout: right-aligned text, mirrored phone grid and conversation choices, numbers shown correctly
    - fonts that render Hebrew, and no overflow on phones
    - saved per player: English by default, Hebrew if the player's locale is he
4b. **UI pictures:** screenshots of every screen (HUD, phone tiers, Settings, shop, conversation, animal menu, notifications) in English and Hebrew, at phone landscape and PC sizes, saved to docs/screens/ui-final/.
4c. **Tester feedback: more interactive, clear goals** (Nov 24). The tester wants a button right next to Phone and Library that gives multiple-choice questions and points, and a clear sense of what you're achieving.
    - **⚡ Quick Play button** in the main button block:
      - one tap starts 3–5 multiple-choice questions with big tappable answers, a timer bar, instant ✅/❌ feedback with a short fun fact, then points
      - Gain path: points become brain cells
      - Lose path: the "dumb" answer wins
      - animals: an icon-only version (pick the right picture)
      - optional, and it doesn't replace the fun-facts/minigames plan
      - server-checked, with shuffle bags so questions don't repeat, and Hebrew-ready
    - **Clear progress:**
      - a small always-visible goal line with a progress bar ("Next: IQ 120 → new city look 🏙️", "3/5 to promotion")
      - a streak / daily goals panel (3 simple daily tasks with rewards)
      - a sound and a number pop on every reward
      - no centre banners
    - **Test:** a new player on a phone knows what to press and gets their first points within 30 s. Screenshots go to docs/screens/ui-final/.
4d. **Better tutorial** (user, Nov 24): short, interactive, learn by doing.
    - Under 60–90 s and skippable.
    - One action per step, with an arrow on the real button: pick a door → ⚡ Quick Play (answer one question) → open the Phone → walk to one place → watch the brain counter change.
    - One-line texts, a big friendly guide, Hebrew-ready, a reward at the end.
    - Separate short versions for Lose, Gain and the Life Pack baby start.
    - Teaches the goal line, the progress bar and the daily tasks.
    - Replayable from Settings.
4e. **HUD leftovers** (from docs/screens/fix-1124/hud_after_iq213.jpg):
    - SHOP and MAP become small icon buttons, the same size as the ⚙️/🛠/SOS row.
    - The job/glasses tag moves into the profile card or goes.
    - The bottom "stress • Overflow" line gets slimmer, or hides when it isn't relevant.
    - The Dr. Wrinkles card title is easier to read.
4f. **Player feedback on a phone** (Nov 24):
    - **"Reset my progress" in Settings:**
      - warning text: what resets (cells, path, coins, job, items) and what stays (badges, Robux purchases)
      - press, then hold a red button for 3 s, then an "Are you sure?" step
      - server-side, with a 24 h cooldown and the old save kept as a backup key for 7 days
      - returns the player to the door choice; Hebrew-ready
    - **"UI looks janky":** one design kit everywhere (one font, 2–3 text sizes, one button style, one panel style, 8 px spacing); no cut-off text, no elements touching edges, everything on a grid, no jumpy tweens. Covers HUD, phone, shop, settings, conversations, minigames and admin.
    - **"Pop-ups too big":**
      - modals capped at about 65% of the screen on phones (smaller on PC); full screen only for the phone and cutscenes
      - reward and info pop-ups become toasts
      - no surprise pop-ups while moving; queued, one at a time
      - always a ✕, tap-outside-to-close and back
      - list every pop-up and shrink or convert each one
    - Before/after phone-landscape screenshots go to docs/screens/ui-final/. Keep each publish stable.

**Tier 2: memorable moments and a fuller Lose side**
5. Item 10: **brain animations** (the shredder, the 0-cell POOF).
6. Item 9 (part): the **intro cutscene** only (the camera flyover to the doors), with a simple cutscene player.
7. Items 17 and 18: **more Lose places and Lose-path systems.**
8. Item 22: **real thumbnails and icon** (needed before going public).

**Tier 3: nice to have**
9. Item 6: admin panel redesign (only staff see it).
10. Items 7 and 8: townspeople and smart NPCs.
11. Item 14: the secret castle path.
12. Item 13: Perfectly Average horror part 2.

**Tier 4: later**
13. The rest of item 9 (all other cutscenes and the Cutscene Recorder).
14. Item 19 (the rest of the brain plan), item 20 (browser ports), item 21 (castle extras).
15. Item 7's rest: Blender landmarks, the multiplayer test, every phone size, the lag check.

## Queue
1. [x] **Publish** (done Nov 24, 13:35: 1.8 + styles, background, BrainTalks; private) to "brain game" (Cult of the 39) using File → Publish to Roblox As → brain game → Overwrite. Keep it private and change no settings. Take a screenshot to `docs/screens/publish.png`.
   - The user said yes on Nov 24, but the PC was locked. Do it when the user is back and the screen is unlocked.
2. [x] **UI fixes:** phone app labels, UI size, tidy buttons (`docs/UI review.md`), small merged toasts, and the "Fewer notifications" setting.
3. [x] **Map.** (1.8.2: street dressing, pitched roofs, flower boxes, striped awnings, bunting; auto Low detail; tested in Studio on PC; phone size and night screenshots not done) Done:
   - River City with Main Street
   - paved ground
   - denser filler buildings
   - realistic sky
   - day-night cycle
   - skyline ring
   - invisible edge walls
   - Low detail hides the far skyline

   - Code done Nov 24 (scheduled run, **NOT tested in Studio yet**): a 4th ring of tall downtown towers, window bands on the towers that glow at night (DayNight.lua), green hills at the back, a raised highway ring with lamps. All no-collision, no shadows, tagged FarSkyline so Low graphics hides them. Left: Studio test (part count and phone FPS), screenshots, maybe moving cars.

   Was left: a **bigger background** (skyscrapers with lit windows at night, hills, a distant highway), with screenshots in 4 directions, day and night.
4. [x] **Styles per brain level** (CLAUDE.md Art style):
   - Code done Nov 24 (scheduled run): `Config.Styles` is the one central table, `Style.lua` applies it (parts, signs, decor, light, toon outlines on the nearest 24 buildings, Low detail = the same style in smooth plastic with no outlines or decor). **NOT tested in Studio yet** (no place was open), no screenshots yet, Config.Version not bumped. Left: Studio test, screenshots, turning Low detail on automatically for weak phones.
   - 5 regular
   - 2 a bit smarter
   - 3 in warm colours for really smart
   - 4 toon for a bit dumber
   - 6 desaturated for really dumb
   - Low detail mode

   One central style table in Style.lua. Screenshots go to `docs/screens/styles/`.
5. [~] (Code done Nov 24, **NOT tested in Studio yet**: `BrainTalksService.lua`, `Stations.braintalks`, a 🎓 BrainTalks app on the Gain phone, `Config.BrainTalks`, `Content.BrainTalks`. The first brainrot watched each session is only a warning.) **BrainTalks** smart scroll for Gain players: skip brainrot, watch smart talks for a big stress drop, plus a combo meter. Server-checked. Lose players get the normal doomscroll; animals can't use it.
6. [ ] **Admin menu redesign:** a sleek dark panel with tabs, inspiration only. Keep the commands and rank checks. Before/after screenshots.
7. [ ] **Features:**
   - real music and sounds
   - townspeople
   - a multiplayer test
   - real thumbnails and an icon
   - every phone size
   - a lag check
   - Blender landmarks (installing Blender needs the user's OK)
8. [ ] **Smart NPCs**, with no live LLM:
   - routines tied to day-night
   - pathfinding
   - reactions to brain level
   - per-player memory
   - hundreds of preset lines
9. [ ] **Cutscenes**, all skippable:
   - the cutscene system
   - a Cutscene Recorder tool and a how-to
   - intro flyover
   - PROMOTED!
   - animal transform
   - IQ 200 ending
   - rocket launch
   - Crossroads Ceremony
   - Average guy turn
10. [ ] **Brain animations:** the brain shredder (confetti and paper strips). At 0 cells, the brain inflates, wobbles and goes POOF (confetti, smoke, stars; never gory), into the death ending.
11. [ ] **Gain path fun:**
    - quizzes become fun facts (books and NPCs, no test, still give cells)
    - many Jack B Movies "AI-looking" obvious-fact clips
    - job minigames replace work questions: cashier, doctor X-ray, teacher grading, scientist colours/pipes, office files (score-based, timed, server-checked)
    - Skill Gates become puzzle minigames
12. [ ] **100+ new dialogue lines,** plus a per-player "seen" history and shuffle bags across all NPCs and boxes. Save it small, with a default for old saves.
13. [ ] **Perfectly Average horror part 2.** Read `web/src/horror.js`, write the outline in `docs/` first, then build it. Kid-safe; jump scares only on Full.
14. [ ] **Secret castle path.** Concept pictures are in `docs/secret_castle/` (git pull first).
    - **Konami code:** ↑↑↓↓←→←→ with arrows, WASD, a D-pad, or 8 swipes in 5 s on phones.
    - **Admin House:** gives no powers; the server checks the rank. A "don't jump" hole in the floor.
    - **Void → White Room:** you can't die in the fall. A "please $1" box takes 1 in-game coin, never Robux, and shows the price first.
    - **Obby:** checkpoints, phone- and animal-friendly.
    - **Giant empty Admin Castle:** only a bed and a lamp. Stay 5 minutes; leaving resets the timer.
    - **Infinite Castle:** walk the rooms in the Konami pattern (2 forward, 2 back, L, R, L, R). A wrong move silently resets it. Hints: a painting and a humming knight.
    - **Secret Admin Room:** the Castle Map teleport and the existing WhereAmI badge.
    - **Rules:**
      - Rename the microbe badge to "Microscopic" and keep its save key.
      - Rewards are given once and checked by the server.
      - Unstuck works at every stage.
      - What's new gets a hint only: "Some castles are bigger on the inside…".

## Added Nov 24 (cloud chat): everything else the user asked for that isn't built yet
16. [ ] **Finish and test what's marked [~]:** the map background (item 3), the styles (item 4, plus screenshots and automatic Low detail), and BrainTalks (item 5). Test each in Studio and take screenshots.
17. [ ] **More free Lose-side places** from `docs/Life Pack and Phone Shop plan.md`. Only 3 of 9 exist so far. Still to build:
    - Fidget Store
    - Brainrot Café (rainbow mystery drinks)
    - Prank Shop
    - Influencer Studio (record dumb videos for "views")
    - Drive-thru
    - Claw Machine Arcade (in-game coins only, exact odds)
18. [ ] **The Lose path's share of the brain-scaled systems** (panel round 1, open item #10):
    - joke jobs
    - a piggy-bank toy bank
    - a wobbly-GPS bus
    - more dumb-only shortcuts
19. [ ] **The rest of the brain-scaled plan** (`docs/Brain scaled UI and map design.md`):
    - a cozy-tier bus timetable
    - investing at fixed, shown rates at the fancy tier (never casino-like)
    - a hologram HUD at IQ 200+
    - a guide NPC per district
20. [ ] **Port the rest of the browser-only features:**
    - the interactive world (`web/src/interact.js`)
    - glasses bought with coins at the Optician
    - any browser job minigames not covered by item 11
21. [ ] **Castle extras from the memory file:**
    - the mirror room
    - the Perfectly Average lobby copy
    - The working time-machine room stays ON HOLD with time travel.
22. [ ] **Real Roblox thumbnails and icon from the game:** after the map and styles are tested, photo-mode shots (day, sunset, both sides) in Roblox sizes, saved to `marketing/`.

## ON HOLD (user)
- **Time travel:** ON HOLD. Don't build the time travel update or expand the Time Machine secret project; the user will design it later. Leave the always-failing "⏳ Time Machine" secret project (the "Maybe Next Time" badge) and the "Pocket Time Machine" rewind gadget as they are.

15. **Needs the user:**
    - Playtester role: already set up by the user. Don't touch group roles.
    - Pass and badge IDs: the user adds them after publishing.
    - Free chat: leave as it is for now.
    - CLAUDE.md edits: ask first.

## Publish log
- Nov 24, 13:35: 1.8 + styles, background, BrainTalks (private)
- Nov 24, 14:28: 1.8.3 (1.8.2 Busy Streets + 1.8.3 Tidier screen), private. Save check: only new field settings.lowGraphicsChosen (nil for old saves); no keys renamed or removed.
- Nov 24, 14:40: 1.8.4 Warm Genius Town, private (the user clicked Overwrite; confirmed "Successfully published!"). No save changes.
- Nov 24, 17:20: 1.8.5 Cleaner Screen + Quick Play (the user clicked Overwrite; confirmed by the API). No save changes. Note: brain game became Public at 17:02 (not by Claude), audience "Ages 16+ and trusted friends". Content rating resubmitted (Social Hangout and Free-form set to No; preview Minimal).
- Nov 24, 17:27: 1.8.6 New Staff Panel (public game, Ages 16+). No save changes.
- Nov 24, 17:36: 1.8.7 Phone Fixes (Skill Gate answers, landscape phone, Set Brain Cells back in admin). The user clicked Overwrite; confirmed by the API. No save changes.
- Nov 25, 16:08: 1.8.8 Bigger Town + Unstuck (the user clicked Overwrite; API updateTime 14:08:29Z, before any 1.8.9 edits). No save changes.

## Next (user order, Nov 24)
1. [x] **Admin menu redesign** (item 6, done in 1.8.6) to docs/admin_panel_mockup.png:
   - dark panel with left tabs, search, player cards with rank badges, quick actions, sliders/toggles
   - red confirms for dangerous actions
   - shows only the commands the viewer's rank allows; server checks stay
   - phone landscape; Hebrew-ready
2. **Full phone pass** of every screen (BrainTok/BrainTalks swipe feeds first): touch swipes, 44 px targets, nothing off-screen or under the thumbstick/jump button, touch-scrollable lists. Write docs/Phone check.md with ✅/❌ and screenshots in docs/screens/phone/.
3. **Hotfix 1.8.7** (Skill Gate answers, phone fixes): pushed; publish pending (the user clicks Overwrite).
3a. **Skill Gates become easy fun-fact gates** (user decision, Nov 24; same hotfix as the stuck fix; replaces the "puzzle minigame gates" plan).    - **Format:** 3 short facts per gate, one at a time, each with an emoji and a fun line, then one very easy question about the fact just read, with 2–3 big answer buttons.    - **No pressure:** no timer pressure, no stress added, no cooldown. A wrong answer shows the fact again for a retry.    - **Reward:** a big GATE PASSED moment with the badge and confetti.    - **Content:** keep the tiers with themed facts (body and brain, space, animals, inventions, coding, myths); 40+ new kid-friendly facts in Content.lua, Hebrew-ready, with shuffle bags.    - **Old trivia** moves to Quick Play. Update the tutorial note about "real questions".    - **Ship:** server-checked; test on phone; What's new: "Skill Gates are now fun-fact gates, easy and fun!"
3b. **HIGH PRIORITY: "sometimes you get stuck and can't move"** (phone).    - Audit every movement lock: WalkSpeed/JumpPower 0, anchored root, controls disabled, Sit, PlatformStand, scripted camera.    - Sources to check: stress freeze, conversations, cutscenes, tutorial, seats, Hoppr/bus, school, jail/freeze, animal forms (rock), shifts/minigames, castle, teleports, Quick Play, phone, modals.    - Every lock gets an owner and a timeout, releases on death/respawn/close, and shows why you can't move.    - A client watchdog restores movement if you're stuck outside a known lock; Unstuck clears all locks.    - Reproduce with the phone simulator, then hotfix: "Fixed: sometimes you couldn't move".
    - Start with the Skill Gate: gate_start adds +10 stress and a fail adds +15, so repeated (wrongly marked) fails can freeze the player. Check that every way of closing the gate UI (timer, auto-submit, tap outside) restores movement, check the Exam Hall for traps, and make sure a failed gate can't freeze anyone.
4. **Admin panel on phones + one shared fit helper** (user: "EVERYTHING should fit mobile"):
   - the admin panel clamps to the safe area and collapses the tab bar to an icon rail on small screens; players and actions become one column with a back button
   - add `UI.fitPanel(frame, opts)` (safe-area clamp, phone scaling, scrollable content) and use it for every panel and pop-up
   - fill in docs/Phone check.md with ✅/❌ and screenshots in docs/screens/phone/
4b. **Animations** (user: "Now do the animations"; right after the hotfixes and the mobile fit):    - **3D Brain Shredder for bans:** gears, teeth and glowing lights; the brain slides in, shakes and comes out as confetti and paper strips; keeps the BANNED stamp with the moderator name.    - **0-cell POOF:** the brain swells, wobbles and squeaks, then a cartoon POOF (confetti, smoke, stars, boing; never gory) fades into the existing ending.    - **Intro flyover cutscene** to the two doors, with a skip button, built on a small reusable cutscene player (camera keyframes, letterbox, fade).    - All of them respect the Effects slider and Reduced Motion, are smooth on phones, and get screenshots in docs/screens/animations/.
5. **More debug commands** in the 🧪 Testing tab: pass all gates, set IQ / brain band / style, life stage + Crossroads, job/promote, unlock inventions/projects, test badges, stress/coins/bank, time of day + weather, teleports (buildings, Moon, castle stages, horror spots), horror stage, play cutscene, FPS/part overlay, daily tasks, refill Quick Play, reset seen lines, become an animal. Testers on themselves only; Head Mod+ on others; all server-checked and logged.
6. **💬 Send feedback** button (Roblox's built-in feedback prompt; check the current API before using it; pcall plus a friendly toast if unavailable).
7. **Settings redesign** in the staff-panel style: tabs (Sound, Graphics, Controls & Screen, Notifications, Language, Gameplay, Info, Feedback, Danger zone with hold-to-confirm reset, Help), big toggles, search, remembers the last tab, phone landscape first.
8. **"UI is really bad"** (user, Nov 25; hard to say why, so Claude should find out). Likely causes to check first:
   - mixed styles (cash-grab gradients and thick outlines next to the dark admin style)
   - too many corners and borders
   - inconsistent sizes
   - crowded edges
   - toasts and goal lines competing for the top
   Plan: one calm design kit (like the new admin panel) for the HUD, pop-ups, phone and Settings, with bigger touch targets and text, then before/after screenshots.

## Coded but NOT tested yet (test all of these together after the usage reset, then publish)
Morning test run Nov 26 (scheduled, Studio play-tests on PC and Galaxy S25 Ultra landscape; screenshots in docs/screens/morning-test/):
- [x] 1.8.9 easy fun-fact Skill Gates: tested on phone (fact above each question, 300 s timer, 3/3 passed, badge + "GATE PASSED"). New 🧪 test command "Un-pass all Skill Gates" (resetgates) to see a gate again.
- [x] Phone fit: pop-ups fit on the phone; staff panel shows the icon rail and "Players • Owner" on phones.
- [x] Test commands: Pass ALL Skill Gates, Set IQ work.
- [~] Delete Player Data fix and Settings → Reset my progress: NOT run on purpose (owner account must never be wiped). Needs a throwaway test account.
- [x] POOF animation before the 0-cell ending (🧪 replaydeath) and Brain Shredder: both play with no errors. Fixed: the staff panel now closes when the death replay starts; the dark overlays now cover the whole phone screen (bright bands at the edges before).
Before publishing: bump Config.Version to 1.8.9 and add a What's new line ("Skill Gates are now fun-fact gates, easy and fun!").

### Scheduled run Nov 25 evening (code only, lint clean, NOT tested yet). Commits d77c859 → 8511932
Test each in Studio on PC and phone size (iPhone in the device simulator), fix red Output errors, then bump Config.Version (1.9) and add a What's new entry.
1. **UI redesign (d77c859):** the phone is the main menu: a tall phone on the RIGHT (Config.UI.PhoneAspect/PhoneHeight), 3 labelled icons per row, a dock (Items, Maps, Settings), status bar, no title bar. New apps: 🎒 Items (coins, phone, perks, owned gadgets with USE, locked inventions; replaces the Gadgets app), ❓ Help, 🏅 Badges, 🚧 Gate, ☕ Coffee, 😴 Nap, 🐦 Pigeons. On screen only Phone + ⚡ Quick Play (left) and 🆘 Unstuck (top right); ⚙️ only in the lobby; staff 🛠 stays for staff. Chip row under the counter (animal stage, job title, stressed, comeback, not saving); "Overflow ×999" text gone. Settings in tabs (Sound, Graphics, Controls & Screen, Notifications, Gameplay, Info, Help, Danger zone with the hold-to-reset) with volume sliders (UI.slider, UI.tabs); last tab saved as settings.settingsTab. Full-screen dim behind pop-ups (covers the top inset). Dr. Wrinkles bubble: kit panel, accent name, hides after 6 s.
   - Check: phone fits landscape phones (it is now tall even sideways; apps may scroll), tutorial arrows now point at the Phone button, the Gadgets "remote" USE opens the old Gadgets screen.
2. **Gain path (8a78f34):** progress path strip under the chips (Job › Shift › Promotion › Next job, bar, GO button; suggests a break at stress 70). Minigame framework: MinigameService.lua (server: round length, MinShare, Grace, maxPerSecond checks) + Client/Minigames.lua. Job minigames: cashier Scan & bag, office File sorting, teacher/professor Grade papers (tap or swipe), doctor X-ray spot, scientist Mix colours, plus NEW jobs Courier (Hoppr dash, Main Street), Chef (Order up, new Café Kitchen workplace) and Engineer (Pipe puzzle, Office Tower). Cashier maths question removed. Lawyer and janitor keep their old non-maths tasks.
   - Check: every minigame fits a phone, the timer ends the round, pay/XP/promotions still work, closing mid-round doesn't break the next shift, new workplaces exist.
3. **Big life events (ec38951):** EventService.lua + 💌 Invites app. First invite after 10 min, then every 15–25 min, from a shuffle bag. 6 events (wedding, Grandma's 80th, graduation, moving house, runaway pet, blackout), 3 parts each (choices; grandma/moving/pet/blackout include a minigame). Lose path: silly choices pay off. New save fields (nil-safe): eventsDone, eventInvite, eventBag. Animals get no invites.
   - Test fast with the 🧪 Life event invite command.
4. **Genius Crossroads (c6f765b):** GeniusService.lua + 🌟 Genius app (shows when the Crossroads is open: career level 4 or IQ 140). 5 branches, each with 2 genius jobs, a signature minigame (pattern lock, launch, code the robot, lemonade stand, mate in one) and a 3-chapter story; finishing gives a badge (GeniusMath … GeniusChess, id 0) and 500 coins. New save fields: genius, geniusStory. The path strip's GO opens it at the top of a ladder.
   - Test with 🧪 Open Genius Crossroads. Check the chess board fits a phone.
5. **Intro cutscene (a9d0ef3):** Client/Cutscene.lua (camera keyframes, letterbox, fade, captions, Skip/Backspace/B; Reduced Motion = no flight). First join (no path, settings.introSeen not set) flies over the town to you and the doors. Shots in Config.Cutscenes.Intro are offsets from your character: tune them after seeing it.
   - Test: reset a test save's introSeen (or a fresh account), check the HUD comes back and the camera returns to normal after Skip.
6. **Test commands (b623cc3):** Set Life Stage, Promote, Unlock all inventions, Time of day (own screen), Weather (own screen, command "testweather"), Teleport to place, FPS overlay, Become an animal, Life event invite, Open Genius Crossroads. min 1, selfBelow 3.
7. **💬 Send feedback (8511932):** Settings → Info. SocialService:PromptFeedbackSubmissionAsync() in a pcall (docs: one per player per day, never opens for the place owner, so test with a non-owner account); toast fallback.
9. **Gain path redesign** (user idea, Nov 25), full plan in docs/Gain path redesign.md:
   - a clear progress path strip
   - a different real minigame for every job (no maths)
   - "Choose your genius" branches (math, physics, coding, business, chess), each with its own jobs, minigame and storyline
   - random story events from shuffle bags
   This comes right after the UI overhaul.
0. **TOP PRIORITY: real visual quality** (user, Nov 25: "the concept is very good, but the gameplay, map and UI feel really bad"). Root cause: everything is code-built (emoji icons, flat boxes, code-made buildings), with no real art assets.
   1. Pick ONE reference game (Grow a Garden or Pet Simulator 99, for inspiration only) and copy its HUD structure: a currency card top-left, 3–4 big round side buttons, one panel style, big chunky numbers.
   2. Real UI art: one consistent icon pack (a free licensed Creator Store kit, or icons generated with Studio's AI tools), one panel image that stretches to any size, a custom display font.
   3. Cut the HUD to the essentials: brain count, 3–4 buttons and the goal line. Everything else goes in the phone or a menu.
   4. Map: replace the code-made buildings, cars and trees with real 3D models from the Creator Store (scripts stripped), keeping the street layout.
   5. Have the fresh UI judge compare before/after screenshots against the reference game until it says the gap is gone.
   6. **Phone = the main menu** (target look: docs/reference/phone_target.jpg, a life-sim style phone):
      - a tall phone on the right side of the screen, glossy picture icons with a label under every one, a dock at the bottom, a status bar
      - apps: Items (inventory, where ALL gadgets and secret inventions go), Jobs/Shifts, Map/Hoppr, Shop, Settings, BrainTalks/BrainTok, Bank, Badges, Help
      - only a few contextual buttons stay on the screen (things that can't live in the phone, like Unstuck or Quick Play)
      - icons are real images (see "How real art gets in" below), not emoji

### How real art gets in
- **UI icons and panels:** PNG images. The user (or an AI image tool) makes them, and the Creator Store has free licensed UI kits. Claude uploads them with the Open Cloud key (it has asset write access) and wires them in as ImageLabels/ImageButtons. Panels use 9-slice images that stretch to any size.
- **3D models:** Claude searches the Creator Store from Studio (search_asset/insert_asset), strips any scripts, and the town builder places them (houses, shops, cars, trees, lamps) instead of code-made blocks. Blender is optional (needs the user's OK to install).

### Art pipeline (user, Nov 25)
- The user is installing **Blender** plus the **Blender MCP** add-on. After restarting the Claude app, Claude can control Blender for custom models (Brain Tower, Shredder, castle).
- App icons: the user makes them with a free image AI (Copilot/Designer, Bing Image Creator or ChatGPT) and drops PNGs in art/icons/ (see art/icons/README.md). Until then use a free Creator Store icon pack, not code-drawn icons.
- Order of preference: Creator Store assets (polished, free) → the user's image AI icons → Studio's AI generators (textures, meshes) → Blender custom models → Claude's SVG icons (last resort, flat).

### Morning test results (Nov 26) for the Nov 25 evening items
1. [x] UI redesign: phone on the right with picture icons + dock, Items app (USE buttons), Settings tabs with sliders, HUD (Phone + Quick Play, 🆘), all fit PC and phone. Fixed: Items descriptions shrank to unreadable (now wrap at 14 pt).
2. [x] Gain path: progress strip, job minigame (Mix the colour) on PC and phone, timer ends the round, pay + XP + report card. Fixed: (a) the server clock started when the intro opened, so reading the intro made the result "too late" and scored 0 — now it starts at START (new "mg_go"); (b) the shift report card popped over the minigame result — it now waits until the result is closed. Only the scientist minigame was played by hand; the other 8 minigames load through the same framework but were not each played.
3. [x] Life events: 🧪 invite → 💌 Invites → Go now → minigame. Fixed: (a) the story line was a toast covering the instructions — now it is in the minigame intro; (b) the 💌 app vanished after accepting, so a half-done event couldn't be continued — now it stays ("▶ Continue"); (c) the next part waits until the minigame result is closed. Not played to the end of all 3 parts.
4. [x] Genius Crossroads: 🧪 open → 5 branches → Chess → chapter 1 (mate in one). Fixed: white and black pieces looked the same (now white discs vs dark discs) and on a phone the board ran past the bottom of the pop-up (now smaller on phones).
5. [x] Intro cutscene: letterbox, captions, Skip (Backspace) → camera back to Custom, callback fires. Fixed: Skip now stops a camera move in flight; bars now reach the phone's screen edges, Skip button and caption moved clear of the notch. Tested through the module (the owner has a path, so the first-join trigger itself wasn't seen).
6. [x] Test commands: time of day, weather, teleport (lists places), FPS overlay, unlock inventions, life event invite, open Crossroads all work. (Set Life Stage / Become an animal not run, to keep the owner save as it was.)
7. [~] 💬 Send feedback: the button runs without errors and shows "Thanks! Your feedback window is open." but the real window can't open for the place owner (Roblox rule). Needs a non-owner account.
- Bus to work: works, it just waits 6 s (Config.Bus.WaitSeconds), so the 4 s check last night was too early.
- "Not at work" double message: fixed (no toast when the pop-up shows the same text).
- Fixed Nov 26 noon (tested in Studio): the server log shows the real version; the invite title starts with a capital; the 💌 app names the event in progress; the pet event minigame says "🐾 Find your pet" with paw-print text; "You looked stuck" only shows if you were trying to walk (still frees you silently). Config.Version = 1.9 with a "Real Life Update" What's new entry. Screens: docs/screens/morning-test/pet_event_intro.jpg, invites_in_progress.jpg.
- Still open (small): a runtime sound/image asset 203785492 warns "Asset type does not match" (yellow, not in the place or src); the report card can replace the phone if you open the phone right as you close a result; the invite title shows lowercase ("a runaway pet"); the pet event's minigame text talks about a parcel; "You looked stuck, so we freed you!" shows after a teleport command; a life event in progress is lost if you leave the game.

### Tonight's partial test (Nov 25, 21:45), for the 7:45 run
- ✅ The game starts with no errors (MinigameService, EventService, GeniusService load fine).
- ✅ New HUD: the progress strip (Job › Shift › Promotion, XP bar, GO), the career chip, and only Phone + Quick Play on screen.
- ✅ The new phone opens on the right in the reference style (icons with labels, clock card).
- ❌ BUG: Work app when not at work: the message shows twice (a toast on top of the pop-up title duplicates the pop-up text). Remove the toast when the pop-up shows the same text.
- ❓ CHECK: "Bus to work" didn't seem to move the player (still at the plaza, 0,5,20, after 4 s). Verify the bus/teleport.
- Not reached yet: the job minigames, life events, Genius Crossroads, intro cutscene, new test commands, feedback button, Settings tabs, Items app.

## Big ideas pack (user, Nov 26 noon): CODE ALL FIRST, then test together
**Status Nov 26 afternoon: all 18 CODED ([~]), lint clean, the server booted with no errors after #8. NOT play-tested yet. Config.Version = 1.9.1 with a "Big Town Update" What's new entry. Test each in Studio (PC + phone), then publish.**
The user picked these from Claude's idea list. Code them one by one (commit each, lint clean), then test them all in Studio on PC and phone. Kid-safe, parodies only, text in Content.lua, numbers in Config.lua, both paths plus animals.
1. [~] **Better building interiors:** when you walk in, it's clear where to go: glowing floor arrows, a sign over each station, a "📍 Go here" marker on the main spot, room labels, and a short "What to do here" line on entry.
2. [~] **Restaurants + restaurant worker job:** several kinds (pizza place, burger diner, sushi bar, taco truck, Brainrot Café for Lose). A ladder: dishwasher → server → cook → head chef → owner. Minigames: take the order, cook it (match the ticket), serve the right table, clean up. NPC customers sit at tables with order bubbles and tips.
3. [~] **Group shifts:** 2–4 players share one shift (one cooks, one serves, one cleans); a shared score, everyone gets paid, bonus for teamwork. Works solo too.
4. [~] **Your own house:** a home per player that grows with progress (Gain: flat → house → penthouse; Lose: cardboard box → messy room → pizza-box palace). Furniture bought with coins (price shown, all earnable), saved small.
5. [~] **Visit a friend's room/house:** a "Visit" button on a player (and on the town board); shows their badges, inventions, photo album and furniture. Read-only, no stealing or editing.
6. [~] **Town board** in the plaza: today's smartest, dumbest, top inventors, genius branches, best group shift. Tap a name → visit their house.
7. [~] **More life events:** talent show, science fair, town festival, rescue the kitten from a tree, first day at a new job (nervous mini-cutscene). Lose versions are funny.
8. [~] **Smart vs dumb cutscenes with dialogue choices** (like the school ones): a courtroom lawsuit with a big "OBJECTION!" moment (an original parody, no copied assets), plus a debate, a TV quiz and a science-fair judge showdown. Letterbox, camera cuts, 1/2/3 choices.
9. [~] **Animal jobs, animal friends, climbing back up:** dogs fetch newspapers, flies annoy picnics, worms help gardens grow; animal NPC friends with icon quests; a clear worm → fly → dog → human path.
10. [~] **Adopt an animal player:** a human player can ask to adopt a player who is an animal: "🐶 [name] wants to adopt you! Accept?" Accept or decline; the pet follows and can leave any time (a ✕ button), no Robux, no forced actions, block option. Adopter gets a pet badge; the pet gets treats/cells.
11. [~] **Genius endings:** one big finale per branch (math board, rocket launch, robot walks into town, your own shop on Main Street, chess world championship vs a parody grandmaster) + the Noble Prize ceremony.
12. [~] **Brainrot TV channel** in the square that gets dumber the dumber the server is.
13. [~] **Wrong signs + fake shortcuts** at low brain: signs point the wrong way, the map's "you are here" drifts; some dumb-only shortcuts lead somewhere silly (ball pit).
14. [~] **Lose-path joke jobs:** bubble-wrap popper, meme reviewer, upside-down sign holder (each with a silly minigame).
15. [~] **Seasons and weather:** rain with puddles and umbrellas, snow with snowmen and snowball fights, a Halloween week (kid-safe), shown in What's new.
16. [~] **Townspeople react** to your brain level ("Wow, Professor!" / "…are you okay?").
17. [~] **Pets that follow you:** won at events or bought with coins; they get smarter or sillier with you.
18. [~] **Photo mode with stickers** to share screenshots.
19. [~] **Scientists experiment on animal players** (user, Nov 26): Experiment prompt over animal players for Scientists, the animal says Yes / No / Block, then the Animal Experiments cutscene. Coded, NOT tested (needs 2 players).
20. [~] **Inventions overhaul** (user, Nov 26): Major Projects unlock at the Scientist rank (road shown in the lab), research phases are minigames, an Invention Hall with hover cards and a floating camera tour when you become a Scientist, and inventions that really do things (clean water fountains, clean energy free rides, cure check-up, climate clear skies, robot rides, translator phone for animals). Coded, server boots with 15 exhibits, NOT play-tested.

### Test run Nov 26 afternoon (Studio, PC size; screenshots in docs/screens/big-ideas/)
- ✅ Room guide (Pizza Palace card + rings), restaurant job (take job → dish duty with the pizza menu), home (buy sofa/TV/bookshelf, Go home → penthouse), inventions (water/fusion/robots/cure: 3 fountains, 6 solar panels, free check-up, free ride fare 0), Invention Hall (15 exhibits with live status) + the floating tour, rain (14 puddles), Noble Prize card, town board, Brainrot TV, Vs Mode debate cutscene, Brainrot Café (Lose-only drink), fake shortcut → ball pit, dog job (+12% climb), cat friend quest (+25% climb). No red errors.
- Fixed during the test: room card flooded by the 15 exhibits; debate showed the same answer twice; Vs cutscene filmed an empty spot when the partner is an NPC; rain drops too thin; NPC friend name tags filled the screen up close; ➜ and 🪙 showed as boxes; strip text cut off; perk text had the icon twice.
- Not tested (need 2 players): group shifts, visiting homes, adoption, experiments on animals, snowballs. Minigame START couldn't be pressed by the test tools this session (keyboard/mouse input didn't reach the button), so dish duty / serve / joke-job rounds weren't played by hand.

### Fun fixes (Nov 26 evening, from docs/Fun review.md) — tested in Studio, no red errors
- ✅ Batch 1: real sounds and music, faster pacing (job minigames 2.5 points, 4 s library reads, first life event at 2 min, Dog ~3 min), Gain tutorial 16 → 4 steps, Lose progress strip, short numbers.
- ✅ One matching 3D icon set: 35 glossy icons rendered in Blender (`roblox/tools/make_icons_blender.py`) for every HUD button and phone app; smart and really dumb players keep the white / neon icons. Sheet: docs/screens/icons-3d/sheet.png.
- ✅ Batch 2: number pops say what they mean ("+867.3M (+1.6 IQ)", Lose "(−2.2%)") beside the counter; Golden Brains appear near each player every 60-90 s (+brain in your direction, +15 coins on every path; admin `golden` spawns one); the first time you become each animal: gold NEW FORM UNLOCKED banner, confetti, "Animal book: 1 / 5", +25 coins, and the rest of the server sees "Sam is now a 🐶 Dog!".
- Still open from the review: Brainrot Rush minigame + cheaper swipes, 60+ facts with shuffle bags, Lose-path cosmetics shop, stage titles over heads, Lose leaderboard + New Game+, open Genius / Space earlier, hide stress early, a "titles look better" pass.
- ✅ Pre-publish test (Nov 26, 7:40 PM): Gain and Lose paths in Studio, no red errors. Fixed: the big centre number showed 10 digits (now "−5.3B"), the coins chip was hidden on the Lose path (now shows once you have coins), and the Lose strip steps were cut off ("Barely human" → "Barely"). The phone-size simulator didn't accept a device name this time, so there was no phone check.
- 🚀 **Published 1.9.2 "Fun Update"** to "brain game" (Cult of the 39, public) via File → Publish As → Overwrite: "Successfully published!". Dev copy saved at version 121.

## 1.9.3 phone fixes (Studio-tested Nov 26, iPhone 17 Pro size)
- ✅ Own name/job tags hidden from yourself; guide arrow small, plain, just over your head (at waist height the body hid it)
- ✅ Vs Mode sign is now a real standing board in the board row (no floating billboard over the buttons)
- ✅ Sprint button beside jump
- ✅ Walk with the phone open (no dark cover, thumbstick free; walked 19 studs with it open)
- ✅ Restaurant Worker can work at any restaurant (Burger Barn opens Dish duty)
- [ ] Next ⏭ button in work rounds: coded, not yet Studio-tested
- ✅ Phone home screen fits on one screen (no scrolling): Bus & Map, Work/Jobs, eBooks, BrainTalks, Home, Items, Settings + More (all other apps). Icons whose picture fails to load show their emoji (phone + HUD). Tested phone + PC, Gain path; Lose path uses the same code (not played)

## Next (from the user via the cloud chat, Nov 26 late)
- ✅ Replace the friend's wedding life event with a non-romantic one (Roblox rules ban romantic events)
- ✅ Job minigames: 15–30 s, end as soon as the goal is met, visible goal (3/6), server check allows fast finishes
- [ ] Icons + pop-ups: one polished consistent style, crisp at phone size
- [ ] More real 3D models (Blender / free Creator Store, scripts stripped, credited) instead of part-built props
- [ ] Harsh review by tester agents in Studio → docs/Harsh review.md, then fix worst first

- Dec 2, 2026, 8:55 PM: **1.9.5 "Clean Screen" published** to Lose/Gain a Brain Cell (public, Cult of the 39) by Claude at the user's request (computer use: File → Publish As → Cult of the 39 → Lose/Gain a Brain Cell → Overwrite → "Successfully published!"). Build = commit 114097b. Save format unchanged.
