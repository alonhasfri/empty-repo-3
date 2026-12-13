-- MinigameService (1.9 Gain path redesign): one small framework for every minigame.
-- A feature (jobs, big life events, genius branches) starts a round with MinigameService.begin();
-- the client plays it and sends "mg_finish" with its score. The server checks:
--   * a round was really started, for this game
--   * it lasted long enough (Config.Minigames.MinPassFactor of the fastest possible time) and not too long (seconds + Grace)
--   * the score is possible (score <= elapsed * maxPerSecond)
-- then calls the feature's handler: handlers[context](player, round, score, passed) -> result table.
-- Numbers: Config.Minigames. Text: Content.Minigames.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local Net = require(script.Parent.Net)

local MinigameService = {}
MinigameService.handlers = {} -- [context] = function(player, round, score, passed) -> table

local MG = Config.Minigames
local rounds = {} -- [player] = round

-- Start a round. level 1-4 makes it faster and raises the goal. extra = anything the handler needs.
function MinigameService.begin(player, game: string, context: string, level: number?, extra)
	local def = MG.Games[game]
	if not def then
		return nil
	end
	level = math.clamp(math.floor(level or 1), 1, 4)
	local seconds = math.max(MG.MinRound, def.seconds - (level - 1) * MG.LevelFaster)
	-- 1.9.3: the "Extra time on timed games" setting (it was for the removed Skill Gates)
	local okData, data = pcall(function()
		return require(script.Parent.DataService).get(player)
	end)
	if okData and data and data.settings and data.settings.extraTime then
		seconds = math.floor(seconds * Config.GateExtraTimeMultiplier)
	end
	local round = {
		game = game,
		context = context,
		level = level,
		seconds = seconds,
		pass = def.pass + (level - 1),
		seed = math.random(1, 2 ^ 30),
		started = os.clock(),
		extra = extra,
	}
	rounds[player] = round
	-- batch 3: a skin (job, Lose joke job, animal) can rename the game and change its how-to
	local skinKey = extra and extra.client and extra.client.skin
	local skins = skinKey and Content.Minigames.Skins and Content.Minigames.Skins[skinKey]
	local skinText = skins and skins[game]
	return {
		ok = true,
		minigame = game,
		seconds = seconds,
		pass = round.pass,
		level = level,
		seed = round.seed,
		title = skinText and skinText.title or Content.Minigames.Games[game].title,
		how = skinText and skinText.how or Content.Minigames.Games[game].how,
		data = extra and extra.client or nil, -- 1.9.1: game-specific data for the client (e.g. a restaurant menu)
	}
end

-- batch 3: 2+ games per job that take turns. Picks the next game from a list, never the same one twice
-- in a row for this player (a shuffle bag per key).
local bags = {} -- [player] = { [key] = { list..., last = game } }
function MinigameService.nextGame(player, key: string, list): string
	bags[player] = bags[player] or {}
	local b = bags[player][key]
	if not b or #b == 0 then
		b = table.clone(list)
		for i = #b, 2, -1 do
			local j = math.random(1, i)
			b[i], b[j] = b[j], b[i]
		end
		local last = bags[player][key] and bags[player][key].last
		if #b > 1 and b[#b] == last then
			b[1], b[#b] = b[#b], b[1]
		end
		bags[player][key] = b
	end
	local game = table.remove(b)
	b.last = game
	return game
end

function MinigameService.cancel(player)
	rounds[player] = nil
end

-- The client sends this when the player taps START, so time spent reading the intro
-- doesn't count against the round (the clock otherwise starts at begin()).
Net.on("mg_go", function(player, d)
	local round = rounds[player]
	if not round or typeof(d) ~= "table" or d.game ~= round.game or round.go then
		return { ok = false }
	end
	round.go = true
	-- never later than a minute after begin(), so a round can't be parked forever
	round.started = math.min(os.clock(), round.started + 60)
	return { ok = true }
end)

Net.on("mg_finish", function(player, d)
	local round = rounds[player]
	if not round or typeof(d) ~= "table" or d.game ~= round.game then
		return { ok = false }
	end
	rounds[player] = nil
	local def = MG.Games[round.game]
	local elapsed = os.clock() - round.started
	local score = tonumber(d.score) or 0
	if score ~= score then -- NaN
		score = 0
	end
	score = math.max(0, math.floor(score))
	-- quitting early is fine, a WIN that came impossibly early is not
	-- 1.9.3: a win is too fast only if it beat the fastest humanly possible time (rounds end at the goal now)
	local tooFast = score >= round.pass and elapsed < (round.pass / def.maxPerSecond) * MG.MinPassFactor
	local tooLate = elapsed > round.seconds + MG.Grace
	local impossible = score > math.ceil(elapsed * def.maxPerSecond) + 1
	if tooFast or tooLate or impossible then
		score = 0
	end
	-- vacation checks: rounds end the moment you reach the goal (plus a 0.8 s flash), so a real player
	-- scores about the goal. A script could send the most the speed check allows and get a big bonus.
	score = math.min(score, round.pass + (MG.MaxOverPass or 3))
	local passed = score >= round.pass
	local handler = MinigameService.handlers[round.context]
	local result = handler and handler(player, round, score, passed) or {}
	result.ok = true
	result.score = score
	result.pass = round.pass
	result.passed = passed
	result.flagged = (tooFast or impossible) or nil
	return result
end)

Players.PlayerRemoving:Connect(function(player)
	rounds[player] = nil
	bags[player] = nil
end)

return MinigameService
