-- FeedScenes (batch 3): the pictures in the BrainTalks and BrainTok feeds. Every clip is a small drawn scene
-- (sky, ground, buildings, water, shelves…) built from shapes, with a few moving "actors" and effects
-- (rain, snow, bubbles, notes, sparkles), instead of one floating emoji. No AI images: only UI shapes.
-- FeedScenes.draw(frame, key, alive) fills `frame`; alive() -> false stops the animation.

local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)

local FeedScenes = {}
local C = Color3.fromRGB

---------------------------------------------------------------------
-- drawing kit
---------------------------------------------------------------------
local Kit = {}
Kit.__index = Kit

local function newKit(frame: Frame)
	local k = setmetatable({ frame = frame, anim = {}, fx = {}, z = 1, t0 = os.clock() }, Kit)
	return k
end

function Kit:box(x, y, w, h, color: Color3, props)
	self.z += 1
	local f = UI.new("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, ZIndex = self.z, Parent = self.frame })
	for k, v in pairs(props or {}) do
		if k == "round" then
			UI.corner(f, v)
		elseif k == "grad" then
			UI.gradient(f, v[1], v[2], v[3] or 90)
		else
			f[k] = v
		end
	end
	return f
end

function Kit:sky(top: Color3, bottom: Color3)
	self.frame.BackgroundColor3 = top
	local g = self.frame:FindFirstChildOfClass("UIGradient") or UI.new("UIGradient", { Parent = self.frame })
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
end

function Kit:ball(x, y, size, color: Color3, glow: boolean?)
	if glow then
		local g = self:box(x, y + size * 0.9, size * 1.8, size * 1.8, color, { BackgroundTransparency = 0.8, SizeConstraint = Enum.SizeConstraint.RelativeXX, round = 999 })
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(x, y)
	end
	local b = self:box(x, y, size, size, color, { SizeConstraint = Enum.SizeConstraint.RelativeXX, round = 999 })
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	return b
end

function Kit:ground(h: number, color: Color3, top: Color3?)
	self:box(0.5, 1, 1, h, color, { grad = top and { top, color } or nil })
end

function Kit:hills(color: Color3, y: number?)
	y = y or 0.78
	for i, x in ipairs({ 0.15, 0.55, 0.92 }) do
		local w = 0.7 - i * 0.08
		local h = self:box(x, y + 0.25, w, 0.5, color:Lerp(Color3.new(0, 0, 0), i * 0.05), { round = 999 })
		h.ZIndex = 2
	end
end

function Kit:city(color: Color3, n: number, lit: Color3?, y: number?)
	y = y or 0.78
	local rng = Random.new(n * 31)
	for i = 1, n do
		local x = (i - 0.5) / n
		local h = rng:NextNumber(0.22, 0.5)
		local b = self:box(x, y, 1 / n - 0.012, h, color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.15)))
		if lit then
			for wy = 1, math.floor(h * 14) do
				for wx = 1, 2 do
					if rng:NextNumber() < 0.55 then
						UI.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = lit, Position = UDim2.fromScale(0.18 + (wx - 1) * 0.42, 1 - wy * (1 / (h * 14)) + 0.02), Size = UDim2.fromScale(0.24, 0.5 / (h * 14)), ZIndex = b.ZIndex + 1, Parent = b })
					end
				end
			end
		end
	end
end

function Kit:trees(n: number, y: number?, color: Color3?)
	y = y or 0.8
	for i = 1, n do
		local x = (i - 0.5) / n + (i % 2 == 0 and 0.03 or -0.03)
		self:box(x, y, 0.025, 0.12, C(110, 80, 50))
		local c = self:ball(x, y - 0.16, 0.12, color or C(60, 150, 70))
		self:move(c, "sway", 0.03, i)
	end
end

function Kit:waves(y: number, color: Color3)
	self:box(0.5, 1, 1, 1 - y, color, { grad = { color:Lerp(Color3.new(1, 1, 1), 0.2), color:Lerp(Color3.new(0, 0, 0), 0.3) } })
	for i = 1, 3 do
		local w = self:box(0.5, y + i * 0.06, 1.4, 0.012, Color3.new(1, 1, 1), { BackgroundTransparency = 0.6 })
		self:move(w, "drift", 0.12 * (i % 2 == 0 and -1 or 1), i)
	end
end

function Kit:stars(n: number)
	local rng = Random.new(n)
	for i = 1, n do
		local s = self:ball(rng:NextNumber(), rng:NextNumber(0.03, 0.6), rng:NextNumber(0.008, 0.018), Color3.new(1, 1, 1))
		self:move(s, "twinkle", 1, i)
	end
end

function Kit:shelf(y: number, colors)
	self:box(0.5, y, 0.9, 0.025, C(120, 85, 55))
	local x = 0.08
	local i = 0
	while x < 0.92 do
		i += 1
		local w = 0.035 + (i % 3) * 0.012
		self:box(x + w / 2, y - 0.025, w - 0.006, 0.12 + (i % 4) * 0.02, colors[(i % #colors) + 1])
		x += w
	end
end

function Kit:board(color: Color3?)
	local b = self:box(0.5, 0.72, 0.8, 0.5, color or C(34, 70, 52), { round = 6 })
	UI.stroke(b, C(150, 110, 70), 4, 0)
	return b
end

function Kit:text(x, y, w, h, s: string, color: Color3?, font: Enum.Font?)
	self.z += 1
	local t = UI.new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), Text = s, TextScaled = true, Font = font or Enum.Font.FredokaOne, TextColor3 = color or Color3.new(1, 1, 1), ZIndex = self.z, Parent = self.frame })
	return t
end

-- an emoji "actor" (size is a share of the scene width)
function Kit:actor(e: string, x, y, size, anim: string?, amount: number?)
	self.z += 1
	local a = UI.new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeXX, TextScaled = true, Text = e, ZIndex = self.z, Parent = self.frame })
	if anim then
		self:move(a, anim, amount or 1, #self.anim)
	end
	return a
end

function Kit:move(inst: GuiObject, kind: string, amount: number, phase: number)
	table.insert(self.anim, { inst = inst, kind = kind, amount = amount, phase = phase or 0, pos = inst.Position, rot = inst.Rotation, size = inst.Size })
end

function Kit:effect(kind: string, color: Color3?)
	table.insert(self.fx, { kind = kind, color = color, next = 0 })
end

local FX_CHARS = { notes = { "🎵", "🎶" }, sparkle = { "✨" }, hearts = { "❤️" }, bubbles = { "⚪" }, confetti = { "🟥", "🟨", "🟦", "🟩" }, leaves = { "🍂", "🍃" }, snow = { "❄️" } }

function Kit:run(alive: () -> boolean)
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not alive() or not self.frame.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - self.t0
		local calm = UI.reducedMotion()
		for _, a in ipairs(self.anim) do
			local p = t * 2 + a.phase
			local inst = a.inst
			if calm then
				continue
			end
			if a.kind == "bob" then
				inst.Position = a.pos + UDim2.fromScale(0, math.sin(p * 1.5) * 0.03 * a.amount)
			elseif a.kind == "hop" then
				inst.Position = a.pos - UDim2.fromScale(0, math.abs(math.sin(p * 2)) * 0.08 * a.amount)
			elseif a.kind == "sway" then
				inst.Rotation = a.rot + math.sin(p) * 12 * a.amount * 10
			elseif a.kind == "spin" then
				inst.Rotation = (t * 90 * a.amount) % 360
			elseif a.kind == "pulse" then
				local k = 1 + math.sin(p * 2.5) * 0.12 * a.amount
				inst.Size = UDim2.new(a.size.X.Scale * k, 0, a.size.Y.Scale * k, 0)
			elseif a.kind == "drift" then
				local x = ((a.pos.X.Scale + t * a.amount * 0.2) % 1.4) - 0.2
				inst.Position = UDim2.new(x, 0, a.pos.Y.Scale, 0)
			elseif a.kind == "shake" then
				inst.Position = a.pos + UDim2.fromScale((math.random() - 0.5) * 0.02 * a.amount, (math.random() - 0.5) * 0.02 * a.amount)
				inst.Rotation = (math.random() - 0.5) * 10 * a.amount
			elseif a.kind == "twinkle" then
				inst.BackgroundTransparency = 0.3 + (math.sin(p * 3) + 1) * 0.3
			elseif a.kind == "fall" then
				local y = ((a.pos.Y.Scale + t * 0.12 * a.amount) % 1.2) - 0.1
				inst.Position = UDim2.new(a.pos.X.Scale, 0, y, 0)
				inst.Rotation = (t * 120) % 360
			end
		end
		-- spawned effects
		for _, f in ipairs(self.fx) do
			if not calm and t >= f.next then
				if f.kind == "rain" then
					f.next = t + 0.04
					self.z += 1
					local d = UI.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = C(180, 210, 255), BackgroundTransparency = 0.3, Position = UDim2.fromScale(math.random(), -0.1), Size = UDim2.fromScale(0.004, 0.08), ZIndex = 27, Parent = self.frame })
					d:TweenPosition(UDim2.fromScale(d.Position.X.Scale - 0.05, 1.1), Enum.EasingDirection.In, Enum.EasingStyle.Linear, 0.6, true, function()
						d:Destroy()
					end)
				elseif f.kind == "lightning" and UI.settings.reduceFlashing then
					f.next = t + 2.5 + math.random() * 2 -- vacation fixes: Reduce flashing = no lightning (and no stray ✨)
				elseif f.kind == "lightning" then
					f.next = t + 2.5 + math.random() * 2
					local fl = UI.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 28, Parent = self.frame })
					local bolt = self:actor("⚡", math.random() * 0.6 + 0.2, 0.3, 0.22)
					bolt.ZIndex = 29
					task.delay(0.12, function()
						fl:Destroy()
						task.wait(0.3)
						bolt:Destroy()
					end)
				else
					local list = FX_CHARS[f.kind] or { "✨" }
					f.next = t + (f.kind == "snow" and 0.25 or 0.5)
					local up = f.kind == "notes" or f.kind == "bubbles" or f.kind == "hearts" or f.kind == "sparkle"
					local e = self:actor(list[math.random(1, #list)], math.random() * 0.9 + 0.05, up and 0.95 or -0.05, 0.05 + math.random() * 0.03)
					e.ZIndex = 27
					if f.kind == "bubbles" then
						e.TextTransparency = 0.4
					end
					e:TweenPosition(UDim2.fromScale(e.Position.X.Scale + (math.random() - 0.5) * 0.2, up and -0.1 or 1.1), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, up and 2.2 or 3, true, function()
						e:Destroy()
					end)
				end
			end
		end
	end)
end

---------------------------------------------------------------------
-- the scenes
---------------------------------------------------------------------
local S = {}

-- smart (BrainTalks)
function S.octopus(k)
	k:sky(C(10, 40, 90), C(5, 15, 40))
	k:box(0.5, 1, 1, 0.14, C(200, 180, 130))
	for i = 1, 4 do
		local w = k:box(0.1 + i * 0.22, 1, 0.03, 0.25 + (i % 2) * 0.1, C(40, 150, 90))
		k:move(w, "sway", 0.01, i)
	end
	k:actor("🐙", 0.5, 0.55, 0.3, "bob")
	for i = 1, 3 do
		k:actor("💙", 0.32 + i * 0.09, 0.22, 0.08, "pulse", 1.5)
	end
	k:effect("bubbles")
end

function S.volcano(k)
	k:sky(C(255, 140, 80), C(120, 60, 90))
	k:waves(0.78, C(40, 110, 180))
	local v = k:box(0.5, 0.8, 0.6, 0.45, C(90, 70, 60), { round = 40 })
	v.ZIndex = 2
	k:box(0.5, 0.38, 0.14, 0.05, C(255, 90, 30))
	k:actor("🔥", 0.5, 0.27, 0.12, "pulse", 1.5)
	k:effect("sparkle")
	k:actor("🏝", 0.82, 0.72, 0.12, "bob", 0.5)
end

function S.bees(k)
	k:sky(C(150, 210, 255), C(220, 240, 255))
	k:ball(0.85, 0.15, 0.1, C(255, 220, 80), true)
	k:hills(C(110, 190, 90))
	k:ground(0.22, C(90, 170, 70))
	for i = 1, 6 do
		k:actor(({ "🌼", "🌸", "🌻" })[i % 3 + 1], i * 0.15, 0.86, 0.07, "sway", 0.03)
	end
	k:box(0.2, 0.62, 0.012, 0.25, C(110, 80, 50))
	k:actor("🍯", 0.2, 0.42, 0.1)
	for i = 1, 4 do
		k:actor("🐝", 0.3 + i * 0.13, 0.4 + (i % 2) * 0.1, 0.07, i % 2 == 0 and "drift" or "bob", 0.6)
	end
end

function S.moon(k)
	k:sky(C(10, 12, 40), C(30, 30, 80))
	k:stars(30)
	k:ball(0.3, 0.6, 0.16, C(60, 130, 220))
	k:actor("🌍", 0.3, 0.6, 0.17, "spin", 0.2)
	k:ball(0.72, 0.35, 0.09, C(220, 220, 210), true)
end

function S.ice(k)
	k:sky(C(180, 220, 255), C(230, 245, 255))
	k:waves(0.6, C(40, 120, 190))
	k:box(0.35, 0.66, 0.4, 0.12, C(235, 248, 255), { round = 6 })
	k:box(0.35, 0.83, 0.32, 0.17, C(190, 225, 245), { round = 6, BackgroundTransparency = 0.3 })
	k:actor("🐧", 0.3, 0.48, 0.1, "hop", 0.5)
	k:actor("🐟", 0.75, 0.82, 0.08, "drift", 0.5)
	k:effect("snow")
end

function S.bones(k)
	k:sky(C(230, 240, 245), C(200, 215, 225))
	k:box(0.5, 0.9, 0.5, 0.75, C(30, 40, 60), { round = 8 })
	k:actor("🦴", 0.5, 0.35, 0.12, "spin", 0.3)
	k:actor("💀", 0.5, 0.6, 0.14, "bob", 0.4)
	k:text(0.5, 0.94, 0.6, 0.08, "X-RAY", C(120, 200, 255))
end

function S.rainbow(k)
	k:sky(C(120, 190, 255), C(220, 240, 255))
	for i, c in ipairs({ C(255, 80, 80), C(255, 170, 60), C(255, 230, 80), C(90, 200, 90), C(80, 150, 255), C(150, 90, 220) }) do
		local r = k:box(0.5, 1.1 + i * 0.025, 1.3 - i * 0.08, 1.3 - i * 0.08, c, { round = 999, SizeConstraint = Enum.SizeConstraint.RelativeXX })
		r.ZIndex = 2 + i
	end
	k:box(0.5, 1.1 + 0.2, 0.75, 0.75, C(160, 210, 255), { round = 999, SizeConstraint = Enum.SizeConstraint.RelativeXX }).ZIndex = 9
	k:ground(0.16, C(90, 170, 70))
	k:actor("☁️", 0.15, 0.25, 0.14, "drift", 0.3)
	k:actor("☀️", 0.85, 0.18, 0.12, "pulse")
end

function S.board(k)
	k:sky(C(240, 225, 200), C(210, 190, 160))
	k:board()
	k:text(0.5, 0.42, 0.6, 0.12, "× 11", C(240, 240, 230), Enum.Font.Arcade)
	k:text(0.5, 0.6, 0.6, 0.12, "36 → 3_6 → 396", C(255, 240, 150), Enum.Font.Arcade)
	k:actor("🎓", 0.86, 0.85, 0.1, "bob", 0.5)
end

function S.whale(k)
	k:sky(C(20, 70, 140), C(5, 20, 50))
	k:actor("🐋", 0.4, 0.55, 0.3, "drift", 0.3)
	k:effect("notes")
	k:effect("bubbles")
end

function S.forest(k)
	k:sky(C(170, 220, 255), C(230, 245, 230))
	k:trees(5, 0.62)
	k:ground(0.4, C(110, 80, 55), C(90, 160, 70))
	for i = 1, 6 do
		local root = k:box(0.12 + i * 0.13, 0.95, 0.008, 0.3, C(240, 220, 120), { BackgroundTransparency = 0.2 })
		k:move(root, "twinkle", 1, i)
	end
	k:actor("🍄", 0.3, 0.68, 0.06)
	k:actor("🍄", 0.7, 0.68, 0.05)
end

function S.storm(k)
	k:sky(C(50, 55, 75), C(90, 95, 115))
	k:city(C(60, 65, 80), 9, C(255, 220, 120))
	k:ground(0.22, C(50, 50, 55))
	for i = 1, 3 do
		k:actor("☁️", i * 0.3 - 0.1, 0.15, 0.22, "drift", 0.15)
	end
	k:effect("rain")
	k:effect("lightning")
end

function S.sleep(k)
	k:sky(C(20, 24, 60), C(40, 40, 90))
	k:stars(14)
	k:box(0.5, 0.95, 0.9, 0.08, C(110, 80, 60))
	k:box(0.42, 0.88, 0.6, 0.16, C(80, 110, 200), { round = 10 })
	k:actor("😴", 0.2, 0.74, 0.12, "bob", 0.3)
	k:actor("💤", 0.32, 0.55, 0.08, "bob")
	k:actor("🧠", 0.75, 0.45, 0.12, "pulse")
	k:actor("📂", 0.88, 0.62, 0.07, "hop", 0.5)
end

function S.ants(k)
	k:sky(C(180, 220, 255), C(230, 245, 255))
	k:ground(0.3, C(150, 110, 70), C(120, 180, 80))
	k:box(0.18, 0.7, 0.2, 0.08, C(110, 80, 55))
	k:box(0.82, 0.7, 0.2, 0.08, C(110, 80, 55))
	for i = 1, 7 do
		k:actor("🐜", 0.26 + i * 0.065, 0.66 + math.sin(i / 2) * 0.03, 0.05, "bob", 0.3)
	end
	k:actor("🍃", 0.5, 0.4, 0.08, "sway", 0.03)
end

function S.space(k)
	k:sky(C(5, 5, 20), C(20, 10, 40))
	k:stars(40)
	k:ball(0.65, 0.5, 0.25, C(230, 170, 90), true)
	k:actor("🪐", 0.25, 0.3, 0.14, "spin", 0.1)
	k:actor("🛰", 0.8, 0.2, 0.09, "drift", 0.2)
end

function S.gecko(k)
	k:sky(C(230, 215, 190), C(210, 190, 160))
	for i = 0, 5 do
		k:box(0.5, i * 0.18 + 0.18, 1, 0.006, C(190, 170, 140))
	end
	k:box(0.5, 0.04, 1, 0.05, C(250, 250, 245))
	k:actor("🦎", 0.45, 0.2, 0.14, "drift", 0.15)
	k:actor("💡", 0.8, 0.12, 0.07, "pulse")
end

function S.library(k)
	k:sky(C(120, 80, 60), C(80, 50, 40))
	local cols = { C(200, 60, 60), C(60, 120, 200), C(230, 180, 60), C(80, 160, 90), C(150, 90, 180) }
	k:shelf(0.35, cols)
	k:shelf(0.65, cols)
	k:shelf(0.95, cols)
	k:actor("📖", 0.5, 0.5, 0.14, "bob", 0.4)
	k:effect("sparkle")
end

function S.hearts(k)
	k:sky(C(20, 30, 80), C(10, 15, 40))
	k:actor("🐙", 0.25, 0.6, 0.22, "bob")
	for i = 1, 3 do
		k:actor("💙", 0.5 + i * 0.13, 0.4, 0.11, "pulse", 1.6)
	end
	k:effect("bubbles")
end

function S.mars(k)
	k:sky(C(240, 170, 120), C(200, 110, 70))
	k:hills(C(170, 80, 50), 0.8)
	k:ground(0.22, C(180, 90, 55))
	for i = 1, 3 do
		k:box(0.2 + i * 0.2, 0.92, 0.12, 0.015, C(120, 160, 220))
	end
	k:actor("🤖", 0.4, 0.72, 0.12, "drift", 0.1)
	k:ball(0.85, 0.15, 0.06, C(255, 240, 200), true)
end

function S.bulb(k)
	k:sky(C(250, 250, 245), C(235, 235, 230))
	k:actor("💡", 0.5, 0.4, 0.22, "pulse")
	k:text(0.5, 0.82, 0.8, 0.12, "4 1 5 · 9 2 6 · 5 3 5", C(60, 60, 80), Enum.Font.GothamBold)
end

function S.turbines(k)
	k:sky(C(130, 200, 255), C(220, 245, 255))
	k:hills(C(100, 190, 100))
	k:ground(0.2, C(90, 170, 80))
	for i = 1, 3 do
		local x = i * 0.28 - 0.05
		k:box(x, 0.82, 0.012, 0.4, C(240, 240, 245))
		local blade = k:actor("✳️", x, 0.42, 0.14, "spin", 1 + i * 0.3)
		blade.TextColor3 = Color3.new(1, 1, 1)
	end
end

function S.riddle(k)
	k:sky(C(90, 50, 150), C(50, 25, 90))
	k:actor("🔑", 0.25, 0.45, 0.16, "sway", 0.04)
	k:actor("🎹", 0.72, 0.5, 0.18, "bob", 0.5)
	k:text(0.5, 0.88, 0.8, 0.1, "keys… but no locks?", C(255, 220, 120))
	k:effect("sparkle")
end

function S.angler(k)
	k:sky(C(5, 20, 40), C(0, 5, 15))
	local glow = k:ball(0.62, 0.38, 0.1, C(120, 255, 230), true)
	k:move(glow, "twinkle", 1, 0)
	k:actor("🐟", 0.48, 0.55, 0.2, "bob", 0.6)
	k:effect("bubbles")
end

function S.water(k)
	k:sky(C(200, 235, 255), C(240, 250, 255))
	k:ball(0.85, 0.15, 0.1, C(255, 220, 80), true)
	k:waves(0.75, C(40, 120, 200))
	local drop = k:box(0.45, 0.75, 0.24, 0.5, C(230, 245, 255), { round = 30 })
	UI.stroke(drop, C(60, 140, 220), 3, 0)
	local fill = UI.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = C(60, 150, 240), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.1), ZIndex = drop.ZIndex + 1, Parent = drop })
	UI.corner(fill, 30)
	fill:TweenSize(UDim2.fromScale(1, 0.9), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 4, true)
	k:actor("☀️", 0.85, 0.15, 0.08, "pulse")
end

-- brainrot (BrainTalks "rot" and BrainTok)
function S.sandwich(k)
	k:sky(C(255, 120, 200), C(120, 60, 200))
	k:box(0.5, 1, 1, 0.2, C(200, 160, 110))
	k:actor("🥪", 0.5, 0.5, 0.3, "spin", 1.5)
	k:text(0.5, 0.15, 0.7, 0.12, "PART 47", C(255, 255, 0))
	k:effect("confetti")
end

function S.glitch(k)
	k:sky(C(0, 0, 0), C(20, 0, 40))
	for i = 1, 6 do
		local b = k:box(math.random(), math.random(), 0.5, 0.03, ({ C(255, 0, 120), C(0, 255, 220), C(255, 255, 0) })[i % 3 + 1])
		k:move(b, "shake", 2, i)
	end
	k:actor("🤑", 0.5, 0.5, 0.26, "shake")
	k:text(0.5, 0.85, 0.8, 0.1, "NOT CLICKBAIT (CLICKBAIT)", C(255, 255, 255))
end

function S.wallstare(k)
	k:sky(C(160, 160, 160), C(140, 140, 140))
	k:box(0.5, 0.85, 1, 0.7, C(185, 185, 180))
	k:actor("🚶", 0.5, 0.72, 0.18)
	k:actor("🗿", 0.5, 0.55, 0.08)
	local live = k:box(0.12, 0.12, 0.16, 0.08, C(230, 30, 40), { round = 4 })
	k:move(live, "twinkle", 1, 0)
	k:text(0.12, 0.08, 0.14, 0.06, "LIVE", Color3.new(1, 1, 1))
	k:text(0.5, 0.92, 0.9, 0.08, "hour 3 of doing nothing", C(60, 60, 60))
end

function S.bruh(k)
	k:sky(C(70, 70, 90), C(40, 40, 55))
	k:actor("🥴", 0.5, 0.6, 0.24, "bob")
	for i = 1, 5 do
		k:actor("💬", 0.15 + i * 0.15, 0.2 + (i % 2) * 0.1, 0.09, "pulse")
	end
	k:text(0.5, 0.92, 0.6, 0.08, "bruh ×900", C(255, 255, 255))
end

function S.box(k)
	k:sky(C(250, 210, 120), C(220, 160, 80))
	k:box(0.5, 1, 1, 0.25, C(160, 110, 70))
	k:actor("📦", 0.5, 0.58, 0.3, "shake", 1.5)
	k:actor("❓", 0.25, 0.3, 0.08, "bob")
	k:actor("❓", 0.75, 0.25, 0.1, "bob")
	k:text(0.5, 0.12, 0.8, 0.1, "IT MOVED?!", C(255, 255, 255))
end

function S.frog(k)
	k:sky(C(130, 100, 180), C(60, 40, 100))
	k:waves(0.7, C(40, 110, 90))
	k:box(0.5, 0.78, 0.25, 0.05, C(70, 160, 70), { round = 20 })
	k:actor("🐸", 0.5, 0.62, 0.16, "bob", 0.3)
	k:effect("notes")
end

function S.topten(k)
	k:sky(C(255, 80, 80), C(150, 20, 40))
	k:text(0.5, 0.15, 0.6, 0.18, "#7", C(255, 255, 0))
	k:actor("🥄", 0.5, 0.55, 0.26, "spin", 0.6)
	k:actor("😱", 0.85, 0.82, 0.12, "shake")
end

function S.spaghetti(k)
	k:sky(C(255, 240, 220), C(240, 210, 180))
	k:box(0.5, 1, 1, 0.35, C(200, 50, 50))
	for i = 1, 5 do
		k:box(i * 0.2 - 0.1, 0.99, 0.1, 0.33, Color3.new(1, 1, 1), { BackgroundTransparency = 0.2 })
	end
	k:actor("🍝", 0.5, 0.62, 0.28, "bob", 0.3)
	k:actor("🍴", 0.78, 0.4, 0.12, "sway", 0.05)
end

function S.loop(k)
	k:sky(C(30, 0, 60), C(80, 0, 120))
	for i = 1, 4 do
		local r = k:box(0.5, 0.5 + i * 0.12, i * 0.24, i * 0.24, C(255, 0, 200), { round = 999, BackgroundTransparency = 1, SizeConstraint = Enum.SizeConstraint.RelativeXX })
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		UI.stroke(r, ({ C(255, 0, 200), C(0, 220, 255) })[i % 2 + 1], 4, 0)
		k:move(r, "pulse", 0.5, i)
	end
	k:actor("🔁", 0.5, 0.5, 0.16, "spin", 2)
end

function S.juice(k)
	k:sky(C(150, 230, 150), C(80, 180, 120))
	k:box(0.5, 1, 1, 0.2, C(240, 240, 240))
	for i = 1, 4 do
		k:actor("🧃", i * 0.2, 0.68, 0.14, "hop", 0.3)
	end
	k:text(0.5, 0.2, 0.7, 0.14, "📢 9/10", C(255, 255, 255))
end

function S.chair(k)
	k:sky(C(220, 220, 230), C(190, 190, 200))
	k:box(0.5, 1, 1, 0.25, C(160, 120, 90))
	k:actor("🪑", 0.5, 0.6, 0.22, "sway", 0.15)
	k:text(0.5, 0.15, 0.6, 0.12, "PART 2", C(40, 40, 50))
end

function S.stage(k)
	k:sky(C(40, 10, 60), C(10, 0, 20))
	k:box(0.5, 1, 1, 0.2, C(120, 60, 40))
	for i = 1, 2 do
		local beam = k:box(0.25 + (i - 1) * 0.5, 0.85, 0.18, 0.9, C(255, 230, 120), { BackgroundTransparency = 0.75 })
		k:move(beam, "sway", 0.03, i)
	end
	k:actor("🎤", 0.5, 0.55, 0.2, "shake", 0.8)
	k:effect("notes")
end

function S.slime(k)
	k:sky(C(60, 220, 90), C(20, 120, 50))
	k:ball(0.5, 0.52, 0.42, C(120, 255, 120))
	k:actor("😱", 0.5, 0.52, 0.22, "pulse", 1.5)
	for i = 1, 5 do
		k:actor("💧", 0.15 + i * 0.15, 0.9, 0.06, "hop", 0.3)
	end
	k:text(0.5, 0.1, 0.8, 0.1, "BRAINROT SHAKE (GONE WRONG)", C(255, 255, 255))
end

function S.poll(k)
	k:sky(C(30, 30, 45), C(20, 20, 30))
	k:text(0.5, 0.14, 0.8, 0.12, "Is 1 + 1 really 2?", C(255, 255, 255))
	local a = k:box(0.07, 0.5, 0.12, 0.14, C(90, 90, 110), { round = 6 })
	a.AnchorPoint = Vector2.new(0, 1)
	local b = k:box(0.07, 0.78, 0.82, 0.14, C(60, 220, 120), { round = 6 })
	b.AnchorPoint = Vector2.new(0, 1)
	k:move(b, "twinkle", 1, 0)
	k:text(0.5, 0.43, 0.8, 0.09, "Yes (boring) 12%", C(220, 220, 230))
	k:text(0.5, 0.71, 0.8, 0.09, "No, it's 11! 88%", C(20, 40, 20))
end

function S.lava(k)
	k:sky(C(255, 160, 60), C(220, 60, 30))
	k:box(0.5, 0.55, 0.5, 0.12, C(150, 70, 150), { round = 8 })
	k:actor("🛋", 0.5, 0.42, 0.18, "bob", 0.3)
	k:actor("🚶", 0.5, 0.3, 0.1, "hop", 0.5)
	k:waves(0.82, C(255, 80, 20))
	k:effect("sparkle")
end

function S.button(k)
	k:sky(C(255, 220, 60), C(240, 180, 30))
	for i = 0, 7 do
		k:box(i * 0.15, 1, 0.07, 1, C(30, 30, 30), { Rotation = 30, BackgroundTransparency = 0.85 })
	end
	local base = k:box(0.5, 0.62, 0.45, 0.1, C(120, 120, 130), { round = 10 })
	local _ = base
	local btn = k:box(0.5, 0.54, 0.32, 0.22, C(230, 30, 40), { round = 999 })
	k:move(btn, "pulse", 1, 0)
	k:text(0.5, 0.15, 0.8, 0.12, "DO NOT PRESS", C(30, 30, 30))
end

function S.capybara(k)
	k:sky(C(255, 200, 230), C(200, 220, 255))
	k:ground(0.18, C(150, 220, 150))
	k:actor("🐹", 0.5, 0.66, 0.24, "hop", 0.6)
	k:effect("notes")
end

function S.fort(k)
	k:sky(C(180, 210, 255), C(230, 240, 255))
	k:box(0.5, 1, 1, 0.12, C(170, 130, 100))
	for row = 0, 3 do
		for i = 0, 3 - row do
			k:box(0.5 + (i - (3 - row) / 2) * 0.13, 0.88 - row * 0.15, 0.12, 0.14, Color3.new(1, 1, 1), { round = 8 })
		end
	end
	k:actor("👑", 0.5, 0.22, 0.12, "bob", 0.5)
	k:text(0.5, 0.07, 0.8, 0.08, "PILLOW FORT WORLD RECORD", C(60, 60, 90))
end

-- BrainTok's first 7 videos
function S.cat(k)
	k:sky(C(255, 230, 200), C(230, 200, 170))
	k:box(0.5, 0.75, 0.6, 0.06, C(140, 90, 60))
	k:box(0.3, 1, 0.04, 0.26, C(120, 80, 50))
	k:box(0.7, 1, 0.04, 0.26, C(120, 80, 50))
	k:actor("🐈", 0.45, 0.58, 0.18, "hop", 0.6)
	k:actor("🥛", 0.7, 0.62, 0.08, "sway", 0.05)
end

function S.noodles(k)
	k:sky(C(255, 220, 160), C(240, 160, 90))
	k:actor("🍜", 0.5, 0.62, 0.3, "bob", 0.3)
	k:actor("🥢", 0.68, 0.35, 0.14, "sway", 0.05)
	k:text(0.5, 0.12, 0.6, 0.12, "40 IN 1 BITE", C(255, 255, 255))
end

function S.dance(k)
	k:sky(C(80, 20, 120), C(255, 60, 160))
	k:box(0.5, 1, 1, 0.2, C(40, 40, 60))
	for i = 1, 3 do
		k:actor("🕺", i * 0.25, 0.7, 0.16, "hop", 0.8)
	end
	k:effect("notes")
end

function S.wall(k)
	k:sky(C(170, 210, 255), C(220, 240, 255))
	k:ground(0.2, C(110, 170, 80))
	k:box(0.7, 0.82, 0.3, 0.55, C(170, 70, 50))
	for r = 1, 5 do
		k:box(0.7, 0.82 - r * 0.11 + 0.01, 0.3, 0.006, C(220, 200, 190))
	end
	k:actor("🏃", 0.35, 0.68, 0.14, "drift", 0.4)
end

function S.duck(k)
	k:sky(C(160, 220, 255), C(220, 240, 255))
	k:waves(0.66, C(60, 140, 210))
	k:actor("🦆", 0.5, 0.6, 0.2, "bob", 0.4)
	k:actor("🎩", 0.5, 0.42, 0.1, "bob", 0.4)
end

function S.waitforit(k)
	k:sky(C(40, 40, 50), C(10, 10, 15))
	k:actor("⏳", 0.5, 0.45, 0.24, "spin", 0.3)
	k:text(0.5, 0.82, 0.8, 0.12, "WAIT FOR IT…", C(255, 255, 255))
end

function S.rocket(k)
	k:sky(C(150, 210, 255), C(230, 245, 255))
	k:ground(0.2, C(110, 170, 80))
	k:box(0.5, 0.82, 0.3, 0.04, C(120, 120, 130))
	k:actor("🚀", 0.5, 0.66, 0.2, "shake", 0.6)
	k:actor("💨", 0.42, 0.78, 0.1, "pulse")
end

FeedScenes.Scenes = S

function FeedScenes.has(key: string?): boolean
	return key ~= nil and S[key] ~= nil
end

function FeedScenes.draw(frame: Frame, key: string, alive: () -> boolean)
	local fn = S[key]
	if not fn then
		return false
	end
	frame.ClipsDescendants = true
	local k = newKit(frame)
	fn(k)
	k:run(alive)
	return true
end

return FeedScenes
