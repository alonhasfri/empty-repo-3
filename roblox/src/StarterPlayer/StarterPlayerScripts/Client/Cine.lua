-- Cine (batch 3): the shared kit for every cinematic (rides, animal transform, PROMOTED!, intro, castle code).
-- Cine.begin(opts) -> scene s:
--   s:shot(cframe, seconds, style?)   tween the camera (instant if seconds = 0 or calm motion)
--   s:fov(value, seconds)            s:shake(strength, seconds)
--   s:caption(text, big?)            typed caption on the bottom bar (big = title pop in the middle)
--   s:title(text, color?)            big elastic title in the middle
--   s:flash(color?, seconds?)        s:fade(alpha, seconds)
--   s:sound(name, volume?)           s:wait(seconds) -> false once skipped (so a scene can stop)
--   s:t(seconds) -> seconds scaled shorter on phones (opts.phoneScale, default 0.75)
--   s:finish()                        camera, HUD, controls and pop-ups come back
-- opts: { bars = true, skip = true, onSkip = fn, onDone = fn, freeze = true, hideModals = true }
-- Always skippable (button, Backspace, gamepad B). Reduced Motion: no camera flights or shakes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)

local Cine = {}
local player = Players.LocalPlayer
local active = nil

function Cine.isPlaying(): boolean
	return active ~= nil
end

local function controls()
	local ok, c = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	return ok and c or nil
end

local Scene = {}
Scene.__index = Scene

function Cine.begin(opts)
	opts = opts or {}
	if active then
		active:finish(true)
	end
	local s = setmetatable({}, Scene)
	active = s
	s.opts = opts
	s.skipped = false
	s.done = false
	s.calm = UI.reducedMotion()
	s.phone = UI.isPhone()
	s.cam = workspace.CurrentCamera
	s.camWas = s.cam.CameraType
	s.fovWas = s.cam.FieldOfView
	s.hudWas = UI.gui.Enabled
	s.tweens = {}
	s.shakeOff = CFrame.new()

	if opts.hideModals ~= false and UI.isModalOpen() then
		UI.closeModal()
	end
	UI.gui.Enabled = false
	if opts.freeze ~= false then
		s.ctl = controls()
		if s.ctl then
			s.ctl:Disable()
		end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Cine"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 60
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	s.gui = gui
	local barH = Config.Cutscenes.Letterbox
	local function bar(bottom)
		local f = UI.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, bottom and 0 or 1), Position = UDim2.fromScale(0, bottom and 1 or 0), Size = UDim2.fromScale(1, barH), Parent = gui })
		if opts.bars ~= false then
			TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { AnchorPoint = Vector2.new(0, bottom and 1 or 0) }):Play()
		end
		return f
	end
	s.top, s.bottom = bar(false), bar(true)
	s.cap = UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -160, 1, -8), Position = UDim2.fromOffset(80, 4), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "", Parent = s.bottom }, {
		UI.new("UITextSizeConstraint", { MaxTextSize = 30 }),
	})
	s.fadeF = UI.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = gui })
	s.flashF = UI.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = gui })
	if opts.skip ~= false then
		local sk = UI.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 10), Size = UDim2.fromOffset(s.phone and 104 or 124, 48), Text = Content.Cutscenes.Skip, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(42, 49, 71), ZIndex = 8, Parent = gui })
		UI.corner(sk, 12)
		UI.stroke(sk, Color3.new(1, 1, 1), 2, 0.6)
		sk.Activated:Connect(function()
			s:skip()
		end)
		-- test hook: Studio tests fire this to press Skip (simulated taps do not reach buttons there)
		local hook = Instance.new("BindableEvent")
		hook.Name = "SkipHook"
		hook.Event:Connect(function()
			s:skip()
		end)
		hook.Parent = gui
		ContextActionService:BindAction("BrainCineSkip", function(_, state)
			if state == Enum.UserInputState.Begin then
				s:skip()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB)
	end
	-- camera shake rides on top of whatever the camera is doing
	RunService:BindToRenderStep("BrainCineShake", Enum.RenderPriority.Camera.Value + 2, function()
		if s.shakeUntil and os.clock() < s.shakeUntil and not s.calm then
			local k = s.shakeStr * math.clamp((s.shakeUntil - os.clock()) / s.shakeLen, 0, 1) * UI.effects()
			s.cam.CFrame *= CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0)
		end
	end)
	return s
end

function Scene:t(sec: number): number
	return self.phone and sec * (self.opts.phoneScale or 0.75) or sec
end

function Scene:wait(sec: number): boolean
	local untilT = os.clock() + sec
	while os.clock() < untilT do
		if self.skipped or self.done then
			return false
		end
		task.wait()
	end
	return not (self.skipped or self.done)
end

function Scene:shot(cf: CFrame, sec: number?, style: Enum.EasingStyle?)
	if self.done then
		return
	end
	self.cam.CameraType = Enum.CameraType.Scriptable
	self.movedCam = true -- vacation fixes
	if not sec or sec <= 0 or self.calm then
		self.cam.CFrame = cf
		return
	end
	local tw = TweenService:Create(self.cam, TweenInfo.new(sec, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = cf })
	table.insert(self.tweens, tw)
	tw:Play()
end

-- follow a moving part with the camera at an offset (in the part's space), until stopped
function Scene:follow(part: BasePart, offset: Vector3, lookOffset: Vector3?)
	self.cam.CameraType = Enum.CameraType.Scriptable
	self.movedCam = true -- vacation fixes
	RunService:UnbindFromRenderStep("BrainCineFollow")
	RunService:BindToRenderStep("BrainCineFollow", Enum.RenderPriority.Camera.Value + 1, function()
		if part.Parent then
			local pos = part.CFrame:PointToWorldSpace(offset)
			local look = part.CFrame:PointToWorldSpace(lookOffset or Vector3.zero)
			self.cam.CFrame = self.cam.CFrame:Lerp(CFrame.lookAt(pos, look), 0.15)
		end
	end)
end

-- circle the camera around a point (angles in degrees, over `sec` seconds)
function Scene:orbit(center: Vector3, radius: number, height: number, fromDeg: number, toDeg: number, sec: number)
	self.cam.CameraType = Enum.CameraType.Scriptable
	self.movedCam = true -- vacation fixes
	local t0 = os.clock()
	RunService:UnbindFromRenderStep("BrainCineFollow")
	if self.calm then
		local a = math.rad(toDeg)
		self.cam.CFrame = CFrame.lookAt(center + Vector3.new(math.cos(a) * radius, height, math.sin(a) * radius), center)
		return
	end
	RunService:BindToRenderStep("BrainCineFollow", Enum.RenderPriority.Camera.Value + 1, function()
		local k = math.clamp((os.clock() - t0) / sec, 0, 1)
		local e = TweenService:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local a = math.rad(fromDeg + (toDeg - fromDeg) * e)
		self.cam.CFrame = CFrame.lookAt(center + Vector3.new(math.cos(a) * radius, height, math.sin(a) * radius), center)
	end)
end

-- stay put and turn to watch a moving part (a drive-by shot)
function Scene:track(part: BasePart, lookOffset: Vector3?)
	self.cam.CameraType = Enum.CameraType.Scriptable
	self.movedCam = true -- vacation fixes
	local pos = self.cam.CFrame.Position
	RunService:UnbindFromRenderStep("BrainCineFollow")
	RunService:BindToRenderStep("BrainCineFollow", Enum.RenderPriority.Camera.Value + 1, function()
		if part.Parent then
			local look = part.CFrame:PointToWorldSpace(lookOffset or Vector3.zero)
			self.cam.CFrame = self.cam.CFrame:Lerp(CFrame.lookAt(pos, look), 0.2)
		end
	end)
end

function Scene:unfollow()
	RunService:UnbindFromRenderStep("BrainCineFollow")
end

function Scene:fov(v: number, sec: number)
	if self.calm or sec <= 0 then
		self.cam.FieldOfView = v
		return
	end
	-- vacation fixes: track the zoom so Skip cancels it (it used to finish after Skip and leave the camera zoomed in)
	local tw = TweenService:Create(self.cam, TweenInfo.new(sec, Enum.EasingStyle.Quad), { FieldOfView = v })
	table.insert(self.tweens, tw)
	tw:Play()
end

function Scene:shake(strength: number, sec: number)
	self.shakeStr, self.shakeLen, self.shakeUntil = strength, sec, os.clock() + sec
end

function Scene:caption(text: string)
	if self.done then
		return
	end
	self.cap.Text = text
	self.cap.MaxVisibleGraphemes = 0
	local n = utf8.len(text) or #text
	task.spawn(function()
		for i = 1, n, 2 do
			if self.done or self.cap.Text ~= text then
				return
			end
			self.cap.MaxVisibleGraphemes = i + 1
			task.wait(0.012)
		end
		self.cap.MaxVisibleGraphemes = -1
	end)
end

function Scene:title(text: string, color: Color3?, sub: string?)
	if self.done then
		return
	end
	if self.titleL then
		self.titleL:Destroy()
	end
	local holder = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.26), ZIndex = 6, Parent = self.gui })
	local l = UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, sub and 0.68 or 1), Font = Enum.Font.FredokaOne, TextScaled = true, Text = text, TextColor3 = color or Color3.fromRGB(255, 215, 60), ZIndex = 6, Parent = holder }, {
		UI.new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(30, 20, 10) }),
	})
	if sub then
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.7), Size = UDim2.fromScale(1, 0.3), Font = Enum.Font.GothamBold, TextScaled = true, Text = sub, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = holder }, {
			UI.new("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0) }),
		})
	end
	local sc = UI.new("UIScale", { Scale = self.calm and 1 or 0.2, Parent = holder })
	if not self.calm then
		TweenService:Create(sc, TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local _ = l
	self.titleL = holder
	return holder
end

function Scene:clearTitle()
	if self.titleL then
		local h = self.titleL
		self.titleL = nil
		local sc = h:FindFirstChildOfClass("UIScale")
		if sc then
			TweenService:Create(sc, TweenInfo.new(0.2), { Scale = 0 }):Play()
		end
		task.delay(0.25, function()
			h:Destroy()
		end)
	end
end

function Scene:flash(color: Color3?, sec: number?)
	if UI.settings.reduceFlashing then
		return
	end
	self.flashF.BackgroundColor3 = color or Color3.new(1, 1, 1)
	self.flashF.BackgroundTransparency = 0.15
	TweenService:Create(self.flashF, TweenInfo.new(sec or 0.4), { BackgroundTransparency = 1 }):Play()
end

function Scene:fade(alpha: number, sec: number)
	TweenService:Create(self.fadeF, TweenInfo.new(sec), { BackgroundTransparency = 1 - alpha }):Play()
end

function Scene:sound(name: string, vol: number?)
	UI.sound(name, vol)
end

function Scene:skip()
	if self.done or self.skipped then
		return
	end
	self.skipped = true
	if self.opts.onSkip then
		task.spawn(self.opts.onSkip)
	end
	self:finish()
end

function Scene:finish(quiet: boolean?)
	if self.done then
		return
	end
	self.done = true
	if active == self then
		active = nil
	end
	for _, tw in ipairs(self.tweens) do
		tw:Cancel()
	end
	RunService:UnbindFromRenderStep("BrainCineShake")
	RunService:UnbindFromRenderStep("BrainCineFollow")
	ContextActionService:UnbindAction("BrainCineSkip")
	if self.ctl then
		self.ctl:Enable()
	end
	local cam = self.cam
	cam.FieldOfView = self.fovWas
	-- vacation fixes: only hand the camera back if this scene took it (a milestone pop-up during a
	-- conversation used to snap the conversation's camera back to the player)
	if self.movedCam then
		cam.CameraType = Enum.CameraType.Custom
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
	UI.gui.Enabled = self.hudWas or UI.gui.Enabled
	if quiet then
		self.gui:Destroy()
	else
		TweenService:Create(self.fadeF, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		for _, b in ipairs({ self.top, self.bottom }) do
			b:ClearAllChildren()
			TweenService:Create(b, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		end
		if self.titleL then
			self.titleL:Destroy()
		end
		task.delay(0.35, function()
			self.gui:Destroy()
		end)
	end
	if self.opts.onDone then
		task.spawn(self.opts.onDone, self.skipped)
	end
end

---------------------------------------------------------------------
-- small 3D helpers for staging
---------------------------------------------------------------------
function Cine.burst(at: Vector3, color: Color3?, count: number?, kind: string?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = at
	p.Parent = workspace.CurrentCamera
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color or Color3.new(1, 1, 1))
	e.LightEmission = kind == "smoke" and 0 or 0.4
	e.Size = kind == "smoke" and NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 7) }) or NumberSequence.new(0.5, 0.2)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, kind == "smoke" and 0.2 or 0), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(kind == "smoke" and 4 or 18, kind == "smoke" and 10 or 34)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(kind == "smoke" and 0.8 or 0.6, kind == "smoke" and 1.4 or 1.2)
	e.Acceleration = kind == "smoke" and Vector3.new(0, 4, 0) or Vector3.new(0, -30, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Rate = 0
	e.Parent = p
	e:Emit(math.floor((count or 40) * math.max(0.3, UI.effects())))
	task.delay(2.5, function()
		p:Destroy()
	end)
end

function Cine.confetti(at: Vector3)
	for _, c in ipairs({ Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 200, 255), Color3.fromRGB(120, 230, 120) }) do
		Cine.burst(at, c, 18)
	end
end

-- hide or show the local character (local only; others still see you)
local hideConn = nil
function Cine.hideChar(hidden: boolean)
	local char = player.Character
	if hideConn then
		hideConn:Disconnect()
		hideConn = nil
	end
	if not char then
		return
	end
	if hidden then -- parts added while hidden (an animal body built a moment later) stay hidden too
		hideConn = char.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 1
			end
		end)
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

return Cine
