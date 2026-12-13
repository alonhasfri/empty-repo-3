-- Cutscenes3 (batch 3): the redone cinematic cutscenes, built on Client/Cine.lua.
--   promoted(d)   PROMOTED! : camera from your feet up to a hero shot, spotlights sweep behind you, a flash,
--                 confetti, the title and your new job title, applause, then a pull-back. ~5 s (phones ~3.8 s).
--   transform(d)  becoming an animal: smoke, a spin around you, POOF, a low shot of your new animal body, the
--                 title, then the usual toasts (new form, book). ~4 s (phones ~3 s).
--   intro(onDone) first join: high over the town with the title, a glide over the smart side and the silly
--                 side, then down behind you for the door choice. ~8 s (phones ~6 s).
-- All skippable (Skip, Backspace, gamepad B). Reduced Motion: no flights or shakes. Text: Content.Cutscenes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Content = require(ReplicatedStorage.Shared.Content)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)
local Cine = require(script.Parent.Cine)

local Cutscenes3 = {}
local player = Players.LocalPlayer
local TC = Content.Cutscenes

local function rootCF(): CFrame?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.CFrame or nil
end

local function stagePart(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = workspace.CurrentCamera
	return p
end

---------------------------------------------------------------------
-- PROMOTED!
---------------------------------------------------------------------
function Cutscenes3.promoted(d)
	local cf = rootCF()
	if not cf then
		return
	end
	local CT = Content.Careers
	local props = {}
	local hl
	local s = Cine.begin({
		phoneScale = 0.75,
		onDone = function()
			RunService:UnbindFromRenderStep("BrainSpotlights")
			for _, p in ipairs(props) do
				p:Destroy()
			end
			if hl then
				hl:Destroy()
			end
		end,
	})
	local pos = cf.Position
	local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	-- two spotlight beams behind you, sweeping
	local beams = {}
	for _, side in ipairs({ -1, 1 }) do
		local b = stagePart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(60, 3, 3), Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon, Transparency = 0.75 })
		table.insert(props, b)
		table.insert(beams, { part = b, side = side })
	end
	local t0 = os.clock()
	RunService:BindToRenderStep("BrainSpotlights", Enum.RenderPriority.Camera.Value - 1, function()
		local t = os.clock() - t0
		for _, bm in ipairs(beams) do
			local swing = math.sin(t * 2 + bm.side) * 0.35
			local foot = pos - fwd * 6 + right * bm.side * 6 - Vector3.new(0, 2.5, 0)
			local dir = (Vector3.new(0, 1, 0) + right * (swing + bm.side * 0.25) - fwd * 0.2).Unit
			bm.part.CFrame = CFrame.lookAt(foot + dir * 30, foot + dir * 31) * CFrame.Angles(0, math.rad(90), 0)
		end
	end)
	-- 1: from the feet up to the hero shot
	local head = pos + Vector3.new(0, 1.5, 0)
	s:shot(CFrame.lookAt(pos + fwd * 5 - Vector3.new(0, 2.2, 0), pos - Vector3.new(0, 2.5, 0)), 0)
	s:fov(55, 0)
	s:sound("Fanfare", 0.6)
	s:shot(CFrame.lookAt(pos + fwd * 7 + Vector3.new(0, 0.5, 0) + right * 1.5, head), s:t(1.3), Enum.EasingStyle.Quad)
	s:fov(42, s:t(1.3))
	if not s:wait(s:t(1.35)) then
		return
	end
	-- 2: flash, confetti, title, applause
	s:shake(2, 0.3)
	s:flash(Color3.new(1, 1, 1), 0.5)
	if player.Character then
		hl = Instance.new("Highlight")
		hl.FillColor, hl.OutlineColor = Color3.new(1, 1, 1), Color3.fromRGB(255, 215, 60)
		hl.FillTransparency = 0.1
		hl.Parent = player.Character
		TweenService:Create(hl, TweenInfo.new(0.8), { FillTransparency = 1 }):Play()
	end
	Cine.confetti(head + Vector3.new(0, 3, 0))
	s:sound("LevelUp", 0.8)
	s:sound("Applause", 0.5)
	s:title(TC.PromotedTitle, Color3.fromRGB(255, 215, 60), "💼 " .. tostring(d.title or ""))
	if not s:wait(s:t(1.9)) then
		return
	end
	-- 3: pull back, the perk line
	s:clearTitle()
	s:caption(string.format(CT.PromotedSub, tonumber(d.payPercent) or 50))
	s:shot(CFrame.lookAt(pos + fwd * 16 + Vector3.new(0, 5, 0) - right * 4, head), s:t(1.4))
	s:fov(60, s:t(1.4))
	if not s:wait(s:t(1.5)) then
		return
	end
	s:finish()
end

---------------------------------------------------------------------
-- becoming an animal
---------------------------------------------------------------------
function Cutscenes3.transform(d, after)
	local cf = rootCF()
	if not cf then
		if after then
			after()
		end
		return
	end
	local s = Cine.begin({
		phoneScale = 0.75,
		onDone = function()
			Cine.hideChar(false)
			if after then
				after()
			end
		end,
	})
	local pos = cf.Position
	local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	-- 1: smoke hides you, the camera spins around
	Cine.hideChar(true)
	Cine.burst(pos, Color3.fromRGB(235, 235, 240), 40, "smoke")
	s:sound("SlideWhistle", 0.7)
	s:title(TC.AnimalTop, Color3.fromRGB(255, 90, 90))
	local startDeg = math.deg(math.atan2(fwd.Z, fwd.X))
	s:orbit(pos, 9, 3, startDeg, startDeg + 360, s:t(1.4))
	s:shake(1.5, s:t(1.4))
	if not s:wait(s:t(1.4)) then
		return
	end
	-- 2: POOF, low camera looking up at the new you
	s:unfollow()
	s:clearTitle()
	s:shot(CFrame.lookAt(pos + fwd * 6 - Vector3.new(0, 2, 0), pos + Vector3.new(0, 1, 0)), 0)
	s:fov(50, 0)
	s:sound("Poof", 0.9)
	Cine.burst(pos, Color3.fromRGB(240, 240, 245), 50, "smoke")
	Cine.confetti(pos + Vector3.new(0, 2, 0))
	s:flash(Color3.new(1, 1, 1), 0.35)
	Cine.hideChar(false)
	s:fov(62, 0.15)
	task.delay(0.15, function()
		if not s.done then
			s:fov(50, 0.3)
		end
	end)
	if not s:wait(s:t(0.6)) then
		return
	end
	-- 3: pull back with the title
	s:sound("CartoonBoing", 0.8)
	local name = string.upper(tostring(d.name or "?"))
	s:title(string.format(TC.AnimalTitle, name), Color3.fromRGB(255, 215, 60), tostring(d.emoji or "") .. "  " .. tostring(d.sub or ""))
	s:shot(CFrame.lookAt(pos + fwd * 12 + Vector3.new(0, 4, 0), pos + Vector3.new(0, 1, 0)), s:t(1.6))
	if not s:wait(s:t(1.8)) then
		return
	end
	s:finish()
end

---------------------------------------------------------------------
-- the first-join intro
---------------------------------------------------------------------
function Cutscenes3.intro(onDone)
	local cf = rootCF()
	local r = Remote.call("places")
	local gainP, loseP
	for _, p in ipairs((r and r.places) or {}) do
		if p.key == "gain" then
			gainP = Vector3.new(p.x, 0, p.z)
		elseif p.key == "lose" then
			loseP = Vector3.new(p.x, 0, p.z)
		end
	end
	local me = cf and cf.Position or Vector3.new(0, 3, 0)
	gainP = gainP or me + Vector3.new(120, 0, 0)
	loseP = loseP or me - Vector3.new(120, 0, 0)
	local s = Cine.begin({
		phoneScale = 0.75,
		onDone = function()
			if onDone then
				task.spawn(onDone)
			end
		end,
	})
	local center = (gainP + loseP) / 2
	-- 1: high in the sky, the title drops in
	s:fade(1, 0)
	s:shot(CFrame.lookAt(center + Vector3.new(0, 300, 260), center), 0)
	s:fade(0, 0.6)
	s:sound("Fanfare", 0.5)
	s:shot(CFrame.lookAt(center + Vector3.new(0, 150, 170), center), s:t(2.6), Enum.EasingStyle.Quad)
	s:title(TC.IntroTitle, Color3.fromRGB(255, 120, 190), TC.IntroSub)
	if not s:wait(s:t(2.6)) then
		return
	end
	s:clearTitle()
	-- 2: the smart side
	s:caption(TC.IntroGain)
	s:shot(CFrame.lookAt(gainP + Vector3.new(-40, 45, 60), gainP + Vector3.new(0, 10, 0)), s:t(1.8))
	s:sound("BadgeSparkle", 0.5)
	if not s:wait(s:t(1.9)) then
		return
	end
	-- 3: the silly side
	s:caption(TC.IntroLose)
	s:shot(CFrame.lookAt(loseP + Vector3.new(40, 45, 60), loseP + Vector3.new(0, 10, 0)), s:t(1.8))
	s:sound("CartoonBoing", 0.6)
	if not s:wait(s:t(1.9)) then
		return
	end
	-- 4: down behind you
	s:caption(TC.IntroYou)
	local back = cf and (cf.Position - cf.LookVector * 12 + Vector3.new(0, 5, 0)) or (me + Vector3.new(0, 8, 14))
	s:shot(CFrame.lookAt(back, me + Vector3.new(0, 2, 0)), s:t(1.6), Enum.EasingStyle.Quad)
	if not s:wait(s:t(1.8)) then
		return
	end
	s:finish()
end

---------------------------------------------------------------------
-- batch 4: a Brain Road milestone reached (Gain): a short celebration, no camera move. ~2.5 s.
---------------------------------------------------------------------
function Cutscenes3.milestone(ms)
	if Cine.isPlaying() then
		return
	end
	local s = Cine.begin({ bars = false, freeze = false, hideModals = false, phoneScale = 0.8 })
	s:sound("Fanfare", 0.5)
	s:flash(Color3.fromRGB(255, 240, 180), 0.4)
	s:title(string.format(TC.Unlocked, tostring(ms.icon), tostring(ms.name)), Color3.fromRGB(255, 215, 60), tostring(ms.gives))
	local cf = rootCF()
	if cf then
		Cine.confetti(cf.Position + Vector3.new(0, 4, 0))
	end
	if not s:wait(s:t(2.6)) then
		return
	end
	s:finish()
end

---------------------------------------------------------------------
-- batch 4: the ending party (both endings worth the same). ~6 s (phones ~4.5 s).
---------------------------------------------------------------------
-- UI review D (Dec 13): the rewards as big colourful cards that pop in one by one in the lower middle (under the
-- title, above the black bar). Removed with the scene. Config.UIPassEnding, Content.UIPassEnding.
local function rewardCards(s, d, smart: boolean)
	local CE = Config.UIPassEnding
	local TX = Content.UIPassEnding
	local cards = {
		{ TX.CoinsIcon, string.format(TX.Coins, tonumber(d.coins) or 0) },
		{ TX.PrestigeIcon, string.format(TX.Prestige, tonumber(d.prestige) or 0) },
	}
	if d.trophy then
		local nm = Content.Cosmetics.Names[d.trophy] or { "🏆", "" }
		table.insert(cards, { nm[1], string.format(TX.TrophyNew, nm[2]) })
	end
	local cols = smart and CE.Smart or CE.Chaos
	local sz = s.phone and CE.CardSizePhone or CE.CardSize
	local w, h, gap = sz[1], sz[2], CE.Gap
	local total = #cards * w + (#cards - 1) * gap
	local barH = Config.Cutscenes.Letterbox
	local vp = s.cam.ViewportSize
	-- fit the row on narrow / short screens, but never below 0.875 (the label stays readable)
	local room = vp.Y * (1 - barH - 0.57) - 14 -- from under the title (ends at 0.55) to above the bar
	local scale = math.clamp(math.min(vp.X * 0.94 / total, room / (h + 10)), 0.875, 1)
	local holder = UI.new("Frame", { Name = "RewardCards", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1 - barH, -14), Size = UDim2.fromOffset(total, h + 10), ZIndex = 7, Parent = s.gui }, {
		UI.new("UIScale", { Scale = scale }),
	})
	task.spawn(function()
		for i, c in ipairs(cards) do
			if s.done or not holder.Parent then
				return
			end
			local col = cols[i] or cols[1]
			local card = UI.new("Frame", { Name = "Card" .. i, BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((i - 1) * (w + gap) + w / 2, h / 2), Size = UDim2.fromOffset(w, h), ZIndex = 7, Parent = holder }, {
				UI.new("UICorner", { CornerRadius = UDim.new(0, 18) }),
				UI.new("UIStroke", { Color = CE.Outline, Thickness = 3, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.82, 0.82, 0.82)) }),
			})
			UI.new("TextLabel", { Name = "Icon", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.05), Size = UDim2.fromScale(1, 0.5), Font = Enum.Font.FredokaOne, TextScaled = true, Text = c[1], TextColor3 = Color3.new(1, 1, 1), ZIndex = 8, Parent = card })
			UI.new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Position = UDim2.new(0, 6, 0.55, 0), Size = UDim2.new(1, -12, 0.41, 0), Font = Enum.Font.FredokaOne, TextScaled = true, TextWrapped = true, Text = c[2], TextColor3 = Color3.new(1, 1, 1), ZIndex = 8, Parent = card }, {
				UI.new("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = s.phone and 18 or 22 }),
				UI.new("UIStroke", { Thickness = 2, Color = CE.Outline }),
			})
			if UI.addLip then
				UI.addLip(card, CE.Outline, 4)
			end
			if not s.calm then
				local sc = UI.new("UIScale", { Scale = 0.2, Parent = card })
				TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			s:sound("Pop", 0.6)
			if not s:wait(CE.PopEvery) then
				return
			end
		end
	end)
	return holder
end

function Cutscenes3.party(d)
	local TE = Content.Endgame
	local smart = d.kind == "smart"
	local cf = rootCF()
	local center = cf and cf.Position or Vector3.new(0, 5, 0)
	local cardsF
	local s = Cine.begin({
		phoneScale = 0.75,
		onDone = function()
			if cardsF then
				cardsF:Destroy()
			end
		end,
	})
	s:sound(smart and "Fanfare" or "GoofyHorn", 0.7)
	s:orbit(center, 26, 14, 0, 220, s:t(5.5))
	s:title(smart and TE.SmartTitle or TE.ChaosTitle, smart and Color3.fromRGB(255, 215, 60) or Color3.fromRGB(255, 90, 200), smart and TE.SmartSub or TE.ChaosSub)
	local colors = smart and { Color3.fromRGB(255, 220, 90), Color3.fromRGB(120, 220, 255), Color3.new(1, 1, 1) } or { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 255, 140), Color3.fromRGB(255, 230, 40), Color3.fromRGB(90, 140, 255) }
	for i = 1, 8 do
		local p = center + Vector3.new(math.random(-18, 18), (smart and 25 or 6) + math.random(0, 10), math.random(-18, 18))
		Cine.burst(p, colors[(i % #colors) + 1], smart and 50 or 30)
		if smart then
			s:sound("Pop", 0.4)
		else
			s:flash(colors[(i % #colors) + 1], 0.25) -- disco
		end
		if i == 3 and Config.UIPassEnding and Config.UIPassEnding.RewardCards then
			cardsF = rewardCards(s, d, smart)
			s:sound("Applause", 0.5)
		elseif i == 3 then
			local line = string.format(TE.Reward, tonumber(d.coins) or 0, tonumber(d.prestige) or 0)
			if d.trophy then
				local nm = Content.Cosmetics.Names[d.trophy] or { "", "" }
				line = line .. "  " .. string.format(TE.Trophy, nm[1], nm[2])
			end
			s:caption(line)
			s:sound("Applause", 0.5)
		end
		if not s:wait(s:t(0.65)) then
			return
		end
	end
	s:wait(s:t(0.8))
	s:finish()
end

-- test hook for Studio: fire with "promoted", "transform" or "intro"
local hook = Instance.new("BindableEvent")
hook.Name = "CutsceneTestHook"
hook.Event:Connect(function(which)
	if which == "promoted" then
		Cutscenes3.promoted({ title = "Shift Lead", payPercent = 50 })
	elseif which == "transform" then
		Cutscenes3.transform({ name = "Dog", emoji = "🐶", sub = "bro is a dog now" })
	elseif which == "intro" then
		Cutscenes3.intro()
	elseif which == "party_smart" or which == "party_chaos" then
		Cutscenes3.party({ kind = string.sub(which, 7), coins = 1000, prestige = 1, trophy = which == "party_smart" and "trophy_smart" or "trophy_chaos" })
	elseif which == "milestone" then
		Cutscenes3.milestone(Content.BrainRoad.Gain[3])
	end
end)
hook.Parent = script

return Cutscenes3
