-- StreetWalkers (Dec 13, docs/vacation/GEMINI_MAP_UI.md (a) item 2): a few townspeople walking on the
-- sidewalks, on YOUR screen only (no server parts, no physics, no Humanoids). Behind Config.StreetLife.Walkers.
--   * Each walker is a blocky R6-style dummy: 6 anchored parts, no collision, no shadow, no touch, no queries
--     (so the camera and clicks go straight through them).
--   * They walk back and forth along the sidewalk lines the server publishes (ReplicatedStorage.StreetLifeLanes,
--     see Services/StreetLife.lua), moved by CFrame with a simple walk swing and bob.
--   * Only walkers near the camera move (Config.StreetLife.UpdateRadius); one that ends up too far away is put
--     back on a sidewalk near you (out of the way of the camera), so the few walkers are always where you are.
--   * How many: WalkersMax normally, WalkersLow in Low detail, none with Effects at 0 or Reduced Motion.
-- Neutral clothes (greys, navy, denim), kid-friendly. Tagged "Styled" with Role "prop", so Style.lua leaves
-- their own colours alone (like the town's furniture props).

local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)
local LowGraphics = require(script.Parent.LowGraphics)

local SL = Config.StreetLife or {}
local StreetWalkers = {}

local SKIN = {
	Color3.fromRGB(255, 224, 196),
	Color3.fromRGB(234, 192, 158),
	Color3.fromRGB(198, 148, 110),
	Color3.fromRGB(150, 104, 74),
	Color3.fromRGB(104, 70, 50),
}
local SHIRT = {
	Color3.fromRGB(120, 124, 130),
	Color3.fromRGB(45, 55, 80),
	Color3.fromRGB(220, 222, 225),
	Color3.fromRGB(62, 64, 70),
	Color3.fromRGB(92, 104, 120),
	Color3.fromRGB(96, 104, 92),
	Color3.fromRGB(150, 170, 190),
}
local PANTS = {
	Color3.fromRGB(50, 52, 58),
	Color3.fromRGB(62, 78, 104),
	Color3.fromRGB(32, 32, 36),
	Color3.fromRGB(130, 132, 128),
}

local lanes = {} -- { a = Vector3, b = Vector3, len = number, dir = Vector3 }
local walkers = {}
local folder: Folder? = nil
local wanted = 0

local function pickFrom(list)
	return list[math.random(1, #list)]
end

local function newPart(model: Model, name: string, size: Vector3, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p:SetAttribute("Role", "prop")
	CollectionService:AddTag(p, "Styled")
	p.Parent = model
	return p
end

local function makeWalker(i: number)
	local m = Instance.new("Model")
	m.Name = "StreetWalker" .. i
	local skin, shirt, pants = pickFrom(SKIN), pickFrom(SHIRT), pickFrom(PANTS)
	local head = newPart(m, "Head", Vector3.new(2, 1, 1), skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	local w = {
		model = m,
		parts = {
			newPart(m, "Torso", Vector3.new(2, 2, 1), shirt),
			head,
			newPart(m, "LeftArm", Vector3.new(1, 2, 1), skin),
			newPart(m, "RightArm", Vector3.new(1, 2, 1), skin),
			newPart(m, "LeftLeg", Vector3.new(1, 2, 1), pants),
			newPart(m, "RightLeg", Vector3.new(1, 2, 1), pants),
		},
		lane = nil,
		t = 0,
		sign = 1,
		side = 0,
		speed = math.random() * ((SL.Speed and SL.Speed[2] or 6.5) - (SL.Speed and SL.Speed[1] or 4.5)) + (SL.Speed and SL.Speed[1] or 4.5),
		phase = math.random() * math.pi * 2,
		active = false,
	}
	return w
end

local function laneAt(lane, t: number, side: number): Vector3
	local right = Vector3.new(-lane.dir.Z, 0, lane.dir.X)
	return lane.a + lane.dir * t + right * side
end

-- put a walker on a sidewalk near the camera, but not right in front of it; false if there's no good spot
local function place(w, camPos: Vector3, camLook: Vector3): boolean
	local radius = SL.UpdateRadius or 150
	local minDist = SL.SpawnMinDist or 45
	local near = {}
	for _, lane in ipairs(lanes) do
		local t = math.clamp((camPos - lane.a):Dot(lane.dir), 0, lane.len)
		local closest = lane.a + lane.dir * t
		if (Vector2.new(closest.X - camPos.X, closest.Z - camPos.Z)).Magnitude < radius * 0.85 then
			table.insert(near, { lane = lane, t = t })
		end
	end
	if #near == 0 then
		return false
	end
	for _ = 1, 12 do
		local pick = near[math.random(1, #near)]
		local t = math.clamp(pick.t + (math.random() * 2 - 1) * radius * 0.8, 0, pick.lane.len)
		local pos = laneAt(pick.lane, t, 0)
		local flatTo = Vector3.new(pos.X - camPos.X, 0, pos.Z - camPos.Z)
		local d = flatTo.Magnitude
		local inFront = d > 0 and flatTo.Unit:Dot(Vector3.new(camLook.X, 0, camLook.Z).Unit) > 0.5 and d < radius * 0.6
		if d >= minDist and d < radius * 0.9 and not inFront then
			w.lane = pick.lane
			w.t = t
			w.sign = math.random() < 0.5 and -1 or 1
			w.side = (math.random() * 2 - 1) * 0.3
			return true
		end
	end
	return false
end

local function show(w, on: boolean)
	if w.active == on then
		return
	end
	w.active = on
	w.model.Parent = on and folder or nil
end

local function poseInto(w, partsOut, cfsOut)
	local lane = w.lane
	local pos = laneAt(lane, w.t, w.side)
	local fwd = lane.dir * w.sign
	local swing = math.sin(w.phase) * 0.6
	local bob = math.abs(math.sin(w.phase)) * 0.12
	-- hip = top of the legs, 2 studs above the sidewalk
	local hip = CFrame.lookAt(pos + Vector3.new(0, 2 + bob, 0), pos + Vector3.new(0, 2 + bob, 0) + fwd)
	local p = w.parts
	local cfs = {
		hip * CFrame.new(0, 1, 0), -- torso
		hip * CFrame.new(0, 2.5, 0), -- head
		hip * CFrame.new(-1.5, 2, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -1, 0), -- left arm
		hip * CFrame.new(1.5, 2, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -1, 0), -- right arm
		hip * CFrame.new(-0.5, 0, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -1, 0), -- left leg
		hip * CFrame.new(0.5, 0, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -1, 0), -- right leg
	}
	for i = 1, 6 do
		table.insert(partsOut, p[i])
		table.insert(cfsOut, cfs[i])
	end
end

local function countWanted(): number
	if not SL.Walkers or #lanes == 0 then
		return 0
	end
	if UI.reducedMotion() or UI.effects() <= 0 then
		return 0
	end
	if LowGraphics.isOn() then
		return SL.WalkersLow or 3
	end
	return SL.WalkersMax or 8
end

local function readLanes(f: Instance)
	lanes = {}
	local n = tonumber(f:GetAttribute("Count")) or 0
	for i = 1, n do
		local a, b = f:GetAttribute("L" .. i .. "A"), f:GetAttribute("L" .. i .. "B")
		if typeof(a) == "Vector3" and typeof(b) == "Vector3" and (b - a).Magnitude > 1 then
			table.insert(lanes, { a = a, b = b, len = (b - a).Magnitude, dir = (b - a).Unit })
		end
	end
end

local function start()
	local f = ReplicatedStorage:WaitForChild("StreetLifeLanes", 60)
	if not f then
		return
	end
	readLanes(f)
	if #lanes == 0 then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "StreetWalkers"
	folder.Parent = workspace
	local max = math.max(SL.WalkersMax or 8, SL.WalkersLow or 3)
	for i = 1, max do
		walkers[i] = makeWalker(i)
	end
	local recheck = 0
	local radius = SL.UpdateRadius or 150
	RunService.Heartbeat:Connect(function(dt)
		recheck -= dt
		if recheck <= 0 then
			recheck = 2
			wanted = countWanted()
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local camPos, camLook = cam.CFrame.Position, cam.CFrame.LookVector
		local partsOut, cfsOut = {}, {}
		for i, w in ipairs(walkers) do
			if i > wanted then
				show(w, false)
				w.lane = nil
			else
				if w.lane then
					local here = laneAt(w.lane, w.t, w.side)
					if (Vector2.new(here.X - camPos.X, here.Z - camPos.Z)).Magnitude > radius then
						w.lane = nil -- too far: put it back on a sidewalk near the camera
						show(w, false)
					end
				end
				if not w.lane then
					if place(w, camPos, camLook) then
						show(w, true)
					end
				end
				if w.lane and w.active then
					w.t += w.speed * w.sign * dt
					if w.t >= w.lane.len then
						w.t, w.sign = w.lane.len, -1 -- turn around at the end of the sidewalk
					elseif w.t <= 0 then
						w.t, w.sign = 0, 1
					end
					w.phase += dt * w.speed * 1.3
					poseInto(w, partsOut, cfsOut)
				end
			end
		end
		if #partsOut > 0 then
			workspace:BulkMoveTo(partsOut, cfsOut, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

if SL.Walkers then
	task.spawn(function()
		local ok, err = pcall(start)
		if not ok then
			warn("[StreetWalkers] " .. tostring(err))
		end
	end)
end

function StreetWalkers.count(): number
	local n = 0
	for _, w in ipairs(walkers) do
		if w.active then
			n += 1
		end
	end
	return n
end

return StreetWalkers
