# Smooth restyle (no freeze when the look changes)

## In simple words
When your brain level changes the town's look (when you join, cross a brain threshold, or turn Low detail on or off), the game repaints thousands of parts. Today it does most of that in one go, so a weak phone freezes for about half a second to a second and a half, then stutters.

This change lets the game do the repainting **a little bit each frame** (2 ms per frame on phones, 4 ms on PC) instead of all at once. The town changes over a second or two, with no freeze. It does the parts near you first. If your look changes again while it is still busy, it drops the old job and starts the new one, so you always end up with the newest look.

**It is OFF by default.** With it off, the game behaves exactly like before. Nothing has been tested in Studio yet (this was written in the cloud with no Studio).

## How to turn it on
In `roblox/src/ReplicatedStorage/Shared/Config.lua`, find `Config.SmoothRestyle` and set:

```lua
Enabled = true,
```

Other knobs in the same block: `BudgetMs` (PC, 4), `PhoneBudgetMs` (phones, 2), `MapSyncPerFrame` (400), `NearFirstRadius` (250 studs, 0 = off), `MapSyncPavementOnly` (true), `LowGraphicsChunk` (true), `ProbeWaitMax` (30 s).

## What changed (file:line)
All paths are under `roblox/src/`.
- `ReplicatedStorage/Shared/Config.lua:546`: the new `Config.SmoothRestyle` block (just above `Config.DataStoreName`).
- `StarterPlayer/StarterPlayerScripts/Client/RestyleQueue.lua` (new file): shared helpers. `begin()` gives each restyle a new number (an older job sees it is out of date and stops), `ticker()` gives a `step()` that waits a frame once the frame's time budget is used up, and `isBusy()` says whether the newest job is still running.
- `Client/Style.lua`:
  - `:382` `applyDecor` can take a `step`: it builds the new decor in a hidden folder a few signs per frame, then swaps it in all at once (the old decor stays until then).
  - `:505-570` `restyleJob`: one job per look change, in this order: Styled parts (near the camera first, then the rest), building tops, decor, TownMood (small, done in one go), AutoTexture, then MapSync. `stylePending` makes sure a quick brain-tier change that cuts in still finishes the big stages the style change left undone.
  - `:573` `Style.isBusy()`.
  - `:590` `Style.apply`: when the flag is on, lighting, outlines, cash-grab bits and signs switch at once (they are cheap), and everything else goes through `restyleJob`. The `else` branch is the old code, unchanged.
- `Client/BuildingShapes.lua:154` `applySmooth`: builds the new roof tops a few buildings per frame in a hidden folder, then swaps them in together with the gable (pitched roof) change, so you never see bare buildings in between. A newer look throws the half-built folder away. `:196` `apply` takes an optional `step`, and without it runs the old code.
- `Client/AutoTexture.lua:172` `sweepSmooth`: walks the world itself, one object's children at a time, instead of one huge `workspace:GetDescendants()` call, and stays inside the time budget. `:191` `apply` takes an optional `step`. The "new part added" watcher is now connected before the sweep starts (this makes no difference on the old path).
- `Client/MapSync.lua`:
  - `:61` remembers every part named `Pavement`.
  - `:107` `applySmooth`: the time-budgeted pass (at most `MapSyncPerFrame` parts per frame, plus the time budget). If it is interrupted, it clears `current` so the next call always runs again, even for the same look.
  - **Pavement-only shortcut (checked by reading `apply`):** in the storybook, textured, realistic and future looks, every non-Pavement part gets the same result (`neutral(its own colour)`, its own material, its own mesh texture). Only parts named `Pavement` use the look's sidewalk colour and material. So once one full pass in one of those four looks has finished, switching between two of them only repaints the Pavement parts. Toon and lowpoly always do a full pass.
- `Client/LowGraphics.lua`:
  - `:73` `set(true)` (with the flag on) connects its "new part" watcher first, then walks the world in small chunks per frame. It stops if Low detail is switched off meanwhile.
  - `:146` the automatic Low detail FPS test now waits until the restyle job is idle (at most `ProbeWaitMax` seconds, plus 1 s to settle), so it no longer mistakes the startup restyle for a slow phone.

## Studio test checklist (on the PC)
Set `Enabled = true` first, with Rojo running.
1. **Join at each look.** Use the admin `setpath` / `setcells` commands, then rejoin, so you join once in each look: regular (70e9), toon (Lose, below 86e9), lowpoly (below 45e9), textured / realistic / future (Gain with a high IQ). Each time, wait 3 s and check that the whole town matches the look.
2. **Cross the thresholds while playing** (`Request:InvokeServer("admin", {cmd = "setcells", target = userId, arg = N})`): 110e9, then 86e9, 45e9, the dog at 1e9, then back to 70e9. After each one, wait 3 s and check the walls, roofs, building tops, decor by signs, map props, skyline and pavement.
3. **Rapid back-and-forth.** Fire setcells 45e9, 110e9, 45e9, 70e9 within one second (a quick loop in `execute_luau` with `task.wait(0.2)`). The end result must equal the 70e9 look: no toon roof tops left over, no washed-out props, no doubled decor (`workspace.LocalDecor` should exist once at most, and there should be at most one `BuildingShapes` folder under the camera).
4. **Pavement shortcut.** On the Gain path, go textured → realistic → future: the pavement colour must change each time, and other props must look the same as after a fresh join in that look.
5. **Low detail toggle** in Settings (🥔), on and off twice quickly: decor and building tops vanish and come back, lamps and particles go off and come back, and nothing stays hidden after switching off.
6. **Phone emulator** (iPhone 17 Pro, see CLAUDE.md): repeat steps 2 and 5. With a touch device, check that auto Low detail does not switch on just from the startup restyle.
7. **No half-styled parts.** After each change, look around the whole map (fly-cam or teleport to each district) for buildings or props still in the old look.
8. **Frame time before and after.** Open the MicroProfiler (Ctrl+F6) or the F9 console, cross a threshold with the flag off and then on, and compare the frame spike. Expected: off is one long frame of roughly 500–1500 ms; on is many frames of about 2–4 ms of restyle work each. Note how long the whole restyle takes with the flag on (it should finish in a few seconds).
9. Output must show no red errors. Then set the flag the way you want to ship it.

## Known risks
- Not run in Studio yet.
- For a second or two after a change, the town is a mix of the old and new look while the job works (the parts near you change first). Building tops and decor swap all at once.
- While Low detail turns on, the restyle job and the Low detail scan each use their own budget, so that frame can use up to twice the budget.
- If streamed-in parts (StreamingEnabled) arrive during a job, they are styled by the existing "added" hooks, not by the job.
