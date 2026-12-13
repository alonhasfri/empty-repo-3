-- BuildingShapes (batch 3, user: "the whole map changes"): buildings change SHAPE with your brain, not only
-- colour. The walls, doors, floors and paths never move (so nothing breaks); each look adds its own top and
-- details on YOUR screen only (parts under the camera, so AutoTexture and other players aren't affected):
--   future    (really smart)  a tall glass tower on top, neon rings, an antenna with a blinking light
--   realistic (smart+)        a modern set-back top floor with a glass band, a cornice and rooftop units
--   textured  (smart)         a stone cornice and a chimney
--   storybook (regular)       the cozy town as built (pitched roofs)
--   toon      (dumb)          a giant crooked cartoon roof that comes down low (squat and wonky), a bendy chimney
--   lowpoly   (really dumb)   a sagging tin roof, boarded-up windows and a patch: a broken-down shack
-- Low detail mode: nothing extra. Called by Style.apply whenever the look changes.

local Players = game:GetService("Players")

local BuildingShapes = {}
local player = Players.LocalPlayer
local folder: Folder? = nil
local current: string? = nil
local C = Color3.fromRGB

local function part(parent, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame, p.Size, p.Color = cf, size, color
	p.Material = material or Enum.Material.SmoothPlastic
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function wedge(parent, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?)
	local w = Instance.new("WedgePart")
	w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
	w.CFrame, w.Size, w.Color = cf, size, color
	w.Material = material or Enum.Material.SmoothPlastic
	w.Parent = parent
	return w
end

local function buildings()
	local town = workspace:FindFirstChild("Town")
	local list = {}
	for _, m in ipairs(town and town:GetChildren() or {}) do
		if m:GetAttribute("Building") and m:GetAttribute("BFrame") and m:GetAttribute("BSize") then
			table.insert(list, m)
		end
	end
	return list
end

-- the real pitched roof hides in looks that bring their own top
local function showGables(show: boolean)
	for _, m in ipairs(buildings()) do
		for _, g in ipairs(m:GetChildren()) do
			if g.Name == "Gable" and g:IsA("BasePart") then
				g.LocalTransparencyModifier = show and 0 or 1
			end
		end
	end
end

local DRESS = {}

function DRESS.future(f, cf: CFrame, s: Vector3, i: number)
	local w, h, d = s.X, s.Y, s.Z
	local tall = math.clamp(h * 1.3, 24, 70) + (i % 3) * 8
	local base = cf * CFrame.new(0, h + 1.2, 0)
	part(f, base * CFrame.new(0, tall / 2, 0), Vector3.new(w * 0.62, tall, d * 0.62), C(70, 120, 170), Enum.Material.SmoothPlastic, { Reflectance = 0.45 })
	for k = 1, 3 do
		part(f, base * CFrame.new(0, tall * k / 3, 0), Vector3.new(w * 0.66, 0.5, d * 0.66), C(80, 240, 255), Enum.Material.Neon)
	end
	part(f, base * CFrame.new(0, tall + 4, 0), Vector3.new(0.4, 8, 0.4), C(200, 200, 210), Enum.Material.Metal)
	local blink = part(f, base * CFrame.new(0, tall + 8.3, 0), Vector3.new(0.9, 0.9, 0.9), C(255, 60, 80), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	blink.Name = "Blink"
end

function DRESS.realistic(f, cf: CFrame, s: Vector3)
	local w, h, d = s.X, s.Y, s.Z
	local base = cf * CFrame.new(0, h + 1.2, 0)
	part(f, base * CFrame.new(0, 4, 1), Vector3.new(w * 0.8, 8, d * 0.72), C(215, 210, 200), Enum.Material.Concrete)
	part(f, base * CFrame.new(0, 4.5, 1 - d * 0.36 - 0.05), Vector3.new(w * 0.76, 3, 0.2), C(90, 130, 160), Enum.Material.Glass, { Reflectance = 0.25 })
	part(f, base * CFrame.new(0, 8.3, 1), Vector3.new(w * 0.84, 0.6, d * 0.76), C(70, 70, 75), Enum.Material.Concrete)
	for k = -1, 1, 2 do
		part(f, base * CFrame.new(k * w * 0.25, 9.6, 2), Vector3.new(3, 2, 3), C(160, 165, 170), Enum.Material.Metal)
	end
end

function DRESS.textured(f, cf: CFrame, s: Vector3)
	local w, h, d = s.X, s.Y, s.Z
	part(f, cf * CFrame.new(0, h + 1.6, -d / 2 - 0.4), Vector3.new(w + 2, 1.2, 1.2), C(225, 215, 195), Enum.Material.Limestone)
	part(f, cf * CFrame.new(w * 0.3, h + 4, d * 0.15), Vector3.new(2.4, 8, 2.4), C(150, 80, 60), Enum.Material.Brick)
	part(f, cf * CFrame.new(w * 0.3, h + 8.2, d * 0.15), Vector3.new(3, 0.5, 3), C(90, 85, 80), Enum.Material.Slate)
end

function DRESS.toon(f, cf: CFrame, s: Vector3, i: number)
	local w, h, d = s.X, s.Y, s.Z
	local colors = { C(255, 80, 120), C(90, 170, 255), C(255, 190, 40), C(120, 220, 90), C(190, 110, 255) }
	local roofC = colors[(i % #colors) + 1]
	local tilt = math.rad(((i % 2 == 0) and 1 or -1) * 6)
	local rise = math.clamp(d * 0.5, 10, 22)
	local top = cf * CFrame.new(0, h + 0.6, 0) * CFrame.Angles(0, 0, tilt)
	for _, back in ipairs({ false, true }) do
		wedge(f, top * CFrame.new(0, rise / 2, back and d / 4 + 1 or -d / 4 - 1) * CFrame.Angles(0, back and math.pi or 0, 0), Vector3.new(w + 6, rise, d / 2 + 2), roofC)
	end
	-- (nothing below the roofline: some rooms are bigger inside than the shell, so low parts would poke in)
	-- bendy chimney
	local ch = top * CFrame.new(w * 0.25, rise * 0.7, d * 0.1)
	for k = 0, 2 do
		ch = ch * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(12))
		part(f, ch, Vector3.new(2.4, 2.4, 2.4), C(240, 240, 240))
	end
end

function DRESS.lowpoly(f, cf: CFrame, s: Vector3, i: number)
	local w, h, d = s.X, s.Y, s.Z
	-- sagging tin roof
	local sag = cf * CFrame.new(0, h + 2.6, 0) * CFrame.Angles(math.rad(((i % 2 == 0) and 1 or -1) * 2), 0, math.rad(1.5)) -- shallow: never dips into a room
	part(f, sag, Vector3.new(w + 2, 0.4, d + 2), C(150, 150, 140), Enum.Material.CorrodedMetal)
	part(f, sag * CFrame.new(w * 0.2, 0.3, -d * 0.1), Vector3.new(w * 0.3, 0.3, d * 0.35), C(120, 100, 80), Enum.Material.CorrodedMetal)
	-- (only above the roofline: some rooms are bigger inside than the shell)
	-- a blue tarp tied over a hole
	part(f, sag * CFrame.new(-w * 0.2, 0.35, d * 0.15), Vector3.new(w * 0.35, 0.2, d * 0.3), C(60, 110, 200), Enum.Material.Fabric)
	-- a bent TV antenna and a broken chimney
	local ant = cf * CFrame.new(w * 0.3, h + 4, -d * 0.2) * CFrame.Angles(0, 0, math.rad(15))
	part(f, ant, Vector3.new(0.3, 5, 0.3), C(120, 120, 120), Enum.Material.Metal)
	part(f, ant * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(80)), Vector3.new(0.25, 4, 0.25), C(120, 120, 120), Enum.Material.Metal)
	part(f, cf * CFrame.new(-w * 0.3, h + 3, -d * 0.1) * CFrame.Angles(math.rad(10), 0, math.rad(-8)), Vector3.new(2.2, 4, 2.2), C(120, 90, 80), Enum.Material.Brick)
end

local blinkThread = nil
local buildId = 0

local function startBlink(styleName: string)
	if styleName == "future" and not blinkThread then
		blinkThread = task.spawn(function()
			while folder and current == "future" do
				for _, b in ipairs(folder:GetChildren()) do
					if b.Name == "Blink" then
						b.Transparency = b.Transparency == 0 and 0.8 or 0
					end
				end
				task.wait(0.8)
			end
			blinkThread = nil
		end)
	end
end

-- vacation checks (SmoothRestyle): the new tops are built a few buildings per frame in a hidden folder, then
-- swapped in all at once (the old tops stay until then, so no bare roofs in between). A newer look (step()
-- returns false, or another call) throws the half-built folder away.
local function applySmooth(styleName: string, low: boolean, step: () -> boolean)
	local key = low and "low" or styleName
	buildId += 1
	local my = buildId
	if key == current then
		return
	end
	local dress = not low and DRESS[styleName] or nil
	local f = nil
	if dress then
		f = Instance.new("Folder")
		f.Name = "BuildingShapes"
		for i, m in ipairs(buildings()) do
			if my ~= buildId or not step() then
				f:Destroy()
				return
			end
			if m.Parent then
				local ok, err = pcall(dress, f, m:GetAttribute("BFrame"), m:GetAttribute("BSize"), i)
				if not ok then
					warn("[BuildingShapes] " .. m.Name .. ": " .. tostring(err))
				end
			end
		end
		if my ~= buildId then
			f:Destroy()
			return
		end
	end
	current = key
	if folder then
		folder:Destroy()
		folder = nil
	end
	showGables(dress == nil or styleName == "textured")
	if f then
		folder = f
		f.Parent = workspace.CurrentCamera
		startBlink(styleName)
	end
end

function BuildingShapes.apply(styleName: string, low: boolean, step: (() -> boolean)?)
	if step then
		applySmooth(styleName, low, step)
		return
	end
	buildId += 1 -- (an unfinished smooth build stops)
	local key = low and "low" or styleName
	if key == current then
		return
	end
	current = key
	if folder then
		folder:Destroy()
		folder = nil
	end
	local dress = not low and DRESS[styleName] or nil
	showGables(dress == nil or styleName == "textured")
	if not dress then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "BuildingShapes"
	for i, m in ipairs(buildings()) do
		local ok, err = pcall(dress, folder, m:GetAttribute("BFrame"), m:GetAttribute("BSize"), i)
		if not ok then
			warn("[BuildingShapes] " .. m.Name .. ": " .. tostring(err))
		end
	end
	folder.Parent = workspace.CurrentCamera
	startBlink(styleName)
end

-- vacation checks: STREAMING. With streaming on, far buildings load later (and the look above was built only
-- for the ones loaded at that moment). When a building or a roof gable loads, give it the current look's top
-- (unless the current tops already cover it) and hide its gable if the look hides gables. No-op when off.
do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Streaming = require(ReplicatedStorage.Shared.Streaming)
	local CELL = 32
	local index, indexFor = nil, nil -- a coarse grid of the current tops' positions: [cellKey] = { Vector3 }

	local function cellKey(x: number, z: number): string
		return math.floor(x / CELL) .. "," .. math.floor(z / CELL)
	end
	local function addToIndex(p: Instance)
		if p:IsA("BasePart") then
			local k = cellKey(p.Position.X, p.Position.Z)
			index[k] = index[k] or {}
			table.insert(index[k], p.Position)
		end
	end
	local function covered(cf: CFrame, s: Vector3): boolean
		if indexFor ~= folder then
			index, indexFor = {}, folder
			for _, p in ipairs(folder and folder:GetDescendants() or {}) do
				addToIndex(p)
			end
		end
		local r = math.max(s.X, s.Z) / 2
		local c = cf.Position
		for cx = math.floor((c.X - r) / CELL), math.floor((c.X + r) / CELL) do
			for cz = math.floor((c.Z - r) / CELL), math.floor((c.Z + r) / CELL) do
				for _, pos in ipairs(index[cx .. "," .. cz] or {}) do
					local lp = cf:PointToObjectSpace(pos)
					if math.abs(lp.X) <= s.X / 2 + 1 and math.abs(lp.Z) <= s.Z / 2 + 1 and lp.Y >= s.Y then
						return true
					end
				end
			end
		end
		return false
	end
	local function hideGables(): boolean
		if current == nil or current == "low" then
			return false
		end
		return DRESS[current] ~= nil and current ~= "textured"
	end
	local function onBuilding(m: Instance)
		local cf, s = m:GetAttribute("BFrame"), m:GetAttribute("BSize")
		if not m.Parent or not m:GetAttribute("Building") or typeof(cf) ~= "CFrame" or typeof(s) ~= "Vector3" then
			return
		end
		local dress = current and current ~= "low" and DRESS[current] or nil
		if dress and folder and not covered(cf, s) then
			local before = #folder:GetChildren()
			local i = math.abs(math.floor(cf.Position.X + cf.Position.Z)) % 7 + 1 -- (stable variety)
			local ok, err = pcall(dress, folder, cf, s, i)
			if not ok then
				warn("[BuildingShapes] " .. m.Name .. ": " .. tostring(err))
			end
			local kids = folder:GetChildren()
			for n = before + 1, #kids do
				addToIndex(kids[n])
			end
		end
	end
	task.spawn(function()
		if not Streaming.enabled() then
			return
		end
		local town = workspace:WaitForChild("Town", 60)
		if not town then
			return
		end
		town.ChildAdded:Connect(function(m)
			task.defer(onBuilding, m)
		end)
		Streaming.onAdded(town, function(g)
			if g.Name == "Gable" and g:IsA("BasePart") and hideGables() then
				(g :: BasePart).LocalTransparencyModifier = 1
			end
		end)
	end)
end

-- test hook for Studio: fire with a look name ("future", "toon", …) to preview it
local hook = Instance.new("BindableEvent")
hook.Name = "ShapesTestHook"
hook.Event:Connect(function(name)
	current = nil
	BuildingShapes.apply(name, false)
end)
hook.Parent = script

local _ = player
return BuildingShapes
