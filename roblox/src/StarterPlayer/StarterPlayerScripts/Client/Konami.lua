-- Konami (batch 3): the secret code that opens the castle path.
-- Exactly 8 moves: up up down down left right left right (Config.Konami.Sequence), all within
-- Config.Konami.Window seconds. Works with the arrow keys or W A S D, a controller D-pad, or 8 swipes
-- on a phone. A wrong move starts the code again (it may be the first move of a new try).
-- Locked: a wooden lid (only you see it) covers the hole in the odd house; the server also refuses the
-- fall until you have the code. Unlocked: torches and a glowing ring show the way.
-- The first time, a short cutscene reveals the path (skippable, shorter on phones).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)
local Cine = require(script.Parent.Cine)

local Konami = {}
local player = Players.LocalPlayer
local CK, TK = Config.Konami, Content.Konami
local SEQ = CK.Sequence

local KEYS = {
	[Enum.KeyCode.Up] = "up", [Enum.KeyCode.W] = "up", [Enum.KeyCode.DPadUp] = "up",
	[Enum.KeyCode.Down] = "down", [Enum.KeyCode.S] = "down", [Enum.KeyCode.DPadDown] = "down",
	[Enum.KeyCode.Left] = "left", [Enum.KeyCode.A] = "left", [Enum.KeyCode.DPadLeft] = "left",
	[Enum.KeyCode.Right] = "right", [Enum.KeyCode.D] = "right", [Enum.KeyCode.DPadRight] = "right",
}
local SWIPES = {
	[Enum.SwipeDirection.Up] = "up", [Enum.SwipeDirection.Down] = "down",
	[Enum.SwipeDirection.Left] = "left", [Enum.SwipeDirection.Right] = "right",
}

local unlocked = false
local decor = nil -- Folder under the camera (lid, or torches + ring)

---------------------------------------------------------------------
-- the 3D bits at the odd house (local only)
---------------------------------------------------------------------
local function castleParts()
	local f = workspace:FindFirstChild("EndlessCastle")
	local hole = f and f:FindFirstChild("TheHole")
	local floor = f and f:FindFirstChild("OddHouseFloor")
	return hole, floor
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanQuery, p.CanTouch = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = decor
	return p
end

-- torch spots: an avenue out of the doorway
local function torchSpots(floor: BasePart)
	local base = floor.CFrame
	local door = base:PointToWorldSpace(Vector3.new(0, 0.5, -14))
	local spots = {}
	for i = 1, CK.Torches do
		local p = door + base.LookVector * (i * 6) + base.RightVector * ((i % 2 == 0) and 5 or -5) -- an avenue out of the door
		table.insert(spots, p)
	end
	return spots
end

local function torch(pos: Vector3, lit: boolean)
	local pole = newPart({ Name = "Torch", Size = Vector3.new(0.6, 5, 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)), Color = Color3.fromRGB(70, 50, 40), Material = Enum.Material.Wood, CanCollide = false })
	local head = newPart({ Name = "TorchHead", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(pos + Vector3.new(0, 5.4, 0)), Color = Color3.fromRGB(170, 90, 255), Material = Enum.Material.Neon, CanCollide = false, Transparency = lit and 0 or 1 })
	local fire = Instance.new("Fire")
	fire.Color, fire.SecondaryColor = Color3.fromRGB(170, 90, 255), Color3.fromRGB(255, 220, 120)
	fire.Size, fire.Heat = 3, 6
	fire.Enabled = lit
	fire.Parent = head
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(190, 120, 255), 14, lit and 2 or 0
	light.Parent = head
	return { pole = pole, head = head, fire = fire, light = light }
end

local function light(t)
	t.head.Transparency = 0
	t.fire.Enabled = true
	TweenService:Create(t.light, TweenInfo.new(0.3), { Brightness = 2 }):Play()
end

local function buildDecor(state: string)
	if decor then
		decor:Destroy()
	end
	local hole, floor = castleParts()
	if not hole or not floor then
		return nil
	end
	decor = Instance.new("Folder")
	decor.Name = "KonamiDecor"
	decor.Parent = workspace.CurrentCamera -- local, and AutoTexture leaves it alone
	local out = { torches = {} }
	if state == "locked" or state == "reveal" then
		out.lid = newPart({ Name = "Lid", Size = Vector3.new(7.6, 0.4, 7.6), CFrame = CFrame.new(hole.Position + Vector3.new(0, 0.3, 0)), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.WoodPlanks, CanCollide = true })
		for _, x in ipairs({ -2.6, 2.6 }) do
			newPart({ Name = "LidPlank", Size = Vector3.new(0.6, 0.5, 8), CFrame = CFrame.new(hole.Position + Vector3.new(x, 0.45, 0)), Color = Color3.fromRGB(90, 60, 35), Material = Enum.Material.Wood, CanCollide = false })
		end
	end
	if state == "open" or state == "reveal" then
		out.ring = newPart({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 8.4, 8.4), CFrame = hole.CFrame * CFrame.new(-0.05, 0, 0), Color = Color3.fromRGB(170, 90, 255), Material = Enum.Material.Neon, CanCollide = false, Transparency = state == "open" and 0.2 or 1 })
		for _, p in ipairs(torchSpots(floor)) do
			table.insert(out.torches, torch(p, state == "open"))
		end
	end
	return out
end

---------------------------------------------------------------------
-- the reveal cutscene (~6 s, ~4.5 s on phones)
---------------------------------------------------------------------
local function reveal()
	local hole, floor = castleParts()
	local bits = buildDecor("reveal")
	if not hole or not floor or not bits then
		UI.toast("🏰 " .. TK.Title .. " " .. TK.Sub, UI.Colors.gold, 6)
		buildDecor("open")
		return
	end
	local s = Cine.begin({
		phoneScale = 0.7,
		onDone = function()
			buildDecor("open")
		end,
	})
	-- 1: retro flash + chime + shake
	local edge = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = s.gui })
	local stroke = UI.new("UIStroke", { Thickness = 14, Color = Color3.fromRGB(170, 90, 255), Parent = edge })
	UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(170, 90, 255), Color3.fromRGB(255, 220, 60)), Parent = stroke })
	s:flash(Color3.fromRGB(200, 140, 255), 0.5)
	s:sound("SecretChime", 0.8)
	s:shake(3, 0.6)
	s:caption(TK.Caption1)
	if not s:wait(s:t(1.1)) then
		return
	end
	-- 2: fly to the odd house, the ground rumbles
	local base = floor.CFrame
	local high = base.Position + base.LookVector * -60 + Vector3.new(0, 45, 0) + base.RightVector * 30
	local near = base:PointToWorldSpace(Vector3.new(14, 9, -30))
	s:shot(CFrame.lookAt(high, base.Position), 0)
	s:caption(TK.Caption2)
	s:sound("Rumble", 0.6)
	s:shot(CFrame.lookAt(near, base.Position + Vector3.new(0, 2, 0)), s:t(1.6))
	s:shake(1.5, s:t(1.6))
	if not s:wait(s:t(1.7)) then
		return
	end
	-- 3: the lid blows off, the hole glows
	s:shot(CFrame.lookAt(base:PointToWorldSpace(Vector3.new(0, 7, -7)), hole.Position), 0)
	if not s:wait(s:t(0.35)) then
		return
	end
	s:sound("Poof", 0.8)
	Cine.burst(hole.Position + Vector3.new(0, 1, 0), Color3.fromRGB(200, 180, 150), 30, "smoke")
	Cine.burst(hole.Position + Vector3.new(0, 1, 0), Color3.fromRGB(190, 120, 255), 30)
	if bits.lid then
		for _, d in ipairs(decor:GetChildren()) do
			if d.Name == "Lid" or d.Name == "LidPlank" then
				TweenService:Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { CFrame = d.CFrame * CFrame.new(0, 14, 0) * CFrame.Angles(2, 1, 0.5), Transparency = 1 }):Play()
			end
		end
	end
	if bits.ring then
		TweenService:Create(bits.ring, TweenInfo.new(0.5), { Transparency = 0.2 }):Play()
	end
	if not s:wait(s:t(0.8)) then
		return
	end
	-- 4: the torches light one by one along the path
	s:caption(TK.Caption3)
	local last = bits.torches[#bits.torches]
	local far = last and last.pole.Position or base.Position
	s:shot(CFrame.lookAt(far + Vector3.new(10, 9, 10), base.Position + Vector3.new(0, 3, 0)), 0)
	for _, t in ipairs(bits.torches) do
		light(t)
		s:sound("Whoosh", 0.25)
		if not s:wait(s:t(0.22)) then
			return
		end
	end
	s:title(TK.Title, Color3.fromRGB(255, 215, 60), TK.Sub)
	s:sound("Fanfare", 0.6)
	Cine.confetti(base.Position + Vector3.new(0, 8, 0))
	if not s:wait(s:t(1.8)) then
		return
	end
	s:finish()
end

---------------------------------------------------------------------
-- input
---------------------------------------------------------------------
local moves = {} -- { dir, t }
local function push(dir: string)
	local now = os.clock()
	table.insert(moves, { dir, now })
	-- keep only what still fits: a wrong move restarts (it may begin a new try)
	while #moves > 0 do
		local ok = true
		for i, m in ipairs(moves) do
			if SEQ[i] ~= m[1] then
				ok = false
				break
			end
		end
		if ok and now - moves[1][2] <= CK.Window then
			break
		end
		table.remove(moves, 1)
	end
	if #moves == #SEQ then
		table.clear(moves)
		local r = Remote.call("konami")
		if r and r.ok then
			if r.first or not unlocked then
				unlocked = true
				task.spawn(reveal)
			else
				UI.toast(TK.Again, UI.Colors.gold, 5)
				UI.sound("SecretChime", 0.5)
			end
		end
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed and input.UserInputType == Enum.UserInputType.Keyboard then
		return -- typing in a box
	end
	local dir = KEYS[input.KeyCode]
	if dir then
		push(dir)
	end
end)

UserInputService.TouchSwipe:Connect(function(dir, touches, processed)
	if processed or touches ~= 1 then
		return
	end
	local d = SWIPES[dir]
	if d then
		push(d)
	end
end)

-- test hook for Studio (simulated keys don't reach the game there): fire with a direction
local hook = Instance.new("BindableEvent")
hook.Name = "KonamiTestHook"
hook.Event:Connect(push)
hook.Parent = script
local revealHook = Instance.new("BindableEvent")
revealHook.Name = "KonamiRevealTest"
revealHook.Event:Connect(function()
	task.spawn(reveal)
end)
revealHook.Parent = script

task.spawn(function()
	for _ = 1, 60 do -- wait for your save to load (UI.state arrives with it), or the answer is always "locked"
		if UI.state ~= nil then
			break
		end
		task.wait(0.5)
	end
	local r = Remote.call("konami_state")
	unlocked = r and r.unlocked == true
	for _ = 1, 30 do
		if castleParts() then
			break
		end
		task.wait(1)
	end
	buildDecor(unlocked and "open" or "locked")
end)

function Konami.isUnlocked(): boolean
	return unlocked
end

return Konami
