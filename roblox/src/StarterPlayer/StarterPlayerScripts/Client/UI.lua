-- UI: the look of every screen. The whole interface re-themes with your brain:
--   genius   = elegant ivory + navy, serif
--   smart    = clean navy + gold
--   average  = modern glassy purple
--   cashgrab = LOUD neon gradients, chunky outlines, shine
--   nonsense = grey crayon, wobbly, falling apart
-- Works with touch, mouse/keyboard and controller.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local UI = {}

UI.state = nil
UI.settings = { music = 0.5, sfx = 0.8, reduceFlashing = false, largeText = false, extraTime = false }

---------------------------------------------------------------------
-- Themes
---------------------------------------------------------------------
UI.Themes = {
	average = {
		bg = Color3.fromRGB(20, 18, 34),
		panel = Color3.fromRGB(38, 32, 66),
		panel2 = Color3.fromRGB(58, 48, 98),
		accent = Color3.fromRGB(150, 90, 255),
		accent2 = Color3.fromRGB(70, 160, 255),
		text = Color3.fromRGB(248, 245, 255),
		muted = Color3.fromRGB(180, 170, 210),
		stroke = Color3.fromRGB(190, 160, 255),
		strokeT = 0.55,
		font = Enum.Font.GothamBold,
		title = Enum.Font.FredokaOne,
		body = Enum.Font.GothamMedium,
		radius = 16,
		strokeW = 2,
		bgT = 0.08,
	},
	smart = {
		bg = Color3.fromRGB(14, 22, 40),
		panel = Color3.fromRGB(24, 38, 66),
		panel2 = Color3.fromRGB(36, 56, 94),
		accent = Color3.fromRGB(230, 180, 70),
		accent2 = Color3.fromRGB(80, 140, 220),
		text = Color3.fromRGB(240, 244, 252),
		muted = Color3.fromRGB(160, 175, 205),
		stroke = Color3.fromRGB(230, 190, 100),
		strokeT = 0.5,
		font = Enum.Font.GothamBold,
		title = Enum.Font.GothamBlack, -- 1.8.3: one font family (no serif fallback look)
		body = Enum.Font.Gotham,
		radius = 12,
		strokeW = 1.5,
		bgT = 0.06,
	},
	genius = {
		bg = Color3.fromRGB(246, 242, 232),
		panel = Color3.fromRGB(236, 230, 216),
		panel2 = Color3.fromRGB(222, 214, 196),
		accent = Color3.fromRGB(255, 200, 61), -- 1.9: gold (the old navy vanished on the dark kit panels)
		accent2 = Color3.fromRGB(120, 95, 50),
		text = Color3.fromRGB(28, 30, 38),
		muted = Color3.fromRGB(110, 105, 95),
		stroke = Color3.fromRGB(150, 130, 90),
		strokeT = 0.3,
		font = Enum.Font.GothamBold,
		title = Enum.Font.GothamBlack,
		body = Enum.Font.GothamMedium,
		radius = 6,
		strokeW = 1,
		bgT = 0.02,
	},
	cashgrab = {
		bg = Color3.fromRGB(255, 40, 160),
		panel = Color3.fromRGB(255, 205, 0),
		panel2 = Color3.fromRGB(0, 220, 120),
		accent = Color3.fromRGB(0, 200, 255),
		accent2 = Color3.fromRGB(255, 120, 0),
		text = Color3.fromRGB(255, 255, 255),
		muted = Color3.fromRGB(255, 255, 200),
		stroke = Color3.fromRGB(0, 0, 0),
		strokeT = 0,
		font = Enum.Font.FredokaOne,
		title = Enum.Font.FredokaOne,
		body = Enum.Font.FredokaOne,
		radius = 22,
		strokeW = 4,
		bgT = 0,
		textStroke = true,
		shine = true,
	},
	cozy = {
		bg = Color3.fromRGB(255, 244, 250),
		panel = Color3.fromRGB(255, 226, 238),
		panel2 = Color3.fromRGB(255, 200, 225),
		accent = Color3.fromRGB(255, 110, 165),
		accent2 = Color3.fromRGB(110, 190, 255),
		text = Color3.fromRGB(70, 40, 80),
		muted = Color3.fromRGB(150, 110, 150),
		stroke = Color3.fromRGB(255, 150, 195),
		strokeT = 0,
		font = Enum.Font.FredokaOne,
		title = Enum.Font.FredokaOne,
		body = Enum.Font.GothamBold,
		radius = 18,
		strokeW = 2.5,
		bgT = 0.02,
	},
	nonsense = {
		bg = Color3.fromRGB(150, 150, 150),
		panel = Color3.fromRGB(175, 175, 175),
		panel2 = Color3.fromRGB(195, 195, 195),
		accent = Color3.fromRGB(120, 120, 120),
		accent2 = Color3.fromRGB(100, 100, 100),
		text = Color3.fromRGB(30, 30, 30),
		muted = Color3.fromRGB(70, 70, 70),
		stroke = Color3.fromRGB(40, 40, 40),
		strokeT = 0,
		font = Enum.Font.Cartoon,
		title = Enum.Font.Cartoon,
		body = Enum.Font.Cartoon,
		radius = 2,
		strokeW = 3,
		bgT = 0,
		wobble = true,
	},
}
-- 1.9 UI overhaul (a fresh "harsh judge" review: docs/UI judge review.md): the root cause of the
-- "UI feels bad" complaint was that every look had its own panels, corners, outlines, gradients and
-- fonts. Now every look shares ONE calm design kit; only the accent colour (and the world style)
-- still changes with your brain level.
local KIT = {
	bg = Color3.fromRGB(27, 32, 48), -- #1B2030 panels
	panel = Color3.fromRGB(34, 40, 58),
	panel2 = Color3.fromRGB(42, 49, 71), -- #2A3147 buttons
	text = Color3.fromRGB(245, 246, 250),
	muted = Color3.fromRGB(160, 168, 190),
	stroke = Color3.new(1, 1, 1),
	strokeT = 0.88, -- 2 px white at 12%
	strokeW = 2,
	radius = 12,
	bgT = 0.08,
	font = Enum.Font.GothamBold,
	title = Enum.Font.GothamBlack,
	body = Enum.Font.GothamMedium,
	textStroke = false,
	shine = false,
	wobble = false,
}
for _, theme in pairs(UI.Themes) do
	for k, v in pairs(KIT) do
		theme[k] = v
	end
	theme.accent2 = theme.accent2 or theme.accent
end
UI.tier = "average"
UI.T = UI.Themes.average

-- Kept for older code: semantic colors that don't change with the theme
UI.Colors = {
	good = Color3.fromRGB(70, 210, 120),
	bad = Color3.fromRGB(255, 80, 100),
	gold = Color3.fromRGB(255, 200, 60),
}
setmetatable(UI.Colors, {
	__index = function(_, k)
		return UI.T[k]
	end,
})

local themeListeners = {}
function UI.onTheme(fn)
	table.insert(themeListeners, fn)
end

function UI.setTier(tier: string)
	if not UI.Themes[tier] or tier == UI.tier then
		return
	end
	UI.tier = tier
	UI.T = UI.Themes[tier]
	for _, fn in ipairs(themeListeners) do
		task.spawn(fn, UI.T)
	end
end

---------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------
---------------------------------------------------------------------
-- Device scale: the whole interface shrinks on phones and grows a bit on big screens.
-- Designed for a 1000x462 screen (a phone held sideways).
---------------------------------------------------------------------
UI.D = 1
local scaleListeners = {}
function UI.onScale(fn)
	table.insert(scaleListeners, fn)
	fn(UI.D)
end
-- bug sweep: positions measured from Roblox's top bar (UI.mockY) are re-done when the top bar size arrives late
-- or changes, not only when the device scale changes (on PC the scale never changes)
local function refireScale()
	for _, fn in ipairs(scaleListeners) do
		task.spawn(fn, UI.D)
	end
end
pcall(function()
	game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(refireScale)
end)
task.delay(1.5, refireScale)
local function computeScale()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1000, 462)
	-- 1.9.6 (user: "the UI we decided looked way better"): the mockups were drawn at full size for a phone held
	-- sideways (844x390). The UI used to be sized for 1000x462, so phones drew it at ~75%: small, thin text. Now
	-- phones get the mockup size (Config.UI.DesignSize); big screens still stop at MaxDeviceScale.
	local ds = Config.UI.DesignSize or Vector2.new(1000, 462)
	local d = math.min(v.X / ds.X, v.Y / ds.Y)
	-- 1.7: never shrink below 0.7, so buttons stay thumb-sized on small phones
	d = math.clamp(d, Config.UI.MinDeviceScale, Config.UI.MaxDeviceScale or 1)
	if math.abs(d - UI.D) > 0.01 then
		UI.D = d
		for _, fn in ipairs(scaleListeners) do
			task.spawn(fn, d)
		end
	end
end
task.defer(function()
	computeScale()
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(computeScale)
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		computeScale()
		if workspace.CurrentCamera then
			workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(computeScale)
		end
	end)
end)
computeScale()

-- 1.7 fix: the 48 px touch minimum, measured AFTER the device scale shrinks the UI on phones
-- batch 2 rebuild: a screen position measured on the mockup (which has no Roblox top bar) -> a real offset in
-- BrainUI (which starts UNDER the top bar). The centre and right of the top bar are empty, so the goal line,
-- the corner buttons and the phone go up there like in the mockup.
function UI.mockY(y: number): number
	local inset = game:GetService("GuiService"):GetGuiInset()
	return math.max(4 - inset.Y, y * UI.D - inset.Y)
end
function UI.minTouch(): number
	-- mockup pixels (the device scale is applied once, by UIScale); on small phones a bit bigger so a button is
	-- never under Config.UI.MinTouchReal real pixels (at the mockup size nothing changes)
	return math.max(Config.UI.MinTouch, math.ceil((Config.UI.MinTouchReal or 40) / math.max(0.1, UI.D)))
end

-- Adds a UIScale that follows the device scale (times an optional extra factor)
function UI.autoScale(inst, extra: number?)
	local sc = inst:FindFirstChild("DeviceScale") or Instance.new("UIScale")
	sc.Name = "DeviceScale"
	sc.Parent = inst
	UI.onScale(function(d)
		sc.Scale = d * (extra or 1)
	end)
	return sc
end

UI.gui = Instance.new("ScreenGui")
UI.gui.Name = "BrainUI"
UI.gui.ResetOnSpawn = false
UI.gui.IgnoreGuiInset = false
-- 1.7: keep everything clear of the notch, the Dynamic Island and Roblox's top bar
pcall(function()
	UI.gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
end)
UI.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
UI.gui.Parent = player:WaitForChild("PlayerGui")

function UI.new(className: string, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(inst, radius: number?)
	local c = inst:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or UI.T.radius)
	c.Parent = inst
	return inst
end

function UI.stroke(inst, color: Color3?, thickness: number?, transparency: number?)
	local s = inst:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.Color = color or UI.T.stroke
	s.Thickness = thickness or UI.T.strokeW
	s.Transparency = transparency or UI.T.strokeT
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return inst
end

-- top-to-bottom shine gradient
function UI.gradient(inst, c1: Color3, c2: Color3?, rotation: number?)
	local g = inst:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2 or c1)
	g.Rotation = rotation or 90
	g.Parent = inst
	return g
end

local function lighten(c: Color3, a: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), a)
end
local function darken(c: Color3, a: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), a)
end
UI.lighten = lighten
UI.darken = darken

-- 1.7: a phone = the short side of the screen is small (TouchEnabled is also true on touch PCs)
function UI.isPhone(): boolean
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1000, 462)
	return math.min(v.X, v.Y) < Config.UI.PhoneShortSide
end

-- 1.7: one switch for "calm motion": Roblox's Reduced Motion setting, or the Effects slider at 0
function UI.reducedMotion(): boolean
	local ok, on = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	if ok and on then
		return true
	end
	return UI.effects() <= 0
end

-- 1.7: Effects intensity (0..1) from Settings. Shake, glitch, scramble and ads scale with it.
function UI.effects(): number
	local v = UI.settings and UI.settings.fxIntensity
	if typeof(v) ~= "number" then
		return 1
	end
	return math.clamp(v, 0, 1)
end

function UI.textSize(base: number): number
	local size = UI.settings.largeText and math.floor(base * 1.25) or base
	-- 1.7: readable on phones (after the device scale shrinks it)
	if UI.isPhone() then
		size = math.max(size, Config.UI.MinPhoneText) -- (mockup pixels, like everything else)
	end
	return size
end

function UI.styleText(t)
	t.Font = t:GetAttribute("Title") and UI.T.title or (t:GetAttribute("Body") and UI.T.body or UI.T.font)
	if UI.T.textStroke then
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = Color3.new(0, 0, 0)
	else
		t.TextStrokeTransparency = 1
	end
end

function UI.label(parent, text: string, props)
	local l = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = UI.T.text,
		Font = UI.T.body,
		TextSize = UI.textSize(16),
		TextWrapped = true,
		RichText = true,
		Size = UDim2.new(1, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	l:SetAttribute("Body", true)
	UI.styleText(l)
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end

-- Buttons: gradient, outline, bounce on press/hover/controller-select.
function UI.button(parent, text: string, onClick, props)
	local T = UI.T
	local b = UI.new("TextButton", {
		Text = text,
		TextColor3 = T.text,
		TextSize = UI.textSize(16),
		TextWrapped = true,
		RichText = true,
		BackgroundColor3 = T.panel2,
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 0, (Config.UIPassPhone and Config.UIPassPhone.MainButtonH) or 46), -- UI review A #8: main buttons ~56 px (was 46)
		Selectable = true,
		Parent = parent,
	})
	UI.styleText(b)
	UI.corner(b)
	UI.stroke(b)
	local scale = UI.new("UIScale", { Parent = b })
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	-- 1.7: every tappable button is at least thumb-sized
	-- (UI review A #8: and never under Config.UIPassPhone.SmallButtonMin, 44 px)
	local minH = math.max(UI.minTouch(), (Config.UIPassPhone and Config.UIPassPhone.SmallButtonMin) or 0)
	if b.Size.Y.Scale == 0 and b.Size.Y.Offset < minH then
		b.Size = UDim2.new(b.Size.X.Scale, math.max(b.Size.X.Offset, b.Size.X.Scale == 0 and minH or 0), 0, minH)
	end
	-- UI pass (Dec 13) #11: ...and never a giant slab on a phone (some were 70-110 px tall and pushed text off the card)
	local capH = Config.UIPass and Config.UIPass.MaxButtonHPhone or 0
	if capH > 0 and UI.isPhone() and b.Size.Y.Scale == 0 and b.Size.Y.Offset > capH and b.AutomaticSize == Enum.AutomaticSize.None
		and not string.find(b.Text, "\n") then -- (tall buttons with two lines of text keep their height)
		b.Size = UDim2.new(b.Size.X.Scale, b.Size.X.Offset, 0, math.max(capH, UI.minTouch()))
		if not b.TextScaled and b.TextSize > capH - 16 then
			b.TextSize = math.max(14, capH - 16)
		end
	end
	local base = b.BackgroundColor3
	UI.gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210), 90)
	if T.shine then
		UI.gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170), 90)
	end
	if T.wobble and UI.effects() > 0 and not UI.reducedMotion() then
		b.Rotation = math.random(-3, 3)
	end
	local function tweenScale(s: number)
		if UI.reducedMotion() then
			scale.Scale = 1
			return
		end
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = s }):Play()
	end
	b.MouseEnter:Connect(function()
		tweenScale(1.04)
		b.BackgroundColor3 = lighten(base, 0.12)
	end)
	b.MouseLeave:Connect(function()
		tweenScale(1)
		b.BackgroundColor3 = base
	end)
	b.SelectionGained:Connect(function()
		tweenScale(1.06)
		b.BackgroundColor3 = lighten(base, 0.15)
	end)
	b.SelectionLost:Connect(function()
		tweenScale(1)
		b.BackgroundColor3 = base
	end)
	b.MouseButton1Down:Connect(function()
		tweenScale(0.93)
	end)
	b.MouseButton1Up:Connect(function()
		tweenScale(1)
	end)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		-- remember colors set by callers (selected answers etc.)
		local c = b.BackgroundColor3
		if c ~= lighten(base, 0.12) and c ~= lighten(base, 0.15) then
			base = c
		end
	end)
	if onClick then
		local busy = false
		b.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			UI.sound("Click", 0.35) -- 1.9.3: a soft click (every button used the cartoon boing)
			task.spawn(function()
				local ok, err = pcall(onClick, b)
				if not ok then
					warn(err)
				end
				busy = false
			end)
		end)
	end
	return b
end

-- Small rounded "chip" label
function UI.chip(parent, text: string, color: Color3?, props)
	local c = UI.new("TextLabel", {
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = UI.textSize(14),
		RichText = true,
		BackgroundColor3 = color or UI.T.accent,
		Size = UDim2.fromOffset(10, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = parent,
	}, {
		UI.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
	UI.styleText(c)
	UI.corner(c, 12)
	for k, v in pairs(props or {}) do
		c[k] = v
	end
	return c
end

-- Soft drop shadow behind a frame
function UI.shadow(frame)
	local s = UI.new("Frame", {
		Name = "Shadow",
		AnchorPoint = frame.AnchorPoint,
		Position = frame.Position + UDim2.fromOffset(0, 6),
		Size = frame.Size,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		ZIndex = math.max(0, frame.ZIndex - 1),
		Parent = frame.Parent,
	})
	UI.corner(s, UI.T.radius + 2)
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("UISizeConstraint") then
			c:Clone().Parent = s
		end
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		s.Visible = frame.Visible
	end)
	frame.Destroying:Connect(function()
		s:Destroy()
	end)
	return s
end

---------------------------------------------------------------------
-- Sounds
---------------------------------------------------------------------
local lastVariant = {}
function UI.sound(name: string?, volumeScale: number?)
	if not name then
		return
	end
	local id = Config.Sounds[name]
	-- 1.9.3: pick one of several versions (never the same one twice in a row) and vary the pitch a little
	local variants = Config.SoundVariants and Config.SoundVariants[name]
	if variants and #variants > 1 then
		local pick = variants[math.random(1, #variants)]
		if pick == lastVariant[name] then
			pick = variants[(table.find(variants, pick) % #variants) + 1]
		end
		lastVariant[name] = pick
		id = pick
	end
	if not id or id == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = (UI.settings.sfx or 0.8) * (volumeScale or 1)
	if name ~= "TypeTick" then
		local j = Config.SoundPitchJitter or 0
		s.PlaybackSpeed = 1 + (math.random() * 2 - 1) * j
	end
	s.Parent = SoundService
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(15, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

---------------------------------------------------------------------
-- Toasts: slide in from the right
---------------------------------------------------------------------
local toastHolder = UI.new("Frame", {
	Name = "Toasts",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0), -- 1.9.3 (user: notifications took way too much space): top-RIGHT, out of your view
	Position = UDim2.new(1, -12, 0, 120),
	Size = UDim2.new(0.3, 0, 0, 10),
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 50,
	Parent = UI.gui,
}, {
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(240, 200), MinSize = Vector2.new(160, 0) }),
})
-- 1.8.1: toasts sit just under the goal line, whatever the screen size
local toastTop = UDim2.new(0.5, 0, 0, 74)
UI.onScale(function(d)
	toastTop = UDim2.new(1, -12, 0, 16 + 66 * d) -- 1.9.3: top-right, just under the round buttons
	toastHolder.Position = toastTop
end)
UI.autoScale(toastHolder)

local toastOrder = 0
-- 1.8.1 (user feedback "too many, too big, too long"): small top toasts, at most MaxToasts at once,
-- about 3 s each, repeats merged ("×4"), and Settings → "Fewer notifications" drops routine ones.
local liveToasts = {} -- { {text, holder, label, count, base, timer} }, oldest first
local function isLowValue(text: string): boolean
	for _, word in ipairs(Config.UI.ToastLowValue) do
		if string.find(string.lower(text), word, 1, true) then
			return true
		end
	end
	return false
end
function UI.toast(text: string, color: Color3?, seconds: number?)
	text = tostring(text or "")
	if text == "" then
		return
	end
	if (not UI.settings or UI.settings.fewerToasts ~= false) and isLowValue(text) then
		return -- routine news (interest, bills…): the phone shows it instead
	end
	local life = seconds and math.min(seconds, Config.UI.ToastSeconds + 1) or Config.UI.ToastSeconds
	-- the same message again: bump its counter instead of adding another card
	for _, t in ipairs(liveToasts) do
		if t.base == text and t.holder.Parent then
			t.count += 1
			t.label.Text = text .. "  ×" .. t.count
			t.until_ = os.clock() + life
			return
		end
	end
	-- 1.9.1 test fix: while a pop-up is open, toasts sit at the bottom so they never cover its title
	-- 1.9.3: always the same small corner (top-right), pop-up or not
	toastHolder.AnchorPoint = Vector2.new(1, 0)
	toastHolder.Position = toastTop
	while #liveToasts >= Config.UI.MaxToasts do
		local old = table.remove(liveToasts, 1)
		if old.holder.Parent then
			old.holder:Destroy()
		end
	end
	toastOrder += 1
	local T = UI.T
	local holder = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = toastOrder, ZIndex = 50, Parent = toastHolder })
	local card = UI.new("Frame", {
		BackgroundColor3 = T.bg,
		BackgroundTransparency = math.max(T.bgT or 0, 0.15),
		Position = UDim2.fromScale(0, -0.3),
		Size = UDim2.new(1, 0, 0, 10),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 50,
		Parent = holder,
	}, {
		UI.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }),
	})
	UI.corner(card, 10)
	local bar = UI.new("Frame", { BackgroundColor3 = color or T.accent, Position = UDim2.new(0, -12, 0, -6), Size = UDim2.new(0, 4, 1, 12), ZIndex = 51, Parent = card })
	UI.corner(bar, 2)
	local l = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = T.text,
		TextSize = UI.textSize(13),
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 51,
		Parent = card,
	})
	UI.new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, UI.textSize(13) * 2 + 6), Parent = l }) -- 1.9.3: at most 2 lines
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l:SetAttribute("Body", true)
	UI.styleText(l)
	-- 1.9.1 toasts follow the pop-up style; smart players (glass / clean) get phone-notification cards
	pcall(function()
		local key = UI.popupStyle()
		local P = UI.PopStyles[key]
		if P then -- 1.9.3 Brain Kit: every toast is the same dark card with the tier's accent bar
			card.BackgroundColor3 = P.bg
			card.BackgroundTransparency = 0.05
			UI.corner(card, math.min(P.radius, 16))
			l.TextColor3 = P.text
			UI.stroke(card, P.stroke, math.min(P.strokeW, 3), P.strokeT)
			if P.look == "toy" or P.look == "cashgrab" then
				UI.addLip(card, P.stroke, 3) -- (batch 2: the mockup raised edge on notifications too)
			end
			if P.font then
				l.Font = P.font
			elseif P.face then
				l.FontFace = Font.new(P.face)
			end
			bar.BackgroundColor3 = color or P.line
		end
	end)
	-- 1.9.1 quality of life: tap a toast to dismiss it
	local tapOff = UI.new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 53, Parent = card })
	tapOff.Activated:Connect(function()
		holder:Destroy()
	end)
	local entry = { base = text, holder = holder, label = l, count = 1, until_ = os.clock() + life }
	table.insert(liveToasts, entry)
	if not UI.reducedMotion() then
		TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0, 0) }):Play()
	else
		card.Position = UDim2.fromScale(0, 0)
	end
	task.spawn(function()
		while holder.Parent and os.clock() < entry.until_ do
			task.wait(0.25)
		end
		local i = table.find(liveToasts, entry)
		if i then
			table.remove(liveToasts, i)
		end
		if holder.Parent then
			holder:Destroy()
		end
	end)
end

---------------------------------------------------------------------
-- Modals (one at a time). Controller: B closes, first button selected.
---------------------------------------------------------------------
local current = nil
-- batch 2 #4: pop-ups the GAME opens by itself (a server event, a timer) wait in line while another
-- pop-up, the phone or a minigame is open, and show one at a time when it closes. A pop-up you open
-- yourself (tapped a button in the last moment) still replaces the open one, like before.
local waiting = {} -- built but hidden pop-ups, oldest first
local lastInput = -math.huge
UserInputService.InputBegan:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then
		lastInput = os.clock()
	end
end)
local activate -- (set below) makes a built pop-up the current one and shows it

function UI.closeModal()
	if current then
		local c = current
		current = nil
		UI.popupOpen = false
		ContextActionService:UnbindAction("BrainCloseModal")
		GuiService.SelectedObject = nil
		if c.onClose then
			pcall(c.onClose)
		end
		local scale = c.frame:FindFirstChildOfClass("UIScale")
		if scale then
			TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 0.9 * UI.D }):Play()
		end
		task.delay(0.1, function()
			c.backdrop:Destroy()
		end)
		-- the next pop-up in line (skip any whose screen already went away)
		task.delay(0.15, function()
			if current then
				return
			end
			while #waiting > 0 do
				local nextOne = table.remove(waiting, 1)
				if nextOne.backdrop.Parent then
					activate(nextOne)
					return
				end
			end
		end)
	end
end

function UI.waitingCount(): number
	return #waiting
end

function UI.isModalOpen(): boolean
	return current ~= nil
end

---------------------------------------------------------------------
-- UI pass (Dec 13) #2: the HUD (player card, goal line, objective, Quick Play, stress bar) hides while the phone,
-- a pop-up or a minigame is open. Screens that are not UI.modal pop-ups can ask too: UI.setHudBusy("myScreen", true)
-- when they open and UI.setHudBusy("myScreen", false) when they close. HUD parts read UI.hudHidden() and listen
-- with UI.onHudHidden(fn).
---------------------------------------------------------------------
local hudBusy = {} -- [key] = true
local hudHiddenNow = false
local hudListeners = {}
local hudClearSince = nil
function UI.setHudBusy(key: string, on: boolean)
	hudBusy[key] = on and true or nil
end
function UI.hudHidden(): boolean
	return hudHiddenNow
end
function UI.onHudHidden(fn)
	table.insert(hudListeners, fn)
end
game:GetService("RunService").Heartbeat:Connect(function()
	local cfg = Config.UIPass
	local open = current ~= nil and current.backdrop ~= nil and current.backdrop.Parent ~= nil -- (a destroyed pop-up never keeps the HUD hidden)
	local want = cfg ~= nil and cfg.HideHudBehindMenus == true and (open or next(hudBusy) ~= nil)
	if want then
		hudClearSince = nil
		if hudHiddenNow then
			return
		end
	elseif not hudHiddenNow then
		return
	else
		-- (wait a moment before showing it again: one pop-up often closes right before the next one opens)
		hudClearSince = hudClearSince or os.clock()
		if os.clock() - hudClearSince < (cfg and cfg.HudShowDelay or 0.25) then
			return
		end
		hudClearSince = nil
	end
	hudHiddenNow = want
	for _, fn in ipairs(hudListeners) do
		task.spawn(fn, want)
	end
end)

---------------------------------------------------------------------
-- 1.9.1 pop-up styles by brain level (user picked from docs/screens/popup-styles/: "integrate all of
-- them according to how smart/dumb you are"). Low brain = loud and silly, high brain = calm and real:
--   neon (Lose, really dumb) · bubbly (Lose, and animals) · storybook (new / average, matches the start town)
--   glass (smart, IQ 100+) · clean dark card (really smart, IQ 135+)
-- Toasts use the same style, and smart players (IQ 100+) get phone-notification toasts.
-- Only ordinary pop-ups are skinned: the phone, minigames and other big screens keep their own look.
---------------------------------------------------------------------
-- 1.9.3 BRAIN KIT (docs/UI review.md): every pop-up shares ONE base: dark card, light text, the same
-- buttons and the same red close button. Brain level only changes the accent line, roundness, outline
-- and title font, never the colours of the body (the cream / yellow / white / neon skins made the game
-- look "all over the place").
---------------------------------------------------------------------
-- 1.9.6 BRAIN LOOKS (user, Dec 2, from the mockups on the "Brain game UI: 3 looks" page: "make them appear
-- based on how smart/dumb you are"). The whole HUD and every pop-up follow your brain:
--   really smart (Gain, IQ 135+)  -> fancy    : white marble + gold, serif titles, soft shadows
--   a bit smart  (Gain, IQ 100+)  -> glass    : dark see-through glass, light edge, soft shadows
--   regular      (start / low)    -> toy      : chunky blue, dark outline, a raised 3D edge
--   medium dumb  (Lose)           -> cashgrab : neon purple/pink/orange, yellow outline, pink glow
--   really dumb  (Lose < 45B, animals) -> washed : flat greys, faded (prices and buttons stay clear)
-- Depth: `shadow` = a soft dark copy behind the panel, `lip` = a solid darker edge under it (toy feel),
-- `glow` = a coloured halo around it. `pop` holds the pop-up colours (white body + dark text = light).
---------------------------------------------------------------------
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
UI.Looks = {
	fancy = {
		card1 = rgb(255, 255, 255), card2 = rgb(239, 231, 214), cardT = 0,
		stroke = rgb(217, 178, 90), strokeW = 2, strokeT = 0, radius = 14,
		shadow = rgb(60, 40, 0), shadowT = 0.62, shadowY = 8,
		text = rgb(43, 36, 22), muted = rgb(110, 96, 64),
		font = Enum.Font.GothamBold, title = Enum.Font.Merriweather, body = Enum.Font.GothamMedium,
		titleFace = "rbxasset://fonts/families/Merriweather.json", -- a bold serif for titles (Garamond was thin)
		inner = rgb(251, 247, 238), innerT = 0, accent = rgb(217, 178, 90),
		prim1 = rgb(246, 227, 168), prim2 = rgb(184, 145, 60), primText = rgb(60, 42, 8), primStroke = rgb(184, 145, 60),
		close1 = rgb(246, 227, 168), close2 = rgb(184, 145, 60),
		tile1 = rgb(255, 255, 255), tile2 = rgb(239, 231, 214), badge1 = rgb(246, 227, 168), badge2 = rgb(184, 145, 60),
		pop = { bg1 = rgb(255, 255, 255), bg2 = rgb(244, 237, 222), head1 = rgb(255, 255, 255), head2 = rgb(247, 240, 225), title = rgb(43, 36, 22), text = rgb(43, 36, 22), muted = rgb(110, 96, 64), row = rgb(255, 255, 255), btn = rgb(236, 226, 200), btnText = rgb(43, 36, 22), light = true },
	},
	glass = {
		card1 = rgb(34, 42, 66), card2 = rgb(16, 20, 34), cardT = 0.12,
		stroke = rgb(255, 255, 255), strokeW = 1, strokeT = 0.82, radius = 16,
		shadow = rgb(0, 0, 0), shadowT = 0.55, shadowY = 8,
		text = rgb(255, 255, 255), muted = rgb(196, 203, 224),
		font = Enum.Font.GothamBold, title = Enum.Font.GothamBlack, body = Enum.Font.GothamMedium,
		inner = rgb(255, 255, 255), innerT = 0.93, accent = rgb(77, 168, 255),
		prim1 = rgb(95, 180, 255), prim2 = rgb(47, 126, 240), primText = rgb(255, 255, 255),
		close1 = rgb(255, 107, 125), close2 = rgb(226, 58, 82),
		tile1 = rgb(40, 50, 80), tile2 = rgb(16, 20, 34), badge1 = rgb(255, 159, 196), badge2 = rgb(229, 80, 138),
		pop = { bg1 = rgb(35, 43, 69), bg2 = rgb(22, 27, 44), head1 = rgb(48, 74, 120), head2 = rgb(35, 43, 69), title = rgb(255, 255, 255), text = rgb(255, 255, 255), muted = rgb(170, 180, 212), row = rgb(46, 55, 84), btn = rgb(62, 74, 107), btnText = rgb(255, 255, 255), light = false },
	},
	toy = {
		card1 = rgb(79, 141, 255), card2 = rgb(47, 95, 224), cardT = 0,
		stroke = rgb(18, 36, 94), strokeW = 3, strokeT = 0, radius = 17, -- (17 + the 3 px border = the mockup 20)
		lip = rgb(18, 36, 94), lipY = 6, -- (the mockup card: 0 6px 0 #12245e)
		shadow = rgb(0, 0, 0), shadowT = 0.72, shadowY = 10, -- (and 0 10px 18px rgba(0,0,0,.35))
		text = rgb(255, 255, 255), muted = rgb(214, 226, 255),
		font = Enum.Font.FredokaOne, title = Enum.Font.FredokaOne, body = Enum.Font.FredokaOne,
		inner = rgb(28, 60, 158), innerT = 0, accent = rgb(255, 210, 63),
		prim1 = rgb(126, 227, 106), prim2 = rgb(47, 179, 76), primText = rgb(255, 255, 255), primStroke = rgb(18, 36, 94),
		close1 = rgb(255, 122, 138), close2 = rgb(238, 51, 80),
		tile1 = rgb(180, 139, 255), tile2 = rgb(122, 77, 255), badge1 = rgb(255, 179, 208), badge2 = rgb(255, 95, 158),
		pop = { bg1 = rgb(255, 255, 255), bg2 = rgb(238, 244, 255), head1 = rgb(79, 141, 255), head2 = rgb(47, 95, 224), title = rgb(255, 255, 255), text = rgb(18, 36, 94), muted = rgb(60, 79, 134), row = rgb(232, 240, 255), btn = rgb(79, 141, 255), btnText = rgb(255, 255, 255), light = true },
	},
	cashgrab = {
		card1 = rgb(166, 77, 255), card2 = rgb(91, 16, 214), cardT = 0,
		stroke = rgb(255, 230, 0), strokeW = 3, strokeT = 0, radius = 18,
		lip = rgb(43, 5, 112), lipY = 5, glow = rgb(255, 47, 176), glowT = 0.45,
		text = rgb(255, 255, 255), muted = rgb(255, 240, 150),
		font = Enum.Font.FredokaOne, title = Enum.Font.LuckiestGuy, body = Enum.Font.FredokaOne,
		inner = rgb(0, 0, 0), innerT = 0.72, accent = rgb(255, 230, 0),
		prim1 = rgb(255, 47, 176), prim2 = rgb(255, 122, 0), primText = rgb(255, 255, 255), primStroke = rgb(255, 255, 255),
		close1 = rgb(255, 60, 80), close2 = rgb(220, 20, 50),
		tile1 = rgb(166, 77, 255), tile2 = rgb(91, 16, 214), badge1 = rgb(255, 47, 176), badge2 = rgb(255, 122, 0),
		pop = { bg1 = rgb(166, 77, 255), bg2 = rgb(91, 16, 214), head1 = rgb(255, 47, 176), head2 = rgb(255, 122, 0), title = rgb(255, 255, 255), text = rgb(255, 255, 255), muted = rgb(255, 240, 150), row = rgb(120, 40, 220), btn = rgb(255, 47, 176), btnText = rgb(255, 255, 255), light = false },
	},
	washed = {
		card1 = rgb(142, 145, 150), card2 = rgb(142, 145, 150), cardT = 0,
		stroke = rgb(120, 122, 126), strokeW = 1, strokeT = 0.6, radius = 8,
		text = rgb(31, 32, 35), muted = rgb(44, 46, 50),
		font = Enum.Font.GothamMedium, title = Enum.Font.GothamMedium, body = Enum.Font.Gotham,
		inner = rgb(163, 166, 171), innerT = 0, accent = rgb(75, 77, 82),
		prim1 = rgb(90, 92, 97), prim2 = rgb(90, 92, 97), primText = rgb(255, 255, 255),
		close1 = rgb(90, 92, 97), close2 = rgb(90, 92, 97),
		tile1 = rgb(142, 145, 150), tile2 = rgb(142, 145, 150), iconTint = rgb(205, 205, 205), badge1 = rgb(169, 172, 177), badge2 = rgb(169, 172, 177),
		pop = { bg1 = rgb(154, 157, 162), bg2 = rgb(154, 157, 162), head1 = rgb(127, 130, 135), head2 = rgb(127, 130, 135), title = rgb(255, 255, 255), text = rgb(31, 32, 35), muted = rgb(44, 46, 50), row = rgb(176, 179, 184), btn = rgb(90, 92, 97), btnText = rgb(255, 255, 255), light = true },
	},
}

-- which look your brain gets
function UI.lookFor(st): string
	st = st or {}
	local animal = st.stage ~= nil and st.stage ~= "human" and st.stage ~= "barelyhuman"
	if animal or (st.path == "Lose" and (st.cells or math.huge) < Config.UI.NeonBelowCells) then
		return "washed"
	end
	if st.path == "Lose" then
		return "cashgrab"
	end
	if st.path == "Gain" then
		local iq = st.iq or 0
		if iq >= Config.UI.CleanCardIQ then
			return "fancy"
		elseif iq >= Config.UI.GlassIQ then
			return "glass"
		end
	end
	return "toy"
end
function UI.popupStyle(): string
	return UI.lookFor(UI.state)
end
function UI.look()
	return UI.Looks[UI.popupStyle()] or UI.Looks.toy
end

-- the pop-up palette of each look, in the shape the pop-up code reads
UI.PopStyles = {}
for key, L in pairs(UI.Looks) do
	local p = L.pop
	UI.PopStyles[key] = {
		bg = p.bg1, bg2 = p.bg2, header = p.head1, header2 = p.head2, title = p.title, text = p.text, muted = p.muted,
		card = p.row, btn = p.btn, btnText = p.btnText, stroke = L.stroke, strokeT = L.strokeT, strokeW = L.strokeW,
		radius = L.radius, closeBg = L.close2, closeBg1 = L.close1, closeFg = rgb(255, 255, 255), line = L.accent,
		light = p.light, look = key, font = L.font, title_font = L.title, titleFace = L.titleFace, body = L.body,
		prim1 = L.prim1, prim2 = L.prim2, primText = L.primText, primStroke = L.primStroke,
	}
end

-- UI review A (Dec 13) #7: one 3D recipe on every button and card in every look (Config.UIPassPhone.OneRecipe)
function UI.oneRecipe(): boolean
	local UPP = Config.UIPassPhone
	return UPP ~= nil and UPP.OneRecipe == true and Config.UIPass ~= nil and Config.UIPass.Strong3D == true
end

-- UI pass (Dec 13) #11: does this look (a UI.Looks entry or its key) get the stronger 3D blocks?
function UI.strong3D(L): boolean
	local UP = Config.UIPass
	if not (UP and UP.Strong3D) then
		return false
	end
	local key = L
	if type(L) == "table" then
		key = nil
		for k, v in pairs(UI.Looks) do
			if v == L then
				key = k
				break
			end
		end
	end
	if key ~= nil and UI.oneRecipe() then
		return true -- UI review A #7: ONE 3D recipe in all 5 looks (washed too, in its own grey colours)
	end
	return key ~= nil and (UP.Strong3DLooks or {})[key] == true
end

-- DEPTH: a shadow / raised edge / glow that sits BEHIND a panel (a sibling, since a child would draw on top).
-- It follows the panel's real on-screen spot and size (so UIScale and moving panels are fine).
function UI.backing(target: GuiObject, L)
	local old = target.Parent and target.Parent:FindFirstChild(target.Name .. "_Backing")
	if old then
		old:Destroy()
	end
	if not L or not target.Parent then
		return
	end
	-- inside an auto-arranged list or grid the backing would be laid out as one more item: skip it there
	if target.Parent:FindFirstChildWhichIsA("UIGridStyleLayout") then
		return
	end
	local layers = {}
	if L.glow then
		table.insert(layers, { color = L.glow, t = L.glowT or 0.5, spread = 6, y = 0 })
	end
	-- batch 2 rebuild: the border is drawn outside the box, so every layer is widened by it (the lip used to hide
	-- behind the border: 2 of its 5 px showed)
	local bw = (L.strokeT or 0) < 0.9 and (L.strokeW or 0) or 0
	if UI.oneRecipe() and (L.strokeW or 0) < 3 then
		bw = math.max(bw, Config.UIPassPhone.OutlinePx or 2) -- (UI review A #7: paintPanel drew a solid outline)
	end
	local lipColor, lipY = L.lip, L.lipY
	if not lipColor and UI.strong3D(L) then
		-- UI pass #11: the glass and fancy cards get a darker lip under them too (they were flat)
		lipColor, lipY = darken(L.card2 or L.card1, 0.45), (UI.oneRecipe() and Config.UIPassPhone.LipPx) or 4
	end
	if lipColor then
		table.insert(layers, { color = lipColor, t = 0, spread = bw, y = lipY or 5 })
	end
	if L.shadow then
		table.insert(layers, { color = L.shadow, t = L.shadowT or 0.6, spread = 2 + bw, y = L.shadowY or 8 })
		table.insert(layers, { color = L.shadow, t = math.min(0.92, (L.shadowT or 0.6) + 0.22), spread = 6, y = (L.shadowY or 8) + 4 })
	end
	if #layers == 0 then
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = target.Name .. "_Backing"
	holder.Parent = target.Parent
	local frames = {}
	for _, ly in ipairs(layers) do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = ly.color
		f.BackgroundTransparency = ly.t
		f.ZIndex = math.max(0, target.ZIndex - 1)
		f.Active = false
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, (L.radius or 12) + ly.spread)
		c.Parent = f
		f.Parent = target.Parent
		table.insert(frames, { f = f, ly = ly })
	end
	local function sync()
		if not target.Parent then
			holder:Destroy()
			for _, x in ipairs(frames) do
				x.f:Destroy()
			end
			return
		end
		local parent = target.Parent
		local po = parent:IsA("GuiObject") and parent.AbsolutePosition or Vector2.zero
		local p, s = target.AbsolutePosition - po, target.AbsoluteSize
		local vis = target.Visible and s.X > 1
		for _, x in ipairs(frames) do
			x.f.Visible = vis
			-- (the card and pop-ups have their own device scale: the edge and shadow scale with them)
			local sc = target:FindFirstChildOfClass("UIScale")
			local k = sc and sc.Scale or 1
			local sp, yy = x.ly.spread * k, x.ly.y * k
			-- (bug sweep: offsets inside a scaled parent get that scale again: divide it back out)
			local pk, a = 1, parent
			while a and not a:IsA("LayerCollector") do
				local ps = a:FindFirstChildOfClass("UIScale")
				if ps then
					pk *= ps.Scale
				end
				a = a.Parent
			end
			pk = math.max(0.05, pk)
			x.f.Position = UDim2.fromOffset((p.X - sp) / pk, (p.Y - sp + yy) / pk)
			x.f.Size = UDim2.fromOffset((s.X + sp * 2) / pk, (s.Y + sp * 2) / pk)
			local cc = x.f:FindFirstChildOfClass("UICorner")
			if cc then
				cc.CornerRadius = UDim.new(0, ((L.radius or 12) + x.ly.spread) * k)
			end
		end
	end
	local conns = {}
	for _, prop in ipairs({ "AbsolutePosition", "AbsoluteSize", "Visible" }) do
		table.insert(conns, target:GetPropertyChangedSignal(prop):Connect(sync))
	end
	table.insert(conns, target.AncestryChanged:Connect(function()
		if not target:IsDescendantOf(game) then
			for _, cn in ipairs(conns) do
				cn:Disconnect()
			end
			for _, x in ipairs(frames) do
				x.f:Destroy()
			end
			holder:Destroy()
		end
	end))
	holder.Destroying:Connect(function()
		for _, cn in ipairs(conns) do
			cn:Disconnect()
		end
		for _, x in ipairs(frames) do
			if x.f.Parent then
				x.f:Destroy()
			end
		end
	end)
	sync()
end

-- paint a panel in the current look: gradient body, outline, corners and its depth
function UI.paintPanel(f: GuiObject, L, kind: string?)
	L = L or UI.look()
	local c1, c2 = L.card1, L.card2
	if kind == "tile" then
		c1, c2 = L.tile1 or c1, L.tile2 or c2
	elseif kind == "primary" then
		c1, c2 = L.prim1, L.prim2
	elseif kind == "close" then
		c1, c2 = L.close1, L.close2
	elseif kind == "pill" then
		c1, c2 = L.pop.bg1, L.pop.bg2 -- goal lines: the pop-up body colours (toy: white)
	end
	local chunkyLook = (L.strokeW or 0) >= 3
	if UI.oneRecipe() and not chunkyLook and c1 == c2 then
		-- UI review A #7: flat looks (washed) get the soft light top too, in their own colours
		c1 = lighten(c1, 0.12)
	end
	f.BackgroundTransparency = (kind == nil or kind == "tile") and (L.cardT or 0) or 0
	local g = f:FindFirstChild("LookGradient")
	local ownText = (f:IsA("TextLabel") or f:IsA("TextButton") or f:IsA("TextBox")) and f.Text ~= "" and not f:FindFirstChild("DropText")
	if ownText then
		-- a gradient also tints the element's OWN text (white "GO" turned green on green): one solid colour here.
		-- (batch 2 3D pass: once the words are drawn by the DropText copy on top, the gradient comes back below)
		if g then
			g:Destroy()
		end
		f.BackgroundColor3 = c1:Lerp(c2, 0.55)
	else
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		if not g then
			g = Instance.new("UIGradient")
			g.Name = "LookGradient"
			g.Rotation = 90
			g.Parent = f
		end
		g.Color = ColorSequence.new(c1, c2)
	end
	local corner = f:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, kind == "primary" and math.max(8, (L.radius or 12) - 4) or (L.radius or 12))
	corner.Parent = f
	local s = f:FindFirstChild("LookStroke")
	for _, old in ipairs(f:GetChildren()) do
		if old:IsA("UIStroke") and old.Name ~= "LookStroke" then
			old:Destroy()
		end
	end
	if not s then
		s = Instance.new("UIStroke")
		s.Name = "LookStroke"
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = f
	end
	local strokeColor = (kind == "primary" and L.primStroke) or L.stroke
	s.Color = strokeColor or L.stroke
	s.Thickness = (kind == "primary" and not L.primStroke) and 0 or (L.strokeW or 1)
	s.Transparency = (kind == "primary" and not L.primStroke) and 1 or (L.strokeT or 0)
	if UI.oneRecipe() and not chunkyLook then
		-- UI review A #7: the glass / fancy / washed panels get the same dark outline as everything else
		s.Color = darken(c1:Lerp(c2, 0.5), 0.5)
		s.Thickness = math.max(Config.UIPassPhone.OutlinePx or 2, (kind == "primary" and 0) or (L.strokeW or 1))
		s.Transparency = 0
	end
	if kind ~= "primary" and kind ~= "close" then
		UI.backing(f, L)
	end
end

-- HUD parts register here and are repainted whenever your brain moves into another look
local skinned = setmetatable({}, { __mode = "k" })
local lookListeners = {}
function UI.skin(f: GuiObject, kind: string?)
	skinned[f] = kind or "card"
	UI.paintPanel(f, UI.look(), kind)
end
function UI.onLook(fn)
	table.insert(lookListeners, fn)
	fn(UI.look(), UI.popupStyle())
end
local currentLook = nil
function UI.refreshLook()
	local key = UI.popupStyle()
	if key == currentLook then
		return
	end
	currentLook = key
	local L = UI.Looks[key]
	for f, kind in pairs(skinned) do
		if f.Parent then
			pcall(UI.paintPanel, f, L, kind ~= "card" and kind or nil)
		end
	end
	for _, fn in ipairs(lookListeners) do
		task.spawn(fn, L, key)
	end
end

local function lum(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end
local function same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.04
end

-- batch 2 #4: inside pop-ups, one font family (Gotham) and three sizes (big / body / small). Emoji-only
-- and auto-scaled labels (pictures, big numbers) keep their own size.
local function oneTextStyle(d, P)
	if d:GetAttribute("KeepFont") then
		return
	end
	-- (batch 2: auto-fitting text gets the look font too; its size stays auto)
	local bold = d:IsA("TextButton") or d.Font == Enum.Font.GothamBold or d.Font == Enum.Font.GothamBlack or d.Font == Enum.Font.FredokaOne or d.Font == Enum.Font.GothamMedium
	-- 1.9.6: the look's own fonts (toy / cash grab: Fredoka, fancy: Gotham with serif titles, …)
	d.Font = bold and ((P and P.font) or Enum.Font.GothamBold) or ((P and P.body) or Enum.Font.Gotham)
	-- (batch 2 rebuild: sizes are no longer rounded to 20 / 15 / 13: every screen now uses the mockup sizes)
end

-- 1.9.6 (user: "it simply doesn't look the same"): the mockups' 3D block look: a solid darker edge right
-- UNDER a card or button (not a line inside it). A child hanging just below its parent, so it works inside lists.
-- batch 2 FULL 3D (user approved the Studio preview Dec 3: "Yes, do it. Looks good"): every button and card is a
-- little block: a soft shadow under it, a thick side in a darker shade of its own colour (outlined), a lit face,
-- a gloss band over the top (buttons and tiles), a light rim just inside the edge, and its words/icons on top.
-- Called addLip for history: every styled element already goes through here.
local PARTS3D = { Lip = true, LipOutline = true, Shade1 = true, Shade2 = true, Gloss = true, Rim = true, Body = true }
-- UI pass #11: pressed 3D blocks pop back up when the finger or mouse lets go anywhere (it may have slid off)
local pressedNow = setmetatable({}, { __mode = "k" }) -- [button] = function(on)
UserInputService.InputEnded:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
		for _, fn in pairs(pressedNow) do
			task.defer(fn, false)
		end
	end
end)
local function addLip(d: GuiObject, color: Color3, h: number?, opts)
	opts = opts or {}
	if d:FindFirstChild("Lip") or (opts.noSide and d:FindFirstChild("Gloss")) then
		return
	end
	-- (UI check: a card that arranges its content with a list or grid would lay the 3D pieces out as list items.
	-- Its content moves into an inner Body that keeps the list and padding; later children go there too.)
	local lay = d:FindFirstChildWhichIsA("UIGridStyleLayout")
	if lay and not d:FindFirstChild("Body") then
		local body = Instance.new("Frame")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.BorderSizePixel = 0
		body.ZIndex = d.ZIndex + 1
		local auto = d.AutomaticSize
		body.Size = (auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY) and UDim2.new(1, 0, 0, 0) or UDim2.fromScale(1, 1)
		body.AutomaticSize = (auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY) and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
		for _, k in ipairs(d:GetChildren()) do
			if k:IsA("UIGridStyleLayout") or k:IsA("UIPadding") or (k:IsA("GuiObject") and not PARTS3D[k.Name]) then
				k.Parent = body
			end
		end
		body.Parent = d
		d.ChildAdded:Connect(function(k)
			if (k:IsA("GuiObject") or k:IsA("UIGridStyleLayout")) and not PARTS3D[k.Name] and k ~= body then
				task.defer(function()
					if k.Parent == d then
						k.Parent = body
					end
				end)
			end
		end)
	end
	local one = UI.oneRecipe()
	if one and h and h > 0 and h <= 4 and not opts.noSide then
		-- UI review A #7: ONE lip on every button and card (it was 6 on buttons, 5 on cards)
		h = Config.UIPassPhone.LipPx or 5
	else
		h = math.min(10, math.floor((h or 5) * 1.5 + 0.5)) -- (deeper than the mockup edge: 4 -> 6, 3 -> 5, 8 -> 10)
	end
	-- (UI review A #7: cards get a softer light band on their top half too, not only buttons)
	local softGloss = one and opts.gloss == nil and not d:IsA("GuiButton") and not opts.noSide and h <= 6
	local wantGloss = opts.gloss ~= false and (opts.gloss == true or d:IsA("GuiButton") or softGloss)
	local z = d.ZIndex
	local function part(name: string, zi: number)
		local p = Instance.new("Frame")
		p.Name = name
		p.BorderSizePixel = 0
		p.Active = false
		p.ZIndex = zi
		local c = Instance.new("UICorner")
		c.Parent = p
		return p, c
	end
	-- the side: a coloured band (a darker shade of the face) inside a navy outline band
	local shade1, c1 = part("Shade1", z - 4)
	shade1.BackgroundColor3 = Color3.new(0, 0, 0)
	shade1.BackgroundTransparency = 0.8
	local shade2, c2 = part("Shade2", z - 5)
	shade2.BackgroundColor3 = Color3.new(0, 0, 0)
	shade2.BackgroundTransparency = 0.9
	local outline, co = part("LipOutline", z - 3)
	outline.BackgroundColor3 = color
	local lip, c = part("Lip", z - 2)
	local function sideColour()
		local solid = d.BackgroundTransparency < 0.5 and not d:FindFirstChild("LookGradient")
		local base = d.BackgroundColor3
		if solid and (base.R + base.G + base.B) < 2.7 then
			return base:Lerp(color, 0.5)
		end
		return color:Lerp(Color3.new(1, 1, 1), 0.18)
	end
	lip.BackgroundColor3 = sideColour()
	d:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		lip.BackgroundColor3 = sideColour()
	end)
	-- gloss + rim (inside the face)
	local gloss, cg, rim, cr2
	if wantGloss then
		gloss, cg = part("Gloss", z)
		gloss.BackgroundColor3 = Color3.new(1, 1, 1)
		gloss.BackgroundTransparency = 0
		local gg = Instance.new("UIGradient")
		gg.Rotation = 90
		local topT = softGloss and math.clamp(Config.UIPassPhone.CardGlossT or 0.8, 0, 1) or 0.5
		gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, topT), NumberSequenceKeypoint.new(1, 1) })
		gg.Parent = gloss
	end
	if opts.rim ~= false then
		rim, cr2 = part("Rim", z)
		rim.BackgroundTransparency = 1
		local rs = Instance.new("UIStroke")
		rs.Color = Color3.new(1, 1, 1)
		rs.Thickness = 1.5
		rs.Transparency = 0.55
		rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rs.Parent = rim
	end
	-- UI pass (Dec 13) #11: pressed = the block sinks into its lip (the side gets thinner, the gloss goes)
	local baseH = h
	local pressed = false
	local UP = Config.UIPass
	local pressDepth = (UP and UP.Strong3D and UP.PressDepth) or 0
	local function place()
		local h = (pressed and math.max(1, baseH - pressDepth)) or baseH
		if gloss then
			gloss.Visible = not pressed
		end
		local st = nil
		for _, k in ipairs(d:GetChildren()) do
			if k:IsA("UIStroke") and k.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				st = k
				break
			end
		end
		local sw = (st and st.Enabled and st.Transparency < 0.9) and st.Thickness or 0
		local cornerObj = d:FindFirstChildOfClass("UICorner")
		local inner = cornerObj and cornerObj.CornerRadius.Offset or 8
		local rad = inner + sw
		local inset = math.floor(rad * 0.3)
		-- (a UIPadding moves children too, so measure from the real edges, not the padded box)
		local pad = d:FindFirstChildOfClass("UIPadding")
		local pl, pr, pt, pb = 0, 0, 0, 0
		if pad then
			pl, pr, pt, pb = pad.PaddingLeft.Offset, pad.PaddingRight.Offset, pad.PaddingTop.Offset, pad.PaddingBottom.Offset
		end
		-- outline band: from 1 px inside the face, through the border, h px below it, plus its own border
		outline.Position = UDim2.new(0, inset - sw - pl, 1, pb - 1)
		outline.Size = UDim2.new(1, 2 * (sw - inset) + pl + pr, 0, sw + h + sw + 1)
		co.CornerRadius = UDim.new(0, math.max(4, rad))
		-- coloured side inside it
		lip.Position = UDim2.new(0, inset - pl, 1, pb + sw - 1)
		lip.Size = UDim2.new(1, -2 * inset + pl + pr, 0, math.max(1, h - 1))
		c.CornerRadius = UDim.new(0, math.max(3, rad - sw))
		-- soft shadow under the block (two see-through layers = a fake blur)
		shade1.Position = UDim2.new(0, inset - sw - pl - 2, 1, pb + sw + h - 2)
		shade1.Size = UDim2.new(1, 2 * (sw - inset) + pl + pr + 4, 0, 6)
		c1.CornerRadius = UDim.new(0, 6)
		shade2.Position = UDim2.new(0, inset - sw - pl - 5, 1, pb + sw + h - 1)
		shade2.Size = UDim2.new(1, 2 * (sw - inset) + pl + pr + 10, 0, 9)
		c2.CornerRadius = UDim.new(0, 9)
		if gloss then
			gloss.Position = UDim2.new(0, 4 - pl, 0, 3 - pt)
			gloss.Size = UDim2.new(1, -8 + pl + pr, 0.42, 0)
			cg.CornerRadius = UDim.new(0, math.max(4, inner - 3))
		end
		if rim then
			rim.Position = UDim2.new(0, 2 - pl, 0, 2 - pt)
			rim.Size = UDim2.new(1, -4 + pl + pr, 1, -4 + pt + pb)
			cr2.CornerRadius = UDim.new(0, math.max(3, inner - 2))
		end
	end
	place()
	if pressDepth > 0 and not opts.noSide and d:IsA("GuiButton") then
		-- UI review A #7: pressed = the whole face moves DOWN pressDepth px into its lip (a free-standing button;
		-- inside a list or grid the layout owns its spot, so there only the lip gets thinner, as before)
		local moved = 0
		local pressedAt = nil -- (the Position right after we moved it: undo only if nobody moved it since)
		local function setPressed(on: boolean)
			if pressed ~= on then
				pressed = on
				if one then
					local parent = d.Parent
					local inLayout = parent ~= nil and parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
					if on and not inLayout and moved == 0 then
						moved = pressDepth
						d.Position += UDim2.fromOffset(0, moved)
						pressedAt = d.Position
					elseif not on and moved ~= 0 then
						if d.Position == pressedAt then
							d.Position -= UDim2.fromOffset(0, moved)
						end
						moved = 0
						pressedAt = nil
					end
				end
				place()
			end
			pressedNow[d] = on and setPressed or nil
		end
		d.MouseButton1Down:Connect(function()
			setPressed(true)
		end)
		d.MouseButton1Up:Connect(function()
			setPressed(false)
		end)
		d.MouseLeave:Connect(function()
			setPressed(false)
		end)
		d.Activated:Connect(function()
			task.delay(0.08, setPressed, false)
		end)
		d.SelectionLost:Connect(function()
			setPressed(false)
		end)
	end
	local function watch(k)
		if k:IsA("UIStroke") or k:IsA("UICorner") or k:IsA("UIPadding") then
			k.Changed:Connect(place)
		end
	end
	-- words and icons always sit ON TOP of the gloss and rim
	local function lift(k)
		if k:IsA("GuiObject") and not PARTS3D[k.Name] and k.ZIndex <= z then
			k.ZIndex = z + 1
		end
	end
	d.ChildAdded:Connect(function(k)
		watch(k)
		task.defer(place)
		task.defer(lift, k)
	end)
	for _, k in ipairs(d:GetChildren()) do
		watch(k)
		lift(k)
	end
	if not opts.noSide then
		shade2.Parent = d
		shade1.Parent = d
		outline.Parent = d
		lip.Parent = d
	end
	if rim then
		rim.Parent = d
	end
	if gloss then
		gloss.Parent = d
	end
end

-- batch 2 rebuild: the mockup text shadow (text-shadow: 0 2px 0 dark). Roblox has none, so the label shows its
-- text in the shadow colour and a copy in the real colour sits dy px higher on top of it.
local SYNC = { "Text", "TextSize", "Font", "FontFace", "TextScaled", "TextWrapped", "TextXAlignment", "TextYAlignment", "TextTransparency", "RichText", "TextTruncate", "LineHeight" }
function UI.dropShadow(t: GuiObject, color: Color3?, dy: number?)
	if not (t:IsA("TextLabel") or t:IsA("TextButton")) then
		return
	end
	local existing = t:FindFirstChild("DropText")
	if color == nil then
		-- (looks without the toy shadow: back to plain text. The copy is only hidden, so switching looks back and
		-- forth never piles up connections - bug sweep)
		if existing and existing.Visible then
			t:SetAttribute("ShadowColor", nil)
			t.TextColor3 = existing.TextColor3
			existing.Visible = false
		end
		return
	end
	if existing then
		if not existing.Visible then
			existing.TextColor3 = t.TextColor3
			existing.Visible = true
		end
		t:SetAttribute("ShadowColor", color)
		t.TextColor3 = color
		return
	end
	dy = dy or 2
	local top = Instance.new("TextLabel")
	top.Name = "DropText"
	top.BackgroundTransparency = 1
	top.Size = UDim2.fromScale(1, 1)
	top.Position = UDim2.fromOffset(0, -dy)
	top.ZIndex = t.ZIndex + 1 -- (above the gloss band of the 3D block)
	top.Active = false
	for _, p in ipairs(SYNC) do
		pcall(function()
			top[p] = t[p]
			t:GetPropertyChangedSignal(p):Connect(function()
				top[p] = t[p]
			end)
		end)
	end
	-- size limits added later (pop-up titles get theirs a moment after) go on the copy too
	t.ChildAdded:Connect(function(k)
		if k:IsA("UITextSizeConstraint") then
			local old = top:FindFirstChildOfClass("UITextSizeConstraint")
			if old then
				old:Destroy()
			end
			k:Clone().Parent = top
		end
	end)
	for _, k in ipairs(t:GetChildren()) do
		if k:IsA("UITextSizeConstraint") then
			k:Clone().Parent = top
		elseif k:IsA("UIStroke") and k.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			k:Destroy() -- (an outline would ring the shadow)
		end
	end
	top.TextColor3 = t.TextColor3
	t:SetAttribute("ShadowColor", color)
	t.TextColor3 = color
	-- (full 3D: light words get a thin dark outline too, like the approved preview)
	if 0.299 * top.TextColor3.R + 0.587 * top.TextColor3.G + 0.114 * top.TextColor3.B > 0.7 then
		local os = Instance.new("UIStroke")
		os.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		os.Color = color:Lerp(Color3.new(0, 0, 0), 0.25)
		os.Thickness = 1.5
		os.Parent = top
	end
	-- a screen that recolours the text later recolours the top copy; the label itself stays the shadow
	t:GetPropertyChangedSignal("TextColor3"):Connect(function()
		local sc = t:GetAttribute("ShadowColor")
		if sc and t.TextColor3 ~= sc then
			top.TextColor3 = t.TextColor3
			t.TextColor3 = sc
		end
	end)
	top.Parent = t
	-- (3D pass: the words now live on the copy, so a skinned button can take its top-to-bottom gradient)
	local kind = skinned[t]
	if kind then
		pcall(UI.paintPanel, t, UI.look(), kind ~= "card" and kind or nil)
	end
end
UI.addLip = addLip
-- the gloss band and rim only, for things whose side and shadow are drawn behind them (UI.backing)
function UI.shine(d: GuiObject)
	addLip(d, Color3.new(0, 0, 0), 0, { noSide = true, gloss = true })
end

-- batch 2 3D pass (user: "probably the lack of 3D"): the mockup buttons are lit from above, a lighter top fading
-- to the button colour at the bottom (linear-gradient 180deg). A UIGradient can only darken, so the button gets a
-- lighter fill and the gradient takes it back down to its own colour at the bottom.
function UI.litFromAbove(b: GuiObject)
	if b:FindFirstChild("LookGradient") or b:GetAttribute("Lit") then
		return
	end
	b:SetAttribute("Lit", true)
	local base = b.BackgroundColor3
	local h, sat, v = base:ToHSV()
	-- (a strong top, like the mockup #7ee36a over #2fb34c: brighter but still saturated, never pastel)
	local top = Color3.fromHSV(h, sat * 0.9, math.min(1, v * 1.1 + 0.04))
	b.BackgroundColor3 = top
	local k = 0.8 -- (bottom = about the old colour)
	-- ONE gradient: reuse the kit one if the button already has it (two gradients fought and washed it out)
	local g = b:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(k, k, k))
	g.Parent = b
end

-- UI pass (Dec 13) #11: the glass and fancy looks had flat buttons and cards. With Config.UIPass.Strong3D they get
-- the review's 3D block too: a 2 px darker outline, lit from above, white words with a hard shadow, and a darker
-- lip under the block (toy and cash grab keep their own chunky version below).
local function extra3D(P): boolean
	return P ~= nil and P.look ~= "toy" and P.look ~= "cashgrab" and UI.strong3D(P.look)
end
local function deepen(d: GuiObject, isButton: boolean)
	if d:FindFirstChild("Lip") or d:GetAttribute("Deep3D") or d.BackgroundTransparency >= 0.5 then
		return
	end
	d:SetAttribute("Deep3D", true)
	local base = d.BackgroundColor3
	local s = d:FindFirstChildOfClass("UIStroke")
	if not s or s.ApplyStrokeMode ~= Enum.ApplyStrokeMode.Border then -- (keep a text outline as it is)
		s = Instance.new("UIStroke")
	end
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness, s.Transparency = darken(base, 0.5), (UI.oneRecipe() and Config.UIPassPhone.OutlinePx) or 2, 0
	s.Parent = d
	if isButton and d:IsA("TextButton") and d.Text ~= "" and lum(d.TextColor3) > 0.8 then
		local h0, s0, v0 = base:ToHSV()
		UI.dropShadow(d, Color3.fromHSV(h0, math.min(1, s0 + 0.2), v0 * 0.45), 1)
	end
	if isButton and (not d:IsA("TextButton") or d.Text == "" or d:FindFirstChild("DropText") or lum(d.TextColor3) < 0.35) then
		UI.litFromAbove(d)
	end
	addLip(d, darken(base, 0.55), isButton and 4 or 3)
end

-- restyle one thing a screen put into a skinned pop-up (runs after the caller set its own colours)
local function skinOne(d: Instance, P, outside: boolean?)
	-- outside = a screen that is not a light pop-up (camera, cutscenes, dark overlays): only the 3D shape and the
	-- font are added there; text and card colours stay the screen own (white text on a dark overlay stays white)
	if d.Name == "DropText" or d.Name == "Lip" then
		return -- (parts of the 3D style itself: the white text copy and the raised edge keep their colours)
	end
	if d:FindFirstAncestorWhichIsA("GuiObject") and d:FindFirstAncestorWhichIsA("GuiObject"):GetAttribute("NoSkin") then
		return
	end
	if d:IsA("TextButton") then
		local plain = same(d.BackgroundColor3, KIT.panel2) or same(d.BackgroundColor3, KIT.panel) or same(d.BackgroundColor3, KIT.bg)
		if plain then
			d.BackgroundColor3 = P.btn
			d.TextColor3 = P.btnText
		elseif lum(d.BackgroundColor3) > 0.7 and lum(d.TextColor3) > 0.7 then
			d.TextColor3 = Color3.fromRGB(30, 30, 40) -- light custom button: dark text
		end
		-- (UI check: buttons that start see-through while locked, like the Library answers during the reading timer,
		-- get the 3D style as soon as they turn solid)
		if (P.look == "toy" or P.look == "cashgrab" or extra3D(P)) and d.BackgroundTransparency >= 0.5 and d.BackgroundTransparency < 0.95 and not d:GetAttribute("Wait3D") then
			d:SetAttribute("Wait3D", true)
			local cn
			cn = d:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
				if d.BackgroundTransparency < 0.5 then
					cn:Disconnect()
					pcall(skinOne, d, P, outside)
				end
			end)
		end
		if (P.look == "toy" or P.look == "cashgrab") and d.BackgroundTransparency < 0.5 then -- (not on invisible tap areas, e.g. around app icons)
			local s2 = d:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
			s2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			s2.Color, s2.Thickness, s2.Transparency = P.stroke, 3, 0
			s2.Parent = d
			if lum(d.TextColor3) > 0.8 and d.Text ~= "" then
				-- the mockup: white button words carry a hard 2 px shadow in a darker shade of the button
				local h0, s0, v0 = d.BackgroundColor3:ToHSV()
				UI.dropShadow(d, Color3.fromHSV(h0, math.min(1, s0 + 0.2), v0 * 0.45), 2)
			end
			if lum(d.TextColor3) < 0.35 and d.Text ~= "" then
				-- (full 3D: dark words also move to a copy above the gloss, with a light emboss under them)
				UI.dropShadow(d, d.BackgroundColor3:Lerp(Color3.new(1, 1, 1), 0.5), 1)
			end
			-- lit from above (only where the words will not be tinted: drawn by the copy, dark words, or no words)
			if d.Text == "" or d:FindFirstChild("DropText") or lum(d.TextColor3) < 0.35 then
				UI.litFromAbove(d)
			end
			-- 1.9.6 the mockups: chunky buttons have a darker raised bottom edge
			if (d.AbsoluteSize.Y >= 28 or d.Size.Y.Offset >= 28 or d.Size.Y.Scale > 0) and d.BackgroundTransparency < 0.5 then
				addLip(d, P.stroke, 4)
			end
		end
		if extra3D(P) and d.BackgroundTransparency < 0.5 and (d.AbsoluteSize.Y >= 28 or d.Size.Y.Offset >= 28 or d.Size.Y.Scale > 0) then
			deepen(d, true) -- UI pass #11
		end
		if P.outlineButtons then
			local s = d:FindFirstChildOfClass("UIStroke")
			if s then
				s.Color, s.Transparency, s.Thickness = P.stroke, 0, 3
			end
		end
		oneTextStyle(d, P)
	elseif d:IsA("TextLabel") then
		if outside then
			oneTextStyle(d, P)
			return
		end
		if d.BackgroundTransparency > 0.5 then
			local c = d.TextColor3
			if P.light and lum(c) > 0.72 then
				d.TextColor3 = (same(c, KIT.muted) and P.muted) or P.text
			elseif not P.light and same(c, KIT.text) then
				d.TextColor3 = P.text
			elseif same(c, KIT.muted) then
				d.TextColor3 = P.muted
			end
		end
		oneTextStyle(d, P)
	elseif d:IsA("Frame") then
		if outside then
			return -- (cards keep their colours on these screens)
		end
		if same(d.BackgroundColor3, KIT.panel) or same(d.BackgroundColor3, KIT.panel2) or same(d.BackgroundColor3, KIT.bg) then
			d.BackgroundColor3 = P.card
			-- 1.9.6 the mockups: content cards carry the look's outline (toy: dark, fancy: gold, glass: faint light)
			if d.BackgroundTransparency < 0.5 and not d:FindFirstChild("Lip") then
				-- (UI check: a thin border the screen already gave the card is upgraded, not a reason to skip it)
				local cs = d:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
				cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				cs.Color = P.stroke
				cs.Thickness = (P.look == "toy" or P.look == "cashgrab") and 3 or 1
				cs.Transparency = (P.look == "glass") and 0.85 or ((P.look == "fancy") and 0.45 or 0)
				if UI.oneRecipe() and P.look ~= "toy" and P.look ~= "cashgrab" then
					-- UI review A #7: the same dark outline as the buttons (was faint 1 px on glass / fancy)
					cs.Color, cs.Thickness, cs.Transparency = darken(P.card, 0.5), Config.UIPassPhone.OutlinePx or 2, 0
				end
				cs.Parent = d
				if P.look == "toy" or P.look == "cashgrab" then
					addLip(d, P.stroke, 3) -- (the mockup rows: 0 3px 0)
				elseif extra3D(P) then
					addLip(d, darken(P.card, 0.45), 3) -- UI pass #11: glass / fancy rows are blocks too
				end
			end
		elseif (P.look == "toy" or P.look == "cashgrab" or extra3D(P)) and d.BackgroundTransparency < 0.3 and d:FindFirstChildOfClass("UICorner")
			and not d:FindFirstChild("Lip") then
			-- (UI check: cards a screen paints in its OWN colour, like the gadget rows, are 3D blocks too; thin bars
			-- such as progress meters are left alone)
			-- (cards built hidden or empty get their size later: style them once they are card-sized)
			local styled = false
			local function try()
				if styled or not d.Parent or d.AbsoluteSize.Y < 30 or d.AbsoluteSize.X < 30 or d:FindFirstChild("Lip") then
					return
				end
				styled = true
				if extra3D(P) then
					deepen(d, false) -- UI pass #11
					return
				end
				do
					-- (a faint thin border the screen gave it becomes the full one)
					local cs = d:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
					cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					cs.Color, cs.Thickness, cs.Transparency = P.stroke, 3, 0
					cs.Parent = d
					addLip(d, P.stroke, 3)
				end
			end
			task.delay(0.05, try)
			local cn
			cn = d:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				try()
				if styled then
					cn:Disconnect()
				end
			end)
		end
	end
end

-- batch 2 rebuild (user: "now do it for every other thing"): screens that are NOT pop-ups (camera, phone apps,
-- full-screen games) get the same brain-look styling: chunky borders, raised edges and text shadows on buttons,
-- look-coloured cards. Applies to what is inside root now and to anything added later.
function UI.skinTree(root: Instance)
	local P = UI.PopStyles[UI.popupStyle()]
	if not P then
		return
	end
	pcall(skinOne, root, P, true)
	for _, d in ipairs(root:GetDescendants()) do
		pcall(skinOne, d, P, true)
	end
	root.DescendantAdded:Connect(function(d)
		task.defer(function()
			if d.Parent then
				pcall(skinOne, d, P, true)
			end
		end)
	end)
end

activate = function(entry)
	current = entry
	entry.backdrop.Visible = true
	UI.popupOpen = not entry.phone
	if not entry.noClose then
		ContextActionService:BindAction("BrainCloseModal", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				UI.closeModal()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.ButtonB)
	end
end

-- UI pass (Dec 13) #1: on touch screens the phone must never cover Roblox's jump button (bottom-right) or the
-- thumbstick (bottom-left). It stands centred in the gap between them, a bit shorter if the gap is narrow.
local function placePhone(frame: Frame, inset: Vector2)
	local UP = Config.UIPass
	if not (UP and UP.PhoneAvoidControls and UserInputService.TouchEnabled) then
		return
	end
	local function fit()
		if not frame.Parent then
			return
		end
		local D = UI.D
		local gp, gs = UI.gui.AbsolutePosition, UI.gui.AbsoluteSize
		local cam = workspace.CurrentCamera
		local vpX = cam and cam.ViewportSize.X or (gs.X + gp.X)
		-- left edge of the free gap (thumbstick zone) and right edge (jump button), in BrainUI pixels
		local left = (UP.ReserveLeft or 230) * D - gp.X
		local rightScreen = vpX - (UP.ReserveRight or 180) * D
		local tg = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("TouchGui")
		local jump = tg and tg:IsA("ScreenGui") and tg.Enabled and tg:FindFirstChild("JumpButton", true)
		local jumpSeen = jump and jump:IsA("GuiObject") and jump.Visible and jump.AbsoluteSize.X > 0
		local UPP = Config.UIPassPhone
		local gap = (UP.ReserveGap or 8) * D
		if UPP and UPP.ControlClearance then
			-- UI review A #1: a fixed number of REAL pixels clear of the jump button and of the thumbstick zone
			gap = UPP.ControlClearance
			local stickRight = (UPP.JoystickZone or 160) * D
			local stick = tg and tg:IsA("ScreenGui") and tg.Enabled and tg:FindFirstChild("ThumbstickFrame", true)
			if stick and stick:IsA("GuiObject") and stick.Visible and stick.AbsoluteSize.X > 0 then
				stickRight = math.max(stickRight, stick.AbsolutePosition.X + stick.AbsoluteSize.X + tg.AbsolutePosition.X)
			end
			left = stickRight - gp.X
			if jumpSeen then
				rightScreen = jump.AbsolutePosition.X + tg.AbsolutePosition.X -- (the real button, not the estimate)
			end
		elseif jumpSeen then
			rightScreen = math.min(rightScreen, jump.AbsolutePosition.X + tg.AbsolutePosition.X)
		end
		local right = rightScreen - gp.X
		local avail = right - left - 2 * gap
		local fullH = gs.Y + inset.Y -- (the backdrop also covers the top bar)
		local share = Config.UI.PhoneHeight
		local w = share * fullH * Config.UI.PhoneAspect
		if avail > 0 and w > avail then
			local minShare = (Config.UIPassPhone and Config.UIPassPhone.PhoneMinHeight) or UP.PhoneMinHeight or 0.62
			share = math.max(minShare, avail / (fullH * Config.UI.PhoneAspect))
		end
		local cx = (left + right) / 2
		if avail <= 0 then
			cx = gs.X / 2 -- (a very narrow screen: centred is the best we can do)
		end
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.new(0, math.floor(cx + 0.5), 0.5, inset.Y / 2)
		frame.Size = UDim2.fromScale(share / D, share / D)
	end
	fit()
	-- (the jump button can appear a moment later, and phones can rotate)
	task.delay(0.3, fit)
	local cam = workspace.CurrentCamera
	if cam then
		local cn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			task.defer(fit)
		end)
		frame.AncestryChanged:Connect(function()
			if not frame:IsDescendantOf(game) then
				cn:Disconnect()
			end
		end)
	end
end

function UI.modal(title: string, opts)
	opts = opts or {}
	local userAsked = os.clock() - lastInput < Config.UI.ModalUserWindow
	local queued = current ~= nil and not opts.phone and (opts.queue == true or not userAsked)
	if not queued then
		UI.closeModal()
	end
	local T = UI.T
	-- 1.9.1: which pop-up style (nil = the phone / big screens keep their own look)
	-- 1.9.6: big pop-ups (Settings, the genius chooser) follow the brain looks too; only the phone keeps its own look
	-- 1.9.6 (user: "it does not look at all like what we decided"): the phone screens follow the brain looks too
	-- (most menus open inside the phone); only screens that ask for noSkin keep their own look
	local P = (not opts.noSkin) and UI.PopStyles[UI.popupStyle()] or nil
	local accent = opts.color or T.accent

	-- 1.9: a FULL-screen dim (it also covers the top bar inset, so it is never a partial rectangle)
	local inset = GuiService:GetGuiInset()
	local backdrop = UI.new("Frame", {
		Name = "ModalBackdrop",
		Position = UDim2.fromOffset(0, -inset.Y),
		Size = UDim2.new(1, 0, 1, inset.Y),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = opts.phone and 1 or Config.UI.ModalDim, -- 1.9.3: no dim behind the phone, so you can walk with it open
		ZIndex = 19,
		Parent = UI.gui,
	})
	if P and not opts.phone then
		-- 1.9.6 the mockups: only a light navy tint behind a pop-up (was 45% black)
		backdrop.BackgroundColor3 = Color3.fromRGB(10, 20, 50)
		backdrop.BackgroundTransparency = 0.68
	end
	local D = UI.D
	local phone = opts.phone == true
	-- UI review A #12: the fake phone without its notch and clock bar (Config.UIPassPhone.NoNotch): more room
	local phoneNoNotch = phone and Config.UIPassPhone ~= nil and Config.UIPassPhone.NoNotch == true
	local phoneTop = phoneNoNotch and 10 or 28 -- where the phone's header row starts
	local frame = UI.new("Frame", {
		Name = phone and "Phone" or "Modal",
		-- 1.9: the phone (main menu) stands tall on the RIGHT of the screen; pop-ups stay centred
		AnchorPoint = phone and Vector2.new(1, 0.5) or Vector2.new(0.5, 0.5),
		Position = phone and UDim2.new(1, -12, 0.5, inset.Y / 2) or UDim2.fromScale(0.5, 0.57), -- (batch 2 rebuild: the mockup pop-up sits at 57%)
		-- sized so that AFTER the device scale it still fits the screen
		-- 1.8.5: ordinary pop-ups are capped (Config.UI.ModalPhone / ModalPC); only the phone is near full screen
		Size = phone and UDim2.fromScale(Config.UI.PhoneHeight / D, Config.UI.PhoneHeight / D) or (function()
			local share = (opts.big and Vector2.new(0.9, 0.84)) or (UI.isPhone() and Config.UI.ModalPhone or Config.UI.ModalPC)
			return UDim2.fromScale(share.X / D, share.Y / D)
		end)(),
		BackgroundColor3 = phone and Color3.fromRGB(14, 14, 18) or T.bg,
		BackgroundTransparency = phone and 0 or T.bgT,
		ZIndex = 20,
		Parent = backdrop,
	}, {
		UI.new("UISizeConstraint", { MaxSize = phone and Vector2.new(720, 820) or (opts.maxSize or Config.UI.ModalMax) }), -- 1.8.7: wide enough for the landscape phone shape
	})
	if phone then
		-- 1.9: always a tall phone (target: docs/reference/phone_target.jpg), also on sideways phones
		UI.new("UIAspectRatioConstraint", { AspectRatio = Config.UI.PhoneAspect, DominantAxis = Enum.DominantAxis.Height, Parent = frame })
		placePhone(frame, inset) -- UI pass #1: clear of the jump button and thumbstick on touch screens
		UI.corner(frame, 34)
		UI.stroke(frame, Color3.fromRGB(10, 10, 12), 8, 0)
		-- batch 2 (user: the phone in the mockup style): chunky looks get a bezel in the look edge colour with a
		-- raised bottom edge, like every other block in the mockup
		if P and (P.look == "toy" or P.look == "cashgrab") then
			local L = UI.look()
			UI.stroke(frame, L.stroke, 7, 0)
			addLip(frame, L.lip or L.stroke, 6)
		elseif P and UI.oneRecipe() then
			-- UI review A #7: the phone is a 3D block in every look (it was flat outside toy / cash grab)
			addLip(frame, darken(P.bg2 or P.bg, 0.6), 6)
		end
		local statusBar = nil
		if not phoneNoNotch then
			-- notch
			local notch = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(90, 18), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 30, Parent = frame })
			UI.corner(notch, 9)
			-- status bar
			statusBar = UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 6), Size = UDim2.new(1, -36, 0, 18), Text = os.date("%H:%M") .. string.rep(" ", 40) .. "📶 🔋", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), ZIndex = 29, Parent = frame })
		end
		if P then
			-- the screen in the look's pop-up colours (the black bezel stays: it is a phone)
			frame.BackgroundColor3 = Color3.new(1, 1, 1)
			UI.new("UIGradient", { Color = ColorSequence.new(P.bg, P.bg2 or P.bg), Rotation = 90, Parent = frame })
			if statusBar then
				statusBar.TextColor3 = P.text
			end
		end
	elseif P then
		frame.BackgroundColor3 = P.bg
		frame.BackgroundTransparency = P.bgT or 0
		UI.corner(frame, P.radius)
		UI.stroke(frame, P.stroke, (P.look == "toy" or P.look == "cashgrab") and 4 or P.strokeW, P.strokeT) -- 1.9.6 mockup: chunky looks get a 4 px edge
		if P.look == "toy" or P.look == "cashgrab" then
			addLip(frame, P.stroke, 8) -- (3D pass: the mockup pop-up sits on an 8 px dark edge)
		elseif UI.oneRecipe() then
			-- UI review A #7: the cream (fancy), glass and washed pop-ups get the same dark outline as their cards
			UI.stroke(frame, darken(P.bg2 or P.bg, 0.5), Config.UIPassPhone.OutlinePx or 2, 0)
		end
		if P.bg2 then
			UI.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1)), Rotation = 90, Parent = frame })
			frame.BackgroundColor3 = P.bg
			local g = frame:FindFirstChildOfClass("UIGradient")
			g.Color = ColorSequence.new(P.bg, P.bg2)
		end
	else
		UI.corner(frame, T.radius + 4)
		UI.stroke(frame, Color3.new(1, 1, 1), 2, 0.88) -- 1.9 kit: thin light border (was a thick accent border)
		if T.wobble and UI.effects() > 0 and not UI.reducedMotion() then
			frame.Rotation = math.random(-2, 2)
		end
	end
	local scale = UI.new("UIScale", { Scale = 0.85 * D, Parent = frame })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = D }):Play()

	-- header bar
	local header = UI.new("Frame", {
		Name = "Header",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Position = phone and UDim2.fromOffset(0, phoneTop) or UDim2.new(),
		-- tall enough for the 48 px close button (1.7 skeleton), so it can't poke into the status bar
		Size = UDim2.new(1, 0, 0, phone and (UI.minTouch() + 4) or 66), -- batch 2 rebuild: the mockup header (70 with its border line)
		ZIndex = 21,
		Parent = frame,
	})
	UI.corner(header, phone and 0 or (T.radius + 4))
	-- 1.9 kit (UI judge: "remove all gradients"): a calm solid header with one thin accent line
	header.BackgroundColor3 = T.panel
	if phone then
		header.BackgroundTransparency = 1 -- 1.9: the phone has no title bar, only its close button
	else
		-- square off the header's bottom corners
		UI.new("Frame", { BackgroundColor3 = T.panel, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), ZIndex = 21, Parent = header })
		UI.new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), ZIndex = 22, Parent = header })
	end
	local titleLabel = UI.new("TextLabel", {
		Text = title,
		TextSize = UI.textSize(24),
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.new(1, -80, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 22,
		Parent = header,
	})
	titleLabel:SetAttribute("Title", true)
	UI.styleText(titleLabel)
	-- batch 2 check: long titles in the narrow phone ("Comments") shrink to fit instead of being cut to "commen..."
	task.defer(function()
		local full = titleLabel.TextSize
		titleLabel.TextScaled = true
		UI.new("UITextSizeConstraint", { MaxTextSize = full, MinTextSize = 12, Parent = titleLabel })
	end)
	titleLabel.TextStrokeTransparency = T.textStroke and 0 or 0.6
	if P then
		-- 1.9.1 pop-up style: header colour, title colour and font
		header.BackgroundColor3 = P.header
		for _, c in ipairs(header:GetChildren()) do
			if c:IsA("Frame") then
				c.BackgroundColor3 = (c.Size.Y.Offset == 2) and P.line or P.header
			end
		end
		titleLabel.TextColor3 = P.title
		titleLabel.TextStrokeTransparency = P.outlineTitle and 0 or 1
		titleLabel.TextStrokeColor3 = P.stroke
		if P.titleFont then
			titleLabel.Font = P.titleFont
		elseif P.font then
			titleLabel.Font = P.font
		elseif P.face then
			titleLabel.FontFace = Font.new(P.face, Enum.FontWeight.Bold)
		end
		-- batch 2 #4: ONE design for every pop-up (no ribbon, all-caps, double border or see-through
		-- header any more): the same header, title font and size; only the thin accent line changes
		titleLabel.Font = P.title_font or Enum.Font.GothamBold
		if P.titleFace then
			pcall(function()
				titleLabel.FontFace = Font.new(P.titleFace, Enum.FontWeight.Bold)
			end)
		end
		titleLabel.TextSize = UI.textSize(P.look == "fancy" and 22 or 20)
		-- 1.9.6 brain looks: the header is a gradient band in the look's colours
		header.BackgroundColor3 = Color3.new(1, 1, 1)
		header.BackgroundTransparency = 0
		UI.new("UIGradient", { Color = ColorSequence.new(P.header, P.header2 or P.header), Rotation = 90, Parent = header })
		if P.look == "toy" or P.look == "cashgrab" then
			-- 1.9.6 the mockup: a thick dark line under the header band, and titles with a dark outline
			for _, c in ipairs(header:GetChildren()) do
				if c:IsA("Frame") and c.Size.Y.Offset == 2 then
					c.Size = UDim2.new(1, 0, 0, 4)
					c.Position = UDim2.new(0, 0, 1, -4)
					c.BackgroundColor3 = P.stroke
				end
			end
			titleLabel.TextSize = 21 -- (the mockup title)
			UI.dropShadow(titleLabel, P.stroke, 2) -- (the mockup: text-shadow 0 2px 0, not an outline)
		end
		for _, c in ipairs(header:GetChildren()) do
			if c:IsA("Frame") and c.Size.Y.Offset ~= 2 then
				c.BackgroundColor3 = P.header2 or P.header -- the square-off strip matches the band's bottom
			end
		end
	end

	local closeBtn = nil
	if not opts.noClose then
		closeBtn = UI.button(header, "X", function() -- (the ✕ symbol isn't in these fonts: it showed as a box)
			UI.closeModal()
		end, {
			Font = Enum.Font.GothamBlack,
			AnchorPoint = Vector2.new(1, 0.5),
			Size = UDim2.fromOffset(UI.minTouch(), UI.minTouch()),
			Position = UDim2.new(1, -8, 0.5, 0),
			BackgroundColor3 = Color3.fromRGB(255, 80, 100),
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 23,
		})
		UI.corner(closeBtn, UI.minTouch() / 2)
		if P then
			closeBtn.BackgroundColor3 = (P.closeBg1 or P.closeBg):Lerp(P.closeBg, 0.55) -- (a gradient would tint the X too)
			if P.look == "toy" or P.look == "cashgrab" then
				UI.stroke(closeBtn, P.stroke, 3, 0)
				UI.corner(closeBtn, 14)
				addLip(closeBtn, P.stroke, 4)
			end
			closeBtn.TextColor3 = P.closeFg
			if P.outlineButtons then
				UI.stroke(closeBtn, P.stroke, 3, 0)
			end
			if P.look == "toy" or P.look == "cashgrab" then
				-- 3D pass: the mockup X: white with a hard shadow, red lit from above
				local h0, s0, v0 = closeBtn.BackgroundColor3:ToHSV()
				UI.dropShadow(closeBtn, Color3.fromHSV(h0, math.min(1, s0 + 0.2), v0 * 0.45), 2)
				UI.litFromAbove(closeBtn)
			elseif UI.oneRecipe() then
				deepen(closeBtn, true) -- UI review A #7: the same 3D block in every look
			end
		end
	end

	local content = UI.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = phone and UDim2.fromOffset(8, phoneTop + UI.minTouch() + 4 + 6) or UDim2.fromOffset(14, 66 + 12), -- (mockup: 12 px under the header, 14 at the sides)
		Size = phone and UDim2.new(1, -16, 1, -(phoneTop + UI.minTouch() + 4 + 6 + 68)) or UDim2.new(1, -28, 1, -(66 + 12 + 16)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 21,
		Selectable = false,
		Parent = frame,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		UI.new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
	})

	if phone then
		-- home bar
		local home = UI.new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = (Config.UIPass and Config.UIPass.PhoneHomeSize) and UDim2.fromOffset(Config.UIPass.PhoneHomeSize.X, math.max(UI.minTouch(), Config.UIPass.PhoneHomeSize.Y)) or UDim2.fromOffset(170, 56), -- UI pass #11 (was 170x56)
			Text = opts.onHome and "⌂  Home" or "",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundColor3 = Color3.fromRGB(60, 60, 70),
			ZIndex = 30,
			Parent = frame,
		})
		UI.corner(home, 17)
		if P and opts.onHome then
			-- 1.9.6: the Home button in the look (toy: the blue header colour, dark edge, raised edge under it)
			home.BackgroundColor3 = P.header:Lerp(P.header2 or P.header, 0.5)
			home.TextColor3 = P.title
			home.Font = P.font or home.Font
			if P.look == "toy" or P.look == "cashgrab" then
				UI.stroke(home, P.stroke, 3, 0)
				addLip(home, P.stroke, 4)
			elseif UI.oneRecipe() then
				deepen(home, true) -- UI review A #7
			end
		end
		if not opts.onHome then
			-- batch 2 #5: no empty grey block on the home screen: a thin home line, same tap area
			home.BackgroundTransparency = 1
			local line = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(110, 5), BackgroundColor3 = Color3.fromRGB(200, 200, 210), BorderSizePixel = 0, ZIndex = 31, Parent = home })
			UI.corner(line, 3)
		end
		home.Activated:Connect(function()
			if opts.onHome then
				opts.onHome()
			else
				UI.closeModal()
			end
		end)
	end

	if P then
		task.defer(function()
			if frame.Parent then
				UI.backing(frame, UI.Looks[P.look])
			end
		end)
	end

	-- batch 2 #4: a short pop-up shrinks to what's in it (no big empty card under one line of text)
	if not phone then -- (batch 2 rebuild: big pop-ups like Settings too: no empty space under the content)
		local layout = content:FindFirstChildOfClass("UIListLayout")
		local limit = frame:FindFirstChildOfClass("UISizeConstraint")
		local maxSize = limit and limit.MaxSize
		local headerH = 66 + 12 + 16 + 12 -- header + the mockup paddings + the list padding
		-- batch 2 rebuild: as wide as the mockup pop-up (416 with its 4 px border) unless a screen asks for more
		local maxW = (opts.maxSize or opts.big) and maxSize.X or math.min(maxSize.X, 408)
		local function fit()
			if not (layout and limit and maxSize) then
				return
			end
			-- (divide by the scale it has NOW: it grows in from 85%, and dividing by the final one overshot)
			local need = headerH + layout.AbsoluteContentSize.Y / math.max(0.1, scale.Scale)
			-- centred at 57%: at most 80% of the screen tall, so a long list never reaches up into the goal line
			local vpY = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 400
			local tallest = math.min(maxSize.Y, 0.8 * vpY / math.max(0.1, D))
			limit.MaxSize = Vector2.new(maxW, math.clamp(need, math.min(150, tallest), tallest))
		end
		scale:GetPropertyChangedSignal("Scale"):Connect(fit)
		if layout then
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
			task.defer(fit)
		end
	end

	-- 1.9.1 pop-up style: restyle what the screen puts in (after it has set its own colours)
	if P then
		content.ScrollBarImageColor3 = P.line
		content.DescendantAdded:Connect(function(d)
			task.defer(function()
				if d.Parent then
					pcall(skinOne, d, P)
				end
			end)
		end)
	end

	-- 1.9.4 (user: "I press to the side to move and it removes the pop-up, so annoying"): no more
	-- tap-outside-to-close (it was 1.8.5) on any pop-up. Touches outside pass through (you can walk, like the
	-- 1.9.3 phone); pop-ups close only with X, Home, Escape or the gamepad B button.
	backdrop.Active = false
	local entry = { frame = frame, backdrop = backdrop, content = content, onClose = opts.onClose, phone = phone, noClose = opts.noClose }
	if queued then
		backdrop.Visible = false
		table.insert(waiting, entry)
	else
		activate(entry)
	end

	local handle = { frame = frame, content = content, closeButton = closeBtn }
	function handle.close()
		if current and current.frame == frame then
			UI.closeModal()
		else
			-- still waiting in line: just drop it
			local i = table.find(waiting, entry)
			if i then
				table.remove(waiting, i)
				if entry.onClose then
					pcall(entry.onClose)
				end
				backdrop:Destroy()
			end
		end
	end
	function handle.alive(): boolean
		return frame.Parent ~= nil and backdrop.Parent ~= nil
	end
	function handle.clear()
		for _, c in ipairs(content:GetChildren()) do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
				c:Destroy()
			end
		end
	end
	function handle.focus()
		if UserInputService.GamepadEnabled then
			task.defer(function()
				for _, d in ipairs(content:GetDescendants()) do
					if d:IsA("GuiButton") and d.Visible and d.Selectable then
						GuiService.SelectedObject = d
						return
					end
				end
				if closeBtn then
					GuiService.SelectedObject = closeBtn
				end
			end)
		end
	end
	return handle
end

-- UI review A (Dec 13) #4: pin a button (or any bar) to the bottom of a phone screen, just above its Home bar,
-- so it is always visible however long the scrolling content is. The content gets shorter to make room.
-- m = a UI.modal handle opened with phone = true. Returns the holder frame (nil if m is not a phone).
function UI.phoneFooter(m, height: number?)
	if not (m and m.frame and m.content and m.frame.Name == "Phone") then
		return nil
	end
	local h = height or (Config.UIPassPhone and Config.UIPassPhone.PinnedButtonH) or 52
	local homeRoom = 8 + math.max(UI.minTouch(), (Config.UIPass and Config.UIPass.PhoneHomeSize and Config.UIPass.PhoneHomeSize.Y) or 56) + 6
	local bar = UI.new("Frame", {
		Name = "PhoneFooter",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -homeRoom),
		Size = UDim2.new(1, -20, 0, h),
		ZIndex = 24,
		Parent = m.frame,
	})
	local cs = m.content.Size
	-- (the content already leaves 68 px for the Home bar: take the footer and a small gap off it)
	m.content.Size = UDim2.new(cs.X.Scale, cs.X.Offset, cs.Y.Scale, cs.Y.Offset - math.max(0, h + homeRoom + 4 - 68))
	return bar
end

-- 1.9.6 (user: "match every menu to the UI we decided"): the mockups' list ROW: a card with an icon on the left,
-- a bold title and one short line, and the action button on the right. The pop-up skin paints it in the
-- brain look (card colour + outline, chunky button with a raised edge on the toy / cash grab looks).
-- o = { icon = emoji, iconKey = icon key?, title, sub?, button = text?, color = button colour?, onClick?, order?, dim? }
function UI.rowCard(parent, o)
	local T = UI.T
	local card = UI.new("Frame", { BackgroundColor3 = KIT.panel, Size = UDim2.new(1, 0, 0, 56), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = o.order or 0, Parent = parent }, {
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }), -- batch 2 rebuild: the mockup row (6 8 6 10)
	})
	UI.corner(card, 16)
	if o.dim then
		card.BackgroundTransparency = 0.35
	end
	local iconBox = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(36, 36), Parent = card }) -- (mockup: a 36 px picture)
	if o.iconKey and UI.iconImage(o.iconKey) then
		UI.icon(iconBox, o.iconKey, o.icon or "", { Size = UDim2.fromScale(1, 1) }, true)
	else
		UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = o.icon or "", TextScaled = true, Parent = iconBox })
	end
	local btnW = o.button and 96 or 0
	local col = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(1, -(46 + btnW + (o.button and 10 or 0)), 0, 34), AutomaticSize = Enum.AutomaticSize.Y, Parent = card }, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.label(col, o.title or "", { Font = Enum.Font.GothamBold, TextSize = UI.textSize(16), LayoutOrder = 1 })
	if o.sub and o.sub ~= "" then
		local sub = UI.label(col, o.sub, { TextColor3 = KIT.muted, TextSize = UI.textSize(12), LayoutOrder = 2, TextTruncate = Enum.TextTruncate.AtEnd })
		-- (the mockup: one short line; o.lines = 2 keeps prices and effects readable, Honest money rule)
		local lines = o.lines or 1
		sub.TextWrapped = lines > 1
		UI.new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, UI.textSize(12) * lines + 4), Parent = sub })
		if lines > 1 then
			col.AnchorPoint, col.Position = Vector2.new(0, 0), UDim2.fromOffset(46, 0) -- (top-aligned: it grows down)
			local cp = card:FindFirstChildOfClass("UIPadding")
			if cp then
				cp.PaddingBottom = UDim.new(0, 10) -- (room under the second line)
			end
		end -- the mockups: a short line (2 at most)
	end
	local btn
	if o.button then
		btn = UI.button(card, o.button, o.onClick or function() end, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(btnW, math.max(44, UI.minTouch())),
			TextSize = UI.textSize(15), BackgroundColor3 = o.color or KIT.panel2,
		})
		if o.color and 0.299 * o.color.R + 0.587 * o.color.G + 0.114 * o.color.B > 0.7 then
			btn.TextColor3 = Color3.fromRGB(30, 30, 40)
		end
		if o.chip then
			-- the mockups: a status (locked, "15 IQ to go") is a small pill, not a big button
			btn.Size = UDim2.fromOffset(btnW, 26) -- (the mockup pill: 27 px with its border)
			btn.TextSize = UI.textSize(13)
			btn.AutoButtonColor = false
			btn.Selectable = false
			UI.corner(btn, 15)
		end
		-- narrow places (inside the phone): the button goes UNDER the text instead of squeezing it to one letter a line
		local wide = true
		local function fit()
			local w = card.AbsoluteSize.X / math.max(0.1, UI.D)
			if w <= 1 then
				return
			end
			local nowWide = w >= 300
			if nowWide == wide then
				return
			end
			wide = nowWide
			if wide then
				col.Size = UDim2.new(1, -(46 + btnW + 10), 0, 34)
				if (o.lines or 1) > 1 then
					col.AnchorPoint, col.Position = Vector2.new(0, 0), UDim2.fromOffset(46, 0)
				else
					col.AnchorPoint, col.Position = Vector2.new(0, 0.5), UDim2.new(0, 46, 0.5, 0)
				end
				iconBox.AnchorPoint, iconBox.Position = Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0)
				btn.Parent = card
				btn.AnchorPoint, btn.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
				btn.Size = UDim2.fromOffset(btnW, o.chip and 26 or math.max(44, UI.minTouch()))
			else
				-- (inside the text column, so the card grows to fit it whatever the text wraps to)
				col.Size = UDim2.new(1, -46, 0, 34)
				col.AnchorPoint, col.Position = Vector2.new(0, 0), UDim2.fromOffset(46, 0)
				iconBox.AnchorPoint, iconBox.Position = Vector2.new(0, 0), UDim2.new()
				btn.Parent = col
				btn.LayoutOrder = 3
				btn.AnchorPoint, btn.Position = Vector2.new(0, 0), UDim2.new()
				btn.Size = UDim2.new(1, 0, 0, o.chip and 26 or math.max(44, UI.minTouch()))
			end
		end
		card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		task.defer(fit)
	end
	return card, btn
end

-- 1.9: a kit slider (Settings volume). value 0..1; onChange(value) fires when you let go.
function UI.slider(parent, label: string, value: number, onChange, props)
	local T = UI.T
	local row = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), Parent = parent })
	for k, v in pairs(props or {}) do
		row[k] = v
	end
	local title = UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = T.body, TextSize = UI.textSize(14), TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = row })
	local track = UI.new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, Selectable = true, Parent = row })
	local bar = UI.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = T.panel2, Parent = track })
	UI.corner(bar, 4)
	local fill = UI.new("Frame", { Size = UDim2.fromScale(value, 1), BackgroundColor3 = T.accent, Parent = bar })
	UI.corner(fill, 4)
	local knob = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = T.text, Parent = track })
	UI.corner(knob, 13)
	local function show(v)
		value = math.clamp(v, 0, 1)
		fill.Size = UDim2.fromScale(value, 1)
		knob.Position = UDim2.fromScale(value, 0.5)
		title.Text = label .. ": " .. math.floor(value * 100 + 0.5) .. "%"
	end
	show(value)
	local dragging = false
	local function at(x: number)
		local p, s = track.AbsolutePosition.X, math.max(1, track.AbsoluteSize.X)
		show(math.floor(((x - p) / s) * 20 + 0.5) / 20) -- steps of 5%
	end
	local conns = {}
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			at(input.Position.X)
		end
	end)
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			at(input.Position.X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			onChange(value)
		end
	end))
	row.Destroying:Connect(function()
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
	end)
	-- controllers: pressing A on the selected track steps it up by 10% (wraps to 0)
	track.Activated:Connect(function()
		if GuiService.SelectedObject == track then
			show(value >= 1 and 0 or value + 0.1)
			onChange(value)
		end
	end)
	return row
end

-- 1.9: a row of tabs (Settings). tabs = { {key = , name = } }; onPick(key). Returns setActive(key).
function UI.tabs(parent, tabs, active: string, onPick, props)
	local T = UI.T
	local bar = UI.new("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3, BorderSizePixel = 0, Parent = parent }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }),
	})
	for k, v in pairs(props or {}) do
		bar[k] = v
	end
	local buttons = {}
	local function setActive(key)
		-- 1.9.6 (the mockups): the open tab is the look's accent chip (toy: yellow, dark text), the rest are light cards
		local L = UI.look()
		local acc = L.accent
		local lightAcc = 0.299 * acc.R + 0.587 * acc.G + 0.114 * acc.B > 0.55
		for k, b in pairs(buttons) do
			if k == key then
				b.BackgroundColor3 = acc
				b.TextColor3 = lightAcc and Color3.fromRGB(25, 25, 35) or Color3.new(1, 1, 1)
			else
				b.BackgroundColor3 = L.pop.row
				b.TextColor3 = L.pop.text
			end
		end
		-- batch 2 menu check: the open tab can be off to the right (Settings opens on Help): scroll it into view
		local b = buttons[key]
		if b then
			task.defer(function()
				local left = b.AbsolutePosition.X - bar.AbsolutePosition.X + bar.CanvasPosition.X
				local right = left + b.AbsoluteSize.X
				local cx = bar.CanvasPosition.X
				if right > cx + bar.AbsoluteSize.X then
					bar.CanvasPosition = Vector2.new(right - bar.AbsoluteSize.X + 8, 0)
				elseif left < cx then
					bar.CanvasPosition = Vector2.new(math.max(0, left - 8), 0)
				end
			end)
		end
	end
	for i, t in ipairs(tabs) do
		local b = UI.new("TextButton", { Text = t.name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44), Font = T.font, TextSize = UI.textSize(14), TextColor3 = T.text, BackgroundColor3 = T.panel2, LayoutOrder = i, Parent = bar }, {
			UI.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		})
		UI.corner(b, 12)
		buttons[t.key] = b
		b.Activated:Connect(function()
			setActive(t.key)
			onPick(t.key)
		end)
	end
	setActive(active)
	return setActive
end

-- 1.9.1 real icon art: the image for a HUD button / phone app key (nil = keep the emoji)
-- 1.9.3: icon pictures that never drew (still in moderation / rejected). Those keys show their emoji
-- instead of an empty square. Filled by UI.watchIcon.
UI.badIcons = {}
-- 1.9.4 (user: "some apps don't have icons"): the 3D pictures can take seconds to download on a phone, and
-- until then the tile was EMPTY. Now the emoji shows on top until the picture has drawn.
function UI.emojiUntilLoaded(img: ImageLabel, emoji: string?)
	if not emoji or emoji == "" or img.IsLoaded then
		return
	end
	local l = UI.new("TextLabel", { Name = "Loading", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextScaled = true, Text = emoji, ZIndex = img.ZIndex, Parent = img })
	-- batch 2 fix: the IsLoaded change signal often never fires, so the emoji stayed ON TOP of icons that
	-- had loaded fine (the phone looked like a page of emoji). Check it a few times a second instead.
	task.spawn(function()
		local waited = 0
		while l.Parent and img.Parent and not img.IsLoaded and waited < 30 do
			task.wait(0.25)
			waited += 0.25
		end
		if img.IsLoaded then
			l:Destroy()
		end
	end)
end

function UI.watchIcon(img: ImageLabel, onFail: () -> ())
	-- 1.9.3 fix: ContentProvider:PreloadAsync reported EVERY icon as failed (even ones that draw fine), so
	-- every button fell back to emoji. Now: an icon only counts as broken if it is on screen for
	-- Config.UI.IconLoadSeconds and still hasn't drawn (ImageLabel.IsLoaded).
	local id = img.Image
	if UI.badIcons[id] then
		onFail()
		return
	end
	task.spawn(function()
		local shown = 0
		while img.Parent and not img.IsLoaded do
			task.wait(0.5)
			if img.AbsoluteSize.X > 0 and img:IsDescendantOf(game) then
				local onScreen = true
				local a = img:FindFirstAncestorWhichIsA("LayerCollector")
				if a and a:IsA("ScreenGui") and not a.Enabled then
					onScreen = false
				end
				if onScreen then
					shown += 0.5
				end
			end
			if shown >= (Config.UI.IconLoadSeconds or 10) then
				UI.badIcons[id] = true
				if img.Parent then
					onFail()
				end
				return
			end
		end
	end)
end

function UI.iconImage(key: string?): (string?, Color3?, number?)
	if not key then
		return nil
	end
	local function ok(img: string?): string?
		return (img and not UI.badIcons[img]) and img or nil
	end
	-- batch 2 #7: ONE icon set for every brain level (the white-pack swap for smart / neon players is gone)
	local id = Config.Icons and Config.Icons[key]
	return id and ok("rbxassetid://" .. tostring(id)) or nil, nil, 0
end

-- 1.9.3 (user: "everything should have full 3D icons"): the 3D icon for `key` if we have one (emoji if the
-- picture is missing or fails to load). props = Position / Size / ZIndex etc.
-- batch 2 #7: every icon sits on a light rounded tile (user picked "A: light tiles"), like the phone apps
local TILE_COLORS = {
	Color3.fromRGB(58, 141, 255), Color3.fromRGB(255, 95, 162), Color3.fromRGB(47, 191, 113), Color3.fromRGB(255, 138, 61),
	Color3.fromRGB(154, 107, 255), Color3.fromRGB(24, 181, 200), Color3.fromRGB(228, 181, 42), Color3.fromRGB(239, 74, 90),
}
function UI.tileColor(key: string?): Color3
	local h = 0
	for i = 1, #(key or "") do
		h = (h * 31 + string.byte(key, i)) % 1009
	end
	return TILE_COLORS[(h % #TILE_COLORS) + 1]
end

function UI.icon(parent, key: string?, emoji: string, props, noTile: boolean?)
	if not noTile and key and UI.iconImage(key) then
		local tile = UI.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent })
		UI.new("UIGradient", { Color = ColorSequence.new(Config.UI.IconTile, Config.UI.IconTile2), Rotation = 90, Parent = tile })
		for k, v in pairs(props or {}) do
			tile[k] = v
		end
		UI.new("UICorner", { CornerRadius = UDim.new(0.27, 0), Parent = tile })
		UI.icon(tile, key, emoji, { Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.88) }, true)
		return tile
	end
	local art, tint, rot = UI.iconImage(key)
	local function emojiLabel()
		local l = UI.new("TextLabel", { BackgroundTransparency = 1, TextScaled = true, Text = emoji, Parent = parent })
		for k, v in pairs(props or {}) do
			l[k] = v
		 end
		return l
	end
	if not art then
		return emojiLabel()
	end
	local img = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = art, ImageColor3 = tint or Color3.new(1, 1, 1), Rotation = rot or 0, ScaleType = Enum.ScaleType.Fit, Parent = parent })
	for k, v in pairs(props or {}) do
		img[k] = v
	end
	UI.emojiUntilLoaded(img, emoji)
	UI.watchIcon(img, function()
		img:Destroy()
		emojiLabel()
	end)
	return img
end

-- 1.9.1: a glossy little phone drawn with frames (the icon packs have no phone)
function UI.drawPhoneIcon(parent: Instance, props)
	local holder = UI.new("Frame", { BackgroundTransparency = 1, Parent = parent })
	for k, v in pairs(props or {}) do
		holder[k] = v
	end
	local body = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.96), BackgroundColor3 = Color3.fromRGB(120, 70, 230), Parent = holder })
	UI.corner(body, 8)
	UI.stroke(body, Color3.fromRGB(30, 20, 60), 2.5, 0)
	UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(190, 150, 255), Color3.fromRGB(110, 60, 220)), Rotation = 90, Parent = body })
	local screen = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.78, 0.72), BackgroundColor3 = Color3.fromRGB(80, 200, 255), Parent = body })
	UI.corner(screen, 5)
	UI.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(150, 235, 255), Color3.fromRGB(40, 140, 240)), Rotation = 120, Parent = screen })
	local shine = UI.new("Frame", { Position = UDim2.fromScale(0.08, 0.06), Size = UDim2.fromScale(0.3, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, Rotation = 18, Parent = screen })
	UI.corner(shine, 4)
	local button = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.91), Size = UDim2.fromScale(0.22, 0.07), BackgroundColor3 = Color3.fromRGB(240, 235, 255), Parent = body })
	UI.corner(button, 4)
	return holder
end

function UI.isGamepad(): boolean
	return UserInputService.GamepadEnabled and not UserInputService.TouchEnabled
end

return UI
