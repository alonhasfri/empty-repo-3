-- Guide.lua (1.7.2): "What do I do now?"
-- A short goal line at the top and glowing chevrons on the ground in front of you that point
-- at the next useful place for your path, brain level and animal stage.
-- Hidden by Settings → 🧭 guide OFF, while an objective banner (school bell) is showing,
-- and once you're standing at the target.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage.Shared.Content)
local Config = require(ReplicatedStorage.Shared.Config)
local Streaming = require(ReplicatedStorage.Shared.Streaming) -- vacation checks
local UI = require(script.Parent.UI)

local G = Content.Guide
local player = Players.LocalPlayer
local Guide = {}

local NEAR = 14 -- studs: close enough, hide the arrow
local state = nil
local targetName = nil -- the workspace part name we point at (found lazily: the map builds after we start)
local line = nil
local arrow = nil
local label = nil
local currentText = nil -- the goal text (the distance is added after it every frame)

-- the goal line (top centre, under the objective banner's spot)
line = UI.new("TextLabel", {
	Name = "GuideLine",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 74),
	Size = UDim2.fromOffset(253, 24), -- batch 2 rebuild: the mockup pill (30 px tall with its 3 px border, as wide as its text)
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	BackgroundTransparency = 0.5,
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.FredokaOne,
	TextSize = 14,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Visible = false,
	Parent = UI.gui,
})
UI.corner(line, 15) -- (a full pill)
-- UI review B (Dec 13, Config.UIPassHud): the pill text is >= 14 px on screen (it drew at ~11-13 px on phones) and
-- shows the real icon of the place it points at (Config.Icons) instead of the line's first emoji (#8, #9)
local UPH = Config.UIPassHud or {}
local function pillText(): number
	if not UPH.MinTextReal then
		return 14
	end
	return math.max(14, math.ceil(UPH.MinTextReal / math.max(0.1, UI.D or 1)))
end
local function iconPx(): number
	return math.max(16, math.ceil((UPH.IconReal or 18) / math.max(0.1, UI.D or 1)))
end
local pillIcon = UI.new("Frame", { Name = "GoalIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -20, 0.5, 0), Size = UDim2.fromOffset(18, 18), Visible = false, Parent = line })
-- as wide as its text (+16 px each side), never past 320 so it stays clear of the player card
local TextService = game:GetService("TextService")
local function fitLine()
	local ts = pillText()
	line.TextSize = ts
	local ok, size = pcall(TextService.GetTextSize, TextService, line.Text, ts, line.Font, Vector2.new(2000, 60))
	local w = ok and size.X or 220
	-- (bug sweep) never wider than the room between the player card (ends ~258 px) and the screen centre, so
	-- small phones get no overlap; rounded up to 16 px steps so the width does not wobble as the metres count down
	local cam = workspace.CurrentCamera
	local screenW = (cam and cam.ViewportSize.X or 844) / math.max(0.1, UI.D)
	local room = math.max(120, 2 * (screenW / 2 - 262))
	local extra = pillIcon.Visible and (iconPx() + 6) or 0
	local want = math.ceil((w + 32 + extra) / 16) * 16
	line.Size = UDim2.fromOffset(math.clamp(want, 120, math.min(320, room)), math.max(24, ts + 10))
end
line:GetPropertyChangedSignal("Text"):Connect(fitLine)
line:GetPropertyChangedSignal("Font"):Connect(fitLine)
UI.autoScale(line)
-- 1.9.6 brain looks: the goal line is painted in your brain's look too
UI.skin(line, "pill") -- a pill like the mockups (toy: white with dark text)
UI.onLook(function(L)
	line.TextColor3 = L.pop.text
	line.Font = L.font
end)
local pillPad = UI.new("UIPadding", { PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13), Parent = line })
-- 1.8 (screenshot check): sit under the title banner, not on top of it
UI.onScale(function(d)
		line.Position = UDim2.new(0.5, 0, 0, UI.mockY(17)) -- batch 2 rebuild: the mockup spot (top centre, 14 px down)
		local _ = d
		pcall(fitLine) -- (UI review B: the text size follows the device scale)
end)

-- 1.9.3 (user: "the arrow should be BELOW you and clearly point where to go"): three glowing chevrons
-- lie flat on the ground in front of your feet, like a GPS, pulsing one after another toward the goal.
-- The distance is shown in the goal line at the top (no floating label).
local CHEVRONS = 3
local function makeArrow()
	local m = Instance.new("Model")
	m.Name = "GuideArrow"
	for i = 1, CHEVRONS do
		for side = -1, 1, 2 do
			local p = Instance.new("Part")
			p.Name = "Chevron" .. i
			p.Size = Vector3.new(0.7, 0.15, 2.6)
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 215, 60)
			p:SetAttribute("Index", i)
			p:SetAttribute("Side", side)
			p.Parent = m
		end
	end
	label = Instance.new("TextLabel") -- kept for the old code path; the distance goes in the goal line
	m.Parent = workspace.CurrentCamera -- client only
	return m
end

local function isAnimal(st): boolean
	return st.stage ~= nil and st.stage ~= "human" and st.stage ~= "barelyhuman"
end

-- What should this player do next? Returns (goal line, workspace part name or nil)
local function pick(st)
	if not st or st.dead then
		return nil, nil
	end
	if st.life and not st.path then
		-- 1.8 Life Pack: little kids grow up first, then the Crossroads Ceremony at the fountain
		if (st.life.age or 0) < 8 then
			return string.format(G.LifeGrow, st.life.emoji or "👶", st.life.age or 0), nil
		end
		return G.LifeCrossroads, "CrossroadsSpot"
	end
	if not st.path then
		return G.PickDoor, nil
	end
	if isAnimal(st) then
		return (G.AnimalBy and G.AnimalBy[st.stage]) or G.Animal, "Station_clickbait"
	end
	if st.path == "Lose" then
		return G.LoseStands, "Station_clickbait"
	end
	-- Gain path
	if st.atGate then
		return G.GainGate, "Station_gate"
	end
	if st.job and st.jobPlace then
		if player:GetAttribute("OnShift") then
			return G.GainTask, "Work_" .. st.jobPlace
		end
		return G.GainWork, "Work_" .. st.jobPlace
	end
	if (st.iq or 0) >= 75 then
		return G.GainJob, "Station_jobs"
	end
	return G.GainLibrary, "Station_library"
end

local function enabled(): boolean
	local s = state and state.settings
	return not (s and s.guide == false)
end

local function bannerBusy(): boolean
	local o = UI.gui:FindFirstChild("Objective")
	-- (UI pass #2: the banner hides behind menus, so ask whether it has a message, not whether it shows)
	return o ~= nil and o:IsA("TextLabel") and o.Text ~= ""
end

-- UI review B #9: which uploaded icon stands for the place the goal points at (nil = keep the emoji)
local TARGET_ICON = { Station_library = "library", Station_jobs = "jobs", Station_clickbait = "clickbait", Station_gate = "gate" }
local function iconFor(target: string?): string?
	if not target or (state and isAnimal(state)) then
		return nil -- (animal lines are fun content: their emoji stays)
	end
	if string.sub(target, 1, 5) == "Work_" then
		return "work"
	end
	return TARGET_ICON[target]
end
local function setPillIcon(text: string?, target: string?): string?
	local key = UPH.UseIcons and iconFor(target) or nil
	local lead, rest = nil, nil
	if text then
		lead, rest = string.match(text, "^([\128-\255]+)%s+(.*)$")
	end
	if not (key and lead and UI.iconImage(key)) then
		key = nil
	end
	if pillIcon:GetAttribute("IconKey") ~= (key or "") then
		pillIcon:SetAttribute("IconKey", key or "")
		for _, c in ipairs(pillIcon:GetChildren()) do
			c:Destroy()
		end
		if key then
			pcall(UI.icon, pillIcon, key, lead or "", { Size = UDim2.fromScale(1, 1) }, true)
		end
	end
	local isz = iconPx()
	pillIcon.Visible = key ~= nil
	pillIcon.Size = UDim2.fromOffset(isz, isz)
	pillIcon.Position = UDim2.new(0, -(isz + 4), 0.5, 0)
	pillPad.PaddingLeft = UDim.new(0, key and (13 + isz + 6) or 13)
	if key then
		return rest
	end
	return text
end

local function refresh()
	local text, target = pick(state)
	text = setPillIcon(text, target)
	targetName = target
	local show = enabled() and text ~= nil and not bannerBusy()
	currentText = text
	line.Text = text or ""
	pcall(fitLine) -- (UI review B: the icon changes the pill width too)
	line.Visible = show and not (UI.hudHidden and UI.hudHidden()) -- UI pass #2: hidden behind the phone and menus
	if arrow then
		arrow.Parent = (show and target) and workspace.CurrentCamera or nil
	end
end

function Guide.onState(st)
	state = st
	if not arrow then
		arrow = makeArrow()
	end
	refresh()
end

player:GetAttributeChangedSignal("OnShift"):Connect(refresh)
if UI.onHudHidden then
	UI.onHudHidden(function()
		if state then
			refresh()
		end
	end)
end

-- point the arrow every frame (cheap: two parts)
local cache = {}
local function findTarget(name: string): BasePart?
	-- 1.9.1: the Restaurant Worker works at any restaurant, so point at the nearest one
	if name == "Work_restaurant" then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local best, bestD = nil, math.huge
		for _, key in ipairs({ "pizza", "burger", "sushi", "taco" }) do
			local w = findTarget("Work_" .. key)
			local d = (w and root) and (w.Position - root.Position).Magnitude or math.huge
			if w and d < bestD then
				best, bestD = w, d
			end
		end
		return best
	end
	local p = cache[name]
	if p and p.Parent then
		return p
	end
	-- vacation checks (streaming): a far target isn't loaded; point at its shared position and look for the
	-- real part again every 2 s (not every frame)
	if p and p.Stand and os.clock() < p.Until then
		return p
	end
	p = workspace:FindFirstChild(name, true)
	if p and p:IsA("BasePart") then
		cache[name] = p
		return p
	end
	if Streaming.enabled() then
		local v = Streaming.spot(name)
		if v then
			local stand = { Position = v, Stand = true, Until = os.clock() + 2 }
			cache[name] = stand
			return stand :: any
		end
	end
	return nil
end

local t = 0
RunService.RenderStepped:Connect(function(dt)
	if not arrow or not arrow.Parent or not targetName then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local target = findTarget(targetName)
	if not root or not target then
		return
	end
	local flat = Vector3.new(target.Position.X - root.Position.X, 0, target.Position.Z - root.Position.Z)
	local dist = flat.Magnitude
	t += dt
	-- ground under your feet
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { char, arrow }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	local groundY = hit and hit.Position.Y or (root.Position.Y - 3)
	local near = dist < NEAR
	local metres = math.floor(dist * 0.28 + 0.5) -- 1 stud ≈ 0.28 m
	-- UI pass (Dec 13) #4: off the town map (Inventions Lab, Moon, castle, homes) the distance means nothing
	-- ("Go to work • 3554 m"): show only the goal, and no ground arrows
	local UP = Config.UIPass
	local offMap = UP ~= nil and UP.HideGoalDistanceOffMap == true
		and (dist > (UP.OffMapStuds or 1500) or root.Position.Y > (UP.OffMapAboveY or 500))
	if offMap then
		line.Text = currentText or ""
	else
		line.Text = (currentText or "") .. (near and ("  •  " .. G.Near) or ("  •  " .. string.format(G.Meters, metres)))
	end
	local dir = (near or dist < 0.01) and Vector3.new(0, 0, -1) or flat.Unit
	for _, p in ipairs(arrow:GetChildren()) do
		if p:IsA("BasePart") then
			local i = p:GetAttribute("Index")
			local side = p:GetAttribute("Side")
			p.Transparency = (near or offMap) and 1 or 0
			if not near and not offMap then
				-- each chevron sits further ahead; a wave of brightness runs toward the goal
				local ahead = 4.5 + (i - 1) * 3
				local pulse = UI.reducedMotion() and 0.15 or (0.5 + 0.5 * math.sin(t * 6 - i * 1.3))
				p.Transparency = 0.05 + 0.55 * (1 - pulse)
				local centre = Vector3.new(root.Position.X, groundY + 0.12, root.Position.Z) + dir * ahead
				local base = CFrame.lookAt(centre, centre + dir)
				-- two bars make a ">" pointing forward
				p.CFrame = base * CFrame.new(side * 0.85, 0, 0.55) * CFrame.Angles(0, math.rad(side * 40), 0)
			end
		end
	end
end)

task.spawn(function()
	-- the objective banner can appear/disappear any time (school bell)
	while true do
		task.wait(1)
		if state then
			refresh()
		end
	end
end)

return Guide
