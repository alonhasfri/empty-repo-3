# Design #4: Smart vs Dumb, the Server Brain

## 1. Bottom line
Every server gets one shared "Server Brain" meter. Gain actions push it toward smart, Lose actions and animal powers push it toward brainrot. At either end the whole town gets a 2.5-minute event (Genius Hour or Brainrot Storm) where everyone can earn. A weekly global score ("This week Team Big Brain won 52%") shows on a plaza board and in the phone.

This is a layer on top of each player's own look. It never replaces it.

## 2. What the player sees (phone, landscape)

**Everyone**
- A thin pill sits under the meteor pill (`MeteorHud.lua` uses y 50 on phones, so this one goes at y 78): `🌀 ━━━━●━━━━ 🧠`. The pink/purple side is on the left and the blue side on the right. The dot slides.
- High over the plaza floats a big brain made of a few spheres, drawn on each client. It fades from pink to blue with the meter. A ring around it fills toward the side that is winning.
- Tap the pill to open a small card. It shows "Server Brain: 64% smart", who pushed it most in the last minute (display names only), and the time to the next event or the cooldown left.
- When the meter hits an end, there is a 10-second countdown banner first ("🧠 GENIUS HOUR in 10…"). Then the event starts. It never fires during the meteor shower: it waits and the banner says why.

**Gain player (any IQ)**
- Reading, jobs and inventions work as normal. A tiny "+1 🧠" floats from the pill each time an action counts.
- **Genius Hour** (smart end): neon holograms (hologram rings like `TownMood.BUILD.future`), a few slow flying cars on fixed loops above the streets, calm music, and the weather goes clear. Glowing "idea orbs" land around the plaza: walk into one for a small gain plus coins. Your side won, so your brain gains are ×1.2 for the event.
- **Brainrot Storm** (silly end): rubber ducks rain down. A Gain player can tidy the landed ducks into a "Duck Bin" for a small gain plus coins. This is the smart way to handle chaos.

**Lose player**
- Clickbait, BrainTok and the Brainrot Mall push the meter left. You get "+1 🌀".
- **Brainrot Storm**: wobbly signs, bouncing balloons and ducks everywhere. Grab ducks for a small lose plus coins. Your side won, so your losses are ×1.2 for the event.
- **Genius Hour**: "pop" the idea orbs (they glitch into confetti) for a small lose plus coins. The Lose path still has something to do.

**Animal (dog / fly / worm)**
- Animals count on the brainrot side. Each successful power (Bark, Buzz up, Dig in `AnimalService.lua`) pushes 1 point left. The pill shows icons only (`🐶 ━●━ 🧠`, no words, to match `AnimalUI.lua`).
- In a storm, a dog "fetches" ducks, a fly buzzes onto them, and a worm digs them up. Every animal gets coins (same pattern as the meteor sniff in `CosmeticService.lua:338`). In Genius Hour, animals sniff the orbs for coins.

**Brand-new player**
- The pill stays hidden until a path is chosen (`data.path` is nil before that) and the tutorial is done.
- The first time one of their actions counts, a single tip card appears: "Your choices push the whole town's brain! Fill it to start a town event." After that, `sbTipSeen` is set.

## 3. Numbers and text

**The formula (every Tick = 10 s, server only)**
- `pts_i` is one player's counted actions this tick, capped at `CapPerTick`.
- `S = Σ(smart pts_i) / max(1, nSmart)^Damp`
- `D = Σ(dumb pts_i) / max(1, nDumb)^Damp`
- `nSmart` and `nDumb` count the active, non-AFK players on each side who have a path.
- Underdog boost: if |M| > `UnderdogFrom`, the side pushing back toward 0 gets ×`UnderdogMult`.
- `M = clamp(M × (1 − Drift) + K × (S − D), −100, +100)`
- An event fires at M = ±100, but only if the server has at least `MinPlayers` active players and at least `MinContributors` different players on that side pushed in the last `ContribWindow` seconds. If not, the meter stops at ±95 and the card says "Need one more teammate!".

**Why this is balanced**
- With `Damp = 0.7`, 10 fully active smart players against 2 fully active dumb ones push 30/5.0 = 6.0 against 6/1.6 = 3.7.
- That is about 1.6 to 1 instead of 5 to 1. A big team still matters, so bringing friends helps, but a small team can't be flattened.
- A solo player at the cap reaches 100 in about 9 minutes. Four teammates take about 5 minutes. Drift pulls an idle server back to the middle.

```lua
-- Server Brain (big ideas #4): one shared meter per server + weekly global team score
Config.ServerBrain = {
	Tick = 10, -- seconds between meter updates
	CapPerTick = 3, -- most points one player can add per tick
	Damp = 0.7, -- team push = sum / teamSize^Damp (0 = bigger team always wins, 1 = size never matters)
	K = 1, -- how far one tick moves the meter
	Drift = 0.02, -- each tick the meter slides 2% back toward the middle
	UnderdogFrom = 50, -- past ±50 ...
	UnderdogMult = 1.5, -- ... pushes back toward the middle count 1.5x
	MinPlayers = 2, -- active players needed on the server for an event
	MinContributors = 2, -- different players on the winning side in the last ContribWindow
	ContribWindow = 180,
	HoldAt = 95, -- where the meter stops if the event rules aren't met
	Countdown = 10, -- warning banner before an event
	EventSeconds = 150, -- Genius Hour / Brainrot Storm length
	Cooldown = 900, -- 15 min after an event: meter resets to 0 and is greyed ("recharging")
	WinnerBoost = 1.2, -- the winning side's path multiplier during its own event
	Pickup = { Coins = 6, GainPoints = 1, LosePoints = 1, AnimalCoins = 8, Every = 2.5, Max = 14, Life = 40, PlayerCooldown = 3 },
	NotCounted = { meteor = true, sbpickup = true, admin = true, animal_climb = true }, -- reasons that never push
	-- client looks (each player's own screen)
	FallingDucks = 40, -- most falling cosmetic ducks at once (0 in Low detail)
	FlyingCars = 6, -- Genius Hour cars on fixed loops (0 in Low detail)
	SkyBrainPos = Vector3.new(0, 140, 0),
	HudY = { phone = 78, pc = 86 },
	-- weekly global score
	Weekly = {
		Map = "ServerBrainWeek", -- MemoryStore HashMap
		Shards = 8, -- spreads writes over 8 keys per side
		FlushEvery = 120, -- seconds between this server's writes
		ReadEvery = 120,
		Expire = 8 * 24 * 3600, -- MemoryStore keys live 8 days (last week stays readable)
		Archive = "ServerBrainWeekly", -- DataStore: final result per week
		EventBonus = 50, -- weekly points for a side when its event fires
		Topic = "ServerBrainNews", -- MessagingService
		NewsGap = 600, -- show "another town had a storm" at most every 10 min
	},
	Board = { Pos = Vector3.new(0, 7, -44), Facing = Vector3.new(0, 0, 1) }, -- middle of the board row (Config.Boards)
}
```

**Text** goes in `Content.ServerBrain`, preset only:
- `Pill = "Server Brain"`, `TeamSmart = "Team Big Brain 🧠"`, `TeamSilly = "Team Brainrot 🌀"` (no team is called "dumb").
- `CountGenius = "🧠 GENIUS HOUR in %d…"`, `CountStorm = "🌀 BRAINROT STORM in %d…"`, `WaitMeteors = "Waiting for the meteor shower to end…"`
- `NeedMate = "Need one more teammate to start the event!"`, `Recharging = "Recharging: %s"`
- `Tip = "Your choices push the whole town's brain! Fill it to start a town event."`
- `OrbGain = "💡 Idea orb! +%d coins"`, `OrbPop = "💥 Popped an idea! +%d coins"`, `DuckGrab = "🦆 Got a duck! +%d coins"`, `DuckTidy = "🧺 Tidied a duck! +%d coins"`, `AnimalSniff = "+%d 🪙"`
- `BoardTitle = "🌍 TEAM BRAIN: THIS WEEK"`, `BoardLine = "🧠 %d%%   vs   🌀 %d%%"`, `LastWeek = "Last week: %s won"`, `News = "📡 Another town just had a %s!"`
- One "What's new" entry in `Content.Updates`.

## 4. Files that change

**New**
- `ServerScriptService/Services/ServerBrainService.lua` runs the meter loop, the events, the server-side pickups (orbs and ducks, like `spawnMeteor` in `CosmeticService.lua:293`), the weekly MemoryStore/DataStore work and MessagingService. It sets workspace attributes `SB_Meter` (−100..100), `SB_Event` ("genius" / "storm" / nil), `SB_EndsAt` and `SB_CoolUntil`, and exposes `ServerBrainService.push(player, side, reason)`.
- `Client/ServerBrainHud.lua` draws the pill, the tap card and the sky brain. It reads the attributes, so players who join mid-event sync with no remote.
- `Client/ServerBrainFX.lua` draws the event looks: holograms, flying cars, falling ducks, wobble and music.

**Existing**
- `BrainService.lua`: there is already a hook point at `gain()` line ~586 and `lose()` line ~630 (`BrainService.onReward`). Add `BrainService.onPush(player, dir, reason)`. Call it from `gain()` when `data.path == "Gain"` and from `lose()` when `data.path == "Lose"`, but only when the amount is ≥ 1 and the reason is not in `NotCounted`. If the player is an animal stage (`Brain.stage(...).key` is not human or barelyhuman), the push is always "dumb". Also add `BrainService.eventBoost = { Gain = 1, Lose = 1 }` and multiply it into both amounts. This stays separate from `BrainService.boost`, which the election in `SocialService.lua:835` overwrites.
- `AnimalService.lua`: after a power succeeds (line ~49 onward), call `ServerBrainService.push(player, "dumb", "animal_power")`. Powers don't call `lose()` today, so without this they would never count.
- `WeatherService.lua`: the weather loop (line ~301) skips changes while `SB_Event` is set. Genius Hour calls `WeatherService.set("clear")`. Client `Weather.lua` doesn't change.
- `BoardService.lua`: add `BoardService.defineText(key, def)` plus `setText(key, lines)` for a board that isn't an OrderedDataStore. It reuses `buildBoard`. Place it at `Config.ServerBrain.Board`.
- `CosmeticService.lua`: no change. Use the existing `CosmeticService.showerState()` to wait out the shower.
- `AdminService.lua`: add `H.sbset` (arg −100..100), `H.genius`, `H.storm`, `H.sbend` and `H.sbcool0`.
- `Stations.lua` `PHONE_APPS`: add `{ key = "teambrain", icon = "🌍", name = "Team Brain" }` to both the Gain and Lose lists. `PhoneOS.lua` gets a simple screen: the meter, this week's %, last week's winner and "your pushes this week".
- `Main.server.lua`: require and start the service after `BoardService.start()` (line 417). `ClientMain.client.lua` requires the two client modules.
- `Config.lua` gets `Config.ServerBrain` and a version bump. `Content.lua` gets the text above.

**How the looks fit together (and the lighting bug)**
- Each player's look stays theirs. `Style.pick` and `MapSync.lua` don't change: a toon player sees Genius Hour holograms in a toon town.
- `ServerBrainFX` reads `Style.current()` (`Style.lua:520`) for the look and Low detail. It rebuilds its own props when the look changes. Ducks are flat SmoothPlastic in toon/lowpoly, and holograms are Neon (MapSync keeps Neon as is).
- The server pickups are tagged `Styled` with `Role = "prop"`, so the Style rule "anything new must be covered" holds.
- Playtest batch 1 #1 (the look resetting after night or fog) was fixed in batch 2. `DayNight.nightLight` now restores `Lighting:GetAttribute("LookAmbient"/"LookOutdoor")`, and `Weather.applyDensity` builds on `LookDensity` (`Style.lua:264-266`). The event must not undo that, so it follows these rules:
  1. It never writes `Lighting.Ambient`, `OutdoorAmbient`, `ClockTime`, `Brightness`, `Atmosphere.Density`, the `BrainCC` effect or any `Look*` attribute.
  2. Its tint is its own `ColorCorrectionEffect` named `ServerBrainCC`: slightly cooler for Genius, a bit more saturated for the storm, with no warm tint. It is destroyed when the event ends, so ending the event restores everything by itself.
  3. It switches `ServerBrainCC.Enabled` off outside town, using the same radius check as `DayNight` (`Config.DayNight.TownRadius/TownMaxY`). The Moon, castle and white-room lighting from `Style.applyZone` stays untouched.

**Phone performance**
- Low detail (`settings.lowGraphics` or the `AutoLowDetail` attribute) means: no falling ducks (only the landed collectibles), no flying cars, no wobble, one hologram ring, and the sky brain as one sphere.
- `UI.reducedMotion()` means: no wobble or bounce, ducks fall slowly in a straight line, no countdown pulse.
- `UI.effects()` scales the number of falling ducks.
- Cosmetic parts are pooled and capped at `FallingDucks`. They are moved in one Heartbeat loop, like `TownMood` movers.

## 5. Save fields (in `DataService` default data; `reconcile` fills them for old saves)
- `sbTipSeen` (boolean, default `nil` = not seen).
- `sbWeek` (table `{ week = number, pushes = number }`, default `nil`). It resets when the week changes, and it's only for the phone line "your pushes this week".

Nothing else is saved per player. The meter lives in server memory.

## 6. Server checks / anti-cheat
- Pushes only come from the server: `BrainService.gain/lose` (already server-decided rewards) and a successful `animal_power`. There is no remote for pushing.
- Each player is capped at `CapPerTick`. Players with the `AFK` attribute, dead players and players without a path don't count and don't add to `nSmart`/`nDumb`.
- Event pickups and meteors are in `NotCounted`, so events can't feed themselves.
- Pickups use the meteor rules: a per-player cooldown, the server checks distance on touch, and a part is used up once.
- Weekly global score: only public servers count (`game.PrivateServerId == ""`). Studio writes go to a `STUDIO_` key prefix. Each server adds at most S+D per tick, which is already capped, so one alt-heavy server barely moves a global sum.

**Weekly keys** (week number `floor(os.time()/604800)`, the same as `BoardService.weekNumber`, e.g. `W2971`)
- MemoryStore HashMap `ServerBrainWeek` holds keys `W2971:s:0`…`W2971:s:7` and `W2971:d:0`…`W2971:d:7`. Each server picks one shard from a hash of `game.JobId`. It calls `UpdateAsync` to add its totals every 120 s (`EventBonus` is added when an event fires). It reads all 16 keys every 120 s. Keys expire after 8 days.
- DataStore `ServerBrainWeekly` holds key `W2970` = `{ smart, dumb }`. The first server that sees a new week writes last week's final result with `UpdateAsync` (only if empty), because MemoryStore isn't durable.
- MessagingService topic `ServerBrainNews` gets `{ side, from = JobId }` when an event fires. Other servers show the news line at most once per 10 min and refresh the board early.
- **Budget check:**
  - MemoryStore: per server about 1 write plus 8 reads per minute. The experience-wide limit is 1000 + 100 × players per minute, so 1,000 servers stay far under it. Sharding keeps any one key's write rate low (about 1,000 servers / 8 shards / 2 min ≈ 60 writes per minute per key).
  - DataStore: 1 read and at most 1 write per week per server, well under 60 + 10 × players per minute.
  - MessagingService: an event happens at most about 4 times an hour per server. The limits are 600 + 240 × players sends per minute per server, and 40 + 80 × servers received per minute per topic.
  - Every call is wrapped in `pcall`. If something is down, the board shows `Content.Boards.Resting`.

## 7. Kid-safety and Roblox policy
- **Reward-driven feeds (Aug 2026):** nothing here is a feed, and nothing pays you for watching. Pushes come from actions you already take, and event rewards come from walking to pickups.
- **Paid random items (May 2026):** nothing is paid or random-for-money. No pass speeds up the meter ("passes never buy brain cells" applies here too).
- **Invites, referrals, notifications:** the event never asks you to invite anyone, and inviting gives no reward. Bringing friends helps only through normal play. No experience notifications are sent about events.
- **Preset text only:** display names only, no free text.
- **No jump scares:** the storm sound fades in over 3 s at low volume. Nothing flashes more than 3 times a second. Ducks are cartoon.
- **No romance:** none.
- **Honest money:** every pickup toast says the exact coins. Nothing is for sale.
- **Both paths matter equally:** both events reward both paths and animals. No team is called "dumb".

## 8. Build order
1. **Meter only (server and pill).** Build `ServerBrainService` tick, the BrainService/AnimalService hooks, the attributes, `ServerBrainHud` and the admin `sbset`.
   - Test with `setpath Gain`, read in the Library, and watch the dot move right.
   - Test with `setpath Lose` and BrainTok: the dot moves left.
   - Test with `setcells 1000000000` (dog), press F to bark: it moves left.
   - Put cells back to 70000000000. Check that the pill doesn't cover the meteor pill on an iPhone 17 Pro or on PC.
2. **Genius Hour.** Build the countdown, holograms, cars, orbs, `WeatherService` pause and `ServerBrainCC`, plus the admin `genius`.
   - Collect orbs as Gain, Lose and dog.
   - Then use `timeofday 22` and `timeofday 12` during and after the event: the look's tint must come back.
   - Repeat in toon (`setcells 60000000000` on Lose) and with Low detail on.
3. **Brainrot Storm.** Build the ducks, the wobble, the Duck Bin and the admin `storm`.
   - Turn on Roblox Reduced Motion and set the Effects slider to 0: there should be no wobble.
   - Turn on Low detail: no falling ducks.
   - Use `weather rain` before the storm: the weather freezes, then resumes.
   - Use `meteors` during the countdown: the event waits.
4. **Cooldown, rules and new player.** Check that the event rules hold the meter at 95 with 1 player and fire with 2 (2-player Studio test). Check the cooldown greys out the meter. Use `resettutorial`: the pill stays hidden, and the tip appears once.
5. **Weekly score.** Build MemoryStore, DataStore, MessagingService, the plaza board and the phone app. In Studio with DataStore access on, check that `STUDIO_` keys move and that the board and the phone match.

## 9. Risks and open questions
1. **Tuning is a guess.** Real activity is far below the cap. `K` and `Drift` may need changing after a live day, so put them in the admin Tuning table.
2. **Gain actions might be more frequent than Lose actions** (or the other way round). If one team wins 70% of the weeks, scale each side's push by its weekly share. Should we do that from day one?
3. **The election `boost` and `eventBoost` stack** (up to 1.25 × 1.2 = 1.5). Is that okay, or should the event pause the election?
4. **The MemoryStore shard hash** keeps one server on one key. That's fine, but if Roblox changes per-partition limits, raise `Shards`.
5. **Should winning give a badge** ("Was there for Genius Hour")? The badge IDs are still 0, so it's left out for now.
