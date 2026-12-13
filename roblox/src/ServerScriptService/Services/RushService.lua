-- RushService.lua (vacation feature #1, Dec 13 — written without Studio, NOT play-tested yet)
-- Brainrot Rush (Lose), Focus Rush (Gain) and the picture Rush (animals).
--
-- Why: Roblox (Aug 2026) removes games that reward endless feed scrolling. BrainTok swipes and BrainTalks clips
-- now pay nothing (Config.FeedPays = false, always). Rewards come only from these short rounds:
--   * 30 s, a clear end, a result screen, a manual "Again" (nothing auto-starts)
--   * a "Go outside?" rest card after every Config.Rush.RestEvery rounds in a row
--   * a daily soft cap (rounds pay half after DailyFullRounds), shown BEFORE the round starts
--
-- The server decides everything: it deals each trio of cards, knows which card is right (the client never
-- learns it), keeps the combo, checks the clock and the tap speed, and pays ONCE when the round ends — even
-- if the client never says the round is over (a server timer closes it).
-- Switched by Config.Features.BrainrotRush (default OFF; staff can toggle it live with the feature command).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Content = require(Shared.Content)
local Brain = require(Shared.Brain)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local RushService = {}

local CR = Config.Rush
local TR = Content.Rush
local LAG_TAP = 1 -- taps up to 1 s after the clock ends still count (phone lag)

local sessions = {} -- [player] = { round, nextId, inRow, lastEnd, restUntil, lastResult }

local function sess(player)
	local x = sessions[player]
	if not x then
		x = { nextId = 0, inRow = 0, lastEnd = 0, restUntil = 0 }
		sessions[player] = x
	end
	return x
end

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
end)

local function today(): number
	return math.floor(os.time() / 86400) -- same day as QuestService
end

-- nil-safe save field: data.rush = { day, rounds, best, bestCombo, total }
local function saved(data)
	local r = data.rush
	if typeof(r) ~= "table" then
		r = {}
		data.rush = r
	end
	r.day = tonumber(r.day) or 0
	r.rounds = tonumber(r.rounds) or 0
	r.best = tonumber(r.best) or 0
	r.bestCombo = tonumber(r.bestCombo) or 0
	r.total = tonumber(r.total) or 0
	if r.day ~= today() then
		r.day = today()
		r.rounds = 0
	end
	return r
end

local function on(): boolean
	return BrainService.feature("BrainrotRush") and Config.Features.BrainrotRush == true
end

-- which Rush this player gets right now: "lose", "gain" or "animal" (+ the animal picture set), or nil + why
local function modeFor(player): (string?, string?)
	local data = DataService.get(player)
	if not data then
		return nil, TR.Loading
	end
	if not on() then
		return nil, TR.Off
	end
	if data.dead or (data.path ~= "Lose" and data.path ~= "Gain") then
		return nil, TR.NotYours
	end
	local blocked = BrainService.blocked(player)
	-- stressed Gain players may still play (Focus Rush is a way to calm down), anything else blocks
	if blocked and not (data.path == "Gain" and string.find(blocked, "stressed")) then
		return nil, blocked
	end
	local stage = Brain.stage(data.cells or 0, BrainService.secretAnimals).key
	local human = stage == "human" or stage == "barelyhuman"
	if data.path == "Gain" then
		if not human then
			return nil, Content.BrainTalks.NoAnimals
		end
		return "gain", nil
	end
	if human then
		return "lose", nil
	end
	if stage == "dead" then
		return nil, TR.NotYours
	end
	local set = TR.AnimalPics[stage] and stage or TR.AnimalUse[stage] or "dog"
	return "animal", set
end

local function pick(list)
	return list[math.random(1, #list)]
end

local function shuffle(t)
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

-- deal the next three cards. The client gets only { icon, title } per card; the server keeps the answer.
local function deal(round)
	round.trioId += 1
	local cards = {}
	local smart, rot = Content.BrainTalks.Smart, Content.BrainTalks.Rot
	if round.mode == "animal" then
		local set = TR.AnimalPics[round.set] or TR.AnimalPics.dog
		local bad = shuffle(table.clone(set.bad))
		cards = { { icon = pick(set.good), good = true }, { icon = bad[1] }, { icon = bad[2] } }
	else
		local good, other = rot, smart -- Lose: tap the brainrot among two smart talks
		if round.mode == "gain" then
			good, other = smart, rot -- Gain: tap the smart talk among two brainrot clips
		end
		local g = pick(good)
		local a = pick(other)
		local b = pick(other)
		for _ = 1, 6 do
			if b.title ~= a.title then
				break
			end
			b = pick(other)
		end
		cards = { { icon = g.icon, title = g.title, good = true }, { icon = a.icon, title = a.title }, { icon = b.icon, title = b.title } }
	end
	shuffle(cards)
	local out = {}
	for i, c in ipairs(cards) do
		if c.good then
			round.answer = i
		end
		out[i] = { icon = c.icon, title = c.title }
	end
	round.trio = { id = round.trioId, cards = out }
	return round.trio
end

local function comboMult(combo: number): number
	for _, step in ipairs(CR.Combo) do
		if combo >= step.from then
			return step.mult
		end
	end
	return 1
end

local function restLeft(x): number
	return math.max(0, math.ceil(x.restUntil - os.clock()))
end

-- close the round and pay once. Safe to call twice (the second call returns the stored result).
local function finish(player, x, roundId: number)
	local round = x.round
	if not round or round.id ~= roundId then
		return x.lastResult
	end
	x.round = nil
	local data = DataService.get(player)
	local result = {
		ok = true,
		done = true,
		mode = round.mode,
		set = round.set,
		hits = round.hits,
		misses = round.misses,
		bestCombo = round.bestCombo,
		accuracy = (round.hits + round.misses) > 0 and math.floor(round.hits / (round.hits + round.misses) * 100 + 0.5) or 0,
		softCap = round.softCap,
		paid = false,
	}
	if not data then
		x.lastResult = result
		return result
	end
	-- the path or form changed mid-round (door, ending, admin): no pay
	local still = (round.mode == "gain" and data.path == "Gain") or (round.mode ~= "gain" and data.path == "Lose" and not data.dead)
	local mult = (round.softCap and CR.SoftCapMult or 1) * (round.mode == "animal" and CR.AnimalMult or 1)
	if still and round.hits > 0 then
		if round.mode == "gain" then
			local pts = math.min(round.points, CR.GainRoundMax) * mult
			local amount = BrainService.gain(player, pts, "braintalks") -- same reason key: daily quests keep counting
			local calm = math.min(round.hits * CR.GainStressPerHit, CR.GainStressMax) * mult
			BrainService.stress(player, -calm)
			result.amountText = Brain.shortNumber(math.floor(amount or 0))
			result.stress = math.floor(calm + 0.5)
		else
			local pts = math.min(round.points, CR.LoseRoundMax) * mult
			-- pay as if each point came one at a time (0.978^pts), not one giant linear chunk
			local r = math.clamp(Config.Rates.LoseRate, 0.0001, 0.5)
			local linear = (1 - (1 - r) ^ pts) / r
			local before = data.cells
			local amount = BrainService.lose(player, linear, "scroll") -- same reason key as the old swipes
			result.amountText = Brain.shortNumber(math.floor(amount or 0))
			result.pct = (before and before > 0) and math.floor((amount or 0) / before * 100 + 0.5) or 0
		end
		result.paid = true
	end
	-- save + session counters
	local s = saved(data)
	s.rounds += 1
	s.total += 1
	s.best = math.max(s.best, round.hits)
	s.bestCombo = math.max(s.bestCombo, round.bestCombo)
	local now = os.clock()
	if now - x.lastEnd <= CR.InRowGap then
		x.inRow += 1
	else
		x.inRow = 1
	end
	x.lastEnd = now
	if x.inRow >= CR.RestEvery then
		x.inRow = 0
		x.restUntil = now + CR.RestSeconds
	end
	result.rest = restLeft(x)
	result.rounds = s.rounds
	result.full = CR.DailyFullRounds
	result.nextSoftCap = s.rounds >= CR.DailyFullRounds
	x.lastResult = result
	return result
end

function RushService.info(player)
	local mode, setOrWhy = modeFor(player)
	local data = DataService.get(player)
	if not mode or not data then
		return { ok = true, on = on(), mode = nil, msg = setOrWhy }
	end
	local x = sess(player)
	local s = saved(data)
	return {
		ok = true,
		on = true,
		mode = mode,
		set = mode == "animal" and setOrWhy or nil,
		rounds = s.rounds,
		full = CR.DailyFullRounds,
		softCap = s.rounds >= CR.DailyFullRounds,
		rest = restLeft(x),
		seconds = CR.Seconds,
		best = s.best,
	}
end

Net.on("rush_info", function(player)
	return RushService.info(player)
end)

Net.on("rush_start", function(player)
	local mode, setOrWhy = modeFor(player)
	if not mode then
		return { ok = false, msg = setOrWhy }
	end
	local data = DataService.get(player)
	local x = sess(player)
	local now = os.clock()
	if x.round then
		local r = x.round
		if now < r.startAt + CR.Seconds + CR.Grace then
			return { ok = false, msg = TR.Busy }
		end
		finish(player, x, r.id) -- an old round nobody closed
	end
	if now < x.restUntil then
		return { ok = false, msg = string.format(TR.Resting, restLeft(x)), rest = restLeft(x) }
	end
	local s = saved(data)
	local first = s.total == 0
	x.nextId += 1
	local round = {
		id = x.nextId,
		mode = mode,
		set = mode == "animal" and setOrWhy or nil,
		startAt = now + (first and CR.HowToSeconds or 0),
		trioId = 0,
		hits = 0,
		misses = 0,
		combo = 0,
		bestCombo = 0,
		points = 0,
		taps = 0,
		lastTap = 0,
		softCap = s.rounds >= CR.DailyFullRounds, -- decided (and shown) before the round, never a surprise
	}
	x.round = round
	local trio = deal(round)
	-- the server closes the round by itself, even if the client never calls rush_end
	local closeAfter = (round.startAt - now) + CR.Seconds + CR.Grace
	task.delay(closeAfter, function()
		if player.Parent and sessions[player] == x and x.round == round then
			local res = finish(player, x, round.id)
			if res then
				Net.send(player, "rushResult", res)
			end
		end
	end)
	return {
		ok = true,
		round = round.id,
		mode = mode,
		set = round.set,
		seconds = CR.Seconds,
		howTo = first and CR.HowToSeconds or 0,
		softCap = round.softCap,
		trio = trio,
	}
end)

Net.on("rush_tap", function(player, d)
	local x = sess(player)
	local round = x.round
	local roundId, trioId, choice = tonumber(d.round), tonumber(d.trio), tonumber(d.pick)
	if not round or roundId ~= round.id then
		return { ok = false, over = true }
	end
	if trioId ~= round.trioId or not choice or choice ~= math.floor(choice) or choice < 1 or choice > 3 then
		return { ok = false, trio = round.trio } -- stale or bad tap: resend the current cards
	end
	local now = os.clock()
	if now < round.startAt then
		return { ok = false, trio = round.trio } -- still in the how-to
	end
	if now > round.startAt + CR.Seconds + LAG_TAP then
		return { ok = false, over = true }
	end
	if now - round.lastTap < CR.MinTapGap or round.taps >= CR.MaxTaps then
		return { ok = false, msg = TR.TooFast, trio = round.trio }
	end
	round.lastTap = now
	round.taps += 1
	local right = choice == round.answer
	if right then
		round.hits += 1
		round.combo += 1
		round.bestCombo = math.max(round.bestCombo, round.combo)
		local per = round.mode == "gain" and CR.GainPointsPerHit or CR.LosePointsPerHit
		round.points += per * comboMult(round.combo)
	else
		round.misses += 1
		round.combo = 0
	end
	return { ok = true, right = right, combo = round.combo, trio = deal(round) }
end)

Net.on("rush_end", function(player, d)
	local x = sess(player)
	local roundId = tonumber(d.round)
	if not roundId then
		return { ok = false }
	end
	if x.round and x.round.id == roundId then
		-- the round ends when the client's clock hits 0 (or the player closes it early: pays what was earned)
		return finish(player, x, roundId) or { ok = false }
	end
	if x.lastResult and x.nextId == roundId then
		return x.lastResult -- the server timer already closed it
	end
	return { ok = false }
end)

-- staff/tester command (AdminService H.rushreset): today's count and the rest card start over
function RushService.reset(player)
	local data = DataService.get(player)
	if data then
		local s = saved(data)
		s.rounds = 0
	end
	local x = sess(player)
	x.restUntil = 0
	x.inRow = 0
	x.round = nil
end

return RushService
