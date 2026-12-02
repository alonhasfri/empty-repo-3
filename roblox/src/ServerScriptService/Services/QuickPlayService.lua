-- QuickPlayService.lua (1.8.5, tester feedback: "a button next to Phone and Library that gives
-- multiple-choice questions and points"). A quick optional round of Config.QuickPlay.Questions
-- questions from the Library and Jack B fact pools.
--   Gain: right answers give brain cells.   Lose: the WRONG (dumbest) answer wins and drops cells.
-- The server keeps the answers, checks timing, and shuffles questions with a per-player bag so
-- nothing repeats until the pool is used up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local QuickPlayService = {}
local QP = Config.QuickPlay

local POOL = {}
for _, src in ipairs({ Content.Library, Content.Theater }) do
	for _, item in ipairs(src or {}) do
		if item.q and item.options and item.answer then
			table.insert(POOL, item)
		end
	end
end

local bags = {} -- [player] = { index, ... } still to draw
-- batch 2 #6: rounds and cooldowns are kept by UserId and NOT cleared when you leave, so leaving
-- and rejoining (same server) resumes the same round instead of rolling new questions.
local rounds = {} -- [userId] = { items = {...}, i = 1, score = 0, last = os.clock(), started = os.clock() }
local nextAt = {} -- [userId] = os.clock() when the next round may start

-- batch 2 #19: never the same question twice in one round (the bag can refill mid-round)
local function takeUnused(bag, used)
	for k = #bag, 1, -1 do
		if not used[bag[k]] then
			local idx = table.remove(bag, k)
			used[idx] = true
			return POOL[idx]
		end
	end
	return nil
end

local function draw(player: Player, used)
	local bag = bags[player]
	local got = bag and takeUnused(bag, used)
	if got then
		return got
	end
	do
		bag = {}
		for i = 1, #POOL do
			bag[i] = i
		end
		for i = #bag, 2, -1 do -- shuffle
			local j = math.random(1, i)
			bag[i], bag[j] = bag[j], bag[i]
		end
		bags[player] = bag
	end
	return takeUnused(bag, used) or POOL[table.remove(bag)]
end

local function public(item)
	return { q = item.q, options = item.options }
end

Net.on("qp_start", function(player)
	local data = DataService.get(player)
	if not data or data.dead or not data.path then
		return { ok = false, msg = Content.QuickPlay.PickDoor }
	end
	local stage = player:GetAttribute("Stage")
	if stage and stage ~= "human" and stage ~= "barelyhuman" then -- batch 2: Barely Human is still a human
		return { ok = false, msg = Content.QuickPlay.Animal }
	end
	local uid = player.UserId
	local now = os.clock()
	local open = rounds[uid]
	if open then
		if now - open.last <= QP.SecondsPerQuestion + 1 then
			-- batch 2 #6: closing and reopening resumes the SAME question (no skipping), with a fresh timer
			open.last = now
			return { ok = true, total = #open.items, index = open.i, question = public(open.items[open.i]), seconds = QP.SecondsPerQuestion, lose = data.path == "Lose" }
		end
		-- walked away from it: that round is over (no reward) and the cooldown counts from then
		rounds[uid] = nil
		nextAt[uid] = math.max(nextAt[uid] or 0, open.last + QP.Cooldown)
	end
	local wait = (nextAt[uid] or 0) - now
	if wait > 0 then
		return { ok = false, msg = string.format(Content.QuickPlay.Cooldown, math.ceil(wait)) }
	end
	local items = {}
	local used = {}
	for i = 1, math.min(QP.Questions, #POOL) do
		items[i] = draw(player, used)
	end
	rounds[uid] = { items = items, i = 1, score = 0, last = os.clock(), started = os.clock() }
	return { ok = true, total = #items, question = public(items[1]), seconds = QP.SecondsPerQuestion, lose = data.path == "Lose" }
end)

Net.on("qp_answer", function(player, d)
	local uid = player.UserId
	local r = rounds[uid]
	local data = DataService.get(player)
	if not r or not data or typeof(d) ~= "table" then
		return { ok = false }
	end
	local now = os.clock()
	if now - r.last < QP.MinAnswerSeconds then
		return { ok = false, msg = Content.QuickPlay.TooFast }
	end
	local item = r.items[r.i]
	local choice = tonumber(d.choice)
	-- batch 2 #6: only a real button counts (1 to the number of answers); 99 used to win on Lose
	if choice == nil or choice ~= math.floor(choice) or choice < 1 or choice > #item.options then
		return { ok = false }
	end
	local inTime = now - r.last <= QP.SecondsPerQuestion + 1
	local right = choice == item.answer
	local lose = data.path == "Lose"
	local win = inTime and choice ~= nil and (lose and not right or (not lose and right))
	if win then
		r.score += 1
	end
	r.i += 1
	r.last = now
	local res = { ok = true, win = win, answer = item.answer, fact = item.text, timeUp = not inTime }
	if r.i <= #r.items then
		res.question = public(r.items[r.i])
		return res
	end
	-- round over: reward from the score
	rounds[uid] = nil
	nextAt[uid] = now + QP.Cooldown
	res.done = true
	res.score = r.score
	res.total = #r.items
	if r.score > 0 then
		local pts = r.score * QP.PointsPerWin * (workspace:GetAttribute("Inv_translator") and Config.InventionPerks.TranslatorQuiz or 1) -- 1.9.1
		if lose then
			BrainService.lose(player, pts, "quickplay")
		else
			BrainService.gain(player, pts, "quickplay")
		end
	end
	return res
end)

Players.PlayerRemoving:Connect(function(p)
	bags[p] = nil -- rounds and nextAt stay (kept by UserId): a rejoin can't skip questions or reset the cooldown
end)

function QuickPlayService.start() end

return QuickPlayService
