-- DoorChoice.lua (batch 2 #9, user: "the door choice is bad: make it a clear, quick, good-looking Lose/Gain choice
-- on phones, e.g. a 3D scene with the two doors"). A small stage in the sky with two big glowing doors: the
-- neon-pink LOSE door (🤪) and the classic blue-and-white GAIN door (🤓). The camera looks at both; two big
-- buttons sit under them, one short line each. Tap one: its door swings open, the camera glides through it,
-- and you're on that path. The old 2D picker (Hud) stays as the fallback if this scene can't be built.
-- Text: Content.DoorChoice. Letterbox-free (the buttons are the only UI), touch controls hidden while it's up.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)

local TD = Content.DoorChoice
local player = Players.LocalPlayer
local DoorChoice = {}

local ORIGIN = Vector3.new(400, 1600, 0) -- far above the town (the Genius scene uses -400)
local open = false
local folder, gui, camConn = nil, nil, nil

function DoorChoice.isPlaying(): boolean
	return open
end

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function sign(p: BasePart, text: string, color: Color3, font: Enum.Font)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front -- the side facing the camera (the camera sits on the -Z side)
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = font
	t.TextColor3 = color
	t.Parent = g
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.new(0, 0, 0)
	s.Transparency = 0.3
	s.Parent = t
end

-- one door: frame, light behind it, the door leaf on a hinge, a sign above. Returns the hinge part.
local function buildDoor(at: Vector3, info)
	local frame = info.frame
	-- the warm light you see when it opens
	part(folder, { Size = Vector3.new(7, 11, 0.3), CFrame = CFrame.new(at + Vector3.new(0, 5.5, 0.6)), Color = info.light, Material = Enum.Material.Neon })
	-- frame
	part(folder, { Size = Vector3.new(1, 12, 1.4), CFrame = CFrame.new(at + Vector3.new(-4, 6, 0)), Color = frame, Material = info.frameMat })
	part(folder, { Size = Vector3.new(1, 12, 1.4), CFrame = CFrame.new(at + Vector3.new(4, 6, 0)), Color = frame, Material = info.frameMat })
	part(folder, { Size = Vector3.new(9, 1, 1.4), CFrame = CFrame.new(at + Vector3.new(0, 12.5, 0)), Color = frame, Material = info.frameMat })
	-- the sign above
	local plate = part(folder, { Size = Vector3.new(10, 2.6, 0.6), CFrame = CFrame.new(at + Vector3.new(0, 15, 0)), Color = info.plate, Material = Enum.Material.SmoothPlastic })
	sign(plate, info.title, info.titleColor, info.font)
	-- the door leaf, hinged on its left edge
	local hinge = part(folder, { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(at + Vector3.new(-3.5, 6, -0.1)) })
	local leaf = part(folder, { Size = Vector3.new(7, 11.6, 0.5), CFrame = hinge.CFrame * CFrame.new(3.5, -0.2, 0), Color = info.door, Material = info.doorMat })
	local face = part(folder, { Size = Vector3.new(2.6, 2.6, 0.1), CFrame = leaf.CFrame * CFrame.new(0, 3.2, -0.3), Color = Color3.new(1, 1, 1) })
	local fg = Instance.new("SurfaceGui")
	fg.Face = Enum.NormalId.Front
	fg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	fg.PixelsPerStud = 60
	fg.Parent = face
	local fl = Instance.new("TextLabel")
	fl.Size = UDim2.fromScale(1, 1)
	fl.BackgroundTransparency = 1
	fl.TextScaled = true
	fl.Text = info.face
	fl.Parent = fg
	local knob = part(folder, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = leaf.CFrame * CFrame.new(2.6, -0.6, -0.4), Color = Color3.fromRGB(255, 210, 60), Material = Enum.Material.Metal })
	local light = Instance.new("PointLight")
	light.Color = info.light
	light.Range = 18
	light.Brightness = 2
	light.Parent = leaf
	-- weld the leaf's parts to follow the hinge when it turns
	local pieces = { leaf, face, knob }
	local offsets = {}
	for i, p in ipairs(pieces) do
		offsets[i] = hinge.CFrame:ToObjectSpace(p.CFrame)
	end
	return function(angle: number)
		local base = CFrame.new(at + Vector3.new(-3.5, 6, -0.1)) * CFrame.Angles(0, math.rad(angle), 0)
		for i, p in ipairs(pieces) do
			p.CFrame = base * offsets[i]
		end
	end
end

local function buildStage()
	folder = Instance.new("Folder")
	folder.Name = "DoorChoiceSet"
	folder.Parent = workspace
	-- a round marble stage with a soft glow, clouds far below
	part(folder, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 46, 46), CFrame = CFrame.new(ORIGIN) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(236, 232, 245), Material = Enum.Material.Marble })
	part(folder, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 48, 48), CFrame = CFrame.new(ORIGIN + Vector3.new(0, -0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(150, 120, 255), Material = Enum.Material.Neon, Transparency = 0.3 })
	for i = 1, 8 do
		local a = i * 0.8
		part(folder, { Shape = Enum.PartType.Ball, Size = Vector3.new(18, 7, 12), CFrame = CFrame.new(ORIGIN + Vector3.new(math.cos(a) * 60, -18 - (i % 3) * 4, math.sin(a) * 60 + 20)), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0.15 })
	end
	local doors = {
		-- the camera looks along +Z, so the LEFT of the screen is world +X: Lose (left button) stands at +X
		Lose = buildDoor(ORIGIN + Vector3.new(8, 0.6, 6), {
			title = TD.LoseSign, titleColor = Color3.fromRGB(255, 240, 90), font = Enum.Font.LuckiestGuy, face = "🤪",
			frame = Color3.fromRGB(255, 220, 40), frameMat = Enum.Material.Neon, plate = Color3.fromRGB(150, 20, 170),
			door = Color3.fromRGB(255, 60, 190), doorMat = Enum.Material.SmoothPlastic, light = Color3.fromRGB(255, 120, 220),
		}),
		Gain = buildDoor(ORIGIN + Vector3.new(-8, 0.6, 6), {
			title = TD.GainSign, titleColor = Color3.fromRGB(255, 255, 255), font = Enum.Font.FredokaOne, face = "🤓",
			frame = Color3.fromRGB(245, 245, 250), frameMat = Enum.Material.Marble, plate = Color3.fromRGB(40, 90, 200),
			door = Color3.fromRGB(70, 130, 240), doorMat = Enum.Material.Wood, light = Color3.fromRGB(255, 240, 190),
		}),
	}
	return doors
end

local function bigButton(parent, info, x: number)
	local b = UI.new("TextButton", {
		Name = info.path .. "Button",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(x, 0, 1, -14),
		Size = UDim2.new(0.4, 0, 0, 84),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = info.color,
		Selectable = true,
		Parent = parent,
	}, {
		UI.new("UISizeConstraint", { MaxSize = Vector2.new(330, 100) }),
		UI.new("UICorner", { CornerRadius = UDim.new(0, 18) }),
		UI.new("UIStroke", { Color = info.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 36), Text = info.title, TextScaled = true, Font = info.font, TextColor3 = Color3.new(1, 1, 1), Parent = b }, {
		UI.new("UIStroke", { Color = info.edge, Thickness = 2 }),
	})
	UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 26), Text = info.sub, TextScaled = true, TextWrapped = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(255, 250, 230), Parent = b }, {
		UI.new("UITextSizeConstraint", { MaxTextSize = 15 }),
	})
	-- a raised edge under it (the toy look's depth)
	local lip = UI.new("Frame", { AnchorPoint = b.AnchorPoint, Position = b.Position + UDim2.fromOffset(0, 6), Size = b.Size, BackgroundColor3 = info.edge, ZIndex = b.ZIndex - 1, Parent = parent }, {
		UI.new("UISizeConstraint", { MaxSize = Vector2.new(330, 100) }),
		UI.new("UICorner", { CornerRadius = UDim.new(0, 18) }),
	})
	local _ = lip
	return b
end

local hudWasOn = nil
local function setHud(on: boolean)
	if UI.gui then
		if not on then
			hudWasOn = UI.gui.Enabled
			UI.gui.Enabled = false
		elseif hudWasOn ~= nil then
			UI.gui.Enabled = hudWasOn
			hudWasOn = nil
		end
	end
end

function DoorChoice.hide()
	if not open then
		return
	end
	open = false
	setHud(true)
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	pcall(function()
		GuiService.TouchControlsEnabled = true
	end)
	if gui then
		gui:Destroy()
		gui = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- show the scene; onPick(path) is called with "Lose" or "Gain" once a door has opened
function DoorChoice.show(onPick)
	if open then
		return true
	end
	open = true
	local ok, doors = pcall(buildStage)
	if not ok or not doors then
		warn("[DoorChoice] could not build the doors: " .. tostring(doors))
		open = false
		if folder then
			folder:Destroy()
			folder = nil
		end
		return false
	end
	pcall(function()
		GuiService.TouchControlsEnabled = false
	end)
	setHud(false) -- the HUD covered the doors and their signs
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local look = ORIGIN + Vector3.new(0, 9.5, 6)
	local camAt = ORIGIN + Vector3.new(0, 9, -19)
	cam.CFrame = CFrame.lookAt(camAt + Vector3.new(0, 6, -10), look)
	if not UI.reducedMotion() then
		TweenService:Create(cam, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(camAt, look) }):Play()
	else
		cam.CFrame = CFrame.lookAt(camAt, look)
	end
	-- a gentle sway so it feels alive
	local t0 = os.clock()
	camConn = game:GetService("RunService").RenderStepped:Connect(function()
		if os.clock() - t0 < 1.7 or UI.reducedMotion() then
			return
		end
		local s = math.sin((os.clock() - t0) * 0.6) * 0.8
		cam.CFrame = CFrame.lookAt(camAt + Vector3.new(s, 0, 0), look)
	end)

	gui = Instance.new("ScreenGui")
	gui.Name = "DoorChoiceGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 25
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	UI.skinTree(gui) -- batch 2: the mockup 3D style on this screen too
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	local holder = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	-- (no title line: it covered the door signs; the signs and buttons say it all)
	local picked = false
	local buttons = {}
	local DEF = {
		{ path = "Lose", x = 0.27, title = TD.LoseButton, sub = TD.LoseLine, color = Color3.fromRGB(235, 50, 170), edge = Color3.fromRGB(110, 10, 80), font = Enum.Font.LuckiestGuy },
		{ path = "Gain", x = 0.73, title = TD.GainButton, sub = TD.GainLine, color = Color3.fromRGB(60, 120, 235), edge = Color3.fromRGB(18, 36, 110), font = Enum.Font.FredokaOne },
	}
	for _, info in ipairs(DEF) do
		local b = bigButton(holder, info, info.x)
		buttons[info.path] = b
		b.Activated:Connect(function()
			if picked then
				return
			end
			picked = true
			UI.sound("CartoonBoing", 0.7)
			for _, other in pairs(buttons) do
				other.Active = false
			end
			if camConn then
				camConn:Disconnect()
				camConn = nil
			end
			-- the door swings open, the camera glides through it
			local swing = doors[info.path]
			local doorAt = ORIGIN + Vector3.new(info.path == "Lose" and 8 or -8, 7, 6)
			local start = os.clock()
			local dur = UI.reducedMotion() and 0.2 or 1.1
			while os.clock() - start < dur do
				local k = math.clamp((os.clock() - start) / dur, 0, 1)
				swing(-100 * (1 - (1 - k) ^ 3))
				task.wait()
			end
			swing(-100)
			if not UI.reducedMotion() then
				local tw = TweenService:Create(cam, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.lookAt(doorAt + Vector3.new(0, 0, -2), doorAt + Vector3.new(0, 0, 10)) })
				tw:Play()
				tw.Completed:Wait()
			end
			DoorChoice.hide()
			if onPick then
				onPick(info.path)
			end
		end)
	end
	if game:GetService("UserInputService").GamepadEnabled then
		GuiService.SelectedObject = buttons.Gain
	end
	return true
end

return DoorChoice
