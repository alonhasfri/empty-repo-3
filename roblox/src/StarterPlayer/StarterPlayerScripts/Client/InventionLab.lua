-- InventionLab (batch 4, coordinator #10), the client half: the arrival reveal, looking at machines, and the card.
--   * arriving: a short skippable camera sweep over the hall that ends on the invention you picked
--   * PC: point at a machine to light it up (with its name); click to open its card
--   * phone: the first tap lights a machine up, a second tap on it opens the card
--   * the card: what it does, how to build it (its own minigame), BUILD, and a way back to town
-- Server: ServerScriptService/Services/InventionLab.lua. Text: Content.InventionLab.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)
local Cine = require(script.Parent.Cine)
local Minigames = require(script.Parent.Minigames)

local InventionLab = {}
local player = Players.LocalPlayer
local TL = Content.InventionLab
local CENTER = Config.InventionLab.Center

local hl = Instance.new("Highlight")
hl.FillColor = Color3.fromRGB(255, 230, 120)
hl.OutlineColor = Color3.fromRGB(255, 255, 255)
hl.FillTransparency = 0.7
hl.DepthMode = Enum.HighlightDepthMode.Occluded
local hovered: Model? = nil

local function inHall(): boolean
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r ~= nil and (r.Position - CENTER).Magnitude < Config.InventionLab.Radius + 60
end

local function exhibitFrom(inst: Instance?): Model?
	while inst and inst ~= workspace do
		if inst:IsA("Model") and CollectionService:HasTag(inst, "InvExhibit") then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local function exhibit(key: string): Model?
	for _, m in ipairs(CollectionService:GetTagged("InvExhibit")) do
		if m:GetAttribute("Key") == key then
			return m
		end
	end
	return nil
end

local function setHover(m: Model?)
	hovered = m
	hl.Adornee = m
	hl.Parent = m and workspace.CurrentCamera or nil
end

-- the card
function InventionLab.card(key: string)
	local r = Remote.call("invlab_info", { key = key })
	if not r or not r.ok then
		return
	end
	local m = UI.modal(r.icon .. " " .. r.name, { color = Color3.fromRGB(40, 150, 200) })
	InventionLab.openCard = m
	UI.label(m.content, string.format(TL.Does, tostring(r.does)), { LayoutOrder = 1 })
	UI.label(m.content, string.format(TL.How, tostring(r.gameTitle), tostring(r.gameHow)), { LayoutOrder = 2, TextColor3 = UI.T.muted })
	if r.done then
		UI.label(m.content, TL.Done, { LayoutOrder = 3, TextColor3 = UI.Colors.good })
	end
	if r.active then
		UI.label(m.content, TL.Active, { LayoutOrder = 4, TextColor3 = UI.Colors.gold })
	end
	UI.button(m.content, TL.Build, function()
		m.close() -- the minigame takes the screen (pop-ups wait their turn otherwise)
		InventionLab.build(key, r)
	end, { LayoutOrder = 10, BackgroundColor3 = UI.Colors.good, Size = UDim2.new(1, 0, 0, 56) })
	UI.button(m.content, TL.BackHome, function()
		m.close()
		InventionLab.home()
	end, { LayoutOrder = 11 })
	m.focus()
end

function InventionLab.build(key: string, r)
	local open = InventionLab.openCard
	if open and open.alive and open.alive() then
		open.close()
	end
	task.delay(0.2, function()
		local info = Remote.call("invlab_build", { key = key })
		if info and info.ok and info.minigame then
			Minigames.play(info, {
				story = r.icon .. " " .. r.name,
				onResult = function(res) -- vacation fixes: show the server's note (e.g. the lab cooling down)
					if res and res.msg then
						UI.toast(tostring(res.msg), UI.Colors.bad, 5)
					end
				end,
			})
		elseif info and info.msg then
			UI.toast(tostring(info.msg), UI.Colors.bad)
		end
	end)
end

function InventionLab.home()
	do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local ring = workspace:FindFirstChild("InventionLab") and workspace.InventionLab:FindFirstChild("PortalTrigger")
		if root and ring then
			player.Character:PivotTo(CFrame.new(ring.Position)) -- step into the portal
		end
	end
end

-- the arrival reveal (~5 s, ~3.8 s on phones)
local function reveal(key: string, arrive: Vector3)
	local target = exhibit(key)
	local s = Cine.begin({
		phoneScale = 0.75,
		onDone = function()
			if target then
				setHover(target)
			end
			InventionLab.card(key)
			-- vacation fixes: the hint used to show during the cutscene, hidden behind it
			UI.toast(UI.isPhone() and TL.Look or TL.LookPC, nil, 5)
		end,
	})
	s:shot(CFrame.lookAt(arrive + Vector3.new(0, 26, 20), CENTER), 0)
	s:sound("Whoosh", 0.5)
	s:title(TL.Reveal, Color3.fromRGB(120, 230, 255), TL.RevealSub)
	s:orbit(CENTER, 30, 20, 90, 90 + 200, s:t(2.6))
	if not s:wait(s:t(2.7)) then
		return
	end
	s:unfollow()
	s:clearTitle()
	if target and target.PrimaryPart then
		local pos = target.PrimaryPart.Position
		local toCenter = (Vector3.new(CENTER.X, pos.Y, CENTER.Z) - pos).Unit
		s:shot(CFrame.lookAt(pos + toCenter * 14 + Vector3.new(0, 9, 0), pos + Vector3.new(0, 6, 0)), s:t(1.4))
		setHover(target)
		s:sound("SecretChime", 0.5)
	end
	if not s:wait(s:t(1.6)) then
		return
	end
	s:finish()
end

Remote.on("invLabArrive", function(d)
	task.spawn(reveal, tostring(d.key), typeof(d.arrive) == "Vector3" and d.arrive or CENTER)
end)

-- looking at machines
local function hitAt(screen: Vector2, fromTouch: boolean?): Model?
	local cam = workspace.CurrentCamera
	-- vacation fixes: touch positions don't include the top bar, so they need ScreenPointToRay
	-- (taps on phones used to aim too high)
	local ray = fromTouch and cam:ScreenPointToRay(screen.X, screen.Y) or cam:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, cam }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 120, params)
	return hit and exhibitFrom(hit.Instance) or nil
end

RunService.RenderStepped:Connect(function()
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return -- phones use taps
	end
	if not inHall() or Cine.isPlaying() then
		if hovered then
			setHover(nil)
		end
		return
	end
	local m = hitAt(UserInputService:GetMouseLocation() - Vector2.new(0, 0))
	if m ~= hovered then
		setHover(m)
		if m then
			UI.sound("Click", 0.15)
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not inHall() or Cine.isPlaying() or UI.isModalOpen() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if hovered then
			InventionLab.card(hovered:GetAttribute("Key"))
		end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		local m = hitAt(Vector2.new(input.Position.X, input.Position.Y), true)
		if m and m == hovered then
			InventionLab.card(m:GetAttribute("Key")) -- second tap: open
		elseif m then
			setHover(m) -- first tap: light it up
			UI.sound("Click", 0.2)
		end
	end
end)

-- test hook for Studio: fire with a key to open its card, or "hover:<key>" to light one up
local hook = Instance.new("BindableEvent")
hook.Name = "InvLabTestHook"
hook.Event:Connect(function(arg: string)
	if string.sub(arg, 1, 6) == "build:" then
		InventionLab.build(string.sub(arg, 7), { icon = "🔧", name = "" })
	elseif string.sub(arg, 1, 6) == "hover:" then
		setHover(exhibit(string.sub(arg, 7)))
	else
		InventionLab.card(arg)
	end
end)
hook.Parent = script

return InventionLab
