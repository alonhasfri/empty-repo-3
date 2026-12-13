-- OnboardingService.lua (vacation feature #2, Dec 13 — written without Studio, NOT play-tested yet)
-- The first 3 minutes of a brand-new player (Config.Onboarding.Enabled, default OFF):
--   * a guaranteed first Golden Brain FirstGoldenAt seconds after the door (first run only)
--   * the Roblox onboarding funnel (Creator Hub -> Analytics -> Onboarding funnel), logged ONLY from server
--     events, once per new player, steps in order. data.onboardStep (nil-safe) remembers the last step logged.
-- The Starter boost itself lives in BrainService (starterMult), the hints on the client (Client/Hints.lua).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Brain = require(ReplicatedStorage.Shared.Brain)

local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local OnboardingService = {}
local CO = Config.Onboarding

local STEPS = { "Loaded", "DoorPicked", "LandedPop", "FirstReward", "BigChange", "Played5Min" }
local STEP = {}
for i, name in ipairs(STEPS) do
	STEP[name] = i
end

local joinedAt = {} -- [player] = os.clock() of the first door (played-minutes step)

local function enabled(): boolean
	return CO ~= nil and CO.Enabled == true
end

local function analytics()
	local ok, svc = pcall(function()
		return game:GetService("AnalyticsService")
	end)
	return ok and svc or nil
end

-- log one funnel step, only in order and only for players who started as brand new (onboardStep set at Loaded)
local function logStep(player: Player, name: string)
	if not enabled() then
		return
	end
	local data = DataService.get(player)
	local step = STEP[name]
	if not data or not step then
		return
	end
	local last = tonumber(data.onboardStep)
	if last == nil then
		if step ~= 1 then
			return -- an old player (or one who joined before this feature): never logged
		end
		last = 0
	end
	if step <= last then
		return
	end
	data.onboardStep = step
	local svc = analytics()
	if svc then
		local ok, err = pcall(function()
			svc:LogOnboardingFunnelStepEvent(player, step, name)
		end)
		if not ok then
			warn("[Onboarding] funnel step " .. name .. " not logged: " .. tostring(err))
		end
	end
end

local function logCustom(player: Player, name: string)
	local svc = analytics()
	if svc then
		pcall(function()
			svc:LogCustomEvent(player, name)
		end)
	end
end

local function onJoin(player: Player)
	-- wait for the save to load (DataService loads on PlayerAdded)
	for _ = 1, 60 do
		if not player.Parent or DataService.get(player) then
			break
		end
		task.wait(0.5)
	end
	local data = DataService.get(player)
	if data and data.path == nil and data.onboardStep == nil and enabled() then
		logStep(player, "Loaded")
	end
end

-- hooks from BrainService
BrainService.hooks.onDoorPicked = function(player: Player, path: string, brandNew: boolean)
	if not enabled() or not brandNew then
		return
	end
	joinedAt[player] = os.clock()
	logStep(player, "DoorPicked")
	logCustom(player, "DoorPicked_" .. tostring(path))
	-- the guaranteed first Golden Brain (spawned and paid by GoldenBrainService, same touch checks as always)
	local runId = DataService.get(player) and DataService.get(player).runStart
	task.delay(CO.FirstGoldenAt, function()
		local d = DataService.get(player)
		if player.Parent and d and d.runStart == runId and not d.dead then
			local ok, GB = pcall(require, script.Parent.GoldenBrainService)
			if ok and GB and GB.spawnFor then
				pcall(GB.spawnFor, player)
			end
		end
	end)
end

BrainService.hooks.onFirstWow = function(player: Player, brandNew: boolean)
	if brandNew then
		logStep(player, "LandedPop")
	end
end

BrainService.hooks.onRewardExtra = function(player: Player, reason: string?)
	if reason and reason ~= "firstWow" then
		logStep(player, "FirstReward")
	end
end

-- big change (Gain: IQ 100, Lose: the Dog) and "played 5 minutes", checked every few seconds
task.spawn(function()
	while true do
		task.wait(5)
		if enabled() then
			for _, player in ipairs(Players:GetPlayers()) do
				local data = DataService.get(player)
				local last = data and tonumber(data.onboardStep)
				if data and last and last < #STEPS and data.path then
					if last >= STEP.FirstReward then
						local big = false
						if data.path == "Gain" then
							big = Brain.iq(data.cells or 0) >= 100
						else
							local key = Brain.stage(data.cells or 0, BrainService.secretAnimals).key
							big = key ~= "human" and key ~= "barelyhuman"
						end
						if big then
							logStep(player, "BigChange")
						end
					end
					local t0 = joinedAt[player]
					if t0 and tonumber(data.onboardStep) == STEP.BigChange and os.clock() - t0 >= CO.PlayedMinutesStep * 60 then
						logStep(player, "Played5Min")
					end
				end
			end
		end
	end
end)

Players.PlayerAdded:Connect(function(p)
	task.spawn(onJoin, p)
end)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, p)
end
Players.PlayerRemoving:Connect(function(p)
	joinedAt[p] = nil
end)

return OnboardingService
