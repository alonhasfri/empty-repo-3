# Design #10: Opposites Team Up (idea #8)

## 1. Bottom line
Add three things that need one smart player and one silly player (or an animal) together: **two-pad co-op doors**, a **school jailbreak**, and a **dog sniffer**. Solo players get an NPC helper, so nothing is locked for them. Everything is opt-in, uses preset text only, and gives fixed, capped rewards.

## 2. What the player sees (phone, landscape)

**The co-op door (same for everyone).** Two glowing floor pads stand about 10 studs apart in front of a closed door. A blue **🧠 pad** is for Gain humans. A pink **🌀 pad** is for Lose humans and every animal. Each pad has a big ProximityPrompt, "Press", with a 0.5 s hold. When one player presses, a 3-second ring fills above the door. If the other pad is pressed before the ring runs out, the door opens for **those two players only**. A short split-brain flash plays (the same blue/pink beam as BuddyService in design #3), and both are moved inside.

There are three doors:
1. **Castle Twin Hatch.** Two pads beside the nailed-shut hole in the odd house (`CastleService.lua:172-198`). Pressing them together opens the hole for this one trip, even without the Konami code. The castle treasure still needs the hallway puzzle.
2. **Brain Tower Lookout.** The pads are at the fountain. A lift takes both players to a small deck around the pink ball on top of the tower (`WorldService.lua:1192-1195`). Up there: a split-brain photo spot, the daily team chest, and a slide back down to the plaza.
3. **Bridge Vault.** A door in the pillar of the bridge at z -250, where the Lose side meets the Gain side (`Config.Map.River.Bridges`). Inside is a small room with the daily team chest and a "Smart + Silly" mural.

**Gain player.** Presses the 🧠 pad. A toast says "🧠 Waiting for a 🌀 partner…". If nobody comes within 8 s, or no Lose player or animal is in the server, a **"🤝 Call a helper"** button shows. It brings in **Derpy Doug**, a silly NPC who waddles over and presses the 🌀 pad. When the door opens, the Gain player gets a small brain gain plus coins (once a day per door).

**Lose player.** Same steps on the 🌀 pad. The prompt text is never scrambled by `LoseFX` (it is a confirm button). The solo helper is **Professor Pip**, a smart NPC. The reward is a small brain *loss*, which is progress on this path, plus coins.

**Animal (dog, fly, worm).** The 🌀 pad prompt shows only "🐾", with no words. Animals get coins only, never cells, so a worm can never be pushed to 0 (the same rule as the split spark in design #3). A worm uses the pad like anyone else. A fly can also land on it.

**Brand-new player.** The pads show grey with "Pick a door first" until `data.path` is set, and nobody gets team-up hints during the tutorial.

**Jailbreak (Lose human caught by the truant officer).** Today the officer walks the player to the classroom for 60 s (`SchoolService.lua:182-194`). Now the caught player sees one extra preset button at the bottom: **"🙋 Ask for a rescue"**. Tapping it puts a 🚨 icon over the School door, seen only by Gain humans within 150 studs, plus one toast for them: "🚨 Mia is stuck in class! Help at the 🏫 door?" A Gain player who walks to the door gets a prompt, **"🔓 Pick the lock"**. This opens a 5-second puzzle with a 3×3 pad of big 64 px buttons: tap 1, 2, 3 in order. At IQ 135+ the next number glows, because being smart makes things smoother. If they fail, they can try again after 3 s. If they win, class ends early: "🔔 Class is over. Freedom!" The freed player gets one preset button, **"🙏 Thanks!"**, which shows a 🙏 bubble over their head to the rescuer. Both get small rewards. If nobody comes, class simply ends after 60 s, as it does today.
- **Solo:** after 15 s with no rescuer in range, the caught player sees "🦉 Ask Professor Pip". Pip walks to the door, "solves" the lock in 5 s and frees them. The reward is the same, without the co-op bonus.
- **Animals** are never chased (`SchoolService.eligible`, line 45), so they don't take part.

**Dog sniffer (a Gain human with an adopted dog).** It builds on `AdoptService` (the pet already said Yes, `AdoptService.lua:99`). When the owner is a Gain human and the pet is a 🐶 dog, the animal menu gets one more wordless button, 👃. Tapping it turns sniff mode on or off, and only the dog can switch it. While it's on, and the two stand within 25 studs of each other:
- **Dog's screen:** a pulsing 👃 that gets stronger near a hidden **Sniff Spot**, using the AnimalUI smell trail. Pressing Bark (F) right on the spot digs up a dirt mound.
- **Owner's screen:** the mound and a prompt, **"🔍 Dig it up"**. Inside is a lost library book, an old toy or the rare 🦴 Golden Bone (fixed, not random; see §3). Both see what was found.
- **Solo Gain players** can borrow **Biscuit**, a free town dog by the Park lookout, for 3 minutes, or use their own coin pet dog (`PetFriendService`). Biscuit sniffs by himself within 8 studs, so it is slower but has the same spots.
- **Lose path:** a Lose player who has become a dog *is* the sniffer, so both paths share it.

## 3. Config and Content

```lua
-- Design #10: Opposites Team Up (Services/TeamUpService.lua). Free, fixed rewards; never Robux, never random.
Config.TeamUp = {
	Doors = {
		-- design coords (pass through WorldService sp()); `to` = where both players go
		castle = { pads = Vector3.new(0, 0.6, -432), kind = "castle" },
		tower = { pads = Vector3.new(0, 0.6, 22), kind = "tower", deckY = 64 },
		vault = { pads = Vector3.new(-145, 0.6, -232), kind = "vault" },
	},
	Window = 3, -- seconds: both pads pressed within this
	PadGap = 10, -- studs between the two pads
	HoldSeconds = 0.5, -- prompt hold time
	PartnerHintRadius = 120, -- opposite players this close get one toast
	HintCooldown = 120, -- per player
	HelperAfter = 8, -- seconds alone on a pad before "Call a helper"
	CastlePassSeconds = 60, -- the twin hatch stays open for these two this long
	Reward = { GainPoints = 3, LosePoints = 3, Coins = 15, RealPartnerCoins = 10, PerDoorPerDay = 1 },
	Jail = {
		HintRadius = 150, -- Gain players this close see the 🚨
		PuzzleSeconds = 5,
		Digits = 3, -- tap 1..3 in order
		RetryAfter = 3,
		GlowIQ = 135, -- next number glows at this IQ or more
		HelperAfter = 15, -- seconds before "Ask Professor Pip"
		GainPoints = 2, LosePoints = 2, Coins = 15,
		RescuesPerDay = 3, -- rewards per rescuer per day (rescuing still works after)
		ThanksSeconds = 4, -- 🙏 bubble time
	},
	Sniff = {
		PairRadius = 25, -- dog and owner must be this close
		SpotRadius = 12, -- dog must be this close to a spot to bark it up
		SoloRadius = 8, -- Biscuit / pet dog auto-sniff distance
		BorrowSeconds = 180,
		MoundSeconds = 30, -- mound disappears if nobody digs
		Spots = { -- design coords, 12 fixed spots; each gives its own fixed find
			{ pos = Vector3.new(120, 0.6, 300), find = "book" },
			{ pos = Vector3.new(-300, 0.6, 140), find = "toy" },
			{ pos = Vector3.new(60, 0.6, -380), find = "bone" }, -- the 🦴 Golden Bone spot (always the same one)
			-- ... 9 more, placed in Studio
		},
		Finds = { book = { gain = 2, coins = 10 }, toy = { gain = 1, coins = 15 }, bone = { gain = 4, coins = 30 } },
		DogCoins = 10, -- the dog always gets coins, never cells
		PerDay = 6, -- finds per player per day
		SpotCooldown = 600, -- the same spot refills after 10 min (per server)
	},
}
-- Add "coop", "jailbreak" and "sniff" to Config.ServerBrain.NotCounted (design #4): a smart + silly team-up stays neutral.
```

Content, new `Content.TeamUp` (preset only):
```lua
Content.TeamUp = {
	PadGain = "🧠 Press", PadLose = "🌀 Press", PadAnimal = "🐾",
	NeedPath = "Pick a door first",
	Waiting = "🧠 Waiting for a 🌀 partner…", WaitingLose = "🌀 Waiting for a 🧠 partner…",
	Hint = "🧠🤝🌀 A team door needs a partner like you!",
	CallHelper = "🤝 Call a helper", HelperGain = "Derpy Doug", HelperLose = "Professor Pip",
	Opened = "🧠⚡🌀 Smart + Silly = open!",
	AskRescue = "🙋 Ask for a rescue", RescueHint = "🚨 %s is stuck in class! Help at the 🏫 door?",
	PickLock = "🔓 Pick the lock", LockTip = "Tap 1, 2, 3!", Freed = "🔓 Freed by %s!",
	Thanks = "🙏 Thanks!", AskPip = "🦉 Ask Professor Pip",
	Dig = "🔍 Dig it up", Found = { book = "📕 A lost library book!", toy = "🧸 An old toy!", bone = "🦴 THE GOLDEN BONE!" },
	Borrow = "🐕 Borrow Biscuit (free, 3 min)",
}
```

## 4. Files and modules

**New**
- `ServerScriptService/Services/TeamUpService.lua`: builds the pads and doors, the press window, the NPC helpers (`FriendService.npc`, as at `WorldService.lua:1218`), the jailbreak state, the sniff spots, and the rewards.
- `StarterPlayerScripts/Client/TeamUp.lua`: the 3 s ring, the lock puzzle, the rescue and Thanks buttons, the 🚨 marker, the mound, and the 👃 pulse.

**Existing**
- `SchoolService.lua`: in the catch block (line ~183), set `s.caught = true` and call `TeamUpService.onCaught(player)`. Add `SchoolService.release(player)`, which calls `finish(player, s, T.ClassOver)` only when `s.phase == "in" and s.caught`.
- `CastleService.lua`: in the hole trigger (line 182), let the player through if `TeamUpService.hasCastlePass(player)`. `CastleService.unlocked` stays the same, so the Konami secret keeps its value.
- `AdoptService.lua`: export `AdoptService.ownerOf(pet)` next to `petOf` (line 57).
- `AnimalService.lua`: in the `bark` branch (line 48), call `TeamUpService.onBark(player, root.Position)`.
- `Client/AnimalUI.lua`: add the 👃 button (shown only when the server sets the `Sniffer` attribute).
- `WorldService.lua`: leave space at the fountain and the bridge pillar for the pads, and add the tower deck to `buildPolish`.
- `Main.server.lua`: add `TeamUpService.start()` after `SchoolService.start()` (line 415).
- `AdminService.lua` + `Config.Commands`: add `teamupreset`, `catchme`, `coophelper` and `sniffshow`.
- `Config.lua`, `Content.lua`: the blocks above, a version bump and a What's new entry.

## 5. Save fields (made on demand, nil-safe)
`data.teamUp` (default nil, built the way `cos()` is in CosmeticService):
- `day` = nil (UTC day number). When it changes, reset the counters below.
- `doors` = {} (doors rewarded today, e.g. `{ tower = true }`)
- `rescues` = 0, `finds` = 0 (today)
- `bone` = nil (true after the first Golden Bone, for a one-time toast)

Castle passes, pad presses, rescue requests and sniff mode live only in server memory and are never saved.

## 6. Server checks / anti-cheat
- The **server** records each pad press time, path and stage. It checks that both presses fall within `Window`, that they come from two different players, that each one is within 8 studs of their own pad, that neither is AFK (`QoLService.lua:62`) or `BrainService.blocked`, and that the stage fits the pad colour.
- Only the two players who pressed get moved. Nobody can be pulled in. Pads have no collision, so nobody can block a pad.
- The rescue puzzle is only a picture: the client sends the tap order, and the server checks the order and time against the digits it chose, and that the rescuer is a Gain human within 12 studs of the door. It is accepted only while the target is `caught` and has asked.
- Sniff: the server checks the dog's stage, the adoption owner, both distances, and the spot cooldown. The dig prompt works only for the owner. Every reward is capped per day.
- Animals get coins only. Lose rewards use `BrainService.lose`, which already stops at the human floor for humans.

## 7. Kid-safety and Roblox policy
- **Opt-in:** a door needs two separate presses. The rescue needs the caught player's own tap ("Ask") and the helper's tap. Sniffing needs adoption Yes, plus the dog turning 👃 on. Either side can walk away at any time.
- **No trapping:** every room behind a door has an exit door, the tower has a slide, and 🆘 Unstuck works everywhere. The jailbreak only ever *shortens* class.
- **Preset text only:** "Thanks!" and 🙏 are the only player-to-player messages. Names are display names of players already in the server. Nothing needs chat.
- **No romance:** 🤝 and 🙏 only, as in the friends meter rule (`PetFriendService.lua:4`).
- **Honest money / paid random items (May 2026):** nothing costs Robux, and every find is fixed per spot, so there is nothing random.
- **Reward-driven feeds rule (Aug 2026):** not touched.
- **Invites/notifications:** no experience notifications. The partner hint is an in-game toast with a 120 s cooldown, hidden by Settings → Fewer notifications. Inviting goes through design #3's Buddies app.
- **No jump scares:** the officer and the castle hatch keep their cartoon look.

## 8. Build order (Studio, iPhone 17 Pro + PC each time)
1. **One co-op door (tower).** Pads, window, lift, deck, slide, rewards. Test with Studio "Local Server, 2 players": Gain + Lose (`setpath`), Gain + dog (`setcells 1000000000`), Gain + worm (`setcells 250`). Check that only the two pressers move, that the animal gets coins only, and that Unstuck works on the deck.
2. **NPC helpers + the other two doors.** Solo test: `coophelper` skips the 8 s wait. Castle hatch: check that the trip works without Konami and that the hatch closes after 60 s. Vault: check the exit. Check the pads in all 5 looks and in Low detail.
3. **Jailbreak.** `schoolbell`, then `catchme` (puts the player straight into the caught state). Player 2 is a Gain human. Check the 🚨 marker, the puzzle at phone size (buttons 64 px), the glow at IQ 135+ (`setcells`), Thanks, and the Professor Pip fallback.
4. **Dog sniffer.** Adopt between 2 players, then `sniffshow` (shows the spots). Check the 👃 button, Bark on a spot, the owner-only prompt, the caps, borrowing Biscuit, and a coin pet dog.
5. **Polish.** Hints and cooldowns, `teamupreset`, What's new, the staff `sweep`. Restore the test account (`setcells 70000000000`, Gain).

## 9. Risks and open questions
1. Does the Twin Hatch make the Konami secret feel less special? This design gives a one-trip pass only. Should one co-op trip unlock the castle for good instead?
2. Busy servers: random players could "steal" your pad partner. The first two valid presses win, and the others see "Door busy, try again".
3. NPC helpers make solo play possible but less social. Should the real-partner bonus be bigger to push co-play (and invites, design #3)?
4. The sniff spot positions need placing by hand in Studio, after the 1.8 River City map is final.
5. Could farmers use alt accounts at a door? The once-a-day-per-door cap keeps it small. Is that low enough?
