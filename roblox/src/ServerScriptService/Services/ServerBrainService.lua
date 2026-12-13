-- ServerBrainService.lua (vacation feature #5, Dec 13 — written without Studio, NOT play-tested yet)
-- One shared "Server Brain" meter per server (Config.Features.ServerBrain, default OFF; numbers in Config.ServerBrain).
--   * Pushes come ONLY from the server: BrainService.gain/lose (Gain path = smart, Lose path = silly) and successful
--     animal powers (AnimalService). Animals always count on the silly side. No remote can push.
--   * Every Tick: M = clamp(M·(1−Drift) + K·(S − D), −100, 100), S/D = team sums ÷ teamSize^Damp, each player capped
--     at CapPerTick, AFK / dead / no-path players don't count. Underdog pushes past ±UnderdogFrom count ×UnderdogMult.
--   * At ±100 (and enough players / contributors) a 10 s countdown, then a 2.5-minute town event:
--       Genius Hour (smart end): idea orbs land around town. Storm (silly end): rubber ducks land around town.
--     EVERY path and animals can grab both kinds (Gain: small gain, Lose: small lose, animals: coins only).
--     The winning side's own path gets ×WinnerBoost during its event. Then a 15-minute cooldown.
--   * Weekly global score: MemoryStore (sharded sums), last week's winner in a DataStore, MessagingService news.
--     Public servers only; Studio uses STUDIO_ keys. Every call in pcall.
-- Workspace attributes for the client: SB_On, SB_Meter, SB_Event, SB_EndsAt, SB_CoolUntil, SB_Count, SB_Hold, SB_Week.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Brain = require(ReplicatedStorage.Shared.Brain)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)
local WorldService = require(script.Parent.WorldService)

local ServerBrainService = {}
local CB = Config.ServerBrain
local TB = Content.ServerBrain

local meter = 0
local tickPts = {} -- [player] = { side, pts } this tick
local contrib = { smart = {}, dumb = {} } -- [userId] = os.clock() of the last push
local recent = {} -- { name, side, at } for the tap card
local event = nil -- { kind = "genius"|"storm", endsAt }
local coolUntil = 0
local counting = false
local weekSums = { smart = 0, dumb = 0 } -- this server's unflushed weekly points

local function on(): boolean
	return Config.Features.ServerBrain == true
end

local function isAnimal(data): boolean
	local key = Brain.stage(data.cells or 0, BrainService.secretAnimals).key
	return key ~= "human" and key ~= "barelyhuman"
end

local function active(p: Player): boolean
	if not p.Parent or p:GetAttribute("AFK") then
		return false
	end
	local d = DataService.get(p)
	return d ~= nil and d.path ~= nil and not d.dead
end

local function sideOf(data): string
	if isAnimal(data) or data.path == "Lose" then
		return "dumb"
	end
	return "smart"
end

local function publish()
	workspace:SetAttribute("SB_On", on())
	workspace:SetAttribute("SB_Meter", math.floor(meter + 0.5))
	workspace:SetAttribute("SB_Event", event and event.kind or nil)
	workspace:SetAttribute("SB_EndsAt", event and event.endsAt or nil) -- os.time()
	workspace:SetAttribute("SB_CoolUntil", coolUntil > os.time() and coolUntil or nil)
end

-- called by BrainService (gain/lose) and AnimalService (powers). side is a hint; the player's state decides.
function ServerBrainService.push(player: Player, _side: string?, reason: string?)
	if not on() or (reason and CB.NotCounted[reason]) or not active(player) then
		return
	end
	if event or coolUntil > os.time() then
		return -- the meter rests during an event and while recharging
	end
	local data = DataService.get(player)
	local side = sideOf(data)
	local t = tickPts[player]
	if not t then
		t = { side = side, pts = 0 }
		tickPts[player] = t
	end
	t.side = side
	if t.pts < CB.CapPerTick then
		t.pts += 1
		contrib[side][player.UserId] = os.clock()
		table.insert(recent, 1, { name = player.DisplayName, side = side, at = os.clock() })
		while #recent > 8 do
			table.remove(recent)
		end
		if not data.sbTipSeen then
			data.sbTipSeen = true
			BrainService.toast(player, TB.Tip, "NotificationPing")
		end
		local w = data.sbWeek
		local wk = math.floor(os.time() / 604800)
		if typeof(w) ~= "table" or w.week ~= wk then
			w = { week = wk, pushes = 0 }
			data.sbWeek = w
		end
		w.pushes = (tonumber(w.pushes) or 0) + 1
	end
end

local function contributors(side: string): number
	local n, now = 0, os.clock()
	for id, at in pairs(contrib[side]) do
		if now - at <= CB.ContribWindow then
			n += 1
		else
			contrib[side][id] = nil
		end
	end
	return n
end

---------------------------------------------------------------------
-- event pickups (server parts, like meteors)
---------------------------------------------------------------------
local pickFolder = Instance.new("Folder")
pickFolder.Name = "ServerBrainPickups"
pickFolder.Parent = workspace
local lastPick = {} -- [player] = os.clock()

local function grab(player: Player, part: BasePart, kind: string)
	if part:GetAttribute("Taken") then
		return
	end
	local data = DataService.get(player)
	if not data or not data.path or data.dead then
		return
	end
	local now = os.clock()
	if lastPick[player] and now - lastPick[player] < CB.Pickup.PlayerCooldown then
		return
	end
	lastPick[player] = now
	part:SetAttribute("Taken", true)
	part:Destroy()
	local P = CB.Pickup
	if isAnimal(data) then
		data.coins = (data.coins or 0) + P.AnimalCoins -- animals: coins, never cells
		BrainService.toast(player, string.format(TB.AnimalSniff, P.AnimalCoins), "CartoonBoing")
	elseif data.path == "Gain" then
		data.coins = (data.coins or 0) + P.Coins
		BrainService.gain(player, P.GainPoints, "sbpickup")
		BrainService.toast(player, string.format(kind == "orb" and TB.OrbGain or TB.DuckTidy, P.Coins), "BrainCellGained")
	else
		data.coins = (data.coins or 0) + P.Coins
		BrainService.lose(player, P.LosePoints, "sbpickup")
		BrainService.toast(player, string.format(kind == "orb" and TB.OrbPop or TB.DuckGrab, P.Coins), "CartoonBoing")
	end
	BrainService.push(player)
end

local function spawnPickup(kind: string)
	local places = WorldService.placeList()
	if #places == 0 then
		return
	end
	local pl = places[math.random(1, #places)]
	local pos = Vector3.new(pl.x + math.random(-25, 25), 2.2, pl.z + math.random(-25, 25))
	local p = Instance.new("Part")
	p.Name = kind == "orb" and "IdeaOrb" or "RubberDuck"
	p.Anchored, p.CanCollide = true, false
	if kind == "orb" then
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2.4, 2.4, 2.4)
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(120, 210, 255)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = p.Color, 10, 1.5
		l.Parent = p
	else
		p.Size = Vector3.new(2.2, 1.8, 2.6)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(255, 220, 40)
		local beak = Instance.new("Part")
		beak.Name = "Beak"
		beak.Anchored, beak.CanCollide, beak.CanTouch = true, false, false
		beak.Size = Vector3.new(0.8, 0.4, 0.6)
		beak.Color = Color3.fromRGB(255, 140, 30)
		beak.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, -1.5))
		beak.Parent = p
	end
	p.CFrame = CFrame.new(pos)
	p:AddTag("Styled")
	p:SetAttribute("Role", "prop")
	p.Parent = pickFolder
	p.Touched:Connect(function(hit)
		local m = hit.Parent
		local player = m and (Players:GetPlayerFromCharacter(m) or Players:GetPlayerFromCharacter(m.Parent))
		if player then
			grab(player, p, kind)
		end
	end)
	-- tiny animals can miss Touched on a non-colliding part: also check distance
	task.spawn(function()
		local t0 = os.clock()
		while p.Parent and os.clock() - t0 < CB.Pickup.Life do
			for _, pl2 in ipairs(Players:GetPlayers()) do
				local r = pl2.Character and pl2.Character:FindFirstChild("HumanoidRootPart")
				if r and (r.Position - p.Position).Magnitude < 4 then
					grab(pl2, p, kind)
					break
				end
			end
			task.wait(0.3)
		end
		if p.Parent then
			p:Destroy()
		end
	end)
end

---------------------------------------------------------------------
-- events
---------------------------------------------------------------------
local function meteorShowerOn(): boolean
	local ok, Cos = pcall(require, script.Parent.CosmeticService)
	if ok and Cos and Cos.showerState then
		local ok2, showerOn = pcall(Cos.showerState)
		return ok2 and showerOn == true
	end
	return false
end

local weeklyBonus -- forward (weekly section)

local function endEvent()
	if not event then
		return
	end
	event = nil
	BrainService.eventBoost.Gain, BrainService.eventBoost.Lose = 1, 1
	pickFolder:ClearAllChildren()
	meter = 0
	coolUntil = os.time() + CB.Cooldown
	publish()
end

local function startEvent(kind: string)
	if event then
		return
	end
	counting = false
	workspace:SetAttribute("SB_Count", nil)
	event = { kind = kind, endsAt = os.time() + CB.EventSeconds }
	if kind == "genius" then
		BrainService.eventBoost.Gain, BrainService.eventBoost.Lose = CB.WinnerBoost, 1
	else
		BrainService.eventBoost.Gain, BrainService.eventBoost.Lose = 1, CB.WinnerBoost
	end
	publish()
	if weeklyBonus then
		weeklyBonus(kind)
	end
	local myEvent = event
	task.spawn(function()
		while event == myEvent and os.time() < myEvent.endsAt do
			if #pickFolder:GetChildren() < CB.Pickup.Max then
				spawnPickup(kind == "genius" and "orb" or "duck")
			end
			task.wait(CB.Pickup.Every)
		end
		if event == myEvent then
			endEvent()
		end
	end)
end

-- the countdown (waits for the meteor shower to end; the banner says why)
local function countdown(kind: string)
	if counting or event then
		return
	end
	counting = true
	task.spawn(function()
		while meteorShowerOn() and counting do
			workspace:SetAttribute("SB_Count", kind .. ":wait")
			task.wait(2)
		end
		for i = CB.Countdown, 1, -1 do
			if not counting then
				workspace:SetAttribute("SB_Count", nil)
				return
			end
			workspace:SetAttribute("SB_Count", kind .. ":" .. i)
			task.wait(1)
		end
		if counting then
			startEvent(kind)
		end
	end)
end

local function tick()
	if not on() then
		meter = 0
		table.clear(tickPts)
		publish()
		return
	end
	if event then
		table.clear(tickPts)
		if os.time() >= event.endsAt then
			endEvent()
		end
		publish()
		return
	end
	if coolUntil > os.time() then
		table.clear(tickPts)
		publish()
		return
	end
	local S, D, nS, nD, nActive = 0, 0, 0, 0, 0
	for _, p in ipairs(Players:GetPlayers()) do
		if active(p) then
			nActive += 1
			local data = DataService.get(p)
			if sideOf(data) == "smart" then
				nS += 1
			else
				nD += 1
			end
		end
	end
	for p, t in pairs(tickPts) do
		if p.Parent then
			if t.side == "smart" then
				S += t.pts
			else
				D += t.pts
			end
		end
	end
	table.clear(tickPts)
	weekSums.smart += S
	weekSums.dumb += D
	S = S / math.max(1, nS) ^ CB.Damp
	D = D / math.max(1, nD) ^ CB.Damp
	if meter > CB.UnderdogFrom then
		D *= CB.UnderdogMult
	elseif meter < -CB.UnderdogFrom then
		S *= CB.UnderdogMult
	end
	meter = math.clamp(meter * (1 - CB.Drift) + CB.K * (S - D), -100, 100)
	workspace:SetAttribute("SB_Hold", nil)
	if math.abs(meter) >= 100 then
		local side = meter > 0 and "smart" or "dumb"
		if nActive >= CB.MinPlayers and contributors(side) >= CB.MinContributors then
			countdown(side == "smart" and "genius" or "storm")
		else
			meter = (meter > 0 and 1 or -1) * CB.HoldAt -- rules not met: stop at ±95
			workspace:SetAttribute("SB_Hold", true)
		end
	end
	publish()
end

-- the tap card: who pushed in the last minute (display names only)
Net.on("sb_card", function()
	local names, seen = {}, {}
	for _, r in ipairs(recent) do
		if os.clock() - r.at <= 60 and not seen[r.name] then
			seen[r.name] = true
			table.insert(names, (r.side == "smart" and "🧠 " or "🌀 ") .. r.name)
		end
	end
	return {
		ok = on(),
		meter = math.floor(meter + 0.5),
		names = names,
		smartPct = workspace:GetAttribute("SB_WeekSmart"),
		lastWinner = workspace:GetAttribute("SB_LastWinner"),
	}
end)

---------------------------------------------------------------------
-- weekly global score (MemoryStore + DataStore + MessagingService), public servers only
---------------------------------------------------------------------
local W = CB.Weekly
local function weekKey(offset: number?): string
	local wk = math.floor(os.time() / 604800) + (offset or 0)
	return (RunService:IsStudio() and "STUDIO_" or "") .. "W" .. tostring(wk)
end
local function shard(): number
	local h = 0
	for i = 1, #game.JobId do
		h = (h * 31 + string.byte(game.JobId, i)) % 1000003
	end
	return h % W.Shards
end
local function countsGlobally(): boolean
	return game.PrivateServerId == "" or RunService:IsStudio()
end

local function hashMap()
	local ok, map = pcall(function()
		return game:GetService("MemoryStoreService"):GetHashMap(W.Map)
	end)
	return ok and map or nil
end

local function flush()
	if not countsGlobally() or (weekSums.smart == 0 and weekSums.dumb == 0) then
		return
	end
	local map = hashMap()
	if not map then
		return
	end
	local s, d = weekSums.smart, weekSums.dumb
	weekSums.smart, weekSums.dumb = 0, 0
	local base = weekKey() .. ":"
	for side, amount in pairs({ s = s, d = d }) do
		if amount > 0 then
			local ok = pcall(function()
				map:UpdateAsync(base .. side .. ":" .. shard(), function(old)
					return (tonumber(old) or 0) + amount
				end, W.Expire)
			end)
			if not ok then -- try again next time
				if side == "s" then
					weekSums.smart += amount
				else
					weekSums.dumb += amount
				end
			end
		end
	end
end

local function readWeek(key: string): (number, number)
	local map = hashMap()
	if not map then
		return 0, 0
	end
	local s, d = 0, 0
	for i = 0, W.Shards - 1 do
		local ok1, v1 = pcall(function()
			return map:GetAsync(key .. ":s:" .. i)
		end)
		local ok2, v2 = pcall(function()
			return map:GetAsync(key .. ":d:" .. i)
		end)
		s += (ok1 and tonumber(v1)) or 0
		d += (ok2 and tonumber(v2)) or 0
	end
	return s, d
end

local archiveChecked = nil
local function readAll()
	local s, d = readWeek(weekKey())
	local total = s + d
	workspace:SetAttribute("SB_WeekSmart", total > 0 and math.floor(s / total * 100 + 0.5) or nil)
	-- last week's winner: archived once in a DataStore (MemoryStore isn't durable)
	if archiveChecked ~= weekKey() then
		archiveChecked = weekKey()
		pcall(function()
			local store = game:GetService("DataStoreService"):GetDataStore(W.Archive)
			local lastKey = weekKey(-1)
			local res = store:GetAsync(lastKey)
			if typeof(res) ~= "table" then
				local ls, ld = readWeek(lastKey)
				if ls + ld > 0 then
					store:UpdateAsync(lastKey, function(old)
						return typeof(old) == "table" and old or { smart = ls, dumb = ld }
					end)
					res = { smart = ls, dumb = ld }
				end
			end
			if typeof(res) == "table" and (tonumber(res.smart) or 0) + (tonumber(res.dumb) or 0) > 0 then
				workspace:SetAttribute("SB_LastWinner", (tonumber(res.smart) or 0) >= (tonumber(res.dumb) or 0) and "smart" or "dumb")
			end
		end)
	end
end

local lastNews = 0
weeklyBonus = function(kind: string)
	if kind == "genius" then
		weekSums.smart += W.EventBonus
	else
		weekSums.dumb += W.EventBonus
	end
	if game.PrivateServerId == "" and not RunService:IsStudio() then
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(W.Topic, { side = kind, from = game.JobId })
		end)
	end
end

---------------------------------------------------------------------
-- the plaza board (a simple text board; only while the feature is on)
---------------------------------------------------------------------
local board = nil
local function buildBoard()
	if board then
		return
	end
	local p = Instance.new("Part")
	p.Name = "TeamBrainBoard"
	p.Anchored = true
	p.Size = Vector3.new(10, 5, 0.6)
	p.Color = Color3.fromRGB(40, 45, 65)
	p.CFrame = CFrame.lookAt(CB.BoardPos, CB.BoardPos + CB.BoardFacing)
	p:AddTag("Styled")
	local sg = Instance.new("SurfaceGui")
	sg.Name = "BoardGui"
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.TextWrapped = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = TB.BoardTitle .. "\n" .. TB.NoData
	t.Parent = sg
	p.Parent = workspace
	board = p
end
local function paintBoard()
	if not board then
		return
	end
	local pct = workspace:GetAttribute("SB_WeekSmart")
	local last = workspace:GetAttribute("SB_LastWinner")
	local lines = { TB.BoardTitle, pct and string.format(TB.BoardLine, pct, 100 - pct) or TB.NoData }
	if last then
		table.insert(lines, string.format(TB.LastWeek, last == "smart" and TB.TeamSmart or TB.TeamSilly))
	end
	board.BoardGui.Text.Text = table.concat(lines, "\n")
end

---------------------------------------------------------------------
-- admin (AdminService H.sb*)
---------------------------------------------------------------------
function ServerBrainService.setMeter(v: number): string
	meter = math.clamp(v, -100, 100)
	coolUntil = 0
	publish()
	return "Server Brain meter = " .. meter
end
function ServerBrainService.forceEvent(kind: string): string
	coolUntil = 0
	counting = false
	endEvent()
	coolUntil = 0
	startEvent(kind)
	return (kind == "genius" and TB.GeniusName or TB.StormName) .. " started (needs the ServerBrain feature ON to count pushes)."
end
function ServerBrainService.endNow(): string
	counting = false
	workspace:SetAttribute("SB_Count", nil)
	endEvent()
	coolUntil = 0
	meter = 0
	publish()
	return "Server Brain: event ended, no cooldown."
end

function ServerBrainService.start()
	BrainService.onPush = ServerBrainService.push
	Players.PlayerRemoving:Connect(function(p)
		tickPts[p], lastPick[p] = nil, nil
	end)
	-- news from other towns
	pcall(function()
		game:GetService("MessagingService"):SubscribeAsync(W.Topic, function(msg)
			local d = msg and msg.Data
			if not on() or typeof(d) ~= "table" or d.from == game.JobId or os.clock() - lastNews < W.NewsGap then
				return
			end
			lastNews = os.clock()
			Net.broadcast("toast", { text = string.format(TB.News, d.side == "genius" and TB.GeniusName or TB.StormName) })
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(CB.Tick)
			local ok, err = pcall(tick)
			if not ok then
				warn("[ServerBrain] " .. tostring(err))
			end
			if on() then
				buildBoard()
			elseif board then
				board:Destroy()
				board = nil
				pickFolder:ClearAllChildren()
				if event then
					endEvent()
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(W.FlushEvery)
			if on() then
				pcall(flush)
				pcall(readAll)
				pcall(paintBoard)
			end
		end
	end)
	publish()
end

return ServerBrainService
