-- BrainService: brain cells, IQ, stages, meters, badges, narrator and character looks.

local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Brain = require(Shared.Brain)
local Badges = require(Shared.Badges)
local Content = require(Shared.Content)
local Narration = require(Shared.Narration)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local AnimalForms = require(script.Parent.AnimalForms)

local BrainService = {}

BrainService.secretAnimals = false
BrainService.hooks = {} -- onDeath(player), onPathReset(player)
BrainService.boost = { Gain = 1, Lose = 1 } -- election boosts (update 1.2)
BrainService.spaceInvented = function()
	return false
end -- set by SpaceService (update 1.4)
BrainService.isAstronaut = function(_player)
	return false
end -- set by SpaceService (update 1.4)

-- Endless Castle reward (update 1.4): 2x speed in YOUR path's direction for 30 minutes
local function castleMult(data): number
	return (data.castleBoostUntil or 0) > os.time() and 2 or 1
end
BrainService.extraSpeed = function()
	return 0
end -- set by ProjectService (superconductor invention)

local runtime = {} -- [player] = { hidingUntil, frozen, lastStage, lastTier, gateNotified, dirty }

local function rt(player)
	local r = runtime[player]
	if not r then
		r = { hidingUntil = 0, frozen = false, lastStage = nil, lastTier = nil, gateNotified = false, dirty = true }
		runtime[player] = r
	end
	return r
end

-- vacation feature #2: the free first-run Starter boost (Config.Onboarding; runtime only, never saved or sold)
local function starterMult(player, data, reason: string?): number
	local CO = Config.Onboarding
	if not CO or not CO.Enabled or not reason or not CO.StarterReasons[reason] then
		return 1
	end
	local r = runtime[player]
	if not r or not r.starterUntil or os.clock() >= r.starterUntil then
		return 1
	end
	return (CO.StarterMult and CO.StarterMult[data.path or ""]) or 1
end
-- seconds left on the Starter boost (0 = none)
function BrainService.starterLeft(player): number
	local r = runtime[player]
	return (r and r.starterUntil) and math.max(0, r.starterUntil - os.clock()) or 0
end
BrainService.onPush = nil -- vacation feature #5: ServerBrainService (player, "smart"|"dumb", reason)
BrainService.eventBoost = { Gain = 1, Lose = 1 } -- vacation feature #5: the winning side during its own town event
BrainService.hooks.onRewardExtra = nil -- vacation feature #2: OnboardingService (funnel: first reward)

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------
function BrainService.data(player)
	return DataService.get(player)
end

function BrainService.feature(name: string): boolean
	return Config.Features[name] ~= false
end

function BrainService.toast(player, text, sound)
	Net.send(player, "toast", { text = text, sound = sound })
end

function BrainService.narrate(player, event)
	local data = DataService.get(player)
	if not data then
		return
	end
	local mood = Brain.narratorMood(data.cells)
	Net.send(player, "narrator", { text = Narration.line(mood, event), mood = mood })
end

function BrainService.say(player, text)
	local data = DataService.get(player)
	local mood = data and Brain.narratorMood(data.cells) or "host"
	Net.send(player, "narrator", { text = text, mood = mood })
end

function BrainService.awardBadge(player, badgeKey: string)
	local data = DataService.get(player)
	local badge = Badges[badgeKey]
	if not data or not badge or data.badges[badgeKey] then
		return
	end
	data.badges[badgeKey] = true
	if badge.id and badge.id > 0 then
		task.spawn(function()
			pcall(function()
				BadgeService:AwardBadge(player.UserId, badge.id)
			end)
		end)
	end
	Net.send(player, "badge", { name = badge.name, desc = badge.desc })
end

---------------------------------------------------------------------
-- Gates
---------------------------------------------------------------------
function BrainService.nextGate(player)
	local data = DataService.get(player)
	if not data or data.path ~= "Gain" or not BrainService.feature("Gates") then
		return nil
	end
	for _, gate in ipairs(Config.Gates) do
		if not data.gatesPassed[gate.id] then
			return gate
		end
	end
	return nil
end

function BrainService.gateCap(player): number?
	local gate = BrainService.nextGate(player)
	if gate then
		return Brain.cellsForIQ(gate.iq)
	end
	return nil
end

function BrainService.resetGateNotice(player)
	rt(player).gateNotified = false
end

function BrainService.atGate(player): boolean
	local cap = BrainService.gateCap(player)
	local data = DataService.get(player)
	return cap ~= nil and data ~= nil and data.cells >= cap - 1
end

---------------------------------------------------------------------
-- Glasses
---------------------------------------------------------------------
function BrainService.currentGlasses(player)
	local data = DataService.get(player)
	if not data or data.path ~= "Gain" then
		return nil
	end
	local iq = Brain.iq(data.cells)
	local best = nil
	for _, g in ipairs(Content.Glasses) do
		if iq >= g.minIQ then
			best = g
		end
	end
	return best
end

---------------------------------------------------------------------
-- State sent to the client
---------------------------------------------------------------------
function BrainService.state(player)
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local r = rt(player)
	local cells = data.cells
	local stage = Brain.stage(cells, BrainService.secretAnimals)
	local mult, multLabel = Brain.gainMultiplier(cells)
	local gate = BrainService.nextGate(player)
	local glasses = BrainService.currentGlasses(player)
	local job, jobPlace = nil, nil
	for _, j in ipairs(Content.Jobs) do
		if j.id == data.job then
			job, jobPlace = j.name, j.place
		end
	end
	return {
		jobPlace = jobPlace, -- 1.7.2: the "What do I do now?" guide points at Work_<jobPlace>
		runStart = data.runStart, -- 1.7.3: the optional speedrun timer counts from here (server time)
		badges = data.badges, -- 1.7.3: the badge checklist in Settings
		life = BrainService.hooks.lifeInfo and BrainService.hooks.lifeInfo(data) or nil, -- 1.8: Life Pack age/stage
		career = BrainService.hooks.careerInfo and BrainService.hooks.careerInfo(data) or nil, -- 1.9: the progress path strip
		eventInvite = data.eventInvite, -- 1.9 big life events (nil for old saves)
		-- morning test fix: accepting clears eventInvite, so the 💌 app vanished mid-event
		inEvent = (BrainService.hooks.inEvent and BrainService.hooks.inEvent(player)) or nil,
		geniusOpen = (BrainService.hooks.geniusOpen and BrainService.hooks.geniusOpen(data)) or nil, -- 1.9 Genius Crossroads
		vsOpen = (BrainService.hooks.vsOpen and select(2, pcall(BrainService.hooks.vsOpen, player)) == true) or nil, -- batch 2 #10
		geniusIntro = (BrainService.hooks.geniusOpen and BrainService.hooks.geniusOpen(data) and not data.genius and not data.geniusIntroSeen) or nil, -- 1.9.4 the Genius cutscene, once
		genius = data.genius,
		eventsDone = (typeof(data.eventsDone) == "table" and #data.eventsDone > 0) and #data.eventsDone or nil,
		serverNow = os.time(),
		cells = cells,
		cellsText = Brain.shortNumber(cells),
		path = data.path,
		iq = Brain.iq(cells),
		iqText = Brain.iqText(cells, data.path),
		rarity = Brain.rarityText(cells, data.path),
		tier = Brain.artTier(cells),
		mood = Brain.narratorMood(cells),
		stage = stage.key,
		stageName = stage.name,
		stageEmoji = stage.emoji,
		mult = mult,
		multLabel = data.path == "Gain" and multLabel or "",
		embarrass = data.embarrass,
		meterBroken = data.path == "Lose" and cells < Config.Embarrassment.BreaksBelowCells,
		hiding = os.clock() < r.hidingUntil,
		stress = data.stress,
		frozen = r.frozen,
		coins = data.coins,
		job = job,
		glasses = glasses and glasses.name or nil,
		glassesDesc = glasses and glasses.desc or nil,
		gate = gate and gate.name or nil,
		atGate = BrainService.atGate(player),
		rank = player:GetAttribute("Rank") or 0,
		settings = data.settings,
		perks = data.perks,
		comeback = data.comeback,
		dead = data.dead == true,
		canSave = DataService.canSave(player),
		-- 1.4
		astronaut = BrainService.isAstronaut(player),
		spaceInvented = BrainService.spaceInvented(),
		retired = data.retired == true,
		smartestTitle = data.smartestTitle,
		castleMap = data.castleMap == true,
		prestige = data.prestige or 0, -- batch 4
		castleBoostLeft = math.max(0, (data.castleBoostUntil or 0) - os.time()),
		overflow = data.cells > Config.OverflowCells,
		tutNotes = data.settings and data.settings.tutNotes or 0,
	}
end

function BrainService.push(player)
	rt(player).dirty = true
end

local function flush(player)
	local st = BrainService.state(player)
	if st then
		Net.send(player, "state", st)
		player:SetAttribute("BrainCells", st.cells)
		player:SetAttribute("Path", st.path)
		player:SetAttribute("ArtTier", st.tier)
		player:SetAttribute("Stage", st.stage)
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			ls["Brain Cells"].Value = st.cellsText
			ls.Path.Value = st.path or "Lobby"
		end
	end
	rt(player).dirty = false
end

---------------------------------------------------------------------
-- Character looks: animal stage, scale, glasses, labels
---------------------------------------------------------------------
local function makeOverhead(player, char)
	local head = char:FindFirstChild("Head")
	if not head then
		return nil
	end
	local gui = head:FindFirstChild("Overhead")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "Overhead"
		gui.Size = UDim2.new(6, 0, 1.1, 0) -- studs, so it shrinks with distance (1.9.3: smaller, was 8 x 1.4)
		gui.PlayerToHideFrom = player -- 1.9.3: others see your tag, you don't (it covered the phone screen)
		gui.StudsOffset = Vector3.new(0, 2.4, 0)
		gui.AlwaysOnTop = false
		gui.MaxDistance = 35 -- 1.9.3 harsh review #7: a crowd of tags filled phone screens (was 80)
		gui.Parent = head
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextStrokeTransparency = 0.4
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = gui
	end
	return gui
end

local function weldTo(part, head, offset)
	part.CanCollide = false
	part.Massless = true
	part.Anchored = false
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = head.Parent
end

function BrainService.applyCharacter(player)
	local char = player.Character
	local data = DataService.get(player)
	if not char or not data then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	if not humanoid or not head then
		return
	end
	local stage = Brain.stage(data.cells, BrainService.secretAnimals)
	if data.cells > 0 and humanoid.Health > 0 then
		humanoid.WalkSpeed = (rt(player).frozen and Config.Stress.FrozenWalk) or (stage.walk + BrainService.extraSpeed()) -- 1.8.8: slow, never 0
	end

	-- scale (animals are smaller)
	local wantScale = stage.scale
	if char:GetAttribute("AppliedScale") ~= wantScale then
		char:SetAttribute("AppliedScale", wantScale)
		pcall(function()
			char:ScaleTo(wantScale)
		end)
	end

	-- Overflow zone (1.4): too much brain, your head gets HUGE
	local headScale = humanoid:FindFirstChild("HeadScale")
	if headScale and headScale:IsA("NumberValue") then
		local want = 1
		if data.path == "Gain" and data.cells > Config.OverflowCells then
			want = math.clamp(1 + math.log10(data.cells / Config.OverflowCells) * 2, 1, 3)
		end
		if math.abs(headScale.Value - want) > 0.05 then
			headScale.Value = want
		end
	end

	-- glasses (Gain path)
	local old = char:FindFirstChild("BrainGlasses")
	if old then
		old:Destroy()
	end
	local glasses = BrainService.currentGlasses(player)
	if glasses then
		-- 1.9.3 (user: "a bar above my eyes"): real glasses: two round lenses with rims and a bridge, sized and
		-- placed from the actual head (it grows with your brain), on the eye line, just in front of the face
		local hs = head.Size
		local model = Instance.new("Model")
		model.Name = "BrainGlasses"
		local eyeY = hs.Y * 0.05
		local front = -hs.Z / 2 - 0.04
		local r = math.min(hs.X * 0.2, hs.Y * 0.22)
		local function piece(size: Vector3, offset: CFrame, color: Color3, transparency: number, shape: Enum.PartType?)
			local p = Instance.new("Part")
			p.Size = size
			if shape then
				p.Shape = shape
			end
			p.Color = color
			p.Transparency = transparency
			p.Material = Enum.Material.SmoothPlastic
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			weldTo(p, head, offset)
			p.Parent = model
		end
		for _, side in ipairs({ -1, 1 }) do
			local x = side * hs.X * 0.22
			-- 1.9.3 audit: the rim is a RING of 12 small pieces (a solid disc covered the eyes), the lens is clear
			for k = 0, 11 do
				local ang = k / 12 * math.pi * 2
				local seg = 2 * math.pi * r / 12 + 0.02
				piece(Vector3.new(seg, 0.07, 0.06), CFrame.new(x + math.cos(ang) * r, eyeY + math.sin(ang) * r, front) * CFrame.Angles(0, 0, ang + math.pi / 2), glasses.color, 0)
			end
			piece(Vector3.new(0.03, r * 1.9, r * 1.9), CFrame.new(x, eyeY, front + 0.01) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(200, 230, 255), 0.8, Enum.PartType.Cylinder)
		end
		piece(Vector3.new(hs.X * 0.1, 0.05, 0.05), CFrame.new(0, eyeY + r * 0.3, front), glasses.color, 0)
		model.Parent = char
	end

	-- dunce cap (BUY BRAIN pass or the joke shop)
	local cap = char:FindFirstChild("DunceCap")
	if data.perks.DunceCap and not cap then
		local c = Instance.new("Part")
		c.Name = "DunceCap"
		c.Size = Vector3.new(0.8, 1.6, 0.8)
		c.Color = Color3.new(1, 1, 1)
		c.Material = Enum.Material.SmoothPlastic
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.Parent = c
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "D"
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.Parent = sg
		weldTo(c, head, CFrame.new(0, 1.2, 0))
	end

	-- Comeback "scars of stupidity": a bandage from all that wall-walking
	if data.comeback and not char:FindFirstChild("Bandage") then
		local b = Instance.new("Part")
		b.Name = "Bandage"
		b.Size = Vector3.new(0.9, 0.3, 0.2)
		b.Color = Color3.fromRGB(245, 220, 190)
		b.Material = Enum.Material.Fabric
		weldTo(b, head, CFrame.new(0.3, 0.45, -0.6) * CFrame.Angles(0, 0, math.rad(30)))
	elseif not data.comeback and char:FindFirstChild("Bandage") then
		char.Bandage:Destroy()
	end

	-- 1.6: physically become the animal (blocky body, avatar hidden) and move like one
	AnimalForms.apply(char, stage.key)
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = Config.Animals.Jump[stage.key] or Config.Animals.HumanJump

	-- punishment sign from court (update 1.2)
	local punished = player:GetAttribute("PunishSign")

	-- overhead label: rank tag, animal stage, VIP
	local gui = makeOverhead(player, char)
	if gui then
		local parts = {}
		local rank = player:GetAttribute("Rank") or 0
		if rank > 0 then
			table.insert(parts, "[" .. Config.RankNames[rank] .. "]")
		end
		if data.perks.VIPLibrary then
			table.insert(parts, "[VIP]")
		end
		if stage.key ~= "human" then
			table.insert(parts, stage.emoji .. " " .. stage.name)
		end
		if data.smartestTitle then
			table.insert(parts, "\n👑 World's Smartest " .. tostring(data.smartestTitle))
		elseif data.astronaut and data.path == "Gain" then
			table.insert(parts, "[🧑‍🚀 Astronaut]")
		end
		if punished then
			table.insert(parts, "\n📋 " .. tostring(punished))
		end
		gui.Text.Text = table.concat(parts, " ")
		gui.Text.TextColor3 = Config.RankColors[rank] or Color3.new(1, 1, 1)
	end
end

---------------------------------------------------------------------
-- After any brain cell change
---------------------------------------------------------------------
local function afterChange(player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local r = rt(player)
	local stage = Brain.stage(data.cells, BrainService.secretAnimals)
	local tier = Brain.artTier(data.cells)

	if r.lastStage and r.lastStage ~= stage.key then
		BrainService.narrate(player, "stage")
		local form = Content.Animals.Forms[stage.key]
		if form and stage.key ~= "dead" then -- (at 0 the death ending plays instead)
			-- 1.6: the transformation moment (with a tip about the new body)
			-- 1.9.1 fun fixes 2: the first time you become each animal it's a big NEW FORM moment, with coins,
			-- the animal book count, and a shout to the whole server
			data.formsSeen = data.formsSeen or {}
			local isNew = not data.formsSeen[stage.key]
			local seen, total, coins = 0, 0, 0
			if isNew then
				data.formsSeen[stage.key] = true
				coins = Config.FunFixes2.FormCoins
				data.coins = (data.coins or 0) + coins
				if Config.FunFixes2.ShoutNewForms then
					local text = string.format(Content.FunFixes2.Shout, player.DisplayName, stage.emoji, stage.name)
					for _, other in ipairs(game:GetService("Players"):GetPlayers()) do
						if other ~= player then
							Net.send(other, "announce", { text = text, by = Content.FunFixes2.ShoutBy })
						end
					end
				end
			end
			for _, s in ipairs(Brain.Stages) do
				if Content.Animals.Forms[s.key] and s.key ~= "dead" and (not s.secret or data.formsSeen[s.key]) then
					total += 1
					if data.formsSeen[s.key] then
						seen += 1
					end
				end
			end
			Net.send(player, "transform", { emoji = stage.emoji, name = stage.name, sub = form.sub, tip = form.tip, power = Config.Animals.Powers[stage.key], new = isNew, seen = seen, total = total, coins = coins })
		elseif stage.key ~= "human" and stage.key ~= "dead" then
			BrainService.toast(player, "You are now: " .. stage.emoji .. " " .. stage.name, "CartoonBoing")
		end
		if BrainService.hooks.onStageChange then
			task.spawn(BrainService.hooks.onStageChange, player)
		end
		if stage.key == "microbe" then
			BrainService.awardBadge(player, "WhereAmI")
		end
		BrainService.applyCharacter(player)
	end
	if r.lastTier and r.lastTier ~= tier then
		BrainService.applyCharacter(player)
	end
	-- Lose path: meter breaks when you're too dumb to care
	if data.path == "Lose" and data.cells < Config.Embarrassment.BreaksBelowCells and not data.meterBrokenShown then
		data.meterBrokenShown = true
		data.embarrass = 0
		BrainService.narrate(player, "meterBroken")
	end
	-- Comeback (update 1.1): friends apologize at milestones, then Complete Makeover
	if data.comeback and data.path == "Gain" then
		local iq = Brain.iq(data.cells)
		data.apologies = data.apologies or {}
		local APOLOGIES = {
			{ iq = 85, lines = { "wait… you can read now?", "ok that's actually kinda cool", "sorry we laughed 😅" } },
			{ iq = 100, lines = { "you're AVERAGE now?!", "we were wrong about you", "sorry for filming you 📸" } },
			{ iq = 115, lines = { "you're smarter than us 😳", "sorry, for real", "teach me?" } },
			{ iq = 130, lines = { "can u help with my homework?", "pls 🙏", "we're proud of you" } },
		}
		for _, a in ipairs(APOLOGIES) do
			if iq >= a.iq and not data.apologies[tostring(a.iq)] then
				data.apologies[tostring(a.iq)] = true
				Net.send(player, "friendVisit", { lines = a.lines, seconds = 12 })
			end
		end
		if iq >= Config.ComebackMakeoverIQ and not data.badges.CompleteMakeover then
			BrainService.awardBadge(player, "CompleteMakeover")
			Net.send(player, "makeover", { cells = Brain.formatNumber(data.cells), iq = math.floor(iq) })
			Net.broadcast("announce", { text = player.DisplayName .. " completed their COMPLETE MAKEOVER! 🧠✨ (0 → genius)", by = "Dr. Wrinkles", global = false })
		end
	end
	-- Update 1.4: Astronaut at 160, World's Smartest at 200, the Overflow zone
	if data.path == "Gain" and not data.dead then
		local iq = Brain.iq(data.cells)
		if iq >= Config.Space.AstronautIQ and not data.astroNotified and BrainService.hooks.onAstronautIQ then
			data.astroNotified = true
			task.spawn(BrainService.hooks.onAstronautIQ, player)
		end
		if iq >= Config.Space.SmartestIQ and not data.worldsSmartest and BrainService.hooks.onSmartest then
			data.worldsSmartest = true
			task.spawn(BrainService.hooks.onSmartest, player)
			-- 1.7.3: speedrun board (server-timed from the start of this run; the client can't send a time)
			local secs = math.max(1, os.time() - (data.runStart or os.time()))
			if not data.bestIQ200Seconds or secs < data.bestIQ200Seconds then
				data.bestIQ200Seconds = secs
			end
			if not data.adminTouched then -- admin-set brains never reach the boards
				require(script.Parent.BoardService).submitBest("Speedrun", player, secs)
			end
		end
		if data.cells >= 257e9 and not data.elephantJoke then
			data.elephantJoke = true
			BrainService.toast(player, "🐘 Congrats, you're as smart as an elephant. Wait…", "CartoonBoing")
		end
		if data.cells >= 1e12 and not data.badges.TooMuchBrain then
			BrainService.awardBadge(player, "TooMuchBrain")
			BrainService.toast(player, "🧠🧠🧠 1 TRILLION brain cells. +1 IQ. Worth it?", "BadgeSparkle")
		end
		if data.cells > Config.OverflowCells and not r.overflowHead then
			r.overflowHead = true
			BrainService.applyCharacter(player)
		end
	end
	if r.overflowHead and data.cells > Config.OverflowCells then
		local bucket = math.floor(math.log10(data.cells / Config.OverflowCells) * 10)
		if bucket ~= r.headBucket then
			r.headBucket = bucket
			BrainService.applyCharacter(player)
		end
	end
	r.lastStage = stage.key
	r.lastTier = tier
	BrainService.push(player)

	if data.path == "Lose" and data.cells <= 0 and not data.dead then
		data.cells = 0
		data.dead = true
		if BrainService.hooks.onDeath then
			task.spawn(BrainService.hooks.onDeath, player)
		end
	end
end

---------------------------------------------------------------------
-- Changing brain cells
---------------------------------------------------------------------
-- Gain points: the "good" direction for Gain players, the "bad" one for Lose players.
function BrainService.gain(player, points: number, reason: string?)
	local data = DataService.get(player)
	if not data or data.dead then
		return 0
	end
	if BrainService.onReward then -- 1.9.3: daily quests count rewards by reason
		task.spawn(BrainService.onReward, player, reason)
	end
	if BrainService.hooks.onRewardExtra then
		task.spawn(BrainService.hooks.onRewardExtra, player, reason)
	end
	local amount
	if data.path == "Gain" then
		local mult = Brain.gainMultiplier(data.cells)
		local glasses = BrainService.currentGlasses(player)
		local boost = glasses and glasses.boost or 1
		-- batch 2 #13 (honest money): the VIP Library Card no longer adds brain cells ("passes never buy brain cells")
		amount = math.max(1, data.cells * Config.Rates.GainRate) * mult * points * boost * BrainService.boost.Gain * castleMult(data) * starterMult(player, data, reason) * (BrainService.eventBoost.Gain or 1)
		-- 1.9.1 inventions: clean water and space travel make every brain gain bigger
		local IP = Config.InventionPerks
		amount *= (workspace:GetAttribute("Inv_water") and IP.WaterBrain or 1) * (workspace:GetAttribute("Inv_space") and IP.SpaceBrain or 1)
		local cap = BrainService.gateCap(player)
		if cap and data.cells + amount > cap then
			amount = math.max(0, cap - data.cells)
			if not rt(player).gateNotified then
				rt(player).gateNotified = true
				BrainService.toast(player, "🚧 A Skill Gate blocks your way! Go to the Skill Gate to continue.", "NotificationPing")
			end
		end
	else
		amount = math.max(1, data.cells * Config.Rates.LoseRate) * points
	end
	local before = data.cells
	data.cells += amount
	-- 1.9.3 audit: with no gates, cells could grow to infinity and break saving
	if data.cells ~= data.cells or data.cells > Config.MaxCells then
		data.cells = Config.MaxCells
	end
	if amount >= 1 and data.path == "Gain" and BrainService.onPush then -- vacation feature #5
		task.spawn(BrainService.onPush, player, "smart", reason)
	end
	if amount >= 1 then
		Net.send(player, "delta", { amount = amount, up = true, iq = data.path == "Gain" and (Brain.iq(data.cells) - Brain.iq(before)) or nil })
	end
	afterChange(player)
	return amount
end

-- Lose points: the goal on the Lose path.
function BrainService.lose(player, points: number, reason: string?)
	local data = DataService.get(player)
	if not data or data.dead then
		return 0
	end
	if BrainService.onReward then
		task.spawn(BrainService.onReward, player, reason)
	end
	if BrainService.hooks.onRewardExtra then
		task.spawn(BrainService.hooks.onRewardExtra, player, reason)
	end
	local amount
	if data.path == "Lose" then
		amount = math.max(data.cells * Config.Rates.LoseRate * points, Config.Rates.MinLoss * points) * BrainService.boost.Lose * castleMult(data) * starterMult(player, data, reason) * (BrainService.eventBoost.Lose or 1)
		-- vacation checks: optional faster Lose in the animal stages (Config.Balance.AnimalLose; live: {} = off)
		for _, step in ipairs(Config.Balance and Config.Balance.AnimalLose or {}) do
			if data.cells < step.below then
				amount *= step.mult
				break
			end
		end
	else
		amount = data.cells * 0.002 * points
	end
	amount = math.min(amount, data.cells)
	local before = data.cells
	data.cells -= amount
	if amount >= 1 and data.path == "Lose" and BrainService.onPush then -- vacation feature #5
		task.spawn(BrainService.onPush, player, "dumb", reason)
	end
	if amount >= 1 then
		Net.send(player, "delta", {
			amount = amount,
			up = false,
			pct = data.path == "Lose" and before > 0 and (amount / before * 100) or nil,
			iq = data.path == "Gain" and (Brain.iq(data.cells) - Brain.iq(before)) or nil,
		})
	end
	afterChange(player)
	return amount
end

function BrainService.setCells(player, value: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	data.cells = math.clamp(value == value and value or 0, 0, Config.MaxCells) -- 1.9.3: never NaN / infinite
	if data.cells > 0 then
		data.dead = false
	end
	rt(player).gateNotified = false
	afterChange(player)
	BrainService.applyCharacter(player)
end

-- Start or restart a path
function BrainService.startPath(player, path: string, comeback: boolean?)
	local data = DataService.get(player)
	if not data then
		return
	end
	-- vacation feature #2: a truly new player (never picked a door) gets the free Starter boost once
	local CO = Config.Onboarding
	local brandNew = CO and CO.Enabled and data.path == nil and data.starterDone == nil and not comeback
	data.path = path
	data.dead = false
	data.comeback = comeback == true
	data.meterBrokenShown = false
	data.embarrass = 0
	data.stress = 0
	data.runStart = os.time()
	data.gatesPassed = {}
	data.job = nil
	data.career = nil -- vacation checks: a new run starts at the bottom of the ladder (Genius jobs / Invention Lab are re-earned)
	data.astroNotified = nil
	data.worldsSmartest = nil
	data.smartestTitle = nil -- vacation checks: walking through the other door after the smart ending used to block every later smart ending
	data.retired = nil
	data.elephantJoke = nil
	data.astroTrained = nil
	if path == "Lose" then
		data.cells = Config.LoseStartCells
	elseif comeback then
		data.cells = Config.Balance and Config.Balance.ComebackStartCells or 1 -- vacation checks (live: 1)
	else
		data.cells = Config.GainStartCells
	end
	local r = rt(player)
	r.gateNotified = false
	r.frozen = false
	r.hidingUntil = 0
	r.lastStage = nil
	r.lastTier = nil
	r.overflowHead = nil
	r.headBucket = nil
	r.starterUntil = nil
	if brandNew then
		data.starterDone = true
		r.starterUntil = os.clock() + CO.StarterSeconds
		local mult = CO.StarterMult[path] or 1
		Net.send(player, "starter", { path = path, mult = mult, seconds = CO.StarterSeconds })
		BrainService.toast(player, string.format(Content.Hints.StarterStart[path] or "", tostring(mult), math.floor(CO.StarterSeconds / 60)), "LevelUp")
	end
	afterChange(player)
	BrainService.applyCharacter(player)
	if BrainService.hooks.onPathReset then
		BrainService.hooks.onPathReset(player)
	end
	if BrainService.hooks.onDoorPicked then -- vacation feature #2: OnboardingService (funnel + first Golden Brain)
		task.spawn(BrainService.hooks.onDoorPicked, player, path, brandNew == true)
	end
	-- 1.7.3: a big "wow" moment within the first minute of a new run (YouTuber panel: faster first hook)
	local runId = data.runStart
	local FW = Config.FirstWow
	if FW and not comeback then
		task.delay((CO and CO.Enabled and CO.FirstWowDelay) or FW.Delay, function() -- vacation feature #2: sooner
			local d = DataService.get(player)
			if not d or d.dead or d.runStart ~= runId or d.path ~= path then
				return -- left, died, or started another run meanwhile
			end
			if path == "Lose" then
				BrainService.lose(player, FW.LosePoints, "firstWow")
			else
				BrainService.gain(player, FW.GainPoints, "firstWow")
			end
			Net.send(player, "firstWow", { up = path == "Gain" })
			if BrainService.hooks.onFirstWow then
				task.spawn(BrainService.hooks.onFirstWow, player, brandNew)
			end
		end)
	end
end

---------------------------------------------------------------------
-- Meters
---------------------------------------------------------------------
function BrainService.embarrass(player, amount: number, moment: string?)
	local data = DataService.get(player)
	if not data or data.path ~= "Lose" or data.cells < Config.Embarrassment.BreaksBelowCells then
		return
	end
	data.embarrass = math.clamp(data.embarrass + amount, 0, Config.Embarrassment.Max)
	if moment then
		table.insert(data.embarrassingMoments, 1, moment)
		while #data.embarrassingMoments > 3 do
			table.remove(data.embarrassingMoments)
		end
	end
	BrainService.narrate(player, "embarrassed")
	local r = rt(player)
	if data.embarrass > Config.Embarrassment.HideAt and os.clock() >= r.hidingUntil then
		r.hidingUntil = os.clock() + Config.Embarrassment.HideSeconds
		BrainService.narrate(player, "hiding")
		Net.send(player, "hide", { seconds = Config.Embarrassment.HideSeconds })
	end
	BrainService.push(player)
end

function BrainService.stress(player, amount: number)
	local data = DataService.get(player)
	if not data or data.path ~= "Gain" then
		return
	end
	if amount > 0 and workspace:GetAttribute("Inv_cure") then
		amount *= Config.Inventions.CureStressScale -- 1.9.1: the cure makes stress build up slower
	elseif amount < 0 and workspace:GetAttribute("Inv_climate") then
		amount *= Config.InventionPerks.ClimateCalm -- 1.9.1: a fixed climate makes every break calmer
	end
	data.stress = math.clamp(data.stress + amount, 0, Config.Stress.Max)
	local r = rt(player)
	if data.stress >= Config.Stress.FreezeAt and not r.frozen and not workspace:GetAttribute("Inv_cure") then -- 1.9.1: no stress freezes with the cure
		r.frozen = true
		BrainService.narrate(player, "stressed")
		BrainService.toast(player, string.format(Content.StressFreeze.Frozen, Config.Stress.FreezeSeconds), "SadTrombone")
		BrainService.applyCharacter(player)
		-- 1.8.8 fix (user: "sometimes you get stuck and can't move"): the freeze used to last until a habit
		-- calmed you down, but you couldn't walk to one. Now it always ends by itself after a few seconds.
		local myFreeze = os.clock()
		r.frozenAt = myFreeze
		task.delay(Config.Stress.FreezeSeconds, function()
			local d2 = DataService.get(player)
			if player.Parent and d2 and r.frozen and r.frozenAt == myFreeze then
				d2.stress = math.min(d2.stress, Config.Stress.CalmTo)
				r.frozen = false
				BrainService.toast(player, Content.StressFreeze.Calm, "LibrarianChime")
				BrainService.applyCharacter(player)
				BrainService.push(player)
			end
		end)
	elseif r.frozen and data.stress <= 70 then
		r.frozen = false
		BrainService.toast(player, "😌 You feel calm again.", "LibrarianChime")
		BrainService.applyCharacter(player)
	end
	BrainService.push(player)
end

-- Returns a reason string if the player can't do activities right now.
function BrainService.blocked(player): string?
	local data = DataService.get(player)
	if not data then
		return "Loading…"
	end
	if data.dead then
		return "You're dead. (You won!)"
	end
	local r = rt(player)
	if os.clock() < r.hidingUntil then
		return "You're hiding behind a bush from embarrassment!"
	end
	if r.frozen then
		return "😵 You're too stressed for a few seconds. Breathe… or do a habit."
	end
	return nil
end

-- 1.5: frozen from stress? (the therapist still lets you in)
function BrainService.isFrozen(player): boolean
	return rt(player).frozen == true
end

---------------------------------------------------------------------
-- Player lifecycle
---------------------------------------------------------------------
function BrainService.setup(player, data)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cellsValue = Instance.new("StringValue")
	cellsValue.Name = "Brain Cells"
	cellsValue.Parent = ls
	local pathValue = Instance.new("StringValue")
	pathValue.Name = "Path"
	pathValue.Parent = ls
	ls.Parent = player

	rt(player)
	afterChange(player)
	flush(player)
end

function BrainService.cleanup(player)
	runtime[player] = nil
end

function BrainService.start()
	-- meter decay + pushing state to clients
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = DataService.get(player)
				local r = runtime[player]
				if data and r then
					if data.path == "Lose" and data.embarrass > 0 then
						local before = math.ceil(data.embarrass)
						data.embarrass = math.max(0, data.embarrass - Config.Embarrassment.DecayPerSecond * 0.5)
						if math.ceil(data.embarrass) ~= before then -- vacation checks: resend the state once per whole point, not every 0.5 s
							r.dirty = true
						end
					end
					if r.dirty then
						flush(player)
					end
				end
			end
		end
	end)
end

return BrainService
