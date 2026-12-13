-- Config: every number, ID and setting for the game lives here.
-- Fill in the "0" IDs after you create them on the Roblox Creator Dashboard.

local Config = {}

Config.GameName = "Lose/Gain a Brain Cell" -- 1.9.3: matches the published name
Config.Version = "1.9.9" -- vacation features (Dec 13): feeds stop paying; 5 new features behind switches (all OFF)
-- 1.8.3: the brain counter shortens numbers from here on (1.2T, 9.9Qa ...)
Config.ShortNumberFrom = 1e9 -- 1.9.1 fun fixes: "86.2B" moves visibly, 11 digits did not
Config.NumberSuffixes = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

---------------------------------------------------------------------
-- COMMUNITY (GROUP) RANKS -> IN-GAME RANKS
---------------------------------------------------------------------
-- Put the ID of "Cult of the 39" here. Find it in the community page link:
-- roblox.com/communities/1234567/... -> the number is the ID.
Config.GroupId = 952453661 -- Cult of the 39

-- In-game rank levels
Config.Levels = { Player = 0, Tester = 1, Moderator = 2, HeadModerator = 3, Owner = 4 }
Config.RankNames = { [0] = "Player", [1] = "Tester", [2] = "Moderator", [3] = "Head Moderator", [4] = "Owner" }
Config.RankColors = {
	[1] = Color3.fromRGB(120, 200, 255),
	[2] = Color3.fromRGB(120, 255, 140),
	[3] = Color3.fromRGB(255, 170, 60),
	[4] = Color3.fromRGB(255, 80, 80),
}

-- Community rank NUMBER -> in-game level. Checked from the top down.
-- Only rank 255 (the real community owner) becomes Owner.
Config.GroupRankMap = {
	{ minRank = 100, level = 3 }, -- Head Moderator
	{ minRank = 50, level = 2 }, -- Moderator
	{ minRank = 10, level = 1 }, -- Tester
}

-- If true, whoever presses Play in Roblox Studio becomes Owner (only for testing an
-- unpublished file). Keep it false: once the game is published under the community,
-- Studio uses everyone's real community rank (Owner, Head Moderator, ...).
Config.StudioIsOwner = false

-- Extra Owners by Roblox user ID (optional). The community owner (rank 255) is always Owner.
Config.OwnerUserIds = {}

---------------------------------------------------------------------
-- BRAIN NUMBERS (based on real neuroscience)
---------------------------------------------------------------------
Config.AverageCells = 86e9 -- average adult human
Config.CellsPerSD = 8e9 -- every 8 billion cells = 15 IQ points
Config.LoseStartCells = 86e9
Config.GainStartCells = 78e9 -- 1.9.1 fun fixes: IQ ~85, so the first job and gate come sooner
Config.HumanFloorCells = 45e9 -- "dumbest man alive"
Config.OverflowCells = 140e9 -- about 200 IQ
Config.ElephantCells = 257e9

-- How fast cells change. These can be changed live by Head Moderators.
Config.Rates = {
	GainRate = 0.002, -- fraction of your cells gained per activity point (Gain path)
	LoseRate = 0.022, -- 1.9.1 fun fixes: was 0.014 (the Dog took 5-10 min, now ~3) -- fraction of your cells lost per activity point (Lose path; lower = harder to lose)
	MinLoss = 1, -- the smallest loss per point (so you can actually reach 0)
}

-- Vacation checks (Dec 12): balance switches. The LIVE values below keep the game exactly as it was.
-- The "proposed" values come from docs/vacation/balance_sim.py (see docs/vacation/BALANCE_2.md); copy them in
-- and play-test to try the new balance.
Config.Balance = {
	LibraryCooldown = 0, -- proposed 15: seconds between Library books (only 8 facts + no wait = smart ending in 12 min)
	LibraryRepeatFactor = 1, -- proposed 0.5: points for a fact you already answered right this session
	TheaterCooldown = 0, -- proposed 15: the same for the Jack B Movies theater
	LoseJobMult = 1, -- proposed 3: Lose joke jobs paid 1-1.5 points (scrolling gives ~20x more)
	AnimalLose = {}, -- proposed { { below = 1e6, mult = 2 }, { below = 2e9, mult = 1.5 } }: faster Lose below Dog
	ComebackStartCells = 1, -- proposed 50e9: "come back smart" start (1 cell = ~2 h back to IQ 200)
}

-- Multipliers shrink as you climb. Applied to each gain, never to your total.
Config.GainMultipliers = {
	{ below = 1e6, mult = 999, label = "🔥🔥 MEGA ULTRA ×999 BRAIN BOOST 🔥🔥" },
	{ below = 1e9, mult = 100, label = "SUPER BOOST ×100!!" },
	{ below = 50e9, mult = 10, label = "Boost ×10" },
	{ below = 86e9, mult = 2, label = "Learning bonus: ×2" },
	{ below = 110e9, mult = 1.1, label = "Retention coefficient: 1.1" },
	{ below = 140e9, mult = 1.01, label = "Marginal cognitive gain factor: 1.01" },
	{ below = math.huge, mult = 999, label = "Overflow ×999 (it doesn't matter anymore)" },
}

---------------------------------------------------------------------
-- SKILL GATES (the PLAYER must be smart)
---------------------------------------------------------------------
Config.Gates = {
	{ id = "gate1", iq = 100, tier = 1, name = "The Average Gate" },
	{ id = "gate2", iq = 115, tier = 2, name = "The Coder's Gate" },
	{ id = "gate3", iq = 130, tier = 3, name = "The Gifted Gate" },
	{ id = "gate4", iq = 145, tier = 4, name = "The Genius Gate" },
}
Config.GateQuestionCount = 3
Config.GateUseFacts = true -- 1.8.9: gates are easy fun-fact gates (Content.GateFacts); false = the old hard trivia
Config.GateSeconds = 300 -- 1.8.9: no time pressure (was 60)
Config.GateExtraTimeMultiplier = 1.5 -- accessibility setting
Config.GateFailCooldown = 0 -- 1.8.8 (user: gates must be easy): retry right away
Config.GateStartStress = 0 -- stress added when a gate starts (was 10)
Config.GateFailStress = 0 -- stress added when a gate is failed (was 15)
Config.GateHints = 1 -- hints per attempt (Extra Hints pass adds 2)
Config.HintCostFraction = 0.01 -- a hint costs 1% of your cells
Config.MaxCells = 1e15 -- 1.9.3 audit: hard ceiling so brain cells can never overflow a save
Config.DuckCalm = 30 -- 1.9.3: stress the Rubber Duck 3000 takes away (it gave Skill Gate hints before gates were removed)

---------------------------------------------------------------------
-- LOSE PATH
---------------------------------------------------------------------
Config.ReadingSeconds = 10 -- reading this long = you actually read it (the Lose path's "you skipped it" test)
Config.LibraryReadSeconds = 4 -- 1.9.1 fun fixes: the Gain library read (was the same 10 s: homework)
Config.LibraryStress = 0 -- stress for a right answer (was 2)
Config.LibraryWrongStress = 1 -- …and for a wrong one (was 4)
Config.ReadingPopupMin = 25
Config.ReadingPopupMax = 45
Config.TOSChance = 0.05 -- chance a reading popup is the giant Terms of Service
Config.TOSSeconds = 60

Config.Embarrassment = {
	Max = 100,
	HideAt = 50, -- over half -> run and hide behind a bush
	HideSeconds = 10,
	DecayPerSecond = 0.5,
	BreaksBelowCells = 50e6, -- too dumb to care
}

Config.PetBelowCells = 20e9
Config.LeakBelowCells = 20e9
Config.ViralBadgeCount = 5

---------------------------------------------------------------------
-- GAIN PATH
---------------------------------------------------------------------
-- 1.8.8: the movement watchdog (Client/Watchdog.lua)
-- 1.8.9: a player's own "Reset my progress" (Settings)
Config.Reset = {
	CooldownHours = 24, -- one reset a day
	BackupDays = 7, -- the old save is kept under a backup key (staff can restore it)
	HoldSeconds = 3, -- hold the red button this long
}
Config.Watchdog = {
	Seconds = 4, -- held still with no known reason for this long = freed
	RestoreWalk = 16, -- walk speed it gives back if something left it at 0
}
Config.Stress = {
	Max = 100,
	FreezeAt = 100,
	FreezeSeconds = 8, -- 1.8.8: a stress freeze always ends by itself after this long
	CalmTo = 60, -- stress after the freeze ends
	FrozenWalk = 6, -- walk speed while frozen (slow, never 0, so you can walk to a habit)
}
Config.EurekaTasks = 6 -- job tasks needed to fill the idea meter (Eureka cutscene)
Config.WorkRadius = 45 -- how close to your workplace you must be to work
-- 1.6 careers: XP to reach level 2/3/4 of a job's ladder, and the IQ each level needs:
-- job.minIQ + StartIQ + (level-1) * IQPerLevel (+ TopBonusIQ for the top level).
Config.Careers = {
	XPNeed = { 0, 4, 10, 18 }, -- total XP for level 1, 2, 3, 4 (1 XP per task done right)
	StartIQ = -14,
	IQPerLevel = 7,
	TopBonusIQ = 1,
	PayPerLevel = 0.5, -- each promotion adds +50% pay (tasks and per-minute pay)
	TaskPay = 2, -- coins per task = coinsPerMinute * TaskPay * level bonus
	ReportEvery = 3, -- a report card every 3 shifts
	PromotionDelay = 0.9,
	Uniforms = {
		cashier = Color3.fromRGB(232, 66, 63),
		office = Color3.fromRGB(59, 74, 107),
		teacher = Color3.fromRGB(47, 154, 88),
		professor = Color3.fromRGB(107, 63, 138),
		doctor = Color3.fromRGB(242, 246, 255),
		lawyer = Color3.fromRGB(32, 34, 42),
		scientist = Color3.fromRGB(230, 251, 255),
		janitor = Color3.fromRGB(90, 122, 154),
		sweeper = Color3.fromRGB(240, 138, 36),
		engineer = Color3.fromRGB(250, 200, 40), -- 1.9
		chef = Color3.fromRGB(250, 250, 250),
		courier = Color3.fromRGB(60, 140, 230),
		server = Color3.fromRGB(180, 40, 50), -- 1.9.1 restaurant apron
	},
}
-- 1.9 Gain path redesign: job minigames (no maths). Every minigame: start screen, timer, score,
-- then pay and XP. The server checks the time and that the score is possible.
--   seconds: round length at career level 1 (each promotion takes LevelFaster seconds off, never under MinRound)
--   pass: score needed for a good shift (+1 per career level above 1)
--   maxPerSecond: the fastest score a human could get (anything above is rejected)
Config.Minigames = {
	LevelFaster = 4,
	MinRound = 15,
	Grace = 6, -- extra seconds allowed for lag before a result is too late
	-- 1.9.3 (user: minigames were exhausting): a round ends the moment you reach the goal. A win only counts
	-- if it took at least this share of the fastest humanly possible time (pass / maxPerSecond); no more
	-- "half the round must pass" waiting.
	MinPassFactor = 0.6,
	ThreeStars = 0.45, -- 1.9.3: goal reached within this share of the round = 3 stars
	TwoStars = 0.75, -- ... this share = 2 stars, otherwise 1
	AutoFinishDelay = 0.8, -- seconds the "Goal reached!" flash shows before the result
	BonusCoinsPerPoint = 1, -- extra coins for every point over the pass mark
	JobBrainPoints = 2.5, -- 1.9.1 fun fixes: brain points for a good job shift (was 0.5: the most fun thing paid the least)
	JobStress = 2, -- stress per shift (was 4)
	Games = {
		scan = { seconds = 25, pass = 6, maxPerSecond = 1.2 }, -- cashier: scan & bag
		colors = { seconds = 30, pass = 3, maxPerSecond = 0.5 }, -- scientist: mix colours
		pipes = { seconds = 30, pass = 2, maxPerSecond = 0.3 }, -- engineer: pipe puzzle
		files = { seconds = 20, pass = 10, maxPerSecond = 2 }, -- office: file sorting
		grade = { seconds = 20, pass = 8, maxPerSecond = 2 }, -- teacher: swipe grading
		xray = { seconds = 25, pass = 6, maxPerSecond = 1.5 }, -- doctor: X-ray spot
		order = { seconds = 30, pass = 3, maxPerSecond = 0.6 }, -- chef: order up
		dash = { seconds = 30, pass = 3, maxPerSecond = 0.5 }, -- courier: Hoppr dash
		dishes = { seconds = 20, pass = 6, maxPerSecond = 1 }, -- 1.9.1 restaurant level 1: scrub the plates
		serve = { seconds = 30, pass = 4, maxPerSecond = 0.6 }, -- 1.9.1 restaurant level 2+: take orders and serve tables
		-- batch 3
		mop = { seconds = 25, pass = 10, maxPerSecond = 2.2 },
		trash = { seconds = 25, pass = 8, maxPerSecond = 1.6 },
		sweep = { seconds = 25, pass = 10, maxPerSecond = 2.5 },
		catch = { seconds = 25, pass = 8, maxPerSecond = 1.4 },
		clues = { seconds = 30, pass = 6, maxPerSecond = 1 },
		objection = { seconds = 30, pass = 6, maxPerSecond = 1.2 },
		circuit = { seconds = 30, pass = 4, maxPerSecond = 0.6 },
		sleepy = { seconds = 25, pass = 8, maxPerSecond = 1.6 },
		rhythm = { seconds = 25, pass = 8, maxPerSecond = 1.6 },
	},
	-- batch 3: 2+ games per job that take turns (never the same twice in a row). Skins: Content.Minigames.Skins
	Rotate = {
		janitor = { "mop", "trash" },
		sweeper = { "sweep", "catch" },
		lawyer = { "clues", "objection" },
		professor = { "circuit", "sleepy" }, -- its own games now (it used the teacher's grading)
		teacher = { "grade", "catch" },
		cashier = { "scan", "catch" },
		office = { "files", "trash" },
		doctor = { "xray", "rhythm" },
		scientist = { "colors", "catch" },
		engineer = { "pipes", "circuit" },
		chef = { "order", "catch" },
		courier = { "dash", "trash" },
	},
	-- which minigame each job plays (jobs not listed keep their old non-maths task)
	ByJob = {
		cashier = "scan",
		office = "files",
		teacher = "grade",
		professor = "grade",
		doctor = "xray",
		scientist = "colors",
		engineer = "pipes",
		chef = "order",
		courier = "dash",
		server = { "dishes", "serve", "serve", "serve" }, -- 1.9.1: a list = one minigame per career level
	},
}
-- 1.9 Big life events (EventService): invites arrive in the phone from a shuffle bag
Config.Events = {
	FirstAfter = 120, -- 1.9.1 fun fixes: the first big moment in 2 minutes (was 10, exactly when testers quit)
	GapMin = 300, -- then one every 5-8 minutes (was 15-25)
	GapMax = 480,
	Ids = { "surprise", "grandma", "graduation", "moving", "pet", "blackout", "talent", "sciencefair", "festival", "kitten" }, -- 1.9.1: + 4 (firstday comes when you take a new job)
	ChoicePoints = 1, -- brain points for a choice that fits your path (smart on Gain, silly on Lose)
	OtherPoints = 0.3, -- the other choice still counts a little
	MinigamePoints = 2, -- a good minigame inside an event
	DoneCoins = 25, -- coins for finishing an event
	FirstDayDelay = 20, -- 1.9.1: seconds after taking a job before the "first day" invite
}

-- 1.9 Genius Crossroads (GeniusService): at the top of a career ladder, or at OpenIQ, pick a genius branch
Config.Genius = {
	OpenIQ = 140, -- the Crossroads also opens at this IQ (or at career level 4)
	Branches = { "math", "physics", "coding", "business", "chess" },
	Games = { math = "pattern", physics = "launch", coding = "robot", business = "lemonade", chess = "mate" },
	Badges = { math = "GeniusMath", physics = "GeniusPhysics", coding = "GeniusCoding", business = "GeniusBusiness", chess = "GeniusChess" },
	Chapters = 3,
	JobPayPerPoint = 6, -- coins per minigame point when you work a genius job
	JobPoints = 1, -- brain points for a good genius shift
	ChapterPoints = 4, -- brain points for finishing a story chapter
	FinalCoins = 500, -- coins for finishing the whole story
}
-- the signature minigames use the same framework as the job minigames
for key, def in pairs({
	pattern = { seconds = 30, pass = 5, maxPerSecond = 0.8 }, -- math: what comes next? (no sums)
	launch = { seconds = 30, pass = 3, maxPerSecond = 0.4 }, -- physics: angle and power
	robot = { seconds = 35, pass = 2, maxPerSecond = 0.3 }, -- coding: code blocks move a robot
	lemonade = { seconds = 30, pass = 4, maxPerSecond = 0.6 }, -- business: price and stock vs the weather
	mate = { seconds = 35, pass = 2, maxPerSecond = 0.3 }, -- chess: mate in 1
}) do
	Config.Minigames.Games[key] = def
end

-- 1.9 test command "Become an animal": brain cells for each animal form (human = back to normal)
Config.TestAnimals = { dog = 1000000000, octopus = 300000000, mouse = 30000000, bee = 500000, fly = 100000, worm = 250, human = 70000000000 }

-- 1.9 Cutscenes (Client/Cutscene.lua): camera keyframes + letterbox + fade, always skippable.
-- Shots are relative to your character: pos = camera position offset, look = where it looks (offset).
Config.Cutscenes = {
	Letterbox = 0.11, -- bar height (share of the screen)
	Fade = 0.5, -- seconds of fade in/out
	Intro = { -- the first-join flyover: high over the town, swooping down to you and the two doors
		{ pos = Vector3.new(-260, 220, 260), look = Vector3.new(0, 0, 0), t = 0, text = 1 },
		{ pos = Vector3.new(180, 140, 200), look = Vector3.new(0, 10, 0), t = 4, text = 2 },
		{ pos = Vector3.new(60, 40, 70), look = Vector3.new(0, 4, 0), t = 3.5, text = 3 },
		{ pos = Vector3.new(0, 8, 18), look = Vector3.new(0, 3, 0), t = 2.5 },
	},
}

-- 1.9: the progress path strip (Job → Shift → Promotion → Next job)
Config.PathStrip = {
	StressBreakAt = 70, -- stress this high: the strip suggests a break first
}

Config.TaxiCooldown = 8 -- (old instant taxi; now only teleport pads and the Castle Map are instant)
-- 1.7 audit (E1, E2): minigames the server can time, so a script can't skip them
Config.MinigameMinSeconds = {
	Coffee = 8, -- counting 60 beans takes longer than this
	Astro = 4, -- each astronaut training round
}

-- 1.7.2: plaza leaderboards (OrderedDataStore; every call is pcall'd, the board just rests if the store is down)
Config.Boards = {
	Refresh = 60, -- seconds between saving new scores and redrawing the boards
	-- 1.9.1 map clean-up: one tidy row of boards at the back of the plaza, all facing the spawn
	WeeklyPay = { Store = "WeeklyPay", Top = 10, Pos = Vector3.new(-54, 7, -44), Facing = Vector3.new(0, 0, 1) },
	Speedrun = { Store = "SpeedrunIQ200", Top = 10, Pos = Vector3.new(54, 7, -44), Facing = Vector3.new(0, 0, 1) },
}

-- 1.8.1: day-night cycle in town (same clock for everyone). Settings → Always day turns it off.
Config.DayNight = {
	DayMinutes = 20, -- one full day
	StartHour = 6, -- where the clock is at the start of each cycle
	LightsOnAt = 18.5, -- streetlights on (and night ambient)
	LightsOffAt = 6.2,
	NightAmbient = Color3.fromRGB(70, 78, 105), -- night is never pitch black
	NightOutdoor = Color3.fromRGB(90, 100, 130),
	TownRadius = 400, -- the cycle only runs in town (not on the Moon or in the castle)
	TownMaxY = 500,
}

-- 1.8: pets (Life Pack) and the friends meter (everyone; preset high-fives only)
Config.PetsFriends = {
	Pets = {
		dog = { color = Color3.fromRGB(190, 140, 90), size = Vector3.new(1.4, 1.2, 2.2), head = Vector3.new(1.1, 1.1, 1.1), float = -1.6 },
		cat = { color = Color3.fromRGB(240, 170, 90), size = Vector3.new(1.1, 1, 1.8), head = Vector3.new(0.9, 0.9, 0.9), float = -1.7 },
		fish = { color = Color3.fromRGB(255, 150, 40), size = Vector3.new(0.5, 0.8, 1.2), head = Vector3.new(0.5, 0.6, 0.5), float = 1 },
	},
	HighFiveRadius = 12,
	HighFiveCooldown = 5,
	Levels = { 0, 10, 25 }, -- Friend, Good friend, Best friend
	MaxPoints = 999,
}

-- 1.8: Life Pack life stages (only for Life Pack owners who start a new life)
Config.LifeStages = {
	SecondsPerYear = 120, -- about 2 minutes of play per year
	CrossroadsFrom = 8, -- pick your path at the fountain from this age...
	CrossroadsTo = 20, -- ...up to this age (after that you get reminders)
	LegacyAge = 80, -- retire and start a new baby who inherits a small bonus
	LegacyCoins = 50,
	Stages = {
		{ key = "baby", emoji = "👶", from = 0, to = 2, scale = 0.55, walk = 8 },
		{ key = "kinder", emoji = "🧸", from = 3, to = 5, scale = 0.7, walk = 12 },
		{ key = "kid", emoji = "🎒", from = 6, to = 12, scale = 0.82 },
		{ key = "teen", emoji = "🛹", from = 13, to = 19, scale = 0.95 },
		{ key = "adult", emoji = "💼", from = 20, to = 64, scale = 1 },
		{ key = "grandparent", emoji = "👴", from = 65, to = 999, scale = 0.97, walk = 12 },
	},
}

-- 1.8: free new places on the west (Lose) side. Free to use; the fortune odds are shown on screen.
-- 1.8.5: ⚡ Quick Play: a quick optional quiz round from the HUD (tester: "a button that gives questions and points")
Config.QuickPlay = {
	Questions = 3, -- per round
	SecondsPerQuestion = 15, -- the timer bar
	MinAnswerSeconds = 1, -- faster than this is ignored (no auto-clickers)
	PointsPerWin = 2, -- like a Library book, per right answer (Lose: per dumb answer)
	Cooldown = 6, -- seconds between rounds (1.9.1 fun fixes: was 20)
}

Config.Fun = {
	Radius = 30, -- studs from the counter
	slime = { Cooldown = 20, Lose = 1.2, Gain = 0.6 },
	-- 1.8 Life Pack places (NeedsPass: owners, or anyone during their one free 2-minute preview)
	party = { Cooldown = 20, Lose = 1.5, Stress = 20, NeedsPass = true }, -- Gain: NO cells, a big stress drop
	kindergarten = { Cooldown = 20, Lose = 1, Gain = 0.5, NeedsPass = true },
	daycare = { Cooldown = 20, Lose = 0.8, Stress = 10, NeedsPass = true },
	retirement = { Cooldown = 20, Lose = 1, Gain = 0.8, NeedsPass = true },
	toystore = { Cooldown = 20, Lose = 1, Gain = 0.5, NeedsPass = true },
	PreviewSeconds = 120, -- the free Life Pack preview tour, once per player
	trampoline = { Cooldown = 15, Lose = 1, Stress = 6 },
	fortune = {
		Cooldown = 30,
		SillyLose = 0.8,
		WiseGain = 0.8,
		Odds = { -- weights add up to 100, shown exactly as percentages
			{ kind = "silly", weight = 60 },
			{ kind = "wise", weight = 30 },
			{ kind = "weird", weight = 10 },
		},
	},
}

-- 1.8: the free Phone Shop (in-game coins only)
Config.PhoneShop = {
	MaxStickers = 4,
	MaxRot = 15, -- top of the Brainrot meter (colour + 4 stickers)
	ShowCooldown = 45, -- seconds between "show off my case"
	ShowLosePerRot = 0.4, -- Lose: brain points lost per meter point
	CalmMaxRot = 1, -- Gain: a case this calm counts as relaxing
	CalmStress = 8,
	ScamPrice = 300, -- the "Brainzo 99 MEGA" (a calculator)
	ScamUseCooldown = 30,
	ScamUseLose = 1.5,
	ReportCooldown = 600, -- Gain: report the scammer once per 10 min
	ReportGain = 4,
	ShopPos = Vector3.new(-400, 0.6, 100), -- 1.8 River City: west of the river
}

Config.VsLobbySignPos = Vector3.new(0, 8, -44) -- 1.9.1: in the board row at the back of the plaza

-- 1.7.3: "The Average Files" part 1 (notes + sightings). Kid-safe; Settings → Horror: Off / Spooky / Full.
Config.Horror = {
	Stage1After = 200, -- seconds on a path before the mystery starts
	Stage1AfterTalk = 70, -- ...or this soon after you talked to the Perfectly Average guy
	NotesForStage2 = 3,
	NotesForStage3 = 5,
	NoteGate = { 1, 1, 1, 2, 2, 3, 3, 1 }, -- the stage each note appears at
	NoteSpots = { -- next to existing things (found by name), so they move with the town
		{ near = "Station_library", offset = Vector3.new(3, -2.4, 3) },
		{ near = "Station_clickbait", offset = Vector3.new(-3, -2.4, 3) },
		{ near = "Station_coffee", offset = Vector3.new(3, -2.4, -3) },
		{ near = "Station_jobs", offset = Vector3.new(-3, -2.4, 3) },
		{ near = "Station_theater", offset = Vector3.new(4, -2.4, 2) },
		{ near = "Station_gate", offset = Vector3.new(-4, -2.4, 2) },
		{ near = "Station_steal", offset = Vector3.new(3, -2.4, 3) },
		{ near = "FountainBase", offset = Vector3.new(0, 1, 15) },
	},
	SightingEvery = 90, -- seconds (plus jitter) between far-away sightings, from stage 1
	SightingJitter = 60,
	SightingDistance = 70, -- studs away: always far, never in your face
	SightingSeconds = 6,
	SightingVanishAt = 35, -- walk this close and he isn't there
}

-- 1.7.3: the first "wow" of a new run (a big brain drop or boost, with a big counter)
Config.FirstWow = {
	Delay = 8, -- seconds after picking a door (1.9.1 fun fixes: was 20)
	LosePoints = 3, -- about -6.6% of your cells (3 x Rates.LoseRate); batch 2 checked: the 60B -> 56B drop is this, on purpose
	GainPoints = 10, -- about +2% of your cells
}

-- vacation feature #2 (Dec 13, UNTESTED): play in 10 seconds, read later (docs/vacation/designs/2-first-10-seconds.md).
-- Enabled = false keeps today's start exactly as it was (intro flyover, welcome cards, moment cards, 8 s FirstWow).
Config.Onboarding = {
	Enabled = false,
	IntroBeforeDoors = false, -- false = no flyover before the doors (the doors are the first thing you see)
	FirstWowDelay = 3, -- seconds after picking a door (was Config.FirstWow.Delay = 8)
	-- Starter boost: first run only, shown as a chip with a countdown, ends on its own. Free, never sold.
	StarterSeconds = 240,
	StarterMult = { Gain = 1.25, Lose = 4 }, -- Lose needs ~169 points to reach the Dog
	StarterReasons = { firstWow = true, quickplay = true, clickbait = true, comment = true, reading = true, golden = true, library = true, job = true, steal = true }, -- NOT "scroll"
	FirstGoldenAt = 75, -- a guaranteed Golden Brain this many seconds after the door (first run only)
	-- one-line hints (Client/Hints.lua)
	HintSeconds = 5, -- on screen this long
	HintGap = 8, -- at least this many seconds between two hints
	IdleHintAfter = 8, -- no movement this long after the door -> the "move" hint
	QuickPlayHintAfter = 3, -- seconds after the first wow -> the Quick Play hint
	StuckHintAfter = 25, -- no reward and no movement this long -> the "GO / 🆘" hint
	StuckHintRepeat = 120, -- the stuck hint at most this often
	PhoneHintAt = 120, -- seconds into the first run -> the phone hint (if not shown yet)
	EmbarrassHintAt = 30,
	StressHintAt = 40,
	PlayedMinutesStep = 5, -- funnel: "played 5 minutes"
}

-- vacation feature #5 (Dec 13, UNTESTED): the Server Brain (Services/ServerBrainService.lua, Client/ServerBrainHud.lua).
-- Gain actions push it toward smart, Lose actions and animal powers toward brainrot. At an end the whole town gets a
-- 2.5-minute event (Genius Hour / Brainrot Storm) where every path and animals can earn. Switched by
-- Config.Features.ServerBrain (default OFF; the admin `feature` command flips it live).
Config.ServerBrain = {
	Tick = 10, -- seconds between meter updates
	CapPerTick = 3, -- most points one player can add per tick
	Damp = 0.7, -- team push = sum / teamSize^Damp (0 = bigger team always wins, 1 = size never matters)
	K = 1, -- how far one tick moves the meter
	Drift = 0.02, -- each tick the meter slides 2% back toward the middle
	UnderdogFrom = 50, -- past ±50 ...
	UnderdogMult = 1.5, -- ... pushes back toward the middle count 1.5x
	MinPlayers = 2, -- active players needed on the server for an event
	MinContributors = 2, -- different players on the winning side in the last ContribWindow
	ContribWindow = 180,
	HoldAt = 95, -- where the meter stops if the event rules aren't met
	Countdown = 10, -- warning banner before an event
	EventSeconds = 150, -- Genius Hour / Brainrot Storm length
	Cooldown = 900, -- 15 min after an event: meter at 0 and greyed ("recharging")
	WinnerBoost = 1.2, -- the winning side's path multiplier during its own event
	Pickup = { Coins = 6, GainPoints = 1, LosePoints = 1, AnimalCoins = 8, Every = 2.5, Max = 14, Life = 40, PlayerCooldown = 3 },
	NotCounted = { meteor = true, sbpickup = true, admin = true, animal_climb = true, firstWow = true, golden = true, split = true }, -- reasons that never push
	FallingDucks = 40, -- most falling cosmetic ducks at once on a client (0 in Low detail)
	SkyBrainPos = Vector3.new(0, 140, 0),
	Weekly = {
		Map = "ServerBrainWeek", -- MemoryStore HashMap
		Shards = 8,
		FlushEvery = 120,
		ReadEvery = 120,
		Expire = 8 * 24 * 3600,
		Archive = "ServerBrainWeekly", -- DataStore: final result per week
		EventBonus = 50,
		Topic = "ServerBrainNews", -- MessagingService
		NewsGap = 600,
	},
	BoardPos = Vector3.new(0, 7, -40), -- in front of the middle of the board row (CHECK IN STUDIO)
	BoardFacing = Vector3.new(0, 0, 1),
}

Config.Bus = {
	WaitSeconds = 6, -- 1.7.2 map review: the town is ~15 s across, so a 20 s wait was slower than walking anywhere
	Cooldown = 10, -- after a trip
	RideSeconds = 3, -- batch 3: the ride scene (bus drives off) before you arrive
}
-- batch 4: the free Daily Spin (cosmetics only, never stats) and the Brain Meteor Shower (CosmeticService.lua)
Config.Cosmetics = {
	Odds = { common = 60, rare = 30, legendary = 10 }, -- percent, shown on the wheel
	DuplicateCoins = { common = 25, rare = 60, legendary = 150 }, -- a duplicate turns into these coins (shown)
	Items = {
		{ key = "party", kind = "hat", tier = "common" },
		{ key = "cone", kind = "hat", tier = "common" },
		{ key = "chef", kind = "hat", tier = "common" },
		{ key = "bubble", kind = "trail", tier = "common", c1 = Color3.fromRGB(150, 230, 255), c2 = Color3.fromRGB(255, 255, 255) },
		{ key = "ghost", kind = "trail", tier = "common", c1 = Color3.fromRGB(255, 255, 255), c2 = Color3.fromRGB(200, 200, 220), ghost = true },
		{ key = "propeller", kind = "hat", tier = "rare" },
		{ key = "wizard", kind = "hat", tier = "rare" },
		{ key = "sparkle", kind = "trail", tier = "rare", c1 = Color3.fromRGB(255, 255, 255), c2 = Color3.fromRGB(255, 215, 60), glow = true },
		{ key = "toxic", kind = "trail", tier = "rare", c1 = Color3.fromRGB(140, 255, 90), c2 = Color3.fromRGB(40, 160, 60), glow = true },
		{ key = "crown", kind = "hat", tier = "legendary" },
		{ key = "rainbow", kind = "trail", tier = "legendary", c1 = Color3.fromRGB(255, 80, 120), c2 = Color3.fromRGB(80, 160, 255), glow = true },
		{ key = "lava", kind = "trail", tier = "legendary", c1 = Color3.fromRGB(255, 220, 60), c2 = Color3.fromRGB(255, 60, 30), glow = true },
		-- batch 4: ending trophies (only from finishing a path, never from the spin)
		{ key = "trophy_smart", kind = "hat", tier = "trophy" },
		{ key = "trophy_chaos", kind = "hat", tier = "trophy" },
		-- vacation feature #3: Brain Buddy rewards (tier "buddy" = never from the spin, only from playing with friends)
		{ key = "buddy_cap", kind = "hat", tier = "buddy" },
		{ key = "buddy_trail", kind = "trail", tier = "buddy", c1 = Color3.fromRGB(80, 160, 255), c2 = Color3.fromRGB(255, 110, 200), glow = true },
		{ key = "buddy_gold", kind = "hat", tier = "buddy" },
		-- vacation feature #4: weekly Brain Storm prizes (tier "storm" = never from the spin; earned by taking part)
		{ key = "storm_thunder", kind = "trail", tier = "storm", c1 = Color3.fromRGB(255, 240, 120), c2 = Color3.fromRGB(120, 140, 255), glow = true },
		{ key = "storm_cloud", kind = "hat", tier = "storm" },
		{ key = "storm_rainbowbolt", kind = "trail", tier = "storm", c1 = Color3.fromRGB(255, 120, 200), c2 = Color3.fromRGB(120, 255, 220), glow = true },
		{ key = "storm_umbrella", kind = "hat", tier = "storm" },
		{ key = "storm_hail", kind = "trail", tier = "storm", c1 = Color3.fromRGB(230, 245, 255), c2 = Color3.fromRGB(150, 190, 230) },
		{ key = "storm_aurora", kind = "trail", tier = "storm", c1 = Color3.fromRGB(90, 255, 160), c2 = Color3.fromRGB(150, 90, 255), glow = true },
	},
}
-- vacation feature #4 (Dec 13, UNTESTED): the weekly Brain Storm (Services/BrainStormService.lua, Client/StormHud.lua).
-- Switched by Config.Features.BrainStorm (default OFF; the admin `feature` command flips it live).
Config.BrainStorm = {
	Starts = { { wday = 7, hour = 18, min = 0 } }, -- UTC. wday: 1 = Sunday … 7 = Saturday. Add a line for a 2nd slot.
	Minutes = 15,
	SoonMinutes = 60, -- the HUD pill shows a countdown only in the last hour (calm colours, no flashing)
	MeteorEveryFactor = 0.5, -- Config.Meteors.Every × this while the storm is on (double meteors)
	MeteorMaxFactor = 2, -- Config.Meteors.MaxMeteors × this
	BrainPos = Vector3.new(-45, 0.6, 10), -- open plaza ground (CHECK IN STUDIO: not on spawn, trees or a road)
	BoardPos = Vector3.new(-52, 8, -44), -- next to the town board row (z = -44)
	BoardFacing = Vector3.new(0, 0, 1),
	AtticCenter = Vector3.new(-9000, 2500, 9000), -- far off-map like the Inventions Lab
	TasksNeeded = 2, -- any 2 of the 3
	MeteorGoal = 3,
	JellyGoal = 5,
	SnackGoal = 3,
	JellyCooldown = 1.5,
	GainGame = "circuit", -- an existing Config.Minigames.Games key
	DoneCoins = 50,
	Prizes = { "storm_thunder", "storm_cloud", "storm_rainbowbolt", "storm_umbrella", "storm_hail", "storm_aurora" }, -- one per week, repeats
	StampsPerStorm = 1, -- 1 ⛈ stamp per storm you finish; 1 stamp = any OLD prize from the Storm Shelf
}
-- vacation feature #3 (Dec 13, UNTESTED): Bring a Brain Buddy (Services/BuddyService.lua, Client/Buddy.lua).
-- Free cosmetics and small capped coins only, never Robux. Enabled = false: no app, no rewards, no beams.
Config.Buddy = {
	Enabled = false,
	InviteMessageId = "", -- asset id of the Notification made in Creator Dashboard (empty = Roblox's default text)
	PromptsPer10Min = 5, -- invite prompts a player can open per 10 minutes (server counts)
	TogetherSeconds = 300, -- invited friend + inviter in the same server this long -> both get the Brain Buddies Cap
	ReferralCoins = 100, -- one-time, to the inviter, per friend who stays 5 min (shown in the app)
	MaxReferrals = 3, -- lifetime: only the first 3 friends pay coins
	LaunchWaitTries = 10, -- launch data can arrive late: check 10 times, 1 s apart
	Tick = 5, -- server loop (seconds)
	FriendTick = 300, -- every 5 min with real Roblox friends in the server...
	FriendCoins = 10, -- ...+10 coins per friend
	MaxFriendsCounted = 3, -- at most 3 friends count
	FriendCoinsPerDay = 150, -- daily cap on friend coins
	DayNeedsSeconds = 300, -- a "buddy day" = 5 min with a real friend on that UTC day
	DayRewards = { [1] = "buddy_cap", [3] = "buddy_trail", [7] = "buddy_gold" }, -- buddy days -> cosmetic
	Split = {
		Radius = 15, -- studs
		Check = 2, -- server checks pairs every 2 s
		NeedSeconds = 60, -- near each other this long for one spark
		GainPoints = 1, -- BrainService.gain points for the Gain player
		LosePoints = 1, -- BrainService.lose points for a human Lose player
		AnimalCoins = 20, -- animals get coins, never cells (a worm can't be pushed to 0)
		PerDay = 3, -- sparks per player per day
		PairCooldown = 600, -- the same two players: one spark per 10 min
	},
}
-- batch 4: both endings give the same coins (EndgameService.lua)
Config.Endgame = {
	Coins = 1000,
}
Config.Meteors = {
	Minute = 30, -- every hour at :30 (UTC)
	Minutes = 10, -- for 10 minutes
	Every = 2.5, -- a new meteor every few seconds
	MaxMeteors = 14,
	MeteorLife = 45,
	PlayerCooldown = 3,
	Coins = 8,
	GainPoints = 1.2,
	LosePoints = 1,
	BounceSpeed = 14,
	BounceSeconds = 4,
}
-- batch 4 (coordinator #10): the Inventions Lab, far outside town (ServerScriptService/Services/InventionLab.lua)
Config.InventionLab = {
	Center = Vector3.new(9000, 2500, -9000), -- nobody sees it from town
	Radius = 55, -- the exhibit ring
	Height = 34,
	Level = 2, -- minigame difficulty for building
	-- every invention has its OWN minigame (no repeats); skins in Content.Minigames.Skins.inv_<key>
	Games = {
		teleport = "circuit", space = "launch", fusion = "rhythm", hunger = "catch", water = "pipes", cure = "xray",
		translator = "clues", superconductor = "pattern", battery = "mop", climate = "sweep", robots = "robot", labfood = "order",
	},
	Colors = {
		teleport = Color3.fromRGB(170, 110, 255), space = Color3.fromRGB(255, 140, 60), fusion = Color3.fromRGB(255, 220, 80),
		hunger = Color3.fromRGB(240, 200, 90), water = Color3.fromRGB(80, 180, 255), cure = Color3.fromRGB(255, 110, 150),
		translator = Color3.fromRGB(120, 230, 160), superconductor = Color3.fromRGB(90, 230, 255), battery = Color3.fromRGB(120, 255, 120),
		climate = Color3.fromRGB(110, 210, 120), robots = Color3.fromRGB(200, 210, 230), labfood = Color3.fromRGB(255, 160, 110),
	},
}
-- batch 3: one clean style for floating town labels (Client/WorldLabels.lua)
-- Dec 13 (map/UI review item 10): "🏠 Back to town" return pads in the far-away places (Services/ReturnPad.lua)
Config.OffMap = {
	Cooldown = 3, -- seconds between uses (per player)
	HoldDuration = 0.3,
	PromptDistance = 10,
	PadSize = 6,
	PadColor = Color3.fromRGB(90, 230, 160),
}
Config.WorldLabels = {
	MaxDistance = 40, -- studs: labels only show when you're close
	NpcDistance = 30, -- townspeople's name tags
	MaxStuds = 9, -- the widest a label can be (in studs)
	MaxPixels = 180, -- the widest a pixel-sized label can be
	PillColor = Color3.fromRGB(18, 22, 34),
	PillTransparency = 0.2,
}
-- Dec 13 street life (docs/vacation/GEMINI_MAP_UI.md (a) items 2 and 4): people walking on the sidewalks
-- (client only, cheap blocky dummies) and extra street props (server, built once). Both OFF by default.
-- Distances along the roads are design studs (squeezed by Config.Map.Scale like the rest of the town).
Config.StreetLife = {
	Walkers = false, -- 7. people walking on the sidewalks (Client/StreetWalkers.lua)
	Props = false, -- 8. benches, bins, planters, vending machines, posters, bus stops (Services/StreetLife.lua)
	-- walkers
	WalkersMax = 8, -- normal detail
	WalkersLow = 3, -- Low detail (0 with Effects at 0 or Reduced Motion)
	UpdateRadius = 150, -- real studs: only walkers this close to the camera move; farther ones are moved near you
	SpawnMinDist = 45, -- real studs: a recycled walker appears at least this far from the camera
	Speed = { 4.5, 6.5 }, -- studs per second (random per walker)
	LaneOffset = 14.8, -- design studs from the road centre (sidewalk is 14..20; the street dressing stands at 19.5, so walk near the curb)
	LaneMinLength = 40, -- design studs: shorter sidewalk pieces get no walkers
	-- props
	PropOffset = 19.5, -- design studs from the road centre (the outer sidewalk edge, like Config.Map.Street.Offset)
	PropStep = 60, -- design studs between props (placed between the street lamps and the street dressing)
	PropFirst = 30, -- first prop this far from the road segment start (lamps sit at 0, 60, 120...; dressing at 15, 45...)
	PlazaStep = 18, -- design studs between props along the plaza edge
	PlazaEdge = 64, -- design studs from the plaza centre
	MaxProps = 150, -- budget
	BuildDelay = 8, -- seconds after the town is built (after WorldService.declutter), so the overlap check sees other props
	ClearRadius = 1.5, -- real studs of free space needed around a prop
	PromptClear = 8, -- real studs away from any ProximityPrompt
	DoorClear = 6, -- real studs beyond a building door's half-width
}

-- batch 3: the secret code that opens the castle path (8 moves within this many seconds)
Config.Konami = {
	Window = 5,
	Sequence = { "up", "up", "down", "down", "left", "right", "left", "right" },
	Torches = 7,
}
-- vacation checks: ready for Roblox "streaming" (phones only load the town near them; see
-- docs/vacation/STREAMING_PLAN.md). OFF by default. Enabled MUST match Workspace.StreamingEnabled in Studio.
Config.Streaming = {
	Enabled = false,
	TargetRadius = 512, -- studs: put the same numbers in Studio's Workspace properties
	MinRadius = 128,
	RequestTimeout = 5, -- seconds the server waits for the area to load before a teleport
	AtomicMaxParts = 400, -- a model with a prompt loads all at once, unless it is bigger than this
	Persistent = {}, -- names of Models every player always keeps loaded (folders can't be; teleports pre-load instead)
	SpotPrefixes = { "Station_", "Work_", "CrossroadsSpot" }, -- far parts whose positions are shared (guide arrow, sniff trail)
	RestyleDebounce = 2, -- seconds between client re-runs of the look-wide decorations when new parts load
}
Config.ElectionMinutes = 20 -- an election starts this often (update 1.2)
Config.ComebackMakeoverIQ = 145 -- Comeback players who reach this get Complete Makeover

---------------------------------------------------------------------
-- SAVING
---------------------------------------------------------------------
-- vacation checks: SMOOTH RESTYLE. When the brain look changes (join, brain thresholds, Low detail), the restyle
-- work (Styled parts, building tops, decor, auto textures, map assets) is spread over many frames with a small
-- time budget per frame, one job after another, instead of freezing a phone for ~1 s. A newer look cancels an
-- older one that is still running. OFF = exactly the old behaviour. See docs/vacation/SMOOTH_RESTYLE.md.
Config.SmoothRestyle = {
	Enabled = false, -- turn on to test in Studio (phone emulator + MicroProfiler)
	BudgetMs = 4, -- milliseconds of restyle work per frame on PC / tablet
	PhoneBudgetMs = 2, -- milliseconds per frame on phones (UI.isPhone)
	MapSyncPerFrame = 400, -- at most this many map asset parts per frame (on top of the time budget)
	NearFirstRadius = 250, -- studs: Styled parts this close to the camera are restyled first (0 = off)
	MapSyncPavementOnly = true, -- switching between two realistic looks only repaints the "Pavement" parts
	LowGraphicsChunk = true, -- Low detail's whole-world scan is spread over frames too
	ProbeWaitMax = 30, -- seconds: the auto Low detail FPS test waits at most this long for the restyle to finish
}
Config.DataStoreName = "BrainCellData_v1"
Config.AutosaveSeconds = 60

---------------------------------------------------------------------
-- SOUNDS AND MUSIC
-- Upload the sound files on create.roblox.com (Development Items -> Audio),
-- then paste each asset ID number here. 0 = silent.
---------------------------------------------------------------------
Config.Sounds = {
	GameShowJingle = 134821092416328,
	LibrarianChime = 107192966735092,
	CartoonBoing = 2772396665,
	KazooTune = 75314486373846,
	LevelUp = 112485797063762,
	SadTrombone = 116298781032555,
	AirHorn = 132844961288199,
	CavemanBonk = 132937320140224,
	BrainCellLost = 137041944943141,
	BrainCellGained = 135483737426662,
	NotificationPing = 136655923047274,
	DeathBoom = 99562772809114,
	BadgeSparkle = 94977733024164,
	RecordScratch = 112792997660073, -- 1.9.3: a real record scratch (it was the kazoo tune)
	-- 1.4
	Whoosh = 123796710194563, -- rocket launch, falling into the void
	TypeTick = 88442833509532, -- tutorial typewriter (very short, quiet click)
	ImportantSlam = 9120960025, -- tutorial "IMPORTANT" title slam (1.9.3: its own slam, it was the caveman bonk)
	-- 1.9.3 (user: "sounds keep getting reused")
	Click = 9083627113, -- every button tap (was the cartoon boing)
	Pop = 140323850218372,
	Wrong = 72577143736585,
	-- batch 3: rides and cutscenes (free Creator Store audio)
	BusEngine = 92511971514700,
	CarHorn = 124134291878251,
	GoofyHorn = 137100035389921,
	AirHiss = 7993386297,
	Poof = 101988252664265,
	SlideWhistle = 9119198140,
	Applause = 95683220257420,
	SecretChime = 96690073387037,
	Rumble = 9125392433,
	Fanfare = 125367748123159,
}
-- 1.9.3: several versions of the sounds you hear most; UI.sound picks a different one each time and
-- nudges the pitch a little, so nothing sounds exactly the same twice in a row. Free Creator Store audio,
-- original sounds only (no sounds ripped from other games).
Config.SoundVariants = {
	Click = { 9083627113, 102702078778790, 117649901456711 },
	CartoonBoing = { 2772396665, 132948338000932, 109359226723492, 6586979979 },
	BrainCellGained = { 135483737426662, 80977935658780, 1169806635, 116120982042508 },
	LevelUp = { 112485797063762, 99465753537158, 103516326607012, 4612374393 },
	NotificationPing = { 136655923047274, 106879573498735, 72264591133889 },
	BadgeSparkle = { 94977733024164, 4612374495 },
	Pop = { 140323850218372, 132948338000932, 6586979979 },
}
Config.SoundPitchJitter = 0.07 -- +/- this much playback speed on every sound (except typing ticks)

-- One music track per art style (from the Creator Store audio library).
Config.Music = {
	genius = 140492661889585, -- search "lofi" / "piano"
	smart = 138532500892337, -- search "calm" / "classical"
	average = 75248355463133, -- search "casual" / "happy"
	cashgrab = 135378670250070, -- search "hype" / "arcade"
	nonsense = 128349135892088, -- search "kazoo" / "silly"
}

---------------------------------------------------------------------
-- GAME PASSES (create them on the Creator Dashboard, paste the IDs)
---------------------------------------------------------------------
Config.GamePasses = {
	GoldenSkip = {
		id = 0,
		price = 75,
		path = "Lose",
		cellsLost = 1e9,
		name = "Golden Skip Button",
		desc = "Your skip button turns gold and goes cha-ching. Cosmetic.",
	},
	BuyBrain = {
		id = 0,
		price = 5,
		path = "Lose",
		cellsLost = 10e9,
		name = "BUY BRAIN 🧠🔥",
		desc = "Gives you a dunce cap. That's it. That's the pass.",
	},
	ExtraLoudDeath = {
		id = 0,
		price = 25,
		path = "Lose",
		cellsLost = 0,
		name = "Extra Loud Death",
		desc = "Even more sounds when you hit 0.",
	},
	VIPLibrary = {
		id = 0,
		price = 199,
		path = "Gain",
		cellsLost = 0,
		name = "VIP Library Card",
		desc = "A gold [VIP] tag by your name. (No extra brain cells: passes never buy brain cells.)", -- batch 2 #13: it used to sell +10% brain cells, which broke the Store's own promise
	},
	ExtraHints = {
		id = 0,
		price = 99,
		path = "Gain",
		cellsLost = 0,
		name = "Extra Hints",
		desc = "+2 hints per Skill Gate attempt. Still limited.",
	},
	-- Update 1.4. Only offered at IQ 160+ while NOBODY has invented Space Travel yet.
	-- Once anyone invents it, every player gets Astronaut free, so the pass disappears.
	AstronautEarly = {
		id = 0,
		price = 100,
		path = "Gain",
		cellsLost = 0,
		name = "Astronaut Early Access",
		desc = "Unlocks the Astronaut job right now, for every run. Heads up: once ANY player invents Space Travel, Astronaut becomes free for everyone.",
	},
	-- 1.8: Life Pack (create a 100-Robux pass called "Life Pack" on create.roblox.com and paste its ID here)
	LifePack = {
		id = 0,
		price = 100,
		path = "Any",
		cellsLost = 0,
		name = "Life Pack",
		desc = "Grow up from baby to grandparent: life stages, birthdays, the Crossroads Ceremony where you pick your path (age 8–20), + 5 new buildings only you can enter. The base game stays fully playable without it.",
	},
}

-- Update 1.4: Space and secrets
Config.Space = {
	SpaceGateCooldown = 12, -- 1.9.3 audit: seconds between Space Gate questions (it was farmable)
	AstronautIQ = 160,
	SmartestIQ = 200,
	MoonGravity = 35, -- normal Roblox gravity is 196.2
}
Config.Castle = {
	Steps = 6, -- lefts/rights in a row to reach the brick wall
	BoostMinutes = 30,
	RewardPoints = 40,
}

---------------------------------------------------------------------
-- UPDATE 1.5: REAL PLACES
---------------------------------------------------------------------
Config.Rooms = {
	LampSpacing = 22, -- 1.7.3: warm ceiling lamps, one per this many studs
	LampHeight = 12.5,
	LampBrightness = 1.4,
	LampRange = 20,
	SpotCooldown = 4, -- seconds between uses of the same room spot (per player)
	PromptDistance = 9, -- how close you must be to use a room spot
	SeatPromptDistance = 6,
	-- brain points for the small things to do in rooms
	Actions = {
		arcade = { path = "Lose", lose = 2 },
		plushie = { path = "Lose", lose = 1.5 },
		cereal = { path = "Lose", lose = 1 },
		sleep = { path = "Lose", lose = 1.5, humanOnly = true }, -- 1.6 school
		paper = { path = "Lose", lose = 1, embarrass = 5, humanOnly = true },
	},
	BoardPoints = { Lose = 0.5, Gain = 0.3 }, -- writing on a whiteboard
	FridgeOpenAngle = 110, -- degrees
	StandUpDelay = 0.25, -- seconds between standing up from a seat and being moved
}

-- 1.6 animal forms: body size, jump height and power per animal (walk speed is in Brain.lua stages).
Config.RoomPass = { -- Dec 13 (map review item 6): smaller, fuller rooms (Rooms.lua). OFF = rooms build exactly as before
	Enabled = false,
	Scale = 0.7, -- the room's own furniture groups are pulled this much toward the middle, and the inner walls start at this share of the building
	CeilingHeight = 14, -- studs from the floor to the new ceiling (the doorway is 13 high); raised by itself over anything taller
	ExtraDecor = true, -- posters, corner plants, a waiting corner (rug + 2 sofas + table) and a low partition
	MaxDecorParts = 25, -- per room
	ShellDelay = 3, -- seconds after the town is built before the inner walls go up (so every service has placed its stations)
	Margin = 3, -- studs kept clear between an inner wall and any prompt or seat
	MinHalfWidth = 12, -- never make a room narrower/shallower than this (half size, studs)
	WallThickness = 1,
	Skip = {}, -- building keys that keep their full size, e.g. { lab = true }
}

Config.Animals = {
	HumanJump = 7.2, -- normal jump height (studs)
	Jump = { dog = 8, fly = 16, bee = 16, mouse = 6, worm = 0, dead = 0, octopus = 4, tardigrade = 2, microbe = 0 },
	BodyScale = { dog = 1.1, fly = 0.75, bee = 0.9, mouse = 0.9, worm = 1, dead = 1 },
	Powers = { dog = "bark", fly = "buzz", bee = "buzz", worm = "dig" },
	PowerCooldown = 6, -- seconds
	BarkRadius = 40, -- studs
	BuzzUp = 55, -- upward push (studs per second)
}

-- 1.6 school (Lose path): the bell rings every BellEvery seconds for human Lose players.
Config.School = {
	FirstBellAfter = 600, -- seconds after joining (1.9.1 fun fixes: was 240, it interrupted the first minutes)
	BellEvery = 600,
	LateAfter = 90, -- seconds to reach the School before the truant officer comes
	ChaseSeconds = 30, -- survive this long and you escaped
	OfficerSpeed = 13, -- studs per second (a bit slower than you)
	OfficerStartDistance = 45,
	CatchDistance = 5,
	ClassSeconds = 60,
	CaughtEmbarrass = 10,
}

-- Unstuck button (1.5): takes you outside the building you're in, or to the nearest street.
Config.Unstuck = {
	Cooldown = 10, -- seconds
}

-- Conversation scenes (1.5). For every choice: { meter change, brain points }.
-- Brain points > 0 = gain brain cells, < 0 = lose brain cells (times BrainScale).
-- Endings: good if the meter ends >= GoodAt, bad if <= BadAt, otherwise mid.
-- Ending rewards: coins, gain, lose, path (gain on Gain / lose on Lose), stress, embarrass, idea, confetti.
Config.Conversations = {
	BrainScale = 0.6,
	GoodAt = 65,
	BadAt = 25,
	StartRadius = 14, -- you must be this close to the spot to start
	Cooldown = 3, -- seconds between conversations
	CoinRewardEvery = 600, -- 1.7.2: a scene pays coins at most once per 10 min (so talking never beats working)
	RepeatBrainFactor = 0.1, -- 1.7.3: repeating the same scene within that time gives 10% of the brain cells
	TypeSpeed = 38, -- letters per second
	SmartTypeSpeed = 60, -- smart players (IQ >= SmartIQ) read faster
	SmartIQ = 120,
	CameraTween = 0.55, -- seconds for each camera cut
	PauseAfterLine = 0.5, -- seconds after a line finishes
	OpenDelay = 0.9, -- seconds of the wide shot before the first line
	Scenes = {
		therapist = { meter = 50, allowFrozen = true,
			a = { { 15, 1 }, { -5, -1 }, { -10, 0 } }, b = { { 15, 1 }, { -10, -2 }, { 5, 0 } }, c = { { 20, 1 }, { 10, 0 }, { -10, -2 } },
			good = { stress = -45, embarrass = -30 }, mid = { stress = -15 }, bad = {} },
		doctorG = { meter = 50,
			a = { { 20, 2 }, { -25, -1 }, { -15, -1 } }, b = { { 25, 2 }, { -15, -1 }, { 5, 0 } }, c = { { 20, 1 }, { -20, 0 }, { -5, -1 } },
			good = { coins = 30 }, mid = { coins = 10 }, bad = { stress = 10 } },
		doctorL = { meter = 60,
			a = { { -5, -1 }, { -10, -2 }, { 5, 1 } }, b = { { -10, -2 }, { 10, 1 }, { -5, -1 } }, c = { { -15, -2 }, { 15, 2 }, { -5, -1 } },
			good = {}, mid = {}, bad = { lose = 2 } },
		courtL = { meter = 60,
			a = { { 15, 1 }, { -15, -2 }, { -10, -1 } }, b = { { 15, 1 }, { -15, -2 }, { -5, -1 } }, c = { { 15, 1 }, { -20, -2 }, { -10, -1 } },
			good = {}, mid = {}, bad = { embarrass = 35 } },
		courtG = { meter = 50,
			a = { { 30, 2 }, { -20, -1 }, { -10, -1 } }, b = { { 25, 2 }, { -25, -1 }, { -5, 0 } }, c = { { 25, 2 }, { -10, 0 }, { 5, 0 } },
			good = { coins = 40, gain = 2 }, mid = { coins = 10 }, bad = { stress = 15 } },
		debate = { meter = 50,
			a = { { 20, 2 }, { -10, -2 }, { 5, -1 } }, b = { { 20, 2 }, { -15, -1 }, { -5, -1 } }, c = { { 20, 1 }, { -10, -2 }, { 0, -1 } },
			good = { confetti = true }, mid = {}, bad = { embarrass = 20 } },
		journalistL = { meter = 40,
			a = { { 20, -2 }, { -15, 1 }, { 10, -1 } }, b = { { 15, -2 }, { -10, 2 }, { 5, -1 } }, c = { { 20, -2 }, { -15, 1 }, { 10, -1 } },
			good = { lose = 3 }, mid = { lose = 1 }, bad = {} },
		journalistG = { meter = 50,
			a = { { 25, 2 }, { -20, -1 }, { -15, -1 } }, b = { { 25, 2 }, { -15, -1 }, { -5, 0 } }, c = { { 25, 2 }, { -20, -1 }, { -5, 0 } },
			good = { coins = 30, gain = 1.5 }, mid = { coins = 10 }, bad = { stress = 10 } },
		election = { meter = 40,
			a = { { 20, 0 }, { -15, -1 }, { 10, 0 } }, b = { { 20, 1 }, { 5, -1 }, { -15, -1 } }, c = { { 20, 1 }, { -5, -1 }, { 15, 0 } },
			good = { confetti = true, path = 3 }, mid = {}, bad = {} },
		classroomL = { meter = 60, noAnimals = true, -- 1.6: no animals in school
			a = { { -15, -2 }, { 15, 2 }, { -10, -2 } }, b = { { -10, -2 }, { 15, 2 }, { -15, -1 } }, c = { { -10, -2 }, { 15, 2 }, { -15, -2 } },
			good = {}, mid = {}, bad = { lose = 2 } },
		classroomG = { meter = 50,
			a = { { 25, 1 }, { -10, 0 }, { -20, -1 } }, b = { { 25, 1 }, { -20, -2 }, { -10, 0 } }, c = { { 20, 1 }, { -15, 0 }, { 25, 1 } },
			good = { coins = 35, idea = 1 }, mid = { coins = 15 }, bad = { stress = 12 } },
		experiment = { meter = 40,
			a = { { 25, 1 }, { -15, -1 }, { -10, -2 } }, b = { { 25, 2 }, { -15, -1 }, { 0, 0 } }, c = { { 25, 2 }, { -10, -1 }, { -15, -2 } },
			good = { gain = 2, idea = 1 }, mid = { gain = 0.5 }, bad = {} },
	},
}

---------------------------------------------------------------------
-- FEATURE SWITCHES (Head Moderators can flip these live)
---------------------------------------------------------------------
Config.Features = {
	ReadingTests = true,
	Clickbait = true,
	StealA = true,
	Comments = true,
	Scroller = true,
	BrainTalks = true, -- 1.9 smart scroll (Gain)
	ServerBrain = false, -- vacation feature #5 (Dec 13, UNTESTED): one shared Smart vs Silly meter per server (ServerBrainService.lua). See Config.ServerBrain
	BrainStorm = false, -- vacation feature #4 (Dec 13, UNTESTED): the weekly Brain Storm (BrainStormService.lua). See Config.BrainStorm
	BrainrotRush = false, -- vacation feature #1 (Dec 13, UNTESTED): 30 s Brainrot Rush / Focus Rush rounds (RushService.lua). See Config.Rush
	Zones = true,
	Library = true,
	Theater = true,
	Gates = false, -- 1.9.3 (user): Skill Gates removed. Nothing caps your IQ now; the gate app, chip and Exam Hall stand are gone
	Jobs = true,
	Habits = true,
	Pets = true,
	Purchases = true,
}

---------------------------------------------------------------------
-- ADMIN COMMANDS
-- min = lowest rank level that can use it.
-- target = needs a selected player. self = can be used on yourself only below Head Moderator.
-- arg = what goes in the panel's text box.
---------------------------------------------------------------------
Config.Commands = {
	-- Tester (self only)
	setcells = { min = 1, cat = "Players", label = "Set Brain Cells", target = true, selfBelow = 3, arg = "number" },
	setpath = { min = 1, cat = "Players", label = "Set Path", target = true, selfBelow = 3, arg = "Lose / Gain" },
	resetme = { min = 1, cat = "Server", label = "Reset My Progress" },
	replaydeath = { min = 1, cat = "Server", label = "Replay Death Ending" },
	teleportme = { min = 1, cat = "Server", label = "Teleport Me", arg = "lobby / lose / gain" },
	debug = { min = 1, cat = "Server", label = "Debug Overlay" },
	bug = { min = 1, cat = "Server", label = "Report Bug", arg = "text" },
	refreshrank = { min = 0, cat = "Server", label = "Refresh My Rank" },

	-- Moderator
	kick = { min = 2, cat = "Players", label = "Kick", target = true, arg = "reason" },
	warn = { min = 2, cat = "Players", label = "Warn", target = true, arg = "reason" },
	mute = { min = 2, cat = "Players", label = "Mute", target = true },
	unmute = { min = 2, cat = "Players", label = "Unmute", target = true },
	ban = { min = 2, cat = "Players", label = "Ban", target = true, arg = "1d / 7d / 30d / perm" },
	tp = { min = 2, cat = "Players", label = "Go To Player", target = true },
	bring = { min = 2, cat = "Players", label = "Bring Player", target = true },
	freeze = { min = 2, cat = "Players", label = "Freeze", target = true },
	unfreeze = { min = 2, cat = "Players", label = "Unfreeze", target = true },
	viewstats = { min = 2, cat = "Players", label = "View Stats", target = true },
	smsg = { min = 2, cat = "Server", label = "Server Message", arg = "text" },
	secretanimals = { min = 2, cat = "Game", label = "Toggle Secret Animals" },
	rubberduck = { min = 2, cat = "Game", label = "Secret Invention: Rubber Duck" },
	schoolbell = { min = 1, cat = "Game", label = "🔔 Ring the School Bell (1.6)", target = true, selfBelow = 3 },
	golden = { min = 1, cat = "Game", label = "✨ Spawn a Golden Brain (1.9.1)", target = true, selfBelow = 3 },
	lifepack = { min = 4, cat = "Players", label = "👶 Give Life Pack (testing, owner only)", target = true },

	-- Head Moderator
	unban = { min = 3, cat = "Players", label = "Unban", arg = "user ID" },
	setrank = { min = 3, cat = "Players", label = "Set Rank", target = true, arg = "0-3" },
	givepass = { min = 3, cat = "Players", label = "Give Pass Perk", target = true, arg = "pass name" },
	lock = { min = 3, cat = "Server", label = "Lock Server" },
	unlock = { min = 3, cat = "Server", label = "Unlock Server" },
	shutdown = { min = 3, cat = "Server", label = "Shut Down This Server" },
	announce = { min = 3, cat = "Game", label = "Global Announcement", arg = "text" },
	feature = { min = 3, cat = "Game", label = "Toggle Feature", arg = "feature name" },
	liveconfig = { min = 3, cat = "Game", label = "Set Rate", arg = "GainRate 0.002" },
	election = { min = 3, cat = "Game", label = "🗳 Start Election Now" },
	givemachine = { min = 3, cat = "Game", label = "🛠 Invent a Machine", target = true, arg = "teleporter / jetpack / bouncepad" },
	invent = { min = 3, cat = "Game", label = "🔬 Global Invention Hour", arg = "teleport / space / fusion / robots / …" },
	quiz = { min = 3, cat = "Fun", label = "❓ Server Quiz" },

	-- More player tools
	pm = { min = 2, cat = "Players", label = "Private Message", target = true, arg = "text" },
	spectate = { min = 2, cat = "Players", label = "Spectate", target = true },
	unspectate = { min = 2, cat = "Players", label = "Stop Spectating" },
	jail = { min = 2, cat = "Players", label = "Jail (cage)", target = true },
	unjail = { min = 2, cat = "Players", label = "Unjail", target = true },
	respawn = { min = 2, cat = "Players", label = "Respawn", target = true },
	clearjunk = { min = 2, cat = "Server", label = "Clear Rain / Junk" },
	speed = { min = 3, cat = "Players", label = "Set Walk Speed", target = true, arg = "number (16 = normal)" },
	jump = { min = 3, cat = "Players", label = "Set Jump Power", target = true, arg = "number (50 = normal)" },
	size = { min = 3, cat = "Players", label = "Set Size", target = true, arg = "0.3 – 3" },
	coins = { min = 3, cat = "Players", label = "Give Coins", target = true, arg = "number" },
	stress = { min = 3, cat = "Players", label = "Set Stress", target = true, arg = "0 – 100" },
	embarrass = { min = 3, cat = "Players", label = "Set Embarrassment", target = true, arg = "0 – 100" },
	givegadget = { min = 3, cat = "Players", label = "Give Secret Invention", target = true, arg = "duck / coffee / pigeons / rain / boots / remote / goggles / rewind / robot" },
	skipgate = { min = 3, cat = "Players", label = "Pass Next Skill Gate", target = true },
	passallgates = { min = 1, cat = "Players", label = "🧪 Pass ALL Skill Gates", target = true, selfBelow = 3 }, -- 1.8.9 test command
	resetgates = { min = 1, cat = "Players", label = "🧪 Un-pass all Skill Gates", target = true, selfBelow = 3 }, -- morning test: see a gate again
	setiq = { min = 1, cat = "Players", label = "🧪 Set IQ", target = true, selfBelow = 3, arg = "IQ number" }, -- 1.8.9 test command
	-- 1.9 test commands: testers on themselves only (selfBelow = 3), Head Mod+ on others
	lifestage = { min = 1, cat = "Players", label = "🧪 Set Life Stage", target = true, selfBelow = 3, arg = "baby / kinder / kid / teen / adult / grandparent" },
	promote = { min = 1, cat = "Players", label = "🧪 Promote (career +1)", target = true, selfBelow = 3 },
	unlockinventions = { min = 1, cat = "Players", label = "🧪 Unlock all inventions", target = true, selfBelow = 3 },
	timeofday = { min = 1, cat = "Players", label = "🧪 Time of day", target = true, selfBelow = 3, arg = "hour 0-24 (empty = normal)" },
	testweather = { min = 1, cat = "Players", label = "🧪 Weather (my screen)", target = true, selfBelow = 3, arg = "rain / snow / storm" },
	meteors = { min = 3, cat = "Server", label = "🌠 Meteor Shower now" }, -- batch 4
	freespin = { min = 1, cat = "Players", label = "🧪 Free Daily Spin again", target = true, selfBelow = 3 }, -- batch 4
	teleportto = { min = 1, cat = "Players", label = "🧪 Teleport to place", target = true, selfBelow = 3, arg = "place key (empty = list)" },
	fps = { min = 1, cat = "Players", label = "🧪 FPS overlay", target = true, selfBelow = 3 },
	becomeanimal = { min = 1, cat = "Players", label = "🧪 Become an animal", target = true, selfBelow = 3, arg = "dog / octopus / mouse / bee / fly / worm / human" },
	eventinvite = { min = 1, cat = "Players", label = "🧪 Life event invite", target = true, selfBelow = 3, arg = "surprise / grandma / graduation / moving / pet / blackout (empty = random)" },
	crossroads = { min = 1, cat = "Players", label = "🧪 Replay Genius pop-up", target = true, selfBelow = 3 },
	sweep = { min = 1, cat = "Players", label = "🧪 Bug sweep (opens every screen)", target = true, selfBelow = 3 }, -- 1.9.4
	resettutorial = { min = 3, cat = "Players", label = "Reset Tutorial", target = true },
	buddyfake = { min = 1, cat = "Players", label = "🧪 Buddy: pretend I invited them", target = true }, -- vacation feature #3 (target was "invited" by you)
	buddyfriend = { min = 1, cat = "Players", label = "🧪 Buddy: fake friends (this server)", target = true }, -- vacation feature #3 (Studio test players aren't Roblox friends)
	buddyreset = { min = 1, cat = "Players", label = "🧪 Buddy: reset", target = true, selfBelow = 3 }, -- vacation feature #3
	sbset = { min = 3, cat = "Server", label = "🌀 Server Brain: set meter", arg = "-100 … 100" }, -- vacation feature #5
	sbgenius = { min = 3, cat = "Server", label = "🌀 Server Brain: Genius Hour now" },
	sbstorm = { min = 3, cat = "Server", label = "🌀 Server Brain: Brainrot Storm now" },
	sbend = { min = 3, cat = "Server", label = "🌀 Server Brain: end event + no cooldown" },
	stormnow = { min = 3, cat = "Server", label = "⛈ Brain Storm now (this server, 15 min)" }, -- vacation feature #4
	stormstop = { min = 3, cat = "Server", label = "⛈ Stop the Brain Storm" },
	stormweek = { min = 1, cat = "Server", label = "⛈ Storm week / prize / next start" },
	stormreset = { min = 1, cat = "Players", label = "🧪 Storm: reset my storm data", target = true, selfBelow = 3 },
	rushreset = { min = 1, cat = "Players", label = "Reset Rush Rounds", target = true, selfBelow = 3 }, -- vacation feature #1: clears today's Rush count + rest card
	bringall = { min = 3, cat = "Server", label = "Bring Everyone" },
	muteall = { min = 3, cat = "Server", label = "Mute Everyone (not staff)" },
	unmuteall = { min = 3, cat = "Server", label = "Unmute Everyone" },
	logs = { min = 3, cat = "Logs", label = "Refresh Logs" },

	-- Fun (Head Moderator and Owner)
	brainrain = { min = 3, cat = "Fun", label = "🧠 Brain Rain" },
	chicken = { min = 3, cat = "Fun", label = "🐔 Rubber Chicken" },
	laugh = { min = 3, cat = "Fun", label = "😂 Everyone Laughs" },
	narrator = { min = 3, cat = "Fun", label = "🎤 Dr. Wrinkles Says", arg = "text" },
	weather = { min = 3, cat = "Fun", label = "🌦 Weather", arg = "sun / rain / duckstorm" },
	bighead = { min = 3, cat = "Fun", label = "🎈 Big Head", target = true },
	crayon = { min = 3, cat = "Fun", label = "🖍 Crayon Avatar", target = true },
	kazoo = { min = 3, cat = "Fun", label = "🎺 Kazoo Mode" },
	confetti = { min = 3, cat = "Fun", label = "🎉 Confetti" },
	gravity = { min = 3, cat = "Fun", label = "🪐 Gravity", arg = "low / normal / high" },
	swapdoors = { min = 3, cat = "Fun", label = "🚪 Swap Door Signs" },

	-- Owner only
	shutdownall = { min = 4, cat = "Server", label = "Shut Down ALL Servers" },
	wipedata = { min = 4, cat = "Players", label = "Delete Player Data", arg = "user ID" },
	killswitch = { min = 4, cat = "Game", label = "Pause Purchases" },
}

-- Longest ban each level may give (seconds). -1 = permanent allowed.
Config.BanLimits = {
	[2] = 86400, -- Moderator: up to 1 day
	[3] = -1, -- Head Moderator: any, including permanent
	[4] = -1, -- Owner
}

-- Highest rank each level may hand out with setrank.
Config.RankGiveLimit = {
	[3] = 2, -- Head Moderator can give Tester and Moderator
	[4] = 3, -- Owner can give up to Head Moderator
}

---------------------------------------------------------------------
-- 1.7: Brain-scaled UI, life systems and map (see docs/Brain scaled UI and map design.md)
---------------------------------------------------------------------
Config.UI = {
	-- 1.9.1 pop-up style by brain level (UI.popupStyle): neon below this many cells on the Lose path,
	-- glass from GlassIQ, the clean dark card from CleanCardIQ (Gain); storybook otherwise
	NeonBelowCells = 45e9,
	PhoneButtonY = 0.42, -- 1.9.1: the 📱 Phone button on the right edge, this far down the screen (above the jump button)
	GlassIQ = 100,
	CleanCardIQ = 135,
	BigDeltaShare = 0.02, -- 1.7.3: a brain change this big (share of your cells) gets the big centre counter
	MinDeviceScale = 0.7, -- the whole HUD never shrinks below this on small phones
	PhoneShortSide = 500, -- a screen whose short side is under this many pixels counts as a phone
	AutoLowFps = 32, -- 1.8.2: if a phone averages under this many FPS at the start, Low detail switches on by itself
	AutoLowProbeSeconds = 12, -- how long it measures (after the town has loaded)
	AutoLowDelay = 8, -- seconds to wait before measuring
	MinPhoneText = 12, -- smallest text size on phones, in mockup pixels (batch 2 rebuild: it was 14 divided by the device scale, which blew every 12 px mockup label up to 15-20 px)
	MinTouchReal = 40, -- (user Dec 3: "a bit bigger on small phones only") a button is never under this many REAL pixels on screen
	MinTouch = 44, -- smallest tappable button, in mockup pixels (batch 2 rebuild: no longer divided by the device scale, which made GO 65 px instead of the mockup 46)
	MaxDeviceScale = 1, -- 1.8.1: the UI stops growing on big screens (1.35 looked huge on PC)
	HudMaxButtons = 4, -- 1.8.1 UI review: activity buttons on screen (the rest go in "➕ More")
	HudPassButtons = false, -- 1.8.1 UI review: pass buttons only in the 🛒 Shop, not on the HUD
	ToastSeconds = 2.5, -- how long a notification stays (1.9.3: was 3)
	IconLoadSeconds = 10, -- 1.9.3: an icon that is on screen this long without drawing shows its emoji instead
	HotbarLift = 80, -- 1.9.3: with gadgets, the stress bar sits this many px above the bottom edge when the Roblox hotbar (gadgets) is showing
	CalmStartSeconds = 10, -- 1.9.3 harsh review #2: after joining, only the brain card, the goal and the phone show this long
	ToastHoldMax = 30, -- 1.9.3: server news waits at most this long for a pop-up or scene to close
	MaxToasts = 1, -- at most this many at once (the oldest goes) (1.9.3: one small card in the gap above the Phone button; was 3)
	-- routine news hidden by Settings → Fewer notifications (on by default); matched in lower case
	ToastLowValue = { "interest", "bills paid", "bills skipped", "you already talked", "the next bus comes in", "give it " },
	LandscapePhoneAspect = 1.6, -- 1.8.7 phone pass: the in-game phone is wide on a sideways phone screen, so apps and buttons fit without scrolling
	ModalPhone = Vector2.new(0.62, 0.82), -- batch 2 #4: about 65% of a phone screen at most (was 0.8 x 0.88); content scrolls
	IconTile = Color3.fromRGB(244, 246, 251), -- batch 2: the light tile behind every icon (user picked option A)
	IconTile2 = Color3.fromRGB(214, 221, 235), -- its bottom colour (a soft gradient gives a little depth)
	BrainLineIcon = 126338540718166, -- batch 2 rebuild: the white line brain in the player card tile (tools/png_white/brainline.png, decal 138078044406678)
	DesignSize = Vector2.new(844, 390), -- batch 2 rebuild: exactly the mockup screen (was 790x370 = everything 7% too big); 1.9.6: the screen size the UI is drawn for at scale 1 (the mockups: a phone held sideways)
	ModalUserWindow = 2, -- batch 2 #4: a pop-up opened this many seconds after a tap/click/key replaces the open one; later = it waits in line
	-- (old note) 1.8.9 (user: menus did not fit phones): pop-ups use this share of a phone screen (0.68 x 0.74 squeezed their content)
	ModalPC = Vector2.new(0.5, 0.62), -- and of a PC screen
	ModalMax = Vector2.new(520, 440), -- pixels, before the device scale
	-- 1.9 phone = main menu (docs/reference/phone_target.jpg): a tall phone on the right of the screen
	PhoneAspect = 0.58, -- width / height of the in-game phone (always tall). 1.9.6 (user: "make the phone a bit bigger"): was 0.5
	PhoneHeight = 0.92, -- share of the screen height
	PhoneColumns = 3, -- app icons per row (a label under every icon)
	PhoneDock = { "items", "map", "settings" }, -- apps in the dock at the bottom (in this order)
	-- 1.9.3 (user: too many apps, important ones must not need scrolling): the home screen shows these first
	-- (the first PhoneHomeSlots that you have), then a More tile with everything else. Settings is always on it.
	PhoneHomeSlots = 8,
	-- 1.9.3 (user: "the phone only for important apps you use regularly; places you walk to"): the ONLY apps
	-- the phone shows (when unlocked). Library, Jack B, Jobs, Projects, Space, Coffee, Nap, Pigeons, Town, the
	-- newsstand, café and arcade are places in town; Store, Items and Vs Mode are on the left rail.
	-- batch 2 #6: Store, Items and Vs Mode moved from the left rail into the phone (on screen stay only the
	-- Phone, Quick Play and 🆘). Vs Mode shows only once one of its roles is open to you (#10).
	PhoneApps = {
		Gain = { "road", "spin", "map", "quests", "buddies", "work", "shop", "items", "braintalks", "bank", "events", "genius", "together", "home", "camera", "badges", "settings" }, -- 1.9.4 (user): Hoppr merged into Bus, Shifts into Work; batch 4: + Brain Road
		Lose = { "road", "spin", "map", "quests", "buddies", "scroller", "clickbait", "comments", "shop", "items", "jokejobs", "events", "together", "home", "camera", "badges", "settings" }, -- 1.9.6 (user): + ClickNews and Comments; batch 4: + Brain Road
	},
	PhoneFirst = {
		Gain = { "road", "spin", "map", "quests", "work", "shop", "items", "braintalks", "bank", "events", "genius", "together", "home", "camera" },
		Lose = { "road", "spin", "scroller", "clickbait", "comments", "map", "quests", "shop", "items", "jokejobs", "events", "together", "home", "camera" }, -- 1.9.6: the three dumb apps first
	},
	PhoneDim = 0.75, -- the phone dims the world only lightly (pop-ups use ModalDim)
	ModalDim = 0.45, -- full-screen dim behind every pop-up (covers the top bar too)
	BubbleSeconds = 6, -- the NPC speech bubble hides itself after this many seconds
	SettingsTabs = { "sound", "graphics", "controls", "notifications", "gameplay", "info", "help", "danger" },
}

-- UI pass (Dec 13, from Gemini's UI review in docs/vacation/GEMINI_MAP_UI.md (b)). Sizes are mockup pixels
-- (the 844x390 design screen); the device scale is applied on top. Set a switch to false to get the old behaviour.
Config.UIPass = {
	-- 1: on touch screens the phone stands between the thumbstick and the jump button (it sat on the jump button)
	PhoneAvoidControls = true,
	ReserveLeft = 230, -- kept free for the thumbstick (bottom-left)
	ReserveRight = 180, -- kept free for the jump button (bottom-right); the real jump button is measured when found
	ReserveGap = 8, -- extra space between the phone and those zones
	PhoneMinHeight = 0.62, -- the phone never shrinks below this share of the screen height to fit the gap
	-- 2: the player card, goal line, objective, Quick Play column and stress bar hide while the phone, a pop-up or a
	-- minigame is open, and come back when it closes
	HideHudBehindMenus = true,
	HudShowDelay = 0.25, -- seconds with nothing open before the HUD comes back (no flicker between two pop-ups)
	-- 4: the goal line drops the distance ("3554 m") and the ground arrows when you are off the town map
	HideGoalDistanceOffMap = true,
	OffMapStuds = 1500, -- farther than this from the goal = off the map (Inventions Lab, Moon, castle)
	OffMapAboveY = 500, -- or higher than this (homes, space)
	-- 5: the "Brainville Times" papers in the World's Smartest scene: small, to one side, one at a time, with an X
	SmallNewspaper = true,
	NewspaperScale = 0.34, -- share of the screen (was 0.62, dead centre)
	NewspaperX = 0.68, -- where it sits across the screen (0.5 = centre): upper right, clear of the jump button
	NewspaperY = 0.3,
	-- 9: photo mode buttons
	PhotoButtonH = 56,
	PhotoStickerSize = 56,
	PhotoBarTopOnTouch = true, -- on touch screens the button bar sits at the top (the bottom has the thumbstick and jump)
	-- 11: the 3D look from the review (darker lip under the block, lit from above, 2 px darker outline, highlight
	-- band, the block sinks when pressed). Strong3D also gives the glass and fancy looks their 3D blocks.
	Strong3D = true,
	Strong3DLooks = { toy = true, cashgrab = true, glass = true, fancy = true }, -- (washed stays flat: really dumb look)
	PressDepth = 3, -- pixels the face sinks into its lip while pressed
	MaxButtonHPhone = 60, -- buttons are never taller than this on phones (0 = no cap). Some were 70-110.
	PhoneHomeSize = Vector2.new(140, 48), -- the phone's Home button (was 170x56)
	RoadGoSize = Vector2.new(84, 44), -- the GO button on a Brain Road card (was 96x44 and crowded the progress bar)
}

-- Which phone you get. IQ only matters on the Gain path; the Lose path always gets the toy phone.
Config.PhoneTiers = {
	CozyIQ = 95, -- clean 3x3 phone
	RealIQ = 120, -- full phone OS: status bar, swipe pages, Hoppr, Brain Bank, Shifts
}

Config.Life = {
	Ride = { -- Hoppr ride-hail (every ride is paid with coins you earn in-game, never Robux)
		BaseFare = 4,
		PerHundredStuds = 3,
		BusyMultiplier = 1.5, -- busy hours: shown BEFORE you confirm, never random
		BusyEverySeconds = 600, -- busy for the first 2 minutes of every 10 minutes
		BusyLengthSeconds = 120,
		EtaMin = 3, -- seconds until the car arrives
		EtaMax = 7,
		RideSeconds = 3, -- the short ride scene
		Cooldown = 4,
		MaxFriends = 3, -- 1.7.3: group rides: up to 3 friends can join one Hoppr ride
		GroupRadius = 20, -- studs: friends this close to the booker get an invite
	},
	Shift = {
		EverySeconds = 300, -- a shift starts every 5 minutes (on the real clock)
		GraceSeconds = 60, -- clock in up to 60 s after the start and you're on time
		OnTimeBonus = 15, -- coins, paid on your payslip
		MinShiftSeconds = 60, -- clock out after at least 1 minute for a payslip
		BonusMinTasks = 1, -- the on-time bonus needs at least this many tasks done on the shift
		WagesNeedShift = true, -- per-minute wages are only paid while clocked in AND at the workplace
	},
	Bank = {
		SavingsRatePercent = 0.5, -- fixed and shown: +0.5% of the LOWEST savings balance since the last tick...
		InterestEverySeconds = 600, -- ...every 10 minutes you're online
		MaxInterestPerTick = 25, -- so saving never beats working (best job pays 20/min)
		MaxMove = 1e9, -- biggest single save or take (anything bigger is refused)
		Bill = 10, -- "harder life" only (opt-in): a small bill every interest tick, never goes below 0
	},
}

Config.LoseFX = {
	AdEverySeconds = 150, -- 1.9.1 fun fixes: was 75 -- silly fake ads (jokes only, never real purchases) on the Lose path
	AdMinCells = 0, -- ads stop while you're an animal (no reading)
	LagSeconds = 0.25, -- "brain lag" before a phone app opens at full intensity
	WarnSeconds = 1.2, -- the "uh oh…" warning shows this long before an effect
	ScrambleBelowCells = 45e9, -- app labels scramble below this (icons always stay right)
}

Config.Map = {
	LandmarkHeight = 70, -- the Brain Tower in the plaza, seen from every street
	Scale = 0.85, -- 1.8.8: the town is designed at full size and squeezed sideways by this (was 0.55: roads and buildings looked tiny next to players)
	CarSpacing = 55, -- design studs between parked cars (no more cars inside each other)
	TrailSeconds = 20, -- animal smell trail lasts this long
	SmallDecorSize = 2, -- parts this small (every side) lose shadows and collision (phone speed)
	NoShadowSize = 4, -- parts this small lose shadows
	-- Lighting per look. Roblox only lets Studio change Lighting.LightingStyle (scripts get
	-- "lacking capability PluginOrOpenCloud"), so the low-brain looks get their soft feel from
	-- these instead (soft = cute/cash-grab/cozy/nonsense, sharp = realistic/fancy/future).
	GrassColor = Color3.fromRGB(88, 148, 60), -- 1.8.1: natural green (the brighter one looked neon under the cash-grab colour boost)
	EdgeWallHeight = 120, -- 1.7.4: invisible walls at the edge of the ground
	-- 1.8 River City (design coordinates, like every other position here): a river splits Lose (west) from Gain (east)
	River = { X = -145, Width = 60, Depth = 6, Bridges = { -250, 250 }, Boats = { -160, 150 } },
	Park = { X1 = 20, X2 = 180, Z1 = 220, Z2 = 380 }, -- stays green (design studs)
	-- 1.8: decorative closed shops (Lose side) and houses (Gain side) that fill free street slots
	CashGrabRow = { X = -390, Z = -28, Step = 20 }, -- 1.9.1: cash-grab stands in front of the Brainrot Mall (design studs)
	FillerWeights = { House1 = 4, House2 = 2, House3 = 1, Shop1 = 1 }, -- 1.9.1 real filler buildings: how often each model is picked
	FillerCodeShare = { House = 0.4, Shop = 0.3 }, -- share of lots that keep the code-built building (pitched roofs, flower boxes) for variety
	Fill = {
		Edge = 470, -- stay inside the edge wall
		StepX = 58, -- leaves ~26-stud walkable alleys between buildings
		StepZ = 54,
		W = 32, -- footprint (design studs)
		D = 28,
		Margin = 6,
		PlazaClear = 110,
		RoadsX = { 0, -200, 200 }, -- north–south roads
		RoadsZ = { 0 }, -- west–east roads
		RoadClear = 26,
		Max = 110,
		LoseColors = { Color3.fromRGB(255, 200, 230), Color3.fromRGB(200, 240, 255), Color3.fromRGB(255, 240, 170), Color3.fromRGB(220, 200, 255), Color3.fromRGB(200, 255, 210) },
		GainColors = { Color3.fromRGB(240, 220, 190), Color3.fromRGB(200, 225, 240), Color3.fromRGB(240, 200, 200), Color3.fromRGB(210, 235, 200) },
		LoseSigns = { "🍭 CANDY", "🎈 TOYS", "🍟 SNACKS", "🕹 GAMES", "🧢 MERCH", "🍦 ICE CREAM", "📼 VIDEOS", "🎁 GIFTS" },
	},
	-- 1.8.2: street dressing (like docs/style_options/style5_street.png): along every sidewalk, in turn,
	-- a globe lamp, a planter, a bench and a tree; bunting across Main Street; pitched roofs, flower boxes, striped awnings
	Street = {
		Step = 30, -- design studs between street items
		Offset = 19.5, -- from the road centre to the outer sidewalk edge
		Max = 240, -- street items in total (phone speed)
		SkipPlaza = 75, -- keep the plaza crossing clear
		BuntingEvery = 2, -- one bunting line every N steps on Main Street
		BuntingFlags = 6,
		GableRise = 7, -- pitched house roofs, this tall
		FlowerColors = { Color3.fromRGB(230, 70, 90), Color3.fromRGB(250, 200, 60), Color3.fromRGB(240, 130, 200), Color3.fromRGB(250, 250, 250) },
		BuntingColors = { Color3.fromRGB(220, 60, 60), Color3.fromRGB(60, 140, 220), Color3.fromRGB(250, 200, 50), Color3.fromRGB(70, 170, 90) },
		Planter = Color3.fromRGB(140, 95, 60),
		Lamp = Color3.fromRGB(40, 40, 45),
		Globe = Color3.fromRGB(255, 244, 215),
		Stripe = Color3.fromRGB(250, 250, 245),
	},
	-- one place for the town's base colours and materials, so the chosen visual style can be swapped in quickly
	Style = {
		Water = Color3.fromRGB(70, 150, 210),
		Pavement = Color3.fromRGB(214, 206, 192), -- warm light concrete (neutral until a visual style is picked)
		PavementMaterial = Enum.Material.Concrete,
		Grass = Color3.fromRGB(96, 160, 66), -- park and river banks
		RiverBank = 12, -- grass strip on each side of the river (design studs)
		Bridge = Color3.fromRGB(150, 110, 75),
		BridgeMaterial = Enum.Material.WoodPlanks,
		Railing = Color3.fromRGB(235, 235, 240),
		Boat = Color3.fromRGB(240, 240, 245),
		BoatTrim = Color3.fromRGB(220, 60, 60),
	},
	-- where each Lose-side place stands now (west of the river, in clean rows)
	LoseLayout = {
		Mall = Vector3.new(-320, 0.6, -100),
		Diner = Vector3.new(-260, 0.6, 100),
		Wall = Vector3.new(-330, 0, 230),
		Slime = Vector3.new(-250, 0.6, 300),
		Trampoline = Vector3.new(-330, 0.6, -330),
		Fortune = Vector3.new(-250, 0.6, -230),
		Party = Vector3.new(-400, 0.6, -230),
		Kindergarten = Vector3.new(-250, 0.6, 410),
		Daycare = Vector3.new(-330, 0.6, 410),
		Retirement = Vector3.new(-410, 0.6, 410),
		ToyStore = Vector3.new(-410, 0.6, 300),
		Supermarket = Vector3.new(430, 0.6, 300), -- a Gain job, so it moved to the Gain side (east column; the park is at 100,300)
	},
	-- 1.8.1: the fake city beyond the edge (unreachable, no collision, no shadows)
	Skyline = {
		Depth = 700, -- how far the fake ground goes past the edge
		Ground = Color3.fromRGB(88, 148, 60),
		Roof = Color3.fromRGB(110, 60, 50),
		Rings = {
			{ at = 30, spacing = 22, minH = 10, maxH = 18, minW = 14, maxW = 20, roofs = true, colors = { Color3.fromRGB(235, 220, 195), Color3.fromRGB(205, 225, 240), Color3.fromRGB(240, 205, 200), Color3.fromRGB(215, 235, 205) } },
			{ at = 110, spacing = 34, minH = 40, maxH = 90, minW = 20, maxW = 34, windows = true, colors = { Color3.fromRGB(170, 180, 195), Color3.fromRGB(150, 165, 185), Color3.fromRGB(190, 190, 200) } },
			{ at = 260, spacing = 60, minH = 120, maxH = 240, minW = 30, maxW = 50, windows = true, colors = { Color3.fromRGB(165, 180, 205), Color3.fromRGB(180, 195, 215) } },
			-- 1.9: a taller downtown far behind (the "big city" look)
			{ at = 420, spacing = 75, minH = 200, maxH = 380, minW = 40, maxW = 60, windows = true, colors = { Color3.fromRGB(150, 165, 190), Color3.fromRGB(175, 185, 205), Color3.fromRGB(135, 150, 175) } },
		},
		-- 1.9: lit windows on the towers (bands on the side facing town): glass by day, warm light at night
		Windows = { FirstAt = 10, Gap = 14, MaxRows = 8, Skip = 0.35, Height = 3, Day = Color3.fromRGB(90, 110, 140), Night = Color3.fromRGB(255, 215, 140) },
		-- 1.9: green hills at the very back (big half-buried balls)
		Hills = { at = 640, spacing = 150, minD = 260, maxD = 420, minTop = 40, maxTop = 110, colors = { Color3.fromRGB(95, 150, 70), Color3.fromRGB(80, 135, 65), Color3.fromRGB(110, 160, 80) } },
		-- 1.9: a distant raised highway ring between the towers, with lamps that glow at night
		Highway = { at = 190, y = 24, width = 24, pillarEvery = 60, lampEvery = 60, road = Color3.fromRGB(70, 70, 75), side = Color3.fromRGB(190, 190, 185) },
	},
	-- 1.8.1: "Realistic Clear Skies" (free Creator Store asset 11219565245): only its image IDs are used
	Sky = {
		Side = "rbxassetid://91458024",
		Up = "rbxassetid://91458002",
		Down = "rbxassetid://91457980",
		Stars = 1500,
	},
	SoftLight = { ShadowSoftness = 0.9, EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.15 },
	SharpLight = { ShadowSoftness = 0.2, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1 },
}

-- 1.9: the art style per brain level (CLAUDE.md "Art style", pictures in docs/style_options/).
-- ONE central table: Style.lua reads it for every part, sign, decor and light. Same map, only looks change.
-- Each role: M = material (nil keeps the part's own), P = palette (picked per part so streets vary),
-- A = how far the part's own colour moves to the palette colour (0..1).
local MAT = Enum.Material
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
Config.Styles = {
	-- who gets which style
	GainTextured = 100, -- Gain IQ from here: style 2
	GainRealistic = 135, -- Gain IQ from here: the modern realistic city (batch 3: neutral, not warm)
	GainFuture = 200, -- Gain IQ from here: futuristic accents
	LoseToonBelow = 84e9, -- Lose cells below this: style 4 (toon)
	LowPolyBelow = 45e9, -- cells below this (Lose, Comeback start, animals): style 6
	OutlineBuildings = 24, -- toon outlines on the nearest buildings (Roblox shows at most 31 Highlights)
	OutlineEvery = 1, -- seconds between "which buildings are nearest" checks
	List = {
		-- batch 3 (user, Dec 4: "more realistic, no warm colours"): the regular and smart looks are a real,
		-- neutral town now. Key names stay the same (storybook = regular, textured = smart, realistic = smart+,
		-- future = genius) so nothing else has to change.
		-- Regular (lobby, start, IQ ~80-100): an ordinary real town: asphalt, grey brick, plaster, slate roofs
		storybook = {
			road = { M = MAT.Asphalt, P = { rgb(68, 68, 72) }, A = 0.9 },
			sidewalk = { M = MAT.Pavement, P = { rgb(150, 150, 148) }, A = 0.9 },
			wall = { M = MAT.Brick, P = { rgb(122, 110, 104), rgb(168, 166, 160), rgb(118, 124, 132), rgb(150, 144, 134) }, A = 1, plasterEvery = 2 },
			roof = { M = MAT.Slate, P = { rgb(78, 80, 88), rgb(95, 96, 102), rgb(64, 66, 72) }, A = 1 },
			trim = { M = MAT.Concrete, P = { rgb(196, 196, 194) }, A = 0.7 },
			accent = { M = nil, P = { rgb(55, 72, 96), rgb(62, 88, 72), rgb(90, 90, 96) }, A = 0.6 },
			floor = { M = nil, P = { rgb(200, 200, 198) }, A = 0.35 },
			leaves = { M = MAT.LeafyGrass, P = { rgb(78, 120, 66), rgb(92, 132, 74) }, A = 0.6 },
			trunk = { M = MAT.Wood, P = { rgb(92, 76, 64) }, A = 0.6 },
			desaturate = 0,
			sign = { font = Enum.Font.GothamBold, color = rgb(255, 255, 255), stroke = rgb(20, 24, 30), strokeT = 0.3 },
			decor = "planters",
			light = { clock = 14, brightness = 2.5, ambient = rgb(118, 120, 126), density = 0.22, haze = 0.35, sat = 0.04, contrast = 0.1, tint = rgb(252, 253, 255), sharp = true },
		},
		-- Smart (Gain, IQ ~100-135): a cleaner real city: concrete, render, dark roofs
		textured = {
			road = { M = MAT.Asphalt, P = { rgb(62, 62, 66) }, A = 0.8 },
			sidewalk = { M = MAT.Pavement, P = { rgb(185, 185, 182) }, A = 0.6 },
			wall = { M = MAT.Concrete, P = { rgb(188, 190, 190), rgb(122, 118, 116), rgb(160, 166, 172), rgb(98, 100, 106) }, A = 0.85, plasterEvery = 3, glassEvery = 4 },
			roof = { M = MAT.RoofShingles, P = { rgb(66, 68, 74), rgb(84, 86, 92) }, A = 0.8 },
			trim = { M = MAT.Concrete, P = { rgb(205, 205, 203) }, A = 0.4 },
			accent = { M = nil, P = { rgb(60, 70, 85) }, A = 0.3 },
			floor = { M = nil, P = { rgb(198, 198, 196) }, A = 0 },
			leaves = { M = MAT.LeafyGrass, P = { rgb(76, 122, 62) }, A = 0.3 },
			trunk = { M = MAT.Wood, P = { rgb(90, 74, 62) }, A = 0.3 },
			desaturate = 0,
			sign = { font = Enum.Font.GothamBold, color = rgb(255, 255, 255), stroke = rgb(0, 0, 0), strokeT = 0.3 },
			decor = "planters",
			light = { clock = 13.5, brightness = 2.9, ambient = rgb(126, 128, 134), density = 0.18, haze = 0.2, sat = 0.04, contrast = 0.07, tint = rgb(250, 252, 255), sharp = true },
		},
		-- Smart+ (Gain, IQ 135+): a modern realistic city: concrete, steel and glass, cool daylight
		realistic = {
			road = { M = MAT.Asphalt, P = { rgb(56, 56, 60) }, A = 0.9 },
			sidewalk = { M = MAT.Pavement, P = { rgb(176, 178, 180) }, A = 0.8 },
			wall = { M = MAT.Concrete, P = { rgb(196, 198, 200), rgb(150, 156, 162), rgb(112, 118, 126), rgb(176, 180, 184) }, A = 1, glassEvery = 2 },
			roof = { M = MAT.Slate, P = { rgb(58, 60, 66), rgb(74, 76, 82) }, A = 1 },
			trim = { M = MAT.Metal, P = { rgb(165, 170, 176) }, A = 0.6 },
			accent = { M = nil, P = { rgb(58, 78, 104) }, A = 0.4 },
			floor = { M = MAT.Marble, P = { rgb(215, 216, 218) }, A = 0.5 },
			leaves = { M = MAT.LeafyGrass, P = { rgb(74, 120, 62) }, A = 0.3 },
			trunk = { M = MAT.Wood, P = { rgb(88, 72, 60) }, A = 0.3 },
			desaturate = 0,
			sign = { font = Enum.Font.GothamBold, color = rgb(245, 248, 252), stroke = rgb(20, 26, 34), strokeT = 0.5 },
			decor = "planters",
			light = { clock = 13, brightness = 3, ambient = rgb(124, 128, 136), density = 0.18, haze = 0.25, sat = 0.05, contrast = 0.1, tint = rgb(246, 250, 255), sharp = true },
		},
		-- Genius (Gain, IQ 200+): white stone, steel and lots of glass, with cyan future accents
		future = {
			road = { M = MAT.Asphalt, P = { rgb(52, 54, 60) }, A = 0.9 },
			sidewalk = { M = MAT.Pavement, P = { rgb(196, 200, 204) }, A = 0.8 },
			wall = { M = MAT.SmoothPlastic, P = { rgb(228, 232, 236), rgb(190, 200, 210), rgb(160, 170, 182), rgb(210, 216, 222) }, A = 1, glassEvery = 2 },
			roof = { M = MAT.Slate, P = { rgb(66, 72, 84), rgb(80, 86, 98) }, A = 1 },
			trim = { M = MAT.Metal, P = { rgb(200, 206, 212) }, A = 0.8 },
			accent = { M = MAT.Glass, P = { rgb(90, 220, 230) }, A = 1 },
			floor = { M = MAT.Marble, P = { rgb(230, 232, 236) }, A = 0.5 },
			leaves = { M = MAT.LeafyGrass, P = { rgb(78, 128, 70) }, A = 0.3 },
			trunk = { M = MAT.Wood, P = { rgb(88, 72, 60) }, A = 0.3 },
			desaturate = 0,
			sign = { font = Enum.Font.Michroma, color = rgb(170, 250, 255), stroke = rgb(0, 60, 80), strokeT = 0.4 },
			decor = "future",
			light = { clock = 12.5, brightness = 2.9, ambient = rgb(122, 128, 140), density = 0.18, haze = 0.3, sat = 0.08, contrast = 0.12, tint = rgb(242, 248, 255), sharp = true },
		},
		-- 4. Toon / cel-shaded (Lose, 86B down to 45B)
		toon = {
			road = { M = MAT.SmoothPlastic, P = { rgb(70, 70, 90) }, A = 1 },
			sidewalk = { M = MAT.SmoothPlastic, P = { rgb(220, 220, 230) }, A = 1 },
			wall = { M = MAT.SmoothPlastic, P = { rgb(255, 120, 120), rgb(255, 210, 80), rgb(110, 200, 255), rgb(140, 230, 120), rgb(200, 140, 255) }, A = 1 },
			roof = { M = MAT.SmoothPlastic, P = { rgb(230, 60, 60), rgb(60, 110, 230) }, A = 1 },
			trim = { M = MAT.SmoothPlastic, P = { rgb(255, 255, 255) }, A = 0.8 },
			accent = { M = MAT.SmoothPlastic, P = { rgb(255, 60, 160), rgb(255, 230, 0), rgb(0, 220, 140) }, A = 1 },
			floor = { M = MAT.SmoothPlastic, P = { rgb(255, 240, 200) }, A = 0.6 },
			leaves = { M = MAT.SmoothPlastic, P = { rgb(80, 210, 90) }, A = 1 },
			trunk = { M = MAT.SmoothPlastic, P = { rgb(150, 95, 55) }, A = 1 },
			desaturate = 0,
			outline = true,
			sign = { font = Enum.Font.FredokaOne, color = rgb(255, 255, 255), stroke = rgb(0, 0, 0), strokeT = 0 },
			decor = nil,
			light = { clock = 13, brightness = 3, ambient = rgb(165, 155, 165), density = 0.1, haze = 0, sat = 0.3, contrast = 0.12, tint = rgb(255, 255, 255), sharp = false },
		},
		-- 6. Clean low-poly, desaturated (Lose below 45B, animals)
		lowpoly = {
			road = { M = MAT.SmoothPlastic, P = { rgb(120, 120, 125) }, A = 1 },
			sidewalk = { M = MAT.SmoothPlastic, P = { rgb(185, 185, 185) }, A = 1 },
			wall = { M = MAT.SmoothPlastic, P = { rgb(200, 190, 185), rgb(185, 190, 200), rgb(195, 200, 185) }, A = 0.6 },
			roof = { M = MAT.SmoothPlastic, P = { rgb(140, 120, 115) }, A = 0.8 },
			trim = { M = MAT.SmoothPlastic, P = { rgb(200, 200, 200) }, A = 0.6 },
			accent = { M = MAT.SmoothPlastic, P = { rgb(170, 160, 150) }, A = 0.5 },
			floor = { M = MAT.SmoothPlastic, P = { rgb(190, 190, 185) }, A = 0.6 },
			leaves = { M = MAT.SmoothPlastic, P = { rgb(140, 170, 130) }, A = 0.8 },
			trunk = { M = MAT.SmoothPlastic, P = { rgb(130, 110, 95) }, A = 0.8 },
			desaturate = 0.55,
			sign = { font = Enum.Font.Cartoon, color = rgb(230, 230, 230), stroke = rgb(60, 60, 60), strokeT = 0.6 },
			decor = nil,
			light = { clock = 12, brightness = 2.2, ambient = rgb(165, 160, 170), density = 0.28, haze = 1.2, sat = -0.35, contrast = -0.05, tint = rgb(245, 240, 250), sharp = false },
		},
	},
}

-- 1.9 BrainTalks: the smart scroll for Gain players (BrainTalksService.lua checks everything)
-- vacation feature #1 (Dec 13): Roblox's Aug 2026 rule = no rewards for an endless feed. These two switches
-- are ALWAYS on (not behind Config.Features.BrainrotRush): BrainTok swipes and BrainTalks clips pay nothing
-- (no brain cells, no stress change, no quest progress). Rewards come only from short Rush rounds with an end.
Config.FeedPays = false -- never set this back to true on the live game
Config.Rush = {
	Seconds = 30, -- one round
	Grace = 4, -- lag allowance before the server closes the round by itself
	HowToSeconds = 3, -- the very first round ever shows a 3 s picture how-to before the clock starts
	MinTapGap = 0.3, -- seconds between taps the server accepts (no auto-clickers)
	MaxTaps = 100, -- per round
	-- Lose (and animals): Lose points, paid ONCE at the end, compounded like one point at a time
	LosePointsPerHit = 1.0,
	LoseRoundMax = 42, -- a perfect round; 0.978^42 ~ -60% of your cells
	-- Gain: normal BrainService.gain points (Gain multipliers still apply)
	GainPointsPerHit = 0.25,
	GainRoundMax = 6,
	GainStressPerHit = 1.5,
	GainStressMax = 25,
	Combo = { { from = 10, mult = 1.5 }, { from = 5, mult = 1.25 }, { from = 0, mult = 1 } }, -- highest first
	AnimalMult = 1, -- animals earn the same as humans
	RestEvery = 4, -- rounds in a row before the "Go outside?" card
	RestSeconds = 15,
	InRowGap = 60, -- a break longer than this (seconds) starts a new "in a row" count
	DailyFullRounds = 15, -- after this many rounds today, rounds pay SoftCapMult (shown before you start)
	SoftCapMult = 0.5,
	FeedEndAfter = 25, -- swipes per open before the free feed shows its end card
	QuestGoal = 2, -- daily quests "scroll" / "braintalks" become "finish 2 rounds"
}

Config.BrainTalks = {
	SmartChance = 0.45, -- chance the next clip is a smart talk (otherwise brainrot)
	WatchSeconds = 4, -- you must watch this long before "Watch" counts
	StressDrop = 12, -- stress removed by a watched talk (x streak bonus)
	GainPoints = 0.6, -- brain-cell points for a watched talk (x streak bonus)
	StreakBonus = 0.15, -- +15% per focus streak step
	StreakMax = 10,
	SkipRotCalm = 2, -- stress removed for skipping brainrot
	RotPenaltyPoints = 0.5, -- brain-cell points lost for watching brainrot (after the first warning)
	RotStress = 6, -- stress added for watching brainrot (after the first warning)
	MinGap = 0.35, -- seconds between choices
	NextGap = 3, -- 1.9.3 audit: a new clip at most this often (no re-rolling for smart clips)
}

-- 1.9.1 room guide (Client/RoomGuide.lua)
Config.RoomGuide = {
	PanelSeconds = 9, -- the "What to do here" card folds into a small pill after this
	MaxSpots = 5,
	ArriveDistance = 7, -- the glowing path disappears when you get this close
	RingSize = 5.5,
	LabelDistance = 70,
	Check = 0.4, -- seconds between "which building am I in" checks
}

-- 1.9.1 restaurants (big ideas #2): built on the free lots nearest the plaza (WorldService.fillTown)
Config.Restaurants = {
	W = 46, -- footprint in design studs (bigger than a filler house so tables fit)
	D = 38,
	MealPrice = 6, -- coins for a meal (shown on the prompt before you pay)
	MealCalm = 18, -- stress removed by a meal
	SnackCalm = 6, -- stress removed for an animal begging for scraps (free)
	MysteryLose = 1.5, -- Brainrot Café: brain points lost per rainbow mystery drink (Lose path)
	-- side: which side of the river; job = true if the Restaurant Worker job works here
	List = {
		{ key = "pizza", side = "Gain", job = true, wall = Color3.fromRGB(200, 70, 50), roof = Color3.fromRGB(60, 120, 60), accent = Color3.fromRGB(250, 240, 220) },
		{ key = "burger", side = "Gain", job = true, wall = Color3.fromRGB(240, 190, 70), roof = Color3.fromRGB(180, 40, 40), accent = Color3.fromRGB(255, 255, 255) },
		{ key = "sushi", side = "Gain", job = true, wall = Color3.fromRGB(235, 225, 205), roof = Color3.fromRGB(40, 40, 45), accent = Color3.fromRGB(200, 40, 40) },
		{ key = "taco", side = "Gain", job = true, wall = Color3.fromRGB(80, 170, 160), roof = Color3.fromRGB(230, 120, 40), accent = Color3.fromRGB(255, 220, 80) },
		{ key = "rotcafe", side = "Lose", job = false, wall = Color3.fromRGB(255, 150, 220), roof = Color3.fromRGB(120, 80, 255), accent = Color3.fromRGB(80, 255, 200) },
	},
}

-- 1.9.1 group shifts (big ideas #3): coworkers at the same workplace at the same time are a crew
Config.GroupShift = {
	MaxCrew = 4,
	BonusPerMate = 0.25, -- +25% pay for every crew mate
	RestaurantRoles = { "order", "serve", "dishes", "serve" }, -- cook, server, dishwasher, server
}

-- 1.9.1 homes (big ideas #4 + #5, HomeService): pocket rooms above the town, one slot per player
Config.Homes = {
	Origin = Vector3.new(-3000, 900, -3000),
	SlotSpacing = 120,
	HouseIQ = 110, -- Gain: flat below this, house from here
	PenthouseIQ = 140,
	LoseRoomBelow = 60e9, -- Lose: cardboard box above this many cells, messy room below
	LosePalaceBelow = 30e9, -- pizza-box palace below this
	Tiers = {
		flat = { size = Vector3.new(36, 14, 28), wall = Color3.fromRGB(240, 228, 205), wallMat = Enum.Material.Plaster, floor = Color3.fromRGB(170, 120, 75), floorMat = Enum.Material.WoodPlanks, accent = Color3.fromRGB(60, 120, 90), window = true },
		house = { size = Vector3.new(50, 16, 38), wall = Color3.fromRGB(190, 110, 85), wallMat = Enum.Material.Brick, floor = Color3.fromRGB(150, 100, 60), floorMat = Enum.Material.WoodPlanks, ceiling = Color3.fromRGB(245, 240, 230), accent = Color3.fromRGB(150, 50, 50), window = true },
		penthouse = { size = Vector3.new(66, 18, 48), wall = Color3.fromRGB(245, 243, 238), wallMat = Enum.Material.Marble, floor = Color3.fromRGB(90, 60, 40), floorMat = Enum.Material.WoodPlanks, accent = Color3.fromRGB(200, 160, 60), window = true },
		box = { size = Vector3.new(20, 10, 20), wall = Color3.fromRGB(205, 165, 110), wallMat = Enum.Material.Cardboard, floor = Color3.fromRGB(190, 150, 100), floorMat = Enum.Material.Cardboard, accent = Color3.fromRGB(255, 90, 180), mess = 3 },
		messy = { size = Vector3.new(36, 13, 28), wall = Color3.fromRGB(255, 190, 225), wallMat = Enum.Material.SmoothPlastic, floor = Color3.fromRGB(120, 200, 230), floorMat = Enum.Material.Carpet, accent = Color3.fromRGB(255, 90, 180), mess = 10 },
		palace = { size = Vector3.new(54, 18, 40), wall = Color3.fromRGB(205, 160, 100), wallMat = Enum.Material.Cardboard, floor = Color3.fromRGB(255, 220, 90), floorMat = Enum.Material.SmoothPlastic, accent = Color3.fromRGB(255, 200, 40), mess = 24 },
		kennel = { size = Vector3.new(22, 10, 18), wall = Color3.fromRGB(170, 60, 50), wallMat = Enum.Material.WoodPlanks, floor = Color3.fromRGB(220, 200, 120), floorMat = Enum.Material.Grass, accent = Color3.fromRGB(250, 250, 250) },
	},
	-- spot = { x, z, turn }: x and z from -1 to 1 across the room (the door is at z = -1, the trophy wall at x = -1)
	-- path = only for that path (nil = everyone). Prices are in coins, all earnable.
	Furniture = {
		rug = { price = 25, spot = { 0, 0 } },
		plant = { price = 15, spot = { 0.85, -0.8 } },
		lamp = { price = 20, spot = { -0.8, -0.65 } },
		bed = { price = 40, spot = { 0.65, 0.55 } },
		sofa = { price = 45, spot = { 0, 0.2, 180 } },
		tv = { price = 60, spot = { 0, 0.85, 180 } },
		fishtank = { price = 80, spot = { 0.85, 0, 90 } },
		bookshelf = { price = 50, spot = { -0.6, 0.85 }, path = "Gain" },
		desk = { price = 70, spot = { 0.6, -0.45 }, path = "Gain" },
		piano = { price = 150, spot = { -0.5, -0.35 }, path = "Gain" },
		gamingchair = { price = 60, spot = { 0.4, -0.4 }, path = "Lose" },
		pizzatower = { price = 10, spot = { -0.5, 0.5 }, path = "Lose" },
		beanbag = { price = 30, spot = { 0.3, 0.45 }, path = "Lose" },
	},
	Order = { "rug", "plant", "lamp", "bed", "sofa", "tv", "fishtank", "bookshelf", "desk", "piano", "gamingchair", "pizzatower", "beanbag" },
}

-- 1.9.1 town board (TownBoardService): live rows for this server, in the plaza next to the weekly-pay board
Config.TownBoard = {
	Pos = Vector3.new(-28, 8, -44), -- 1.9.1: in the board row at the back of the plaza
	Facing = Vector3.new(0, 0, 1),
	Refresh = 20,
}

-- 1.9.1 big ideas #8: Vs Mode sessions play as a cutscene (bars, camera cuts, choices bottom-left)
Config.VsCutscene = true

-- 1.9.1 big ideas #9 (AnimalLifeService): animal jobs, park friends, climbing back up
Config.AnimalLife = {
	JobClimb = 0.12, -- an animal job moves you 12% of the way to the next form
	-- batch 3: the wordless minigame before each animal job (skins: Content.Minigames.Skins.animal_<stage>)
	Games = { dog = "catch", mouse = "catch", octopus = "catch", fly = "sweep", bee = "sweep", worm = "mop" },
	FriendClimb = 0.25, -- a friend quest moves you 25%
	FriendCoins = 15,
	Jobs = { -- by animal stage; twoStep = pick something up, then drop it off
		dog = { coins = 8, twoStep = true },
		fly = { coins = 4 },
		bee = { coins = 5 },
		mouse = { coins = 5, twoStep = true },
		worm = { coins = 3 },
		octopus = { coins = 6, twoStep = true },
	},
	-- at = where in the park (0-1 across, 0-1 down)
	Friends = {
		cat = { at = { 0.25, 0.3 }, size = Vector3.new(1.6, 1.6, 2.6), color = Color3.fromRGB(240, 150, 60) },
		squirrel = { at = { 0.7, 0.45 }, size = Vector3.new(1.2, 1.4, 1.8), color = Color3.fromRGB(150, 90, 50) },
		duck = { at = { 0.5, 0.75 }, size = Vector3.new(1.4, 1.3, 2), color = Color3.fromRGB(250, 250, 240) },
	},
}

-- 1.9.1 big ideas #10 (AdoptService): adopt an animal player (they must say yes; nothing is saved)
Config.Adopt = {
	AskRadius = 14, -- studs: you must be close to ask
	AskCooldown = 20, -- seconds between asks
	AnswerSeconds = 30, -- the question expires after this
	Tick = 2,
	TreatEvery = 120, -- seconds between treats for a pet near its owner
	TreatRadius = 40,
	TreatCoins = 3,
}

-- 1.9.1 big ideas #11 (GeniusFinale): the end of a genius story
Config.GeniusEnd = {
	Delay = 2.5, -- seconds after the last chapter before the finale starts (the result card shows first)
	PropSeconds = 90, -- how long the prop stays (the business stall stays while you're in the server)
	LaunchAfter = 6, -- rocket: seconds before lift-off
	LaunchSeconds = 5,
	LaunchHeight = 400,
	RobotWalk = 30, -- the robot walks this far and back
	RobotSeconds = 6,
	-- camera shots, offsets from the prop (same format as Config.Cutscenes.Intro)
	Shots = {
		{ pos = Vector3.new(30, 25, 30), look = Vector3.new(0, 6, 0), t = 0, text = 1 },
		{ pos = Vector3.new(-18, 10, 18), look = Vector3.new(0, 6, 0), t = 3.5, text = 2 },
		{ pos = Vector3.new(0, 14, 26), look = Vector3.new(0, 10, 0), t = 3.5, text = 3 },
	},
}

-- 1.9.1 big ideas #12 (BrainrotTVService): the square's TV, dumber when the server is dumber
Config.BrainrotTV = {
	Pos = Vector3.new(26, 12, -44), -- 1.9.1: in the board row at the back of the plaza
	Facing = Vector3.new(0, 0, 1),
	Size = Vector2.new(18, 10),
	ShowSeconds = 8, -- a new show every few seconds
	IQCuts = { 120, 100, 85, 65 }, -- server average IQ at/above these → channel 0, 1, 2, 3; below the last → 4
	Colors = { Color3.fromRGB(20, 40, 70), Color3.fromRGB(25, 35, 55), Color3.fromRGB(60, 30, 70), Color3.fromRGB(90, 20, 80), Color3.fromRGB(120, 10, 90) },
	Cooldown = 30, -- seconds between uses (per player)
	ScienceSeconds = 60, -- a Gain player's channel switch lasts this long
	ScienceCalm = 4,
	WatchLose = 0.6, -- brain points lost for watching (Lose path)
}

-- 1.9.1 big ideas #13 (DumbSigns.lua, DumbWorldService): wrong signs, a drifting map dot, fake shortcuts
Config.DumbWorld = {
	WrongBelowCells = 45e9, -- Lose path below this: arrows on signs point the wrong way, the map dot drifts
	MapDrift = 60, -- studs the "you are here" dot can be off by
	FakeBelowCells = 45e9, -- Lose path below this (or any animal) falls for the fake shortcuts
	Holes = { Vector3.new(-200, 0.9, -170), Vector3.new(-270, 0.9, 12), Vector3.new(-200, 0.9, 180) }, -- design studs, Lose side
	PitOrigin = Vector3.new(3000, 700, 3000), -- the ball pit, far above everything
	PitSize = Vector3.new(44, 16, 44),
	Balls = 120,
}

-- 1.9.1 big ideas #14 (LoseJobService): Lose-path joke jobs
Config.LoseJobs = {
	Order = { "bubbles", "memes", "sign" },
	Jobs = {
		bubbles = { game = "bubblewrap", games = { "bubblewrap", "catch" }, coins = 4, lose = 1 }, -- batch 3: 2 games each
		memes = { game = "memes", games = { "memes", "objection" }, coins = 5, lose = 1.2 },
		sign = { game = "signhold", games = { "signhold", "sweep" }, coins = 6, lose = 1.5 },
	},
}
Config.Minigames.Games.bubblewrap = { seconds = 30, pass = 25, maxPerSecond = 6 }
Config.Minigames.Games.memes = { seconds = 30, pass = 10, maxPerSecond = 2 }
Config.Minigames.Games.signhold = { seconds = 30, pass = 8, maxPerSecond = 1.2 }

-- 1.9.1 big ideas #15 (WeatherService + Client/Weather.lua): seasons and weather
Config.Weather = {
	ChangeMin = 240, -- seconds between weather changes
	ChangeMax = 480,
	SpookyFromDay = 24, -- October 24-31 = spooky week (pumpkins; kid-safe)
	-- how likely each weather is per season (relative weights)
	Weights = {
		spring = { clear = 5, rain = 3, fog = 1 },
		summer = { clear = 8, rain = 1 },
		autumn = { clear = 4, rain = 4, fog = 2 },
		winter = { clear = 3, snow = 5, fog = 1 },
		spooky = { clear = 3, fog = 4, rain = 2 },
	},
	Area = 160, -- studs around the camera where rain/snow falls
	SkyHeight = 45,
	RainRate = 500,
	SnowRate = 140,
	Puddles = 14,
	PuddleSpread = 70,
	FogDensity = 0.25, -- added to the Atmosphere density
	RainHaze = 0.08,
	SnowHaze = 0.06,
	SnowmanSpots = 4,
	SnowballRange = 30,
	SnowballCooldown = 3,
	Pumpkins = 12,
	PumpkinRing = 60, -- design studs around the plaza
	UmbrellaColors = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 120, 230), Color3.fromRGB(250, 200, 40), Color3.fromRGB(80, 190, 110), Color3.fromRGB(200, 90, 220) },
}
Config.Homes.Furniture.umbrella = { price = 12, spot = { 0, 0 } } -- not placed in the home: it opens over your head when it rains
table.insert(Config.Homes.Order, "umbrella")

-- 1.9.1 big ideas #16 (Client/NpcReact.lua): townspeople react to your brain level
Config.NpcReact = {
	Radius = 14, -- studs: how close you walk past
	Chance = 0.5, -- chance a nearby townsperson says something
	PerNpcGap = 45, -- seconds before the same person speaks to you again
	GlobalGap = 6, -- seconds between any two lines
	BubbleSeconds = 4,
	RescanSeconds = 20,
	GeniusIQ = 160,
	SmartIQ = 115,
	VeryDumbCells = 45e9,
}

-- 1.9.1 big ideas #17: pets for everyone (coins or events; the Life Pack still gives them all)
Config.PetsFriends.Prices = { dog = 60, cat = 50, fish = 25 }
Config.PetsFriends.ShopOrder = { "dog", "cat", "fish" }
Config.PetsFriends.EventPets = { kitten = "cat", pet = "dog", festival = "fish" } -- finishing these events gives this pet
Config.PetsFriends.SmartPetIQ = 140 -- your pet gets a 🎓 at this IQ
Config.PetsFriends.NicePetIQ = 110 -- …and a 📚 here
Config.PetsFriends.SillyPetCells = 45e9 -- on the Lose path, below this your pet goes 🥴

-- 1.9.1: Scientists invite animal players into an experiment
Config.LabExperiments = {
	AskRadius = 14,
	AskCooldown = 20,
	AnswerSeconds = 30,
	Coins = 10, -- for both, on top of the scene's brain changes
}

-- 1.9.1 inventions: the road to the lab, research minigames, the Invention Hall, stronger world effects
Config.Inventions = {
	NeedLevel = 3, -- scientist career level that unlocks Major Projects (3 = "Scientist")
	TourDelay = 4, -- seconds after the promotion before the Invention Hall tour
	ResearchGames = { [3] = "colors", [4] = "pipes" }, -- project phases that are minigames
	ResearchLevel = 2, -- minigame difficulty for research
	HallSpacing = 6, -- studs between exhibits
	HallFromBack = 5, -- exhibits stand this far from the lab's back wall
	-- what active inventions do (on top of the old effects)
	WaterFountains = { Vector3.new(-20, 0.6, 40), Vector3.new(60, 0.6, 140), Vector3.new(120, 0.6, -140) }, -- design studs
	WaterCalm = 8,
	WaterGain = 0.5,
	SolarSpots = { Vector3.new(400, 0.6, 400), Vector3.new(414, 0.6, 400), Vector3.new(428, 0.6, 400), Vector3.new(400, 0.6, 412), Vector3.new(414, 0.6, 412), Vector3.new(428, 0.6, 412) },
	CureStressScale = 0.75, -- stress builds up 25% slower while the cure is active
	ParkFlowers = 40,
}

-- 1.9.1 (user: "make the inventions more useful"): what every active invention gives everyone
Config.InventionPerks = {
	-- 1.9.3 (user: "inventions should do something even more significant"): every perk roughly doubled
	WaterBrain = 1.5, -- clean water: +50% brain gains (was +20%)
	SpaceBrain = 1.25, -- space travel: +25% brain gains (was +10%)
	EnergyPay = 2, -- clean energy: double job pay (was +50%), free rides, faster buses
	RobotWages = 3, -- robot helpers: wages while on shift x3 (was x2)
	ClimateCalm = 2, -- fixed climate: every calm-down twice as strong (was +50%)
	TranslatorQuiz = 3, -- universal translator: Quick Play points x3 (was x2)
	MaglevSpeed = 10, -- superconductor: +10 walk speed (was +8), rides arrive at once
	HungerEvery = 180, -- world hunger solved: free coins every 3 minutes (was 5)
	HungerCoins = 40, -- (was 15)
}
Config.Inventions.CureStressScale = 0.4 -- the cure: stress builds 60% slower (was 40%) and never freezes you
-- 1.9.3 (user): MACHINES: useful items you can invent. The inventor keeps it; everyone in that server
-- gets one too, and every other server borrows it for GlobalMinutes. They live in the Roblox hotbar.
Config.Machines = {
	GlobalMinutes = 15,
	EurekaChance = 0.5, -- chance a Eureka offers a machine card (while one is still uninvented)
	teleporter = { cooldown = 20, maxStuds = 400, speed = 170, step = 3, ghostSpeed = 45, maxPoints = 200 },
	jetpack = { cooldown = 30, seconds = 8, lift = 0.9, thrust = 55 },
	bouncepad = { cooldown = 45, seconds = 60, power = 130 },
}
-- 1.9.3 (judges): daily quests (QuestService); keys are BrainService reward reasons
Config.Quests = {
	PerDay = 3,
	Coins = 30, -- per finished quest
	AllBonus = 100, -- for finishing all 3
	Pools = {
		-- vacation feature #1: "braintalks" / "scroll" now count Rush rounds (QuestService drops them while Rush is off)
		Gain = { { key = "library", goal = 3 }, { key = "job", goal = 2 }, { key = "braintalks", goal = 2 }, { key = "theater", goal = 2 }, { key = "golden", goal = 1 }, { key = "conversation", goal = 6 } },
		Lose = { { key = "clickbait", goal = 5 }, { key = "scroll", goal = 2 }, { key = "comment", goal = 3 }, { key = "steal", goal = 2 }, { key = "losejob", goal = 1 }, { key = "golden", goal = 1 } },
		Animal = { { key = "golden", goal = 1 }, { key = "animal", goal = 3 } },
	},
}
-- 1.9.4 (user: "plain untextured parts make the town look mixed"): Client/AutoTexture.lua gives every plain
-- part a real material in these looks (toon and low-poly stay flat on purpose)
Config.AutoTexture = {
	Looks = { storybook = true, textured = true, realistic = true, future = true },
	MinSize = 2, -- smaller parts (tiny details) stay as they are
	PerFrame = 400, -- parts checked per frame (no stutter on phones)
}
Config.Death = { KillDelay = 24 } -- 1.9.3: seconds before the 0-cell respawn (the 3D ending cutscene is ~20 s)
Config.GadgetPigeonTips = 15 -- 1.9.3: coins the Pigeon Launcher show earns
Config.GadgetBrainRain = 25 -- 1.9.3: brains the Brain Rain Machine drops (was 10)

-- 1.9.1 one matching 3D icon set (user: "some look good, some are just artworks, some are 3D; can you generate
-- artworks yourself?"): every icon rendered in Blender with the same glossy material, light and camera, then uploaded.
-- Average and silly players see these; smart players (glass / clean) and really dumb players (neon) get IconsMono.
-- Keys are HUD buttons and phone app keys; anything not listed keeps its emoji.
-- batch 2 #7 (user: disliked the mixed icons, "the icons look tiny", then "why does none of the icons have
-- color?" and picked option A): ONE colourful 3D set for everyone (tools/make_icons_color.py, bigger than
-- before), always shown on a light rounded tile (Config.UI.IconTile); IconsMono is no longer used.
Config.Icons = {
	phone = 135593593578335,
	scroller = 135593593578335, -- BrainTok
	quickplay = 118751474943232,
	items = 119058845531985,
	gadgets = 119058845531985,
	settings = 109584199984185,
	home = 124980946621577,
	badges = 119231021823009,
	shop = 91737100377995,
	map = 71792735912098,
	hoppr = 85489390736723,
	town = 120750983582847,
	events = 87796521555293,
	shifts = 112396151320076,
	jobs = 83381504254686,
	work = 102509423388219,
	jokejobs = 107820575201271,
	bank = 126551549505602,
	help = 87936660732179,
	genius = 76756976943894,
	gate = 80050668523690,
	daily = 122771304478276,
	friends = 131615974897165,
	unstuck = 82852320997045,
	braintalks = 99421222648084,
	clickbait = 96842800739292,
	comments = 120026508299944,
	lab = 128758356131978,
	library = 91451768996148,
	space = 122909609460075,
	steal = 96748245532250,
	theater = 126277543158955,
	together = 116493607845647,
	coffee = 131821916392007,
	nap = 115922177176293,
	pigeons = 106460241679276,
	camera = 105584966217804,
	-- 1.9.3 (user: "everything should have full 3D icons"): gadgets (hotbar tools), the bus app and More
	duck = 104597639906702,
	rain = 86364229536608,
	boots = 104248505113116,
	remote = 98959669977463,
	goggles = 99206020417892,
	rewind = 91004032666436,
	robot = 108742604181233,
	bus = 124786356784747,
	more = 79031454131546,
	quests = 122771304478276, -- 1.9.3 daily quests (the gift icon)
	run = 109096497241174, -- sprint button
	admin = 81755977055211, -- staff tools button
	teleporter = 127741830899274, -- machines (1.9.3)
	jetpack = 93057222685837,
	bouncepad = 115603030609432,
}
-- 1.9.1 (user: "make the icons change according to how smart/dumb you are"): smart players (glass / clean pop-up
-- styles) get clean white minimal icons ("Monochrome White UI Icon Pack", SodaBreadle); really dumb players (neon)
-- get the same white icons glowing in neon and a little crooked; everyone in between gets the glossy cartoon set.
Config.IconsMono = {
	phone = 16049774915,
	quickplay = 12334656615, -- sprint
	items = 6870729295,
	gadgets = 6870729295,
	settings = 9753762469,
	home = 13060262529,
	badges = 12941038883,
	shop = 13429538917,
	map = 11887653877, -- world
	hoppr = 11887653877,
	town = 6458974334, -- crown
	events = 11707615313, -- chat
	shifts = 3187426822, -- briefcase
	jobs = 3187426822,
	jokejobs = 3187426822,
	bank = 17480213324,
	help = 7634887649, -- info
	genius = 15909461117, -- star
	gate = 18854840832, -- key
	friends = 6479819618,
	unstuck = 11745872910,
	camera = 14333878755,
}
Config.IconNeonTints = { Color3.fromRGB(0, 240, 255), Color3.fromRGB(255, 40, 200), Color3.fromRGB(255, 230, 60), Color3.fromRGB(120, 255, 90) }

-- 1.9.1 quality of life (QoLService + Client/QoL.lua)
Config.QoL = {
	SprintBonus = 8, -- extra walk speed while Shift / the 🏃 button is held
	SprintButtonRight = 100, -- phone 🏃 button: px from the right edge…
	SprintButtonUp = 30, -- …and from the bottom (1.9.3: just left of the jump button, not mid-screen)
	AfkSeconds = 120, -- no input this long = AFK (no school bell, no life-event invites)
	DailyCoins = 20, -- daily reward on day 1…
	DailyStreakBonus = 10, -- …+10 for every day in a row…
	DailyMaxStreak = 7, -- …up to day 7
	DailyDelay = 8, -- seconds after joining before the daily reward toast
}

-- 1.9.1 fun fixes 2 (docs/Fun review.md): golden brains in town, a big "new form" moment, IQ in the number pops
Config.FunFixes2 = {
	GoldenEveryMin = 60, -- seconds between golden brains near each player…
	GoldenEveryMax = 90,
	GoldenLife = 45, -- …and how long one stays before it vanishes
	GoldenDistMin = 25, -- studs from the player
	GoldenDistMax = 55,
	GoldenPoints = 3, -- brain points (up on Gain, down on Lose: both paths win)
	GoldenCoins = 15, -- coins on every path (the Lose path finally earns coins too)
	FormCoins = 25, -- coins the first time you become each animal
	ShoutNewForms = true, -- tell the server "Sam is now a 🐶 Dog!"
}

return Config
