-- BrainStormService.lua (vacation feature #4, Dec 13 — written without Studio, NOT play-tested yet)
-- The weekly Brain Storm (Config.Features.BrainStorm, default OFF; Config.BrainStorm has the numbers).
-- Every Saturday 18:00 UTC (Config.BrainStorm.Starts), every server runs the same 15-minute storm:
--   * a giant brain lands in the plaza (prompt: enter the Brain Attic, a small room far off the map)
--   * meteors come twice as fast (CosmeticService asks BrainStormService.boost())
--   * 3 tasks per kind of player; any 2 = that week's free cosmetic prize + 1 ⛈ stamp + a few coins
--       Gain:   3 meteors · visit the Attic · fix the Thinking Machine (the existing "circuit" minigame)
--       Lose:   3 meteors · visit the Attic · bounce on the jelly brain 5×
--       Animal: 3 meteors · visit the Attic · sniff 3 storm snacks in the Attic
--   * the Storm Shelf (prompt on the Storm Board): 1 stamp = any OLD prize, so a missed week is never lost.
-- The server alone decides when the storm is on. Nothing costs Robux or coins; nothing changes brain cells.
-- Save field (nil-safe, made on demand): data.storm = { week, m, attic, t, got = { "week" = true }, stamps }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local Brain = require(ReplicatedStorage.Shared.Brain)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)
local MinigameService = require(script.Parent.MinigameService)

local BrainStormService = {}
local CS = Config.BrainStorm
local TS = Content.BrainStorm
local WEEK = 7 * 86400

local forcedUntil = 0 -- admin stormnow (this server only)
local stoppedUntil = 0 -- admin stormstop: the scheduled storm stays off until this os.time()

local function featureOn(): boolean
	return Config.Features.BrainStorm == true
end

-- seconds since Sunday 00:00 UTC
local function weekSeconds(now: number): number
	local t = os.date("!*t", now)
	return (t.wday - 1) * 86400 + t.hour * 3600 + t.min * 60 + t.sec
end

-- the storm "week id" of a storm that starts at startTime (the prize rotates on it)
local function weekId(startTime: number): number
	return math.floor(startTime / WEEK)
end

local function prizeFor(id: number): string
	return CS.Prizes[(id % #CS.Prizes) + 1]
end

-- on?, seconds left (if on), next start (absolute os.time), week id of the current/next storm
function BrainStormService.state(): (boolean, number, number, number)
	local now = os.time()
	if forcedUntil > now then
		return true, forcedUntil - now, now, weekId(now)
	end
	local since = weekSeconds(now)
	local bestNext = math.huge
	for _, s in ipairs(CS.Starts) do
		local start = (s.wday - 1) * 86400 + s.hour * 3600 + (s.min or 0) * 60
		local delta = since - start
		if delta < 0 then
			delta += WEEK -- (it started last week)
		end
		if delta < CS.Minutes * 60 then
			local startAbs = now - delta
			if now >= stoppedUntil then
				return true, CS.Minutes * 60 - delta, startAbs, weekId(startAbs)
			end
		end
		local untilNext = start - since
		if untilNext <= 0 then
			untilNext += WEEK
		end
		bestNext = math.min(bestNext, untilNext)
	end
	local nextAbs = now + (bestNext == math.huge and WEEK or bestNext)
	return false, 0, nextAbs, weekId(nextAbs)
end

local function isOn(): boolean
	if not featureOn() then
		return false
	end
	local on = BrainStormService.state()
	return on
end

-- CosmeticService asks this for the meteor rate (on, everyFactor, maxFactor)
function BrainStormService.boost(): (boolean, number, number)
	if isOn() then
		return true, CS.MeteorEveryFactor, CS.MeteorMaxFactor
	end
	return false, 1, 1
end

---------------------------------------------------------------------
-- saves and tasks
---------------------------------------------------------------------
local function storm(data, id: number)
	local s = data.storm
	if typeof(s) ~= "table" then
		s = {}
		data.storm = s
	end
	if typeof(s.got) ~= "table" then
		s.got = {}
	end
	s.stamps = tonumber(s.stamps) or 0
	if s.week ~= id then
		s.week = id
		s.m, s.attic, s.t = 0, false, 0
	end
	s.m = tonumber(s.m) or 0
	s.t = tonumber(s.t) or 0
	return s
end

local function kindOf(data): string
	local key = Brain.stage(data.cells or 0, BrainService.secretAnimals).key
	if key ~= "human" and key ~= "barelyhuman" then
		return "Animal"
	end
	return data.path == "Lose" and "Lose" or "Gain"
end

local function tGoal(kind: string): number
	return (kind == "Gain" and 1) or (kind == "Lose" and CS.JellyGoal) or CS.SnackGoal
end

local function view(player)
	local data = DataService.get(player)
	if not data or not data.path then
		return nil
	end
	local _, _, _, id = BrainStormService.state()
	local s = storm(data, id)
	local kind = kindOf(data)
	return {
		kind = kind,
		done = { s.m >= CS.MeteorGoal, s.attic == true, s.t >= tGoal(kind) },
		counts = { math.min(s.m, CS.MeteorGoal), s.attic and 1 or 0, math.min(s.t, tGoal(kind)) },
		goals = { CS.MeteorGoal, 1, tGoal(kind) },
		won = s.got[tostring(id)] == true,
		stamps = s.stamps,
	}
end

local function sendTasks(player)
	local v = view(player)
	if v then
		Net.send(player, "stormTasks", v)
	end
end

local function checkWin(player)
	local data = DataService.get(player)
	if not data or not data.path or data.dead or player:GetAttribute("AFK") then
		return
	end
	local _, _, _, id = BrainStormService.state()
	local s = storm(data, id)
	local kind = kindOf(data)
	local n = (s.m >= CS.MeteorGoal and 1 or 0) + (s.attic and 1 or 0) + (s.t >= tGoal(kind) and 1 or 0)
	if n >= CS.TasksNeeded and not s.got[tostring(id)] then
		s.got[tostring(id)] = true
		s.stamps += CS.StampsPerStorm
		local key = prizeFor(id)
		data.cosmetics = data.cosmetics or {}
		data.cosmetics.owned = data.cosmetics.owned or {}
		data.cosmetics.owned[key] = true
		data.coins = (data.coins or 0) + CS.DoneCoins
		local nm = Content.Cosmetics.Names[key] or { "🎁", key }
		BrainService.toast(player, string.format(TS.Won, nm[1], nm[2], CS.DoneCoins), "LevelUp")
		BrainService.push(player)
	end
	sendTasks(player)
end

-- count one task step (only while the storm is on, never while AFK)
local function count(player, field: string)
	if not isOn() or player:GetAttribute("AFK") then
		return
	end
	local data = DataService.get(player)
	if not data or not data.path or data.dead then
		return
	end
	local _, _, _, id = BrainStormService.state()
	local s = storm(data, id)
	if field == "attic" then
		s.attic = true
	else
		s[field] = (s[field] or 0) + 1
	end
	checkWin(player)
	return s
end

-- CosmeticService calls this after a meteor touch it accepted
function BrainStormService.onMeteor(player)
	count(player, "m")
end

MinigameService.handlers.storm = function(player, _round, _score, passed)
	if passed then
		local data = DataService.get(player)
		if data and kindOf(data) == "Gain" then
			count(player, "t")
		end
	end
	return {}
end

---------------------------------------------------------------------
-- the world: Storm Board, giant brain, jelly pad, Brain Attic
---------------------------------------------------------------------
local folder = Instance.new("Folder")
folder.Name = "BrainStorm"
folder.Parent = workspace
local brainModel = nil
local attic = nil -- { spawn = CFrame, built = true }
local jellyLast = {} -- [player] = os.clock()
local snackLast = {} -- [player] = { [snackIndex] = id of the storm already sniffed }

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p:AddTag("Styled") -- every look restyles it (CLAUDE.md art rule)
	return p
end

local function teleport(player, cf: CFrame)
	local char = player.Character
	if not char then
		return
	end
	pcall(function()
		require(ReplicatedStorage.Shared.Streaming).prepare(player, cf.Position)
	end)
	char:PivotTo(cf)
end

local function playerFrom(hit: BasePart): Player?
	local m = hit and hit.Parent
	return m and (Players:GetPlayerFromCharacter(m) or Players:GetPlayerFromCharacter(m.Parent))
end

local boardBuilt = false
local function buildBoard()
	if boardBuilt then
		return
	end
	boardBuilt = true
	local pos = CS.BoardPos
	local board = part({ Name = "StormBoard", Size = Vector3.new(10, 6, 0.6), Color = Color3.fromRGB(45, 50, 70), Material = Enum.Material.SmoothPlastic })
	board.CFrame = CFrame.lookAt(pos, pos + CS.BoardFacing)
	board.Parent = folder
	local post = part({ Name = "StormBoardPost", Size = Vector3.new(0.6, pos.Y - 3, 0.6), Color = Color3.fromRGB(70, 70, 80) })
	post.CFrame = CFrame.new(pos.X, (pos.Y - 3) / 2, pos.Z)
	post.Parent = folder
	local sg = Instance.new("SurfaceGui")
	sg.Name = "StormGui"
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 40
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.Parent = board
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 0.3)
	title.TextScaled = true
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = Color3.fromRGB(255, 230, 120)
	title.Text = TS.BoardTitle
	title.Parent = sg
	local info = Instance.new("TextLabel")
	info.Name = "Info" -- the client writes the next start in the player's own time here
	info.BackgroundTransparency = 1
	info.Position = UDim2.fromScale(0.04, 0.3)
	info.Size = UDim2.fromScale(0.92, 0.66)
	info.TextScaled = true
	info.TextWrapped = true
	info.Font = Enum.Font.GothamBold
	info.TextColor3 = Color3.new(1, 1, 1)
	info.Text = ""
	info.Parent = sg
	-- the Storm Shelf
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = TS.ShelfOpen
	prompt.ObjectText = TS.BoardTitle
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	prompt.Triggered:Connect(function(player)
		if featureOn() then
			Net.send(player, "stormShelf", BrainStormService.shelf(player))
		end
	end)
end

local function buildAttic()
	if attic then
		return attic
	end
	local c = CS.AtticCenter
	local m = Instance.new("Model")
	m.Name = "BrainAttic"
	local floor = part({ Name = "Floor", Size = Vector3.new(40, 1, 40), Color = Color3.fromRGB(250, 170, 200), Material = Enum.Material.SmoothPlastic })
	floor.CFrame = CFrame.new(c)
	floor.Parent = m
	for i, d in ipairs({ Vector3.new(20, 0, 0), Vector3.new(-20, 0, 0), Vector3.new(0, 0, 20), Vector3.new(0, 0, -20) }) do
		local wall = part({ Name = "Wall" .. i, Size = (d.X ~= 0) and Vector3.new(1, 16, 40) or Vector3.new(40, 16, 1), Color = Color3.fromRGB(235, 140, 180), Material = Enum.Material.SmoothPlastic })
		wall.CFrame = CFrame.new(c + d + Vector3.new(0, 8, 0))
		wall.Parent = m
	end
	local roof = part({ Name = "Roof", Size = Vector3.new(40, 1, 40), Color = Color3.fromRGB(220, 120, 170) })
	roof.CFrame = CFrame.new(c + Vector3.new(0, 16, 0))
	roof.Parent = m
	local lamp = part({ Name = "Lamp", Size = Vector3.new(2, 0.4, 2), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon, CanCollide = false })
	lamp.CFrame = CFrame.new(c + Vector3.new(0, 15.4, 0))
	lamp.Parent = m
	local light = Instance.new("PointLight")
	light.Range, light.Brightness = 40, 1.5
	light.Parent = lamp
	-- exit
	local door = part({ Name = "ExitDoor", Size = Vector3.new(5, 8, 1), Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, CanCollide = false })
	door.CFrame = CFrame.new(c + Vector3.new(0, 4.5, 19))
	door.Parent = m
	local exit = Instance.new("ProximityPrompt")
	exit.ActionText = TS.Exit
	exit.HoldDuration = 0
	exit.RequiresLineOfSight = false
	exit.Parent = door
	exit.Triggered:Connect(function(player)
		teleport(player, CFrame.new(CS.BrainPos + Vector3.new(0, 4, 12)))
	end)
	-- the Thinking Machine (Gain: the circuit minigame)
	local machine = part({ Name = "ThinkingMachine", Size = Vector3.new(5, 6, 3), Color = Color3.fromRGB(110, 120, 150), Material = Enum.Material.Metal })
	machine.CFrame = CFrame.new(c + Vector3.new(-12, 3.5, -14))
	machine.Parent = m
	local mp = Instance.new("ProximityPrompt")
	mp.ActionText = TS.Machine
	mp.HoldDuration = 0.3
	mp.RequiresLineOfSight = false
	mp.Parent = machine
	mp.Triggered:Connect(function(player)
		local data = DataService.get(player)
		if not isOn() or not data or kindOf(data) ~= "Gain" then
			return
		end
		local info = MinigameService.begin(player, CS.GainGame, "storm", 1, {})
		if info then
			Net.send(player, "stormMinigame", info)
		end
	end)
	-- 3 storm snacks for animals (touch; each counts once per storm per player)
	local snackSpots = { Vector3.new(14, 1.5, -12), Vector3.new(-15, 1.5, 10), Vector3.new(12, 1.5, 12) }
	for i, off in ipairs(snackSpots) do
		local s = part({ Name = "StormSnack" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = Color3.fromRGB(255, 220, 120), Material = Enum.Material.Neon, CanCollide = false })
		s.CFrame = CFrame.new(c + off)
		s.Parent = m
		local sp = Instance.new("Sparkles")
		sp.Parent = s
		s.Touched:Connect(function(hit)
			local player = playerFrom(hit)
			local data = player and DataService.get(player)
			if not player or not data or kindOf(data) ~= "Animal" or not isOn() then
				return
			end
			local _, _, _, id = BrainStormService.state()
			snackLast[player] = snackLast[player] or {}
			if snackLast[player][i] == id then
				return
			end
			snackLast[player][i] = id
			local st = count(player, "t")
			if st then
				BrainService.toast(player, string.format(TS.Snack, math.min(st.t, CS.SnackGoal), CS.SnackGoal), "CartoonBoing")
			end
		end)
	end
	m.Parent = folder
	attic = { spawn = CFrame.new(c + Vector3.new(0, 4, 14)) }
	return attic
end

local function buildBrain()
	if brainModel then
		return
	end
	local pos = CS.BrainPos
	local m = Instance.new("Model")
	m.Name = "StormBrain"
	local ball = part({ Name = "Brain", Shape = Enum.PartType.Ball, Size = Vector3.new(16, 16, 16), Color = Color3.fromRGB(255, 150, 190), Material = Enum.Material.SmoothPlastic, CanCollide = true })
	ball.CFrame = CFrame.new(pos + Vector3.new(0, 8, 0))
	ball.Parent = m
	local fold = part({ Name = "Fold", Size = Vector3.new(0.6, 15, 16.2), Color = Color3.fromRGB(230, 110, 160), CanCollide = false })
	fold.CFrame = CFrame.new(pos + Vector3.new(0, 8, 0))
	fold.Parent = m
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = TS.Enter
	prompt.ObjectText = TS.BoardTitle
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = ball
	prompt.Triggered:Connect(function(player)
		if not isOn() then
			BrainService.toast(player, TS.NotNow)
			return
		end
		local data = DataService.get(player)
		if not data or not data.path or data.dead then
			return
		end
		local a = buildAttic()
		teleport(player, a.spawn)
		BrainService.toast(player, TS.AtticHello, "NotificationPing")
		count(player, "attic") -- counts only after the server moved you in
	end)
	-- the jelly brain (Lose: bounce 5×) next to it
	local jelly = part({ Name = "JellyBrain", Size = Vector3.new(8, 1, 8), Color = Color3.fromRGB(255, 120, 200), Material = Enum.Material.Glass, Transparency = 0.2 })
	jelly.CFrame = CFrame.new(pos + Vector3.new(14, 0.5, 0))
	jelly.Parent = m
	jelly.Touched:Connect(function(hit)
		local player = playerFrom(hit)
		local data = player and DataService.get(player)
		if not player or not data or kindOf(data) ~= "Lose" or not isOn() then
			return
		end
		local now = os.clock()
		if jellyLast[player] and now - jellyLast[player] < CS.JellyCooldown then
			return
		end
		jellyLast[player] = now
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Jump = true
		end
		local st = count(player, "t")
		if st then
			BrainService.toast(player, string.format(TS.Jelly, math.min(st.t, CS.JellyGoal), CS.JellyGoal), "CartoonBoing")
		end
	end)
	-- float down onto the plaza
	ball.CFrame = ball.CFrame + Vector3.new(0, 80, 0)
	fold.CFrame = fold.CFrame + Vector3.new(0, 80, 0)
	m.Parent = folder
	brainModel = m
	task.spawn(function()
		for i = 1, 40 do
			if not ball.Parent then
				return
			end
			ball.CFrame = CFrame.new(pos + Vector3.new(0, 8 + 80 * (1 - i / 40), 0))
			fold.CFrame = ball.CFrame
			task.wait(0.05)
		end
	end)
end

local function removeBrain()
	if brainModel then
		brainModel:Destroy()
		brainModel = nil
	end
	-- anyone still in the Attic goes back to town
	if attic then
		for _, p in ipairs(Players:GetPlayers()) do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - CS.AtticCenter).Magnitude < 60 then
				teleport(p, CFrame.new(CS.BrainPos + Vector3.new(0, 4, 12)))
			end
		end
	end
end

---------------------------------------------------------------------
-- the Storm Shelf
---------------------------------------------------------------------
function BrainStormService.shelf(player)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	local _, _, _, id = BrainStormService.state()
	local s = storm(data, id)
	local owned = (data.cosmetics and data.cosmetics.owned) or {}
	local list = {}
	local current = prizeFor(id)
	for _, key in ipairs(CS.Prizes) do
		table.insert(list, { key = key, owned = owned[key] == true, thisWeek = key == current })
	end
	return { ok = true, stamps = s.stamps, list = list }
end

Net.on("storm_shelf_take", function(player, d)
	local data = DataService.get(player)
	local key = typeof(d.key) == "string" and d.key or nil
	if not data or not key or not table.find(CS.Prizes, key) or not featureOn() then
		return { ok = false }
	end
	local _, _, _, id = BrainStormService.state()
	local s = storm(data, id)
	if key == prizeFor(id) then
		return { ok = false, msg = TS.ThisWeek } -- this week's prize is earned in the storm
	end
	data.cosmetics = data.cosmetics or {}
	data.cosmetics.owned = data.cosmetics.owned or {}
	if data.cosmetics.owned[key] then
		return { ok = false, msg = TS.Owned }
	end
	if s.stamps < 1 then
		return { ok = false, msg = TS.NoStamps }
	end
	s.stamps -= 1
	data.cosmetics.owned[key] = true
	BrainService.push(player)
	return BrainStormService.shelf(player)
end)

Net.on("storm_state", function(player)
	local on, left, nextAbs, id = BrainStormService.state()
	on = on and featureOn()
	return { ok = true, enabled = featureOn(), on = on, left = left, nextStart = nextAbs, prize = prizeFor(id), tasks = view(player) }
end)

---------------------------------------------------------------------
-- admin (AdminService H.storm*)
---------------------------------------------------------------------
function BrainStormService.forceNow()
	stoppedUntil = 0
	forcedUntil = os.time() + CS.Minutes * 60
end
function BrainStormService.stop()
	forcedUntil = 0
	stoppedUntil = os.time() + CS.Minutes * 60 + 10
end
function BrainStormService.weekInfo(): string
	local on, left, nextAbs, id = BrainStormService.state()
	return string.format("Storm week %d, prize %s, %s", id, prizeFor(id), on and ("ON, " .. left .. " s left") or ("next start " .. os.date("!%a %H:%M UTC", nextAbs)))
end
function BrainStormService.resetPlayer(player): string
	local data = DataService.get(player)
	if data then
		data.storm = nil
	end
	snackLast[player] = nil
	return "Storm data reset for " .. player.Name .. "."
end

function BrainStormService.start()
	local Cos = require(script.Parent.CosmeticService)
	Cos.stormBoost = BrainStormService.boost
	Cos.onMeteor = BrainStormService.onMeteor
	Players.PlayerRemoving:Connect(function(p)
		jellyLast[p], snackLast[p] = nil, nil
	end)
	task.spawn(function()
		local wasOn = false
		while true do
			local on, left, nextAbs, id = BrainStormService.state()
			on = on and featureOn()
			-- the Storm Board only stands in town while the feature is on (OFF = the town looks exactly as before)
			if featureOn() and not boardBuilt then
				buildBoard()
			elseif not featureOn() and boardBuilt then
				boardBuilt = false
				for _, n in ipairs({ "StormBoard", "StormBoardPost" }) do
					local x = folder:FindFirstChild(n)
					if x then
						x:Destroy()
					end
				end
			end
			if on ~= wasOn then
				wasOn = on
				if on then
					buildBrain()
					Net.broadcast("toast", { text = TS.Start, sound = "NotificationPing" })
				else
					removeBrain()
					Net.broadcast("toast", { text = TS.Over })
				end
				Net.broadcast("stormState", { enabled = featureOn(), on = on, left = left, nextStart = nextAbs, prize = prizeFor(id) })
				if on then
					for _, p in ipairs(Players:GetPlayers()) do
						sendTasks(p)
					end
				end
			end
			task.wait(5)
		end
	end)
end

return BrainStormService
