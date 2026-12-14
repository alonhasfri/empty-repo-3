# Design #8: The Brain Zoo (a collection book of original critters)

## 1. Bottom line
24 silly, made-up "brainrot critters" (a Toaster Shark, a Sock Octopus) pop up one at a time around town. Lose players befriend them, Gain players study them, and animals sniff, buzz or dig to find hidden ones. Everything goes into a picture book with ??? slots and rare shiny versions (exact odds shown).
Earned only by playing: never sold, never in a paid pack, no trading. Every name is our own, so there are no meme characters.

Why: collecting plus rare versions is what keeps "Steal a"/"Plants vs" brainrot players coming back (BIG_IDEAS #6). Real meme names are a legal risk right now (the "Tung Tung Tung Sahur" lawsuit), so we invent all of them.

## 2. What the player sees (phone, landscape)

**Brand-new player.** No critters before a path is picked, the tutorial is done and `Config.UI.CalmStartSeconds` has passed, so the first 10 seconds stay clean (design #2). About 60 seconds after the tutorial, one guaranteed common critter appears about 15 studs away, with one toast: "Something silly is hiding nearby! Walk up to it."

**Lose player (human).**
1. A small critter (3 to 6 blocky parts, gently bobbing) fades in on the ground near them, for example a Sock Octopus in the Brainrot Mall. No pop at the camera and no sound sting.
2. They walk up to it. A prompt says "🧦 Befriend" (hold 0.5 s). The critter does a happy hop and waves, then poofs into the book. Nobody gets hurt and nothing is trapped.
3. A card slides in: the name, "NEW! 3 / 24", a little brain **down** for a new critter (progress on the Lose path), plus coins. "📖 See book" opens the book.
4. Below 45B cells, `LoseFX` may scramble the critter's description, but **never** its name, the odds or buttons.

**Gain player.**
1. Same spawn. The prompt says "🔍 Study" (hold 1.5 s, while a scan ring fills).
2. A fact card shows the critter's description and "Studied: 5 / 24". A new critter gives a little brain **up** plus coins. The critter waddles off (released, not kept).
3. **Scientists only:** once a whole family is studied (4 critters, or 3 for the hidden family), the Inventions Lab gets a new **Critter Scanner** pedestal next to the portal. Tapping it unlocks that family's **invention variant**: your exhibit machine in the hall wears the family look (the Kitchen family gives the "Solve World Hunger" machine a toaster-and-shark-fin skin), and you get a matching trail. It is personal and cosmetic, and changes no stats. Gain players who aren't Scientists still fill the whole book. The book just says "🔬 Become a Scientist to unlock variants."

**Animal (dog, fly, worm and the other stages).**
- Animals catch by bumping into a critter. There is no prompt to read.
- 🐶 **Dog:** BARK makes hidden critters within `BarkRadius` pop out. The wordless menu gets a 👃🐾 button that draws the existing smell trail (`AnimalUI.trail`) to the nearest critter.
- 🦟 **Fly / bee:** BUZZ UP shows rooftop critters. They spawn only on roofs, so only flyers can reach them.
- 🐛 **Worm:** after DIG, there's a 50% chance a burrow critter waits at the arrival spot.
- A 📖 button in `AnimalUI` opens a picture-only book: shapes and ??? silhouettes, no words. Animals get **coins only, never cells**, so a worm can't be pushed to 0 cells (the POOF ending). This is the same rule as design #3.

**The book (all paths).** A phone app, 📖 **Brain Zoo**, with 6 pages, one per family. Each slot shows the critter, or a grey ??? silhouette with "Found in: Microwave Diner". A shiny star appears once you have the shiny version. At the top of every page there's a fixed line: "Shiny chance: 2% (1 in 50) every time. Your 25th find of the same critter is always shiny." It also lists each critter's exact chance when one appears in that area, worked out from Config. The book is a still grid: no scrolling feed, no autoplay.

## 3. Config and Content

```lua
-- Design #8: the Brain Zoo (Services/ZooService.lua, Client/Zoo.lua, Shared/ZooModels.lua).
-- Free, earned by playing only. Never sold, never in paid packs, no trading.
Config.Zoo = {
	StartAfterTutorial = 60, -- seconds: the first guaranteed common critter
	EveryMin = 40, EveryMax = 70, -- seconds between spawns near each player
	Life = 90, -- a critter leaves after this long
	MaxPerPlayer = 2, -- live critters per player
	MaxPerServer = 40, -- pooled; the client reuses models
	DistMin = 12, DistMax = 30, -- studs from the player
	CatchRadius = 9, -- server-checked distance
	BefriendHold = 0.5, StudyHold = 1.5, -- seconds (the server times Study)
	ShinyChance = 0.02, -- 2% = 1 in 50, shown in the book
	ShinyEvery = 25, -- your 25th find of the same critter is always shiny (shown)
	Weights = { common = 70, rare = 25, epic = 5 }, -- per area; percentages shown in the book
	HiddenHumanShare = 0.1, -- humans see hidden critters this often compared to animals (shown)
	NewCoins = { common = 15, rare = 40, epic = 100, hidden = 100 },
	RepeatCoins = 3, ShinyCoins = 50,
	CoinsPerDay = 150, -- repeat + shiny coins per UTC day
	NewPoints = 1, -- brain points for a NEW critter only (Gain up, Lose down); animals: coins only
	PointsPerDay = 8, -- daily cap on Zoo brain points
	DigChance = 0.5, -- worm: a burrow critter at the dig arrival spot
	FamilyPrize = { kitchen = "zoo_toast", mall = "zoo_sock", screen = "zoo_wifi", school = "zoo_pencil", town = "zoo_popcorn", hidden = "zoo_paw" },
	BookPrize = "zoo_keeper", -- all 24: the Zookeeper Hat + a badge
	Variants = { kitchen = "hunger", mall = "robots", screen = "teleport", school = "translator", town = "cure", hidden = "space" },
	Critters = { -- key, family, area (place key from WorldService addPlace, "street" = outdoors, "roof"/"burrow"/"sniff" = hidden), rarity
		{ key = "toastershark", family = "kitchen", area = "diner", rarity = "common" },
		{ key = "spoonmoth", family = "kitchen", area = "supermarket", rarity = "common" },
		{ key = "noodlenewt", family = "kitchen", area = "diner", rarity = "rare" },
		{ key = "fridgefrog", family = "kitchen", area = "supermarket", rarity = "epic" },
		{ key = "sockoctopus", family = "mall", area = "lose", rarity = "common" },
		{ key = "escalatorsnail", family = "mall", area = "lose", rarity = "common" },
		{ key = "pricetagparrot", family = "mall", area = "lose", rarity = "rare" },
		{ key = "hangerbat", family = "mall", area = "lose", rarity = "epic", alsoPit = true }, -- also in the DumbWorld ball pit
		{ key = "chargercobra", family = "screen", area = "phoneshop", rarity = "common" },
		{ key = "wifijelly", family = "screen", area = "street", rarity = "common" },
		{ key = "buffercat", family = "screen", area = "phoneshop", rarity = "rare" },
		{ key = "popuppig", family = "screen", area = "street", rarity = "rare" },
		{ key = "pencilpenguin", family = "school", area = "gain", rarity = "common" },
		{ key = "calcucrab", family = "school", area = "gain", rarity = "rare" },
		{ key = "footnoteferret", family = "school", area = "university", rarity = "rare" },
		{ key = "chalkchameleon", family = "school", area = "university", rarity = "epic" },
		{ key = "staplerstork", family = "town", area = "office", rarity = "common" },
		{ key = "popcornporcupine", family = "town", area = "cinema", rarity = "common" },
		{ key = "lattellama", family = "town", area = "cafe", rarity = "common" },
		{ key = "bandagebeetle", family = "town", area = "hospital", rarity = "rare" },
		{ key = "gavelgecko", family = "town", area = "courthouse", rarity = "rare" },
		{ key = "benchbadger", family = "hidden", area = "sniff", rarity = "hidden" }, -- dog bark / sniff
		{ key = "antennaalbatross", family = "hidden", area = "roof", rarity = "hidden" }, -- fly / bee
		{ key = "pipemole", family = "hidden", area = "burrow", rarity = "hidden" }, -- worm dig
	},
}
```

**The 24 critters** (the text lives in `Content.Zoo.Critters[key] = { name, desc }`; descriptions have no emoji):

| Critter | Where | Rarity | Description |
|---|---|---|---|
| Toaster Shark | Microwave Diner | common | Swims through bread. Pops up when it is done. |
| Spoon Moth | Supermarket | common | Flutters toward shiny cutlery instead of lamps. |
| Noodle Newt | Microwave Diner | rare | Made of one very long noodle. Nobody has found the end. |
| Fridge Frog | Supermarket | epic | Lives behind the yogurt. Its croak keeps the milk cold. |
| Sock Octopus | Brainrot Mall | common | Eight legs, eight socks, and not one pair matches. |
| Escalator Snail | Brainrot Mall | common | Rides the escalator all day. Has never reached the top. |
| Price-Tag Parrot | Brainrot Mall | rare | Shouts "SALE!" at everything, even at clouds. |
| Coat-Hanger Bat | Brainrot Mall (and the ball pit) | epic | Hangs upside down in the changing rooms, holding your jacket. |
| Charger Cobra | Phone Shop | common | A cable that is always just too short to reach. |
| Wi-Fi Jellyfish | Streets | common | Floats to wherever the signal is best. Has three bars. |
| Buffering Cat | Phone Shop | rare | Spins in a circle while it loads. Still loading. |
| Pop-Up Pig | Streets | rare | Appears in the corner and asks "Are you sure?" |
| Pencil Penguin | School | common | Slides around on its belly, leaving neat lines. |
| Calcu-Crab | School | rare | Only pinches even numbers. Very fair. |
| Footnote Ferret | University | rare | Hides at the bottom of every page with a tiny fact. |
| Chalkboard Chameleon | University | epic | Turns into whatever was written on the board last. |
| Stapler Stork | Office Tower | common | Delivers paperwork, two pages at a time, clipped. |
| Popcorn Porcupine | Jack B Cinema | common | Its spikes are popcorn. Butter is optional. |
| Latte Llama | Beethoven's Café | common | Draws a leaf in its own foam, then sips it. |
| Bandage Beetle | Hospital | rare | Puts a little plaster on every scraped knee. |
| Gavel Gecko | Courthouse | rare | Taps its tail on the floor and says "Order!" |
| Bench Badger | Hidden (dogs sniff it out) | hidden | Naps under park benches. Smells of lost sandwiches. |
| Antenna Albatross | Hidden (rooftops, flyers) | hidden | Sits on rooftop aerials and gets every channel. |
| Pipe Mole | Hidden (underground, worms) | hidden | Plays tunes on the water pipes. Mostly one note. |

**Name check (do this for every new critter):** English pun plus a real animal. No fake-Italian sound-alikes (no names ending in -ino, -ini or -ero), none of "Tung", "Sahur", "Skibidi" or "Tralala", no real people, no brands. This is the same parody rule as Jack B Movies and Noble Prize.

**Sample `Content.Zoo` keys:**
```lua
Content.Zoo = {
	App = { icon = "📖", name = "Brain Zoo" },
	FirstHint = "Something silly is hiding nearby! Walk up to it.",
	Befriend = "Befriend", Study = "Study",
	New = "NEW! %s (%d / 24)", Again = "%s again! 💰 +%d", Shiny = "✨ SHINY %s! 💰 +%d",
	Odds = "Shiny chance: %d%% (1 in %d) every time. Your %dth find of the same critter is always shiny.",
	AreaOdds = "When a critter appears here: %s", Unknown = "???", FoundIn = "Found in: %s",
	HiddenNote = "Hidden critters: animals find them often, people rarely (1 in 10 as often).",
	NeedScientist = "🔬 Become a Scientist to unlock invention variants.",
	Variant = "🔬 New look unlocked: %s (%s family)",
	FamilyDone = "📖 Page complete! New in your wardrobe: %s",
	CapReached = "The critters are sleepy. More coins tomorrow!",
	NotSold = "Critters can't be bought or traded. Find them by playing.",
}
```

## 4. Files and modules

**New**
- `ServerScriptService/Services/ZooService.lua`: the spawn clock for each player (like `GoldenBrainService`), area lookup with `Rooms.buildingAt(root.Position)` (`Rooms.lua:915`; nil means "street"), spot finding (a raycast like `GoldenBrainService.findSpot`, which allows indoor floors), the shiny roll, `zoo_catch` / `zoo_study_start` / `zoo_study_done` / `zoo_book` / `zoo_variant`, rewards and caps.
- `ReplicatedStorage/Shared/ZooModels.lua`: one builder for each critter, 3 to 6 primitive Parts (Ball, Block, Cylinder, plus the cone mesh `rbxassetid://1033714` already used in `CosmeticService.lua`). No outside meshes. Shiny = gold accent and `Sparkles` (in Low detail: a gold colour only).
- `StarterPlayer/StarterPlayerScripts/Client/Zoo.lua`: builds the templates once and **pools** them (reuses them, never destroys). One bob loop for all critters (off in Low detail or reduced motion). Draws the critters this server sent to *this* player only, plus the prompts, the catch card and the book screen.

**Existing**
- `Main.server.lua`: `require(Services.ZooService).start()` next to `InventionLab` (line ~395).
- `AnimalService.lua`: one hook at the end of each power branch: `if AnimalService.onPower then AnimalService.onPower(player, power, root.Position, to) end`. ZooService sets it, so there's no circular require.
- `InventionLab.lua`: a "Critter Scanner" pedestal built in `build()` near the portal. `invlab_info` also returns `variant = true/false` for the client skin. Add a new `zoo_variant` handler (it checks `canDoProjects` and `inHall`).
- `DumbWorldService.lua`: export `pitCF`, so ZooService can spawn the Coat-Hanger Bat in the ball pit.
- `CosmeticService.lua`: add a `CosmeticService.grant(player, key)` helper (design #3 needs it too, so build it once). The new items use `tier = "zoo"`, so `rollTier()` (`:183`) can never give them from the Daily Spin. Trails on animals stay as they are now (wardrobe only).
- `Config.lua`: `Config.Zoo`, 7 `Config.Cosmetics.Items` (`tier = "zoo"`), `"zoo"` in `Config.UI.PhoneApps` (both paths) and `PhoneFirst` right after `"quests"`, 3 admin commands, and `Config.Version` bumped.
- `Content.lua`: `Content.Zoo`, cosmetic names, and a What's new entry.
- `PhoneOS.lua`: `EXTRA.zoo` (like `EXTRA.spin`, line ~71).
- `AnimalUI.lua`: 📖 picture book and 👃🐾 critter-trail buttons.
- `LoseFX.lua`: may scramble `desc` only.
- `AdminService.lua`: `H.zoospawn`, `H.zoofill`, `H.zooreset` (like `H.golden`, line 433).
- `Badges.lua`: "First Critter" and "Zookeeper" (IDs 0 until made).

## 5. Save fields
`data.zoo`, made on demand like `cos()` (`CosmeticService.lua:31`), default nil:
- `got = {}`: `[key] = count` (capped at 99)
- `shiny = {}`: `[key] = true`
- `variants = {}`: `[family] = true`
- `day = nil`, `coins = 0`, `points = 0`: the daily caps (UTC day, like `today()` in CosmeticService)
- `hinted = nil`: the first guaranteed critter was given

Live critters are **not saved**. Prizes go into the existing `cosmetics.owned`.

## 6. Server checks / anti-cheat
- The server picks the critter, the shiny roll (`Random.new()` on the server), the spot and a one-time id. The client only gets `{id, key, shiny, pos}` and asks to catch it by id.
- On a catch, the id must belong to that player, still be alive, and be at least 0.5 s old. The player's root must be within `CatchRadius` (`WorldService.near`, `WorldService.lua:1044`). Catches are limited to 1 per second.
- Study is timed on the server: `zoo_study_done` is refused sooner than `StudyHold - 0.1` s after `zoo_study_start`.
- Hidden critters spawn only after the server ran that player's bark, buzz or dig (the AnimalService hook). Roof critters are placed on real roof tops (a downward raycast hits a building's roof part).
- Daily caps on coins and points. Brain points only for a critter you've never had, so repeat farming can't move your path. Animals get coins only. Nothing works while `BrainService.blocked(player)` or `data.dead`.

## 7. Kid-safety and Roblox policy
- **Paid random items (May 2026):** not touched. No Robux anywhere in the Zoo, coins can't be bought (no dev products), there are no packs or eggs, and no trading. If coins are ever sold, a `PolicyService` check must come first (audit #14). We show the odds anyway (our honest-money rule).
- **Reward-driven feeds (Aug 2026):** critters are not media. You walk to one in 3D, there's no scrolling or autoplay, the book is a still grid, and spawns and rewards have daily caps.
- **Real meme characters:** all 24 are original, and the name check in section 3 applies to new ones.
- **No trading or gifting:** no scams, no "value" pressure, no pestering friends.
- **Preset text only.** No naming critters and no typing.
- **No jump scares:** critters fade in at least 12 studs away and never move toward the camera. "Befriend" and "release" wording: no trapping or hurting animals, and no gore.
- **No romance:** critters are friends; no hearts used as "love".
- **Notifications and invites:** none. Not a reason to send any.
- **Honest money:** every reward is shown on the card, and the odds are printed in the book before you hunt.

## 8. Build order (test each in Studio: iPhone 17 Pro sim + PC)
1. **Models only.** Add `ZooModels.lua` and a temporary admin `zoospawn <key|shiny>` that places one critter in front of you. Check all 24 in all 5 looks and in Low detail (no sparkles, under 7 parts each), and the bob with reduced motion on.
2. **Spawning and catching.** ZooService clock, pool, catch and study, save. As Gain (`setpath Gain`) and Lose (`setpath Lose`): walk into the Mall, Diner and School and check the area pools. Check the card on a phone. Rejoin and check the save. Set `setcells 30000000000` (Lose, below 45B) to check that LoseFX scrambles only descriptions.
3. **Book app and odds.** The phone app on the toy, cozy and real phones, the ??? slots, and the per-area percentages adding up to 100%. `zoofill <family>` gives the family prize once, and the spin never gives `zoo` items. `zooreset` clears `data.zoo`.
4. **Animals and hidden critters.** `setcells 1000000000` (dog: bark and the sniff trail), `setcells 100000` (fly: roof critters), `setcells 250` (worm: dig arrival). Check coins only, the picture book, and the ball-pit bat (walk into a fake shortcut).
5. **Scientist variants and polish.** Get a Scientist account (career admin) to the Inventions Lab, then check the Critter Scanner and the exhibit skin. Then the badges, What's new and version. Afterwards put the test account back with `setcells 70000000000`.

## 9. Risks and open questions
1. **Indoor spawning.** `Rooms.buildingAt` plus a raycast may drop critters inside furniture or walls. Fallback: a few fixed "critter spots" per room in `Rooms.lua`.
2. **Phone home screen.** Putting `zoo` after `quests` pushes one app (`braintalks` on Gain, `shop` on Lose) into More. Is the owner happy with that?
3. **Only you see your critters.** This is calm and has no grab races, but friends can't point at the same one. Shared spawns could come later, maybe tied to design #4's events.
4. **The hidden family needs an animal.** Humans can still find them at 1 in 10 the rate (shown), so Gain players can finish the book, but slowly. Is that fair enough?
5. **Shiny pity at 25.** It makes repeat hunting feel safe, but it could push kids to farm one critter. The daily coin cap limits it. Keep it, or drop it?
