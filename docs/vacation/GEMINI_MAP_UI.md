# Gemini review: map and UI (Dec 13, 2026)

How this was made: the game's context plus 12 map screenshots (docs/screens/batch3/real_*, map_inside_*, batch4/invlab_*, meteor_town) and 12 UI screenshots (batch4 Brain Road, Daily Spin, milestone, Inventions Lab cards, the newspaper party) were sent to Gemini (gemini-3.5-flash), asking for concrete fixes. Its answers are below, unedited.

**Notes from the checks chat (where we don't follow Gemini):**
- Gemini suggests body text at 12 px and small labels at 10 px. The game's rule is **at least 14 pt on phones** (CLAUDE.md), so we keep 14 as the minimum and use Gemini's other sizes.
- Gemini's "under 1,200 parts within 128 studs, StreamingEnabled ON" matches the streaming work already on this branch (`docs/vacation/STREAMING_PLAN.md`). The streaming radius stays at 512 for now; 128 would make far buildings pop in.
- Gemini's guess that the phone sits on top of the thumbstick is from one screenshot. The fix we build keeps the phone clear of both the jump button and the thumbstick.

---

## (a) Map

Here is a senior game design review tailored for your Luau codebase, optimized for low-end mobile devices (844x390 landscape).

---

# Priority Ranked Map & World Improvements

---

## 1. Interior Rooms (`map_inside_*`) — High Impact

### What Is Wrong
* **Cavernous scale:** Rooms are ~60x60 studs with 20+ stud ceilings, making standard Roblox avatars look tiny.
* **Empty floor space:** Furniture is clamped into a narrow line in the center; 80% of the floor and walls are bare concrete/brick.
* **Depressing lighting/ceiling:** Dark brown/red ceiling texture contrasts harshly with bright, washed-out floor tile.

### Concrete Fixes
* **Target Room Dimensions:** 
  * Small shop / office: **24 x 24 studs**, **12-14 stud ceiling height**.
  * Medium hall / Job Center: **36 x 36 studs**, **14 stud ceiling height**.
* **Furniture & Layout Density:** Target **1 prop cluster per ~20 sq studs**.
  * **Walls:** Add wall trims (0.5x36x1 studs at floor level), 2 posters/whiteboards per wall (0.2x4x6 studs), and wall radiators/vending machines (2x4x6 studs).
  * **Reception / Counters:** Place an L-shaped reception desk (**8x3x3.5 studs**) within 8 studs of the entrance door.
  * **Seating Clusters:** Create waiting areas: 1 rug (12x8x0.1 studs), 2 sofas (6x3x3 studs), 1 coffee table (4x2x1.5 studs) with a magazine stack.
  * **Dividers:** Split open floor space using low office partitions (**1x8x4.5 studs**).

---

## 2. Street Views & Main Plazas (`real_*_street`, `meteor_town`) — High Impact

### What Is Wrong
* **Vast blank concrete:** Sidewalks and plazas are wide grey planes with zero detail framing player camera angles.
* **Low mobile visibility:** Buildings sit far apart; on an 844x390 screen, half the view is empty gray floor or plain skyboxes.
* **Inconsistent side visual identity:** Dumb/Lose side lacks clear visual framing beyond bright roof color swaps.

### Concrete Fixes
* **Road & Sidewalk Sizing:**
  * Two-lane road width: **24 studs max**.
  * Sidewalk width: **10-12 studs max**.
* **Street Prop Layout (Procedural Spacing):**
  * **Street Lamps:** Size **2x2x14 studs**. Space every **40 studs** along sidewalk curbs.
  * **Trees / Planters:** Size **4x4x8 studs** (Planter: **4x4x2 studs**, Bush/Tree mesh: **4x4x6 studs**). Space every **30 studs**, alternating with lamps.
  * **Benches:** Size **6x2.5x3 studs**. Place every **60 studs**, rotated parallel to building walls.
  * **Trash Cans & Newsstands:** Size **2x2x3.5 studs**. Place near building doors and crosswalk corners.
* **Plaza Focal Points (`meteor_town`):**
  * Plazas larger than 40x40 studs **must** have a central focal structure: a fountain/statue (**12x12x8 studs**) or central kiosk (**10x10x10 studs**).
  * Perimeter: Edge plazas with 4x2 stud flowerbeds and outdoor seating tables (**4x4x3 studs** with umbrella).

---

## 3. Inventions Lab (`invlab_*`) — Medium Impact

### What Is Wrong
* **Unreadable signage:** Black background TextLabels on dark pedestals are completely illegible (`invlab_hover.png`).
* **Void floor & darkness:** Dark ambient settings bleed into a flat white grey floor with no visual depth or structural laboratory framing.

### Concrete Fixes
* **Signage & Label Colors:**
  * Set `TextLabel.TextColor3` = `Color3.fromRGB(255, 255, 255)` (White) or `Color3.fromRGB(0, 235, 255)` (Neon Cyan).
  * Set `TextLabel.BackgroundColor3` = `Color3.fromRGB(15, 20, 30)` (Dark Slate).
  * Enable `TextStrokeTransparency = 0` with `TextStrokeColor3 = Color3.fromRGB(0, 0, 0)`.
* **Lab Lighting Setup (Roblox `Lighting` & Light Objects):**
  * **Global Lighting:** `Lighting.Ambient = Color3.fromRGB(45, 50, 65)`, `Lighting.OutdoorAmbient = Color3.fromRGB(30, 35, 50)`.
  * **Ceiling Strip Lights (`SurfaceLight` attached to down-facing ceiling panels):**
    * `Color = Color3.fromRGB(180, 220, 255)`
    * `Brightness = 1.2`
    * `Range = 40`
    * `Angle = 90`
  * **Pedestal Spotlight (`PointLight` inside each invention stand):**
    * `Color = Color3.fromRGB(0, 220, 255)` (Or tier specific color)
    * `Brightness = 2.5`
    * `Range = 14`
* **Architectural Trim:**
  * Add neon floor guide strips (**0.2x1x100 studs**, Material = `Neon`, Color = `Cyan`, Transparency = `0.3`) leading between exhibit stands.

---

## 4. Mobile Performance Budget & Ambient Life Systems — Medium Impact

To keep weak phones (iPhone 8 / low-end Androids) running smoothly at 60 FPS while keeping the town alive:

### Hard Performance Budgets (Client View Target)
* **Max Active Part Count:** Keep total rendered instance count under **1,200 parts** within the client streaming radius (`Workspace.StreamingEnabled` ON, `TargetRadius = 128 studs`, `MinRadius = 64 studs`).
* **Max Active Moving Scripted Entities:** **Maximum 6 moving unanchored/tweened objects** alive simultaneously in the town.
* **Shadows:** Disable `CastShadow` on all small props (benches, lights, trash cans, interior chairs).

### Low-Cost Ambient Life Implementations

1. **Ambient Pedestrian NPCs (Max 4 in world):**
   * Use simple low-poly R6 rigs anchored on the server.
   * Move them purely on the **Client** using CFrame tweening along hidden waypoint nodes (`Node1` to `Node2` along sidewalks).
   * Cost: 0 physics overhead, <1% CPU.

2. **Ambient City Traffic (Max 2 low-poly cars):**
   * Single-part low-poly car mesh (or 3-part grouped car).
   * Script client-side CFrame movement along road splines. Despawn when out of player view range.

3. **Ambient Birds / Sky Details:**
   * Place a single invisible Part in sky with a `ParticleEmitter` emitting 2D silhouette bird textures floating across the screen.
   * Cost: 1 Draw Call, 0 Part budget.

4. **Audio Atmosphere (Huge perceived life, 0 FPS drop):**
   * Attach 3D `Sound` instances with `RollOffMaxDistance = 60` to key areas:
     * **Town Center:** Soft city breeze + distant muffled traffic chatter sound loop.
     * **Parks/Trees:** Gentle bird chirp loop.
     * **Inventions Lab:** Low sci-fi hum + soft computer beep loop (`Volume = 0.25`).
---

## (b) UI

Here is a senior Roblox UI design audit and technical specification tailored for a developer targeting mobile screens (844x390 landscape).

---

### 1. Screenshot UI Audit (What is Wrong)

*   **`road_gain.png` & `road_lose.png` (Phone Open HUD):**
    *   **Control Blocking:** The Phone frame sits on the right side and completely covers the mobile Jump Button and thumbstick touch region.
    *   **Screen Clutter:** HUD cards on the left take up ~40% of screen width while the Phone takes ~45%, cluttering 85% of the screen and obscuring 3D world navigation.
    *   **Text & Element Overlap:** Inside the top-left HUD card, the "GO" button overlaps the progress bar text. Inside the Phone, the close button ("X") overlaps the status bar notch.
    *   **Visual Style:** Heavy dark stroke outlines without real light direction look flat and unpolished.
*   **`spin_open.png` & `spin_wardrobe.png` (Daily Spin Modal):**
    *   **Misaligned Geometry:** Wheel graphic is cut off at the bottom.
    *   **Redundant UI:** Top HUD and side Phone buttons remain visible while full modals are open, creating visual noise.
*   **`milestone_unlocked.png` (Unlocks):**
    *   **Poor Contrast:** Floating text ("UNLOCKED...") has no background scrim frame, making text unreadable against light 3D buildings.
*   **`invlab_card.png` & `invlab_build_game.png` (Pop-ups & Minigames):**
    *   **Flat Aesthetics:** Buttons ("BUILD IT") use single flat colors with no bottom lip bevel or light reflection, lacking tactile feedback.
    *   **Inconsistent Theme:** White modal background conflicts with brain-level color branding.
*   **`end_smart_party.png` (Newspaper Pop-up):**
    *   **Critical Readability Failure:** Rotated stacked images spawn dead-center over the gameplay area, completely obscuring text and controls.

---

### 2. Exact Layout & Dimensional Specs (844x390 Viewport)

#### Mobile Touch Reserved Zones (Never overlap interactive UI here)
*   **Movement Joystick (Bottom-Left):** Keep free from `X: 0 to 230px`, `Y: 160 to 390px`.
*   **Jump & Action Controls (Bottom-Right):** Keep free from `X: 664 to 844px`, `Y: 210 to 390px`.

#### Main Layout Frames
*   **Top-Left Currency & Goal HUD:** 
    *   Size: `220px` width × `76px` height (`Scale: UDim2.new(0, 220, 0, 76)`).
    *   Position: `UDim2.new(0, 12, 0, 10)`.
*   **Top-Center Objective Bar:** 
    *   Size: `340px` width × `32px` height (`UDim2.new(0, 340, 0, 32)`).
    *   Position: `UDim2.new(0.5, -170, 0, 8)` (AnchorPoint `0.5, 0`).
*   **Center Modal / Pop-ups (Phone, Spin, Minigames, Cards):**
    *   Size: `500px` width × `320px` height (`UDim2.new(0, 500, 0, 320)`).
    *   Position: `UDim2.new(0.5, 0, 0.5, 0)` (AnchorPoint `0.5, 0.5`).
    *   *Rule:* Auto-hide main gameplay HUDs (`HUD.Visible = false`) whenever a Center Modal opens.

#### Typography Specs
*   **Title / Main Headers:** Font size `20px` (Bold / Heavy).
*   **Subheaders / Card Titles:** Font size `15px` (SemiBold).
*   **Body Text:** Font size `12px` (Medium), `TextWrapped = true`.
*   **Button Text:** Font size `14px` (Bold).
*   **Small Labels / Counters:** Font size `10px` (Bold).

#### Micro-Sizing & Spacing
*   **Minimum Touch Target Size:** `44px × 44px` (Roblox mobile standard).
*   **Primary CTA Button:** Width `140px`, Height `42px`.
*   **Secondary Action Button:** Width `110px`, Height `36px`.
*   **Button Spacing / Grid Gap:** `8px`.
*   **Card Container Padding:** `10px` (Top/Bottom/Left/Right).
*   **UICorner Radius:** Standard cards = `12px`; Buttons = `10px`; Icons/Badges = `6px`.

---

### 3. Precise 3D Tactical UI Recipes

#### A. 3D Tactile Button Recipe
Achieve a tactile 3D pop effect using a stacked Luau frame hierarchy rather than simple flat strokes.

```
[Frame] ButtonContainer (BackgroundTransparency = 1, Size = (0, 140, 0, 44))
 ├── [ImageLabel] DropShadow (Position = (0, 0, 0, 4), ImageTransparency = 0.6)
 ├── [Frame] DarkLip (Size = (1, 0, 1, 0), Position = (0, 0, 0, 4), Color = PrimaryDark)
 │    └── [UICorner] (CornerRadius = 0, 10)
 └── [TextButton] TopFace (Size = (1, 0, 1, 0), Position = (0, 0, 0, 0), Color = PrimaryBase)
      ├── [UICorner] (CornerRadius = 0, 10)
      ├── [UIStroke] (Thickness = 2, Color = OuterDark, ApplyStrokeMode = Border)
      ├── [UIGradient] (Rotation = 90, Color = LightToBaseGradient)
      └── [Frame] Highlight (Size = (1, -4, 0.4, 0), Position = (0, 2, 0, 2))
           ├── [UICorner] (CornerRadius = 0, 8)
           └── [UIGradient] (Rotation = 90, Transparency = (0: 0.5, 1: 1))
```

*   **Exact Properties (Green "GO / BUILD IT" Example):**
    *   `DarkLip.BackgroundColor3` = `RGB(25, 120, 50)`
    *   `TopFace.BackgroundColor3` = `RGB(55, 200, 85)`
    *   `TopFace UIGradient` = Top: `RGB(90, 230, 120)`, Bottom: `RGB(45, 175, 75)`
    *   `UIStroke.Color` = `RGB(15, 70, 30)`, `Thickness` = `2`
    *   `Highlight.BackgroundColor3` = `RGB(255, 255, 255)`
*   **Interactive States (Luau Animation Logic):**
    *   **Pressed State (MouseButton1Down):**
        *   `TopFace.Position` moves down from `UDim2.new(0, 0, 0, 0)` to `UDim2.new(0, 0, 0, 3)`.
        *   `Highlight.Visible` = `false`.
    *   **Released State (MouseButton1Up):**
        *   `TopFace.Position` resets to `UDim2.new(0, 0, 0, 0)`.
        *   `Highlight.Visible` = `true`.
    *   **Hover State (Desktop):**
        *   Tween `TopFace` color lightness +10%.
    *   **Disabled State:**
        *   `TopFace.BackgroundColor3` = `RGB(140, 140, 140)`.
        *   `DarkLip.BackgroundColor3` = `RGB(90, 90, 90)`.
        *   `TopFace.Position` = `UDim2.new(0, 0, 0, 4)` (flat against lip).

#### B. 3D Card & Modal Panel Recipe

```
[Frame] PanelBase (Size = (0, 500, 0, 320), BackgroundTransparency = 1)
 ├── [ImageLabel] DropShadow (Size = (1, 24, 1, 24), Position = (0, -12, 0, -12), SliceCenter)
 ├── [Frame] PanelLip (Size = (1, 0, 1, 0), Position = (0, 0, 0, 6), Color = DarkBevelColor)
 │    └── [UICorner] (CornerRadius = 0, 14)
 └── [Frame] PanelFace (Size = (1, 0, 1, 0), Position = (0, 0, 0, 0), Color = ThemeBackground)
      ├── [UICorner] (CornerRadius = 0, 14)
      ├── [UIStroke] (Thickness = 3, Color = PanelBorderColor, ApplyStrokeMode = Border)
      ├── [UIGradient] (Rotation = 45, Color = SubtleThemeGradient)
      └── [Frame] InnerContentContainer (Padding = 10px)
```

*   **Exact Properties (Smart Theme Example):**
    *   `PanelFace.BackgroundColor3` = `RGB(240, 245, 255)`
    *   `PanelLip.BackgroundColor3` = `RGB(170, 185, 215)`
    *   `UIStroke.Color` = `RGB(100, 120, 160)`, `Thickness` = `3`
    *   `DropShadow.ImageTransparency` = `0.5`, `Color` = `RGB(0, 0, 0)`

---

### 4. Ranked Fix List (Prioritized by Impact)

1.  **Fix Critical Mobile Overlaps (High Impact):**
    *   Center all phone panels and modals into `UDim2.new(0.5, 0, 0.5, 0)` with a max footprint of `500x320 px`. Clear the bottom-left and bottom-right touch zones entirely.
2.  **Implement Modal HUD-Hiding System (High Impact):**
    *   Connect modal states to HUD code: when any modal (Phone, Daily Spin, Inventions Lab) opens, set main screen HUD `Visible = false` to stop cluttering 80% of the screen.
3.  **Implement 3D Tactile Button & Panel Hierarchy (Medium-High Impact):**
    *   Replace flat frames and simple dark outlines across all buttons and cards with the dual-layer `TopFace` + `DarkLip` offset recipe to give the game a professional visual depth.
4.  **Fix Text Clipping & Layout Scalers (Medium Impact):**
    *   Apply `TextWrapped = true` to all description text labels.
    *   Rebalance HUD sizes (`220x76 px`) so progress bars and "GO" buttons do not overlap inside frames.
5.  **Redesign Unlocks and Newspaper Pop-ups (Medium Impact):**
    *   Add a dark background blur/scrim (`BackgroundTransparency = 0.4`, `BackgroundColor3 = Black`) behind unlock messages and flattened horizontal newspaper pop-ups for instant readability.