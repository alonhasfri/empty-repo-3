-- InventionLab (batch 4, coordinator #10): the Inventions Lab. A hall far away from town (no one sees it from the
-- streets). In the Science Lab you pick an invention (Major Projects screen); if you're a Scientist you are taken
-- here, the camera reveals the hall, and every invention stands on its own pedestal as a 3D machine. Look at one
-- (hover on PC, tap on a phone) to see what it does and how to build it; BUILD plays that invention's OWN
-- minigame (every invention a different one). Winning invents it: the same world-changing effect, badges,
-- world firsts and Noble Prize as before (ProjectService.complete). A glowing portal takes you back to town.
-- Space projects stay in the Space Lab. Numbers: Config.InventionLab. Text: Content.InventionLab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Streaming = require(ReplicatedStorage.Shared.Streaming) -- vacation checks: load far areas before teleports
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)
local WorldService = require(script.Parent.WorldService)
local MinigameService = require(script.Parent.MinigameService)
local ProjectService = require(script.Parent.ProjectService)

local InventionLab = {}
local CL = Config.InventionLab
local TL = Content.InventionLab
local CENTER = CL.Center
local exhibits = {} -- [key] = { cf = CFrame (front of the pedestal, facing it) }

local folder = Instance.new("Folder")
folder.Name = "InventionLab"
folder.Parent = workspace

local function part(props)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" and k ~= "ClassName" then
			p[k] = v
		end
	end
	p.Parent = props.Parent or folder
	return p
end

local function surface(p: BasePart, text: string, face: Enum.NormalId, color: Color3?, font: Enum.Font?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.PixelsPerStud = 40
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBold
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Text = text
	t.Parent = g
end

local function townProjects()
	local list = {}
	for _, p in ipairs(Content.Projects) do
		if CL.Games[p.key] then
			table.insert(list, p)
		end
	end
	return list
end

local function build()
	local y = CENTER.Y
	local R = CL.Radius
	-- the hall: marble floor, dark walls, a ceiling with light strips
	part({ Name = "Floor", Size = Vector3.new(R * 2 + 40, 1, R * 2 + 40), CFrame = CFrame.new(CENTER - Vector3.new(0, 0.5, 0)), Color = Color3.fromRGB(225, 228, 232), Material = Enum.Material.Marble })
	part({ Name = "Ceiling", Size = Vector3.new(R * 2 + 40, 1, R * 2 + 40), CFrame = CFrame.new(CENTER + Vector3.new(0, CL.Height, 0)), Color = Color3.fromRGB(40, 44, 54), Material = Enum.Material.Metal })
	for _, side in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local off = Vector3.new(side[1], 0, side[2]) * (R + 20)
		local size = side[1] ~= 0 and Vector3.new(1, CL.Height, R * 2 + 40) or Vector3.new(R * 2 + 40, CL.Height, 1)
		part({ Name = "Wall", Size = size, CFrame = CFrame.new(CENTER + off + Vector3.new(0, CL.Height / 2, 0)), Color = Color3.fromRGB(52, 58, 72), Material = Enum.Material.Concrete })
	end
	for i = -2, 2 do
		local strip = part({ Name = "LightStrip", Size = Vector3.new(R * 2, 0.3, 1.2), CFrame = CFrame.new(CENTER + Vector3.new(0, CL.Height - 0.7, i * R * 0.35)), Color = Color3.fromRGB(220, 240, 255), Material = Enum.Material.Neon, CanCollide = false })
		local l = Instance.new("SurfaceLight")
		l.Face, l.Range, l.Brightness, l.Angle = Enum.NormalId.Bottom, 40, 1.5, 120
		l.Parent = strip
	end
	-- the title on the north wall
	local title = part({ Name = "Title", Size = Vector3.new(60, 8, 0.4), CFrame = CFrame.new(CENTER + Vector3.new(0, CL.Height - 8, -R - 19)), Color = Color3.fromRGB(20, 24, 34), Material = Enum.Material.SmoothPlastic })
	surface(title, TL.HallTitle, Enum.NormalId.Back, Color3.fromRGB(120, 230, 255), Enum.Font.Michroma)
	-- the exhibits: a ring, open to the south where the portal is
	local list = townProjects()
	local n = #list
	for i, p in ipairs(list) do
		local a = math.rad(-150 + (i - 1) * (300 / math.max(1, n - 1)) - 90)
		local pos = CENTER + Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		local face = CFrame.lookAt(pos, Vector3.new(CENTER.X, pos.Y, CENTER.Z))
		local model = Instance.new("Model")
		model.Name = "Exhibit_" .. p.key
		model:SetAttribute("Key", p.key)
		local col = CL.Colors[p.key] or Color3.fromRGB(90, 200, 255)
		local ped = part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 11, 11), CFrame = face * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(235, 238, 242), Material = Enum.Material.Marble, Parent = model })
		model.PrimaryPart = ped
		-- the machine: a body, a glowing core, a ring and a screen with the invention's icon
		part({ Name = "Body", Size = Vector3.new(4.5, 5, 4.5), CFrame = face * CFrame.new(0, 5.5, 0), Color = Color3.fromRGB(70, 76, 90), Material = Enum.Material.Metal, Parent = model })
		part({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.new(3.2, 3.2, 3.2), CFrame = face * CFrame.new(0, 9.4, 0), Color = col, Material = Enum.Material.Neon, CanCollide = false, Parent = model })
		part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 7, 7), CFrame = face * CFrame.new(0, 9.4, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(20), 0, 0), Color = Color3.fromRGB(200, 205, 215), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
		local screen = part({ Name = "Screen", Size = Vector3.new(3.6, 3, 0.3), CFrame = face * CFrame.new(0, 5.6, -2.4), Color = Color3.fromRGB(15, 18, 26), Material = Enum.Material.SmoothPlastic, Parent = model })
		surface(screen, p.icon, Enum.NormalId.Front)
		local plate = part({ Name = "Plate", Size = Vector3.new(9, 1.4, 0.3), CFrame = face * CFrame.new(0, 1.6, -5.7), Color = Color3.fromRGB(30, 34, 44), Material = Enum.Material.SmoothPlastic, Parent = model })
		surface(plate, p.name, Enum.NormalId.Front)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = col, 14, 1.2
		light.Parent = model:FindFirstChild("Core")
		model.Parent = folder
		CollectionService:AddTag(model, "InvExhibit")
		exhibits[p.key] = { cf = face * CFrame.new(0, 3, -12) * CFrame.Angles(0, math.pi, 0) }
	end
	-- the portal home (south side)
	local portalPos = CENTER + Vector3.new(0, 0, R + 8)
	part({ Name = "PortalRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 14, 14), CFrame = CFrame.new(portalPos + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(120, 230, 255), Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.2 })
	local sign = part({ Name = "PortalSign", Size = Vector3.new(14, 2.4, 0.3), CFrame = CFrame.new(portalPos + Vector3.new(0, 16, 0)), Color = Color3.fromRGB(20, 24, 34), Material = Enum.Material.SmoothPlastic })
	surface(sign, TL.PortalSign, Enum.NormalId.Back)
	local trigger = part({ Name = "PortalTrigger", Size = Vector3.new(10, 12, 3), CFrame = CFrame.new(portalPos + Vector3.new(0, 6.5, 0)), Transparency = 1, CanCollide = false })
	local busy = {}
	trigger.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if player and not busy[player] then
			busy[player] = true
			local ok = pcall(WorldService.teleport, player, "lab")
			if not ok or not WorldService.Spots.lab then
				WorldService.teleport(player, "lobby")
			end
			BrainService.toast(player, TL.Home)
			task.delay(2, function()
				busy[player] = nil
			end)
		end
	end)
	-- the arrival spot (in front of the portal, facing the hall)
	InventionLab.Arrive = CFrame.lookAt(portalPos - Vector3.new(0, 0, 10) + Vector3.new(0, 3, 0), CENTER + Vector3.new(0, 3, 0))
end

local function inHall(player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - CENTER).Magnitude < CL.Radius + 60
end

local function projectOf(key)
	local p = ProjectService.projectByKey(tostring(key))
	if p and CL.Games[p.key] then
		return p
	end
	return nil
end

-- from the Science Lab: go to the hall, in front of the invention you picked
Net.on("invlab_go", function(player, d)
	local ok, why = ProjectService.canDoProjects(player)
	if not ok then
		return { ok = false, msg = why }
	end
	local p = projectOf(d.key)
	if not p or not exhibits[p.key] then
		return { ok = false, msg = TL.Unknown }
	end
	local char = player.Character
	if not char then
		return { ok = false }
	end
	Streaming.prepare(player, InventionLab.Arrive.Position) -- the lab is far away (only when streaming is on)
	char:PivotTo(InventionLab.Arrive)
	Net.send(player, "invLabArrive", { key = p.key, center = CENTER, arrive = InventionLab.Arrive.Position })
	return { ok = true }
end)

-- what the card shows: what it does, how to build it, if you (or anyone) already did
Net.on("invlab_info", function(player, d)
	local p = projectOf(d.key)
	local data = DataService.get(player)
	if not p or not data then
		return { ok = false }
	end
	local game = CL.Games[p.key]
	local skins = Content.Minigames.Skins["inv_" .. p.key]
	local g = (skins and skins[game]) or Content.Minigames.Games[game] or {}
	return {
		ok = true,
		key = p.key,
		icon = p.icon,
		name = p.name,
		does = p.unlock,
		gameTitle = g.title or game,
		gameHow = g.how or "",
		done = data.projectsDone ~= nil and data.projectsDone[p.key] == true,
		active = ProjectService.isActive(p.key),
	}
end)

Net.on("invlab_build", function(player, d)
	local ok, why = ProjectService.canDoProjects(player)
	if not ok then
		return { ok = false, msg = why }
	end
	if not inHall(player) then
		return { ok = false, msg = TL.NotHere }
	end
	local blocked = BrainService.blocked(player)
	if blocked then
		return { ok = false, msg = "⛔ " .. blocked }
	end
	local p = projectOf(d.key)
	if not p then
		return { ok = false, msg = TL.Unknown }
	end
	return MinigameService.begin(player, CL.Games[p.key], "invbuild", CL.Level, { key = p.key, client = { skin = "inv_" .. p.key } })
end)

local lastBuilt = {} -- vacation checks: at most one finished invention per 30 s per player (a script looped it for brain cells and flooded the shared invention save)
MinigameService.handlers.invbuild = function(player, round, _score, passed)
	local key = round.extra and round.extra.key
	local p = key and projectOf(key)
	if not passed or not p or not inHall(player) then
		return {}
	end
	if os.clock() - (lastBuilt[player] or -999) < 30 then
		return {}
	end
	lastBuilt[player] = os.clock()
	local data = DataService.get(player)
	if data and data.project and data.project.key == p.key then
		data.project = nil -- an old phase-by-phase project of the same invention is finished too
	end
	ProjectService.complete(player, p)
	return { coins = 0 }
end

function InventionLab.start()
	build()
end

return InventionLab
