-- ReturnPad (Dec 13, map/UI review item 10): a clear "🏠 Back to town" way out of the far-away places.
--   ReturnPad.pad(cf, spot, parent, onUse?, opts?)  a glowing floor pad with a sign and a hold prompt
--   ReturnPad.prompt(part, spot, onUse?, opts?)  the same prompt on a part that's already there (no new parts)
-- Both call WorldService.teleport(player, spot) on the server, with a short per-player cooldown.
-- If the spot doesn't exist (yet), it falls back to "lobby". Numbers: Config.OffMap. Text: Content.OffMap.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local WorldService = require(script.Parent.WorldService)
local BrainService = require(script.Parent.BrainService)

local ReturnPad = {}
local CO = Config.OffMap or {}
local TO = Content.OffMap or {}
local last = {} -- [player] = os.clock() of the last use

game:GetService("Players").PlayerRemoving:Connect(function(p)
	last[p] = nil
end)

local function go(player: Player, spot: string, onUse)
	if os.clock() - (last[player] or -999) < (CO.Cooldown or 3) then
		return
	end
	last[player] = os.clock()
	if onUse then
		pcall(onUse, player)
	end
	local key = WorldService.Spots[spot] and spot or "lobby"
	WorldService.teleport(player, key)
	if TO.Arrived then
		BrainService.toast(player, TO.Arrived)
	end
end

function ReturnPad.prompt(p: BasePart, spot: string, onUse, opts): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "ReturnPrompt"
	pp.ActionText = TO.PadAction or "Back to town"
	pp.ObjectText = TO.PadObject or "🏠"
	pp.HoldDuration = CO.HoldDuration or 0.3
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = (opts and opts.distance) or CO.PromptDistance or 10
	pp.Parent = p
	pp.Triggered:Connect(function(player)
		go(player, spot, onUse)
	end)
	return pp
end

function ReturnPad.pad(cf: CFrame, spot: string, parent: Instance, onUse, opts): BasePart
	local size = CO.PadSize or 6
	local pad = Instance.new("Part")
	pad.Name = "ReturnPad"
	pad.Shape = Enum.PartType.Cylinder
	pad.Anchored = true
	pad.CanCollide = false
	pad.CastShadow = false
	pad.Material = Enum.Material.Neon
	pad.Color = CO.PadColor or Color3.fromRGB(90, 230, 160)
	pad.Transparency = 0.15
	pad.Size = Vector3.new(0.2, size, size)
	pad.CFrame = CFrame.new(cf.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pad.Parent = parent
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = pad.Color, 12, 1.5, false
	light.Parent = pad
	-- a floating sign (no extra parts); readable in any light
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 48)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	bb.MaxDistance = 80
	bb.LightInfluence = 0
	bb.Parent = pad
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(15, 20, 30)
	t.BackgroundTransparency = 0.15
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.TextStrokeTransparency = 0
	t.Font = Enum.Font.GothamBold
	t.TextSize = 22
	t.Text = TO.PadSign or "🏠 Back to town"
	t.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = t
	ReturnPad.prompt(pad, spot, onUse, opts)
	return pad
end

return ReturnPad
