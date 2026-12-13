-- DayNight.lua (1.8.1): a smooth day-night cycle in town, the same clock for everyone (from server time).
-- Settings → ☀️ Always day turns it off. Streetlights switch on at dusk (unless Low graphics is on).
-- Night is never pitch black (a floor on the ambient light), and the moon, the white room and the castle
-- keep their own lighting (the cycle only runs in town). Each brain look keeps its colour mood on top.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)
local LowGraphics = require(script.Parent.LowGraphics)

local CD = Config.DayNight
local player = Players.LocalPlayer
local DayNight = {}

local serverOffset = 0
function DayNight.onState(st)
	if st and st.serverNow then
		serverOffset = st.serverNow - os.time()
	end
end

local function inTown(): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return true
	end
	local p = root.Position
	return p.Y < CD.TownMaxY and math.abs(p.X) < CD.TownRadius and math.abs(p.Z) < CD.TownRadius
end

local function isNight(clock: number): boolean
	return clock >= CD.LightsOnAt or clock < CD.LightsOffAt
end

local lampsOn = nil
local function setLamps(on: boolean)
	if on == lampsOn or LowGraphics.isOn() then
		return
	end
	lampsOn = on
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("PointLight") and d.Parent and d.Parent.Name == "LampHead" then
			d.Enabled = on
		end
	end
end

-- 1.9: the skyline windows and highway lamps glow at night (glass by day)
local CollectionService = game:GetService("CollectionService")
local windowsLit = nil
local function setWindows(on: boolean)
	if on == windowsLit then
		return
	end
	windowsLit = on
	local W = Config.Map.Skyline.Windows
	for _, p in ipairs(CollectionService:GetTagged("SkylineWindow")) do
		if p:IsA("BasePart") then
			p.Material = on and Enum.Material.Neon or Enum.Material.Glass
			p.Color = on and W.Night or W.Day
		end
	end
end

-- batch 2 #1: night dims the light; once it's day again (by the clock, "Always day" or the test
-- command) the look's own light comes back. It used to stay night-grey until your brain level changed.
local dimmed = false
local function nightLight(night: boolean)
	if night then
		dimmed = true
		Lighting.Ambient = Lighting.Ambient:Lerp(CD.NightAmbient, 0.2) -- never pitch black at night
		Lighting.OutdoorAmbient = CD.NightOutdoor
		return
	end
	if not dimmed then
		return -- nothing to undo (and other scripts' lighting is left alone)
	end
	local lookAmbient = Lighting:GetAttribute("LookAmbient")
	local lookOutdoor = Lighting:GetAttribute("LookOutdoor")
	if typeof(lookOutdoor) == "Color3" then
		Lighting.OutdoorAmbient = lookOutdoor
	end
	if typeof(lookAmbient) ~= "Color3" then
		dimmed = false
		return
	end
	local a = Lighting.Ambient
	if math.abs(a.R - lookAmbient.R) + math.abs(a.G - lookAmbient.G) + math.abs(a.B - lookAmbient.B) < 0.02 then
		Lighting.Ambient = lookAmbient
		dimmed = false
	else
		Lighting.Ambient = a:Lerp(lookAmbient, 0.25)
	end
end

task.spawn(function()
	while true do
		task.wait(1)
		local s = UI.settings
		if inTown() then
			local clock
			if Lighting:GetAttribute("TestClock") then
				-- 1.9 test command "Time of day" (only on this screen); batch 2: it dims at night too now
				clock = Lighting:GetAttribute("TestClock")
			elseif s and s.alwaysDay then
				clock = Lighting:GetAttribute("LookClock") or 13
			else
				local length = CD.DayMinutes * 60
				local t = ((os.time() + serverOffset) % length) / length -- 0..1
				clock = (t * 24 + CD.StartHour) % 24
			end
			local night = isNight(clock)
			Lighting.ClockTime = clock
			setLamps(night)
			setWindows(night)
			nightLight(night)
		end
	end
end)

-- vacation checks: STREAMING. Lamps and skyline windows that load later (far streets) copy the current
-- night/day state; the switches above only touch what was loaded at that moment. No-op when off.
do
	local Streaming = require(ReplicatedStorage.Shared.Streaming)
	Streaming.onAdded(workspace, function(d)
		if lampsOn ~= nil and not LowGraphics.isOn() and d:IsA("PointLight") and d.Parent and d.Parent.Name == "LampHead" then
			d.Enabled = lampsOn
		end
	end)
	Streaming.onTagAdded("SkylineWindow", function(p)
		if windowsLit ~= nil and p:IsA("BasePart") then
			local W = Config.Map.Skyline.Windows
			p.Material = windowsLit and Enum.Material.Neon or Enum.Material.Glass
			p.Color = windowsLit and W.Night or W.Day
		end
	end)
end

return DayNight
