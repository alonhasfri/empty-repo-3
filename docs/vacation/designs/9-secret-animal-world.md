# Design #9: Secret animal world (paw doors, fly vents, the Worm Kingdom)

## 1. Bottom line
Animals get places humans can never go: 3 **paw doors** into hidden back rooms, 3 **fly vents** into rooftop vent rooms, and 3 **worm holes** down to the **Worm Kingdom** (3 tap-and-walk puzzles and a hidden throne). Animals also get faster and floatier, so being a dog, fly or worm feels like a superpower and not a punishment.

Why: the playtest scored animals **4/10** (`docs/Playtest batch 1.md:111`). This is batch 4's not-picked "secret animal routes" (`docs/HANDOFF.md:5`). The "wrong goal text" bug (`Playtest batch 1.md:47`) is **already fixed** (`Content.Guide.AnimalBy`, `Content.lua:2357`; `Guide.lua:120`), but every animal goal still says "go to the Mall stands". This design gives each animal its own goal.

## 2. What the player sees (phone, landscape)

**Dog (also mouse and octopus: "paws").**
1. After the transform cutscene, the goal line says "🐶 Find the 🚪🐾 paw doors! (👃 ❓)".
2. The 🐾 menu (`AnimalUI.open`) has a new giant **❓** tile. Tapping it draws the usual smell trail (`AnimalUI.trail`) to the nearest secret you haven't found yet.
3. Behind the Microwave Diner there's a small shed with a rubber flap. You walk through it (a human bumps into it). Inside it's a cosy pantry: shelves, a ceiling bulb, and a glowing **🦴 Bone of Destiny**.
4. Tap 🦴: "🦴 SECRET! +40 🪙". One of the 9 slots on the **Secret Paw Map** (a row of icons in the 🐾 menu) lights up.
5. The way out is the same flap, or 🆘.

**Fly (also bee: "wings").** The goal says "🦟 Buzz up to the 🌀 roof vents!". Buzz now works every 1.2 s, and after each buzz you float down slowly for 3 s. Two taps take you to the Brainrot Mall roof. A grey rooftop vent box has a grille that only wings pass through. Inside is the **Crumb Attic** (🍩).

**Worm (also tardigrade and microbe: "wigglers").** The goal says "🐛 Find a 🟤 dirt mound and DIG (F)!". Worms are faster now (walk 9 instead of 5). Standing on a mound and pressing DIG plays a 1.2 s dirt-spray wipe, then you are in the **Worm Kingdom**: a round cave lit by glowing teal and purple mushrooms. It's cosy, not scary, and nothing chases you.
- **Hall:** 3 tunnels, each marked with a big picture (🌱, 🪨, ✨), plus a glowing ⬆ root that takes you home.
- **🌱 Root Room:** a wall painting shows 🍄🍂💧. Three roots hang down with red, yellow and blue tips. Tap them in the painted order. A wrong tap makes a boing and the roots reset.
- **🪨 Pebble Path:** a 4×4 floor of pebble tiles. 6 tiles glow in a row for 3 s, then go dark. Wiggle across on the glowing ones. A wrong tile sinks you softly into mud (no damage) and you start again.
- **✨ Glow-Bug Choir:** 4 sleeping glow bugs hum a 4-step tune and light up as they hum. Tap the 4 big stones in the same order (like Simon Says).
- When all 3 are done, a mushroom wall sinks and the **hidden throne** appears. Tap 👑: a crown floats down, plus confetti and the badge. "👑 You are the WORM ROYAL of this server!" A plaque by the park mound shows "👑 <display name>" for this server.

**Lose player (human).** Sees the flaps, vent boxes and mounds as ordinary street details. Tapping a 🐾 plate says "🐾 Not yet! Lose more brain cells and you'll fit." That makes it a teaser goal. The old human-Lose crawl hole (`WorldService.lua:1249-1269`, the DumbHole at -62,-30) stays as it is: it's the human shortcut. This design adds the animal layer.

**Gain player.** Tapping a plate says "🧠 Too much brain to fit. Animals only!" A Gain player who has invented the 🗣 Universal Translator also gets a **👂 Listen** prompt at each paw door. It gives a one-line hint about what's inside, and no reward. Everyone can see the Worm Royal plaque, so Gain players see that animals have something too.

**Brand-new player.** Nothing new (design #2: no extra cards in the first minute). The flaps and mounds are just scenery.

### Exact positions (design studs; `WorldService.sp` squeezes X and Z by 0.85)

| # | Who | Secret | Where (relative to existing buildings, `WorldService.lua:629-923`) |
|---|---|---|---|
| P1 | paws | 🦴 Diner Pantry | Microwave Diner, centre (-260,100), 80×64, faces north, so its back wall is z=132. Shed 24×10×16 centred at (-260,0.6,142). Flap on its south face at z=150. |
| P2 | paws | 🌭 Supermarket Stockroom | Supermarket, centre (430,300), 120×90, back wall z=345. Shed at (400,0.6,355), flap on the west face, x=388. |
| P3 | paws | 🍿 Cinema Projector Nook | Jack B Cinema, centre (70,100), 90×76, back wall z=138. Shed at (70,0.6,148), flap on the south face, z=156 (the park starts at z=220). |
| V1 | wings | 🍩 Crumb Attic | Brainrot Mall roof (h 26). Vent box 16×8×16 at (-280,26,-100), grille on the south face. |
| V2 | wings | 🍬 Sugar Loft | Beethoven's Café roof (h 18). Box 12×7×12 at (160,18,100). |
| V3 | wings | 🧪 Fruit Fly Hall of Fame | Science Lab roof (h 30). Box 16×8×16 at (300,30,300). |
| M1 | wigglers | Park mound | (150,0.6,360): clear of the cat, squirrel and duck (`Config.AnimalLife.Friends`). |
| M2 | wigglers | Lose river bank | (-190,0.6,-60): west bank, more than 40 studs from the fake holes (`Config.DumbWorld.Holes`). |
| M3 | wigglers | Gain river bank | (-100,0.6,60): east bank, 95 studs from the DumbHole. |
| K | wigglers | Worm Kingdom | Centre (-9000,-300,9000), far off the map, like the Inventions Lab (`Config.InventionLab.Center`). |

## 3. Config and Content

```lua
-- Design #9: secret animal world (Services/AnimalWorldService.lua + Services/WormKingdom.lua)
Config.AnimalWorld = {
	-- which animal stages use which route (Brain.lua stage keys)
	Kinds = { dog = "paw", mouse = "paw", octopus = "paw", fly = "wing", bee = "wing", worm = "wiggle", tardigrade = "wiggle", microbe = "wiggle" },
	Groups = { paw = "Pawed", wing = "Winged", wiggle = "Wiggly" }, -- character collision groups (humans stay "Players")
	FlapSize = Vector3.new(4, 4.5, 0.4), -- studs; a dog at scale 0.8 fits, but only the collision group decides
	GrilleSize = Vector3.new(4, 3, 0.4),
	MoundRadius = 12, -- DIG within this many studs of a mound = go to the Kingdom
	GuardEvery = 0.5, -- seconds: the server checks who is inside a secret room
	FirstFindCoins = 40, -- the first time ever, per secret
	DailyCoins = 5, -- after that, once per day per secret
	SecretIds = { "P1", "P2", "P3", "V1", "V2", "V3", "K1", "K2", "K3" }, -- the 9 slots on the Secret Paw Map (K = the 3 puzzles)
}
Config.WormKingdom = {
	Center = Vector3.new(-9000, -300, 9000), -- far off the map and below (FallenPartsDestroyHeight stays at -500)
	CatchBelow = -340, -- falling below this puts you back in the hall (no death)
	EmptySeconds = 60, -- with nobody inside, the Kingdom goes back to ServerStorage (phones skip it)
	MaxParts = 500, MaxLights = 10, -- build budget (CastShadow off everywhere)
	WiggleSpeed = 16, -- walk speed inside the Kingdom (all wigglers)
	CamMaxZoom = 10, CamMinZoom = 3, -- tunnel camera (CameraSafe tunnel mode)
	DigWipe = 1.2, -- seconds of dirt-spray wipe (it hides the load)
	RootOrder = { 1, 2, 3 }, -- red, yellow, blue (the painting shows 🍄🍂💧); it changes each week
	PathTiles = 6, PathShow = 3, PathMinSeconds = 2, -- 6 glowing tiles for 3 s; faster than 2 s counts as a cheat
	ChoirSteps = 4,
	PuzzleCoins = 15, -- once per day per puzzle
	ThroneFirstCoins = 150, ThroneDailyCoins = 30,
	CrownKey = "dirtcrown", -- a free cosmetic, kept in the wardrobe until you're human (CosmeticService)
	EnterCooldown = 5,
}
-- animals feel faster (edit Brain.lua stages: worm walk 5 → 9, octopus 12 → 15)
Config.Animals.Cooldowns = { bark = 4, buzz = 1.2, dig = 8 } -- per power (was 6 s for all; AnimalService uses PowerCooldown as the fallback)
Config.Animals.HoverSeconds = 3 -- after Buzz up, fall at 30% gravity
Config.Animals.HoverGravity = 0.3
```

Content (preset text; icons first, because animals can't read):

```lua
Content.AnimalWorld = {
	Plate = "🐾", Vent = "🌀", Mound = "🟤",
	NotYet = "🐾 Not yet! Lose more brain cells and you'll fit.",
	TooSmart = "🧠 Too much brain to fit. Animals only!",
	WrongAnimal = "🐾 Wrong animal! (🚪 = 🐶🐭🐙 · 🌀 = 🦟🐝 · 🟤 = 🐛)",
	Found = "%s SECRET! +%d 🪙", Again = "%s +%d 🪙", Done = "%s ✅",
	Listen = { P1 = "👂 …crunch crunch… something about a very important bone.", P2 = "👂 …sausages. Many sausages.", P3 = "👂 …a projector hums. Popcorn rains." },
	Secrets = { P1 = "🦴", P2 = "🌭", P3 = "🍿", V1 = "🍩", V2 = "🍬", V3 = "🧪", K1 = "🌱", K2 = "🪨", K3 = "✨" },
	Royal = "👑 You are the WORM ROYAL of this server!", Plaque = "👑 %s",
	Home = "⬆", Kicked = "🐾 Animals only! Back outside you go.",
}
-- Content.Guide.AnimalBy gains a "secret" goal per animal, shown after the first Mall stand:
--   dog = "🐶 Find the 🚪🐾 paw doors! (👃 ❓)", fly = "🦟 Buzz up to the 🌀 roof vents!", worm = "🐛 Find a 🟤 dirt mound and DIG (F)!"
```

Badges (all secret, `Badges.lua`): `PawPatrol` (all 3 paw rooms), `VentCrawler` (all 3 vents), `WormRoyal` (the throne), `SecretZoo` (all 9 slots, for players who come back as a different animal).

## 4. Files that change

**New**
- `Services/AnimalWorldService.lua` builds the 3 sheds, 3 vent boxes and 3 mounds. It owns the zone guard, the secret prompts, the coins and the badges. It registers each room in `Rooms.Buildings` with a `WorldService.SecretSpots[id]` exit spot outside the flap.
- `Services/WormKingdom.lua` builds the Kingdom once into `ServerStorage`. It parents it to `workspace` only while someone is inside, and puts it back after `EmptySeconds`. It also runs the 3 puzzles (server state per player), the throne, the catch plane and the plaque.
- `Client/WormKingdom.lua` gives the cave tint (a local `ColorCorrectionEffect`, and pauses `DayNight.lua` so the cave is never pitch black at night), the dig wipe, puzzle sounds, the path flash and the flap swing (visual only).

**Changed**
- `Main.server.lua:284-293`: `ghostCharacter` picks the group from the character's `AnimalForm` attribute (`Pawed`, `Winged`, `Wiggly` or `Players`). The new barrier groups `PawFlap` and `VentGrille` don't collide with `Pawed` and `Winged`. All 4 character groups pass through each other, so the "walk through players" fix stays. Also adds `regroup(char)`.
- `Main.server.lua:178-205` (Unstuck): in the Kingdom, the first press takes you to the Kingdom hall and a second press within 30 s takes you to your entry mound. In a secret room, it puts you at that room's `SecretSpots` exit. Today it would pick the "nearest spot", which from x=-9000 is effectively random.
- `BrainService.applyCharacter` (`BrainService.lua:290`) calls `regroup` when the form changes. Inside the Kingdom it sets WalkSpeed to `WiggleSpeed`.
- `AnimalService.lua:49-71`: per-power cooldowns. Dig within `MoundRadius` of a mound goes to the Kingdom; otherwise you get the old random tunnel.
- `ClientMain.client.lua:466` (buzz): adds a short `VectorForce` hover for `HoverSeconds`.
- `Brain.lua:168,172`: the worm and octopus walk speeds.
- `AnimalUI.lua`: the ❓ tile and the Secret Paw Map row of 9 icons.
- `CameraSafe.lua`: a tunnel mode. While the character has `InSecret` or `InKingdom`, it sets `CameraMaxZoomDistance` to `CamMaxZoom` and uses `LOOK = 10` in `settle()`. Invisicam stays on, and the defaults come back on exit.
- `Guide.lua:120` + `Content.Guide.AnimalBy`: secret goals. `BrainService.state` adds `secretsLeft`.
- `LowGraphics.lua`: low detail drops the Kingdom's mushroom decor and shed shelves.
- New town parts go through `part()` with roles, so they're tagged "Styled" and follow every look (CLAUDE.md map rule). The Kingdom keeps its own look, like the Inventions Lab.
- `AdminService.lua`: new commands `kingdom` (teleport an animal tester in) and `secretsreset`.
- `Config.lua`, `Content.lua`, `Badges.lua`, `Content.Updates` + `Config.Version`.

**Phones and streaming.** Don't turn on place-wide `StreamingEnabled` for this. Client code finds faraway parts by name (for example `AnimalUI.lua:140`, `workspace:FindFirstChild("Station_"..key, true)`), and streaming would break that. Instead, the lazy parenting above means phones carry zero Kingdom parts unless someone is down there. The budget is ≤500 parts, ≤10 PointLights, no shadows and Neon mushrooms. Each shed and vent box is about 25 parts. If streaming is ever turned on, set the Kingdom model to `ModelStreamingMode = Atomic` and call `player:RequestStreamAroundAsync(center)` during the dig wipe.

## 5. Save fields (made on demand, nil-safe)
- `animalSecrets = { found = {}, today = {}, day = 0, puzzles = {}, royal = false }`. Default `nil`, created the first time it's needed. `found[id] = true` is forever. `today` resets when `day` changes.
- `cosmetics.owned.dirtcrown = true`: uses the existing batch 4 field.
- `badges.PawPatrol`, etc. go in the existing `badges` table.

## 6. Server checks / anti-cheat
- **Collision groups are only the first wall.** Characters run their own physics, so an exploiter could walk through a flap on their own screen. So the server checks too: every `GuardEvery` seconds, anyone inside a secret room's box (the same test as `Rooms.buildingAt`) whose stage kind doesn't match is sent to the exit spot with `Kicked`. The same happens if an animal climbs to a new form while inside (for example worm → fly in the Kingdom).
- **The Kingdom is only reachable through the server.** The teleport happens only through `animal_power` (dig) or the mound prompt, after checking the stage kind, `MoundRadius`, `EnterCooldown` and `BrainService.blocked`.
- **The server pays every reward** from prompt triggers. It re-checks the stage kind, the distance (≤10 studs) and the daily `today` flag. Puzzles keep their state on the server: root order, tile order (sampled from the root position every 0.2 s, rejected faster than `PathMinSeconds`) and choir order. The throne needs all 3 `puzzles` flags from today.
- **No brain cells anywhere,** only coins, badges and the crown. Secrets never change how fast you fall or climb. Design #4's Server Brain meter isn't pushed either, because nothing calls `gain()` or `lose()`.

## 7. Kid-safety and Roblox policy
- **No jump scares** (CLAUDE.md, Horror "Full" only): the cave is bright and cosy, with no enemies, no chases and no darkness. The mud "fail" is soft, with no damage.
- **Preset text only:** all text is in `Content.AnimalWorld`, and the plaque shows Roblox display names (like the leaderboards, `6-policy-audit.md` "Safe already").
- **No romance:** "Worm Royal", not king/queen pairs.
- **Honest money / paid random items (May 2026):** nothing is sold, nothing is random and costs something, and the crown is free.
- **Reward-driven feeds (Aug 2026):** no feed, no autoplay. Rewards come for finding things and solving puzzles, with a daily cap.
- **Invites and notifications:** none.
- **Both paths matter equally:** Lose humans get the teaser, Gain players get Translator 👂 hints and the plaque, and animals get the content.

## 8. Build order (test each group in Studio at iPhone 17 Pro + PC)
1. **Faster animals.** Cooldowns, fly hover, worm and octopus speeds, and the secret goal lines. Setup: `becomeanimal fly`, then `worm`, then `dog`. Check: a fly reaches the Mall roof in 2 taps, a worm crosses the plaza in under 20 s, each animal sees its own goal, and the Lose and Gain humans are unchanged. Afterwards: `becomeanimal human` (never 0 cells).
2. **Collision groups + paw doors.** `ghostCharacter` regroup, the 3 sheds, the guard, and Unstuck out of a shed. Check: a dog walks in; a human (both paths) and a fly bump into the flap; walking through each other still works; the shed changes with every look (`setcells` 70B → 30B); no red Output errors.
3. **Vents + Secret Paw Map + ❓ sniff.** Check: as a fly, the coins are right the first time and then daily (`secretsreset`); the 9-slot map lights up; the `PawPatrol` and `VentCrawler` badges; Translator 👂 works for a Gain tester.
4. **Worm Kingdom shell.** Lazy load, dig wipe, hall, ⬆ home, catch plane, CameraSafe tunnel mode, Unstuck twice. Setup: `becomeanimal worm`, then `kingdom`. Check: phone FPS in town before and after (the Kingdom is gone 60 s after leaving); the camera never sits inside rock; a worm climbing to fly gets moved out.
5. **Puzzles + throne.** Check: each puzzle with taps only on the phone; the wrong-answer reset; the throne locked until all 3 are done; the crown waits in the wardrobe as a worm; the plaque shows on the park mound.

## 9. Risks and open questions
1. **Worms are rare and late** (≤302 cells, right before the rock ending). Should dogs also be allowed to dig into the Kingdom hall, leaving only the throne for wigglers? (I'd say yes if fewer than 10% of animal players ever see it.)
2. The hover physics lives on the client: an exploiter could fly anyway, but that's already true today. Rewards stay server-checked.
3. Will a dog's scaled `HumanoidRootPart` get stuck in a 4.5-stud flap at octopus scale (0.85)? Test step 2; the flap may need to be 5 studs tall.
4. Pausing `DayNight.lua` and the cave tint must be undone on every exit path (⬆, Unstuck, reset, teleport by other services). One `leave()` function, called from the guard too.
5. Moving the sheds if the 1.8 map's filler buildings already sit behind the Diner, Supermarket or Cinema (`fillTown` uses `RoadClear`/`Margin`, not these sheds): reserve the 3 spots in `Config.Map.Fill` or check in Studio first.
