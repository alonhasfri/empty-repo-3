-- Streaming.lua (vacation checks): helpers so the game works with Roblox "streaming" on or off.
-- With streaming, a phone only loads the part of the map near the player; far parts are missing and can
-- disappear again ("stream out"). Everything here is a no-op unless streaming is on, so the game behaves
-- exactly as before while Config.Streaming.Enabled is false and Studio's Workspace.StreamingEnabled is off.
-- See docs/vacation/STREAMING_PLAN.md. Used by server services (teleports, models) and client scripts (late parts).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)

local S = Config.Streaming or {}
local Streaming = {}

local SPOTS_NAME = "StreamSpots" -- a Folder in ReplicatedStorage: attribute [part name] = Vector3 (always sent to everyone)

-- what Studio really says (readable on server and client; the property can't be changed by scripts)
function Streaming.studioSetting(): boolean
	local ok, on = pcall(function()
		return workspace.StreamingEnabled
	end)
	return ok and on == true
end

-- true = run the streaming-safe code paths. Config.Streaming.Enabled should match Studio; if they differ we
-- trust "on" (missing parts are worse than a few extra listeners), and the server prints a warning.
function Streaming.enabled(): boolean
	return S.Enabled == true or Streaming.studioSetting()
end

---------------------------------------------------------------------
-- server side
---------------------------------------------------------------------

-- Ask Roblox to load the area around `pos` for this player BEFORE moving them there (yields up to
-- Config.Streaming.RequestTimeout seconds). Without it a far teleport can drop you into empty space.
function Streaming.prepare(player: Player?, pos: Vector3?)
	if not Streaming.enabled() or not RunService:IsServer() or not player or typeof(pos) ~= "Vector3" then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(pos, S.RequestTimeout or 5)
	end)
end

local marked = setmetatable({}, { __mode = "k" })

local function partCount(m: Instance, max: number): number
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
			if n > max then
				break
			end
		end
	end
	return n
end

-- Atomic = the whole model loads at once (a station, door or exhibit never shows up half-built with its
-- prompt floating in the air). Persistent = always loaded for everyone. Only Models can have a mode.
function Streaming.setMode(m: Instance?, mode: string)
	if not Streaming.enabled() or not RunService:IsServer() or not m or not m:IsA("Model") then
		return
	end
	pcall(function()
		(m :: Model).ModelStreamingMode = (Enum.ModelStreamingMode :: any)[mode]
	end)
end

local function atomicFor(child: Instance)
	local m = child:FindFirstAncestorOfClass("Model")
	if not m or marked[m] or Players:GetPlayerFromCharacter(m) then
		return
	end
	marked[m] = true
	if partCount(m, S.AtomicMaxParts or 400) > (S.AtomicMaxParts or 400) then
		return -- a huge model (a whole block) must keep streaming in pieces
	end
	if (m :: Model).ModelStreamingMode == Enum.ModelStreamingMode.Default then
		Streaming.setMode(m, "Atomic")
	end
end

local function spotsFolder(): Folder
	local f = ReplicatedStorage:FindFirstChild(SPOTS_NAME)
	if not f then
		f = Instance.new("Folder")
		f.Name = SPOTS_NAME
		f.Parent = ReplicatedStorage
	end
	return f :: Folder
end

local function maybeSpot(d: Instance)
	if not d:IsA("BasePart") then
		return
	end
	for _, prefix in ipairs(S.SpotPrefixes or {}) do
		if string.sub(d.Name, 1, #prefix) == prefix then
			local f = spotsFolder()
			if f:GetAttribute(d.Name) == nil then
				pcall(f.SetAttribute, f, d.Name, (d :: BasePart).Position)
			end
			return
		end
	end
end

local function look(d: Instance)
	-- a model with a prompt (station, door, exhibit) or a townsperson (Humanoid) loads in one piece
	if d:IsA("ProximityPrompt") or d:IsA("Humanoid") then
		atomicFor(d)
	else
		maybeSpot(d)
	end
end

local started = false
-- Called once by Main after the world is built. Marks models with prompts Atomic, the configured models
-- Persistent, and shares the positions of far stations so the guide arrow and sniff trail still work.
function Streaming.startServer()
	if started or not RunService:IsServer() then
		return
	end
	started = true
	local studio = Streaming.studioSetting()
	if S.Enabled == true and not studio then
		warn("[Streaming] Config.Streaming.Enabled is true but Workspace.StreamingEnabled is OFF in Studio. Scripts can't switch it on: set it in Studio (see docs/vacation/STREAMING_PLAN.md).")
	elseif studio and S.Enabled ~= true then
		warn("[Streaming] Workspace.StreamingEnabled is ON in Studio but Config.Streaming.Enabled is false. The streaming-safe code runs anyway; set Config.Streaming.Enabled = true to match.")
	end
	if not Streaming.enabled() then
		return
	end
	for _, name in ipairs(S.Persistent or {}) do
		Streaming.setMode(workspace:FindFirstChild(name), "Persistent")
	end
	task.spawn(function()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			look(d)
			n += 1
			if n % 3000 == 0 then
				task.wait()
			end
		end
	end)
	-- things built later (homes, events, the castle route, new stations)
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") or d:IsA("Humanoid") or d:IsA("BasePart") then
			task.defer(look, d)
		end
	end)
end

---------------------------------------------------------------------
-- client side
---------------------------------------------------------------------

-- the shared position of a far part (e.g. "Station_library"), or nil
function Streaming.spot(name: string): Vector3?
	local f = ReplicatedStorage:FindFirstChild(SPOTS_NAME)
	local v = f and f:GetAttribute(name)
	return typeof(v) == "Vector3" and v or nil
end

-- the part if it's loaded; otherwise (streaming only) a stand-in { Position = Vector3 } from the shared spots
function Streaming.findPart(name: string): any
	local p = workspace:FindFirstChild(name, true)
	if p and p:IsA("BasePart") then
		return p
	end
	if Streaming.enabled() then
		local v = Streaming.spot(name)
		if v then
			return { Position = v, Stand = true }
		end
	end
	return nil
end

-- run fn(instance) for instances tagged `tag` that load later (streaming only); returns the connection
function Streaming.onTagAdded(tag: string, fn: (Instance) -> ()): RBXScriptConnection?
	if not Streaming.enabled() then
		return nil
	end
	return game:GetService("CollectionService"):GetInstanceAddedSignal(tag):Connect(function(i)
		task.defer(fn, i)
	end)
end

-- run fn(descendant) for every descendant of `container` that loads later (streaming only)
function Streaming.onAdded(container: Instance?, fn: (Instance) -> ()): RBXScriptConnection?
	if not Streaming.enabled() or not container then
		return nil
	end
	return container.DescendantAdded:Connect(function(d)
		task.defer(fn, d)
	end)
end

-- a function that runs fn at most once per `seconds` (later calls in that window are merged into one)
function Streaming.debounce(fn: () -> (), seconds: number?): () -> ()
	local pending = false
	return function()
		if pending then
			return
		end
		pending = true
		task.delay(seconds or S.RestyleDebounce or 2, function()
			pending = false
			fn()
		end)
	end
end

-- wait (up to `timeout` seconds) until fn() returns something; only waits when streaming is on
function Streaming.waitUntil(fn: () -> any, timeout: number?): any
	local v = fn()
	if v or not Streaming.enabled() then
		return v
	end
	local untilT = os.clock() + (timeout or 3)
	while not v and os.clock() < untilT do
		task.wait(0.2)
		v = fn()
	end
	return v
end

return Streaming
