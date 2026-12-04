-- WorldLabels (batch 3, coordinator #7: "the labels floating above things look bad"): one clean style for
-- every floating label in the town (BillboardGuis): shown only when you're close, never huge, and the text
-- sits on a dark rounded pill like the batch 2 UI kit, so it reads on any background on a phone.
-- Left alone: lamp glows ("Flare"), player tags ("Overhead", "JobTitle"), far beacons (MaxDistance >= 1000),
-- anything under a character, under the camera, or tagged with the attribute KeepStyle.
-- Numbers: Config.WorldLabels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local WorldLabels = {}
local CW = Config.WorldLabels
local SKIP = { Flare = true, Overhead = true, JobTitle = true, Icon = true } -- Icon: picture markers, not text

local function skip(b: BillboardGui): boolean
	if SKIP[b.Name] or b:GetAttribute("KeepStyle") or b.MaxDistance >= 1000 then
		return true
	end
	if b:IsDescendantOf(workspace.CurrentCamera) then
		return true
	end
	local model = b:FindFirstAncestorWhichIsA("Model")
	if model and Players:GetPlayerFromCharacter(model) then
		return true -- a player's own tags
	end
	if model and model:FindFirstChildOfClass("Humanoid") then
		b.MaxDistance = math.min(b.MaxDistance, CW.NpcDistance) -- townspeople's name tags: only up close, no restyle
		return true
	end
	return false
end

local function pill(l: TextLabel)
	if l:GetAttribute("Pill") or l.BackgroundTransparency < 0.9 or l.Text == "" then
		return
	end
	l:SetAttribute("Pill", true)
	l.BackgroundColor3 = CW.PillColor
	l.BackgroundTransparency = CW.PillTransparency
	l.Font = Enum.Font.GothamBold
	l.TextStrokeTransparency = 1
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.35, 0)
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Color3.new(1, 1, 1)
	s.Transparency = 0.75
	s.Thickness = 1.5
	s.Parent = l
	if not l:FindFirstChildOfClass("UIPadding") then
		local p = Instance.new("UIPadding")
		p.PaddingLeft, p.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
		p.PaddingTop, p.PaddingBottom = UDim.new(0.08, 0), UDim.new(0.08, 0)
		p.Parent = l
	end
end

local function style(b: BillboardGui)
	if b:GetAttribute("WLDone") or skip(b) then
		return
	end
	b:SetAttribute("WLDone", true)
	b.MaxDistance = math.min(b.MaxDistance, CW.MaxDistance)
	-- never huge: cap the width in studs (keep the shape)
	local sx = b.Size.X.Scale
	if sx > CW.MaxStuds then
		local k = CW.MaxStuds / sx
		b.Size = UDim2.new(sx * k, b.Size.X.Offset, b.Size.Y.Scale * k, b.Size.Y.Offset)
	end
	local ox = b.Size.X.Offset
	if ox > CW.MaxPixels then
		local k = CW.MaxPixels / ox
		b.Size = UDim2.new(b.Size.X.Scale, ox * k, b.Size.Y.Scale, b.Size.Y.Offset * k)
	end
	for _, d in ipairs(b:GetDescendants()) do
		if d:IsA("TextLabel") then
			pill(d)
		end
	end
	-- labels whose text arrives later
	b.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") then
			task.defer(pill, d)
		end
	end)
end

function WorldLabels.start()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BillboardGui") then
			style(d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("BillboardGui") then
			task.defer(style, d) -- after its contents are parented
		end
	end)
end

task.spawn(WorldLabels.start)
local _ = UI
return WorldLabels
