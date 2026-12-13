-- DataService: loads and saves every player's progress (with a session lock,
-- so the same account in two servers can't duplicate or lose progress).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store = nil
local okStore = pcall(function()
	store = DataStoreService:GetDataStore(Config.DataStoreName)
end)

local profiles = {} -- [player] = data
local noSave = {} -- [player] = true if saving isn't available (Studio without API access)
local pending = 0 -- vacation checks: saves currently being written (BindToClose waits for 0)

local function defaultData()
	return {
		version = 1,
		path = nil, -- "Lose" or "Gain"
		cells = Config.LoseStartCells,
		coins = 0,
		badges = {},
		gatesPassed = {},
		job = nil,
		embarrass = 0,
		stress = 0,
		position = nil,
		settings = { music = 0.5, sfx = 0.8, reduceFlashing = false, largeText = false, extraTime = false, fxIntensity = 1, hardLife = false, classicHud = false, guide = true, lowGraphics = false, speedrunTimer = false, horror = "spooky", lifePause = false, alwaysDay = false, fewerToasts = true },
		manualRank = 0,
		perks = {},
		comeback = false,
		runStart = os.time(),
		bestRunSeconds = nil,
		viralCount = 0,
		clickbaitClicks = 0,
		warnings = {},
		stats = { textsSkipped = 0, textsRead = 0, clickbaitClicked = 0, commentsPosted = 0, gatesFailed = 0 },
		embarrassingMoments = {},
		inventions = {}, -- secret inventions owned
		ideaMeter = 0, -- fills by doing job tasks; full = Eureka cutscene
		eurekaChoices = nil,
		focusCharges = 0,
		bitsTaken = 0, -- 1.9.3: brain bits grabbed (the first goal)
		machines = {}, -- 1.9.3: machines you invented (Config.Machines); old saves get it from reconcile
		bonusHints = 0,
		jobTasksDone = 0,
		bank = { savings = 0, lastTick = 0 }, -- 1.7: Brain Bank savings (checking = coins)
		convSeen = {}, -- 1.5: conversation scenes you've finished (older saves get this automatically)
	}
end

local function reconcile(data, template)
	for k, v in pairs(template) do
		if data[k] == nil then
			if typeof(v) == "table" then
				local copy = {}
				for k2, v2 in pairs(v) do
					copy[k2] = v2
				end
				data[k] = copy
			else
				data[k] = v
			end
		elseif typeof(v) == "table" and typeof(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
	return data
end

local function key(userId: number): string
	return "p_" .. tostring(userId)
end

function DataService.load(player: Player)
	if not okStore or not store then
		noSave[player] = true
		profiles[player] = defaultData()
		return profiles[player], false
	end

	local loaded = nil
	local attempts = 0
	-- vacation checks: another server's lock is only taken over once it's old enough (it saves every
	-- AutosaveSeconds, so a lock older than SaveLockStaleSeconds belongs to a crashed / stuck server).
	-- Before, it was taken after ~15 s even when fresh, which could lose up to a minute of progress.
	local stale = Config.SaveLockStaleSeconds or 70
	local maxAttempts = math.max(6, math.ceil(stale / 3) + 3)
	while attempts < maxAttempts and player.Parent do
		attempts += 1
		local locked = false
		local candidate = nil -- 1.9.3 audit: only THIS try's copy counts (a copy from a failed try could be stale)
		local ok, err = pcall(function()
			store:UpdateAsync(key(player.UserId), function(old)
				old = old or defaultData()
				local lock = old.lock
				local force = attempts >= maxAttempts
				if lock and lock.job ~= game.JobId and os.time() - (lock.time or 0) < stale and not force then
					locked = true
					candidate = nil
					return nil -- cancel, another server still has it
				end
				locked = false
				old.lock = { job = game.JobId, time = os.time() }
				candidate = old
				return old
			end)
		end)
		if ok and candidate and not locked then
			loaded = candidate
			break
		end
		if not ok then
			warn("[DataService] Load failed: " .. tostring(err))
			if RunService:IsStudio() then
				break
			end
		end
		if locked then
			task.wait(3)
		else
			task.wait(1)
		end
	end

	if not loaded then
		-- 1.9.3 audit: don't let someone play an hour on a fresh save that will never be saved
		if not RunService:IsStudio() and player.Parent then
			player:Kick("We couldn't load your save right now. Your progress is safe: please rejoin in a minute.")
		end
		noSave[player] = true
		loaded = defaultData()
		profiles[player] = loaded
		return loaded, false
	end

	reconcile(loaded, defaultData())
	-- 1.7.2: repair money broken by an old exploit (NaN or infinity can't be spent or saved sanely)
	local function finite(v)
		return typeof(v) == "number" and v == v and math.abs(v) < 1e15
	end
	if not finite(loaded.cells) then -- vacation checks: an old broken (NaN) brain-cell count is repaired too
		loaded.cells = loaded.path == "Gain" and Config.GainStartCells or Config.LoseStartCells
	end
	if not finite(loaded.coins) then
		loaded.coins = 0
	end
	if typeof(loaded.bank) == "table" then
		if not finite(loaded.bank.savings) then
			loaded.bank.savings = 0
		end
		if not finite(loaded.bank.minSince) then
			loaded.bank.minSince = loaded.bank.savings
		end
	end
	profiles[player] = loaded
	return loaded, true
end

function DataService.get(player: Player)
	return profiles[player]
end

function DataService.canSave(player: Player): boolean
	return not noSave[player]
end

local function snapshotPosition(player: Player, data)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Health > 0 then
		local p = root.Position
		data.position = { x = p.X, y = p.Y, z = p.Z }
	end
end

function DataService.save(player: Player, release: boolean?)
	local data = profiles[player]
	if not data or noSave[player] or not store then
		return
	end
	snapshotPosition(player, data)
	pending += 1 -- vacation checks: BindToClose waits until every save in flight has finished
	local takenOver = false
	-- 1.9.3 audit: the leave / shutdown save retries (a single throttle lost up to a minute of progress)
	local tries = release and 3 or 1
	for attempt = 1, tries do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player.UserId), function(old)
				-- vacation checks: a late autosave after a reset / wipe / leave must never write old data back
				if noSave[player] or (not release and profiles[player] ~= data) then
					return nil
				end
				if old and old.lock and old.lock.job ~= game.JobId then
					-- another server took over; don't overwrite their newer data
					takenOver = true
					return nil
				end
				data.lock = (not release) and { job = game.JobId, time = os.time() } or nil
				return data
			end)
		end)
		if ok then
			break
		end
		warn("[DataService] Save failed (try " .. attempt .. "): " .. tostring(err))
		if attempt < tries then
			task.wait(attempt * 2)
		end
	end
	pending -= 1
	-- vacation checks: this server's copy is no longer the real one (the player is playing in another
	-- server). Stop saving it and tell the player, instead of letting them play on a session that never saves.
	if takenOver and not release and profiles[player] == data and player.Parent then
		noSave[player] = true
		player:Kick("You joined the game from another server. Your progress is saved there: please rejoin.")
	end
end

function DataService.release(player: Player)
	DataService.save(player, true)
	profiles[player] = nil
	noSave[player] = nil
end

-- 1.8.9 fix: forget an online player WITHOUT saving (used before a wipe or a reset kick).
-- The kick used to trigger the leave-save, which wrote the old data back after the wipe.
function DataService.forget(player: Player)
	noSave[player] = true
	profiles[player] = nil
end

-- 1.8.9: a player's own "Reset my progress" (Settings). Keeps a backup copy for Config.Reset.BackupDays
-- (key .. "_backup", in case they regret it), allows one reset per Config.Reset.CooldownHours,
-- then deletes the save. The caller kicks the player with a friendly "rejoin to start fresh".
function DataService.resetProgress(player: Player): (boolean, string?)
	local data = profiles[player]
	if not data or not store then
		return false, "save"
	end
	local now = os.time()
	if data.lastReset and now - data.lastReset < Config.Reset.CooldownHours * 3600 then
		return false, "cooldown"
	end
	local ok = pcall(function()
		local copy = table.clone(data)
		copy.lock = nil
		copy.backupTime = now
		store:SetAsync(key(player.UserId) .. "_backup", copy)
	end)
	if not ok then
		return false, "save"
	end
	-- batch 2 #8: write the fresh save FIRST (with autosave paused so it can't write the old data
	-- over it), and only forget the profile once that worked. If it fails, the player keeps playing
	-- normally with their old save.
	noSave[player] = true
	local removed = pcall(function()
		-- keep only the reset time, so the cooldown still works after the reset
		local fresh = defaultData()
		fresh.lastReset = now
		store:SetAsync(key(player.UserId), fresh)
	end)
	if not removed then
		noSave[player] = nil
		return false, "save"
	end
	DataService.forget(player)
	return true, nil
end

-- Admin: delete a player's data (Roblox data-deletion requests)
function DataService.wipe(userId: number): boolean
	if not store then
		return false
	end
	local ok = pcall(function()
		store:RemoveAsync(key(userId))
	end)
	-- batch 2 #7: also delete the "Reset my progress" backup copy, or a deletion request leaves data behind
	local okBackup = pcall(function()
		store:RemoveAsync(key(userId) .. "_backup")
	end)
	return ok and okBackup
end

-- Admin: read another player's manual rank while they're offline is not needed in 1.0.

function DataService.start()
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for _, p in ipairs(Players:GetPlayers()) do
				task.spawn(DataService.save, p)
			end
		end
	end)
	game:BindToClose(function()
		local threads = 0
		for _, p in ipairs(Players:GetPlayers()) do
			threads += 1
			task.spawn(function()
				DataService.save(p, true)
				threads -= 1
			end)
		end
		local t = os.clock()
		while (threads > 0 or pending > 0) and os.clock() - t < 25 do -- vacation checks: also wait for leave-saves already running
			task.wait(0.2)
		end
	end)
end

return DataService
