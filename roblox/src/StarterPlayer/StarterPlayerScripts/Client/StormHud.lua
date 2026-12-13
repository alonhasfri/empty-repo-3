-- StormHud.lua (vacation feature #4, Dec 13 — written without Studio, NOT play-tested yet)
-- The weekly Brain Storm on the client: a calm pill (countdown only in the last hour, never flashing),
-- the 3-task checklist while the storm is on (icons only for animals), the Storm Board's text in the player's
-- own time, the Storm Shelf screen and the Thinking Machine minigame. The server decides everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)
local Minigames = require(script.Parent.Minigames)

local _player = Players.LocalPlayer
local TS = Content.BrainStorm
local CS = Config.BrainStorm
local C = UI.Colors

local StormHud = {}

local st = { enabled = false, on = false, endsAt = 0, nextStart = 0, prize = nil }
local tasks = nil

-- the pill (same calm colours all the time)
local pill = UI.new("TextLabel", {
	Name = "StormPill",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 116),
	Size = UDim2.fromOffset(200, 26),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Color3.fromRGB(40, 50, 80),
	BackgroundTransparency = 0.2,
	TextColor3 = Color3.fromRGB(220, 230, 255),
	Font = Enum.Font.FredokaOne,
	TextSize = 14,
	Text = "",
	Visible = false,
	ZIndex = 17,
	Parent = UI.gui,
})
UI.corner(pill, 13)
UI.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = pill })

-- the checklist card (left side, under the player card, clear of the thumbstick)
local card = UI.new("Frame", {
	Name = "StormTasks",
	Position = UDim2.new(0, 10, 0.3, 0),
	Size = UDim2.fromOffset(210, 10),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(30, 36, 60),
	BackgroundTransparency = 0.15,
	Visible = false,
	ZIndex = 17,
	Parent = UI.gui,
}, {
	UI.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
})
UI.corner(card, 12)
local rows = {}
for i = 1, 4 do
	rows[i] = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = i,
		ZIndex = 18,
		Text = "",
		Parent = card,
	})
end

UI.onScale(function()
	pill.Position = UDim2.new(0.5, 0, 0, UI.mockY(118))
end)

local function mmss(sec: number): (number, number)
	sec = math.max(0, math.floor(sec))
	return math.floor(sec / 60), sec % 60
end

local function paintTasks()
	local show = st.enabled and st.on and tasks ~= nil and UI.state ~= nil and UI.state.path ~= nil and not UI.state.dead
	card.Visible = show and not UI.isModalOpen()
	if not show then
		return
	end
	local kind = tasks.kind or "Gain"
	local names = TS.Tasks[kind] or TS.Tasks.Gain
	for i = 1, 3 do
		local done = tasks.done and tasks.done[i]
		local cnt = tasks.counts and tasks.counts[i] or 0
		local goal = tasks.goals and tasks.goals[i] or 1
		local tick = done and "✅ " or "⬜ "
		rows[i].Text = tick .. (names[i] or "") .. ((goal > 1 and not done) and ("  " .. cnt .. "/" .. goal) or "")
		rows[i].TextColor3 = done and C.good or Color3.new(1, 1, 1)
	end
	if tasks.won then
		rows[4].Text = kind == "Animal" and "🎉" or TS.AlreadyWon
	else
		rows[4].Text = kind == "Animal" and "✅✅ = 🎁" or TS.Need
	end
end

-- the Storm Board: the next start in the player's own time
local function paintBoard()
	local folder = workspace:FindFirstChild("BrainStorm")
	local board = folder and folder:FindFirstChild("StormBoard")
	local info = board and board:FindFirstChild("StormGui") and board.StormGui:FindFirstChild("Info")
	if not info then
		return
	end
	if not st.enabled then
		info.Text = ""
		return
	end
	local nm = st.prize and Content.Cosmetics.Names[st.prize] or { "🎁", "?" }
	local when = st.on and TS.NowBoard or string.format(TS.Next, os.date("%A %H:%M", st.nextStart))
	info.Text = when .. "\n" .. string.format(TS.Prize, nm[1], nm[2]) .. "\n" .. TS.ComesBack
end

local function apply(d)
	if typeof(d) ~= "table" then
		return
	end
	st.enabled = d.enabled == true
	st.on = d.on == true
	st.endsAt = os.clock() + (tonumber(d.left) or 0)
	st.nextStart = tonumber(d.nextStart) or 0
	st.prize = d.prize
	if typeof(d.tasks) == "table" then
		tasks = d.tasks
	end
	paintBoard()
	paintTasks()
end

Remote.on("stormState", apply)
Remote.on("stormTasks", function(d)
	tasks = d
	paintTasks()
end)
Remote.on("stormMinigame", function(info)
	if typeof(info) == "table" and info.minigame then
		Minigames.play(info)
	end
end)

-- the Storm Shelf (prompt on the Storm Board)
local function shelf(d)
	if typeof(d) ~= "table" or not d.ok then
		return
	end
	local m = UI.modal(TS.ShelfTitle, { color = Color3.fromRGB(90, 110, 200) })
	UI.label(m.content, TS.Shelf, { LayoutOrder = 1 })
	UI.label(m.content, string.format(TS.Stamps, d.stamps or 0), { LayoutOrder = 2, TextColor3 = C.gold })
	for i, it in ipairs(d.list or {}) do
		local nm = Content.Cosmetics.Names[it.key] or { "🎁", it.key }
		local text = nm[1] .. " " .. nm[2]
		if it.owned then
			UI.label(m.content, text .. "   " .. TS.Owned, { LayoutOrder = 10 + i, TextColor3 = C.good })
		elseif it.thisWeek then
			UI.label(m.content, text .. "   (" .. TS.ThisWeek .. ")", { LayoutOrder = 10 + i })
		else
			UI.button(m.content, text .. "  ·  " .. TS.Pick, function()
				local r = Remote.call("storm_shelf_take", { key = it.key })
				if r and r.ok then
					UI.sound("LevelUp", 0.4)
					m.close()
					shelf(r)
				elseif r and r.msg then
					UI.toast("⛔ " .. r.msg, C.bad)
				end
			end, { LayoutOrder = 10 + i })
		end
	end
	m.focus()
end
Remote.on("stormShelf", shelf)

-- the clock: pill text once a second
task.spawn(function()
	local first = Remote.call("storm_state")
	apply(first)
	local boardTick = 0
	while true do
		task.wait(1)
		if st.enabled then
			if st.on then
				local left = st.endsAt - os.clock()
				pill.Text = string.format(TS.Now, mmss(left))
				pill.Visible = left > 0
			else
				local untilStart = st.nextStart - os.time()
				local soon = untilStart > 0 and untilStart <= CS.SoonMinutes * 60
				pill.Visible = soon
				if soon then
					pill.Text = string.format(TS.Soon, mmss(untilStart))
				end
			end
		else
			pill.Visible = false
		end
		paintTasks()
		boardTick += 1
		if boardTick >= 30 then
			boardTick = 0
			paintBoard() -- (the board may stream in late)
		end
	end
end)

return StormHud
