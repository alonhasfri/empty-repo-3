-- Rooms (update 1.5): REAL PLACES.
-- Furnishes the inside of every building that has a use, using web/src/rooms.js as the
-- reference: furniture, people with name tags, chairs you can sit on, and small things
-- to do. Buildings with no use (houses) stay closed (see WorldService.house).
--
-- Coordinates in the layouts are REAL studs from the building's center:
--   x = left/right, z = from the front door (negative) to the back wall (positive).
-- Every builder faces -Z (toward the door) at yaw 0. Yaw PI faces the back wall.
--
-- Conversation spots (feature 2) and exit doors (feature 3) are registered here too, so
-- other services can find them: Rooms.ConvSpots, Rooms.Buildings.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Brain = require(ReplicatedStorage.Shared.Brain)

local Props = require(script.Parent.Props)
local FriendService = require(script.Parent.FriendService)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local Rooms = {}
Rooms.Buildings = {} -- [key] = { cf = CFrame (real, center on the floor), half = Vector3 (real), outside = Vector3 (design spot key) }
Rooms.ConvSpots = {} -- [id] = { id, stand = CFrame, npc = CFrame, conv = string | {Lose=, Gain=}, who = string, prompt = ProximityPrompt }
Rooms.onJobs = nil -- function(player) set by WorldService
Rooms.onConv = nil -- function(player, spotId) set by ConversationService
Rooms.onLeave = nil -- function(player, buildingKey) set by WorldService (exit doors)

local R = Content.Rooms
local C = Config.Rooms
local PI = math.pi

local folder = Instance.new("Folder")
folder.Name = "Rooms"
folder.Parent = workspace
local zoneFolder = Instance.new("Folder") -- 1.9.1 room guide zones (one per furnished building)
zoneFolder.Name = "RoomZones"
zoneFolder.Parent = workspace

local WOOD = Color3.fromRGB(154, 106, 66)
local DARKWOOD = Color3.fromRGB(106, 69, 40)
local METAL = Color3.fromRGB(170, 176, 184)
local WHITE = Color3.fromRGB(244, 244, 242)
local FABRIC = Color3.fromRGB(192, 72, 63)
local LEAF = Color3.fromRGB(70, 150, 70)

---------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------
local function box(parent: Instance, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?, extra)
	local p = Instance.new((extra and extra.ClassName) or "Part")
	p.Anchored = true
	p.CFrame = cf
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(extra or {}) do
		if k ~= "ClassName" then
			p[k] = v
		end
	end
	p:SetAttribute("Role", "prop")
	CollectionService:AddTag(p, "Styled")
	p.Parent = parent
	return p
end

local function model(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = folder
	return m
end

-- Billboard name tag / sign (tagged "Sign" so dumb players see it scrambled)
local function tag(adornee: Instance, text: string, offsetY: number, width: number?, height: number?, color: Color3?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new((width or 200) / 20, 0, (height or 30) / 20, 0)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Parent = adornee
	local l = Instance.new("TextLabel")
	l.Name = "SignText"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.2
	l.Text = text
	l:SetAttribute("BaseText", text)
	CollectionService:AddTag(l, "Sign")
	l.Parent = gui
	return l
end

-- Painted text on a part's front face (whiteboards, screens)
local function painted(part: BasePart, text: string, bg: Color3, fg: Color3, font: Enum.Font?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0.2
	sg.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = bg
	l.TextColor3 = fg
	l.TextScaled = true
	l.Font = font or Enum.Font.FredokaOne
	l.Text = text
	l.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.15, 0)
	pad.PaddingBottom = UDim.new(0.15, 0)
	pad.Parent = l
	return l
end

local lastUse = {} -- [player] = { [spotName] = os.clock() }
local function cooled(player: Player, name: string): boolean
	local t = lastUse[player]
	if not t then
		t = {}
		lastUse[player] = t
	end
	local now = os.clock()
	if t[name] and now - t[name] < C.SpotCooldown then
		return false
	end
	t[name] = now
	return true
end
game:GetService("Players").PlayerRemoving:Connect(function(p)
	lastUse[p] = nil
end)

-- Invisible part with a proximity prompt
local function spot(cf: CFrame, name: string, actionText: string, objectText: string, onUse, distance: number?)
	local p = box(folder, cf * CFrame.new(0, 3, 0), Vector3.new(2, 2, 2), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	p.Name = "Spot_" .. name
	CollectionService:RemoveTag(p, "Styled")
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = actionText
	pp.ObjectText = objectText
	pp.HoldDuration = 0
	pp.MaxActivationDistance = distance or C.PromptDistance
	pp.RequiresLineOfSight = false
	pp.Parent = p
	pp.Triggered:Connect(function(player)
		if cooled(player, name) then
			onUse(player, pp)
		end
	end)
	return p, pp
end

-- Animals (and rocks) can't do human things like going to school (1.6)
function Rooms.isAnimal(player: Player): boolean
	local d = DataService.get(player)
	if not d then
		return false
	end
	local k = Brain.stage(d.cells, BrainService.secretAnimals).key
	return k ~= "human" and k ~= "barelyhuman"
end

local function pathOf(player: Player): string?
	local d = DataService.get(player)
	return d and d.path or nil
end

-- Is the player allowed here? Shows the reason if not.
local function guard(player: Player, path: string?): boolean
	local mine = pathOf(player)
	if not mine then
		BrainService.toast(player, R.PickPath)
		return false
	end
	if path and path ~= "Any" and mine ~= path then
		BrainService.toast(player, path == "Gain" and R.SmartOnly or R.DumbOnly)
		return false
	end
	local blocked = BrainService.blocked(player)
	if blocked then
		BrainService.toast(player, "⛔ " .. blocked)
		return false
	end
	return true
end

---------------------------------------------------------------------
-- Furniture kit (real size, facing -Z)
---------------------------------------------------------------------
local K = {}

function K.table(cf: CFrame, w: number?, d: number?, color: Color3?)
	w, d = w or 5, d or 3
	local m = model("Table")
	box(m, cf * CFrame.new(0, 2.6, 0), Vector3.new(w, 0.3, d), color or WOOD, Enum.Material.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(m, cf * CFrame.new(sx * (w / 2 - 0.3), 1.3, sz * (d / 2 - 0.3)), Vector3.new(0.3, 2.6, 0.3), DARKWOOD, Enum.Material.Wood)
		end
	end
	return m
end

-- A real Seat. Walking into it doesn't sit you down (CanTouch off); use the prompt.
local function makeSeat(m: Model, cf: CFrame, size: Vector3, color: Color3, objectText: string)
	local seat = box(m, cf, size, color, Enum.Material.Fabric, { ClassName = "Seat", CanTouch = false })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = R.Sit
	pp.ObjectText = objectText
	pp.HoldDuration = 0
	pp.MaxActivationDistance = C.SeatPromptDistance
	pp.RequiresLineOfSight = false
	pp.Parent = seat
	pp.Triggered:Connect(function(player)
		if Rooms.isAnimal(player) then
			BrainService.toast(player, Content.Animals.NoSit) -- 1.6: animal limits
			return
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and not seat.Occupant and hum.Health > 0 then
			seat:Sit(hum)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		pp.Enabled = seat.Occupant == nil
	end)
	return seat
end

function K.chair(cf: CFrame, color: Color3?)
	local m = model("Chair")
	local c = color or FABRIC
	makeSeat(m, cf * CFrame.new(0, 1.6, 0), Vector3.new(1.8, 0.3, 1.8), c, R.Seat)
	box(m, cf * CFrame.new(0, 2.7, 0.8), Vector3.new(1.8, 2, 0.3), c, Enum.Material.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(m, cf * CFrame.new(sx * 0.75, 0.75, sz * 0.75), Vector3.new(0.2, 1.5, 0.2), DARKWOOD, Enum.Material.Wood)
		end
	end
	return m
end

function K.couch(cf: CFrame, color: Color3?)
	local m = model("Couch")
	local c = color or Color3.fromRGB(91, 111, 179)
	makeSeat(m, cf * CFrame.new(0, 1.3, -0.2), Vector3.new(5.4, 0.8, 2.2), c, R.Couch)
	box(m, cf * CFrame.new(0, 0.5, 0), Vector3.new(6, 0.9, 2.6), c, Enum.Material.Fabric)
	box(m, cf * CFrame.new(0, 2.3, 1.1), Vector3.new(6, 2, 0.6), c, Enum.Material.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		box(m, cf * CFrame.new(sx * 3, 1.4, 0), Vector3.new(0.6, 1.8, 2.6), c, Enum.Material.Fabric)
	end
	return m
end

function K.counter(cf: CFrame, w: number, top: Color3?)
	local m = model("Counter")
	box(m, cf * CFrame.new(0, 1.5, 0), Vector3.new(w, 3, 2.2), DARKWOOD, Enum.Material.Wood)
	box(m, cf * CFrame.new(0, 3.1, 0), Vector3.new(w + 0.2, 0.25, 2.5), top or WHITE, Enum.Material.Marble)
	return m
end

function K.plant(cf: CFrame)
	local m = model("Plant")
	box(m, cf * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, PI / 2), Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(181, 101, 58), Enum.Material.Slate, { Shape = Enum.PartType.Cylinder })
	box(m, cf * CFrame.new(0, 2.3, 0), Vector3.new(2.6, 2.6, 2.6), LEAF, Enum.Material.LeafyGrass, { Shape = Enum.PartType.Ball })
	return m
end

function K.rug(cf: CFrame, w: number, d: number, color: Color3)
	local m = model("Rug")
	box(m, cf * CFrame.new(0, 0.03, 0), Vector3.new(w, 0.06, d), color, Enum.Material.Fabric, { CanCollide = false })
	return m
end

-- Whiteboard on a wall; returns the text label so it can be written on
function K.whiteboard(cf: CFrame, w: number, text: string)
	local m = model("Whiteboard")
	box(m, cf * CFrame.new(0, 5, 0), Vector3.new(w + 0.4, 4.8, 0.3), METAL, Enum.Material.Metal)
	local board = box(m, cf * CFrame.new(0, 5, -0.2), Vector3.new(w, 4.4, 0.1), Color3.fromRGB(253, 253, 251))
	return painted(board, text, Color3.fromRGB(253, 253, 251), Color3.fromRGB(29, 78, 216))
end

function K.fridge(cf: CFrame)
	local m = model("Fridge")
	box(m, cf * CFrame.new(0, 3.5, 0.15), Vector3.new(3, 7, 2.3), WHITE, Enum.Material.SmoothPlastic)
	box(m, cf * CFrame.new(0, 3.5, -0.95), Vector3.new(2.6, 6.4, 0.1), Color3.fromRGB(120, 200, 255), Enum.Material.Neon, { Transparency = 0.5 }) -- the light inside
	local hinge = cf * CFrame.new(-1.5, 0, -1.1) -- left front edge
	local door = box(m, hinge * CFrame.new(1.5, 3.5, -0.1), Vector3.new(3, 6.8, 0.2), Color3.fromRGB(232, 232, 232), Enum.Material.SmoothPlastic)
	local handle = box(m, hinge * CFrame.new(2.7, 4, -0.3), Vector3.new(0.15, 1.6, 0.15), METAL, Enum.Material.Metal)
	return { model = m, hinge = hinge, door = door, handle = handle, open = false }
end

function K.seatRow(cf: CFrame, n: number)
	local m = model("SeatRow")
	for i = 0, n - 1 do
		local c = cf * CFrame.new(-(n - 1) * 1.3 + i * 2.6, 0, 0)
		makeSeat(m, c * CFrame.new(0, 1.4, 0), Vector3.new(2.2, 0.5, 2), FABRIC, R.Seat)
		box(m, c * CFrame.new(0, 0.6, 0), Vector3.new(2.2, 1.2, 2), FABRIC, Enum.Material.Fabric)
		box(m, c * CFrame.new(0, 2.2, 0.9), Vector3.new(2.2, 2.4, 0.4), FABRIC, Enum.Material.Fabric)
	end
	return m
end

function K.stage(cf: CFrame, w: number, d: number, color: Color3)
	local m = model("Stage")
	box(m, cf * CFrame.new(0, 0.4, 0), Vector3.new(w, 0.8, d), color, Enum.Material.WoodPlanks)
	return m
end

function K.podium(cf: CFrame, color: Color3?)
	local m = model("Podium")
	box(m, cf * CFrame.new(0, 2, 0), Vector3.new(3, 4, 2), color or Color3.fromRGB(43, 58, 103), Enum.Material.Wood)
	box(m, cf * CFrame.new(0, 4.1, 0.1) * CFrame.Angles(math.rad(15), 0, 0), Vector3.new(3.2, 0.3, 2.2), DARKWOOD, Enum.Material.Wood)
	return m
end

function K.judgeBench(cf: CFrame)
	local m = model("JudgeBench")
	box(m, cf * CFrame.new(0, 2.5, 0), Vector3.new(10, 5, 3), DARKWOOD, Enum.Material.Wood)
	box(m, cf * CFrame.new(0, 5.1, 0), Vector3.new(10.4, 0.3, 3.4), WOOD, Enum.Material.WoodPlanks)
	box(m, cf * CFrame.new(0, 1, 3), Vector3.new(10, 2, 4), DARKWOOD, Enum.Material.Wood) -- platform behind for the judge
	box(m, cf * CFrame.new(3, 5.5, -0.6), Vector3.new(0.8, 0.4, 0.4), DARKWOOD, Enum.Material.Wood) -- gavel
	return m
end

-- Glass maze with a little mouse (lab experiment)
function K.maze(cf: CFrame)
	local m = model("MouseMaze")
	box(m, cf * CFrame.new(0, 1.2, 0), Vector3.new(5, 2.4, 5), DARKWOOD, Enum.Material.Wood)
	box(m, cf * CFrame.new(0, 3.2, 0), Vector3.new(5, 1.6, 5), Color3.fromRGB(200, 230, 255), Enum.Material.Glass, { Transparency = 0.7 })
	for i = -1, 1 do
		box(m, cf * CFrame.new(i * 1.2, 3, (i % 2 == 0) and 0.8 or -0.8), Vector3.new(0.15, 1.1, 3), WHITE)
	end
	box(m, cf * CFrame.new(1.8, 2.75, 1.6), Vector3.new(0.9, 0.9, 0.9), Color3.fromRGB(201, 201, 207), nil, { Shape = Enum.PartType.Ball })
	box(m, cf * CFrame.new(-1.8, 2.6, -1.8), Vector3.new(0.6, 0.4, 0.6), Color3.fromRGB(255, 210, 60), Enum.Material.SmoothPlastic) -- cheese
	return m
end

-- A person standing at cf (feet on the floor), with a name tag. Built in the background.
local function person(cf: CFrame, name: string, shirt: Color3, raise: number?)
	local holder = {}
	task.spawn(function()
		local m = FriendService.npc(name, Color3.fromRGB(232, 185, 143), shirt, Color3.fromRGB(43, 43, 58))
		local root
		if m then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m:PivotTo(cf * CFrame.new(0, 3.2 + (raise or 0), 0))
			m.Parent = folder
			root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		else
			m = model("Person")
			root = box(m, cf * CFrame.new(0, 2.5 + (raise or 0), 0), Vector3.new(2, 5, 1.2), shirt)
			m.PrimaryPart = root
		end
		m.Name = name
		if root then
			tag(root, name, 3.6, 150, 24)
		end
		holder.model = m
	end)
	return holder
end

---------------------------------------------------------------------
-- Interactions
---------------------------------------------------------------------
local function action(cf: CFrame, key: string)
	local text = R.Actions[key]
	local cfg = C.Actions[key]
	local ap = spot(cf, key, text.action, text.object, function(player)
		if not guard(player, cfg.path) then
			return
		end
		if cfg.humanOnly and Rooms.isAnimal(player) then
			BrainService.toast(player, Content.School.NoAnimals)
			return
		end
		if cfg.embarrass then
			BrainService.embarrass(player, cfg.embarrass, text.toast)
		end
		if cfg.lose then
			BrainService.lose(player, cfg.lose, key)
		end
		if cfg.gain then
			BrainService.gain(player, cfg.gain, key)
		end
		BrainService.toast(player, text.toast, "CartoonBoing")
	end)
	-- 1.9.1 room guide: only show this spot to the path that can use it
	if cfg.path then
		ap:SetAttribute("GuidePath", cfg.path)
	end
end

local function writableBoard(cf: CFrame, label: TextLabel)
	spot(cf, "board", R.Board.action, R.Board.object, function(player)
		if not guard(player, "Any") then
			return
		end
		local path = pathOf(player)
		local lines = R.BoardLines[path]
		local line = lines[math.random(1, #lines)]
		label.Text = line
		label.TextColor3 = path == "Lose" and Color3.fromRGB(221, 17, 34) or Color3.fromRGB(29, 78, 216)
		if path == "Lose" then
			BrainService.lose(player, C.BoardPoints.Lose, "board")
		else
			BrainService.gain(player, C.BoardPoints.Gain, "board")
		end
		BrainService.toast(player, string.format(R.Board.toast, line))
	end)
end

local function fridgeSpot(cf: CFrame, fridge)
	local _, pp = spot(cf, "fridge", R.Fridge.open, R.Fridge.object, function(player, prompt)
		fridge.open = not fridge.open
		local angle = fridge.open and math.rad(C.FridgeOpenAngle) or 0
		local h = fridge.hinge * CFrame.Angles(0, angle, 0)
		fridge.door.CFrame = h * CFrame.new(1.5, 3.5, -0.1)
		fridge.handle.CFrame = h * CFrame.new(2.7, 4, -0.3)
		prompt.ActionText = fridge.open and R.Fridge.close or R.Fridge.open
		if fridge.open then
			BrainService.toast(player, R.Fridge.toast, "CartoonBoing")
		end
	end, 8)
	return pp
end

-- A conversation spot: a person at npcCf facing the player, who stands `dist` studs in front.
-- The prompt is switched on by ConversationService (feature 2).
local function convSpot(id: string, npcCf: CFrame, who: string, shirt: Color3, conv, signText: string?, opts)
	opts = opts or {}
	local dist = opts.dist or 6
	local standCf = npcCf * CFrame.new(0, 0, -dist) * CFrame.Angles(0, PI, 0) -- facing the person
	local npc = person(npcCf, who, shirt, opts.raise)
	if opts.table ~= false then
		K.table(npcCf * CFrame.new(0, 0, -dist / 2), 4, 2.2)
	end
	local p, pp = spot(standCf, "conv_" .. id, R.Talk, who, function(player)
		if Rooms.onConv then
			Rooms.onConv(player, id)
		end
	end)
	if signText then
		tag(p, signText, 5.5, 260, 36, Color3.fromRGB(255, 225, 120))
	end
	-- 1.9.1 room guide: a conversation for one path only is only pointed out to that path
	if typeof(conv) == "table" then
		if conv.Lose and not conv.Gain then
			p:SetAttribute("GuidePath", "Lose")
		elseif conv.Gain and not conv.Lose then
			p:SetAttribute("GuidePath", "Gain")
		end
	end
	if opts.main then
		p:SetAttribute("GuideMain", true)
	end
	Rooms.ConvSpots[id] = { id = id, stand = standCf, npc = npcCf * CFrame.new(0, opts.raise or 0, 0), npcHolder = npc, conv = conv, who = who, prompt = pp, labels = opts.labels }
	return Rooms.ConvSpots[id]
end
Rooms.convSpot = convSpot

local function roomSign(cf: CFrame, text: string)
	local p = box(folder, cf * CFrame.new(0, 7.5, 0), Vector3.new(1, 1, 1), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	CollectionService:RemoveTag(p, "Styled")
	tag(p, text, 0, 260, 38, Color3.fromRGB(255, 210, 60))
	return p
end

---------------------------------------------------------------------
-- Layouts: only buildings that have a use. Existing stations and workplaces
-- (WorldService) stay where they were; these fill the empty floor around them.
---------------------------------------------------------------------
local P = Content.Rooms.People
local LAYOUT = {}

-- 🛍 Brainrot Mall (Lose): arcade zone, product shelves, plushie display
LAYOUT.lose = function(at, group)
	local ga = group(-28.5, 27) -- arcade zone
	for i, title in ipairs(R.ArcadeTitles) do
		Props.arcade(ga(-36 + (i - 1) * 5, 29, 0), title)
	end
	roomSign(ga(-28.5, 29, 0), R.Signs.arcade)
	action(ga(-28.5, 24, 0), "arcade")
	local gs = group(33, 6) -- product shelves
	Props.shopCounter(gs(33, 0, PI / 2))
	Props.shopCounter(gs(33, 12, PI / 2))
	local gp = group(24, 24) -- plushie display
	K.counter(gp(24, 26, 0), 8, Color3.fromRGB(255, 90, 180))
	Props.bench(at(-34, 2, -PI / 2))
	local plush = box(folder, gp(24, 26, 0) * CFrame.new(0, 4.4, 0), Vector3.new(2.4, 2.4, 2.4), Color3.fromRGB(255, 210, 60), nil, { Shape = Enum.PartType.Ball })
	tag(plush, R.Signs.plushie, 2.5, 220, 30)
	action(gp(24, 22, 0), "plushie")
	K.plant(at(-38, -30, 0))
	K.plant(at(38, -30, 0))
end

-- 🍿 Microwave Diner (Lose): counter, fridge, chairs at the tables
LAYOUT.diner = function(at, group, _, k)
	K.counter(at(-13, 14.5, 0), 10, Color3.fromRGB(255, 143, 163))
	local gf = group(17, 12.5)
	local fridge = K.fridge(gf(17, 14.5, 0))
	fridgeSpot(gf(17, 10.5, 0), fridge)
	for _, x in ipairs({ -12.1, 0, 12.1 }) do
		local gc = group(x, -7.6) -- each pair of chairs stays together
		K.chair(gc(x - 1.8, -7.6, 0), Color3.fromRGB(230, 60, 80))
		K.chair(gc(x + 1.8, -7.6, 0), Color3.fromRGB(230, 60, 80))
	end
	K.rug(at(0, -3.3, 0), 36 * k, 9, Color3.fromRGB(34, 34, 34))
end

-- 🛒 Supermarket: aisles (Lose players shake the cereal; Gain players work the register)
LAYOUT.supermarket = function(at, group)
	local g = group(0, -1) -- the aisles keep their spacing
	for _, x in ipairs({ -24, -12, 12, 24 }) do
		Props.shopCounter(g(x, -1, 0))
	end
	action(g(-12, -5, 0), "cereal")
	K.plant(at(30, -21, 0))
end

-- 🏫 School: classroom with a whiteboard, students and the teacher
LAYOUT.gain = function(_, group)
	local at = group(16, 21) -- the whole classroom moves as one piece
	local board = K.whiteboard(at(16, 32.1, 0), 12, R.BoardStart.school.Gain)
	writableBoard(at(9, 29, 0), board)
	roomSign(at(16, 32, 0) * CFrame.new(0, 1.5, 0), R.Signs.classroom)
	Props.desk(at(16, 25.5, 0), true) -- teacher's desk
	local shirts = { Color3.fromRGB(255, 143, 163), Color3.fromRGB(143, 211, 255), Color3.fromRGB(255, 210, 122), Color3.fromRGB(168, 240, 176), Color3.fromRGB(208, 176, 255), Color3.fromRGB(255, 179, 138) }
	local i = 0
	for _, z in ipairs({ 11.5, 18.5 }) do
		for _, x in ipairs({ 4, 12, 30.5 }) do
			i += 1
			Props.desk(at(x, z, PI), false)
			if x ~= 12 then -- students stand beside the outer desks
				person(at(x == 4 and x - 5.5 or x + 5.4, z - 1, PI), P.student, shirts[i])
			end
		end
	end
	-- 1.6: Lose-path class actions at the middle desks
	action(at(12, 8.4, 0), "sleep")
	action(at(12, 15.4, 0), "paper")
	convSpot("classroom", at(16, 30.6, 0), P.teacher, Color3.fromRGB(58, 123, 255), { Lose = "classroomL", Gain = "classroomG" }, nil, { table = false, dist = 8, labels = true })
end

-- 🎓 University: lecture hall around the Skill Gate
LAYOUT.university = function(at, _, fixed)
	-- the lecture hall stays around the Skill Gate (a WorldService station), so it is not moved
	K.whiteboard(fixed(0, 29.4, 0), 14, R.BoardStart.university)
	roomSign(fixed(0, 29.4, 0) * CFrame.new(0, 1.5, 0), R.Signs.lecture)
	for _, z in ipairs({ 18, 24.5 }) do
		for _, x in ipairs({ -22, -13, 13, 22 }) do
			Props.desk(fixed(x, z, PI), false)
		end
	end
	K.plant(at(-30, 27, 0))
	K.plant(at(30, 27, 0))
end

-- 🎬 Jack B Cinema: seats facing the screen, the Debate Show stage, snacks
LAYOUT.cinema = function(_, group, fixed)
	for _, z in ipairs({ 5, 8.5, 12 }) do
		K.seatRow(fixed(0, z, PI), 6) -- the seats belong to the Now Showing station
	end
	local gs = group(-18, 13.5)
	K.stage(gs(-18, 13, 0), 10, 8, Color3.fromRGB(58, 42, 58))
	convSpot("debate", gs(-18, 14, 0), P.host, Color3.fromRGB(210, 76, 76), "debate", R.Signs.debate, { table = false, raise = 0.8, dist = 8 })
	local gc = group(19, 12)
	K.counter(gc(19, 12, PI / 2), 8, Color3.fromRGB(255, 210, 60))
	roomSign(gc(19, 12, 0), R.Signs.snacks)
end

-- ☕ Beethoven's Café: tables, couch, barista
LAYOUT.cafe = function(at, group, fixed)
	for _, x in ipairs({ -8, 8 }) do
		local g = group(x, -4)
		K.table(g(x, -4, 0), 3.4, 3.4)
		K.chair(g(x, -6.6, PI))
		K.chair(g(x, -1.4, 0))
	end
	K.couch(at(-8.5, 10.3, 0), Color3.fromRGB(150, 100, 70))
	person(fixed(0, 8, 0), P.barista, Color3.fromRGB(107, 66, 38)) -- stays behind the coffee station
	K.plant(at(11, 10, 0))
end

-- 🏥 Hospital: check-ups (Lose), a patient (Gain), and Dr. Calm's therapy corner (everyone)
LAYOUT.hospital = function(at, group)
	convSpot("doctor", at(-18, -4, 0), P.doctor, Color3.fromRGB(233, 242, 255), { Lose = "doctorL" }, R.Signs.checkup)
	convSpot("patient", at(-14.5, 10, 0), P.patient, Color3.fromRGB(255, 143, 163), { Gain = "doctorG" }, R.Signs.patient, { table = false })
	local gt = group(24, 13) -- Dr. Calm's therapy corner
	K.rug(gt(22, 12, 0), 14, 12, Color3.fromRGB(127, 178, 160))
	convSpot("therapist", gt(22, 17, 0), P.therapist, Color3.fromRGB(160, 200, 184), "therapist", R.Signs.therapy, { table = false })
	K.couch(gt(29, 9, PI / 2), Color3.fromRGB(127, 178, 160))
	K.plant(at(30, 24, 0))
	K.plant(at(-30, -24, 0))
end

-- 🏢 Office Tower: desks and the Brainville Times newsroom
LAYOUT.office = function(at, _, fixed)
	-- desks and the newsroom sit around the Office Desk workplace, so they are not moved
	for _, x in ipairs({ -11, 11 }) do
		for _, z in ipairs({ -8, 6 }) do
			Props.desk(fixed(x, z, 0), true)
		end
	end
	convSpot("journalist", fixed(0, 15, 0), P.editor, Color3.fromRGB(68, 68, 68), { Lose = "journalistL", Gain = "journalistG" }, R.Signs.newsroom)
	K.plant(at(-16, 16, 0))
	K.plant(at(16, 16, 0))
end

-- 💼 Job Center: counselor desk, waiting bench
LAYOUT.jobcenter = function(at, _, fixed)
	-- the counselor and the second desk flank the Job Board station, so they are not moved
	Props.desk(fixed(-8, 7, 0), true)
	person(fixed(-8, 11.4, 0), P.counselor, Color3.fromRGB(47, 154, 88))
	roomSign(fixed(-8, 7, 0), R.Signs.counselor)
	spot(fixed(-8, 3.5, 0), "counselor", R.Counselor.action, R.Counselor.object, function(player)
		if guard(player, "Gain") and Rooms.onJobs then
			Rooms.onJobs(player)
		end
	end)
	Props.desk(fixed(8, 7, 0), true)
	Props.bench(at(-10, -6, -PI / 2))
	K.plant(at(11, -10, 0))
end

-- ⚖️ Courthouse: judge, tables, gallery, election podium
LAYOUT.courthouse = function(at, group, fixed)
	-- the judge and the two tables face the Lawyer's Desk workplace, so they are not moved
	K.judgeBench(fixed(0, 19, 0))
	convSpot("court", fixed(0, 21.5, 0), P.judge, Color3.fromRGB(29, 29, 36), { Lose = "courtL", Gain = "courtG" }, R.Signs.court, { table = false, raise = 2, dist = 9, labels = true })
	for _, x in ipairs({ -12, 12 }) do
		K.table(fixed(x, 9, 0), 7, 3)
		K.chair(fixed(x, 6.5, PI))
		Props.bench(at(x, -12, PI))
	end
	local gp = group(-22, 5) -- election podium
	K.podium(gp(-22, 2, 0))
	convSpot("election", gp(-22, 8, 0), P.voter, Color3.fromRGB(85, 119, 170), "election", R.Signs.election, { table = false })
end

-- 🔬 Science Lab: the mouse maze experiment
LAYOUT.lab = function(at, group)
	local gm = group(18, -4.25)
	K.maze(gm(18, -6, 0))
	convSpot("experiment", gm(18, -2.5, 0), P.assistant, Color3.fromRGB(230, 251, 255), "experiment", R.Signs.maze, { table = false, dist = 7 })
	K.plant(at(27, -22, 0))
	K.plant(at(-27, -22, 0))
end

-- 1.9.1 restaurants (big ideas #2): tables with customers, a menu board, a counter,
-- "Eat here" (price on the prompt), "Beg for scraps" for animals, and mystery drinks at the Brainrot Café.
local RT = Content.Restaurants
local RC = Config.Restaurants

local function eatSpot(cf: CFrame)
	local _, pp = spot(cf, "eat", RT.Eat.action, string.format(RT.Eat.object, RC.MealPrice), function(player)
		if not guard(player, nil) then
			return
		end
		if Rooms.isAnimal(player) then
			BrainService.toast(player, RT.Eat.animal)
			return
		end
		local data = DataService.get(player)
		if not data then
			return
		end
		if (data.coins or 0) < RC.MealPrice then
			BrainService.toast(player, string.format(RT.Eat.poor, RC.MealPrice))
			return
		end
		data.coins -= RC.MealPrice
		if data.path == "Gain" then
			BrainService.stress(player, -RC.MealCalm)
			BrainService.toast(player, string.format(RT.Eat.done, RC.MealCalm, RC.MealPrice), "CartoonBoing")
		else
			BrainService.lose(player, 0.5, "foodcoma")
			BrainService.toast(player, string.format(RT.Eat.coma, RC.MealPrice), "CartoonBoing")
		end
		BrainService.push(player)
	end)
	return pp
end

local function scrapsSpot(cf: CFrame)
	local p = spot(cf, "scraps", RT.Scraps.action, RT.Scraps.object, function(player)
		if not Rooms.isAnimal(player) then
			BrainService.toast(player, RT.Scraps.human)
			return
		end
		BrainService.stress(player, -RC.SnackCalm)
		BrainService.toast(player, string.format(RT.Scraps.done, RC.SnackCalm), "CartoonBoing")
	end)
	p:SetAttribute("GuideAnimal", true)
end

local function restaurant(key: string, at, accent: Color3, group, fixed)
	local P = RT.Places[key]
	-- counter along the back wall (the workplace desk sits in the middle of it, added by WorldService), so not moved
	K.counter(fixed(-10, 12.5, 0), 9, accent)
	local board = K.whiteboard(fixed(9, 15.2, 0), 9, P.board)
	board.TextScaled = true
	roomSign(fixed(9, 15, 0), P.name)
	-- four tables with chairs; two have customers waiting for their food
	local shirts = { Color3.fromRGB(255, 143, 163), Color3.fromRGB(143, 211, 255), Color3.fromRGB(168, 240, 176), Color3.fromRGB(255, 210, 122) }
	local i = 0
	for _, z in ipairs({ -7, 2 }) do
		for _, x in ipairs({ -10, 10 }) do
			i += 1
			local g = group(x, z) -- a table keeps its chairs and customer
			K.table(g(x, z, 0), 4, 3)
			K.chair(g(x - 3, z, PI / 2))
			K.chair(g(x + 3, z, -PI / 2))
			if i % 2 == 1 then
				local holder = person(g(x, z + 2.6, PI), RT.Customer, shirts[i])
				local dish = P.menu[((i - 1) % #P.menu) + 1]
				task.spawn(function() -- the person model loads in the background
					for _ = 1, 40 do
						if holder.model then
							break
						end
						task.wait(0.25)
					end
					local m = holder.model
					local head = m and (m:FindFirstChild("Head") or m.PrimaryPart)
					if head then
						-- test fix: a small fixed-size speech bubble (stud-sized signs filled the screen in small rooms)
						local bb = Instance.new("BillboardGui")
						bb.Size = UDim2.fromOffset(90, 34)
						bb.StudsOffset = Vector3.new(0, 2.6, 0)
						bb.MaxDistance = 45
						bb.LightInfluence = 0
						bb.Parent = head
						local l = Instance.new("TextLabel")
						l.Size = UDim2.fromScale(1, 1)
						l.BackgroundColor3 = Color3.new(1, 1, 1)
						l.TextColor3 = Color3.fromRGB(30, 30, 40)
						l.Font = Enum.Font.FredokaOne
						l.TextScaled = true
						l.Text = "💭 " .. dish
						l.Parent = bb
						local c = Instance.new("UICorner")
						c.CornerRadius = UDim.new(0.4, 0)
						c.Parent = l
					end
				end)
			end
		end
	end
	eatSpot(at(0, -3, 0))
	scrapsSpot(at(15, -12, 0))
	K.plant(at(-17, -13, 0))
	K.plant(at(17, 13, 0))
end

for _, key in ipairs({ "pizza", "burger", "sushi", "taco" }) do
	LAYOUT[key] = function(at, group, fixed)
		local accent = Color3.fromRGB(255, 210, 60)
		for _, r in ipairs(RC.List) do
			if r.key == key then
				accent = r.accent
			end
		end
		restaurant(key, at, accent, group, fixed)
	end
end

-- 🌈 Brainrot Café (Lose): the same restaurant plus a rainbow mystery-drink bar and an influencer
LAYOUT.rotcafe = function(at, group, fixed)
	restaurant("rotcafe", at, Color3.fromRGB(80, 255, 200), group, fixed)
	local mp = spot(fixed(-10, 9, 0), "mystery", RT.Mystery.action, RT.Mystery.object, function(player)
		if not guard(player, nil) then
			return
		end
		local data = DataService.get(player)
		if data and data.path == "Gain" then
			BrainService.toast(player, RT.Mystery.gain)
			return
		end
		BrainService.lose(player, RC.MysteryLose, "mysterydrink")
		BrainService.toast(player, RT.Mystery.lines[math.random(1, #RT.Mystery.lines)], "CartoonBoing")
	end)
	mp:SetAttribute("GuidePath", "Lose")
	mp:SetAttribute("GuideMain", true)
	person(fixed(10, 9, PI), RT.Influencer, Color3.fromRGB(255, 120, 220))
end

---------------------------------------------------------------------
-- Dec 13 room pass (Config.RoomPass): smaller, fuller rooms
---------------------------------------------------------------------
local RP = Config.RoomPass or { Enabled = false }

local function roomPassOn(key: string): boolean
	return RP.Enabled == true and not (RP.Skip and RP.Skip[key])
end

-- Ceiling lamps in a grid over a rectangle (local x0..x1, z0..z1 of rcf), at height y
local function lampGrid(rcf: CFrame, x0: number, x1: number, z0: number, z1: number, y: number)
	local CR = Config.Rooms
	local step = CR.LampSpacing
	local w, d = x1 - x0, z1 - z0
	local nx = math.max(1, math.floor(w / step))
	local nz = math.max(1, math.floor(d / step))
	for ix = 1, nx do
		for iz = 1, nz do
			local x = x0 + (ix - 0.5) * (w / nx)
			local z = z0 + (iz - 0.5) * (d / nz)
			local lamp = box(folder, rcf * CFrame.new(x, y, z), Vector3.new(3, 0.3, 3), Color3.fromRGB(255, 240, 210), Enum.Material.Neon)
			lamp.Name = "CeilingLamp"
			lamp.CanCollide = false
			lamp.CastShadow = false
			CollectionService:RemoveTag(lamp, "Styled")
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Color = Color3.fromRGB(255, 220, 170)
			light.Brightness = CR.LampBrightness
			light.Range = CR.LampRange
			light.Angle = 120
			light.Shadows = false
			light.Parent = lamp
		end
	end
end

-- Furnish one building. rcf = real CFrame at the building's center on the ground, half = real half size.
function Rooms.furnish(key: string, rcf: CFrame, half: Vector3, outsideKey: string?, name: string?, path: string?)
	Rooms.Buildings[key] = { cf = rcf, half = half, outside = outsideKey or key }
	-- 1.9.1 room guide: an invisible zone so the client knows which building you're in
	local zone = box(zoneFolder, rcf * CFrame.new(0, 15, 0), Vector3.new(half.X * 2, 30, half.Z * 2), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	CollectionService:RemoveTag(zone, "Styled")
	zone.Name = "RoomZone_" .. key
	zone:SetAttribute("Key", key)
	zone:SetAttribute("Title", name or key)
	if path then
		zone:SetAttribute("Path", path)
	end
	local build = LAYOUT[key]
	local compact = roomPassOn(key)
	if build then
		local function fixed(x: number, z: number, yaw: number?): CFrame
			return rcf * CFrame.new(x, 0.5, z) * CFrame.Angles(0, yaw or 0, 0)
		end
		local at, group, k = fixed, function(_, _)
			return fixed
		end, 1
		if compact then
			-- Dec 13 room pass: single things are pulled toward the middle (and a bit toward the door);
			-- a group (a table with its chairs, a whole classroom) moves as one piece and keeps its spacing
			k = RP.Scale
			local zShift = -(1 - k) * half.Z * 0.5
			at = function(x: number, z: number, yaw: number?): CFrame
				return rcf * CFrame.new(x * k, 0.5, z * k + zShift) * CFrame.Angles(0, yaw or 0, 0)
			end
			group = function(cx: number, cz: number)
				local dx, dz = cx * k - cx, cz * k + zShift - cz
				return function(x: number, z: number, yaw: number?): CFrame
					return rcf * CFrame.new(x + dx, 0.5, z + dz) * CFrame.Angles(0, yaw or 0, 0)
				end
			end
		end
		local ok, err = pcall(build, at, group, fixed, k)
		if not ok then
			warn("[Rooms] " .. key .. ": " .. tostring(err))
		end
	end
	-- 1.7.3 (user feedback "inside looks uncanny"): warm ceiling lamps in a grid, so rooms are lit like real rooms.
	-- With the room pass on, the lamps go up later with the inner walls, sized to the smaller room.
	if not compact then
		lampGrid(rcf, -half.X, half.X, -half.Z, half.Z, Config.Rooms.LampHeight)
		Rooms.Buildings[key].lit = true
	elseif Rooms.shellLater and Rooms.shellsStarted() then
		Rooms.shellLater(key) -- furnished after the town was built (the shell pass already ran)
	end
	-- Exit door: a lit EXIT sign above the doorway (inside) and a Leave prompt by the door
	local exitY = compact and math.min(14.6, RP.CeilingHeight - 0.35) or 14.6 -- stays under the lower ceiling
	local exitSign = box(folder, rcf * CFrame.new(0, exitY, -half.Z + 0.9) * CFrame.Angles(0, PI, 0), Vector3.new(6, 1.6, 0.3), Color3.fromRGB(40, 200, 90), Enum.Material.Neon)
	exitSign.Name = "ExitSign_" .. key
	CollectionService:RemoveTag(exitSign, "Styled")
	painted(exitSign, R.Exit.sign, Color3.fromRGB(30, 170, 70), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
	spot(rcf * CFrame.new(0, 0.5, -half.Z + 3.5), "exit_" .. key, R.Exit.action, R.Exit.object, function(player)
		if Rooms.onLeave then
			Rooms.onLeave(player, key)
		end
	end)
end

-- Gets a player out of any seat (so teleports don't drag the seat along).
-- If they were sitting, waits a moment so the player's own game lets go of the seat
-- before anything moves them.
function Rooms.standUp(hum: Humanoid)
	local seat = hum.SeatPart
	hum.Sit = false
	if seat then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		task.wait(Config.Rooms.StandUpDelay)
	end
end

-- 1.9.1 room guide (user: "make the inside of the buildings better with clear places you need to go").
-- Every prompt inside a furnished building (room spots AND the stations other services add) is tagged
-- "RoomSpot" with the building key; the client (RoomGuide.lua) draws the rings, labels and the path.
-- Seats and exit doors are left out.
local Players = game:GetService("Players")
local function markPrompt(pp: Instance)
	if not pp:IsA("ProximityPrompt") or pp.ActionText == R.Sit or pp.Name == "ExhibitPrompt" then -- test fix: the 15 exhibits flooded the room card
		return
	end
	local parent = pp.Parent
	if not parent or parent.Name:sub(1, 10) == "Spot_exit_" then
		return
	end
	local m = pp:FindFirstAncestorWhichIsA("Model")
	if m and Players:GetPlayerFromCharacter(m) then
		return
	end
	local pos
	if parent:IsA("BasePart") then
		pos = parent.Position
	elseif parent:IsA("Attachment") then
		pos = parent.WorldPosition
		parent = parent.Parent
	elseif parent:IsA("Model") then
		pos = parent:GetPivot().Position
	end
	if not pos or not parent then
		return
	end
	local key = Rooms.buildingAt(pos)
	if not key then
		return
	end
	parent:SetAttribute("GuideBuilding", key)
	CollectionService:AddTag(parent, "RoomSpot")
end

---------------------------------------------------------------------
-- Dec 13 room pass: inner walls, a lower ceiling, lamps and a little decor. Built once the whole town is
-- up, and sized so every prompt, seat and conversation spot (ours AND other services' stations) stays
-- inside with room to spare. Furniture that pokes into the smaller room makes it grow; things far
-- outside it are simply left behind the new walls. The outside of the building does not change.
---------------------------------------------------------------------
local shellsStarted = false
function Rooms.shellsStarted(): boolean
	return shellsStarted
end

local function promptPos(pp: Instance): (Vector3?, Instance?)
	local parent = pp.Parent
	if not parent then
		return nil, nil
	end
	if parent:IsA("BasePart") then
		return parent.Position, parent
	elseif parent:IsA("Attachment") then
		return parent.WorldPosition, parent.Parent
	elseif parent:IsA("Model") then
		return parent:GetPivot().Position, parent
	end
	return nil, nil
end

-- A part's box in the building's own space: x0, x1, y1 (top), z0, z1
local function localBounds(rcf: CFrame, p: BasePart)
	local rel = rcf:ToObjectSpace(p.CFrame)
	local h = p.Size / 2
	local X, Y, Z = rel.XVector, rel.YVector, rel.ZVector
	local ex = math.abs(X.X) * h.X + math.abs(Y.X) * h.Y + math.abs(Z.X) * h.Z
	local ey = math.abs(X.Y) * h.X + math.abs(Y.Y) * h.Y + math.abs(Z.Y) * h.Z
	local ez = math.abs(X.Z) * h.X + math.abs(Y.Z) * h.Y + math.abs(Z.Z) * h.Z
	local c = rel.Position
	return c.X - ex, c.X + ex, c.Y + ey, c.Z - ez, c.Z + ez
end

local function inCharacter(p: Instance): boolean
	local m = p:FindFirstAncestorWhichIsA("Model")
	return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end

-- Anchored parts inside a box of the building's own space (x0..x1, y0..y1, z0..z1), ignoring floors and walls
local function partsIn(b, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, ignore)
	local size = Vector3.new(math.max(0.2, x1 - x0), math.max(0.2, y1 - y0), math.max(0.2, z1 - z0))
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or { zoneFolder }
	local found = workspace:GetPartBoundsInBox(b.cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), size, params)
	local list = {}
	for _, p in ipairs(found) do
		if p.Anchored and p.Size.X < b.half.X * 1.6 and p.Size.Z < b.half.Z * 1.6 and not inCharacter(p) then
			table.insert(list, p)
		end
	end
	return list
end

local function noShadow(m)
	if typeof(m) == "Instance" then
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CastShadow = false
			end
		end
	end
	return m
end

local DECOR_COLORS = { Color3.fromRGB(86, 120, 160), Color3.fromRGB(70, 140, 130), Color3.fromRGB(120, 130, 150), Color3.fromRGB(96, 150, 104), Color3.fromRGB(150, 160, 175) }

-- A few cheap props per room: a waiting corner by the door, a low partition, corner plants, wall posters
local function decorate(key: string, b, must, shell: Model)
	local rcf, inner = b.cf, b.inner
	local X, front, back = inner.x, inner.front, inner.back
	local budget = RP.MaxDecorParts or 25
	local used = 0
	local function at(x: number, z: number, yaw: number?): CFrame
		return rcf * CFrame.new(x, 0.5, z) * CFrame.Angles(0, yaw or 0, 0)
	end
	-- is this floor area inside the room, away from every prompt and empty up to height y1?
	local function free(x0: number, x1: number, z0: number, z1: number, y1: number, wallMounted: boolean?): boolean
		if x0 < -X - 0.5 or x1 > X + 0.5 or z0 < front or z1 > back + 0.5 then
			return false
		end
		if not wallMounted then
			for _, m in ipairs(must) do
				if m[2] > x0 and m[1] < x1 and m[4] > z0 and m[3] < z1 then
					return false
				end
			end
		end
		return #partsIn(b, x0, x1, wallMounted and 4 or 0.6, y1, z0, z1, { zoneFolder, shell }) == 0
	end
	local function spend(n: number): boolean
		if used + n > budget then
			return false
		end
		used += n
		return true
	end
	local sides = { 1, -1 }
	if key:len() % 2 == 0 then -- not every room has its waiting corner on the same side
		sides = { -1, 1 }
	end
	-- 1) waiting corner near the door: rug + two sofas facing each other + a coffee table (12 parts)
	local clusterSide = nil
	if X >= 20 then
		for _, sx in ipairs(sides) do
			local cx, cz = sx * (X - 5.5), front + 6.5
			if free(cx - 4.6, cx + 4.6, cz - 5, cz + 5, 5) and spend(12) then
				K.rug(at(cx, cz), 9, 10, DECOR_COLORS[(key:len() % #DECOR_COLORS) + 1])
				local sofa = Color3.fromRGB(110, 118, 132)
				noShadow(K.couch(at(cx, cz - 2.8, PI), sofa))
				noShadow(K.couch(at(cx, cz + 2.8, 0), sofa))
				local t = box(folder, at(cx, cz) * CFrame.new(0, 0.8, 0), Vector3.new(4, 1.6, 1.8), DARKWOOD, Enum.Material.Wood, { CastShadow = false })
				t.Name = "CoffeeTable"
				clusterSide = sx
				break
			end
		end
	end
	-- 2) a low partition with a plant on the other front side (3 parts)
	if X >= 16 then
		for _, sx in ipairs(sides) do
			if sx ~= clusterSide then
				local px, zc = sx * (X - 7), front + 7
				local lo, hi = math.min(px, sx * (X - 1)), math.max(px, sx * (X - 1))
				if free(lo - 0.6, hi + 0.6, zc - 5.5, zc + 4.5, 5) and spend(3) then
					local part = box(folder, at(px, zc) * CFrame.new(0, 2.25, 0), Vector3.new(1, 4.5, 8), Color3.fromRGB(150, 158, 170), Enum.Material.Fabric, { CastShadow = false })
					part.Name = "Partition"
					noShadow(K.plant(at(sx * (X - 2.5), front + 3)))
				end
				break
			end
		end
	end
	-- 3) plants in the back corners (2 parts each)
	for _, sx in ipairs({ -1, 1 }) do
		local x, z = sx * (X - 2), back - 2
		if free(x - 1.6, x + 1.6, z - 1.6, z + 1.6, 4) and spend(2) then
			noShadow(K.plant(at(x, z)))
		end
	end
	-- 4) posters on the side walls, then the back wall (1 part each)
	local sideFace = inner.sideWalls and X or (b.half.X - 1.05)
	local backFace = inner.backWall and back or (b.half.Z - 1.05)
	local depth = back - front
	local n = 0
	for _, f in ipairs({ 0.45, 0.75 }) do
		for _, sx in ipairs({ -1, 1 }) do
			local z = front + depth * f
			local x = sx * (sideFace - 0.1)
			if free(math.min(x, sx * (sideFace - 0.7)), math.max(x, sx * (sideFace - 0.7)), z - 1.8, z + 1.8, 9, true) and spend(1) then
				n += 1
				local p = box(folder, at(x, z) * CFrame.new(0, 6, 0), Vector3.new(0.15, 4, 3), DECOR_COLORS[(n % #DECOR_COLORS) + 1], Enum.Material.SmoothPlastic, { CastShadow = false, CanCollide = false })
				p.Name = "Poster"
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		local x, z = sx * X * 0.5, backFace - 0.1
		if free(x - 2, x + 2, z - 0.6, z + 0.1, 9, true) and spend(1) then
			n += 1
			local p = box(folder, at(x, z) * CFrame.new(0, 6, 0), Vector3.new(3, 4, 0.15), DECOR_COLORS[(n % #DECOR_COLORS) + 1], Enum.Material.SmoothPlastic, { CastShadow = false, CanCollide = false })
			p.Name = "Poster"
		end
	end
end

local function buildShell(key: string)
	local b = Rooms.Buildings[key]
	if not b or b.shell or not roomPassOn(key) then
		return
	end
	local rcf, half = b.cf, b.half
	local T = RP.WallThickness or 1
	local edgeX, edgeZ = half.X - 1.1, half.Z - 1.1 -- just inside the outer walls
	local front = -edgeZ
	local minH = math.min(RP.MinHalfWidth or 12, edgeX)
	local M = RP.Margin or 3
	-- start small: single things were pulled to x*k and z*k - (1-k)*half.Z/2, so the old far wall lands at half.Z*(1.5k - 0.5)
	local X = math.clamp(half.X * RP.Scale, minH, edgeX)
	local back = math.clamp(half.Z * (1.5 * RP.Scale - 0.5), math.min(front + minH * 2, edgeZ), edgeZ)
	local roomTop = math.max(half.Y - 1.5, RP.CeilingHeight + 1)
	-- what must stay inside: every prompt (room spots and other services' stations), seat and conversation spot
	local must = {} -- { x0, x1, z0, z1, top }
	for _, sp in ipairs(CollectionService:GetTagged("RoomSpot")) do
		if sp:GetAttribute("GuideBuilding") == key then
			local pos = (sp:IsA("BasePart") and sp.Position) or (sp:IsA("Model") and sp:GetPivot().Position) or nil
			if pos then
				local r = rcf:PointToObjectSpace(pos)
				table.insert(must, { r.X - M, r.X + M, r.Z - M, r.Z + M, 0 })
			end
		end
	end
	for _, c in pairs(Rooms.ConvSpots) do
		for _, cf in ipairs({ c.stand, c.npc }) do
			if Rooms.buildingAt(cf.Position) == key then
				local r = rcf:PointToObjectSpace(cf.Position)
				table.insert(must, { r.X - M, r.X + M, r.Z - M, r.Z + M, 0 })
			end
		end
	end
	local opt = {}
	for _, p in ipairs(partsIn(b, -edgeX + 0.5, edgeX - 0.5, 0.55, roomTop, -edgeZ + 0.5, edgeZ - 0.5)) do
		local x0, x1, y1, z0, z1 = localBounds(rcf, p)
		if p:IsA("Seat") or p:FindFirstChildWhichIsA("ProximityPrompt") or p:FindFirstChildWhichIsA("ClickDetector") then
			table.insert(must, { x0 - M, x1 + M, z0 - M, z1 + M, y1 })
		else
			table.insert(opt, { x0, x1, z0, z1, y1 })
		end
	end
	local ceilY = 0.5 + RP.CeilingHeight
	for _, m in ipairs(must) do
		X = math.max(X, -m[1], m[2])
		back = math.max(back, m[4])
		ceilY = math.max(ceilY, m[5] + 0.3)
	end
	-- furniture that pokes into the room makes it grow (a few passes, since growing can catch more)
	local taken = {}
	for _ = 1, 6 do
		local grew = false
		for i, o in ipairs(opt) do
			if not taken[i] and o[2] > -X and o[1] < X and o[3] < back then
				taken[i] = true
				grew = true
				X = math.max(X, -o[1] + 1, o[2] + 1)
				back = math.max(back, o[4] + 1)
				ceilY = math.max(ceilY, o[5] + 0.3)
			end
		end
		if not grew then
			break
		end
	end
	X = math.min(X, edgeX)
	back = math.min(back, edgeZ)
	local sideWalls = X < edgeX - 0.5
	local backWall = back < edgeZ - 0.5
	local hasCeiling = ceilY < half.Y - 1
	local wallTop = hasCeiling and ceilY or half.Y
	-- the new walls copy the building's own wall colour (a ray to its back wall)
	local wallColor, wallMat = Color3.fromRGB(226, 226, 222), Enum.Material.Plaster
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { folder, zoneFolder }
	local hit = workspace:Raycast((rcf * CFrame.new(0, 5, 0)).Position, rcf.LookVector * -(half.Z + 2), rp)
	if hit and hit.Instance:GetAttribute("Role") == "wall" then
		wallColor, wallMat = hit.Instance.Color, hit.Instance.Material
	end
	local shell = Instance.new("Model")
	shell.Name = "RoomShell_" .. key
	shell.Parent = folder
	local depth = back - front
	local H = wallTop - 0.5
	local function wall(cf: CFrame, size: Vector3)
		local w = box(shell, rcf * cf, size, wallColor, wallMat, { CastShadow = false })
		w.Name = "ShellWall"
		w:SetAttribute("Role", "wall")
		return w
	end
	if sideWalls then
		for _, sx in ipairs({ -1, 1 }) do
			wall(CFrame.new(sx * (X + T / 2), 0.5 + H / 2, front + depth / 2), Vector3.new(T, H, depth))
		end
	end
	if backWall then
		wall(CFrame.new(0, 0.5 + H / 2, back + T / 2), Vector3.new(2 * X + 2 * T, H, T))
	end
	if hasCeiling then
		local c = box(shell, rcf * CFrame.new(0, ceilY + 0.25, front + (depth + T) / 2), Vector3.new(2 * X + 2 * T, 0.5, depth + T), Color3.fromRGB(236, 236, 232), Enum.Material.SmoothPlastic, { CastShadow = false })
		c.Name = "ShellCeiling"
	end
	b.shell = shell
	b.inner = { x = X, front = front, back = back, ceil = ceilY, sideWalls = sideWalls, backWall = backWall }
	lampGrid(rcf, -X, X, front, back, hasCeiling and (ceilY - 0.2) or Config.Rooms.LampHeight)
	b.lit = true
	if RP.ExtraDecor then
		local ok, err = pcall(decorate, key, b, must, shell)
		if not ok then
			warn("[Rooms] decor " .. key .. ": " .. tostring(err))
		end
	end
end

local function shellSafe(key: string)
	local ok, err = pcall(buildShell, key)
	if not ok then
		warn("[Rooms] shell " .. key .. ": " .. tostring(err))
	end
	local b = Rooms.Buildings[key]
	if b and not b.lit and roomPassOn(key) then -- whatever happened, the room still gets its lamps
		b.lit = true
		lampGrid(b.cf, -b.half.X, b.half.X, -b.half.Z, b.half.Z, Config.Rooms.LampHeight)
	end
end
Rooms.shellLater = function(key: string)
	task.delay(RP.ShellDelay or 3, shellSafe, key)
end

-- A prompt that shows up later outside a finished smaller room: take that room's inner walls away so it stays reachable
local function checkShell(pp: Instance)
	if not RP.Enabled or not pp:IsA("ProximityPrompt") then
		return
	end
	local pos, holder = promptPos(pp)
	if not pos or not holder or inCharacter(holder) then
		return
	end
	if holder:IsA("BasePart") and not holder.Anchored then -- walking NPCs don't count
		return
	end
	local key = Rooms.buildingAt(pos)
	local b = key and Rooms.Buildings[key]
	if not (b and b.shell and b.inner) then
		return
	end
	local r = b.cf:PointToObjectSpace(pos)
	if math.abs(r.X) > b.inner.x - 1 or r.Z > b.inner.back - 1 then
		for _, w in ipairs(b.shell:GetChildren()) do
			if w.Name == "ShellWall" then
				w:Destroy()
			end
		end
		b.inner.sideWalls, b.inner.backWall = false, false
		warn("[Rooms] " .. key .. ": a prompt was added outside the smaller room, so its inner walls were removed (" .. pp:GetFullName() .. ")")
	end
end

function Rooms.startGuide()
	for _, d in ipairs(workspace:GetDescendants()) do
		markPrompt(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			task.defer(markPrompt, d)
			task.defer(checkShell, d)
		end
	end)
	-- Dec 13 room pass: the smaller rooms go up once every service has placed its stations
	if RP.Enabled then
		shellsStarted = true
		task.delay(RP.ShellDelay or 3, function()
			for key in pairs(Rooms.Buildings) do
				shellSafe(key)
			end
		end)
	end
end

-- Which furnished building is this position in? (nil = outside)
function Rooms.buildingAt(pos: Vector3): string?
	for key, b in pairs(Rooms.Buildings) do
		local rel = b.cf:PointToObjectSpace(pos)
		if math.abs(rel.X) <= b.half.X and math.abs(rel.Z) <= b.half.Z and rel.Y > -5 and rel.Y < 40 then
			return key
		end
	end
	return nil
end

return Rooms
