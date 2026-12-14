# Design #11: Moments made for sharing (Brain Cards, clips, ending statues)

Written Dec 14, 2026 for version 1.9.8. This is a design only: no code was changed. The Roblox API names were checked on the web the same day (sources at the end).

## 1. Bottom line
After a big moment, a **Brain Card** slides in: your avatar, half genius and half brainrot, with funny preset stats. You can save it, or share it through Roblox, with one tap. Nothing pops up by force, and sharing never pays anything.
At an ending, the whole server gets a shout, and a **gold statue of you** stands by the Brain Tower for 10 minutes. It is never saved, so a data deletion has nothing to clean up.

## 2. What the player sees (phone, landscape)

**The big moments** (the only times a card appears): a promotion, becoming an animal for the **first** time, either ending (smart "UTOPIA LAUNCH!" or dumb "MAXIMUM CHAOS PARTY!"), and the Prestige switch.

**Gain player (promotion).**
1. The PROMOTED! cutscene plays as it does today (`Cutscenes3.promoted`).
2. When it ends, a small **"📸 Brain Card ready"** pill shows under the 📱 button for 8 seconds. That is the same "moment" slot that design #3 uses for its invite pill. The card comes first, and the invite pill can show after it, never both at once.
3. If the player taps the pill, the card opens. It's 16:9, so it looks right as a screenshot. The left half shows the avatar in a cool glass-city light with a graduation cap. The right half shows the same avatar in toon colours with a propeller hat. The stats under it are preset, for example: "86B → 112B cells · Shift Lead · IQ 131 · Brain status: SUSPICIOUSLY SMART".
4. There are three big buttons (48 px or more): **💾 Save**, **📤 Share** and **✖**. Save opens Roblox's own "save to gallery" box. Share opens Roblox's share sheet. Share is hidden when Roblox says this player can't share.
5. If the player ignores the pill, it fades away and nothing is lost. The last card stays in the 📸 Camera app under "My Brain Cards".

**Lose player (ending).**
1. The POOF and the MAXIMUM CHAOS PARTY play as they do today.
2. Every other player in the server gets one toast: "🦆 Sam reached MAXIMUM CHAOS! Gold statue at the Brain Tower for 10 min (Brainville News)".
3. A shiny gold statue of the player's avatar rises by the Brain Tower. Its plaque is in the Lose look: "MAXIMUM CHAOS · Sam · today".
4. The card pill shows next. The card says "86B → 0 cells · Rock (retired) · Prestige 1 · Thoughts left: none 🦆". It uses the toon style, but `LoseFX` **never** scrambles the buttons or the stats (same rule as prices and confirm buttons).

**Animal (dog, fly, worm).** The first time a player becomes each animal, the transform cutscene and the existing server shout play (`BrainService.lua:457-482`). Then the pill shows as a big wordless **📸** icon, the same as the `AnimalUI` buttons. The card shows the animal body itself, because the clone includes the welded `AnimalForms` parts. The stats are mostly numbers and emoji: "86B → 250 cells · 🪱 · ⭐ Dig". The buttons are 💾 📤 ✖ with no words. Animals get no statue unless they reach an ending.

**Brand-new player.** There are no cards while the tutorial is running. The very first card adds one line: "Brain Cards are just for fun. Save or share only if you want to."

**Video (optional).** In Settings there is a new toggle, "🎬 Record my big moments", which is **off** by default. When it's on, the game records the ending party and the PROMOTED! cutscene (at most 30 seconds). When the recording ends, Roblox asks whether to save it to the gallery. The recording is never started without this setting being on.

## 3. Config and Content

```lua
-- Design #11: Brain Cards, ending shout and temporary gold statues (MomentService.lua, Client/BrainCard.lua)
Config.Moments = {
	Cards = true, -- master switch (admin liveconfig can turn it off)
	PillSeconds = 8, -- the "Brain Card ready" pill under the 📱 button
	MaxPillsPerSession = 4, -- after this, cards still go to the Camera app, but no pill
	CardKinds = { promoted = true, firstForm = true, smart = true, chaos = true, prestige = true },
	TicketSeconds = 120, -- a card can only be opened within 2 min of the server's moment
	KeepCards = 5, -- cards kept in "My Brain Cards" (newest first, stats only, no pictures)
	-- ending shout + statue (this server only, never saved)
	ShoutEndings = true,
	ShoutGap = 20, -- at least 20 s between ending shouts in one server
	StatueSeconds = 600, -- the gold statue stays 10 min
	MaxStatues = 3, -- the oldest goes first
	StatueSpot = Vector3.new(0, 0, 18), -- beside the Brain Tower (fountain at 0,0,0; WorldService.lua:1192)
	-- capture
	VideoSecondsMax = 30, -- Roblox stops video at 30 s anyway
	VideoDefault = false, -- "Record my big moments" starts OFF
	ShareRewards = 0, -- never change: sharing or saving gives nothing
}
```

```lua
Content.Moments = {
	Pill = "📸 Brain Card ready",
	FirstTime = "Brain Cards are just for fun. Save or share only if you want to.",
	Save = "💾 Save", Share = "📤 Share", Close = "✖",
	Cells = "%s → %s cells",
	Status = { -- picked by brain level, preset only
		genius = "Brain status: SUSPICIOUSLY SMART",
		smart = "Brain status: thinking very loudly",
		normal = "Brain status: 100% average",
		dumb = "Brain status: buffering…",
		animal = "Thoughts: 🦴 only",
		none = "Thoughts left: none 🦆",
	},
	Shout = { smart = "🚀 %s launched UTOPIA! Gold statue at the Brain Tower for 10 min", chaos = "🦆 %s reached MAXIMUM CHAOS! Gold statue at the Brain Tower for 10 min" },
	ShoutBy = "Brainville News",
	Plaque = { smart = "UTOPIA LAUNCH · %s", chaos = "MAXIMUM CHAOS · %s" },
	MyCards = "🗂 My Brain Cards",
	RecordSetting = "🎬 Record my big moments (asks before saving)",
	NoShare = "📸 Saved pictures stay on your device.",
}
```

## 4. Files that change

**Existing**
- `Client/PhotoMode.lua:135-142`: This is the **only** place the code uses `CaptureService` today (three calls in one `snap()`, not five). Change `CaptureScreenshot` to `TakeScreenshotCaptureAsync(cb, { UICaptureMode = Enum.UICaptureMode.All })` and check `Enum.ScreenshotCaptureResult.Success`. Roblox started deprecating `CaptureScreenshot` on Jan 26, 2026. Keep the `NoCapture` tip (`Content.lua:2842`) for when the call fails. Move the capture into a small shared helper, `Client/Capture.lua`, so PhotoMode and BrainCard use the same code.
- `Services/GainService.lua:769-781` `promote()` and `AdminService.lua:795`: call `MomentService.card(player, "promoted", {title = title})`.
- `Services/BrainService.lua:457-482`: call `MomentService.card(player, "firstForm", {stage = stage.key})` when `isNew`. The existing form shout (`Config.FunFixes2.ShoutNewForms`) is kept as it is, with no second shout.
- `Services/EndgameService.lua:22-42` `reward()`: after `endingParty`, call `MomentService.ending(player, kind)` to add the shout, the statue and the card. `prestige_switch` (`:44-55`) calls `MomentService.card(player, "prestige")`.
- `ClientMain.client.lua:210-219`: the `endingParty` handler already waits for cutscenes to end. Show the card pill only after `Cutscenes3.party` has finished. Add a `Remote.on("brainCard", BrainCard.offer)`.
- `Client/Cutscenes3.lua`: `party()` and `promoted()` call `Capture.startClip()` / `Capture.stopClip()` only when the setting is on. Add `"card_*"` cases to the existing test hook (`:311-321`).
- `Client/PhoneOS.lua`: the 📸 Camera app gets a "My Brain Cards" list that rebuilds cards from saved stats.
- `Hud.lua`: one moment slot under `phoneSlot`, shared with design #3's invite pill, showing one pill at a time.
- `Client/AnimalUI.lua`: the wordless 📸 pill for animals.
- Settings screen: the "Record my big moments" toggle.
- `Config.lua`, `Content.lua`: the blocks above. Add an entry to `Content.Updates` and bump `Config.Version`.

**New**
- `Services/MomentService.lua`: `card()` builds the stats from the save and sends `brainCard` with a one-use ticket. `ending()` sends the shout (throttled) and builds the statue. Statues reuse the same steps as `ProjectService.addStatue` (`ProjectService.lua:316-360`: `GetHumanoidDescriptionFromUserId` and `FriendService.makeModel`), but with `Material = Foil`, a gold colour, and a plaque from `Content.Moments.Plaque`.
- `Client/BrainCard.lua`: the card. It's a `ViewportFrame` with a `WorldModel`. The local character is cloned (`Archivable = true`) and the clone is shown twice, in two half-width frames with `ClipsDescendants`. The left half uses cool `Ambient` / `LightColor` and a cap part. The right half uses bright toon colours and a propeller hat. The stats are drawn under it. There's a Low detail version: one viewport, with no hats.
- `Client/Capture.lua`: `snap(onDone)`, `save(capture)`, `share(capture)`, `canShare()`, `startClip()` and `stopClip()`, all wrapped in `pcall`.

## 5. Save fields (nil-safe)
- `data.moments = { cards = {} , pills = 0 }`. The default is `nil`, which means an empty list. `cards` keeps the last 5 entries of `{kind, cellsFrom, cellsTo, label, t}`: numbers and preset keys only, with no pictures and no other players' names.
- `settings.recordMoments`. The default is `nil`, which counts as `false`.
- **Statues are not saved at all.** They exist only in the server's memory and disappear after 10 minutes, or straight away when the player leaves the server. This is the main privacy choice. Design #6 (finding 9) found that the permanent inventor statue (`BrainWorldFirsts_v1`, `ProjectService.lua:393-399`) keeps names after a deletion. This feature adds **no** new permanent store, so `wipedata` (`AdminService.lua:1047`) needs no change for it.

## 6. Server checks
- Only the server sends `brainCard`, from the real moment hooks. The stats come from the saved data, never from the client, so nobody can make a fake "I reached the ending" card.
- Each card has a ticket that is valid for `TicketSeconds`. Opening an old card from the Camera app rebuilds it from the saved list.
- Saving, sharing and recording are **client-only** and never reported to the server. There's no remote for "I shared", so there's nothing to reward and nothing to cheat. `ShareRewards = 0` stays as a written reminder.
- Shouts: at most one every `ShoutGap` seconds per server. Statues: at most `MaxStatues`. A player gets one statue at a time, and a new one replaces their old one.
- `Net` already rate-limits remotes, and the card needs no new client→server call.

## 7. Kid-safety and Roblox policy
- **No forced sharing.** The card is a pill you can ignore. Roblox's own boxes ask before saving or sharing. Video recording is off by default. Videos never record voice, and Roblox removes names and UI from them ([Video Captures beta](https://devforum.roblox.com/t/beta-video-captures-api-bring-your-gameplay-moments-to-life/3823116)).
- **Sharing gate.** `PromptShareCapture` throws an error if the device or the player's privacy settings block sharing. Roblox says to check `PolicyService:GetPolicyInfoForPlayerAsync(player).IsContentSharingAllowed` first ([Captures APIs](https://devforum.roblox.com/t/captures-apis-are-now-available/2838188), [Content Sharing APIs](https://devforum.roblox.com/t/beta-content-sharing-apis-use-upload-api-and-recommendations-api-to-drive-discovery-and-engagement/4065417)). When it's false, the 📤 button is hidden, not greyed out, and the card shows `NoShare`. The game never reads or guesses the player's age: Roblox's policy flag does that.
- **Moments is 13+.** The Roblox Moments clip feed is "available to users 13 or older" ([Moments](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813)). We **don't** use the Upload or Recommendations APIs, and we don't show a clip feed inside the game. That keeps us clear of the reward-driven feeds rule (Aug 2026), and we don't need "Media Sharing" or "Continuous Load and Autoplay" on the questionnaire. If the Upload API is ever added, answer those questions honestly first.
- **No rewards for sharing, saving or recording**, not even a badge. Roblox has no clear published rule on this (we searched), so we take the safe side. It also matches design #3: a join through a shared picture's `launchData` never counts as a Brain Buddy referral.
- **Preset text only.** The stats, plaques and shouts all come from `Content.Moments`. The only name shown is the Roblox display name, the same as on the leaderboards today.
- **No jump scares.** The statue rises slowly, and with Reduced Motion it just appears. There's no flash on the card.
- **No romance.** Card lines are about brains only.
- **Honest money.** Nothing on the card can be bought, and there's no R$ anywhere on it.
- **No paid random items:** nothing on the card is random.

## 8. Build order
1. **The capture helper.** Move PhotoMode to `TakeScreenshotCaptureAsync` through `Capture.lua`. *Studio:* open the 📸 Camera app and snap, on the phone emulator (iPhone 17 Pro) and on PC. Studio may not support capture, so check that the `NoCapture` tip shows with no red errors.
2. **The Brain Card, client only.** Build `BrainCard.lua` and add `card_promoted` / `card_chaos` / `card_dog` to the `CutsceneTestHook`. *Studio:* check both halves of the avatar, the Low detail version, and the Lose look with `fxIntensity` at max (the buttons must not scramble). Use `setpath Lose`, then `setcells 250` (worm) and `setcells 1000000000` (dog). Afterwards, put the cells back to 70000000000.
3. **Server hooks and pills.** Build `MomentService.card` plus the moment slot. *Studio:* run `promote` (Gain) and `becomeanimal` for the first form. Check that each pill shows only after its cutscene, and that the 5th pill doesn't show.
4. **The ending shout and statue.** Add a new admin `brainmoment smart|chaos` that runs `MomentService.ending` with no coins. *Studio:* use 2 players (Test → 2 Players). Check that the shout reaches only the other player, the statue stands by the tower, it's gone 10 minutes later (set `StatueSeconds = 30` for the test), and it's gone at once when the player leaves.
5. **Video and sharing.** Add the Settings toggle, then `startClip` / `stopClip` and the `canShare` gate. *Studio:* check that nothing records while the toggle is off. Sharing and video need a published test place on a real phone, because Studio can't open the share sheet.

## 9. Risks and open questions
1. Video capture was a beta rolling out to some users, and `PromptShareCapture` didn't take video at launch. Plan for both to fail quietly, and for "Save" to be the only video button.
2. `GetHumanoidDescriptionFromUserId` can be slow, so the statue may appear a few seconds late. Is a plain gold silhouette while it loads OK?
3. A screenshot of the card includes the display name. Should the card show it, or "Brainville citizen #123"? The suggestion is the display name, because it's what's on screen anyway, but the owner should decide.
4. Two endings at the same moment: the second shout waits up to 20 seconds. Is that fine?
5. Does Roblox Kids (5-8) turn off `IsContentSharingAllowed` for everyone? If so, those players only see Save. Check it on a test account.

**Sources:** [CaptureService reference](https://create.roblox.com/docs/reference/engine/classes/CaptureService), [TakeScreenshotCaptureAsync](https://create.roblox.com/docs/reference/engine/classes/CaptureService/TakeScreenshotCaptureAsync), [StartVideoCaptureAsync](https://create.roblox.com/docs/reference/engine/classes/CaptureService/StartVideoCaptureAsync), [Captures APIs announcement + Jan 2026 update](https://devforum.roblox.com/t/captures-apis-are-now-available/2838188), [Video Captures beta (Jul 2025)](https://devforum.roblox.com/t/beta-video-captures-api-bring-your-gameplay-moments-to-life/3823116), [Roblox Moments, 13+ (Sep 2025)](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813), [Content Sharing APIs (Nov 2025)](https://devforum.roblox.com/t/beta-content-sharing-apis-use-upload-api-and-recommendations-api-to-drive-discovery-and-engagement/4065417), [Reward-driven feeds rule](https://devforum.roblox.com/t/roblox-kids-and-select-new-restrictions-on-reward-driven-media-feeds/4829188).
