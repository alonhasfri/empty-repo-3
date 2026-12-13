-- ServerBrainHud.lua (vacation feature #5, Dec 13 — written without Studio, NOT play-tested yet)
-- The Server Brain on the client: a thin pill (🌀 ━━●━━ 🧠) under the meteor pill, a tap card, the countdown /
-- event banner, a big brain floating over the plaza (pink ↔ blue) and a mild colour tint during an event.
-- It only READS workspace attributes set by ServerBrainService, so players who join mid-event are in sync.
-- Lighting rule (batch 2 fix): the tint is its OWN ColorCorrectionEffect ("ServerBrainCC"), destroyed after the
-- event. It never writes Ambient, ClockTime, Brightness, Atmosphere, BrainCC or any Look* attribute.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local _player = Players.LocalPlayer
local CB = Config.ServerBrain
local TB = Content.ServerBrain
local PINK = Color3.fromRGB(255, 90, 200)
local BLUE = Color3.fromRGB(80, 170, 255)

local ServerBrainHud = {}

-- the pill: a button so it can be tapped (48 px tall touch area, thin bar inside)
local pill = UI.new("TextButton", {
	Name = "ServerBrainPill",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 84),
	Size = UDim2.fromOffset(210, math.max(30, UI.minTouch() - 14)),
	BackgroundColor3 = Color3.fromRGB(25, 25, 40),
	BackgroundTransparency = 0.25,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 17,
	Parent = UI.gui,
})
UI.corner(pill, 15)
local left = UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 26, 1, 0), Text = "🌀", TextScaled = true, ZIndex = 18, Parent = pill })
local right = UI.new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 26, 1, 0), Text = "🧠", TextScaled = true, ZIndex = 18, Parent = pill })
local track = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -76, 0, 6), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 18, Parent = pill })
UI.corner(track, 3)
UI.gradient(track, PINK, BLUE, 0)
local dot = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 19, Parent = track })
UI.corner(dot, 7)
UI.stroke(dot, Color3.fromRGB(30, 30, 40), 2)

-- the banner (countdown / event), under the pill
local banner = UI.new("TextLabel", {
	Name = "ServerBrainBanner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 120),
	Size = UDim2.fromOffset(260, 30),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Color3.fromRGB(30, 30, 50),
	BackgroundTransparency = 0.15,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.FredokaOne,
	TextSize = 16,
	Text = "",
	Visible = false,
	ZIndex = 17,
	Parent = UI.gui,
})
UI.corner(banner, 14)
UI.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = banner })

UI.onScale(function()
	pill.Position = UDim2.new(0.5, 0, 0, UI.mockY(84))
	banner.Position = UDim2.new(0.5, 0, 0, UI.mockY(124))
end)

local function isAnimal(): boolean
	local st = UI.state
	return st ~= nil and st.stage ~= nil and st.stage ~= "human" and st.stage ~= "barelyhuman"
end

local function mmss(sec: number): (number, number)
	sec = math.max(0, math.floor(sec))
	return math.floor(sec / 60), sec % 60
end

-- the tap card
pill.Activated:Connect(function()
	local r = Remote.call("sb_card")
	if not r or not r.ok then
		return
	end
	local m = UI.modal("🌀 " .. TB.Pill .. " 🧠", { color = Color3.fromRGB(150, 120, 255) })
	local pct = math.floor((r.meter + 100) / 2 + 0.5)
	UI.label(m.content, string.format(TB.Percent, pct), { LayoutOrder = 1, TextSize = UI.textSize(20) })
	UI.label(m.content, #r.names > 0 and string.format(TB.Pushers, table.concat(r.names, ", ")) or TB.Nobody, { LayoutOrder = 2 })
	local cool = workspace:GetAttribute("SB_CoolUntil")
	if typeof(cool) == "number" and cool > os.time() then
		UI.label(m.content, string.format(TB.Recharging, mmss(cool - os.time())), { LayoutOrder = 3 })
	elseif workspace:GetAttribute("SB_Hold") then
		UI.label(m.content, TB.NeedMate, { LayoutOrder = 3, TextColor3 = UI.Colors.gold })
	end
	UI.label(m.content, TB.BoardTitle, { LayoutOrder = 4, TextColor3 = UI.Colors.gold })
	UI.label(m.content, r.smartPct and string.format(TB.BoardLine, r.smartPct, 100 - r.smartPct) or TB.NoData, { LayoutOrder = 5 })
	if r.lastWinner then
		UI.label(m.content, string.format(TB.LastWeek, r.lastWinner == "smart" and TB.TeamSmart or TB.TeamSilly), { LayoutOrder = 6 })
	end
	m.focus()
end)

---------------------------------------------------------------------
-- the sky brain (local only) and the event tint
---------------------------------------------------------------------
local sky = nil
local function skyBrain(show: boolean, t: number)
	if not show then
		if sky then
			sky:Destroy()
			sky = nil
		end
		return
	end
	if not sky then
		sky = Instance.new("Part")
		sky.Name = "ServerBrainSky"
		sky.Shape = Enum.PartType.Ball
		sky.Size = Vector3.new(18, 18, 18)
		sky.Anchored, sky.CanCollide, sky.CanQuery, sky.CanTouch = true, false, false, false
		sky.Material = Enum.Material.SmoothPlastic
		sky.CFrame = CFrame.new(CB.SkyBrainPos)
		sky.Parent = workspace.CurrentCamera -- local only
	end
	sky.Color = PINK:Lerp(BLUE, t)
end

local cc = nil
local function tint(kind: string?)
	if not kind or UI.effects() <= 0 then
		if cc then
			cc:Destroy()
			cc = nil
		end
		return
	end
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "ServerBrainCC"
		cc.Parent = Lighting
	end
	local fx = UI.effects()
	if kind == "genius" then
		cc.TintColor = Color3.fromRGB(235, 245, 255) -- a little cooler, never warm
		cc.Saturation = -0.05 * fx
	else
		cc.TintColor = Color3.new(1, 1, 1)
		cc.Saturation = 0.25 * fx
	end
	-- outside town (Moon, castle, white room) the tint switches off
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local DN = Config.DayNight
	local inTown = true
	if root and DN and DN.TownRadius then
		local p = root.Position
		inTown = Vector2.new(p.X, p.Z).Magnitude <= DN.TownRadius and (not DN.TownMaxY or p.Y <= DN.TownMaxY)
	end
	cc.Enabled = inTown
end

---------------------------------------------------------------------
-- the loop: read the attributes 4× a second
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.25)
		local enabled = workspace:GetAttribute("SB_On") == true
		local st = UI.state
		local hasPath = st ~= nil and st.path ~= nil and not st.dead
		local m = tonumber(workspace:GetAttribute("SB_Meter")) or 0
		local t = math.clamp((m + 100) / 200, 0, 1)
		local ev = workspace:GetAttribute("SB_Event")
		local cool = workspace:GetAttribute("SB_CoolUntil")
		local cooling = typeof(cool) == "number" and cool > os.time()
		pill.Visible = enabled and hasPath and not UI.isModalOpen()
		dot.Position = UDim2.fromScale(t, 0.5)
		track.BackgroundTransparency = cooling and 0.6 or 0
		left.Text = isAnimal() and "🐶" or "🌀"
		-- banner
		local text = nil
		local count = workspace:GetAttribute("SB_Count")
		if typeof(ev) == "string" then
			local endsAt = tonumber(workspace:GetAttribute("SB_EndsAt")) or os.time()
			text = string.format(ev == "genius" and TB.GeniusOn or TB.StormOn, mmss(endsAt - os.time()))
		elseif typeof(count) == "string" then
			local kind, n = string.match(count, "^(%a+):(.+)$")
			if n == "wait" then
				text = TB.WaitMeteors
			elseif tonumber(n) then
				text = string.format(kind == "genius" and TB.CountGenius or TB.CountStorm, tonumber(n))
			end
		end
		banner.Visible = enabled and hasPath and text ~= nil and not UI.isModalOpen()
		banner.Text = text or ""
		banner.BackgroundColor3 = (ev == "genius" or (count and string.find(tostring(count), "genius"))) and Color3.fromRGB(30, 60, 110) or Color3.fromRGB(90, 30, 90)
		local low = UI.settings and UI.settings.lowGraphics == true
		skyBrain(enabled and not low, t)
		tint(enabled and typeof(ev) == "string" and ev or nil)
	end
end)

return ServerBrainHud
