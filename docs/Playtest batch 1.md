# Playtest batch 1 (Dec 2, 2026): report only, no fixes

**Who played:** Claude, acting as a new kid player on a phone (iPhone 17 Pro, landscape), then a quick PC-size pass.

**Build:** 1.9.4. This is the dev copy, which is not published. It includes:
- the Genius cutscene,
- the Work and Bus merge,
- the auto-texture pass,
- the bug sweep.

**Tools used:**
- Studio MCP, with real button presses through `GuiService.SelectedObject` + Return.
- The admin test commands.
- Code reading for the coordinator's list.

**Screenshots:** `docs/screens/playtest-batch1/` (numbered 01 to 23, referenced below as [01] and so on).

**Earlier work this builds on:**
- `docs/AI playtest panel.md` (the 4 personas),
- the staff bug sweep. The sweep was run on Nov 28: 19 Gain screens and 17 Lose screens, no red errors, and 4 small buttons, since fixed.

**Not covered (be careful with these):**
- **A truly empty save, and the on-screen door picker:** deleting the test save (`wipedata`) was blocked by the safety check, since it's permanent. The start was simulated with `resettutorial` + rejoin instead.
- **Life events:** not opened this batch.
- **Other shops:** only the Store (passes) was opened. The Brainrot Mall stands and the Phone Shop were not.
- **Jobs:** only Cashier was played. Every other job was checked in config only.
- **The Vs cutscene:** it couldn't be started alone, because every role was locked.
- **A real night for the lighting bug:** confirmed in code only (see #1).
- **Small Android phones:** not checked.

---

## Top 20 problems, worst first

| # | Type | Problem | Where |
|---|---|---|---|
| 1 | **Bug** | **The dumb look "resets" to the regular look.** At night, `DayNight.lua` (lines 86-91) pulls `Lighting.Ambient` toward the night colour every second and sets `OutdoorAmbient` to the night value. Nothing puts the look's own lighting back in the morning (`Style.applyLighting` only runs when the look changes). So after one night, the cartoon and low-poly tint is gone until your brain level changes. There's a second cause: `Weather.lua` (lines 97-102) saves the fog density once, at the first weather, and puts that old value back after every rain or fog, even if the look has changed since. | Lose and every look |
| 2 | **Bug** | **The tutorial on phones:** the jump button sits on top of the NEXT button, the joystick shows over the card, and the black bars stop short of the screen edges. `Tutorial.lua` never hides the touch controls or uses the full screen. (The same fix was already done for the brain ending.) [02] [11] | First 60 s |
| 3 | Annoyance | **The first minute is reading.** The Gain tutorial is 9 cards, about 1,600 characters, before you can play; the first card even says "Read every word". The intro flyover then ends on the plaza "at the two doors", but the doors are on the screen now, so it swoops down to empty ground. The tutorial text is in `Tutorial.lua`, not `Content.lua`. [02] | First 60 s |
| 4 | **Bug** | **The Lose "dumb friends" crowd stands on top of you** and blocks the view. Their name tags overlap into one gibberish line ("eclipPenguinCactus3gghhh") across the middle of the screen, and in animal form they cover the stats panel and buttons. Brain cells also dropped 60B → 56B within seconds of arriving. [12] [17] [18] | Lose path, animals |
| 5 | **Bug** | **Pop-ups stack on top of each other.** The "fun fact: I read it / SKIP" interrupt opens on top of the phone (BrainTok) and covers half the screen. "You are now: 🐶 Dog" is then drawn straight over it. As a worm, the fun-fact pop-up came up **completely empty** (just a 🗿 icon). [14] [15] [18] | Lose path |
| 6 | **Bug** | **Quick Play can be cheated.** (a) On the Lose path *any* answer that isn't right wins, even a number that isn't on screen (`choice = 99`), because the server never checks the choice is 1 to 4. (b) Starting a new round just replaces the old one, and the cooldown is only set when a round *finishes*, so close and reopen = an instant new round with questions skipped. Leaving the game also clears the cooldown. | Quick Play |
| 7 | **Bug** | **`DataService.wipe` (data deletion) leaves the `_backup` copy** that `resetProgress` writes. Roblox right-to-erasure requests would leave a copy of the player's data behind. | Saving |
| 8 | **Bug** | **`resetProgress`: if the second save fails, the player keeps playing with no profile.** It calls `DataService.forget` *before* writing the fresh save, and on failure returns `false, "save"` with the profile already forgotten. From then on nothing saves and most features do nothing. | Settings → Reset |
| 9 | Annoyance | **Jobs are pop-up quizzes, and they repeat.** Each job has **one** minigame for all 4 career levels; only Restaurant changes per level. **Janitor, Street Sweeper and Lawyer have no minigame**; they get the old text task. The scan game is one small emoji in a mostly empty dark card, and the world isn't used at all. [04] [05] | Jobs |
| 10 | Annoyance | **Vs Mode is a dead end for most players.** At IQ 75 on Gain, every role in the menu is locked ("Needs IQ 120+", "Needs IQ 95+", "Needs the Lose path"), yet the button sits on the main screen. [20] | Rail |
| 11 | **Bug** | **Wrong goal for animals:** the fly and the worm are both told "Sniff your way to the Mall stands" (the dog's goal). [17] [18] | Animals |
| 12 | Annoyance | **The feeds are emoji cards.** BrainTalks has 28 clips, each **one emoji** plus a title; BrainTok has only **7** clips. Nothing really moves. The BrainTalks intro bar also **covers the clip picture** (a bug). Variety: 3/10. [09] [14] | Phone apps |
| 13 | Annoyance (honest money) | **The Store contradicts itself:** "Passes never buy brain cells", then the VIP Library Card sells "+10% brain cells from the library". The Store is also plain text with no item pictures. [10] | Store |
| 14 | Annoyance | **Cutscenes look cheap** (see the Cutscenes section). PROMOTED is a flat 2D card with a row of 7 👏 emojis and a **false** "New uniform unlocked" (uniforms were removed). The animal transform is only big text. The intro is a camera flight with captions. [15] [19] | Cutscenes |
| 15 | Annoyance | **Floating emojis everywhere:** 💰 bags around you on shift, mood faces over animals (always on top, visible from 400 studs), the +/- numbers, and NPC reactions. The full list is below; you want them removed. [07] [17] | World |
| 16 | **Bug** | **Grass gets the "floor" look:** `Style.lua` `slotFor` has `part.Name == "Grass" and nil or "floor"`, and in Lua that always gives "floor". | Map |
| 17 | Annoyance | **Minigame screens:** "0/6" and "Goal: 6" show the same thing twice; the item to tap is a small emoji; and the result says **"So close!" after scoring 0** of 6. [05] [06] | Jobs |
| 18 | Annoyance | **The camera lands inside things:** spawning facing a brick wall up close [01], the supermarket teleport putting the camera inside the wall [04], a lamp post right in front of the camera on PC [21], and a crate clipping into the bottom-left at the plaza [03]. | Map |
| 19 | **Bug** | **Repeats:** a Quick Play question can come back in the same round (the question bag refills mid-round). `TownMood` uses only 3 hard-coded facts (`Content.MoodFacts` doesn't exist). The same facts (octopus hearts, honey) show up in Quick Play, BrainTalks, BrainTok pop-ups and TownMood. | Facts |
| 20 | Annoyance | **Small UI bits:** on PC, the path-strip text ("Shift Lead (+50% p…") runs under the GO button; the phone's Home bar on the home screen is an empty grey block; and on the Lose path the Settings icon is a grey blob (desaturated). [13] [21] | HUD |

---

## Per-area notes (rating out of 10)

### First 60 seconds and tutorial: 3/10 [01] [02] [11]
- **Broken:** the jump button covers NEXT, the joystick shows over the card, the bars have gaps (#2), and you spawn facing a wall.
- **Players won't like:** reading 9 cards before doing anything; "IMPORTANT / Read every word" is the opposite of a hook. The Lose tutorial ("the ONLY text you're allowed to read") is funnier and shorter (4 cards).
- **Doors:** not tested. They're on-screen now, so `buildDoor`, `enterDoor` and `confirmSwitch` in `WorldService` are dead code, and the intro still flies to where the doors used to be.

### Jobs and minigames: 4/10 [04] [05] [06]
- **Tested:** took Cashier ("Bagger"), went to the Supermarket, clocked in (late), opened Work → Do a work task, played Scan & bag, and let it time out.
- **Broken:** "So close!" at 0 points.
- **Players won't like:**
  - It's a quiz pop-up, not a job in the world.
  - The same minigame at every level.
  - Janitor, Sweeper and Lawyer have no minigame.
  - The item is a small emoji.
  - The goal is shown twice.
- **Good:** the start card is 1 line plus START; the result has Another shift / Take a break.

### Quick Play: 6/10 [08]
- **Good:** clean, with 4 big answers.
- **Broken:** #6 (cheatable) and #19 (repeats).
- **Players won't like:** it's one more text quiz from the same fact pool as the Library.

### Phone and apps: 6/10 [13] [21]
- **Good:** icons now show straight away; Work and Shifts are merged; the red dot shows on the Quests tile.
- **Broken:** the BrainTalks bar covers the clip [09], and the empty Home bar.
- **Sweep:** no red errors on any screen (Nov 28).

### Feeds (BrainTalks / BrainTok): 3/10 [09] [14]
- **Content:** one emoji per clip; only 7 BrainTok clips.
- **On the Lose path:** the fun-fact interrupt sits on top of the feed.
- **Brand risk:** "skibidi" is a real show's name. Check it against the parody rule.

### Store: 4/10 [10]
- Plain text list, no pictures.
- The VIP card contradicts "Passes never buy brain cells".
- Prices are shown before buying (good).

### Bus and map: 5/10
- The Bus & Map app works.
- The map is small on phones and the pins overlap. Bigger pins piled on top of each other (tried on Nov 28), so the list under the map is the real way to pick a place.

### Genius crossroads: 6/10 [22]
- **Good:** it now pops up by itself as a 3D cutscene: a platform, 5 glowing roads, signposts and landmarks.
- **Players won't like:** the signpost text is small and hard to read; the beam shot is short.
- **Not played:** the branch story and finale.

### Lose path: 4/10 [11] [12] [13] [14]
- The cartoon look reads as bright and flat (good).
- #4 (NPC crowd), #5 (pop-up stacking), and losing 4B cells in seconds without doing anything.

### Animal stages: 4/10 [15] [16] [17] [18]
- **Dog:** a cute ~6-box body, but the "transform" is just text over everything.
- **Fly:** a dark ball with a floating 🥴.
- **Worm:** a blank fun-fact pop-up.
- **Fly and worm:** the wrong goal text.
- Restored afterwards: Gain path, 70B cells.

### Pop-ups and toasts: 4/10
- **Look:** a dark card, a purple title pill, a big pink X. It's consistent, but there's a lot of text and few pictures (Store, Vs Mode and the tutorial are all text walls).
- **Placement:** the toast (top right) overlaps the action buttons area.
- **Stacking:** pop-ups stack (#5).

### PC pass: 6/10 [21]
- The layout scales well.
- The path-strip text goes under GO.
- The Home bar is blank.
- A lamp post is in front of the camera at spawn.

---

## Coordinator's code findings (all checked in the code)

| # | Finding | Result |
|---|---|---|
| 1 | Style grass becomes "floor" | **Confirmed**: `and nil or` always gives "floor" |
| 2 | Quick Play close/reopen skips with no cooldown; rejoin clears it | **Confirmed**: `qp_start` overwrites the round, `nextAt` is only set at the end, and `PlayerRemoving` clears it |
| 3 | A question can repeat in one round | **Confirmed**: `draw()` refills and reshuffles the bag mid-round (rare, only at the bag boundary) |
| 4 | `wipe` keeps `_backup` | **Confirmed** |
| 5 | `resetProgress` failure leaves no profile | **Confirmed**: `forget()` runs before the second `SetAsync` |
| 6 | Lose: any wrong answer wins, even off-screen | **Confirmed**: no 1 to #options check |
| 7 | TownMood has only 3 facts | **Confirmed**: `Content.MoodFacts` is nil, and the 3 facts are hard-coded in a client file |

**User reports, checked:**
- **Pop-ups look bad:** yes, as above.
- **Jump and phone buttons overlap:** not at iPhone 17 Pro size (the phone button is at the right middle, jump at the bottom right). But the jump button **does** cover the tutorial's NEXT button. A smaller phone wasn't checked.
- **Some buttons belong in the phone:** Vs Mode (locked for most players) and Items are good candidates.
- **Icons:**
  - They now all load (fixed Nov 28).
  - The Settings icon is a grey blob on the Lose path.
- **Map not detailed / overlaps:** the auto-texture pass (Nov 28) covers ~2,300 plain parts. Overlaps are still there: the crate at the plaza, the NPC crowd, and cameras inside walls.
- **Minigames repeat:** confirmed (#9).
- **Janitor, Sweeper and Lawyer have no minigame:** confirmed.

---

## Add-on checks

### 1. The dumb map resets to the regular look
- **Cause A (confirmed in code):** the `DayNight.lua` night ambient is never restored (#1).
  - The admin Time of day command can't show it, because its test branch never touches the ambient light.
  - To reproduce: play on the Lose path at about 60B cells through one real night (`Config.DayNight.DayMinutes`).
- **Cause B (confirmed in code):** `Weather.lua` saves the fog density once, at the first weather, then writes that stale value back.
- **Also:** `Style.applyLighting` sets one fixed `OutdoorAmbient` for every look.
- **Not a cause (checked):** the cutscenes (brain ending, Genius) and the auto-texture pass don't touch Lighting.
- **Not checked:** Low detail on/off and streaming-in parts (the auto-texture pass picks up new parts).

### 2. Feed pictures
Rating: 3/10.
- **BrainTalks:** 16 smart clips and 12 brainrot clips, each one emoji.
- **BrainTok:** 7 clips.
- No art and no motion beyond the emoji.

### 3. Every floating emoji / floating pop-up
- `Hud.lua`:
  - `floatDelta` (line 1182): the +/- brain numbers.
  - `coinsFly` (line 1210).
- 💰 bags around the avatar while on shift [07].
- `Conversation.lua` `floatText` (line 240).
- `NpcReact.lua` speech/emoji bubble (line 70).
- `AnimalLifeService.lua` (lines 128 and 243): animal mood faces. Always on top, and visible from **400 studs**.
- `BrainService.lua` Overhead stage tag (line 255), seen by others.
- `GainService.lua` JobTitle tag (line 351).
- `PetFriendService.lua` (line 41).
- `Style.lua` $K/s money tags (line 49).
- Other BillboardGuis to review:
  - `GoldenBrainService`, `DumbSigns`, `WorldService` (×3), `Rooms` (×2), `SchoolService`, `ProjectService`, `GeniusFinale`, `DumbWorldService`, `WeatherService` (×2).
  - On the client: `TownMood`, `RoomGuide`, `Horror`, `VsStage`.
- `Effects.lua` (line 951): the "You are now…" big text.

### 4. Cutscenes
| Cutscene | Rating | Why |
|---|---|---|
| Intro flyover | 4/10 | A camera flight over the real town with 3 captions; no characters; it ends where the doors used to be; it only plays for a brand-new save |
| Brain ending (0 cells) | 6/10 | A real 3D set and your avatar clone; the head swells, POOF, then a little brain walks off. Phone fit fixed Nov 27. The street set is plain boxes, the pieces just fade, and the captions are small [23] |
| Genius | 6/10 | A real 3D set with 5 lit roads and landmarks. Signpost text is too small; the timing is OK (~13 s); the arch was fixed to read the right way [22] |
| PROMOTED | 4/10 | Flat 2D: a confetti strip, a card and 7 👏 emojis; no avatar, no new title; the false "New uniform unlocked" [19] |
| Vs Mode | not seen | Couldn't start alone (all roles locked). It was built Nov 26 with clones, a judge and a crowd |
| Animal transform | 2/10 | Only big text, "You are now: 🐶 Dog" plus a joke line, drawn over whatever is open; no animation of the body changing [15] |

**Common problems:** text overlays instead of staging, emoji used as "art", little camera movement except the brain ending and Genius, and no hiding of other pop-ups (they stack).
