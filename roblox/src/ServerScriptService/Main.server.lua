-- Main: starts every server system and handles players joining and leaving.
-- Lose a Brain Cell / Gain a Brain Cell, update 1.0

local Players = game:GetService("Players")

local Services = script.Parent:WaitForChild("Services")
local Net = require(Services.Net)
local DataService = require(Services.DataService)
local BrainService = require(Services.BrainService)
local WorldService = require(Services.WorldService)
local LoseService = require(Services.LoseService)
local GainService = require(Services.GainService)
local ShopService = require(Services.ShopService)
local AdminService = require(Services.AdminService)
local _FriendService = require(Services.FriendService) -- batch 2: only for the room NPCs (FriendModels folder)
local SocialService = require(Services.SocialService)
local ProjectService = require(Services.ProjectService)
local SpaceService = require(Services.SpaceService)
local CastleService = require(Services.CastleService)
local ConversationService = require(Services.ConversationService)
local SchoolService = require(Services.SchoolService)
local _AnimalService = require(Services.AnimalService) -- 1.6 animal powers (listens on its own)
local LifeService = require(Services.LifeService) -- 1.7: Hoppr rides, shifts and payslips, Brain Bank
local BoardService = require(Services.BoardService) -- 1.7.2: plaza leaderboards
local HorrorService = require(Services.HorrorService) -- 1.7.3: The Average Files (part 1)
local PhoneShopService = require(Services.PhoneShopService) -- 1.8: Phone Shop, case maker, scam stall
local FunService = require(Services.FunService) -- 1.8: Slime Shop, Trampoline Park, Fortune Teller
local QuickPlayService = require(Services.QuickPlayService) -- 1.8.5: ⚡ Quick Play quiz button (tester feedback)
local LifeStageService = require(Services.LifeStageService) -- 1.8: Life Pack life stages
WorldService.doorGuard = LifeStageService.doorBlocked
local _BrainTalksService = require(Services.BrainTalksService) -- 1.9: smart scroll (listens on its own)
local PetFriendService = require(Services.PetFriendService) -- 1.8: pets + friends meter
local _EventService = require(Services.EventService) -- 1.9: big life events (listens on its own)
local _GeniusService = require(Services.GeniusService) -- 1.9: Genius Crossroads (listens on its own)
local _HomeService = require(Services.HomeService) -- 1.9.1: your own home + visiting (listens on its own)
local _TownBoardService = require(Services.TownBoardService) -- 1.9.1: the "Today in town" board (runs on its own)
local _AnimalLifeService = require(Services.AnimalLifeService) -- 1.9.1: animal jobs, animal friends, climbing back up
local _AdoptService = require(Services.AdoptService) -- 1.9.1: adopt an animal player (they must say yes)
local _BrainrotTVService = require(Services.BrainrotTVService) -- 1.9.1: the square TV gets dumber with the server
local _DumbWorldService = require(Services.DumbWorldService) -- 1.9.1: fake shortcuts into a ball pit
local _LoseJobService = require(Services.LoseJobService) -- 1.9.1: joke jobs for the Lose path
local _WeatherService = require(Services.WeatherService) -- 1.9.1: seasons and weather
local _QoLService = require(Services.QoLService) -- 1.9.1: daily reward streak, AFK-safe
local _QuestService = require(Services.QuestService) -- 1.9.3: 3 daily quests
local _MachineService = require(Services.MachineService) -- 1.9.3: machines (inventable hotbar items, server-wide)
local _GoldenBrainService = require(Services.GoldenBrainService) -- 1.9.1 fun fixes 2: golden brains in town
BrainService.hooks.lifeInfo = LifeStageService.info
AdminService.adminInvent = ProjectService.adminInvent
AdminService.runElection = SocialService.runElection
AdminService.ringBell = SchoolService.ring
BrainService.hooks.onStageChange = GainService.applyUniform -- 1.6: no work vest on animals

WorldService.build()

local STATION_PATH = {
	clickbait = "Lose",
	steal = "Lose",
	comments = "Lose",
	scroller = "Lose",
	braintalks = "Gain", -- 1.9 smart scroll
	library = "Gain",
	theater = "Gain",
	gate = "Gain",
	jobs = "Gain",
	coffee = "Gain",
	nap = "Gain",
	pigeons = "Gain",
	work = "Gain",
	phoneshop = "Any", -- 1.8
	scam = "Any", -- 1.8
	slime = "Any", -- 1.8
	trampoline = "Any", -- 1.8
	fortune = "Any", -- 1.8
	party = "Any",
	kindergarten = "Any",
	daycare = "Any",
	retirement = "Any",
	toystore = "Any",
	lab = "Gain",
	shop = "Any",
}

-- Workplace desks around town
WorldService.onWork = function(player, placeKey)
	local data = DataService.get(player)
	if not data or data.path ~= "Gain" then
		BrainService.toast(player, "Jobs are on the Gain path.")
		return
	end
	local myPlace = nil
	for _, j in ipairs(require(game:GetService("ReplicatedStorage").Shared.Content).Jobs) do
		if j.id == data.job then
			myPlace = j.place
		end
	end
	if not myPlace then
		BrainService.toast(player, "💼 Get a job at the Job Center first.")
		return
	end
	-- 1.9.3: a Restaurant Worker can work at ANY restaurant (the job place is "restaurant", desks have their own key)
	local ok = myPlace == placeKey or (myPlace == "restaurant" and table.find(WorldService.Restaurants, placeKey) ~= nil)
	if not ok then
		BrainService.toast(player, "This isn't your workplace.")
		return
	end
	local blocked = BrainService.blocked(player)
	if blocked then
		BrainService.toast(player, blocked)
		return
	end
	Net.send(player, "openStation", { station = "work" })
end

-- Returns nil if the player may open this station, or a reason why not.
local function stationProblem(player, key: string): string?
	local data = DataService.get(player)
	local path = STATION_PATH[key]
	if not data or not path then
		return "Not available."
	end
	if not data.path then
		return "Pick a path first: Lose or Gain."
	end
	if path ~= "Any" and data.path ~= path then
		return "That's for the " .. path .. " path."
	end
	if key ~= "shop" and key ~= "coffee" and key ~= "nap" and key ~= "pigeons" then
		return BrainService.blocked(player)
	end
	return nil
end

WorldService.onStation = function(player, key)
	local problem = stationProblem(player, key)
	if problem then
		BrainService.toast(player, problem)
		return
	end
	Net.send(player, "openStation", { station = key })
end

-- Activity dock on the screen (open activities from anywhere)
Net.on("station", function(player, d)
	local key = tostring(d.key)
	local problem = stationProblem(player, key)
	if problem then
		return { ok = false, msg = problem }
	end
	return { ok = true }
end)

-- Path picker on the screen (same as walking through a door)
Net.on("choose_path", function(player, d)
	if d.path ~= "Lose" and d.path ~= "Gain" then
		return { ok = false }
	end
	WorldService.enterDoor(player, d.path)
	return { ok = true }
end)
-- 1.5: the Unstuck button. Inside a building -> out the front door; anywhere else -> nearest street spot.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Content = require(Shared.Content)
local Rooms = require(Services.Rooms)
-- 1.8.9: a player's own "Reset my progress" (Settings, hold-to-confirm on the client)
Net.on("reset_progress", function(player)
	local ok, why = DataService.resetProgress(player)
	if not ok then
		return { ok = false, msg = why == "cooldown" and Content.ResetProgress.Cooldown or Content.ResetProgress.Failed }
	end
	task.delay(0.5, function()
		player:Kick(Content.ResetProgress.Kick)
	end)
	return { ok = true }
end)

local unstuckAt = {}
Net.on("unstuck", function(player)
	local now = os.clock()
	local last = unstuckAt[player]
	if last and now - last < Config.Unstuck.Cooldown then
		return { ok = false, msg = string.format(Content.Unstuck.Wait, math.ceil(Config.Unstuck.Cooldown - (now - last))) }
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return { ok = false }
	end
	unstuckAt[player] = now
	ConversationService.stop(player)
	Rooms.standUp(hum)
	local key = Rooms.buildingAt(root.Position)
	if not (key and WorldService.Spots[key]) then
		local best = math.huge
		key = "lobby"
		for k, spot in pairs(WorldService.Spots) do
			local d = (WorldService.sp(spot) - root.Position).Magnitude
			if d < best then
				best, key = d, k
			end
		end
	end
	WorldService.teleport(player, key)
	return { ok = true, msg = Content.Unstuck.Done }
end)
game:GetService("Players").PlayerRemoving:Connect(function(p)
	unstuckAt[p] = nil
end)

WorldService.onCashGrab = GainService.cashGrab
WorldService.onAverageGuy = GainService.averageGuy

BrainService.hooks.onPathReset = function(player)
	LoseService.reset(player)
	GainService.reset(player)
	LifeService.endShift(player) -- vacation fixes
	pcall(_AnimalLifeService.clear, player) -- vacation fixes: no leftover animal-job target
	pcall(require(Services.CosmeticService).wear, player) -- vacation fixes: hats/trails back on after a new run
end

-- a real, finite number (NaN and infinity from a cheating client are refused)
local function isNum(v): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

Net.on("settings", function(player, d)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	local s = data.settings
	if isNum(d.music) then
		s.music = math.clamp(d.music, 0, 1)
	end
	if isNum(d.sfx) then
		s.sfx = math.clamp(d.sfx, 0, 1)
	end
	if d.counterPos == "topleft" or d.counterPos == "topcenter" or d.counterPos == "topright" or d.counterPos == "bottomright" or d.counterPos == "custom" then
		s.counterPos = d.counterPos
	end
	if isNum(d.counterX) and isNum(d.counterY) then
		s.counterX = math.clamp(d.counterX, 0, 0.95)
		s.counterY = math.clamp(d.counterY, 0, 0.95)
	end
	for _, k in ipairs({ "tutLose", "tutGain", "tutLose2", "tutGain2" }) do
		if isNum(d[k]) then
			s[k] = math.clamp(math.floor(d[k]), 1, 30)
		end
	end
	-- guided tutorial (1.4): which notes you've seen (bit mask) + finished flags
	if isNum(d.tutNotes) then
		s.tutNotes = math.clamp(math.floor(d.tutNotes), 0, 2 ^ 30)
	end
	for _, k in ipairs({ "tutLose2Done", "tutGain2Done" }) do
		if typeof(d[k]) == "boolean" then
			s[k] = d[k]
		end
	end
	-- 1.7: Effects intensity (0..1) and the optional "harder life" bills
	if isNum(d.fxIntensity) then
		s.fxIntensity = math.clamp(math.floor(d.fxIntensity * 10 + 0.5) / 10, 0, 1)
	end
	for _, k in ipairs({ "reduceFlashing", "largeText", "extraTime", "counterBig", "hardLife", "classicHud", "guide", "lowGraphics", "speedrunTimer", "lifePause", "alwaysDay", "fewerToasts", "introSeen" }) do
		if typeof(d[k]) == "boolean" then
			s[k] = d[k]
		end
	end
	-- 1.9: the last Settings tab you opened (nil for old saves: the Sound tab opens)
	if typeof(d.settingsTab) == "string" and table.find(Config.UI.SettingsTabs, d.settingsTab) then
		s.settingsTab = d.settingsTab
	end
	-- 1.8.2: once a player flips Low graphics themselves, the automatic slow-device check leaves it alone
	if typeof(d.lowGraphics) == "boolean" then
		s.lowGraphicsChosen = true
	end
	BrainService.push(player)
	return { ok = true }
end)

Net.on("hello", function(player)
	return { ok = true, state = BrainService.state(player) }
end)

-- 1.7.4 (round 4, Hacker B): players walk through each other, so nobody can push you or block a doorway
local PhysicsService = game:GetService("PhysicsService")
pcall(function()
	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
end)
local function ghostCharacter(char: Model)
	local function set(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Players"
		end
	end
	for _, d in ipairs(char:GetDescendants()) do
		set(d)
	end
	char.DescendantAdded:Connect(set) -- animal bodies and the work vest are welded on later
end
game:GetService("Players").PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(ghostCharacter)
	if p.Character then
		ghostCharacter(p.Character)
	end
end)
for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
	p.CharacterAdded:Connect(ghostCharacter)
	if p.Character then
		ghostCharacter(p.Character)
	end
end

local function onPlayerAdded(player: Player)
	local data = DataService.load(player)
	if not player.Parent then
		DataService.release(player)
		return
	end
	if not AdminService.onJoin(player) then
		return
	end
	-- batch 2: no more "friends" crowd (FriendService.npc still builds the room NPCs)
	BrainService.setup(player, data)
	if data.inventions and data.inventions.duck then
		player:SetAttribute("DuckPet", true)
	end
	ShopService.checkOwned(player)
	-- vacation fixes: the character often spawns before the save has loaded, so the hat/trail and the
	-- gadget hotbar were skipped until the first respawn. Give them again now that the save is here.
	task.spawn(function()
		pcall(GainService.giveGadgetTools, player)
		pcall(require(Services.CosmeticService).wear, player)
		pcall(require(Services.MachineService).refresh, player) -- machines you invented, same problem
		-- vacation fixes: left before picking your World's Smartest title? It used to be lost forever
		-- (no title, reward or party). Offer the title picker again a few seconds after joining.
		task.wait(8)
		local d = DataService.get(player)
		if player.Parent and d and d.path == "Gain" and not d.dead and d.worldsSmartest and not d.smartestTitle and BrainService.hooks.onSmartest then
			BrainService.hooks.onSmartest(player)
		end
	end)

	local firstSpawn = true
	local function onCharacter(char)
		local humanoid = char:WaitForChild("Humanoid", 10)
		char:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2)
		BrainService.applyCharacter(player)
		if firstSpawn then
			firstSpawn = false
			-- come back exactly where you left off
			if data.position and data.path and not data.dead then
				local p = data.position
				-- 1.9.3 harsh review #2: only outdoors. A spot inside a building (a roof above you) made you
				-- start facing a wall in a cramped room; then you start at the normal spawn in the plaza.
				local params = RaycastParams.new()
				params.FilterDescendantsInstances = { char }
				local roof = workspace:Raycast(Vector3.new(p.x, p.y + 4, p.z), Vector3.new(0, 60, 0), params)
				-- vacation fixes: also needs ground below (leaving from inside a home, which is deleted when its owner
				-- leaves, put you in the empty sky on rejoin and you fell to your death)
				local ground = workspace:Raycast(Vector3.new(p.x, p.y + 4, p.z), Vector3.new(0, -60, 0), params)
				if not roof and ground then
					char:PivotTo(CFrame.new(p.x, p.y + 3, p.z))
				end
			end
			if data.dead then
				Net.send(player, "deathScreen", {})
			else
				BrainService.narrate(player, data.path and "welcomeBack" or "welcome") -- 1.9.3: no "pick a door" once you have a path
			end
		end
		if humanoid then
			humanoid.Died:Connect(function()
				local d = DataService.get(player)
				if d and d.path == "Lose" and not d.dead then
					-- fell or reset: no penalty, just a dumb moment
					BrainService.embarrass(player, 5, "Fell over for no reason")
				end
			end)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	-- vacation fixes: hats/hair that finish loading late showed through animal bodies; hide them again
	player.CharacterAppearanceLoaded:Connect(function()
		BrainService.applyCharacter(player)
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

-- batch 2 #18: lamp posts, crates and walls between the camera and you turn see-through (Invisicam)
-- instead of pushing the camera into your face
game:GetService("StarterPlayer").DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
for _, p in ipairs(Players:GetPlayers()) do
	p.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	DataService.release(player)
	BrainService.cleanup(player)
end)

DataService.start()
BrainService.start()
LoseService.start()
GainService.start()
ShopService.start()
AdminService.start()
SocialService.start()
ProjectService.start()
require(Services.InventionLab).start() -- batch 4: the Inventions Lab, far outside town
local CosmeticService = require(Services.CosmeticService) -- batch 4: Daily Spin, wardrobe, Meteor Shower
local EndgameService = require(Services.EndgameService) -- batch 4: equal endings + Prestige
BrainService.hooks.onEnding = function(player, kind, partyDelay)
	EndgameService.reward(player, kind, partyDelay)
	CosmeticService.wear(player)
end
CosmeticService.start()
do -- hats come off when you turn into an animal, and back on when you're human again
	local before = BrainService.hooks.onStageChange
	BrainService.hooks.onStageChange = function(player)
		if before then
			before(player)
		end
		CosmeticService.wear(player)
	end
end
SpaceService.start()
CastleService.start()
ConversationService.start()
SchoolService.start()
LifeService.start()
BoardService.start()
HorrorService.start()
PhoneShopService.start()
FunService.start()
QuickPlayService.start()
LifeStageService.start()
PetFriendService.start()

print("[Lose a Brain Cell] Server started (version " .. Config.Version .. ")")
