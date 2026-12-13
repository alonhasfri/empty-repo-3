-- Ride (batch 3): the bus really comes. When you call the free bus (map pin, "Bus to work", the Work app)
-- the server sends "rideStart" { wait, ride, name }: a vehicle drives up the nearest road and stops at the
-- curb, the doors open, you walk in, it drives off and the screen fades. The server moves you at
-- wait + ride and sends "rideEnd"; then the vehicle drops you off at the stop and drives away.
-- The vehicle follows your brain: a sleek Hoppr shuttle (smart), the yellow Brain Bus (regular), the
-- wobbly rainbow Bonk Bus (Lose). Everything is local to you (other players see you walk and teleport).
-- Skip (button / Backspace / B) asks the server to arrive now. Calm motion: no flights, just fades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)
local Cine = require(script.Parent.Cine)

local Ride = {}
local player = Players.LocalPlayer
local TR = Content.Ride3
local scene = nil
local waitingEnd = false

---------------------------------------------------------------------
-- roads
---------------------------------------------------------------------
local roads = {}
local function scanRoads()
	table.clear(roads)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Road" and d.Size.Y < 2 then
			table.insert(roads, d)
		end
	end
end

-- nearest curb stop beside `pos`: returns stop CFrame (facing the drive direction), road length room, or nil
local function curbNear(pos: Vector3, maxDist: number)
	if #roads == 0 then
		scanRoads()
	end
	local best, bestD = nil, maxDist
	for _, r in ipairs(roads) do
		if r.Parent then
			local lp = r.CFrame:PointToObjectSpace(pos)
			local hx, hz = r.Size.X / 2, r.Size.Z / 2
			local cx, cz = math.clamp(lp.X, -hx, hx), math.clamp(lp.Z, -hz, hz)
			local d = Vector2.new(lp.X - cx, lp.Z - cz).Magnitude + math.abs(lp.Y) * 0.2
			if d < bestD then
				bestD = d
				best = { road = r, lp = lp }
			end
		end
	end
	if not best then
		return nil
	end
	local r = best.road
	local alongX = r.Size.X >= r.Size.Z
	local half = (alongX and r.Size.X or r.Size.Z) / 2
	local width = alongX and r.Size.Z or r.Size.X
	local axisW = alongX and r.CFrame.RightVector or -r.CFrame.LookVector -- world direction of the local axis
	axisW = Vector3.new(axisW.X, 0, axisW.Z).Unit
	local a = math.clamp(alongX and best.lp.X or best.lp.Z, -half + 20, half - 20)
	local center = r.CFrame:PointToWorldSpace(alongX and Vector3.new(a, r.Size.Y / 2, 0) or Vector3.new(0, r.Size.Y / 2, a))
	local perp = Vector3.new(-axisW.Z, 0, axisW.X)
	local toward = ((pos - center):Dot(perp) >= 0) and perp or -perp -- toward the player
	local f = Vector3.new(0, 1, 0):Cross(toward).Unit -- drive this way so the door (right side) faces the player
	local stopPos = center + toward * width * 0.25
	local stop = CFrame.lookAt(stopPos, stopPos + f)
	local sgn = f:Dot(axisW) >= 0 and 1 or -1
	local back = math.clamp(half + a * sgn - 4, 0, 90)
	local ahead = math.clamp(half - a * sgn - 4, 0, 90)
	return { stop = stop, back = back, ahead = ahead, dist = bestD }
end

---------------------------------------------------------------------
-- vehicles (built from parts, local only)
---------------------------------------------------------------------
local function p(model, props)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		part[k] = v
	end
	part.Parent = model
	return part
end

local function kindFor(): string
	local look = UI.lookFor(UI.state or {})
	if look == "fancy" or look == "glass" then
		return "smart"
	elseif look == "cashgrab" or look == "washed" then
		return "dumb"
	end
	return "bus"
end

-- returns model, root (PrimaryPart), door part, door closed/open offsets, length
local function build(kind: string)
	local m = Instance.new("Model")
	m.Name = "BrainRide"
	local smart, dumb = kind == "smart", kind == "dumb"
	local L, W, H = smart and 14 or 26, smart and 6.4 or 8.6, smart and 4.6 or 9
	local body = smart and Color3.fromRGB(240, 244, 250) or (dumb and Color3.fromRGB(255, 90, 160) or Color3.fromRGB(255, 196, 40))
	local root = p(m, { Name = "Root", Size = Vector3.new(W, H, L), Color = body, Material = smart and Enum.Material.SmoothPlastic or Enum.Material.Plastic })
	m.PrimaryPart = root
	local function at(part, off: Vector3)
		part.CFrame = root.CFrame * CFrame.new(off)
	end
	local parts = {}
	local function add(props, off, rot)
		local q = p(m, props)
		q.CFrame = root.CFrame * CFrame.new(off) * (rot or CFrame.new())
		table.insert(parts, { q, CFrame.new(off) * (rot or CFrame.new()) })
		return q
	end
	-- windows band
	local glass = Color3.fromRGB(28, 42, 66)
	if smart then
		root.Size = Vector3.new(W, 2.6, L)
		add({ Size = Vector3.new(W - 0.6, 2.2, L * 0.6), Color = glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.3 }, Vector3.new(0, 2.3, 0.6))
		add({ Size = Vector3.new(W + 0.05, 0.3, L + 0.05), Color = Color3.fromRGB(60, 170, 255), Material = Enum.Material.Neon }, Vector3.new(0, -0.6, 0))
		add({ Name = "Lamp", Size = Vector3.new(W - 1, 0.3, 0.2), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Neon }, Vector3.new(0, 0.6, -L / 2))
	else
		add({ Size = Vector3.new(W + 0.1, 2.6, L - 4), Color = glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.25 }, Vector3.new(0, 1.6, 0.5))
		add({ Size = Vector3.new(W - 1, 3, 0.2), Color = glass, Material = Enum.Material.SmoothPlastic, Reflectance = 0.25 }, Vector3.new(0, 1.6, -L / 2 - 0.05))
		add({ Size = Vector3.new(W + 0.12, 0.6, L + 0.1), Color = dumb and Color3.fromRGB(80, 220, 255) or Color3.fromRGB(30, 30, 34) }, Vector3.new(0, -1.6, 0))
		add({ Size = Vector3.new(W - 0.4, 0.4, L - 0.4), Color = dumb and Color3.fromRGB(255, 230, 60) or Color3.fromRGB(250, 250, 250) }, Vector3.new(0, H / 2 + 0.2, 0))
		for _, x in ipairs({ -W / 2 + 1.2, W / 2 - 1.2 }) do
			add({ Name = "Lamp", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.1, 1.1), Color = Color3.fromRGB(255, 250, 210), Material = Enum.Material.Neon }, Vector3.new(x, -2.6, -L / 2 - 0.1), CFrame.Angles(0, math.rad(90), 0))
		end
		-- destination sign
		local sign = add({ Size = Vector3.new(W - 2, 1.2, 0.2), Color = Color3.fromRGB(20, 20, 20) }, Vector3.new(0, H / 2 - 0.9, -L / 2 - 0.12))
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.PixelsPerStud = 40
		sg.Parent = sign
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(255, 170, 40)
		t.Text = dumb and TR.DumbSign or TR.BusSign
		t.Parent = sg
	end
	-- wheels (square on the Bonk Bus)
	local r = smart and 1.4 or 1.9
	for _, x in ipairs({ -W / 2 + 0.2, W / 2 - 0.2 }) do
		for _, z in ipairs({ -L / 2 + (smart and 2.6 or 4), L / 2 - (smart and 2.6 or 4.5) }) do
			if dumb then
				add({ Name = "Wheel", Size = Vector3.new(1, r * 2, r * 2), Color = Color3.fromRGB(40, 40, 40) }, Vector3.new(x, -H / 2 - 0.2, z))
			else
				add({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2, r * 2), Color = Color3.fromRGB(30, 30, 30) }, Vector3.new(x, (smart and -1.3 or -H / 2) - 0.2, z))
			end
		end
	end
	-- the door on the right side (the curb side)
	local doorClosed = CFrame.new(W / 2 + 0.06, smart and 0.4 or -0.4, smart and -1 or -L / 2 + 3.2)
	local doorOpen = doorClosed * CFrame.new(0.5, 0, smart and 3.2 or 3)
	local door = add({ Name = "Door", Size = Vector3.new(0.2, smart and 3.6 or 6.6, smart and 3.4 or 3), Color = smart and glass or Color3.fromRGB(60, 70, 80), Material = smart and Enum.Material.Glass or Enum.Material.Plastic, Transparency = smart and 0.2 or 0 }, doorClosed.Position)
	-- the vehicle's height: wheels on the road
	local lift = smart and (1.3 + r) or (H / 2 + r - 0.2)
	local _ = at
	return { model = m, root = root, parts = parts, door = door, doorClosed = doorClosed, doorOpen = doorOpen, lift = lift, length = L, width = W, kind = kind }
end

local function place(v, cf: CFrame)
	v.root.CFrame = cf * CFrame.new(0, v.lift, 0)
	for _, pair in ipairs(v.parts) do
		pair[1].CFrame = v.root.CFrame * pair[2]
	end
end

-- drive from a to b over `sec` (welded parts follow; the Bonk Bus bounces and the wheels turn)
local function drive(v, a: CFrame, b: CFrame, sec: number, ease: Enum.EasingDirection?)
	local t0 = os.clock()
	local done = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not v.root.Parent then
			conn:Disconnect()
			done = true
			return
		end
		local k = math.clamp((os.clock() - t0) / sec, 0, 1)
		local e = TweenService:GetValue(k, Enum.EasingStyle.Quad, ease or Enum.EasingDirection.InOut)
		local cf = a:Lerp(b, e)
		if v.kind == "dumb" and not UI.reducedMotion() then
			cf *= CFrame.new(0, math.abs(math.sin(os.clock() * 14)) * 0.6, 0) * CFrame.Angles(0, 0, math.sin(os.clock() * 9) * 0.05)
		end
		place(v, cf)
		local spin = (os.clock() - t0) * (v.kind == "dumb" and 6 or 10)
		for _, pair in ipairs(v.parts) do
			if pair[1].Name == "Wheel" then
				pair[1].CFrame = v.root.CFrame * pair[2] * CFrame.Angles(spin, 0, 0)
			end
		end
		if k >= 1 then
			conn:Disconnect()
			done = true
		end
	end)
	return function()
		return done
	end
end

local function setDoor(v, open: boolean)
	for _, pair in ipairs(v.parts) do
		if pair[1] == v.door then
			pair[2] = open and v.doorOpen or v.doorClosed
			TweenService:Create(v.door, TweenInfo.new(0.35), { CFrame = v.root.CFrame * pair[2] }):Play()
		end
	end
end

local function puff(v)
	if v.kind == "dumb" then
		Cine.burst(v.root.CFrame:PointToWorldSpace(Vector3.new(0, -2, v.length / 2 + 1)), Color3.fromRGB(230, 230, 230), 14, "smoke")
	elseif v.kind == "smart" then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-1.5, -0.6, v.length / 2), Vector3.new(1.5, -0.6, v.length / 2)
		a0.Parent, a1.Parent = v.root, v.root
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(Color3.fromRGB(80, 190, 255))
		tr.LightEmission = 0.8
		tr.Lifetime = 0.5
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.Parent = v.root
	end
end

local function engine(v)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(require(ReplicatedStorage.Shared.Config).Sounds.BusEngine)
	s.Looped = true
	s.Volume = (v.kind == "smart" and 0.08 or 0.3) * (UI.settings.sfx or 0.8)
	s.PlaybackSpeed = v.kind == "dumb" and 1.3 or 1
	s.RollOffMaxDistance = 120
	s.Parent = v.root
	s:Play()
end

-- keep a camera spot out of walls: pull it toward the target until the view is clear
local function clearCam(target: Vector3, want: Vector3, ignore): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local dir = want - target
	local list = table.clone(ignore)
	for _ = 1, 6 do
		local hit = workspace:Raycast(target, dir, params)
		if not hit then
			return want
		end
		local sz = hit.Instance.Size
		if math.max(sz.X, sz.Y, sz.Z) < 12 or hit.Instance.Transparency > 0.5 then
			table.insert(list, hit.Instance) -- small props (bushes, lamps, benches) may block a little
			params.FilterDescendantsInstances = list
		else
			return hit.Position - dir.Unit * 1.5
		end
	end
	return want
end

-- the hero shot: in front of the stop on the curb side, looking back down the road at the coming vehicle
local function heroCam(curb, hrp: BasePart, ignore): (Vector3, Vector3)
	local stop = curb.stop
	local look = stop.Position - stop.LookVector * 10 + Vector3.new(0, 3, 0)
	local want = stop.Position + stop.LookVector * 34 + stop.RightVector * 16 + Vector3.new(0, 8, 0)
	return clearCam(look, want, ignore), look
end

---------------------------------------------------------------------
-- pickup: drive up, board, drive off
---------------------------------------------------------------------
-- vacation fixes: cancel the "walk to the bus door" order (after arriving you kept walking for seconds)
local function stopWalk()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp then
		hum:MoveTo(hrp.Position)
	end
end

-- vacation fixes: a ride cut short (death, another cutscene) left the bus parked with its engine running
local function dropVehicle(s)
	if s and s.vehicle then
		s.vehicle.model:Destroy()
		s.vehicle = nil
	end
end

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function pickup(d)
	local hrp = root()
	if not hrp then
		return
	end
	local wait, ride = tonumber(d.wait) or 6, tonumber(d.ride) or 3
	local kind = kindFor()
	local s = Cine.begin({
		phoneScale = 0.8,
		onSkip = function()
			if scene and scene.vehicle then
				scene.vehicle.model:Destroy()
			end
			Cine.hideChar(false)
			waitingEnd = false
			Remote.call("ride_skip")
		end,
	})
	scene = s
	waitingEnd = true
	local curb = curbNear(hrp.Position, 70)
	local coming = kind == "smart" and TR.SmartComing or (kind == "dumb" and TR.DumbComing or TR.Coming)
	s:caption(string.format(coming, tostring(d.name)))
	if not curb or s.calm then
		-- no road close by (or calm motion): a simple wait with a fade
		s:shot(workspace.CurrentCamera.CFrame, 0)
		if not s:wait(math.max(0.5, wait - 0.6)) then
			return
		end
		s:sound("AirHiss", 0.5)
		s:caption(TR.Board)
		s:fade(1, 0.5)
		s:wait(ride + 0.5)
		return
	end
	local v = build(kind)
	local startCF = curb.stop * CFrame.new(0, 0, curb.back)
	place(v, startCF)
	v.model.Parent = workspace.CurrentCamera -- under the camera: local only, and AutoTexture leaves it alone
	s.vehicle = v
	engine(v)
	-- hero shot: the vehicle comes down the road toward the camera and stops beside you
	local ignore = { v.model, player.Character }
	local camPos, lookAt = heroCam(curb, hrp, ignore)
	s:shot(CFrame.lookAt(camPos, lookAt), 0)
	s:fov(60, 0)
	local driveIn = math.min(4, math.max(1.5, wait - 1.4))
	if not s:wait(math.max(0, wait - driveIn - 1.2)) then
		return
	end
	if v.kind == "dumb" then
		s:sound("GoofyHorn", 0.6)
	elseif v.kind == "bus" then
		s:sound("CarHorn", 0.4)
	end
	puff(v)
	local arrived = drive(v, startCF, curb.stop, driveIn, Enum.EasingDirection.Out)
	s:shot(CFrame.lookAt(camPos, curb.stop.Position + Vector3.new(0, 3, 0)), driveIn)
	while not arrived() do
		if not s:wait(0.05) then
			return
		end
	end
	s:sound(v.kind == "smart" and "Whoosh" or "AirHiss", 0.5)
	if v.kind == "dumb" then
		s:shake(2, 0.4)
		Cine.burst(v.door.Position, Color3.fromRGB(255, 220, 80), 20)
	end
	setDoor(v, true)
	s:caption(TR.Board)
	-- walk to the door
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local doorPos = v.root.CFrame:PointToWorldSpace(v.doorClosed.Position + Vector3.new(2.5, 0, 0))
	if hum then
		hum:MoveTo(Vector3.new(doorPos.X, hrp.Position.Y, doorPos.Z))
	end
	if not s:wait(s:t(1.1)) then
		return
	end
	Cine.hideChar(true)
	stopWalk() -- vacation fixes: you're on the bus now
	setDoor(v, false)
	if not s:wait(0.35) then
		return
	end
	-- drive off with a follow camera, then fade
	s:caption(string.format(TR.Stop, tostring(d.name)))
	puff(v)
	local endCF = curb.stop * CFrame.new(0, 0, -math.max(30, curb.ahead))
	drive(v, curb.stop, endCF, math.max(1.5, ride + 0.4), Enum.EasingDirection.In)
	s:track(v.root, Vector3.new(0, 1, -4))
	if not s:wait(math.max(0.8, ride - 0.6)) then
		return
	end
	s:fade(1, 0.5)
end

---------------------------------------------------------------------
-- drop-off: the vehicle at the stop, you step out, it drives away
---------------------------------------------------------------------
local function dropoff(d)
	local s = scene
	scene = nil
	waitingEnd = false
	dropVehicle(s)
	stopWalk()
	if not s or s.done then
		Cine.hideChar(false)
		return
	end
	s:unfollow()
	if d.missed then
		Cine.hideChar(false)
		s:finish()
		return
	end
	task.wait(0.2) -- let the move reach us
	local hrp = root()
	local curb = hrp and not s.calm and curbNear(hrp.Position, 60)
	if not hrp or not curb then
		Cine.hideChar(false)
		s:caption(string.format(TR.Arrive, tostring(d.name)))
		s:wait(0.6)
		s:finish()
		return
	end
	local v = build(kindFor())
	place(v, curb.stop)
	v.model.Parent = workspace.CurrentCamera -- under the camera: local only, and AutoTexture leaves it alone
	engine(v)
	setDoor(v, true)
	local target = curb.stop.Position:Lerp(hrp.Position, 0.4) + Vector3.new(0, 3, 0)
	local camPos = clearCam(target, curb.stop.Position + curb.stop.RightVector * 14 - curb.stop.LookVector * 22 + Vector3.new(0, 7, 0), { v.model, player.Character })
	s:shot(CFrame.lookAt(camPos, target), 0)
	Cine.hideChar(false)
	s:caption(string.format(TR.Arrive, tostring(d.name)))
	s:fade(0, 0.35)
	s:sound("AirHiss", 0.4)
	if not s:wait(s:t(0.9)) then
		v.model:Destroy()
		return
	end
	setDoor(v, false)
	puff(v)
	local endCF = curb.stop * CFrame.new(0, 0, -math.max(30, curb.ahead))
	drive(v, curb.stop, endCF, 2.2, Enum.EasingDirection.In)
	s:shot(CFrame.lookAt(camPos:Lerp(target, 0.25), hrp.Position + Vector3.new(0, 2, 0)), s:t(1.4))
	s:wait(s:t(1.4))
	s:finish()
	task.delay(1.5, function()
		v.model:Destroy()
	end)
end

Remote.on("rideStart", function(d)
	task.spawn(pickup, d)
end)

Remote.on("rideEnd", function(d)
	if waitingEnd or (scene and not scene.done) then
		dropoff(d)
	else
		dropVehicle(scene)
		scene = nil
		stopWalk()
		Cine.hideChar(false)
	end
end)

-- safety: never leave you invisible
player.CharacterAdded:Connect(function()
	if scene then
		dropVehicle(scene)
		scene:finish(true)
		scene = nil
	end
	waitingEnd = false
end)

function Ride.isPlaying(): boolean
	return scene ~= nil and not scene.done
end

return Ride
