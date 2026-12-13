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
