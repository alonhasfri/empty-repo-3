# Streaming plan (getting the game ready for phones)

## The simple version

Right now every phone that joins downloads the **whole** map: about 30,000 pieces, including places
far away that the player can't even see (the Moon, the castle, the Inventions Lab). That makes joining
slow and can crash weaker phones.

Roblox has a switch called **streaming**. With it on, a phone only loads the part of the town near the
player and loads more as they walk. Far places load when you go there.

The catch: some of our scripts assumed "everything is always there". With streaming on they would
miss far buildings (wrong colours after a look change), point the guide arrow at nothing, or drop a
player into empty space after a long teleport.

**What was done:** the scripts were fixed so they work both ways. The fixes only switch on when
streaming is on. **Today streaming is still OFF**, so the game plays exactly as before.

**What you need to do to turn it on:** change a few settings in Roblox Studio (steps below), change one
line in `Config.lua`, then play-test with the checklist. If anything looks wrong, switch both back off.

---

## How to turn it on (step by step)

Both switches must match: **Studio's setting** and **`Config.Streaming.Enabled`**. Scripts can't flip
Studio's setting themselves (Roblox only allows it in Studio or the place file).

1. In Studio: **File → Version History** first (a backup), or commit in Git.
2. In the **Explorer**, click **Workspace**. In **Properties**, find the **Streaming** section and set:
   | Property | Value |
   |---|---|
   | StreamingEnabled | ✅ on |
   | StreamingTargetRadius | 512 |
   | StreamingMinRadius | 128 |
   | StreamOutBehavior | Opportunistic |
   | StreamingIntegrityMode | Default (or MinimumRadiusPause if players fall through floors) |
   | ModelStreamingBehavior | Default (leave it) |
   Every model's own **ModelStreamingMode** stays **Default**; the server sets the important ones itself.
3. In `roblox/src/ReplicatedStorage/Shared/Config.lua`, set `Config.Streaming.Enabled = true`
   (same numbers as Studio for `TargetRadius` / `MinRadius`).
4. Press Play. The Output must show **no** `[Streaming]` warning. (A warning means the two switches
   don't match. If Studio is on but Config is off, the safe code runs anyway, but fix the Config.)
5. Go through the test checklist below on the phone emulator and on PC size.
6. Publish only after the checklist passes. To undo: untick StreamingEnabled and set the Config back to false.

**Optional (Rojo / place file):** Rojo can set these too, so the place file always has them. In
`roblox/default.project.json` you would add a `"Workspace"` entry next to `"ReplicatedStorage"`:

```
"Workspace": {
  "$className": "Workspace",
  "$properties": {
    "StreamingEnabled": true,
    "StreamingTargetRadius": 512,
    "StreamingMinRadius": 128,
    "StreamOutBehavior": "Opportunistic"
  }
}
```

This was **not** added on purpose (the JSON file can't hold comments, and adding it would turn
streaming on for everyone the next time Rojo syncs). `roblox/tools/build_rbxlx.py` line ~76 writes the
Workspace with only a Name; it would need the same properties if you build the place file that way.

---

## Test checklist (with streaming ON)

Use Studio's device emulator (iPhone size) and also PC size. Watch the Output for red errors.

- [ ] **Join** on the phone emulator: you spawn on solid ground, the town fills in around you, no errors.
- [ ] **Rejoin** after leaving somewhere far: you come back at your saved spot without falling.
- [ ] **Walk to every district** (lobby plaza, Gain side, Lose side, Mall, park, school, river): buildings
      appear as you walk, nothing stays grey or half-built.
- [ ] **Look change:** change your brain level (admin `setcells`) to toon (dumb), low-poly (really
      dumb), smart and really smart. Then **walk somewhere far** and check the buildings there have the
      **new** look too (colours, building tops, hidden roofs, skyline, pavement, outlines in toon).
- [ ] **Day and night:** at night, far street lamps and skyline windows are lit when you walk to them.
- [ ] **Teleports:** every door, the path doors, the bus, a Hoppr ride, the truant officer taking you to
      school, the fake shortcut into the ball pit, the robot job: you land on a floor, not in the air.
- [ ] **Every station prompt works** (Lose stands, library, theater, gate, jobs, coffee, Phone Shop,
      slime, trampoline, fortune teller…): the prompt shows up with its stand, not floating.
- [ ] **Guide arrow:** with a goal far away, the arrow still points the right way.
- [ ] **Animals:** become a dog / fly / worm (admin `setcells`, put it back to 70000000000 after). The
      animal menu's stand list and sniff trail lead to far stands.
- [ ] **Inventions Lab** (far away at about 9000, 2500, -9000): go there, the reveal shows the
      exhibit, the portal home works.
- [ ] **Castle:** each castle room teleport lands on the floor; the odd-house hole and torches still work.
- [ ] **Space:** launch to the Moon and come back to the launch pad.
- [ ] **Homes:** visit your own home and a friend's home.
- [ ] **Average Files notes** (horror side plot) far away are visible/hidden correctly.
- [ ] **Dumb signs** (Lose path, very low brain): far signs show flipped arrows when you reach them.
- [ ] **Cutscenes** that fly the camera over the town (path choice overview, Genius ending, the hall
      tour): the places they show are loaded (see risks).
- [ ] **Admin:** `tp` to and `bring` a far player.

---

## Technical part

### New file
- `roblox/src/ReplicatedStorage/Shared/Streaming.lua`: shared helpers.
  - `Streaming.enabled()`: `Config.Streaming.Enabled` **or** Studio's actual `workspace.StreamingEnabled`
    (read-only at runtime). With both off every helper is a no-op.
  - Server: `prepare(player, pos)` = `pcall(player:RequestStreamAroundAsync(pos, RequestTimeout))`;
    `setMode(model, "Atomic"|"Persistent")`; `startServer()` warns if Config and Studio disagree, then
    marks every Model holding a `ProximityPrompt` or `Humanoid` as **Atomic** (skipped above
    `AtomicMaxParts` parts so whole blocks still stream in pieces), marks `Config.Streaming.Persistent`
    top-level models **Persistent**, and publishes the positions of far parts named `Station_*`,
    `Work_*`, `CrossroadsSpot` as attributes on `ReplicatedStorage.StreamSpots` (always replicated).
    It keeps watching `workspace.DescendantAdded` for things built later (homes, events).
  - Client: `spot(name)`, `findPart(name)` (real part or a `{Position}` stand-in), `onTagAdded(tag, fn)`,
    `onAdded(container, fn)` (both connect only when streaming is on), `debounce(fn, s)`, `waitUntil(fn, t)`.

### Config
- `Config.lua:526` `Config.Streaming = { Enabled = false, TargetRadius = 512, MinRadius = 128,
  RequestTimeout = 5, AtomicMaxParts = 400, Persistent = {}, SpotPrefixes = {...}, RestyleDebounce = 2 }`.

### Server (load the area before moving the player)
- `Main.server.lua:54-56` require + `task.delay(3, Streaming.startServer)`; `:348` before the rejoin pivot.
- `Services/WorldService.lua:962` in `WorldService.teleport` (covers doors, path doors, bus, rides to
  spots, admin `goto`, lobby returns from lab/castle/space/homes).
- `Services/InventionLab.lua:172` before the lab arrival.
- `Services/SpaceService.lua:286, 303` started in parallel with the launch / return scene.
- `Services/CastleService.lua:117` in `tp`.
- `Services/HomeService.lua:288` going into a home.
- `Services/LifeService.lua:205, 234` ride arrivals at a work position.
- `Services/SchoolService.lua:193` truant officer → classroom.
- `Services/DumbWorldService.lua:120` fake shortcut → ball pit.
- `Services/ProjectService.lua:933` robot job → work position.
- `Services/AdminService.lua:365, 373` `tp` / `bring`.
- Not changed: `ConversationService.lua:133` (the spot is within `StartRadius` of the player, already loaded).

### Client (late parts get the same treatment)
- `Client/Style.lua:669-696`: CashGrabOnly / Disclaimer parts that load later get the current look;
  the toon outline building list is re-found when new walls load; sign decorations rebuild (debounced
  6 s) when new signs load; `originals` becomes weak-keyed. (Styled and Sign already had added-listeners.)
- `Client/MapSync.lua:201-225`: Skyline / House / ShopFront / Decor / River / Pavement under `Town`
  follow the look when they load (before, only `Props` was watched).
- `Client/BuildingShapes.lua:228-310`: a building model that loads later gets the current look's top
  unless the existing tops already cover it (coarse grid check), and its `Gable` is hidden when the look hides gables.
- `Client/DayNight.lua:122-139`: late lamps (`LampHead` PointLights) and `SkylineWindow` parts copy the night/day state.
- `Client/Ride.lua:39-42`: the road list is rescanned on every ride request (roads load/unload).
- `Client/Guide.lua:189-212`: far targets use the shared spot position; the real part is searched again every 2 s.
- `Client/AnimalUI.lua:141-143`: the stand list uses `Streaming.findPart`.
- `Client/InventionLab.lua:118-122`: the reveal waits up to 3 s for the exhibit to load.
- `Client/Horror.lua:54-64`: notes that load later are refreshed (visible / prompt on or off).
- `Client/DumbSigns.lua:84-98`: late signs are flipped at once; `flipped` is weak-keyed and cleared in place.
- `Client/NpcReact.lua:19`: `said` is weak-keyed (unloaded NPCs are forgotten).
- Already fine (checked): `WorldLabels.lua` and `AutoTexture.lua` (listen to `workspace.DescendantAdded`),
  `LowGraphics.lua` (listens while on), `Conversation.lua` (rooms prompts listener), `InventionHall.lua`
  (tag added signal), `RoomGuide.lua` / `Konami.lua` (look up nearby parts at use time), `NpcReact.lua`
  (rescans every 20 s and checks `head.Parent`).

### Risks / known limits
- **Camera cutscenes** fly the camera, but streaming follows the *character*. Shots farther than
  ~512 studs from the player (the Genius ending, the path-overview flyover) may show unloaded areas.
  Fix if seen: set `player.ReplicationFocus` on the server during the scene, or a `prepare()` per shot.
- `TownMood.lua` raycasts for ground height; in unloaded areas it falls back to y = 0.5 (decor may float slightly).
- `BuildingShapes` streaming top: the "already covered" test is geometric (a top part above the roof
  footprint). Overlapping buildings could skip a top; a double top is also possible but unlikely.
- Atomic models: a model with a prompt and more than 400 parts stays non-atomic (on purpose).
  If a prompt shows without its stand, raise `AtomicMaxParts` or give that model its own Model.
- `prepare()` yields up to 5 s inside teleports (only when on). A slow phone may wait a moment before moving.
- `LowGraphics.lua` keeps a strong table of changed parts; with streaming it slowly holds on to unloaded parts (small memory leak).
- Not tested in Studio (no Studio in the cloud). Selene: 0 parse errors.
