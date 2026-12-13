-- BuddyService.lua (vacation feature #3, Dec 13 — written without Studio, NOT play-tested yet)
-- Bring a Brain Buddy (Config.Buddy.Enabled, default OFF). Free cosmetics and small capped coins only.
--   * buddy_invite: the client asks before opening Roblox's own invite prompt; the server counts (spam cap).
--     Sending an invite gives NOTHING. Rewards come only from playing together.
--   * Referral: GetJoinData() -> ReferredByPlayerId, else LaunchData {"b":1,"f":userId}. Set once per player.
--     Invitee + inviter in the same server for TogetherSeconds (neither AFK) -> both get the Brain Buddies Cap,
--     the inviter gets ReferralCoins (first MaxReferrals friends, lifetime).
--   * Real Roblox friends in the server: coins every FriendTick (daily cap) and "buddy days" (1 / 3 / 7 -> cosmetics).
--   * Split-brain spark: a Gain human near a Lose player (human or animal) for NeedSeconds. Gain: brain up, Lose
--     human: brain down (progress), animal: coins only. Daily cap + per-pair cooldown. The server sets the
--     "SplitWith" attribute on the Gain player; the client draws the beam.
-- Save field (made on demand, nil-safe): data.buddy = { referredBy, referred = {}, days, lastDay, daySecs, dayOf,
--   coinsDay, coinsToday, splitDay, splitToday, capDone }
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Brain = require(ReplicatedStorage.Shared.Brain)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local BuddyService = {}
local CB = Config.Buddy
local TB = Content.Buddy

local function enabled(): boolean
	return CB ~= nil and CB.Enabled == true
end

local function today(): number
	return math.floor(os.time() / 86400)
end

local function bud(data)
	local b = data.buddy
	if typeof(b) ~= "table" then
		b = {}
		data.buddy = b
	end
	if typeof(b.referred) ~= "table" then
		b.referred = {}
	end
	b.days = tonumber(b.days) or 0
	b.daySecs = tonumber(b.daySecs) or 0
	b.coinsToday = tonumber(b.coinsToday) or 0
	b.splitToday = tonumber(b.splitToday) or 0
	if b.dayOf ~= today() then
		b.dayOf = today()
		b.daySecs = 0
	end
	if b.coinsDay ~= today() then
		b.coinsDay = today()
		b.coinsToday = 0
	end
	if b.splitDay ~= today() then
		b.splitDay = today()
		b.splitToday = 0
	end
	return b
end

-- session state
local prompts = {} -- [player] = { times }
local together = {} -- [invitee] = seconds with their inviter
local friendSecs = {} -- [player] = seconds with friends since the last coin tick
local friendCache = {} -- ["a:b"] = bool
local fakeFriends = {} -- ["a:b"] = true (admin buddyfriend, this server only)
local pairNear = {} -- ["a:b"] = seconds near each other (split spark)
local pairLast = {} -- ["a:b"] = os.clock() of the last spark

local function pairKey(a: Player, b: Player): string
	local x, y = a.UserId, b.UserId
	if x > y then
		x, y = y, x
	end
	return tostring(x) .. ":" .. tostring(y)
end

local function isFriend(a: Player, b: Player): boolean
	local k = pairKey(a, b)
	if fakeFriends[k] then
		return true
	end
	local c = friendCache[k]
	if c == nil then
		local ok, res = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		c = ok and res == true
		friendCache[k] = c
	end
	return c
end

local function grant(player: Player, key: string): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	data.cosmetics = data.cosmetics or {}
	data.cosmetics.owned = data.cosmetics.owned or {}
	if data.cosmetics.owned[key] then
		return false
	end
	data.cosmetics.owned[key] = true
	return true
end

local function active(p: Player): boolean
	return p.Parent ~= nil and not p:GetAttribute("AFK") and DataService.get(p) ~= nil
end

local function isAnimal(data): boolean
	local key = Brain.stage(data.cells or 0, BrainService.secretAnimals).key
	return key ~= "human" and key ~= "barelyhuman"
end

---------------------------------------------------------------------
-- joining: who invited me?
---------------------------------------------------------------------
local function inviterFrom(player: Player): number?
	local ok, jd = pcall(function()
		return player:GetJoinData()
	end)
	if not ok or typeof(jd) ~= "table" then
		return nil
	end
	local id = tonumber(jd.ReferredByPlayerId)
	if id and id > 0 then
		return id
	end
	local ld = jd.LaunchData
	if typeof(ld) == "string" and #ld > 0 and #ld <= 200 then
		local ok2, t = pcall(function()
			return HttpService:JSONDecode(ld)
		end)
		if ok2 and typeof(t) == "table" and t.b == 1 then
			local f = tonumber(t.f)
			if f and f > 0 then
				return f
			end
		end
	end
	return nil
end

local function setInviter(player: Player, inviterId: number)
	local data = DataService.get(player)
	if not data or inviterId == player.UserId then
		return
	end
	local b = bud(data)
	if b.referredBy ~= nil then
		return -- each player counts only once
	end
	b.referredBy = inviterId
	local inviter = Players:GetPlayerByUserId(inviterId)
	if inviter then
		BrainService.toast(player, string.format(TB.YouJoined, inviter.DisplayName), "NotificationPing")
		BrainService.toast(inviter, string.format(TB.Joined, player.DisplayName), "NotificationPing")
	end
end

local function onJoin(player: Player)
	if not enabled() then
		return
	end
	for _ = 1, CB.LaunchWaitTries do
		if not player.Parent then
			return
		end
		if DataService.get(player) then
			local id = inviterFrom(player)
			if id then
				setInviter(player, id)
				return
			end
		end
		task.wait(1)
	end
end

---------------------------------------------------------------------
-- remotes
---------------------------------------------------------------------
Net.on("buddy_invite", function(player)
	if not enabled() then
		return { ok = false, msg = TB.Off }
	end
	local now = os.clock()
	local list = prompts[player] or {}
	for i = #list, 1, -1 do
		if now - list[i] > 600 then
			table.remove(list, i)
		end
	end
	if #list >= CB.PromptsPer10Min then
		return { ok = false, msg = TB.TooMany }
	end
	table.insert(list, now)
	prompts[player] = list
	-- the client opens Roblox's own prompt with these (nothing is rewarded for sending)
	return {
		ok = true,
		message = TB.PromptMessage,
		launchData = HttpService:JSONEncode({ b = 1, f = player.UserId }),
		messageId = CB.InviteMessageId ~= "" and CB.InviteMessageId or nil,
	}
end)

Net.on("buddy_state", function(player)
	local data = DataService.get(player)
	if not data or not enabled() then
		return { ok = false, msg = TB.Off }
	end
	local b = bud(data)
	local owned = (data.cosmetics and data.cosmetics.owned) or {}
	-- the longest "together" time involving me (as invitee, or as an inviter of someone here)
	local best = together[player] or 0
	for _, other in ipairs(Players:GetPlayers()) do
		local od = DataService.get(other)
		if od and typeof(od.buddy) == "table" and od.buddy.referredBy == player.UserId then
			best = math.max(best, together[other] or 0)
		end
	end
	return {
		ok = true,
		together = math.floor(best),
		need = CB.TogetherSeconds,
		days = b.days,
		coinsToday = b.coinsToday,
		coinsMax = CB.FriendCoinsPerDay,
		referralCoins = CB.ReferralCoins,
		maxReferrals = CB.MaxReferrals,
		referred = #b.referred,
		cap = owned.buddy_cap == true,
		trail = owned.buddy_trail == true,
		gold = owned.buddy_gold == true,
		animal = isAnimal(data),
	}
end)

---------------------------------------------------------------------
-- the loops
---------------------------------------------------------------------
local function rewardDay(player: Player, b)
	b.days += 1
	b.lastDay = today()
	local key = CB.DayRewards[b.days]
	if key and grant(player, key) then
		local nm = Content.Cosmetics.Names[key] or { "🎁", key }
		BrainService.toast(player, string.format(TB.DayReward, b.days, nm[1], nm[2]), "LevelUp")
	end
end

local function tick(dt: number)
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		local data = active(p) and DataService.get(p)
		if data and data.path then
			local b = bud(data)
			-- invited friend + inviter together
			if b.referredBy and not b.capDone then
				local inviter = Players:GetPlayerByUserId(b.referredBy)
				if inviter and active(inviter) then
					together[p] = (together[p] or 0) + dt
					if together[p] >= CB.TogetherSeconds then
						b.capDone = true
						grant(p, "buddy_cap")
						grant(inviter, "buddy_cap")
						BrainService.toast(p, TB.GotCap, "LevelUp")
						BrainService.toast(inviter, TB.GotCap, "LevelUp")
						local idata = DataService.get(inviter)
						if idata then
							local ib = bud(idata)
							local idKey = tostring(p.UserId)
							if #ib.referred < CB.MaxReferrals and not table.find(ib.referred, idKey) then
								table.insert(ib.referred, idKey)
								idata.coins = (idata.coins or 0) + CB.ReferralCoins
								BrainService.toast(inviter, string.format(TB.ReferralCoins, CB.ReferralCoins), "LevelUp")
							end
							BrainService.push(inviter)
						end
						BrainService.push(p)
					end
				end
			end
			-- real friends in the server
			local friends = 0
			for _, o in ipairs(list) do
				if o ~= p and active(o) and isFriend(p, o) then
					friends += 1
				end
			end
			if friends > 0 then
				friendSecs[p] = (friendSecs[p] or 0) + dt
				if friendSecs[p] >= CB.FriendTick then
					friendSecs[p] = 0
					local pay = math.min(friends, CB.MaxFriendsCounted) * CB.FriendCoins
					pay = math.min(pay, CB.FriendCoinsPerDay - b.coinsToday)
					if pay > 0 then
						b.coinsToday += pay
						data.coins = (data.coins or 0) + pay
						BrainService.toast(p, string.format(TB.FriendCoins, pay))
						BrainService.push(p)
					end
				end
				if b.lastDay ~= today() then
					b.daySecs += dt
					if b.daySecs >= CB.DayNeedsSeconds then
						rewardDay(p, b)
						BrainService.push(p)
					end
				end
			end
		end
	end
end

local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function spark(gainP: Player, loseP: Player)
	local CS = CB.Split
	local gd, ld = DataService.get(gainP), DataService.get(loseP)
	if not gd or not ld then
		return
	end
	local gb, lb = bud(gd), bud(ld)
	if gb.splitToday < CS.PerDay then
		gb.splitToday += 1
		BrainService.gain(gainP, CS.GainPoints, "split")
		BrainService.toast(gainP, TB.Split, "LevelUp")
	end
	if lb.splitToday < CS.PerDay then
		lb.splitToday += 1
		if isAnimal(ld) then
			ld.coins = (ld.coins or 0) + CS.AnimalCoins -- animals get coins, never cells
			BrainService.push(loseP)
		else
			BrainService.lose(loseP, CS.LosePoints, "split")
		end
		BrainService.toast(loseP, TB.Split, "LevelUp")
	end
end

local function splitCheck()
	local CS = CB.Split
	local list = Players:GetPlayers()
	local now = os.clock()
	for _, g in ipairs(list) do
		local gd = active(g) and DataService.get(g)
		local partner = nil
		if gd and gd.path == "Gain" and not gd.dead and not isAnimal(gd) then
			local gr = root(g)
			local bestDist = CS.Radius
			for _, l in ipairs(list) do
				local ld = l ~= g and active(l) and DataService.get(l)
				local lr = ld and ld.path == "Lose" and not ld.dead and root(l)
				if lr and gr then
					local dist = (lr.Position - gr.Position).Magnitude
					if dist <= bestDist then
						bestDist = dist
						partner = l
					end
				end
			end
		end
		g:SetAttribute("SplitWith", partner and partner.UserId or nil)
		if partner then
			local k = pairKey(g, partner)
			pairNear[k] = (pairNear[k] or 0) + CS.Check
			if pairNear[k] >= CS.NeedSeconds and now - (pairLast[k] or -math.huge) >= CS.PairCooldown then
				pairNear[k] = 0
				pairLast[k] = now
				spark(g, partner)
			end
		end
	end
end

---------------------------------------------------------------------
-- admin helpers (AdminService H.buddy*)
---------------------------------------------------------------------
function BuddyService.fakeInvite(actor: Player, target: Player): string
	local data = DataService.get(target)
	if not data then
		return "No data."
	end
	if actor == target then
		return "Pick another player (you can't invite yourself)."
	end
	bud(data).referredBy = nil
	setInviter(target, actor.UserId)
	return target.Name .. " now counts as invited by " .. actor.Name .. "."
end

function BuddyService.fakeFriend(actor: Player, target: Player): string
	if actor == target then
		return "Pick another player."
	end
	fakeFriends[pairKey(actor, target)] = true
	return actor.Name .. " and " .. target.Name .. " count as friends in this server."
end

function BuddyService.reset(target: Player): string
	local data = DataService.get(target)
	if data then
		data.buddy = nil
		if data.cosmetics and data.cosmetics.owned then
			data.cosmetics.owned.buddy_cap = nil
			data.cosmetics.owned.buddy_trail = nil
			data.cosmetics.owned.buddy_gold = nil
		end
	end
	together[target] = nil
	friendSecs[target] = nil
	prompts[target] = nil
	return "Buddy data reset for " .. target.Name .. "."
end

function BuddyService.start()
	Players.PlayerAdded:Connect(function(p)
		task.spawn(onJoin, p)
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		prompts[p], together[p], friendSecs[p] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(CB.Tick)
			if enabled() then
				local ok, err = pcall(tick, CB.Tick)
				if not ok then
					warn("[Buddy] " .. tostring(err))
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CB.Split.Check)
			if enabled() then
				local ok, err = pcall(splitCheck)
				if not ok then
					warn("[Buddy] split: " .. tostring(err))
				end
			else
				for _, p in ipairs(Players:GetPlayers()) do
					if p:GetAttribute("SplitWith") ~= nil then
						p:SetAttribute("SplitWith", nil)
					end
				end
			end
		end
	end)
end

return BuddyService
