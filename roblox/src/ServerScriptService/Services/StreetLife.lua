-- StreetLife (Dec 13, docs/vacation/GEMINI_MAP_UI.md (a) items 2 and 4): busier streets.
--   * Walkers (Config.StreetLife.Walkers): the server only publishes the sidewalk walking lines
--     (ReplicatedStorage.StreetLifeLanes, attributes L<n>A / L<n>B = Vector3), so they reach every phone even
--     with streaming on. The people themselves are client-only (Client/StreetWalkers.lua).
--   * Props (Config.StreetLife.Props): benches, bins, planters, vending machines (parody names), poster boards and
--     bus shelters on empty sidewalk spots and round the plaza edge. Built ONCE here, anchored, no shadows,
--     2-5 parts each. Every part is tagged "Styled" with a Role (trim / accent / nature), so each player's
--     Client/Style.lua restyles it for their look (realistic, toon, low-poly). Small pieces are named "...Decor"
--     or "Bush" and don't collide, so Low detail (Client/LowGraphics.lua) can hide them.
-- Both are OFF by default. Placement skips roads, the river, the plaza crossing, doors, prompts, spawns and
-- anything already standing there (a box overlap check), and stays inside Config.StreetLife.MaxProps.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local StreetLife = {}

local SL = Config.StreetLife or {}
local S = Config.Map.Scale
local function sp(v: Vector3): Vector3
	return Vector3.new(v.X * S, v.Y, v.Z * S)
end

-- the same road segments as WorldService (buildGround / dressStreets), in design studs
local SEGS = {
	{ Vector3.new(-237, 0, 0), 346, true },
	{ Vector3.new(237, 0, 0), 346, true },
	{ Vector3.new(0, 0, -237), 346, false },
	{ Vector3.new(0, 0, 237), 346, false },
	{ Vector3.new(-200, 0, -200), 400, false },
	{ Vector3.new(200, 0, -200), 400, false },
	{ Vector3.new(-200, 0, 200), 400, false },
	{ Vector3.new(200, 0, 200), 400, false },
}
local SIDEWALK_TOP = 0.5 -- sidewalks are 0.5 tall, sitting on y = 0
local PLAZA_TOP = 0.6

-- design position on a sidewalk that must stay free (the river bridge and the plaza crossing)
local function blocked(pos: Vector3): boolean
	local R = Config.Map.River
	if math.abs(pos.X - R.X) < R.Width / 2 + R.Width / 3 then
		return true
	end
	local skip = Config.Map.Street.SkipPlaza
	return math.abs(pos.X) < skip and math.abs(pos.Z) < skip
end

local function along(center: Vector3, alongX: boolean, a: number, side: number): Vector3
	return alongX and center + Vector3.new(a, 0, side) or center + Vector3.new(side, 0, a)
end

---------------------------------------------------------------------
-- 7. walker lanes (data only)
---------------------------------------------------------------------
local function publishLanes(): number
	local f = ReplicatedStorage:FindFirstChild("StreetLifeLanes")
	if not f then
		f = Instance.new("Folder")
		f.Name = "StreetLifeLanes"
	end
	local off = SL.LaneOffset or 14.8
	local minLen = SL.LaneMinLength or 40
	local n = 0
	for _, s in ipairs(SEGS) do
		local center, len, alongX = s[1], s[2], s[3]
		for _, sgn in ipairs({ -1, 1 }) do
			local first, last = nil, nil
			local function flush()
				if first and last and (last - first).Magnitude >= minLen then
					n += 1
					f:SetAttribute("L" .. n .. "A", sp(first) + Vector3.new(0, SIDEWALK_TOP, 0))
					f:SetAttribute("L" .. n .. "B", sp(last) + Vector3.new(0, SIDEWALK_TOP, 0))
				end
				first, last = nil, nil
			end
			local a = -len / 2 + 4
			while a <= len / 2 - 4 do
				local pos = along(center, alongX, a, sgn * off)
				if blocked(pos) then
					flush()
				else
					first = first or pos
					last = pos
				end
				a += 8
			end
			flush()
		end
	end
	f:SetAttribute("Count", n)
	f.Parent = ReplicatedStorage
	return n
end

---------------------------------------------------------------------
-- 8. street props
---------------------------------------------------------------------
local folder: Folder? = nil

-- colours: cool neutrals only (CLAUDE.md: the regular and smart looks have no warm colours)
local METAL = Color3.fromRGB(70, 74, 80)
local LIGHT = Color3.fromRGB(176, 180, 184)
local CONCRETE = Color3.fromRGB(165, 166, 164)
local SLATE = Color3.fromRGB(58, 74, 96)
local BIN = Color3.fromRGB(64, 84, 76)
local GLASS = Color3.fromRGB(170, 195, 210)
local LEAF = Color3.fromRGB(70, 135, 65)
local POSTER_BG = Color3.fromRGB(30, 36, 48)

local function piece(m: Model, name: string, cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material, role: string, extra: { [string]: any }?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	p.Size = size
	p.Color = color
	p.Material = mat
	for k, v in pairs(extra or {}) do
		(p :: any)[k] = v
	end
	p:SetAttribute("Role", role)
	CollectionService:AddTag(p, "Styled")
	p.Parent = m
	return p
end

-- vertical cylinder standing at cf (cf = its centre)
local function cyl(m: Model, name: string, cf: CFrame, height: number, d: number, color: Color3, mat: Enum.Material, role: string, extra: { [string]: any }?): BasePart
	local e = extra or {}
	e.Shape = Enum.PartType.Cylinder
	return piece(m, name, cf * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(height, d, d), color, mat, role, e)
end

local function label(part: BasePart, text: string, face: Enum.NormalId)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0.3
	sg.MaxDistance = 80
	sg.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = POSTER_BG
	l.BackgroundTransparency = 0
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.Text = text
	l:SetAttribute("BaseText", text)
	CollectionService:AddTag(l, "Sign") -- Style.lua gives it the look's sign font (and scrambles it at a low brain)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = l
	l.Parent = sg
end

local function newModel(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("StreetLife", true)
	return m
end

local B = {} -- builders: cf = on the ground, front facing -Z (towards the road / plaza centre); return model, footprint
function B.bench(cf: CFrame): (Model, Vector3)
	local m = newModel("StreetBench")
	piece(m, "BenchSeat", cf * CFrame.new(0, 1.6, 0), Vector3.new(6, 0.35, 1.8), LIGHT, Enum.Material.Metal, "trim")
	piece(m, "BenchBack", cf * CFrame.new(0, 2.6, 0.85), Vector3.new(6, 1.2, 0.25), LIGHT, Enum.Material.Metal, "trim")
	for _, x in ipairs({ -2.6, 2.6 }) do
		piece(m, "BenchLeg", cf * CFrame.new(x, 0.75, 0.1), Vector3.new(0.35, 1.5, 1.7), METAL, Enum.Material.Metal, "trim")
	end
	return m, Vector3.new(6, 3.3, 2)
end

function B.bin(cf: CFrame): (Model, Vector3)
	local m = newModel("TrashCan")
	cyl(m, "TrashCanBody", cf * CFrame.new(0, 1.5, 0), 3, 2, BIN, Enum.Material.Metal, "accent")
	cyl(m, "TrashCanLid", cf * CFrame.new(0, 3.12, 0), 0.25, 2.2, METAL, Enum.Material.Metal, "trim")
	piece(m, "TrashCanDecor", cf * CFrame.new(0, 2.2, -1.02), Vector3.new(0.9, 0.5, 0.05), LIGHT, Enum.Material.SmoothPlastic, "trim", { CanCollide = false })
	return m, Vector3.new(2.2, 3.3, 2.2)
end

function B.planter(cf: CFrame): (Model, Vector3)
	local m = newModel("StreetPlanter")
	piece(m, "PlanterBox", cf * CFrame.new(0, 0.8, 0), Vector3.new(4, 1.6, 4), CONCRETE, Enum.Material.Concrete, "trim")
	piece(m, "Bush", cf * CFrame.new(0, 2.6, 0), Vector3.new(3.4, 3.4, 3.4), LEAF, Enum.Material.LeafyGrass, "nature", { Shape = Enum.PartType.Ball, CanCollide = false })
	return m, Vector3.new(4, 4.3, 4)
end

function B.vending(cf: CFrame, i: number): (Model, Vector3)
	local m = newModel("VendingMachine")
	local names = Content.StreetLife.Vending
	piece(m, "VendingBody", cf * CFrame.new(0, 3.5, 0), Vector3.new(4, 7, 3), SLATE, Enum.Material.Metal, "accent")
	piece(m, "VendingGlass", cf * CFrame.new(-0.4, 3.8, -1.53), Vector3.new(2.8, 4.6, 0.08), GLASS, Enum.Material.Glass, "accent", { Transparency = 0.45, CanCollide = false })
	piece(m, "VendingSlotDecor", cf * CFrame.new(1.45, 3.8, -1.53), Vector3.new(0.6, 1.6, 0.08), METAL, Enum.Material.SmoothPlastic, "trim", { CanCollide = false })
	local top = piece(m, "VendingSign", cf * CFrame.new(0, 6.6, -1.6), Vector3.new(3.8, 0.9, 0.2), METAL, Enum.Material.SmoothPlastic, "trim", { CanCollide = false })
	label(top, names[((i - 1) % #names) + 1], Enum.NormalId.Front)
	return m, Vector3.new(4, 7, 3.4)
end

function B.poster(cf: CFrame, i: number): (Model, Vector3)
	local m = newModel("PosterBoard")
	local list = Content.StreetLife.Posters
	for _, x in ipairs({ -1.6, 1.6 }) do
		piece(m, "PosterDecorPost", cf * CFrame.new(x, 2.75, 0), Vector3.new(0.25, 5.5, 0.25), METAL, Enum.Material.Metal, "trim", { CanCollide = false })
	end
	local board = piece(m, "PosterDecor", cf * CFrame.new(0, 3.4, 0), Vector3.new(3.4, 4.2, 0.2), LIGHT, Enum.Material.SmoothPlastic, "trim", { CanCollide = false })
	local text = list[((i - 1) % #list) + 1]
	label(board, text, Enum.NormalId.Front)
	label(board, list[(i % #list) + 1], Enum.NormalId.Back)
	return m, Vector3.new(3.6, 5.5, 0.6)
end

function B.shelter(cf: CFrame): (Model, Vector3)
	local m = newModel("BusShelter")
	local roof = piece(m, "ShelterRoof", cf * CFrame.new(0, 7.6, 0.2), Vector3.new(9, 0.8, 3.6), METAL, Enum.Material.Metal, "trim")
	label(roof, Content.StreetLife.BusStop, Enum.NormalId.Front)
	piece(m, "ShelterBack", cf * CFrame.new(0, 4, 1.6), Vector3.new(8.4, 6, 0.2), GLASS, Enum.Material.Glass, "accent", { Transparency = 0.5 })
	for _, x in ipairs({ -4.2, 4.2 }) do
		piece(m, "ShelterPost", cf * CFrame.new(x, 3.6, 1.6), Vector3.new(0.4, 7.2, 0.4), METAL, Enum.Material.Metal, "trim")
	end
	piece(m, "ShelterSeat", cf * CFrame.new(0, 1.6, 1.0), Vector3.new(6, 0.35, 1.1), LIGHT, Enum.Material.Metal, "trim")
	return m, Vector3.new(9, 8, 3.8)
end

-- things to keep clear of, gathered once just before placing
local avoid = { prompts = {}, doors = {}, spawns = {}, placed = {} }

local function gather()
	avoid = { prompts = {}, doors = {}, spawns = {}, placed = {} }
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			local p = d.Parent
			if p and p:IsA("BasePart") then
				table.insert(avoid.prompts, p.Position)
			elseif p and p:IsA("Attachment") then
				table.insert(avoid.prompts, p.WorldPosition)
			end
		elseif d:IsA("SpawnLocation") then
			table.insert(avoid.spawns, d.Position)
		elseif d:IsA("Model") and d:GetAttribute("Building") then
			local bf, bs = d:GetAttribute("BFrame"), d:GetAttribute("BSize")
			if typeof(bf) == "CFrame" and typeof(bs) == "Vector3" then
				local door = (bf :: CFrame) * CFrame.new(0, 0, -(bs :: Vector3).Z / 2)
				table.insert(avoid.doors, { pos = door.Position, r = (tonumber(d:GetAttribute("BDoor")) or 16) / 2 })
			end
		end
	end
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function clear(cf: CFrame, size: Vector3): boolean
	local pos = cf.Position
	local reach = math.max(size.X, size.Z) / 2
	for _, p in ipairs(avoid.prompts) do
		if flat(p, pos) < (SL.PromptClear or 8) + reach and math.abs(p.Y - pos.Y) < 12 then
			return false
		end
	end
	for _, d in ipairs(avoid.doors) do
		if flat(d.pos, pos) < d.r + (SL.DoorClear or 6) + reach then
			return false
		end
	end
	for _, s in ipairs(avoid.spawns) do
		if flat(s, pos) < 12 then
			return false
		end
	end
	for _, q in ipairs(avoid.placed) do
		if flat(q, pos) < 5 + reach then
			return false
		end
	end
	-- anything already standing there (the box starts 0.5 above the ground, so floors, roads and sidewalks don't count)
	local m = (SL.ClearRadius or 1.5) * 2
	local hits = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 0.5 + size.Y / 2, 0), size + Vector3.new(m, 0, m), params)
	for _, h in ipairs(hits) do
		local trigger = h.Transparency >= 0.99 and not h.CanCollide -- invisible zones and triggers
		local person = h.Parent ~= nil and Players:GetPlayerFromCharacter(h.Parent) ~= nil -- a player standing there right now
		if not trigger and not person and h ~= workspace.Terrain then
			return false
		end
	end
	return true
end

local KINDS = { "bench", "bin", "vending", "planter", "poster", "bin", "planter" }
local PLAZA_KINDS = { "planter", "bench", "bin", "planter", "poster", "bench" }

local function buildProps(): number
	gather()
	folder = Instance.new("Folder")
	folder.Name = "StreetProps"
	params.FilterDescendantsInstances = { folder :: Folder, workspace.Terrain }
	folder.Parent = workspace
	local max = SL.MaxProps or 150
	local n = 0
	local counter = 0
	local function try(kind: string, cf: CFrame): boolean
		if n >= max then
			return false
		end
		counter += 1
		local m, size
		if kind == "vending" then
			m, size = B.vending(cf, counter)
		elseif kind == "poster" then
			m, size = B.poster(cf, counter)
		else
			m, size = (B :: any)[kind](cf)
		end
		if clear(cf, size) then
			m.Parent = folder
			table.insert(avoid.placed, cf.Position)
			n += 1
			return true
		end
		m:Destroy()
		return false
	end

	-- 1. the plaza edge (seen first): planters, benches and bins facing the middle, leaving the road mouths open
	local E = SL.PlazaEdge or 64
	local step = SL.PlazaStep or 18
	local k = 0
	for _, edge in ipairs({
		{ Vector3.new(0, 0, 1), 0 },
		{ Vector3.new(0, 0, -1), math.pi },
		{ Vector3.new(1, 0, 0), math.pi / 2 },
		{ Vector3.new(-1, 0, 0), -math.pi / 2 },
	}) do
		local normal, yaw = edge[1], edge[2]
		local t = -E + step / 2
		while t <= E - step / 2 do
			if math.abs(t) > 24 then -- the road mouths
				local d = normal * E + Vector3.new(normal.Z, 0, normal.X) * t
				k += 1
				local cf = CFrame.new(sp(d) + Vector3.new(0, PLAZA_TOP, 0)) * CFrame.Angles(0, yaw, 0)
				try(PLAZA_KINDS[(k % #PLAZA_KINDS) + 1], cf)
			end
			t += step
		end
	end

	-- 2. along every sidewalk, between the street lamps (every 60 from the segment start) and the street
	-- dressing (15, 45, 75...): one bus shelter per road segment, then a mix of the rest
	local off = SL.PropOffset or 19.5
	local first = SL.PropFirst or 30
	local pstep = SL.PropStep or 60
	for si, s in ipairs(SEGS) do
		local center, len, alongX = s[1], s[2], s[3]
		local slots = {}
		local a = -len / 2 + first
		while a < len / 2 - 5 do
			table.insert(slots, a)
			a += pstep
		end
		local mid = math.max(1, math.ceil(#slots / 2))
		for idx, a2 in ipairs(slots) do
			for _, sgn in ipairs({ -1, 1 }) do
				local pos = along(center, alongX, a2, sgn * off)
				if not blocked(pos) then
					local faceRoad = alongX and (sgn > 0 and 0 or math.pi) or (sgn > 0 and math.pi / 2 or -math.pi / 2)
					local cf = CFrame.new(sp(pos) + Vector3.new(0, SIDEWALK_TOP, 0)) * CFrame.Angles(0, faceRoad, 0)
					local shelterSide = (si % 2 == 0) and 1 or -1
					local kind = KINDS[((idx + si * 3 + (sgn > 0 and 2 or 0)) % #KINDS) + 1]
					if idx == mid and sgn == shelterSide then
						if not try("shelter", cf) then
							try(kind, cf)
						end
					else
						try(kind, cf)
					end
				end
			end
		end
	end
	print("[StreetLife] placed " .. n .. " street props")
	return n
end

function StreetLife.build()
	if SL.Walkers then
		local ok, res = pcall(publishLanes)
		if not ok then
			warn("[StreetLife] lanes: " .. tostring(res))
		end
	end
	if SL.Props then
		task.delay(SL.BuildDelay or 8, function()
			local ok, res = pcall(buildProps)
			if not ok then
				warn("[StreetLife] props: " .. tostring(res))
			end
		end)
	end
end

return StreetLife
