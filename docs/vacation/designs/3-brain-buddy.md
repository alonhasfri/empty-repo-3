# Design #3: Bring a Brain Buddy

## 1. Bottom line
Add Roblox's own invite prompt (a phone app plus a short pop-up after big moments), and give both friends the same free **Brain Buddies Cap** once they have played 5 minutes together. Small, capped extras: coins for playing with real friends, and a **split-brain beam** between a smart player and a dumb player (or an animal) standing near each other.

Why: "intentional co-play days" is an "important" Roblox ranking signal, and the code has no `PromptGameInvite` today (checked with grep across `roblox/src`).

## 2. What the player sees (phone, landscape)

**Where the button goes.** The top-right row (`Hud.lua:663-735`) already holds Shop, Map, 🆘 and ⚙ (plus 🛠 for staff). A sixth round button would crowd a phone, so the invite does **not** get a permanent HUD button. Instead:
- A new phone app, **🤝 Buddies**, on the phone's home screen (added to `Config.UI.PhoneApps` and `PhoneFirst` right after `quests`).
- A **moment pill**: a small "🤝 Invite a friend" pill under the 📱 button (`phoneSlot`, `Hud.lua:391`). It shows for 8 seconds right after a big moment (a promotion, your first animal form, an ending, a split-brain beam). At most 2 times a session, and never during a minigame, a conversation or a cutscene.
- An "Invite a friend for the other side" button on the Vs Mode screen (`Stations.together`, `Stations.lua:1839`).

**Gain player.**
1. Opens the phone and taps 🤝 Buddies. The screen shows the cap, a "0/5 min together" bar and a big **INVITE A FRIEND** button. Under it, in small text: "Free. Both of you get the cap after 5 minutes together."
2. Taps INVITE. Roblox's own friend picker opens. The player picks a friend, or closes it. Nothing happens unless they tap.
3. The friend joins the same server. A toast says "🤝 Mia is here!", and a 5-minute ring fills on the Buddies app icon while they are both in the server and not AFK.
4. At 5 minutes, both get the Brain Buddies Cap with a small sparkle: "🤝 Brain Buddies! You both got the cap."
5. If the friend is on the Lose path, standing within 15 studs makes a **split-brain beam** between them: a cool blue half and a cartoon pink half. After 60 seconds near each other, both get a spark: the Gain player gets a little brain up.

**Lose player.** Same steps, but on the toy phone. Labels may be scrambled by `LoseFX`, but the INVITE button, "Free" and the reward text are **never** scrambled (rule from the Brain-scaled UI plan). The split-brain spark gives the Lose player a little brain **down**, because that is progress on their path.

**Animal (dog, fly, worm).** Animals have no phone, so `AnimalUI.lua` gets one more giant wordless button, 🤝➕, which opens the same Roblox prompt. `CosmeticService.wear` skips hats on animals (`CosmeticService.lua:150`), so instead animals show a small 🤝 badge floating over their head. The split-brain beam still works (an animal counts as the dumb side). The beam looks like a trail of paw prints, and the animal's spark is 20 coins, never cells, so a worm can't be pushed to 0 cells (the death ending).

**Brand-new player (the invited friend).** Joins from Roblox's notification. They do NOT get an extra card (the first 60 seconds must stay short, idea #2). They get one toast, "🤝 You joined Sam!", and a glowing smell trail to the friend, reusing the AnimalUI smell trail for 20 seconds. They still pick a door as normal. After 5 minutes together, both get the cap.

## 3. Config and Content

```lua
-- Design #3: Bring a Brain Buddy (Services/BuddyService.lua). Free cosmetics only, never Robux.
Config.Buddy = {
	InviteMessageId = "", -- asset id of the Notification made in Creator Dashboard (empty = Roblox's default text)
	PromptsPer10Min = 5, -- invite prompts a player can open per 10 minutes (spam cap, server counts)
	TogetherSeconds = 300, -- play this long in the same server to earn the Brain Buddies Cap
	ReferralCoins = 100, -- one-time, to the inviter, per friend who stays 5 min (shown in the app)
	MaxReferrals = 3, -- lifetime: only the first 3 friends pay coins (the cap is one-time anyway)
	LaunchWaitTries = 10, -- launch data can arrive late: check 10 times, 1 s apart
	FriendTick = 300, -- every 5 min with real Roblox friends in the server...
	FriendCoins = 10, -- ...+10 coins per friend
	MaxFriendsCounted = 3, -- at most 3 friends count (+30 per tick)
	FriendCoinsPerDay = 150, -- daily cap on friend coins
	DayNeedsSeconds = 300, -- a "buddy day" = 5 min with a real friend on that UTC day
	DayRewards = { [1] = "buddy_cap", [3] = "buddy_trail", [7] = "buddy_gold" }, -- buddy days -> cosmetic
	Split = {
		Radius = 15, -- studs
		Check = 2, -- server checks pairs every 2 s
		NeedSeconds = 60, -- near each other this long for one spark
		GainPoints = 1, -- BrainService.gain points for the Gain player
		LosePoints = 1, -- BrainService.lose points for a human Lose player
		AnimalCoins = 20, -- animals get coins, never cells
		PerDay = 3, -- sparks per player per day
		PairCooldown = 600, -- the same two players: one spark per 10 min
	},
	PillMaxPerSession = 2,
	PillSeconds = 8,
}
-- add to Config.Cosmetics.Items (tier "buddy" keeps them out of the Daily Spin pool, CosmeticService.lua:229):
-- { key = "buddy_cap", kind = "hat", tier = "buddy" },
-- { key = "buddy_trail", kind = "trail", tier = "buddy", c1 = Color3.fromRGB(80, 160, 255), c2 = Color3.fromRGB(255, 110, 200), glow = true },
-- { key = "buddy_gold", kind = "hat", tier = "buddy" },
```

Content (preset text only), new `Content.Buddy`:
```lua
Content.Buddy = {
	App = { icon = "🤝", name = "Buddies" },
	Invite = "🤝 INVITE A FRIEND",
	Free = "Free. You both get the Brain Buddies Cap after 5 minutes together.",
	PromptMessage = "Bring a Brain Buddy! Smart or silly, play together.",
	Joined = "🤝 %s is here!", YouJoined = "🤝 You joined %s!",
	Together = "Together: %d / 5 min",
	GotCap = "🤝 Brain Buddies! You both got the cap.",
	Days = "Buddy days: %d (3 = trail, 7 = gold cap)",
	FriendCoins = "🤝 Playing with friends: 💰 +%d",
	Split = "🧠⚡ Split brain! Smart + silly = spark!",
	TooMany = "Give it a minute before inviting again.",
	CantInvite = "Invites aren't available on this device.",
	Pill = "🤝 Invite a friend",
}
-- Content.Cosmetics.Names: buddy_cap = { "🧢", "Brain Buddies Cap" }, buddy_trail = { "🤝", "Buddy Trail" }, buddy_gold = { "🏅", "Best Buddies Cap" }
```
The notification asset (Creator Dashboard, Engagement > Notifications) must contain `{experienceName}`, e.g. "{displayName} wants a Brain Buddy in {experienceName}!".

## 4. Files that change

**New**
- `ServerScriptService/Services/BuddyService.lua`. Do **not** call it SocialService: that name is already our Vs Mode module (`Services/SocialService.lua`). It reads join data, tracks together-time, friends, buddy days and split pairs, and gives the rewards.
- `StarterPlayerScripts/Client/Buddy.lua`: the Buddies screen, the invite call (`game:GetService("SocialService")`), the moment pill, and the beam drawing (two attachments + a `Beam`, thinner in Low detail).

**Existing**
- `Main.server.lua`: `BuddyService.start()` in the start list (~line 423), and `BuddyService.onJoin(player)` after `BrainService.setup` in `onPlayerAdded` (line 312).
- `CosmeticService.lua`: `HATS.buddy_cap` and `HATS.buddy_gold`; in `wear()`, animals get the 🤝 badge instead of returning early with nothing; export a `CosmeticService.grant(player, key)` helper.
- `Config.lua`: `Config.Buddy`, 3 items in `Config.Cosmetics.Items`, "buddies" in `Config.UI.PhoneApps` / `PhoneFirst`, 3 admin commands in `Config.Commands`, version bump.
- `Content.lua`: `Content.Buddy`, cosmetic names, a What's new entry.
- `PhoneOS.lua`: `EXTRA.buddies` (like `EXTRA.spin`, line 71).
- `AnimalUI.lua`: the 🤝➕ button.
- `Hud.lua`: the moment pill under `phoneSlot`.
- `Stations.lua`: the Vs Mode invite button.
- `Effects.lua` / `Cutscenes3.lua`: call `Buddy.moment()` after PROMOTED, an animal transform or an ending.

## 5. Save fields (all made on demand, so old saves are fine)
`data.buddy` (default nil, built like `cos()` in `CosmeticService.lua:31`):
- `referredBy` = nil (a userId number; set once, so each new player counts only once)
- `referred` = {} (string userIds that paid the inviter coins, at most 3)
- `days` = 0, `lastDay` = nil (UTC day number), `daySecs` = 0
- `coinsDay` = nil, `coinsToday` = 0
- `splitDay` = nil, `splitToday` = 0

Cosmetics go into the existing `cosmetics.owned`. No new DataStore is needed: invites join the inviter's server, so both saves are loaded at the same time.

## 6. Server checks / anti-cheat
- The client only asks "may I open the prompt?" (`buddy_invite`). The server counts and refuses after `PromptsPer10Min`. Sending an invite gives **nothing**: rewards come only from playing together.
- Referral: the server reads `player:GetJoinData()`, `ReferredByPlayerId` first (Roblox fills it for all invite types), then `LaunchData` (JSON `{"b":1,"f":userId}`, under 200 characters, checked up to 10 times because it arrives late). It ignores self, unknown ids and players with `referredBy` already set.
- The reward needs both players in the same server for `TogetherSeconds`, with neither flagged `AFK` (`QoLService.lua:61`). This makes alt accounts slow and dull to farm.
- Inviter coins are capped at 3 friends for life. Friend coins are capped at 150 a day. Split sparks are capped at 3 a day, with a 10-minute cooldown per pair.
- "Real friend" = server-side `player:IsFriendsWith(id)` in `pcall`, cached per pair once per session. The client is never trusted.
- Split-beam distance is checked on the server with `WorldService.near` (`WorldService.lua:1044`). The beam only draws when the server sets a `SplitWith` attribute.

## 7. Kid-safety and Roblox policy
- **Invites:** player-initiated only (a tap). We never auto-prompt, and we check `CanSendGameInviteAsync` first and hide the button if it returns false. Roblox decides who can invite whom (under-13 and parental settings live there), so we add no ways around them.
- **Referral rewards:** follows the Friend Referral docs: one-time rewards, tracked per invitee, a cap per inviter, and the Referral Rewards banner text must match exactly ("Both get the Brain Buddies Cap; the inviter gets 100 coins, up to 3 friends").
- **No rewards for liking, favoriting, following or joining a group**, anywhere in this feature.
- **Preset text only:** no typing. Names shown are Roblox display names of people already in the server. Nothing needs chat (many kids have it off since Jan 2026).
- **No romance:** "Buddies" and 🤝 only, never hearts, the same as the friends meter rule (`PetFriendService.lua:4`).
- **Honest money:** everything is free and fixed, with no random rolls (paid random items rule, May 2026: not touched). The reward text is shown before inviting.
- **Reward-driven feeds rule (Aug 2026):** not touched. No reward is tied to watching a feed.
- **Notifications:** only Roblox's invite notification, sent by a player's tap. No experience notifications.
- **No jump scares:** the beam and sparkles are calm.

## 8. Build order (test each group in Studio, iPhone 17 Pro + PC)
1. **Invite button only.** Buddies app, AnimalUI button, `CanSendGameInviteAsync` + `PromptGameInvite`, server spam cap, join-data reader (logs only). Check: the app on the Gain cozy/real phone and the Lose toy phone (`setpath`), the dog button (`setcells 1000000000`). Studio cannot really send invites, so check that the "not available" toast shows and nothing errors. Real test: a published test place with 2 accounts.
2. **Cap and referral reward.** Cosmetics, `grant`, 5-minute timer, inviter coins. New admin commands `buddyfake` (pretend this player was referred by the target) and `buddyreset`. Test in Studio "Local Server, 2 players". Check the cap in the wardrobe, the 🤝 badge on a worm (`setcells 250`), and that the Daily Spin never gives buddy items.
3. **Friend coins and buddy days.** Admin `buddyfriend` (Studio-only fake friendship, because test players are not Roblox friends). Check the coin toast, the daily cap, and days 1/3/7 (`buddyfake` with a day argument).
4. **Split-brain beam.** Two local players: Gain + Lose, Gain + dog, Gain + fly. Check the beam in all 5 looks and in Low detail, the spark caps, and that the animal gets coins only.
5. **Moment pill, Vs Mode button, polish.** Trigger with `promote` and `setcells`. Check that it never shows in a minigame. What's new entry, version bump, staff `sweep`.

Restore the test account afterwards (`setcells 70000000000`, Gain).

## 9. Risks and open questions
1. Real invites and `ReferredByPlayerId` can't be tested in Studio. We need a published test place and two accounts (the owner must help).
2. The owner must create the Notification asset and the Referral Rewards banner in Creator Dashboard, and keep the banner text matching the code.
3. Busy servers: many beams could clutter cheap phones. Plan: one beam per player (the nearest partner), none in Low detail beyond a thin line.
4. Should the split spark also work between strangers (more co-play), or only friends (less alt farming)? This design says strangers too, with small daily caps.
5. Coins could be swapped for career XP on the Gain path. Owner's choice; both are small and capped.
