-- Buddy.lua (vacation feature #3, Dec 13 — written without Studio, NOT play-tested yet)
-- The 🤝 Buddies screen, Roblox's own invite prompt (only on the player's tap) and the split-brain beam.
-- The server (Services/BuddyService.lua) decides every reward; this file only shows things.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local player = Players.LocalPlayer
local TB = Content.Buddy
local CB = Config.Buddy
local C = UI.Colors

local Buddy = {}
Buddy.phoneOpts = nil -- set by Stations (opens inside the phone with a Home button)

local function enabled(): boolean
	return CB ~= nil and CB.Enabled == true
end

-- Roblox's invite prompt. Nothing is rewarded for sending; the server only counts prompts (spam cap).
function Buddy.invite()
	if not enabled() then
		return
	end
	local Social = game:GetService("SocialService")
	local okCan, can = pcall(function()
		return Social:CanSendGameInviteAsync(player)
	end)
	if not okCan or not can then
		UI.toast(TB.CantInvite, C.bad)
		return
	end
	local r = Remote.call("buddy_invite")
	if not r or not r.ok then
		UI.toast("⛔ " .. tostring(r and r.msg or TB.Off), C.bad)
		return
	end
	local ok, err = pcall(function()
		local opts = Instance.new("ExperienceInviteOptions")
		opts.PromptMessage = r.message or TB.PromptMessage
		if typeof(r.launchData) == "string" then
			opts.LaunchData = r.launchData
		end
		if typeof(r.messageId) == "string" then
			opts.InviteMessageId = r.messageId
		end
		Social:PromptGameInvite(player, opts)
	end)
	if not ok then
		warn("[Buddy] invite prompt: " .. tostring(err))
		UI.toast(TB.CantInvite, C.bad)
	end
end

function Buddy.open()
	if not enabled() then
		UI.toast(TB.Off)
		return
	end
	local r = Remote.call("buddy_state")
	if not r or not r.ok then
		UI.toast("⛔ " .. tostring(r and r.msg or TB.Off), C.bad)
		return
	end
	local opts = Buddy.phoneOpts and Buddy.phoneOpts(Color3.fromRGB(90, 170, 255)) or { color = Color3.fromRGB(90, 170, 255) }
	local m = UI.modal(TB.Title, opts)
	local light = Color3.new(1, 1, 1)
	-- the together bar
	local need = math.max(1, tonumber(r.need) or 300)
	local secs = math.clamp(tonumber(r.together) or 0, 0, need)
	UI.label(m.content, secs > 0 and string.format(TB.Together, math.floor(secs / 60), math.floor(need / 60)) or TB.NobodyYet, { LayoutOrder = 1, TextColor3 = light })
	local bar = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 40, 55), Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 2, Parent = m.content })
	UI.corner(bar, 7)
	local fill = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(90, 170, 255), Size = UDim2.fromScale(math.clamp(secs / need, 0.02, 1), 1), Parent = bar })
	UI.corner(fill, 7)
	-- the big invite button (never scrambled: it's plain text set here)
	if r.animal then
		UI.button(m.content, "🤝➕", Buddy.invite, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, math.max(UI.minTouch(), 64)), TextSize = UI.textSize(30), BackgroundColor3 = C.good })
	else
		UI.button(m.content, TB.Invite, Buddy.invite, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, math.max(UI.minTouch(), 56)), TextSize = UI.textSize(20), BackgroundColor3 = C.good })
		UI.label(m.content, string.format(TB.Free, r.referralCoins or 0, r.maxReferrals or 0), { LayoutOrder = 4, TextColor3 = C.muted or light, TextSize = UI.textSize(13) })
		UI.label(m.content, TB.Rewards, { LayoutOrder = 5, TextColor3 = light })
		local names = Content.Cosmetics.Names
		local function line(key: string, have: boolean, order: number)
			local nm = names[key] or { "🎁", key }
			UI.label(m.content, nm[1] .. " " .. nm[2] .. (have and ("   " .. TB.Owned) or ""), { LayoutOrder = order, TextColor3 = have and C.good or light, TextSize = UI.textSize(14) })
		end
		line("buddy_cap", r.cap, 6)
		line("buddy_trail", r.trail, 7)
		line("buddy_gold", r.gold, 8)
		UI.label(m.content, string.format(TB.Days, r.days or 0), { LayoutOrder = 9, TextColor3 = light })
		UI.label(m.content, string.format(TB.FriendCoinsToday, r.coinsToday or 0, r.coinsMax or 0), { LayoutOrder = 10, TextColor3 = C.muted or light, TextSize = UI.textSize(13) })
		UI.label(m.content, TB.SplitHow, { LayoutOrder = 11, TextColor3 = C.muted or light, TextSize = UI.textSize(13) })
	end
	m.focus()
end

---------------------------------------------------------------------
-- the split-brain beam (drawn on this client for every pair the server marks with SplitWith)
---------------------------------------------------------------------
local beams = {} -- [gainPlayer] = { beam, a0, a1, partnerId }

local function clear(p)
	local b = beams[p]
	if b then
		b.beam:Destroy()
		b.a0:Destroy()
		b.a1:Destroy()
		beams[p] = nil
	end
end

local function rootOf(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function update()
	if not enabled() then
		for p in pairs(beams) do
			clear(p)
		end
		return
	end
	local low = UI.settings and UI.settings.lowGraphics == true
	for _, g in ipairs(Players:GetPlayers()) do
		local id = g:GetAttribute("SplitWith")
		local partner = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
		local gr, pr = rootOf(g), partner and rootOf(partner)
		local b = beams[g]
		if not (gr and pr) then
			clear(g)
		elseif not b or b.partnerId ~= id or b.a0.Parent ~= gr or b.a1.Parent ~= pr then
			clear(g)
			local a0 = Instance.new("Attachment")
			a0.Name = "SplitA0"
			a0.Parent = gr
			local a1 = Instance.new("Attachment")
			a1.Name = "SplitA1"
			a1.Parent = pr
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a0, a1
			-- a cool blue half (smart) and a cartoon pink half (silly)
			beam.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 170, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 160, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 110, 200)),
			})
			beam.Width0, beam.Width1 = low and 0.12 or 0.35, low and 0.12 or 0.35
			beam.LightEmission = low and 0 or 0.6
			beam.Transparency = NumberSequence.new(0.25)
			beam.FaceCamera = true
			beam.Segments = low and 1 or 10
			beam.CurveSize0, beam.CurveSize1 = low and 0 or 2, low and 0 or -2
			beam.Parent = a0
			beams[g] = { beam = beam, a0 = a0, a1 = a1, partnerId = id }
		end
	end
	for p in pairs(beams) do
		if not p.Parent then
			clear(p)
		end
	end
end

task.spawn(function()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 1 then
			acc = 0
			pcall(update)
		end
	end)
end)

return Buddy
