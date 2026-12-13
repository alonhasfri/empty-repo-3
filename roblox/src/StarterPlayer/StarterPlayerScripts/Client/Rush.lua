-- Rush.lua (vacation feature #1, Dec 13 — written without Studio, NOT play-tested yet)
-- The Brainrot Rush / Focus Rush / picture Rush screen: intro → 30 s round → result → (rest card).
-- The server (Services/RushService.lua) deals the cards, knows the right one and pays once at the end.
-- Nothing auto-starts: every round begins with a tap on Start / Again.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local _player = Players.LocalPlayer
local TR = Content.Rush
local C = UI.Colors

local Rush = {}
Rush.route = nil -- set by Stations: opens another app / station (the "Go outside" buttons)
Rush.onEvent = nil -- set by Stations: tutorial progress ("rush")

local COLORS = {
	lose = Color3.fromRGB(255, 40, 120),
	gain = Color3.fromRGB(40, 140, 230),
	animal = Color3.fromRGB(200, 140, 80),
}

local current = nil -- the open screen's state (one at a time)

local function tween(obj, seconds: number, props)
	if UI.reducedMotion() then
		for k, v in pairs(props) do
			obj[k] = v
		end
		return
	end
	TweenService:Create(obj, TweenInfo.new(seconds, Enum.EasingStyle.Quad), props):Play()
end

local function toast(r)
	if r and r.msg then
		UI.toast("⛔ " .. r.msg, C.bad)
	end
end

local function big(parent, text: string, order: number, color: Color3?)
	return UI.label(parent, text, {
		LayoutOrder = order,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = UI.textSize(26),
		Font = UI.T.title,
		TextColor3 = color or Color3.new(1, 1, 1),
	})
end

local function small(parent, text: string, order: number, color: Color3?)
	return UI.label(parent, text, {
		LayoutOrder = order,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = UI.textSize(14),
		TextColor3 = color or C.muted or Color3.fromRGB(190, 190, 205),
	})
end

local function row(parent, order: number, height: number)
	return UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order, Parent = parent }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.02, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

---------------------------------------------------------------------
-- screens
---------------------------------------------------------------------
local showIntro, playRound, showResult

-- the rest card: "Go outside?" with three other things to do; Again counts down
local function restButtons(st, parent, order: number, rest: number)
	local apps = st.mode == "gain" and TR.GoOutsideGain or TR.GoOutsideApps
	local r = row(parent, order, math.max(UI.minTouch(), 52))
	for i, a in ipairs(apps) do
		local text = a.text
		if st.mode == "animal" then
			text = string.match(a.text, "^(%S+)") or a.text -- animals can't read: the emoji only
		end
		UI.button(r, text, function()
			st.m.close()
			if Rush.route then
				Rush.route(a.key)
			end
		end, { Size = UDim2.new(0.31, 0, 1, 0), LayoutOrder = i })
	end
	return rest
end

showResult = function(st, res)
	if not st.m.alive() then
		return
	end
	st.m.clear()
	local mode = res.mode or st.mode
	local accent = COLORS[mode] or COLORS.lose
	if mode == "animal" then
		big(st.m.content, res.paid and TR.AnimalPay or "🙃", 1, accent)
		small(st.m.content, string.rep("🐾", math.min(res.bestCombo or 0, 12)), 2)
	elseif mode == "gain" then
		big(st.m.content, string.format(TR.GainResult, res.accuracy or 0), 1, accent)
		small(st.m.content, res.paid and string.format(TR.GainPay, res.amountText or "0", res.stress or 0) or TR.NoPay, 2, Color3.new(1, 1, 1))
	else
		big(st.m.content, string.format(TR.LoseResult, res.pct or 0), 1, accent)
		small(st.m.content, res.paid and string.format(TR.LosePay, res.amountText or "0") or TR.NoPay, 2, Color3.new(1, 1, 1))
	end
	if mode ~= "animal" then
		small(st.m.content, string.format(TR.Hits, res.hits or 0, res.misses or 0) .. "   ·   " .. string.format(TR.BestCombo, res.bestCombo or 0), 3)
		small(st.m.content, string.format(TR.RoundsToday, res.rounds or 0, res.full or 0), 4)
	end
	UI.sound(res.paid and "LevelUp" or "SadTrombone", 0.35)
	if Rush.onEvent then
		pcall(Rush.onEvent, "rush")
	end
	local rest = tonumber(res.rest) or 0
	if rest > 0 then
		local restTitle = mode == "gain" and TR.Rest.Gain or (mode == "animal" and TR.Rest.Animal or TR.Rest.Lose)
		big(st.m.content, restTitle, 5, C.gold)
		if mode ~= "animal" then
			small(st.m.content, string.format(TR.RestSub, rest), 6)
		end
		restButtons(st, st.m.content, 7, rest)
	end
	if res.nextSoftCap and mode ~= "animal" then
		small(st.m.content, TR.SoftCap, 8, C.gold)
	end
	local r = row(st.m.content, 9, math.max(UI.minTouch(), 52))
	local again
	again = UI.button(r, TR.Again, function()
		if rest > 0 then
			return
		end
		showIntro(st, true)
	end, { Size = UDim2.new(0.48, 0, 1, 0), LayoutOrder = 1, BackgroundColor3 = accent })
	UI.button(r, mode == "animal" and "🚪" or TR.Outside, function()
		st.m.close()
	end, { Size = UDim2.new(0.48, 0, 1, 0), LayoutOrder = 2 })
	if rest > 0 then
		-- Again stays grey with a countdown during the rest card
		again.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
		task.spawn(function()
			while rest > 0 and again.Parent and st.m.alive() do
				again.Text = mode == "animal" and ("⏳ " .. rest) or string.format(TR.RestWait, rest)
				task.wait(1)
				rest -= 1
			end
			if again.Parent then
				again.Text = TR.Again
				again.BackgroundColor3 = accent
			end
		end)
	end
	st.m.focus()
end

playRound = function(st, start)
	local m = st.m
	m.clear()
	local mode = start.mode
	st.mode = mode
	local accent = COLORS[mode] or COLORS.lose
	-- timer bar
	local barBack = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 40, 50), Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 1, Parent = m.content })
	UI.corner(barBack, 6)
	local bar = UI.new("Frame", { BackgroundColor3 = accent, Size = UDim2.fromScale(1, 1), Parent = barBack })
	UI.corner(bar, 6)
	-- how-to / combo line
	local how = mode == "gain" and TR.GainHow or (mode == "animal" and TR.AnimalHow or TR.LoseHow)
	local line = big(m.content, how, 2)
	-- the three cards
	local cardsRow = row(m.content, 3, 150)
	task.defer(function()
		local h = m.content.AbsoluteSize.Y / math.max(0.1, UI.D)
		cardsRow.Size = UDim2.new(1, 0, 0, math.clamp(h - 90, 96, 230))
	end)
	local round, trio = start.round, start.trio
	local busy = false
	local combo = 0
	local over = false
	local buttons = {}

	local function finishRound()
		if over then
			return
		end
		over = true
		line.Text = TR.TimeUp
		local res = Remote.call("rush_end", { round = round })
		if res and res.ok then
			showResult(st, res)
		elseif st.pendingResult and st.pendingResult.done then
			showResult(st, st.pendingResult)
		elseif m.alive() then
			m.close()
		end
	end
	st.onServerResult = function(res)
		st.pendingResult = res
		if not over then
			over = true
			showResult(st, res)
		end
	end

	local function paint(t)
		trio = t
		for i, b in ipairs(buttons) do
			local c = t.cards[i] or {}
			b.icon.Text = c.icon or "❓"
			if b.title then
				b.title.Text = c.title or ""
			end
		end
	end

	local function tap(i: number)
		if busy or over or not m.alive() then
			return
		end
		busy = true
		local r = Remote.call("rush_tap", { round = round, trio = trio and trio.id, pick = i })
		busy = false
		if not m.alive() or over then
			return
		end
		if r and r.over then
			finishRound()
			return
		end
		if r and r.ok then
			combo = r.combo or 0
			if r.right then
				UI.sound("NotificationPing", 0.25)
				line.Text = combo >= 2 and (mode == "animal" and string.rep("🐾", math.min(combo, 10)) or string.format(TR.Combo, combo)) or "✅"
				tween(buttons[i].frame, 0.08, { Size = UDim2.new(0.31, 0, 0.94, 0) })
				task.delay(0.1, function()
					if buttons[i].frame.Parent then
						tween(buttons[i].frame, 0.1, { Size = UDim2.new(0.31, 0, 1, 0) })
					end
				end)
			else
				UI.sound("CartoonBoing", 0.3)
				line.Text = mode == "animal" and "💫" or "❌"
			end
		end
		if r and r.trio then
			paint(r.trio)
		end
	end

	for i = 1, 3 do
		local b = UI.new("TextButton", { Text = "", BackgroundColor3 = Color3.fromRGB(28, 28, 38), Size = UDim2.new(0.31, 0, 1, 0), LayoutOrder = i, Selectable = true, AutoButtonColor = true, Parent = cardsRow })
		UI.corner(b, 14)
		UI.stroke(b, accent, 2)
		local hasTitle = mode ~= "animal"
		local icon = UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.1, 0.04), Size = UDim2.fromScale(0.8, hasTitle and 0.5 or 0.9), TextScaled = true, Text = "", Parent = b })
		local title
		if hasTitle then
			title = UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, 0.56), Size = UDim2.fromScale(0.9, 0.42), TextScaled = true, TextWrapped = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), Text = "", Parent = b }, {
				UI.new("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = 18 }),
			})
		end
		b.Activated:Connect(function()
			tap(i)
		end)
		buttons[i] = { frame = b, icon = icon, title = title }
	end
	paint(trio)
	m.focus()

	-- the clock (the server keeps its own; this one only draws the bar and says "time's up")
	task.spawn(function()
		local howTo = tonumber(start.howTo) or 0
		if howTo > 0 then
			for _, b in ipairs(buttons) do
				b.frame.Active = false
			end
			local t = howTo
			while t > 0 and m.alive() do
				line.Text = (mode == "animal" and "👆 " or (how .. "  ")) .. t
				task.wait(1)
				t -= 1
			end
			for _, b in ipairs(buttons) do
				b.frame.Active = true
			end
			line.Text = how
		end
		local seconds = tonumber(start.seconds) or 30
		local t0 = os.clock()
		while m.alive() and not over do
			local left = seconds - (os.clock() - t0)
			if left <= 0 then
				break
			end
			bar.Size = UDim2.fromScale(math.clamp(left / seconds, 0, 1), 1)
			task.wait(0.1)
		end
		if m.alive() then
			finishRound()
		end
	end)
end

showIntro = function(st, autoStartFromAgain: boolean?)
	local m = st.m
	if not m.alive() then
		return
	end
	local info = Remote.call("rush_info")
	if not info or not info.ok or not info.mode then
		toast(info and info.msg and info or { msg = TR.Off })
		m.close()
		return
	end
	st.mode = info.mode
	local function start()
		local r = Remote.call("rush_start")
		if not r or not r.ok then
			toast(r)
			return
		end
		playRound(st, r)
	end
	if autoStartFromAgain and (tonumber(info.rest) or 0) <= 0 and not info.softCap then
		-- "Again" is the player's own tap: start right away (unless the soft cap needs showing first)
		start()
		return
	end
	m.clear()
	local accent = COLORS[info.mode] or COLORS.lose
	local how = info.mode == "gain" and TR.GainHow or (info.mode == "animal" and TR.AnimalHow or TR.LoseHow)
	big(m.content, how, 1, accent)
	if info.mode ~= "animal" then
		small(m.content, string.format(TR.RoundsToday, info.rounds or 0, info.full or 0), 2)
	end
	if info.softCap then
		small(m.content, TR.SoftCap, 3, C.gold) -- shown up front, never a surprise
	end
	local label = info.mode == "gain" and TR.GainButton or (info.mode == "animal" and "▶ ⚡" or TR.LoseButton)
	local btn
	btn = UI.button(m.content, label, function()
		if (tonumber(info.rest) or 0) > 0 then
			return
		end
		start()
	end, { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, math.max(UI.minTouch(), 60)), BackgroundColor3 = accent, TextSize = UI.textSize(22) })
	local rest = tonumber(info.rest) or 0
	if rest > 0 then
		btn.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
		task.spawn(function()
			while rest > 0 and btn.Parent do
				btn.Text = info.mode == "animal" and ("⏳ " .. rest) or string.format(TR.RestWait, rest)
				task.wait(1)
				rest -= 1
			end
			if btn.Parent then
				info.rest = 0
				btn.Text = label
				btn.BackgroundColor3 = accent
			end
		end)
	end
	m.focus()
end

-- open the Rush screen (from BrainTok, BrainTalks or the animal stand)
function Rush.open()
	local title = "⚡ Rush"
	local st = { mode = nil }
	st.m = UI.modal(title, { color = COLORS.lose, big = true, onClose = function()
		if current == st then
			current = nil
		end
	end })
	current = st
	showIntro(st)
end

-- a quick yes/no for other screens: is Rush on for me right now? (asks the server: staff can toggle it live)
function Rush.available(): (boolean, any)
	local info = Remote.call("rush_info")
	return info ~= nil and info.ok == true and info.mode ~= nil, info
end

-- the server closed a round by itself (the client clock stalled or the app was in the background)
Remote.on("rushResult", function(res)
	if current and current.onServerResult and current.m.alive() then
		current.onServerResult(res)
	end
end)

return Rush
