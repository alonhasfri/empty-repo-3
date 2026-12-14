# Studio test checklist for the branch `claude/vacation-checks`

Everything on this branch was written without Studio, so **nothing has been play-tested yet**. Work through this list in Studio (PC and the iPhone emulator) before merging or publishing. Tick each box. If something breaks, paste the red Output error into a chat.

How to start:
1. In Studio open the dev copy, start `rojo serve` and connect (see CLAUDE.md), with the branch `claude/vacation-checks` checked out.
2. Press Play. **Output must show no red errors.** Do this first, before any other test.
3. Admin remote, for the tests below: `Remotes.Request:InvokeServer("admin", {cmd = ..., target = userId, arg = ...})`.
4. Afterwards, put your test account back (Gain, 70B cells: `setpath Gain`, `setcells 70000000000`).

---

## A. Round 1 fixes (live as soon as the branch is used)

### Anti-cheat cooldowns
- [ ] **Journalist** (Gain, IQ 100+): publish a headline → it works and you get brain cells. Publish again at once → "📰 The editor needs a minute". After 60 s it works again.
- [ ] **Lose apps** (Lose path): post a dumb comment, click a clickbait card and close it, play Steal A. Normal speed still works every time, with no "nothing happened" moments. (The limit is 2 s between actions.)
- [ ] **Inventions Lab**: build an invention (win its minigame) → it completes. Build a second one within 30 s → the minigame plays but nothing completes. That's expected; after 30 s it works.
- [ ] **Staff quiz** (admin `quiz`, then answer from the player): a wrong answer says "❌ Wrong!", and any second answer says "One try per quiz!".
- [ ] **Tester rank**: `golden` and `schoolbell` work on yourself but are refused on another player.

### Saves
- [ ] Join, play a bit, leave, rejoin: progress is kept and there's no 15-second wait.
- [ ] **Reset my progress** (Settings, hold the red button): rejoin → the save is fresh and stays fresh after waiting 2 minutes (no old data coming back).
- [ ] Wait for an autosave (60 s) while playing normally: no warnings in Output.

### Smart ending bug
- [ ] On an account that already has the smart ending: walk through the **Lose door** (not the Prestige button), then come back to Gain and reach IQ 200 (admin `setcells 140000000000`). Pick a title → the party, coins, +1 Prestige and the announcement all happen.

### Kid-safety text
- [ ] Staff `kick` and `warn` with a reason: the player sees the reason (filtered). A warn with no reason says "Please follow the rules."
- [ ] Joke ads show "🧦 SOCK ALERT", and the crayon chore says "Colour on the table".
- [ ] The scam phone shows the game note before you buy.

### Performance bits
- [ ] Lose path, get embarrassed (a viral comment): the meter still goes down smoothly enough, now updating every 2 s instead of every 0.5 s.
- [ ] Night time: closed shops and houses no longer glow inside. Open buildings still have lights.
- [ ] Settings → Low detail ON: bloom and sun rays go away. Low detail OFF: they come back.

### Round 2 cheat and save fixes
- [ ] **Career resets on a new run:** reach a job's top level, then switch path (or Prestige) and come back. Your ladder starts at level 1 again, and Genius jobs and the Inventions Lab are locked until you earn them again. *(This is a design change: if you'd rather keep careers across runs, remove the `data.career = nil` line in BrainService.startPath. Genius would then stay open with the old level.)*
- [ ] **Daily quests:** finish quests on Gain, switch to Lose the same day. You get new quests, but they show no coins and give no bonus. The next day, both pay normally.
- [ ] **Gadgets:** use the robot or pigeons, switch path and back. The cooldown is still running.
- [ ] **Adopt:** a human with a pet can't adopt a second animal.
- [ ] **Inventions:** build an invention someone already invented: no lag, and Output shows no DataStore throttling warnings.
- [ ] **Weekly pay board:** an admin-boosted account (after `setcells`, etc.) doesn't appear on it.
- [ ] **Meteors:** after dying (as a rock), meteors can't be caught.

## B. Balance switches (`Config.Balance`, all OFF by default)

- [ ] With the live values: the Library and theater work as before (no cooldown message), and Lose jobs and comeback are unchanged.
- [ ] The Library now has **52 facts**: read several books and check the questions vary and the answers are right.
- [ ] To try the proposal (`docs/vacation/BALANCE_2.md`), set: LibraryCooldown 15, LibraryRepeatFactor 0.5, TheaterCooldown 15, LoseJobMult 3, AnimalLose `{ { below = 1e6, mult = 2 }, { below = 2e9, mult = 1.5 } }`, ComebackStartCells 50e9. Then:
  - [ ] A second Library book within 15 s → "📚 Next book in N s".
  - [ ] Lose job pay feels bigger (about 3×).
  - [ ] As a dog (`setcells 1000000000`), a scroll or a comment removes more than before.
  - [ ] Die and "come back smart" → you start "barely human" (about 50B) instead of at 1 cell.
  - [ ] Decide which values to keep live.

## C. Smooth restyle (`Config.SmoothRestyle.Enabled`, OFF by default)

The full list is in `docs/vacation/SMOOTH_RESTYLE.md`. In short:
- [ ] With it OFF: looks change exactly like today (`setcells` 120e9, 70e9, 40e9, 1e9 and back to 70e9).
- [ ] Turn it ON, then repeat. No big freeze; for 1–3 s the town is part old look, part new. At the end, nothing is left half-styled: building tops, decor, pavement and old-map props all match the look.
- [ ] Switch looks back and forth quickly: the final look is the last one you picked.
- [ ] Low detail on and off while a restyle is running.
- [ ] iPhone emulator plus MicroProfiler (Ctrl+F6): compare the frame times with the setting off and on.

## D. Streaming (`Config.Streaming` plus Studio's Workspace.StreamingEnabled, OFF by default)

See `docs/vacation/STREAMING_PLAN.md` for how to turn it on and the full checklist. Do this last; it's the riskiest.
- [ ] With it OFF: everything works as today (teleports, bus, ride, the castle, space, the Inventions Lab).
- [ ] Turn it ON (Workspace.StreamingEnabled = true and Config.Streaming.Enabled = true), then:
  - [ ] Join on the iPhone emulator and walk to every district: buildings appear and get the right look.
  - [ ] Every teleport, bus and ride lands on solid ground, including the far Inventions Lab, the castle and space.
  - [ ] Every station prompt works.
  - [ ] Animals can still use their wordless menu.

## E. Before publishing
- [ ] `cd roblox && selene src` → 0 errors that matter.
- [ ] Output clean on both paths and as an animal.
- [ ] Bump `Config.Version` and add a What's new entry if you publish these fixes.

## Inventions Lab and Return pads (Dec 13)
Files: `Services/InventionLab.lua` (labels, lights, guide strips, portal prompt), `Services/ReturnPad.lua` (new), `Services/CastleService.lua` (two pads). Numbers `Config.OffMap`, text `Content.OffMap`.
- [ ] Press Play: no red errors in Output mentioning ReturnPad, InventionLab or CastleService.
- [ ] Go to the Inventions Lab as a Scientist (Science Lab → pick an invention). The hall is clearly brighter (light ceiling, lighter walls), no dark corners near the exhibits.
- [ ] Every name plate in front of a pedestal is readable from where you stand: cyan text with a black outline on a dark slate panel, not squashed, tilted up toward you. Same for the hall title and the portal sign.
- [ ] Each machine has a coloured glow around its pedestal (PointLight 2.5 / range 14); no new shadows flicker.
- [ ] A cyan neon strip runs on the floor from the portal to a ring in the middle; you don't trip on it (no collision).
- [ ] Near the portal a "🏠 Return pad / Back to town" prompt shows. Holding it takes you to the Science Lab with "🏠 Back in town!". Walking into the portal still works as before (only one teleport, no double toast loop).
- [ ] Low detail mode ON: the lab still looks fine without the lights (labels stay readable because they ignore lighting).
- [ ] Castle white room (after the void fall): a green glowing pad with a "🏠 Back to town" sign is behind you on the left. Holding E takes you to the lobby.
- [ ] Endless Hallway: a pad sits at the start, left side. Its prompt does NOT pop up where you land after a turn (reach 6). Using it takes you to the lobby; re-entering the hallway (from the castle hall door) starts at step 0.
- [ ] Use a pad twice within 3 s: the second press does nothing (cooldown).
- [ ] Phone size (iPhone 17 Pro): the pad sign is readable and the prompt is tappable.
- [ ] Already had exits (just check they still work): Castle entrance hall "Back to Brainville" door, Moon "🌍 Back to Earth" rocket, ball pit exit door (DumbWorldService), home "Leave" door.

## Street life (Dec 13)

People walking on the sidewalks (`Client/StreetWalkers.lua`) and extra street props (`Services/StreetLife.lua`). Both are OFF by default in `Config.StreetLife`. Built from the Gemini map review, section (a) items 2 and 4.
- [ ] With both OFF: nothing changes. Output has no `[StreetLife]` or `[StreetWalkers]` lines, there is no `ReplicatedStorage.StreetLifeLanes` and no `workspace.StreetProps`.
- [ ] Turn on `Config.StreetLife.Props = true`, then press Play. About 8 s after joining, Output says `[StreetLife] placed N street props` (N should be up to 150).
  - [ ] Walk the plaza edge and a few streets on both sides of the river. Benches, bins, planters, vending machines, poster boards and one bus shelter per road look tidy. None stands on the road, in a doorway, on a prompt, on the spawn, inside a building or inside another prop.
  - [ ] Vending machines and posters show parody names only (Brain Juice, Fizzy Thinks…), no real brands.
  - [ ] Every prompt near a prop still works, and nothing blocks a door.
  - [ ] Change the look (`setcells` 120e9, then 70e9, 60e9, 40e9, and Gain with a high IQ). The props follow each look: realistic grey/glass with no warm colours, toon bright with flat colours, low-poly washed out. Sign text changes font, and scrambles at a low brain.
  - [ ] Settings → Low detail: bushes, posters and the small pieces disappear; benches, bins and shelters stay. Switch it off: they come back.
- [ ] Turn on `Config.StreetLife.Walkers = true`, then press Play.
  - [ ] Up to 8 blocky people walk along the sidewalks near you, with swinging arms and legs. They turn around at the end of a sidewalk and never walk on the road (except across a crossing).
  - [ ] Walk 200 studs away: the walkers reappear on the sidewalks around you, not popping up right in front of the camera.
  - [ ] You walk through them (no bumping), the camera doesn't zoom in when one passes behind you, and clicks and prompts go through them.
  - [ ] Low detail ON: at most 3 walkers. Effects slider at 0, or Roblox's Reduced Motion: none. Turn them back on: they return within 2 s.
  - [ ] Inside a room or at a far place (Inventions Lab, castle, space): no walkers float in the air.
  - [ ] Both paths and as an animal (`setcells 1000000000`): walkers look the same and nothing errors.
- [ ] iPhone emulator plus MicroProfiler (Ctrl+F6): frame time with both ON is close to both OFF.
- [ ] Output clean (no red errors) with both ON.

## UI pass (Dec 13)
Switches are in `Config.UIPass` (all ON by default; set one to `false` to get the old behaviour). Test on the iPhone emulator (844x390 landscape) and on PC.
- [ ] **1. Phone clear of the controls.** iPhone emulator, open the 📱 phone, then Brain Road, Daily Spin and BrainTok (Lose path). The phone stands between the thumbstick and the jump button; nothing covers the jump button or the bottom-left stick. You can still walk and jump with it open.
  - [ ] Try a 16:9 phone (e.g. iPhone SE, 667x375) and an iPad: the phone still fits between them (a bit shorter if needed) and its Home button and X are reachable.
  - [ ] On PC (no touch) the phone is still on the right like before.
  - [ ] Rotate / resize the emulator with the phone open: it re-centres.
- [ ] **2. HUD hides behind menus.** Open the phone, any pop-up (Settings, a shop card) and a minigame (Job Center shift): the player card, goal line, objective banner, Quick Play column and stress bar disappear. Close it: they all come back within a quarter second, exactly as before (an objective that was showing shows again; one that was empty stays hidden).
  - [ ] Open one pop-up right after another (e.g. a shift report after a minigame): no flicker of the HUD in between.
  - [ ] During the 10 s calm start the Quick Play column still waits, and the lobby title still shows only before you pick a path.
- [ ] **4. Goal distance off the map.** Go to the Inventions Lab, the castle and the Moon: the goal line shows only the goal (no "• 3554 m") and the yellow ground arrows are gone. Back in town the metres and arrows come back. Your home (pocket room) also hides them.
- [ ] **5. Brainville Times.** Gain path, admin set IQ to 200 (World's Smartest scene): each paper is small, upper right, one at a time (no stack in the middle), and the red X (top right, 48 px) skips the rest. The TV "Breaking news" and the title picker still follow.
- [ ] **9. Photo mode.** Phone → Camera: Frame / Clear / Snap / Close are 56 px tall; on touch they sit at the top, clear of the stick and jump button; stickers in the tray are 56 px. Snap still hides the controls.
- [ ] **11. 3D buttons and cards.** In each look (toy start, cash grab `setcells 60000000000`, washed `setcells 40000000000`, glass IQ 100+, fancy IQ 135+): buttons and cards have a darker lip under them, a lighter top, and a darker outline; pressing a button makes it sink (the lip gets thinner, the shine goes) and it pops back up when you let go, even if your finger slides off. Washed stays flat on purpose.
  - [ ] Glass and fancy pop-ups (e.g. an Inventions Lab card: BUILD IT / Back to town) now look 3D; text on buttons is still readable and never covered.
  - [ ] Phone Brain Road: the NEXT card's GO is slimmer and the bar / "% there" end before it. The phone Home button is 140x48.
  - [ ] Big buttons (Ignore all headlines, the World's Smartest picker, Steal A word) are at most 60 px tall on a phone and their words still fit.
  - [ ] Scroll a long list (Settings, Items) and open/close pop-ups quickly: no layout jumps, no stray lips left on screen, Output has no red errors.

## Rooms smaller and fuller (Dec 13)
Files: `Services/Rooms.lua` only, numbers in `Config.RoomPass` (OFF by default). Map review item 6.
- [ ] With `Config.RoomPass.Enabled = false`: press Play, walk into the Mall, School, Café and a restaurant. Everything looks and works exactly as before (same lamps, EXIT sign, furniture spots).
- [ ] Set `Enabled = true` and press Play. No red errors in Output mentioning Rooms. A yellow "[Rooms] ... inner walls were removed" warning is OK but write down which building it names.
- [ ] Walk into every furnished building (Mall, Diner, Supermarket, School, University, Cinema, Café, Hospital, Office, Job Center, Courthouse, Lab, the restaurants, the Brainrot Café). Each one is a smaller room with inner walls that match the building's wall colour and a ceiling about 14 studs up, with lamps under it. Nothing pokes through the ceiling or a wall.
- [ ] In every room, use every prompt you see: station "Open", workplace "Work", "Talk" spots, room actions (arcade, plushie, cereal, sleep, paper, board, fridge, mystery drink, Eat here, Beg for scraps), the counselor, and Sit on a chair and a sofa. None is inside or behind a wall.
- [ ] The green EXIT sign hangs over the door, under the ceiling, and "Leave" by the door works.
- [ ] The tables keep their chairs around them (restaurants, café, diner), the classroom still has the teacher in front of the desks, the debate stage, therapy corner, election podium and mouse maze still have their person next to the Talk spot.
- [ ] Decor: in the bigger rooms there is a waiting corner near the door (rug, two grey sofas facing each other, a coffee table), a low partition with a plant on the other side, plants in the back corners and a few plain posters on the walls. None of it blocks a prompt or the doorway, and you can sit on the sofas.
- [ ] Conversations (School teacher, Hospital, Courthouse, Cinema debate): the camera cuts don't end up inside an inner wall.
- [ ] Lose-path school bell (admin `schoolbell`): you are moved to the classroom and land inside the room.
- [ ] Unstuck (🆘) inside a smaller room still puts you outside the front door.
- [ ] Room guide (RoomGuide): the rings and the path line still point at the spots, and the path doesn't try to go through an inner wall.
- [ ] Inventions Lab hall (Science Lab, the exhibits along the back): all exhibits are reachable. If the Lab looks wrong, add `lab = true` to `Config.RoomPass.Skip`.
- [ ] As a dog (admin `setcells` 1000000000): you fit through the room and can still "Beg for scraps" in a restaurant. Put cells back afterwards (70000000000).
- [ ] Phone size (iPhone 17 Pro emulator): rooms feel less empty, prompts are tappable, and the frame rate is no worse than before (each room adds at most ~4 walls/ceiling + 25 decor parts, no shadows).
- [ ] Try `Scale = 0.6` and `0.8` to see which looks best; keep the one you like.

## Gemini extra: readable big titles (Dec 13)
- [ ] Unlock a milestone (Brain Road), get PROMOTED and watch an ending party: the big title now sits on a soft dark rounded box, readable over bright buildings, and still pops in with its bounce.

## Save safety, part 2 (Dec 13)
- [ ] Join, play, leave and rejoin straight away: no waiting (a normal leave frees the save at once).
- [ ] In a live test with 2 servers (or Studio Team Test), join server A, then join server B while still in A: B waits for A's save lock (up to about 70 s) instead of taking it after 15 s. If B does take over, A kicks you with "You joined the game from another server…" instead of letting you play on a save that never saves.
- [ ] Shut down a server with players in it (admin `shutdown`): Output shows no "save failed" warnings and everyone's progress is there after rejoining.
- [ ] Reach IQ 200 and pick a title, then leave within 2 seconds: when you rejoin, the 1,000 coins, +1 Prestige and the trophy are there. A normal play-through still shows the party about 4 s after the title.
- [ ] `Config.SaveLockStaleSeconds` (70) must stay larger than `Config.AutosaveSeconds` (60).

## Kid-safety text, part 2 (Dec 13)
- [ ] Lose HUD pass buttons read "🎩 DUNCE CAP" and "📢 LOUD ENDING"; the Shop shows "Dunce Cap (joke pass) 🎩" and "Extra Loud Ending".
- [ ] Reaching 0 brain cells: the ending card says "U TURND IN2 A ROK 🗿 BCUZ U HAV NO BRAIN SELLS".
- [ ] School bell (admin `schoolbell`, stand outside the School): texts and the NPC tag say "hall monitor" (🦺), and dodging it says "(Class still counts.)".
- [ ] Settings → Horror Off, then talk to the Perfectly Average guy 5+ times: no "watching you" or "the numbers stop" lines. With horror on, all 6 lines still appear.
- [ ] Staff `ban` with a typed reason (test account): the ban screen shows the filtered reason. The staff log still has the original.
- [ ] Comments app: the lost-dog post is gone (now a park cleanup post). The Brainrot Café's free drink says "🌈 Rainbow slushie".

## Honest money: real prices and ownership check (Dec 13)
- [ ] While every pass ID is still 0, the cash-grab HUD shows **no** pass buttons (they couldn't be bought anyway). The "💡 HINTS" button for the retired Extra Hints pass never shows.
- [ ] After you create a pass on Roblox and paste its ID into Config.GamePasses: its HUD button and Shop card show the **real** Robux price from Roblox, even if Config's `price` differs.
- [ ] Buy a pass in Studio (test purchase): it's granted. A pass you already own doesn't show a HUD button.
- [ ] If Roblox is slow to confirm a purchase, the pass is granted next time you join (the existing join check).

## Anti-cheat part 3 (Dec 13)
- [ ] Finish an invention: the Noble Prize pop-up appears, and "Refuse" still gives the "Perelman" badge. Without a prize pop-up, the refuse request does nothing.
- [ ] Project test day (old step-by-step projects): answer the last question → the 6-second countdown → the invention completes **once** (one prize, one announcement).
- [ ] Job and genius minigames: a normal win pays as before. The score counted is at most the goal +3 (`Config.Minigames.MaxOverPass`); a real player reaches about the goal anyway, because the round ends at the goal.
- [ ] A Hoppr group ride where one rider leaves mid-ride: there are no errors, and the others arrive normally.

## UI review D: ending reward cards (Dec 13)
Fire the test hook from the client: `game.Players.LocalPlayer.PlayerScripts.Client.Cutscenes3.CutsceneTestHook:Fire("party_smart")` (and `"party_chaos"`).
- [ ] Smart party: about 2 s in, three cards pop in one by one (🪙 +1000 coins, ⭐ Prestige 1, 🏆 New: Brain Trophy), gold / blue / orange, rounded, dark outline and a lip under each.
- [ ] Chaos party: same three cards in pink / green / purple (🦆 New: Chaos Crown).
- [ ] The cards sit in the lower middle, above the bottom black bar, and do NOT cover the big title or its subtitle (PC and iPhone 17 Pro landscape).
- [ ] Labels readable (at least 14 px), the trophy name wraps to two lines without being cut off.
- [ ] A real ending with no trophy (d.trophy nil) shows only two cards, centred.
- [ ] Reduced Motion on (or Effects slider at 0): cards appear without the pop/bounce.
- [ ] Press Skip halfway through: the cards vanish with the scene, no cards left on screen, no red Output errors.
- [ ] Set `Config.UIPassEnding.RewardCards = false`: the old caption line comes back on the black bar.
- [ ] Output has no red errors.

## UI review B: HUD (Dec 13)
Flags: `Config.UIPassHud` (all ON). Files: `Client/Hud.lua`, `Client/Guide.lua`. Test on the phone emulator (784x360 or iPhone 17 Pro sideways) and PC.
- [ ] Gain path, IQ < 75: the card's next-step line reads in full ("Library: IQ 75 = your first job") with the Library icon in front, no "…". Short lines use 1 line, long ones wrap to 2 and the card grows; the progress bar and GO sit in a row under the text.
- [ ] Gain path with a job (`setcells` to IQ ~90, take a job): "Work shifts: x/y → ..." shows the Work icon and fits in 2 lines; the chip under the card shows the Jobs icon + job title (no 💼).
- [ ] Lose path: "🐶 Next form: ..." keeps its animal emoji (no icon), wraps to 2 lines if needed.
- [ ] Tap the card text: the Brain Road opens. Tap GO: it goes to the right place. GO is ~56x44 px on screen; the tutorial "Tap GO" arrow still points at it.
- [ ] Goal pill (top centre): text is at least 14 px on screen; on the Gain path it shows the Library / Jobs / Work icon instead of 📚 / 💼 / ⏰; on the Lose path the ClickBait icon instead of 📰; animals keep their emoji. The pill never overlaps the player card on a small phone.
- [ ] Corner buttons (🆘 unstuck, 🛠 staff for admins) are at least 44 px on screen; the 📱 Phone button is ~56 px tall with a 14 px "Phone" label; it still dodges the jump button.
- [ ] IQ / coin chips on the card and the status chips under it are at least 14 px and not clipped.
- [ ] Stress (Gain) / embarrassment (Lose) bar is now a small dark box just UNDER the player card (under the chips row when chips show), label >= 14 px, nothing at the bottom middle any more. It fills as stress rises; "TOO STRESSED" shows when frozen.
- [ ] Open the phone / any pop-up / a minigame: the card AND the stress box hide; close it: both come back.
- [ ] Settings → counter position (top centre / top right / bottom right / big counter): the stress box follows the card and stays on screen.
- [ ] With a gadget in the hotbar: nothing jumps at the bottom (the old hotbar lift no longer moves the stress bar).
- [ ] Output has no red errors. Turning `UIPassHud.CardGoalTwoLines` / `StressUnderCard` / `UseIcons` to false brings back the old layout.

## UI review C: minigames fit on phones (Dec 13)
Flag: `Config.UIPassMinigames.FitPhone` (ON). File: `Client/Minigames.lua`. Test on the phone emulator at 784x360 sideways (and 844x390), then PC. Start each game from its job / genius / Lose job / invention / animal (or the `testMinigame` hook) and press START. For every game: the timer row is one slim 30 px row with the time bar inside it, the WHOLE play area and every button are visible with no scroll bar, buttons are at least ~48 px tall, text is at least 14 px.
- [ ] Start card: the how-to text, goal line and a 48 px START all fit; after the round, "Again" and "Break" sit side by side and nothing is cut off.
- [ ] Lawyer `objection` (and the Lose "NUH-UH!" job): the quote is ~28 px max (not ~44), wraps inside the bubble, and OBJECTION! / Fine buttons are fully on screen (~56 px).
- [ ] Lawyer `clues` (and the Translator invention): the clue card is on top, the 3 answers sit side by side in one row, long answers wrap at >= 14 px.
- [ ] Cashier `scan`: the item fits the belt lane (no longer pokes into the timer), the two bag buttons show after the beep and are fully visible.
- [ ] Scientist `colors`: two swatches, then 3 paint buttons and Empty / Done rows, all ~48 px.
- [ ] Grid games `pipes`, `xray`, `dash`, `mate`: the whole board is visible without scrolling (tiles are smaller on a phone: check they are still tappable); dash arrows ~48 px; chess hint sits left of the board.
- [ ] Card + row games `files`, `grade`, `order`, `dishes`, `serve`, `memes`, `pattern`, `trash`: card on top, buttons below, all visible; grade / meme text stays a normal size.
- [ ] Tap games `mop`, `sweep`, `sleepy`, `bubblewrap`, `signhold`, `rhythm`, `circuit`: every tile is visible; bubble wrap has 3 full rows of ~50 px bubbles; circuit lights (48 px) never overlap.
- [ ] `catch`: the field is shorter, the ⬅️ ➡️ buttons are ~48 px and fully visible.
- [ ] Genius `launch`: field, then ONE row with ➖ angle ➕ and ➖ power ➕, then LAUNCH; all visible. `robot`: map | arrow pad | program + CLEAR / RUN stacked; arrows ~48 px. `lemonade`: weather + result on top, price and cups rows on the left, a tall "Open the stand" on the right.
- [ ] Invention and animal skins (worm mop, fly/bee sweep, battery mop, smog sweep...) look the same as their base game.
- [ ] PC size: every game looks like before (FitPhone only changes phones). Output has no red errors. `FitPhone = false` brings back the old sizes.

## UI review A: phone, spin, BrainTok, 3D (Dec 13)
Switches are in `Config.UIPassPhone` (all ON; set one to `false` for the old behaviour). Test on a phone emulator at 784x360 (landscape) and on PC.
- [ ] **1. Phone 100 px clear of the controls.** 784x360 emulator: open the phone, Brain Road, Daily Spin and BrainTok (Lose path). There are at least 100 real pixels between the phone and the jump button, and between the phone and the thumbstick zone (`ControlClearance`, `JoystickZone`). The phone shrinks a bit if it has to (never under half the screen height). PC: phone still on the right.
- [ ] **4. Daily Spin.** Phone → Daily Spin: the wheel fits the free height (no part of it under the Home bar), the green SPIN button is pinned just above the Home bar and never scrolls away. Spin once: the wheel turns, the prize shows as a toast and in the line under the wheel, the button turns into "next spin in...". Scroll down: odds, duplicates and the wardrobe are all there. `SpinFitWheel = false` = the old layout.
- [ ] **5. BrainTok.** Lose path → BrainTok: the picture is top-left, the ❤️ / 💬 / ↪️ counts sit in their own column on the right (never on the picture), and under the picture the author ("@buttonboss") is on one line with the post text wrapped under it (no overlap; long titles end with "..."). SWIPE is visible without scrolling. Swipe a few times: the old card slides away, no leftovers. Washed look (`setcells 40000000000`): the words on the card stay white.
- [ ] **7. One 3D recipe in all 5 looks** (toy start, cash grab `setcells 60000000000`, washed `setcells 40000000000`, glass IQ 100+, fancy IQ 135+): every button and card has a 2-3 px dark outline, a ~5 px darker lip under it, a soft lighter top half, and a pressed button moves down 3 px (free-standing buttons like X and Home move; buttons in lists sink into their lip). The phone has a lip in every look, the X and Home buttons are 3D in every look. The cream (fancy) pop-up, the purple (cash grab) pop-up and the phone look like the same game. Washed is 3D now but still grey. `OneRecipe = false` = the earlier look.
  - [ ] Text on every button is still readable; no stray lips left after closing pop-ups; HUD cards (player card, objective pill) have the outline and lip in glass / fancy / washed (note: Hud.lua repaints some HUD strokes itself).
- [ ] **8. Button sizes.** Buttons with no size of their own are 56 px tall; no button is under 44 px.
- [ ] **12. No notch.** The phone has no black notch and no clock / signal / battery line; the X and the app title sit higher, and apps have ~18 px more room. The X is not clipped by the phone's rounded corner. `NoNotch = false` brings them back.
- [ ] Output has no red errors after opening every phone app once in each look.

## UI review follow-up fixes (Dec 14)
- [ ] Robot (coding genius) minigame on a tall phone (e.g. 932x430 in the emulator): the maze and the arrow pad don't overlap.
- [ ] Daily Spin on a short phone: the wheel shrinks so the odds line (60/30/10) is visible without scrolling. Order: wheel, then "one free spin", then the odds.
- [ ] Hold the GO button on the player card while the card updates, then let go: GO isn't left 3 px too high.
