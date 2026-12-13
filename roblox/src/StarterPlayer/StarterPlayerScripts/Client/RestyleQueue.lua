-- RestyleQueue (vacation checks, Config.SmoothRestyle): shared helpers so the big "change the look" jobs
-- (Style, BuildingShapes, decor, AutoTexture, MapSync, Low detail) do a few milliseconds of work per frame
-- instead of everything in one frame. Off (Config.SmoothRestyle.Enabled = false) = nobody calls it.
--   RestyleQueue.begin()      -> a new generation number; any older job sees it is stale and stops
--   RestyleQueue.ticker(gen)  -> a step() function: call it once per item; it waits a frame when the
--                                frame budget is used up and returns false once the job is stale
--   RestyleQueue.isBusy()     -> true while the newest restyle job is still running
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local RestyleQueue = {}
local SR = Config.SmoothRestyle or {}
local gen = 0
local busy = false

function RestyleQueue.enabled(): boolean
	return SR.Enabled == true
end

local function budgetSeconds(): number
	local ms = SR.BudgetMs or 4
	local ok, UI = pcall(require, script.Parent.UI)
	if ok and UI and UI.isPhone and UI.isPhone() then
		ms = SR.PhoneBudgetMs or ms
	end
	return math.max(ms, 0.5) / 1000
end

function RestyleQueue.begin(): number
	gen += 1
	busy = true
	return gen
end

function RestyleQueue.current(): number
	return gen
end

function RestyleQueue.isCurrent(g: number): boolean
	return g == gen
end

function RestyleQueue.finish(g: number)
	if g == gen then
		busy = false
	end
end

function RestyleQueue.isBusy(): boolean
	return busy
end

-- step() = "one more item done". cap = optional max items per frame. g = nil: never stale (own job).
function RestyleQueue.ticker(g: number?, cap: number?): () -> boolean
	local limit = budgetSeconds()
	local t0 = os.clock()
	local n = 0
	return function(): boolean
		n += 1
		if (cap and n >= cap) or os.clock() - t0 >= limit then
			RunService.Heartbeat:Wait()
			t0 = os.clock()
			n = 0
		end
		return g == nil or g == gen
	end
end

return RestyleQueue
