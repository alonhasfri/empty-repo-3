-- CosmeticService (batch 4): the free Daily Spin and the wardrobe, plus the Brain Meteor Shower town event.
--   Daily Spin: one FREE spin per day (UTC). Only silly cosmetics (hats, trails), never anything that changes
--   brain cells, coins earned or stats. The odds are shown on the wheel (Config.Cosmetics.Odds). A duplicate
--   turns into the coins shown on the wheel. Nothing here costs Robux.
--   Wardrobe: wear one hat and one trail; others see them. Animals keep them in the wardrobe (no hats on paws).
--   Meteor Shower: every hour at Config.Meteors.Minute for Config.Meteors.Minutes minutes. Meteors land around
--   town: Gain players scan them (brain up + coins), Lose players bounce on them (speed burst, brain down a
--   little + coins), animals sniff them (coins). One meteor per player every few seconds.
-- Save fields (nil-safe): cosmetics = { owned = {}, hat, trail }, spinDay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Brain = require(ReplicatedStorage.Shared.Brain)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)
local WorldService = require(script.Parent.WorldService)

local CosmeticService = {}
local CC = Config.Cosmetics
local TC = Content.Cosmetics

local function today(): number
	return math.floor(os.time() / 86400)
end

local function cos(data)
	data.cosmetics = data.cosmetics or {}
	data.cosmetics.owned = data.cosmetics.owned or {}
	return data.cosmetics
end

local function itemByKey(key: string?)
	for _, it in ipairs(CC.Items) do
		if it.key == key then
			return it
		end
	end
	return nil
end

local function isAnimal(data): boolean
	local st = Brain.stage(data.cells or 0, BrainService.secretAnimals)
	return st.key ~= "human" and st.key ~= "barelyhuman"
end

---------------------------------------------------------------------
-- wearing: hats are welded to the head, trails hang off the root
---------------------------------------------------------------------
local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

local function hatPart(parent, head: BasePart, cf: CFrame, size: Vector3, color: Color3, props)
	local p = Instance.new(props and props.ClassName or "Part")
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.Size, p.Color = size, color
	p.Material = (props and props.Material) or Enum.Material.SmoothPlastic
	if props and props.Shape then
		p.Shape = props.Shape
	end
	p.CFrame = head.CFrame * cf
	p.Parent = parent
	weld(head, p)
	return p
end

local HATS = {}
function HATS.party(f, head)
	local cone = hatPart(f, head, CFrame.new(0, 1.3, 0), Vector3.new(1, 1.4, 1), Color3.fromRGB(255, 90, 160), { ClassName = "Part" })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://1033714" -- Roblox's own cone mesh
	mesh.Scale = Vector3.new(0.6, 1.4, 0.6)
	mesh.Parent = cone
	hatPart(f, head, CFrame.new(0, 2.05, 0), Vector3.new(0.35, 0.35, 0.35), Color3.fromRGB(255, 230, 60), { Shape = Enum.PartType.Ball })
end
function HATS.cone(f, head)
	local c = hatPart(f, head, CFrame.new(0, 1.4, 0), Vector3.new(1, 1.6, 1), Color3.fromRGB(255, 130, 30))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://1033714"
	mesh.Scale = Vector3.new(0.8, 1.6, 0.8)
	mesh.Parent = c
	hatPart(f, head, CFrame.new(0, 0.75, 0), Vector3.new(1.6, 0.15, 1.6), Color3.fromRGB(255, 130, 30))
end
function HATS.chef(f, head)
	hatPart(f, head, CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.9, 1.25, 1.25), Color3.new(1, 1, 1), { Shape = Enum.PartType.Cylinder })
	hatPart(f, head, CFrame.new(0, 1.7, 0), Vector3.new(1.6, 1, 1.6), Color3.new(1, 1, 1), { Shape = Enum.PartType.Ball })
end
function HATS.propeller(f, head)
	hatPart(f, head, CFrame.new(0, 0.75, 0), Vector3.new(1.3, 0.6, 1.3), Color3.fromRGB(60, 130, 255), { Shape = Enum.PartType.Ball })
	local blade = hatPart(f, head, CFrame.new(0, 1.2, 0), Vector3.new(2.2, 0.08, 0.3), Color3.fromRGB(255, 220, 40))
	blade.Name = "Spin"
end
function HATS.wizard(f, head)
	local c = hatPart(f, head, CFrame.new(0, 1.6, 0), Vector3.new(1, 2, 1), Color3.fromRGB(90, 50, 170))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://1033714"
	mesh.Scale = Vector3.new(0.9, 2.2, 0.9)
	mesh.Parent = c
	hatPart(f, head, CFrame.new(0, 0.75, 0), Vector3.new(2, 0.12, 2), Color3.fromRGB(90, 50, 170), { Shape = Enum.PartType.Cylinder })
	hatPart(f, head, CFrame.new(0.3, 1.8, -0.45), Vector3.new(0.35, 0.35, 0.1), Color3.fromRGB(255, 230, 60), { Material = Enum.Material.Neon })
end
function HATS.crown(f, head)
	hatPart(f, head, CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.55, 1.3, 1.3), Color3.fromRGB(255, 200, 50), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
	for i = 0, 4 do
		local a = math.rad(i * 72)
		hatPart(f, head, CFrame.new(math.cos(a) * 0.5, 1.3, math.sin(a) * 0.5), Vector3.new(0.22, 0.35, 0.22), Color3.fromRGB(255, 200, 50), { Material = Enum.Material.Metal })
	end
	hatPart(f, head, CFrame.new(0, 0.95, -0.65), Vector3.new(0.25, 0.25, 0.1), Color3.fromRGB(230, 40, 60), { Material = Enum.Material.Neon })
end

-- batch 4: the ending trophies (never from the spin)
function HATS.trophy_smart(f, head)
	hatPart(f, head, CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.3, 0.9, 0.9), Color3.fromRGB(255, 200, 50), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
	hatPart(f, head, CFrame.new(0, 1.3, 0), Vector3.new(0.3, 0.7, 0.3), Color3.fromRGB(255, 200, 50), { Material = Enum.Material.Metal })
	hatPart(f, head, CFrame.new(0, 1.95, 0), Vector3.new(1.1, 0.9, 1.1), Color3.fromRGB(255, 150, 190), { Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic })
	hatPart(f, head, CFrame.new(0, 1.95, 0), Vector3.new(1.25, 1.0, 1.25), Color3.fromRGB(255, 230, 120), { Shape = Enum.PartType.Ball, Material = Enum.Material.ForceField })
end
function HATS.trophy_chaos(f, head)
	hatPart(f, head, CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.45, 1.3, 1.3), Color3.fromRGB(255, 90, 200), { Shape = Enum.PartType.Cylinder })
	hatPart(f, head, CFrame.new(0, 1.45, 0), Vector3.new(0.9, 0.8, 0.9), Color3.fromRGB(255, 220, 40), { Shape = Enum.PartType.Ball })
	hatPart(f, head, CFrame.new(0, 1.55, -0.5), Vector3.new(0.4, 0.2, 0.4), Color3.fromRGB(255, 140, 30))
	hatPart(f, head, CFrame.new(0, 2.05, -0.1), Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(255, 220, 40), { Shape = Enum.PartType.Ball })
end

-- vacation feature #3: Brain Buddy caps (never from the spin)
function HATS.buddy_cap(f, head)
	hatPart(f, head, CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.5, 1.25, 1.25), Color3.fromRGB(80, 160, 255), { Shape = Enum.PartType.Cylinder })
	hatPart(f, head, CFrame.new(0, 0.55, -0.75), Vector3.new(1.1, 0.12, 0.6), Color3.fromRGB(255, 110, 200))
	hatPart(f, head, CFrame.new(0, 1.05, 0), Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(255, 255, 255), { Shape = Enum.PartType.Ball })
end
function HATS.buddy_gold(f, head)
	hatPart(f, head, CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.5, 1.25, 1.25), Color3.fromRGB(255, 200, 50), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
	hatPart(f, head, CFrame.new(0, 0.55, -0.75), Vector3.new(1.1, 0.12, 0.6), Color3.fromRGB(255, 200, 50), { Material = Enum.Material.Metal })
	hatPart(f, head, CFrame.new(0, 1.05, 0), Vector3.new(0.35, 0.35, 0.35), Color3.fromRGB(255, 240, 160), { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon })
end

-- vacation feature #4: weekly Brain Storm prize hats (never from the spin)
function HATS.storm_cloud(f, head)
	for _, off in ipairs({ Vector3.new(0, 1.1, 0), Vector3.new(0.45, 1.0, 0.1), Vector3.new(-0.45, 1.0, -0.1), Vector3.new(0.1, 1.05, 0.45) }) do
		hatPart(f, head, CFrame.new(off), Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(235, 240, 250), { Shape = Enum.PartType.Ball })
	end
	hatPart(f, head, CFrame.new(0.15, 0.55, -0.2) * CFrame.Angles(0, 0, math.rad(20)), Vector3.new(0.12, 0.4, 0.12), Color3.fromRGB(255, 230, 80), { Material = Enum.Material.Neon })
end
function HATS.storm_umbrella(f, head)
	hatPart(f, head, CFrame.new(0, 1.0, 0), Vector3.new(0.12, 1.1, 0.12), Color3.fromRGB(60, 60, 70))
	hatPart(f, head, CFrame.new(0, 1.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.25, 2.4, 2.4), Color3.fromRGB(90, 140, 255), { Shape = Enum.PartType.Cylinder })
end

local function wear(player: Player)
	local char = player.Character
	local data = DataService.get(player)
	if not char or not data then
		return
	end
	local old = char:FindFirstChild("BrainCosmetics")
	if old then
		old:Destroy()
	end
	local c = cos(data)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = char:FindFirstChild("Head") :: BasePart?
	local f = Instance.new("Folder")
	f.Name = "BrainCosmetics"
	f.Parent = char
	if isAnimal(data) then
		-- vacation feature #3: an animal wearing a Buddy cap shows a small 🤝 badge instead (no hats on paws)
		if (c.hat == "buddy_cap" or c.hat == "buddy_gold") and head then
			local bb = Instance.new("BillboardGui")
			bb.Name = "BuddyBadge"
			bb.Size = UDim2.fromScale(2, 2)
			bb.StudsOffset = Vector3.new(0, 1.6, 0)
			bb.MaxDistance = 60
			bb.Adornee = head
			bb.Parent = f
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.TextScaled = true
			t.Text = Content.Buddy.AnimalBadge
			t.Parent = bb
		end
		return -- no hats on paws (the wardrobe keeps them)
	end
	local hat = itemByKey(c.hat)
	if hat and hat.kind == "hat" and head and HATS[hat.key] then
		pcall(HATS[hat.key], f, head)
	end
	local trail = itemByKey(c.trail)
	if trail and trail.kind == "trail" and root then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.8, 0.4), Vector3.new(0, -0.9, 0.4)
		a0.Parent, a1.Parent = root, root
		a0.Name, a1.Name = "CosA0", "CosA1"
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = ColorSequence.new(trail.c1, trail.c2)
		t.Transparency = NumberSequence.new(trail.ghost and 0.6 or 0.15, 1)
		t.LightEmission = trail.glow and 0.7 or 0.2
		t.Lifetime = 0.6
		t.Parent = f
		-- clean the attachments up with the folder
		f.Destroying:Connect(function()
			a0:Destroy()
			a1:Destroy()
		end)
	end
end
CosmeticService.wear = wear

---------------------------------------------------------------------
-- the Daily Spin
---------------------------------------------------------------------
local function rollTier(): string
	local r = math.random() * 100
	local acc = 0
	for _, tier in ipairs({ "legendary", "rare", "common" }) do
		acc += CC.Odds[tier]
		if r < acc then
			return tier
		end
	end
	return "common"
end

Net.on("spin_state", function(player)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	local c = cos(data)
	local secs = (today() + 1) * 86400 - os.time()
	return {
		ok = true,
		canSpin = (data.spinDay or -1) < today(),
		nextIn = secs,
		owned = c.owned,
		hat = c.hat,
		trail = c.trail,
		animal = isAnimal(data),
	}
end)

local lastSpin = {}
Net.on("spin_go", function(player)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	if (data.spinDay or -1) >= today() then
		return { ok = false, msg = TC.ComeBack }
	end
	if lastSpin[player] and os.clock() - lastSpin[player] < 2 then
		return { ok = false }
	end
	lastSpin[player] = os.clock()
	data.spinDay = today()
	local tier = rollTier()
	local pool = {}
	for _, it in ipairs(CC.Items) do
		if it.tier == tier then
			table.insert(pool, it)
		end
	end
	local it = pool[math.random(1, #pool)]
	local c = cos(data)
	local dup = c.owned[it.key] == true
	local coins = 0
	if dup then
		coins = CC.DuplicateCoins[tier]
		data.coins = (data.coins or 0) + coins
	else
		c.owned[it.key] = true
	end
	BrainService.push(player)
	return { ok = true, key = it.key, tier = tier, duplicate = dup, coins = coins }
end)

Net.on("cosmetic_wear", function(player, d)
	local data = DataService.get(player)
	local it = itemByKey(typeof(d) == "table" and tostring(d.key) or nil)
	if not data then
		return { ok = false }
	end
	local c = cos(data)
	if d.key == "none_hat" then
		c.hat = nil
	elseif d.key == "none_trail" then
		c.trail = nil
	elseif it and c.owned[it.key] then
		if it.kind == "hat" then
			c.hat = (c.hat == it.key) and nil or it.key
		else
			c.trail = (c.trail == it.key) and nil or it.key
		end
	else
		return { ok = false }
	end
	wear(player)
	return { ok = true, hat = c.hat, trail = c.trail }
end)

---------------------------------------------------------------------
-- the Brain Meteor Shower
---------------------------------------------------------------------
local CM = Config.Meteors
local meteorFolder = Instance.new("Folder")
meteorFolder.Name = "Meteors"
meteorFolder.Parent = workspace
local touched = {} -- [player] = os.clock()

local function showerState(): (boolean, number)
	local t = os.date("!*t")
	local min = t.min + t.sec / 60
	local start = CM.Minute
	if min >= start and min < start + CM.Minutes then
		return true, math.floor((start + CM.Minutes - min) * 60)
	end
	local untilStart = (min < start) and (start - min) or (60 - min + start)
	return false, math.floor(untilStart * 60)
end
CosmeticService.showerState = showerState

local function spawnMeteor()
	local places = WorldService.placeList()
	if #places == 0 then
		return
	end
	local p = places[math.random(1, #places)]
	local pos = Vector3.new(p.x + math.random(-25, 25), 1.6, p.z + math.random(-25, 25))
	local m = Instance.new("Part")
	m.Name = "Meteor"
	m.Shape = Enum.PartType.Ball
	m.Size = Vector3.new(4, 4, 4)
	m.Material = Enum.Material.Neon
	m.Color = Color3.fromRGB(255, 120 + math.random(0, 100), 60)
	m.Anchored, m.CanCollide = true, false
	m.Position = pos + Vector3.new(0, 140, 0)
	m.Parent = meteorFolder
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 6, 12
	fire.Parent = m
	-- fall in, then sit there glowing
	task.spawn(function()
		for i = 1, 20 do
			m.Position = pos + Vector3.new(0, 140 * (1 - i / 20), 0)
			task.wait(0.05)
		end
		fire.Enabled = false
		local sparkle = Instance.new("Sparkles")
		sparkle.Parent = m
	end)
	m.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if not player or not m.Parent then
			return
		end
		if touched[player] and os.clock() - touched[player] < CM.PlayerCooldown then
			return
		end
		local data = DataService.get(player)
		if not data or data.dead then -- vacation checks: a rock can't catch meteors
			return
		end
		touched[player] = os.clock()
		m:Destroy()
		data.coins = (data.coins or 0) + CM.Coins
		if isAnimal(data) then
			BrainService.toast(player, string.format(TC.MeteorAnimal, CM.Coins), "CartoonBoing")
		elseif data.path == "Lose" then
			BrainService.lose(player, CM.LosePoints, "meteor")
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				local was = hum.WalkSpeed
				hum.WalkSpeed = was + CM.BounceSpeed
				hum.Jump = true
				task.delay(CM.BounceSeconds, function()
					if hum.Parent and hum.WalkSpeed == was + CM.BounceSpeed then
						hum.WalkSpeed = was
					end
				end)
			end
			BrainService.toast(player, string.format(TC.MeteorLose, CM.Coins), "CartoonBoing")
		else
			BrainService.gain(player, CM.GainPoints, "meteor")
			BrainService.toast(player, string.format(TC.MeteorGain, CM.Coins), "BrainCellGained")
		end
		BrainService.push(player)
		if CosmeticService.onMeteor then
			task.spawn(CosmeticService.onMeteor, player)
		end
	end)
	task.delay(CM.MeteorLife, function()
		if m.Parent then
			m:Destroy()
		end
	end)
end

CosmeticService.stormBoost = nil -- vacation feature #4: set by BrainStormService -> (on, everyFactor, maxFactor)
CosmeticService.onMeteor = nil -- vacation feature #4: set by BrainStormService (counts storm meteors)
local function storm(): (boolean, number, number)
	if CosmeticService.stormBoost then
		local ok, on, ef, mf = pcall(CosmeticService.stormBoost)
		if ok and on then
			return true, ef or 1, mf or 1
		end
	end
	return false, 1, 1
end

local forced = 0 -- admin: a shower right now (until this os.time())
function CosmeticService.forceShower(seconds: number)
	forced = os.time() + seconds
end

function CosmeticService.start()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAppearanceLoaded:Connect(function()
			task.wait(0.5)
			wear(player)
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(wear, player)
	end
	-- the meteor shower clock
	task.spawn(function()
		local wasOn = false
		while true do
			local on, left = showerState()
			if not on and os.time() < forced then
				on, left = true, forced - os.time() -- a shower started by staff: its own clock
			end
			-- vacation feature #4: during the weekly Brain Storm meteors fall (twice as fast) even outside :30
			local stormOn, everyF, maxF = storm()
			local meteorsOn = on or stormOn
			if on ~= wasOn then
				wasOn = on
				Net.broadcast("meteorShower", { on = on, seconds = left })
			end
			if meteorsOn and #meteorFolder:GetChildren() < CM.MaxMeteors * maxF then
				spawnMeteor()
			end
			task.wait(meteorsOn and CM.Every * everyF or 5)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		touched[p] = nil
		lastSpin[p] = nil
	end)
end

Net.on("meteor_state", function()
	local on, left = showerState()
	if not on and os.time() < forced then
		on, left = true, forced - os.time()
	end
	return { ok = true, on = on, seconds = left }
end)

return CosmeticService
