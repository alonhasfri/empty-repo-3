-- Hints.lua (vacation feature #2, Dec 13 — written without Studio, NOT play-tested yet)
-- One-line hints instead of full-screen cards: a small pill at the top centre, under the goal line.
-- One hint at a time (Config.Onboarding.HintGap apart), each shown once (settings.hintsSeen bit mask),
-- never pauses the game, never covers the jump button. Also draws the free Starter boost chip with its countdown.
-- Only active when Config.Onboarding.Enabled is true.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local player = Players.LocalPlayer
local CO = Config.Onboarding
local TH = Content.Hints

local Hints = {}
Hints.save = nil -- set by ClientMain: saves settings changes (hintsSeen)

local function enabled(): boolean
	return CO ~= nil and CO.Enabled == true
end

local BIT = {}
for i, key in ipairs(TH.Order) do
	BIT[key] = i - 1
end

local seen = 0
local queue = {}
local showing = false
local lastShown = 0
local st = nil

local function hasBit(mask: number, b: number): boolean
	return math.floor(mask / 2 ^ b) % 2 == 1
end

local function bor(a: number, b: number): number
	local out, bit = 0, 1
	while a > 0 or b > 0 do
		if a % 2 == 1 or b % 2 == 1 then
			out += bit
		end
		a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
	end
	return out
end

-- the pill
local pill = UI.new("TextLabel", {
	Name = "HintPill",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 48),
	Size = UDim2.fromOffset(340, 30),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	BackgroundTransparency = 0.25,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.FredokaOne,
	TextSize = math.max(14, Config.UI.MinPhoneText or 14),
	Text = "",
	Visible = false,
	ZIndex = 18, -- under pop-ups (19+), so it never covers a menu
	Parent = UI.gui,
})
UI.corner(pill, 15)
UI.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = pill })
UI.stroke(pill, Color3.fromRGB(255, 210, 90), 2, 0.2)

-- the Starter chip (free boost with a countdown)
local chip = UI.new("TextLabel", {
	Name = "StarterChip",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 82),
	Size = UDim2.fromOffset(220, 26),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Color3.fromRGB(255, 170, 40),
	TextColor3 = Color3.fromRGB(40, 20, 0),
	Font = Enum.Font.FredokaOne,
	TextSize = math.max(14, Config.UI.MinPhoneText or 14),
	Text = "",
	Visible = false,
	ZIndex = 18,
	Parent = UI.gui,
})
UI.corner(chip, 13)
UI.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = chip })

UI.onScale(function()
	-- top-centre column (vacation features): meteor pill ~50, Server Brain 84, storm 116, Starter chip 148, hints 180
	pill.Position = UDim2.new(0.5, 0, 0, UI.mockY(180))
	chip.Position = UDim2.new(0.5, 0, 0, UI.mockY(148))
end)

local function textFor(key: string): string?
	local t = TH[key]
	if typeof(t) == "table" then
		if key == "move" then
			return UI.isPhone() and t.phone or t.pc
		end
		return t[(st and st.path) or "Gain"] or t.Gain
	end
	return t
end

local function pump()
	if showing or #queue == 0 then
		return
	end
	showing = true
	task.spawn(function()
		local wait = CO.HintGap - (os.clock() - lastShown)
		if wait > 0 then
			task.wait(wait)
		end
		local key = table.remove(queue, 1)
		local text = key and textFor(key)
		if text then
			pill.Text = text
			pill.Visible = true
			UI.sound("NotificationPing", 0.25)
			task.wait(CO.HintSeconds)
			pill.Visible = false
			lastShown = os.clock()
		end
		showing = false
		pump()
	end)
end

-- show a hint once (repeatable = true for the "stuck" hint, which may come back)
function Hints.show(key: string, repeatable: boolean?)
	if not enabled() or not BIT[key] then
		return
	end
	if not repeatable and hasBit(seen, BIT[key]) then
		return
	end
	if table.find(queue, key) then
		return
	end
	if not hasBit(seen, BIT[key]) then
		seen += 2 ^ BIT[key]
		if Hints.save then
			Hints.save({ hintsSeen = seen })
		end
	end
	table.insert(queue, key)
	pump()
end

function Hints.isSeen(key: string): boolean
	return BIT[key] ~= nil and hasBit(seen, BIT[key])
end

---------------------------------------------------------------------
-- triggers
---------------------------------------------------------------------
local lastMove = os.clock()
local lastReward = os.clock()
local lastStuck = 0
local doorAt = nil -- os.clock() when this session's run started (first door)
local lastStage = nil

UserInputService.InputBegan:Connect(function()
	lastMove = os.clock()
end)
task.spawn(function()
	while true do
		task.wait(1)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.1 then
			lastMove = os.clock()
		end
		if enabled() and st and st.path and not st.dead then
			local now = os.clock()
			if doorAt then
				if now - doorAt >= CO.IdleHintAfter and now - lastMove >= CO.IdleHintAfter then
					Hints.show("move")
				end
				if now - doorAt >= CO.PhoneHintAt then
					Hints.show("phone")
				end
			end
			-- (self-review) only in a new run's first 15 minutes, so long-time players standing still aren't nagged
			if doorAt and now - doorAt < 900 and now - lastMove >= CO.StuckHintAfter and now - lastReward >= CO.StuckHintAfter and now - lastStuck >= CO.StuckHintRepeat and not UI.isModalOpen() then
				lastStuck = now
				Hints.show("stuck", true)
			end
		end
	end
end)

Remote.on("delta", function()
	lastReward = os.clock()
end)
Remote.on("hint", function(d)
	if typeof(d) == "table" and typeof(d.key) == "string" then
		Hints.show(d.key)
	end
end)
Remote.on("reading", function()
	if st and st.path == "Lose" then
		Hints.show("skip")
	end
end)
Remote.on("firstWow", function()
	if not enabled() then
		return
	end
	doorAt = doorAt or os.clock()
	task.delay(CO.QuickPlayHintAfter, function()
		Hints.show("quickplay")
	end)
end)

-- the free Starter boost chip
Remote.on("starter", function(d)
	if not enabled() or typeof(d) ~= "table" then
		return
	end
	doorAt = os.clock()
	local seconds = tonumber(d.seconds) or 0
	local mult = tostring(d.mult or 1)
	local fmt = TH.StarterChip[d.path] or TH.StarterChip.Gain
	local t0 = os.clock()
	chip.Visible = true
	task.spawn(function()
		while chip.Visible do
			local left = math.max(0, math.ceil(seconds - (os.clock() - t0)))
			chip.Text = string.format(fmt, mult, string.format("%d:%02d", math.floor(left / 60), left % 60))
			if left <= 0 then
				break
			end
			task.wait(1)
		end
		chip.Visible = false
		Hints.show("starterEnd")
	end)
end)

-- from Stations (what the player just did)
function Hints.onEvent(name: string)
	if not enabled() then
		return
	end
	if name == "quickplay" then
		Hints.show("go")
	elseif name == "job" or name == "jobs" then
		Hints.show("job")
	elseif name == "shop" then
		Hints.show("money")
	end
end

-- every state update from the server
function Hints.onState(s)
	st = s
	if not s then
		return
	end
	local set = s.settings and tonumber(s.settings.hintsSeen) or 0
	seen = bor(set, seen)
	if not enabled() or not s.path or s.dead then
		chip.Visible = chip.Visible and s.path ~= nil and not s.dead
		return
	end
	if s.path == "Gain" then
		if s.glasses then
			Hints.show("flashy")
		end
		if (tonumber(s.stress) or 0) >= CO.StressHintAt then
			Hints.show("stress")
		end
	else
		if (tonumber(s.embarrass) or 0) >= CO.EmbarrassHintAt then
			Hints.show("embarrass")
		end
	end
	-- the first time you become each animal: its power hint
	local stage = s.stage
	if stage and stage ~= lastStage then
		lastStage = stage
		local power = TH.Animals[stage]
		if power then
			Hints.show(power)
		end
	end
end

-- the Brain Road strip passed half way (Hud calls this)
function Hints.roadHalf()
	Hints.show("road")
end

return Hints
