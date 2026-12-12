# Design #5: the weekly Brain Storm and the weekly update habit

## 1. Bottom line
Every Saturday at **18:00 UTC**, every server runs the same 15-minute **Brain Storm**. A giant brain lands in the plaza, meteors come twice as fast, a secret room opens inside the brain, and players who really take part earn that week's free storm cosmetic.
A small weekly content drop (new clips, one new job round, one secret) is mostly data in Config. Roblox's Events page carries the "Notify me" reminder, so we need no server of our own.

**Why 18:00 UTC.** In winter that is 1 pm in New York, 10 am in Los Angeles, 6 pm in London, 7 pm in Paris/Berlin and 3 pm in São Paulo. In summer (US/EU daylight time) it is 2 pm, 11 am, 7 pm, 8 pm and 3 pm. Brazil has no daylight time. So every slot is afternoon or early evening, and none is past 8 pm in Europe, which matters for kids. Asia and Australia get it in the middle of the night, so `Config.BrainStorm.Starts` is a list, and a second slot can be added later with one line (see Risks).

## 2. What the player sees (phone, landscape)

**Everyone, all week:** a **Storm Board** stands in the plaza next to the board row (`TownBoard` x=-28, `BrainrotTV` x=26, Vs sign x=0, all at z=-44). It shows "⛈ Next Brain Storm: Saturday 7:00 PM (your time)" and this week's prize, drawn in 3D, with "Free. Take part to earn it." The time is shown on the player's own device clock. Only in the last 60 minutes does the small `MeteorHud` pill change to "⛈ Brain Storm in 42:10". It stays in the same calm colours and never flashes or shakes.

**Gain player (at 18:00):**
1. A toast says "⛈ The Brain Storm is here! 15 minutes of fun." The sky darkens a little (lighting only, no thunder crack, so no jump scare).
2. A giant pink brain floats down onto open ground in the plaza. A checklist card appears under the goal line, showing 3 storm tasks: 🌠 Scan 3 meteors · 🧠 Visit the Brain Attic · 🔧 Fix the Thinking Machine.
3. Meteors land twice as often. The player taps the brain's prompt "Enter" and goes to the **Brain Attic**, a small secret room far off the map. There, the Thinking Machine starts the existing `circuit` minigame.
4. After any 2 of the 3 tasks: "🎉 You earned the Storm Prize: ⚡ Thunder Trail!" plus 1 ⛈ Storm Stamp. The trail goes into the wardrobe (Daily Spin app).

**Lose player:** the same brain and checklist, but the tasks are 🌠 Bounce on 3 meteors · 🧠 Visit the Brain Attic · 🍮 Bounce on the jelly brain 5 times. The jelly pad is a touch part with a cooldown, and it gives the existing meteor "BOING" speed burst. Lose players below 45B see the checklist in big icons with very few words (the LoseFX scramble never touches the checklist, the prize name or the buttons).

**Animal (dog / fly / worm):** animals have no phone, so the checklist is icons only: 🌠×3 · 🧠 · 🦴. Meteors already give animals coins (`TC.MeteorAnimal`), and each sniffed meteor counts. Inside the Attic there are 3 glowing **storm snacks** to sniff. A fly can buzz up to one, a worm finds one in a floor hole, and a dog smells one with the smell trail (`Client/AnimalUI.lua`). Animals earn the prize too, and like every hat, it waits in the wardrobe until they are human again (`CosmeticService.wear`: "no hats on paws"). Trails work the same way.

**Brand-new player:** if they join during a storm, the door choice and tutorial play as usual and are never interrupted. The pill just says "⛈ Brain Storm on now". Tasks count once they pick a door. If the storm ends first, the board says when the next one is, and the prize comes back later (see 7).

## 3. Config and Content

```lua
-- Design #5: the weekly Brain Storm (Services/BrainStormService.lua, Client/StormHud.lua)
Config.BrainStorm = {
	Starts = { { wday = 7, hour = 18, min = 0 } }, -- os.date("!*t") wday: 1 = Sunday, 7 = Saturday. UTC.
	Minutes = 15,
	SoonMinutes = 60, -- the HUD pill shows the countdown only in the last hour (the board always shows the day/time)
	MeteorEveryFactor = 0.5, -- Config.Meteors.Every × this while the storm is on (double meteors)
	MeteorMaxFactor = 2, -- Config.Meteors.MaxMeteors × this
	BrainPos = Vector3.new(-45, 0.6, 10), -- open plaza ground, west half (check in Studio: not on spawn or the trees)
	BoardPos = Vector3.new(-52, 8, -44), Facing = Vector3.new(0, 0, 1),
	AtticCenter = Vector3.new(-9000, 2500, 9000), -- far off-map like the Inventions Lab (9000, 2500, -9000)
	TasksNeeded = 2, -- any 2 of the 3
	MeteorGoal = 3, JellyGoal = 5, SnackGoal = 3, JellyCooldown = 1.5,
	GainGame = "circuit", -- an existing Config.Minigames.Games key
	DoneCoins = 50,
	-- the prize rotation: week n gets Prizes[(n % #Prizes) + 1], so every prize comes back every #Prizes weeks
	Prizes = { "storm_thunder", "storm_cloud", "storm_rainbowbolt", "storm_umbrella", "storm_hail", "storm_aurora" },
	StampsPerStorm = 1, -- one ⛈ Storm Stamp each storm you take part in; 1 stamp = any OLD prize from the Storm Shelf
	AdminTopic = "BrainStorm", -- optional MessagingService override (owner command stormall)
}
Config.Features.BrainStorm = true -- the existing `feature` command switches it off in every server (AdminService.lua:505)

-- storm prizes go in Config.Cosmetics.Items with tier = "storm" (the spin only rolls common/rare/legendary)
-- trails are pure data; a hat also needs a HATS.<key> builder in CosmeticService.lua
-- { key = "storm_thunder", kind = "trail", tier = "storm", c1 = Color3.fromRGB(255, 240, 120), c2 = Color3.fromRGB(120, 140, 255), glow = true },

-- the weekly drop list: one line per week, so a drop is mostly data
Config.WeeklyDrops = {
	-- [week number from BrainStormService.week()] = what's new that week
	[2973] = { tv = "storm1", jobRound = { job = "chef", game = "dishes" }, secret = "attic_note1" },
}
```

**Content (preset text only):**
```lua
Content.BrainStorm = {
	BoardTitle = "⛈ BRAIN STORM",
	Next = "Next storm: %s %s (your time)",
	Prize = "This week's prize: %s %s · free, take part to earn it",
	Soon = "⛈ Brain Storm in %d:%02d", Now = "⛈ BRAIN STORM! %d:%02d left",
	Start = "⛈ The Brain Storm is here! 15 minutes of fun.",
	Tasks = { Gain = { "🌠 Scan 3 meteors", "🧠 Visit the Brain Attic", "🔧 Fix the Thinking Machine" },
		Lose = { "🌠 Bounce on 3 meteors", "🧠 Visit the Brain Attic", "🍮 Bounce on the jelly brain" },
		Animal = { "🌠", "🧠", "🦴" } },
	Won = "🎉 You earned the Storm Prize: %s %s! (+1 ⛈ stamp)",
	Over = "⛈ The storm is over. See you next Saturday!",
	Shelf = "⛈ Storm Shelf: old prizes come back. 1 stamp each.",
	ComesBack = "Missed one? Every prize returns in the rotation, or pick it from the Storm Shelf.",
}
-- + Content.Cosmetics.Names.storm_thunder = { "⚡", "Thunder Trail" } and so on
-- + one Content.Updates entry per drop (v = Config.Version)
```

## 4. Files that change
- **New `ServerScriptService/Services/BrainStormService.lua`:** the clock (`week()`, `state()` → on, secondsLeft, nextStart, prizeKey from `os.time()` and `os.date("!*t")`, the same way as `showerState` at CosmeticService.lua:281). It builds the giant brain, the Attic and the board, keeps per-player task counts, gives the prize, and handles `storm_state` (Net.on), the `stormState` broadcast and the `MinigameService.handlers.storm` callback (the same pattern as EventService.lua:193).
- **`CosmeticService.lua`:** `showerState` and the clock loop (line 382) ask `BrainStormService.boost()` for the meteor factors. The meteor `Touched` handler (line 322) calls a new hook `CosmeticService.onMeteor(player)`, which counts storm meteors. The `cosmetic_wear` and spin screens list `tier = "storm"` items. A new `cosmetic_shelf` remote spends a stamp.
- **`Client/MeteorHud.lua`:** shows the storm pill when a storm is near or on (the same `sync` idea). **New `Client/StormHud.lua`:** the checklist card (icons-only for animals and low-brain Lose players).
- **`Client/PhoneOS.lua`:** the Daily Spin screen (`PhoneOS.spin`) gets a "⛈ Storm" tab with the countdown, this week's prize and the Storm Shelf. No new app tile, so the phone stays short (the `Config.UI.PhoneApps` rule).
- **`WorldService.lua`:** nothing built in `buildPlaza`. The service places its own parts and tags them "Styled" so every look restyles them (CLAUDE.md art rule).
- **`AdminService.lua` + `Config.Commands`:** the commands in section 8, plus `SubscribeAsync(Config.BrainStorm.AdminTopic)` in `AdminService.start` (line 1198), next to `BrainAnnounce`.
- **`Main.server.lua`:** require and start the new service. **Content.lua / Config.lua:** the blocks above. **`Content.Updates`:** a weekly entry at the top.

## 5. Save fields (nil-safe)
`data.storm = { week = nil, done = {}, got = {}, stamps = 0 }`, made on demand like `cos(data)`:
- `week`: the storm week the counts belong to (new week means fresh counts).
- `done`: task counts for that week `{ m = 0, attic = false, t = 0 }`. Default empty.
- `got`: week numbers already rewarded, so a prize is never given twice. Default empty.
- `stamps`: default 0. Prizes go into the existing `cosmetics.owned`.

## 6. Server checks
- The server alone decides when the storm is on (its own `os.time()`), and every task message is checked against that. Clients only show the clock.
- Meteor counts come from the server `Touched` handler (it already has `PlayerCooldown = 3`). The jelly and snack counts come from server touch parts with cooldowns. The Gain task comes from the server minigame result (`passed`).
- An Attic visit counts only after the server teleports you in.
- No reward while `player:GetAttribute("AFK")` is true. Being online is not taking part: 2 real tasks are needed.
- One prize per week per player (`got`). Stamps are only added by the server and only spent through `cosmetic_shelf`, which checks the item is an old storm prize.
- The override message is accepted only from the owner command path, and it is ignored if `startAt` is far from now (more than 2 hours away).

## 7. Kid-safety and Roblox policy
- **Nothing paid:** no Robux and no coins needed. Prizes are cosmetics only and never change brain cells or coins.
- **No paid random items (May 2026 rule):** prizes are fixed and shown in advance, with no luck involved.
- **No fake urgency (Roblox notification rules ban "false time pressure"; the May 2026 University of Sydney study found pressure tricks in 14 of 15 popular games):** the copy is calm, with no "last chance", red timers or streaks lost. The pill appears only in the final hour. **The prize comes back:** the rotation repeats every 6 weeks, and the Storm Shelf lets anyone pick a missed prize with one stamp from any later storm. The board says this.
- **Reward-driven feeds rule (Aug 2026):** the weekly clip set is variety only. The storm never rewards watching TV or BrainTok.
- **No jump scares:** no thunder crack and no flash. The darker sky is mild and follows the Effects slider (`UI.reducedMotion()`).
- **Preset text only, no romance:** all text comes from Content.
- **Notifications:** the main reminder is the **Events "Notify me"** button, which Roblox sends itself. Experience notifications are optional: show `PromptOptIn` only after a player finishes a storm (call `CanPromptOptInAsync` in a `pcall` first; Roblox shows it only to players 13+, and at most once per 30 days). Send at most one a week, "Brain Storm starts in 1 hour" (Roblox allows 1 per day), through the Open Cloud package with launchData `storm`. Never lock anything behind turning notifications on.
- **Fake events:** official storms show only on our board and banner (BIG_IDEAS "fake admin abuse").

**Weekly habit (tiny team, about 1 hour on Friday):**
1. Add the clip set to `Content.BrainrotTV.Shows` (a new key) and a job round to `Config.Minigames.Rotate`.
2. Add one secret note or spot in the Attic.
3. Add the week's line in `Config.WeeklyDrops`.
4. Add the `Content.Updates` entry and bump `Config.Version`.
5. Studio test, then publish on Friday (never during a storm).
6. On create.roblox.com → Events: keep the next 4 Saturdays listed (the limit is 10). Each needs a title like "Brain Storm: Thunder Trail week", an honest description, the prize as the thumbnail (check the size the Events page asks for) and an end time 15 minutes after the start. "Submit for Featuring" needs submitting at least 7 days ahead.

## 8. Build order
1. **Clock and board.** Build `state()`/`week()`, the Storm Board, the pill, and the `stormnow` (min 3, this server, 15 min), `stormstop` (min 3) and `stormweek` (min 1, shows the week number, the prize and the next start) commands. Check: the board shows the right local time, and the pill shows in the last hour (test with `stormnow`). Check at iPhone 17 Pro and PC size.
2. **Brain and meteors.** The brain lands and double meteors use the boost hook. Check: the meteor rate doubles and then returns to the normal :30 shower. Test as Gain, as Lose (`setpath`) and as a dog (`becomeanimal dog`, back with `becomeanimal human`).
3. **Attic and tasks.** Build the Attic room, the checklist, jelly, snacks and the `circuit` handler. Check all 3 kinds of player, plus fly and worm. Make sure a 0-cell account is never used (it plays the death ending).
4. **Prize, stamps, Shelf.** Add the prize, stamps, the Shelf and the `stormreset` command (min 1, self: clears `data.storm`). Check: one prize per week, the Shelf spends exactly 1 stamp, the spin never gives storm items, and animals keep the prize in the wardrobe. Rejoin to test the save.
5. **Override and notifications.** Add `stormall` (min 4, MessagingService) and the opt-in prompt after a win. Check with 2 Studio servers (Test → Start with 2 players).

## 9. Risks and open questions
1. Asia and Australia get the storm at night. Should we add a second slot (for example Sunday 08:00 UTC) once they make up 15% or more of players?
2. Can the Open Cloud notification package run from a game server with a Secrets key, or do we need a small outside sender? If neither works, Events "Notify me" covers it alone.
3. Server clocks can drift by a few seconds, which is fine for a 15-minute event. Clients count down from server seconds, not their own clocks.
4. A tiny team may miss a week. If no `WeeklyDrops` line exists, the storm still runs with the rotation prize, so a missed drop never breaks anything.
5. The giant brain's position must be checked in Studio in every look (`BuildingShapes`, `MapSync`) and in Low detail mode.
