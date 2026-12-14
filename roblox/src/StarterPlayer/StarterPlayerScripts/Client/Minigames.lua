-- Minigames (1.9 Gain path redesign): the client half of the minigame framework.
-- Minigames.play(info, opts) runs one round that the server started (MinigameService.begin):
--   start screen (how to play + goal) → timer + score → the server checks the score → result.
-- Every game is a function(area, ctx); ctx.add(points), ctx.feedback(ok), ctx.rng, ctx.level, ctx.alive().
-- Games: scan (cashier), colors (scientist), pipes (engineer), files (office), grade (teacher),
-- xray (doctor), order (chef), dash (courier). Never maths. Phone-friendly: big tap targets.
-- Text: Content.Minigames. Numbers: Config.Minigames (round length, goals, server limits).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Content = require(ReplicatedStorage.Shared.Content)
local Config = require(ReplicatedStorage.Shared.Config)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local Minigames = {}
local MG = Content.Minigames
local WHITE = Color3.new(1, 1, 1)

local function label(parent, text: string, props)
	local l = UI.new("TextLabel", { BackgroundTransparency = 1, Text = text, TextScaled = true, Font = UI.T.font, TextColor3 = UI.T.text, Parent = parent })
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end

local function tapButton(parent, text: string, props, onClick)
	local b = UI.new("TextButton", { Text = text, TextScaled = true, Font = UI.T.font, TextColor3 = WHITE, BackgroundColor3 = UI.T.panel2, AutoButtonColor = true, Parent = parent }, {
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	UI.corner(b, 12)
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	b.Activated:Connect(onClick)
	return b
end

local function row(parent, y: number, h: number, n: number)
	return UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, y, 0), Size = UDim2.new(1, 0, h, 0), Parent = parent }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / n - 0.02, 0, 1, 0), CellPadding = UDim2.new(0.02, 0, 0, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

---------------------------------------------------------------------
-- UI review C (Dec 13): every game fits a landscape phone (784x360) with no scrolling.
-- Play.lua works out the play area's height in pixels (ctx.areaH); games with button rows lay out
-- their rows with bands() so every answer button is at least FIT.Button tall and fully on screen.
---------------------------------------------------------------------
local FIT = Config.UIPassMinigames or {}

-- caps TextScaled text (the lawyer quote grew to ~44 px and pushed the buttons down)
local function textCap(l, maxSize: number?)
	UI.new("UITextSizeConstraint", { MaxTextSize = maxSize or FIT.QuoteMax or 28, MinTextSize = FIT.MinText or 14, Parent = l })
	return l
end

-- a column of bands in the play area. spec: a number >= 1 is a fixed height in px, a number < 1 is a share
-- of the space that's left. Returns { {y, h}, ... } as shares of the area. Off (PC / FitPhone false): `old`.
local function bands(ctx, spec, old)
	if not ctx.fit then
		return old
	end
	local H = math.max(1, ctx.areaH)
	local gap = FIT.Gap or 8
	local fixed, flex = gap * (#spec - 1), 0
	for _, s in ipairs(spec) do
		if s >= 1 then
			fixed += s
		else
			flex += s
		end
	end
	local spare = math.max(0, H - fixed)
	local out, y = {}, 0
	for i, s in ipairs(spec) do
		local h = s >= 1 and s or (flex > 0 and spare * s / flex or 0)
		out[i] = { y / H, h / H }
		y += h + gap
	end
	return out
end

-- the play area's height on a phone (nil = not a phone, or FitPhone is off). Mirrors UI.modal's sizes:
-- a big pop-up is at most ModalShare of the screen tall (before the device scale), minus its header and
-- paddings, minus the timer row and one list gap.
local function fitAreaHeight(): number?
	if not (FIT.FitPhone and UI.isPhone()) then
		return nil
	end
	local cam = workspace.CurrentCamera
	local vpY = cam and cam.ViewportSize.Y or 390
	local D = math.max(0.1, UI.D)
	local maxY = (Config.UI.ModalMax and Config.UI.ModalMax.Y) or 440
	local frameH = math.min(maxY, (FIT.ModalShare or 0.8) * vpY / D, 0.84 * vpY / D)
	local inner = frameH - (FIT.ModalChrome or 94) - (FIT.ContentPad or 12)
	local h = inner - (FIT.TopRow or 30) - (FIT.ListGap or 10) - (FIT.Safety or 4)
	return math.clamp(math.floor(h), FIT.MinArea or 120, FIT.MaxArea or 260)
end

local GAMES = {}

---------------------------------------------------------------------
-- Cashier: scan & bag
---------------------------------------------------------------------
function GAMES.scan(area, ctx)
	-- UI review C: hint / belt lane / bag buttons (the 120 px item poked out of the top on phones)
	local B = bands(ctx, { 22, 1, FIT.Button or 48 }, { { 0, 0.12 }, { 0.12, 0.3 }, { 0.62, 0.3 } })
	local laneY = B[2][1] + B[2][2] -- the belt (was 0.42)
	local itemPx = ctx.fit and math.min(120, math.floor(B[2][2] * ctx.areaH)) or 120
	local belt = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(60, 64, 76), Position = UDim2.fromScale(0, laneY), Size = UDim2.new(1, 0, 0, 10), Parent = area })
	UI.corner(belt, 5)
	local hint = label(area, MG.TapToScan, { Position = UDim2.fromScale(0, B[1][1]), Size = UDim2.new(1, 0, B[1][2], 0), Font = UI.T.body })
	local item = tapButton(area, "", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(itemPx, itemPx), BackgroundTransparency = 1, Position = UDim2.fromScale(-0.2, laneY) }, function() end)
	local bags = row(area, B[3][1], B[3][2], 2)
	local soft = tapButton(bags, MG.SoftBag, { LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(90, 140, 200) }, function() end)
	local strong = tapButton(bags, MG.StrongBag, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(150, 110, 70) }, function() end)
	local fragile, scanned = false, false
	local function nextItem()
		fragile = ctx.rng:NextNumber() < 0.5
		local list = fragile and MG.Fragile or MG.Heavy
		item.Text = list[ctx.rng:NextInteger(1, #list)]
		scanned = false
		bags.Visible = false
		hint.Text = MG.TapToScan
		item.Position = UDim2.fromScale(-0.2, laneY)
		local speed = math.max(0.5, 1.3 - ctx.level * 0.15)
		TweenService:Create(item, TweenInfo.new(speed, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0.5, laneY) }):Play()
	end
	item.Activated:Connect(function()
		if not scanned and ctx.alive() then
			scanned = true
			bags.Visible = true
			hint.Text = "📟 BEEP!"
			UI.sound("NotificationPing", 0.3)
		end
	end)
	local function bag(isSoft: boolean)
		if not scanned or not ctx.alive() then
			return
		end
		local ok = isSoft == fragile
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
		end
		nextItem()
	end
	soft.Activated:Connect(function()
		bag(true)
	end)
	strong.Activated:Connect(function()
		bag(false)
	end)
	nextItem()
end

---------------------------------------------------------------------
-- Scientist: mix colours (red, yellow, blue paint, like real paint)
---------------------------------------------------------------------
-- paint mixing: the corners of the RYB cube (Gossett & Chen), blended
local RYB = {
	{ 0, 0, 0, Color3.new(1, 1, 1) },
	{ 1, 0, 0, Color3.new(1, 0, 0) },
	{ 0, 1, 0, Color3.new(1, 1, 0) },
	{ 0, 0, 1, Color3.new(0.163, 0.373, 0.6) },
	{ 1, 1, 0, Color3.new(1, 0.5, 0) },
	{ 1, 0, 1, Color3.new(0.5, 0, 0.5) },
	{ 0, 1, 1, Color3.new(0, 0.66, 0.2) },
	{ 1, 1, 1, Color3.new(0.2, 0.094, 0) },
}
local function paint(r: number, y: number, b: number): Color3
	local m = math.max(r, y, b, 1)
	r, y, b = r / m, y / m, b / m
	local R, G, B = 0, 0, 0
	for _, c in ipairs(RYB) do
		local w = (c[1] == 1 and r or 1 - r) * (c[2] == 1 and y or 1 - y) * (c[3] == 1 and b or 1 - b)
		R += c[4].R * w
		G += c[4].G * w
		B += c[4].B * w
	end
	return Color3.new(R, G, B)
end
local function sameMix(a, b): boolean
	local ma, mb = math.max(a[1], a[2], a[3]), math.max(b[1], b[2], b[3])
	if ma == 0 or mb == 0 then
		return false
	end
	for i = 1, 3 do
		if math.abs(a[i] / ma - b[i] / mb) > 0.01 then
			return false
		end
	end
	return true
end

function GAMES.colors(area, ctx)
	-- UI review C: the paint buttons were 0.22 of the area (36 px on a phone)
	local B = bands(ctx, { 1, FIT.Button or 48, FIT.Button or 48 }, { { 0, 0.42 }, { 0.48, 0.22 }, { 0.74, 0.22 } })
	local swatches = row(area, B[1][1], B[1][2], 2)
	local target = UI.new("Frame", { LayoutOrder = 1, Parent = swatches })
	UI.corner(target, 16)
	label(target, MG.Target, { Size = UDim2.new(1, 0, ctx.fit and 0.4 or 0.3, 0), Position = UDim2.fromScale(0, ctx.fit and 0.6 or 0.7), TextStrokeTransparency = 0.4 })
	local mix = UI.new("Frame", { LayoutOrder = 2, Parent = swatches })
	UI.corner(mix, 16)
	label(mix, MG.YourMix, { Size = UDim2.new(1, 0, ctx.fit and 0.4 or 0.3, 0), Position = UDim2.fromScale(0, ctx.fit and 0.6 or 0.7), TextStrokeTransparency = 0.4 })
	local pours = row(area, B[2][1], B[2][2], 3)
	local tools = row(area, B[3][1], B[3][2], 2)
	local want, have = { 0, 0, 0 }, { 0, 0, 0 }
	local maxPart = ctx.level >= 3 and 3 or 2
	local function show()
		target.BackgroundColor3 = paint(want[1], want[2], want[3])
		mix.BackgroundColor3 = (have[1] + have[2] + have[3] == 0) and Color3.fromRGB(240, 240, 240) or paint(have[1], have[2], have[3])
	end
	local function newTarget()
		repeat
			want = { ctx.rng:NextInteger(0, maxPart), ctx.rng:NextInteger(0, maxPart), ctx.rng:NextInteger(0, maxPart) }
		until (want[1] + want[2] + want[3]) > 0 and not (want[1] == want[2] and want[2] == want[3])
		have = { 0, 0, 0 }
		show()
	end
	for i, name in ipairs({ MG.Red, MG.Yellow, MG.Blue }) do
		tapButton(pours, name, { LayoutOrder = i, BackgroundColor3 = ({ Color3.fromRGB(210, 50, 50), Color3.fromRGB(220, 180, 20), Color3.fromRGB(40, 90, 200) })[i] }, function()
			if ctx.alive() and have[i] < 6 then
				have[i] += 1
				show()
			end
		end)
	end
	tapButton(tools, MG.Empty, { LayoutOrder = 1 }, function()
		have = { 0, 0, 0 }
		show()
	end)
	tapButton(tools, MG.Done, { LayoutOrder = 2, BackgroundColor3 = UI.Colors.good }, function()
		if not ctx.alive() then
			return
		end
		local ok = sameMix(want, have)
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
			newTarget()
		end
	end)
	newTarget()
end

---------------------------------------------------------------------
-- Engineer: pipe puzzle (turn the pipes so water reaches the town)
---------------------------------------------------------------------
-- sides as bits: N = 1, E = 2, S = 4, W = 8
local DIRS = { { 1, 0, -1, 4 }, { 2, 1, 0, 8 }, { 4, 0, 1, 1 }, { 8, -1, 0, 2 } } -- bit, dx, dy, opposite bit
local function rot(m: number): number
	return bit32.band(bit32.bor(bit32.lshift(m, 1), bit32.rshift(m, 3)), 15)
end

function GAMES.pipes(area, ctx)
	local n = ctx.level >= 3 and 5 or 4
	label(area, "💧", { Size = UDim2.new(0.1, 0, 0.12, 0), Position = UDim2.fromScale(0, 0.44) })
	label(area, "🏘", { Size = UDim2.new(0.1, 0, 0.12, 0), Position = UDim2.fromScale(0.9, 0.44) })
	local board = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.98), BackgroundColor3 = Color3.fromRGB(30, 34, 46), Parent = area }, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / n - 0.01, 0, 1 / n - 0.01, 0), CellPadding = UDim2.fromScale(0.01, 0.01), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(board, 12)
	local masks, need, tiles = {}, {}, {}
	local function draw(i: number)
		local t = tiles[i]
		for _, c in ipairs(t:GetChildren()) do
			if c.Name == "Arm" then
				c:Destroy()
			end
		end
		local color = need[i] and Color3.fromRGB(80, 170, 255) or Color3.fromRGB(150, 155, 170)
		for _, d in ipairs(DIRS) do
			if bit32.band(masks[i], d[1]) ~= 0 then
				local horiz = d[2] ~= 0
				UI.new("Frame", {
					Name = "Arm",
					BorderSizePixel = 0,
					BackgroundColor3 = color,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5 + d[2] * 0.25, 0.5 + d[3] * 0.25),
					Size = horiz and UDim2.fromScale(0.54, 0.26) or UDim2.fromScale(0.26, 0.54),
					Parent = t,
				})
			end
		end
	end
	local function solved(): boolean
		for i, m in pairs(need) do
			if masks[i] ~= m then
				return false
			end
		end
		return true
	end
	local function newPuzzle()
		need = {}
		-- a random path from the left edge to the right edge (never loops back)
		local y = ctx.rng:NextInteger(1, n)
		local x = 1
		local entry = 8 -- comes in from the West
		local lastVert = 0
		while true do
			local options = { 2 } -- East
			if lastVert ~= 4 and y > 1 then
				table.insert(options, 1)
			end
			if lastVert ~= 1 and y < n then
				table.insert(options, 4)
			end
			local exit = options[ctx.rng:NextInteger(1, #options)]
			if exit ~= 2 and ctx.rng:NextNumber() < 0.45 then
				exit = 2
			end
			local idx = (y - 1) * n + x
			need[idx] = bit32.bor(need[idx] or 0, entry, exit)
			if exit == 2 then
				if x == n then
					break
				end
				x += 1
				entry = 8
				lastVert = 0
			else
				y += exit == 1 and -1 or 1
				entry = exit == 1 and 4 or 1
				lastVert = exit
			end
		end
		for i = 1, n * n do
			local m = need[i] or ((ctx.rng:NextNumber() < 0.5) and 5 or 3)
			for _ = 1, ctx.rng:NextInteger(0, 3) do
				m = rot(m)
			end
			masks[i] = m
		end
		if solved() then -- never start already solved
			for i in pairs(need) do
				masks[i] = rot(masks[i])
				break
			end
		end
		for i = 1, n * n do
			draw(i)
		end
	end
	for i = 1, n * n do
		local t = UI.new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(46, 52, 70), LayoutOrder = i, Parent = board })
		UI.corner(t, 6)
		tiles[i] = t
		t.Activated:Connect(function()
			if not ctx.alive() then
				return
			end
			masks[i] = rot(masks[i])
			draw(i)
			UI.sound("CartoonBoing", 0.1)
			if solved() then
				ctx.feedback(true)
				ctx.add(1)
				newPuzzle()
			end
		end)
	end
	newPuzzle()
end

---------------------------------------------------------------------
-- Office: file sorting (by colour)
---------------------------------------------------------------------
local FILE_COLORS = { Color3.fromRGB(220, 60, 60), Color3.fromRGB(50, 110, 220), Color3.fromRGB(50, 170, 90), Color3.fromRGB(230, 190, 30) }

function GAMES.files(area, ctx)
	local count = ctx.level >= 2 and 4 or 3
	local card = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), Size = UDim2.fromScale(0.6, 0.4), Parent = area })
	UI.corner(card, 12)
	local name = label(card, "", { Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.05, 0.25), TextColor3 = WHITE, TextStrokeTransparency = 0.5 })
	local folders = row(area, 0.56, 0.36, count)
	local want = 1
	local function nextFile()
		want = ctx.rng:NextInteger(1, count)
		card.BackgroundColor3 = FILE_COLORS[want]
		name.Text = "📄 " .. MG.FileNames[ctx.rng:NextInteger(1, #MG.FileNames)]
	end
	for i = 1, count do
		tapButton(folders, "📁 " .. MG.FileColors[i], { LayoutOrder = i, BackgroundColor3 = FILE_COLORS[i] }, function()
			if not ctx.alive() then
				return
			end
			local ok = i == want
			ctx.feedback(ok)
			if ok then
				ctx.add(1)
			end
			nextFile()
		end)
	end
	nextFile()
end

---------------------------------------------------------------------
-- Teacher: grade papers (right or silly? tap or swipe)
---------------------------------------------------------------------
function GAMES.grade(area, ctx)
	local card = UI.new("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.9, 0.5), BackgroundColor3 = Color3.fromRGB(250, 246, 230), Parent = area })
	UI.corner(card, 12)
	local text = label(card, "", { Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), TextColor3 = Color3.fromRGB(30, 30, 40), Font = UI.T.body, TextWrapped = true })
	if ctx.fit then
		textCap(text) -- UI review C: the paper text stays a readable size, not a poster
	end
	local buttons = row(area, 0.62, 0.32, 2)
	local isRight = true
	local function nextPaper()
		isRight = ctx.rng:NextNumber() < 0.5
		local list = isRight and MG.GradeRight or MG.GradeSilly
		text.Text = list[ctx.rng:NextInteger(1, #list)]
		card.Position = UDim2.fromScale(0.5, 0.02)
	end
	local function answer(saysRight: boolean)
		if not ctx.alive() then
			return
		end
		local ok = saysRight == isRight
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
		end
		nextPaper()
	end
	tapButton(buttons, MG.Silly, { LayoutOrder = 1, BackgroundColor3 = UI.Colors.bad }, function()
		answer(false)
	end)
	tapButton(buttons, MG.Right, { LayoutOrder = 2, BackgroundColor3 = UI.Colors.good }, function()
		answer(true)
	end)
	-- swipe: right = ✅, left = ❌
	local startX = nil
	card.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			startX = input.Position.X
		end
	end)
	card.InputEnded:Connect(function(input)
		if startX and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			local dx = input.Position.X - startX
			startX = nil
			if math.abs(dx) > 60 then
				answer(dx > 0)
			end
		end
	end)
	nextPaper()
end

---------------------------------------------------------------------
-- Doctor: X-ray spot (find what shouldn't be there)
---------------------------------------------------------------------
function GAMES.xray(area, ctx)
	local n = ctx.level >= 3 and 5 or 4
	local film = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.98), BackgroundColor3 = Color3.fromRGB(14, 30, 60), Parent = area }, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / n - 0.01, 0, 1 / n - 0.01, 0), CellPadding = UDim2.fromScale(0.01, 0.01), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(film, 12)
	local odd = 1
	local cells = {}
	local function newFilm()
		odd = ctx.rng:NextInteger(1, n * n)
		for i, c in ipairs(cells) do
			c.Text = i == odd and MG.Odd[ctx.rng:NextInteger(1, #MG.Odd)] or MG.Bone
			c.Rotation = ctx.rng:NextInteger(-30, 30)
		end
	end
	for i = 1, n * n do
		local c = UI.new("TextButton", { Text = "", TextScaled = true, BackgroundTransparency = 1, TextTransparency = 0.15, LayoutOrder = i, Parent = film })
		cells[i] = c
		c.Activated:Connect(function()
			if not ctx.alive() then
				return
			end
			local ok = i == odd
			ctx.feedback(ok)
			if ok then
				ctx.add(1)
				newFilm()
			end
		end)
	end
	newFilm()
end

---------------------------------------------------------------------
-- Chef: order up (build the burger on the ticket)
---------------------------------------------------------------------
function GAMES.order(area, ctx)
	local ticketRow = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(250, 246, 230), Size = UDim2.fromScale(1, 0.2), Parent = area }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(ticketRow, 10)
	local plateRow = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 44, 56), Position = UDim2.fromScale(0, 0.25), Size = UDim2.fromScale(1, 0.2), Parent = area }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(plateRow, 10)
	local pantry = row(area, 0.56, 0.36, #MG.Ingredients)
	local ticket, plate = {}, {}
	local function fill(frame, list, prefix: string)
		for _, c in ipairs(frame:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		label(frame, prefix, { Size = UDim2.new(0, 70, 0.7, 0), LayoutOrder = 0, TextColor3 = frame == ticketRow and Color3.fromRGB(30, 30, 40) or WHITE, Font = UI.T.body })
		for i, ing in ipairs(list) do
			label(frame, ing, { Size = UDim2.new(0, 40, 0.8, 0), LayoutOrder = i })
		end
	end
	local function newTicket()
		local middle = math.min(4, 1 + ctx.level)
		ticket = { MG.Ingredients[1] }
		for _ = 1, middle do
			table.insert(ticket, MG.Ingredients[ctx.rng:NextInteger(2, #MG.Ingredients)])
		end
		table.insert(ticket, MG.Ingredients[1])
		plate = {}
		fill(ticketRow, ticket, MG.Ticket)
		fill(plateRow, plate, MG.Plate)
	end
	for i, ing in ipairs(MG.Ingredients) do
		tapButton(pantry, ing, { LayoutOrder = i }, function()
			if not ctx.alive() then
				return
			end
			if ticket[#plate + 1] == ing then
				table.insert(plate, ing)
				fill(plateRow, plate, MG.Plate)
				if #plate == #ticket then
					ctx.feedback(true)
					ctx.add(1)
					newTicket()
				end
			else
				ctx.feedback(false)
				plate = {}
				fill(plateRow, plate, MG.Plate)
			end
		end)
	end
	newTicket()
end

---------------------------------------------------------------------
-- Courier: Hoppr dash (drive to the parcel, then to the house)
---------------------------------------------------------------------
function GAMES.dash(area, ctx)
	local n = 5
	local map = UI.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.5), Size = UDim2.fromScale(0.6, 0.98), BackgroundColor3 = Color3.fromRGB(70, 120, 70), Parent = area }, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / n - 0.01, 0, 1 / n - 0.01, 0), CellPadding = UDim2.fromScale(0.01, 0.01), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(map, 10)
	local cells = {}
	for i = 1, n * n do
		cells[i] = label(map, "", { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(90, 90, 100), LayoutOrder = i })
		UI.corner(cells[i], 4)
	end
	local van, parcel, house = { 1, 1 }, { 1, 1 }, { 1, 1 }
	local carrying = false
	local function spot()
		return { ctx.rng:NextInteger(1, n), ctx.rng:NextInteger(1, n) }
	end
	local function same(a, b)
		return a[1] == b[1] and a[2] == b[2]
	end
	local function draw()
		for _, c in ipairs(cells) do
			c.Text = ""
		end
		local function put(p, t)
			cells[(p[2] - 1) * n + p[1]].Text = t
		end
		put(house, MG.House)
		if not carrying then
			put(parcel, MG.Parcel)
		end
		put(van, carrying and (MG.Van .. MG.Parcel) or MG.Van)
	end
	local function newJob()
		carrying = false
		repeat
			parcel, house = spot(), spot()
		until not same(parcel, house) and not same(parcel, van) and not same(house, van)
		draw()
	end
	-- UI review C: on a phone the arrow pad uses the full height (arrows 0.3 of it = 48 px, were 44)
	local pad = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.66, ctx.fit and 0 or 0.05), Size = UDim2.fromScale(0.33, ctx.fit and 1 or 0.9), Parent = area })
	local function arrow(text: string, x: number, y: number, dx: number, dy: number)
		tapButton(pad, text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(0.36, 0.3) }, function()
			if not ctx.alive() then
				return
			end
			van = { math.clamp(van[1] + dx, 1, n), math.clamp(van[2] + dy, 1, n) }
			if not carrying and same(van, parcel) then
				carrying = true
				UI.sound("NotificationPing", 0.3)
			elseif carrying and same(van, house) then
				ctx.feedback(true)
				ctx.add(1)
				newJob()
				return
			end
			draw()
		end)
	end
	arrow(MG.Up, 0.5, 0.17, 0, -1)
	arrow(MG.Left, 0.2, 0.5, -1, 0)
	arrow(MG.Right2, 0.8, 0.5, 1, 0)
	arrow(MG.Down, 0.5, 0.83, 0, 1)
	newJob()
end

---------------------------------------------------------------------
-- 1.9.1 Restaurant level 1: dish duty. Tap a dirty plate until it's clean (3-5 taps); it slides
-- onto the rack and a new dirty one arrives. Phone-friendly: 3 big plates.
---------------------------------------------------------------------
function GAMES.dishes(area, ctx)
	local hint = label(area, MG.ScrubHint, { Size = UDim2.new(1, 0, 0.12, 0), Font = UI.T.body })
	local _ = hint
	local sink = row(area, 0.18, 0.5, 3)
	local rack = label(area, "", { Position = UDim2.fromScale(0, 0.74), Size = UDim2.new(1, 0, 0.18, 0), TextXAlignment = Enum.TextXAlignment.Left })
	local cleaned = 0
	local function newPlate(i: number)
		-- 1.9.3 harsh review #5: 2 scrubs on your first level, up to 4 later (was 3-5)
		local need = ctx.rng:NextInteger(2, 2 + math.min(2, ctx.level - 1))
		local left = need
		local b
		b = tapButton(sink, MG.Dirty[ctx.rng:NextInteger(1, #MG.Dirty)] .. "\n" .. string.rep("💦", left), { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(120, 100, 70) }, function()
			if not ctx.alive() or left <= 0 then
				return
			end
			left -= 1
			local t = 1 - left / need
			b.BackgroundColor3 = Color3.fromRGB(120, 100, 70):Lerp(Color3.fromRGB(220, 235, 245), t)
			if left > 0 then
				b.Text = MG.Scrubbing .. "\n" .. string.rep("💦", left)
			else
				b.Text = MG.Clean
				ctx.feedback(true)
				ctx.add(1)
				cleaned += 1
				rack.Text = MG.Rack .. " " .. string.rep("🍽", math.min(cleaned, 12))
				task.delay(0.35, function()
					b:Destroy()
					if ctx.alive() then
						newPlate(i)
					end
				end)
			end
		end)
	end
	for i = 1, 3 do
		newPlate(i)
	end
end

---------------------------------------------------------------------
-- 1.9.1 Restaurant level 2+: serve the tables. Each table shows the dish it wants; tap that dish on
-- the tray, then tap the table. The menu is the restaurant you're in (ctx.data.menu).
---------------------------------------------------------------------
function GAMES.serve(area, ctx)
	local menu = (ctx.data and ctx.data.menu) or MG.DefaultMenu
	local tables = row(area, 0.04, 0.42, 3)
	local holding = label(area, MG.Holding:format("—"), { Position = UDim2.fromScale(0, 0.49), Size = UDim2.new(1, 0, 0.1, 0), Font = UI.T.body })
	local tray = row(area, 0.62, 0.32, #menu)
	local hand: string? = nil
	local wants = {}
	local buttons = {}
	local function order(i: number)
		wants[i] = menu[ctx.rng:NextInteger(1, #menu)]
		buttons[i].Text = MG.TableN:format(i) .. "\n" .. wants[i]
		buttons[i].BackgroundColor3 = UI.T.panel2
	end
	for i = 1, 3 do
		buttons[i] = tapButton(tables, "", { LayoutOrder = i }, function()
			if not ctx.alive() or not hand then
				return
			end
			if hand == wants[i] then
				ctx.feedback(true)
				ctx.add(1)
				buttons[i].Text = MG.Served
				buttons[i].BackgroundColor3 = Color3.fromRGB(60, 170, 90)
				task.delay(0.6, function()
					if ctx.alive() then
						order(i)
					end
				end)
			else
				ctx.feedback(false)
			end
			hand = nil
			holding.Text = MG.Holding:format("—")
		end)
		order(i)
	end
	for k, dish in ipairs(menu) do
		tapButton(tray, dish, { LayoutOrder = k, BackgroundColor3 = Color3.fromRGB(70, 60, 50) }, function()
			if not ctx.alive() then
				return
			end
			hand = dish
			holding.Text = MG.Holding:format(dish)
		end)
	end
end

---------------------------------------------------------------------
-- 1.9.1 Lose-path joke jobs (LoseJobService): bubble wrap, memes, the upside-down sign
---------------------------------------------------------------------
local TJ = Content.LoseJobs

-- 🔵 pop every bubble on the sheet; a new sheet arrives when it's all popped
function GAMES.bubblewrap(area, ctx)
	-- UI review C: 3 rows of bubbles fill the sheet on a phone (cells 0.31 = 50 px; were 0.22 x 0.92 = 33 px)
	local grid = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(200, 230, 255), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, ctx.fit and 1 or 0.92), Parent = area }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.18, 0, ctx.fit and 0.31 or 0.22, 0), CellPadding = UDim2.new(0.02, 0, ctx.fit and 0.025 or 0.03, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(grid, 12)
	local left = 0
	local function sheet()
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		left = 15
		for i = 1, 15 do
			local b
			b = tapButton(grid, "🔵", { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(170, 210, 250) }, function()
				if not ctx.alive() or b.Text ~= "🔵" then
					return
				end
				b.Text = TJ.Pop
				b.BackgroundColor3 = Color3.fromRGB(120, 140, 170)
				ctx.add(1)
				left -= 1
				if left == 0 then
					ctx.feedback(true)
					task.delay(0.3, function()
						if ctx.alive() then
							sheet()
						end
					end)
				end
			end)
		end
	end
	sheet()
end

-- 🖼 a meme appears; rate it. Every answer is "right" if it's fast enough (it's a joke job)
function GAMES.memes(area, ctx)
	local B = bands(ctx, { 1, 56 }, { { 0, 0.5 }, { 0.6, 0.32 } })
	local card = label(area, "", { Position = UDim2.fromScale(0, B[1][1]), Size = UDim2.fromScale(1, B[1][2]), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(40, 40, 55) })
	UI.corner(card, 12)
	if ctx.fit then
		textCap(card, 40) -- (a meme is mostly emoji: a bit bigger than a quote)
	end
	local buttons = row(area, B[2][1], B[2][2], 3)
	local shown = 0
	local function nextMeme()
		card.Text = TJ.Memes[ctx.rng:NextInteger(1, #TJ.Memes)]
		shown = os.clock()
	end
	for i, r in ipairs(TJ.Ratings) do
		tapButton(buttons, r, { LayoutOrder = i }, function()
			if not ctx.alive() then
				return
			end
			if os.clock() - shown < 0.4 then
				ctx.feedback(false) -- you didn't even look!
				return
			end
			ctx.feedback(true)
			ctx.add(1)
			nextMeme()
		end)
	end
	nextMeme()
end

-- 📋 keep the sign UPSIDE DOWN: it keeps turning the right way up; tap it to flip it back
function GAMES.signhold(area, ctx)
	local sign = tapButton(area, TJ.SignText, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.45), BackgroundColor3 = Color3.fromRGB(250, 240, 200), TextColor3 = Color3.fromRGB(40, 40, 40), Rotation = 180 }, function() end)
	local hint = label(area, TJ.SignHint, { Position = UDim2.fromScale(0, 0.8), Size = UDim2.new(1, 0, 0.14, 0), Font = UI.T.body })
	local _ = hint
	local upright = false
	sign.Activated:Connect(function()
		if not ctx.alive() then
			return
		end
		if upright then
			upright = false
			sign.Rotation = 180
			ctx.feedback(true)
			ctx.add(1)
		else
			ctx.feedback(false) -- it was already upside down, silly
		end
	end)
	task.spawn(function()
		while ctx.alive() do
			task.wait(ctx.rng:NextNumber(0.9, 2.2))
			if ctx.alive() and not upright then
				upright = true
				sign.Rotation = 0
			end
		end
	end)
end

---------------------------------------------------------------------
-- 1.9 Genius signature minigames (Content.Genius)
---------------------------------------------------------------------
local TG = Content.Genius

-- Math genius: what comes next in the pattern? (shapes, never sums)
function GAMES.pattern(area, ctx)
	local seqRow = UI.new("Frame", { BackgroundColor3 = UI.T.panel, Size = UDim2.fromScale(1, 0.3), Parent = area }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4) }),
	})
	UI.corner(seqRow, 12)
	label(area, TG.WhatNext, { Position = UDim2.fromScale(0, 0.33), Size = UDim2.fromScale(1, 0.12), Font = UI.T.body })
	local answers = row(area, 0.5, 0.4, 3)
	local want = ""
	local buttons = {}
	local RULES = { { 1, 2 }, { 1, 2, 3 }, { 1, 1, 2 }, { 1, 2, 2 }, { 1, 2, 3, 2 } }
	local function newPattern()
		local shapes = table.clone(TG.Shapes)
		for i = #shapes, 2, -1 do
			local j = ctx.rng:NextInteger(1, i)
			shapes[i], shapes[j] = shapes[j], shapes[i]
		end
		local rule = RULES[ctx.rng:NextInteger(1, math.min(#RULES, 2 + ctx.level))]
		local len = 5 + math.min(2, ctx.level - 1)
		for _, c in ipairs(seqRow:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		for i = 1, len do
			label(seqRow, shapes[rule[(i - 1) % #rule + 1]], { Size = UDim2.new(0, 40, 0.8, 0) })
		end
		label(seqRow, "❓", { Size = UDim2.new(0, 40, 0.8, 0) })
		want = shapes[rule[len % #rule + 1]]
		local options = { want }
		for _, s in ipairs(shapes) do
			if #options < 3 and s ~= want then
				table.insert(options, s)
			end
		end
		for i = #options, 2, -1 do
			local j = ctx.rng:NextInteger(1, i)
			options[i], options[j] = options[j], options[i]
		end
		for i, b in ipairs(buttons) do
			b.Text = options[i]
		end
	end
	for i = 1, 3 do
		buttons[i] = tapButton(answers, "", { LayoutOrder = i }, function()
			if not ctx.alive() then
				return
			end
			local ok = buttons[i].Text == want
			ctx.feedback(ok)
			if ok then
				ctx.add(1)
			end
			newPattern()
		end)
	end
	newPattern()
end

-- Physics genius: angle and power (range = power² × sin 2θ)
function GAMES.launch(area, ctx)
	-- UI review C: on a phone, field / one row with angle AND power / LAUNCH (the three old rows were 40, 24 and 28 px)
	local B = bands(ctx, { 1, FIT.Button or 48, FIT.Button or 48 }, { { 0, 0.3 }, { 0.36, 0.25 }, { 0.82, 0.17 } })
	local field = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(60, 120, 70), Size = UDim2.fromScale(1, B[1][2]), Parent = area })
	UI.corner(field, 10)
	local target = label(field, "🎯", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(36, 36), Position = UDim2.fromScale(0.5, 0.5) })
	local landed = label(field, "💥", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), Position = UDim2.fromScale(0, 0.5), Visible = false })
	label(field, "🚀", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromScale(0, 0.3) })
	local angle, power = 45, 3
	local goal = 0.5
	local controls, controls2, po
	if ctx.fit then
		controls = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, B[2][1]), Size = UDim2.fromScale(1, B[2][2]), Parent = area }, {
			UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0.015, 0), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		controls2, po = controls, 3
	else
		controls, po = row(area, B[2][1], B[2][2], 4), 0
	end
	local SMALL, WIDE = UDim2.fromScale(0.1, 1), UDim2.fromScale(0.25, 1) -- (a grid row ignores these)
	local angleL, powerL
	local function refresh()
		angleL.Text = string.format(TG.Angle, angle)
		powerL.Text = string.format(TG.Power, power)
	end
	tapButton(controls, "➖", { LayoutOrder = 1, Size = SMALL }, function()
		angle = math.max(15, angle - 15)
		refresh()
	end)
	angleL = label(controls, "", { LayoutOrder = 2, Font = UI.T.body, Size = WIDE })
	tapButton(controls, "➕", { LayoutOrder = 3, Size = SMALL }, function()
		angle = math.min(75, angle + 15)
		refresh()
	end)
	controls2 = controls2 or row(area, 0.63, 0.15, 3)
	tapButton(controls2, "➖", { LayoutOrder = po + 1, Size = SMALL }, function()
		power = math.max(1, power - 1)
		refresh()
	end)
	powerL = label(controls2, "", { LayoutOrder = po + 2, Font = UI.T.body, Size = WIDE })
	if ctx.fit then
		textCap(angleL, 20)
		textCap(powerL, 20)
	end
	tapButton(controls2, "➕", { LayoutOrder = po + 3, Size = SMALL }, function()
		power = math.min(5, power + 1)
		refresh()
	end)
	local function newTarget()
		-- a target you can really hit: pick a real angle/power and aim there
		local a = ({ 15, 30, 45, 60, 75 })[ctx.rng:NextInteger(1, 5)]
		local p = ctx.rng:NextInteger(2, 5)
		goal = math.clamp((p * p * math.sin(math.rad(2 * a))) / 25, 0.08, 0.98)
		target.Position = UDim2.fromScale(goal, 0.5)
		landed.Visible = false
	end
	local controls3 = row(area, B[3][1], B[3][2], 1)
	tapButton(controls3, TG.Launch, { BackgroundColor3 = UI.Colors.good }, function()
		if not ctx.alive() then
			return
		end
		local dist = math.clamp((power * power * math.sin(math.rad(2 * angle))) / 25, 0, 1)
		landed.Visible = true
		landed.Position = UDim2.fromScale(dist, 0.5)
		local ok = math.abs(dist - goal) <= 0.05
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
			task.delay(0.5, newTarget)
		end
	end)
	refresh()
	newTarget()
end

-- Coding genius: tap arrow blocks to build a program, RUN moves the robot
function GAMES.robot(area, ctx)
	local n = 5
	-- UI review C: on a phone three columns side by side: the map (full height), the arrow pad (arrows 48 px,
	-- were 24), then the program with CLEAR and RUN stacked under it (were 29 px)
	local B = bands(ctx, { 1, FIT.Button or 48, FIT.Button or 48 }, nil)
	local grid = UI.new("Frame", { Position = UDim2.fromScale(0.01, 0), Size = UDim2.fromScale(ctx.fit and 0.34 or 0.5, ctx.fit and 1 or 0.75), BackgroundColor3 = Color3.fromRGB(30, 34, 46), Parent = area }, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / n - 0.01, 0, 1 / n - 0.01, 0), CellPadding = UDim2.fromScale(0.01, 0.01), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(grid, 10)
	local cells = {}
	for i = 1, n * n do
		cells[i] = label(grid, "", { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(50, 56, 74), LayoutOrder = i })
	end
	local programL, pad, bottom
	if ctx.fit then
		programL = textCap(label(area, "", { Position = UDim2.fromScale(0.72, 0), Size = UDim2.fromScale(0.27, B[1][2]), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }), 22)
		pad = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.34, 1), Parent = area })
		bottom = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.72, B[2][1]), Size = UDim2.fromScale(0.27, 1 - B[2][1]), Parent = area }, {
			UI.new("UIGridLayout", { CellSize = UDim2.new(1, 0, 0, FIT.Button or 48), CellPadding = UDim2.fromOffset(0, FIT.Gap or 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	else
		programL = label(area, "", { Position = UDim2.fromScale(0.55, 0), Size = UDim2.fromScale(0.44, 0.2), TextXAlignment = Enum.TextXAlignment.Left })
		pad = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.55, 0.22), Size = UDim2.fromScale(0.44, 0.5), Parent = area })
		bottom = row(area, 0.8, 0.18, 2)
	end
	local start, flag, walls, program = { 1, 1 }, { 5, 5 }, {}, {}
	local busy = false
	local function idx(p)
		return (p[2] - 1) * n + p[1]
	end
	local function draw(bot)
		for i, c in ipairs(cells) do
			c.Text = walls[i] and TG.Wall or ""
		end
		cells[idx(flag)].Text = TG.Flag
		cells[idx(bot)].Text = TG.Robot
		local arrows = {}
		for _, step in ipairs(program) do
			table.insert(arrows, step[3])
		end
		programL.Text = table.concat(arrows, "")
	end
	local function newLevel()
		walls = {}
		start = { 1, ctx.rng:NextInteger(1, n) }
		flag = { n, ctx.rng:NextInteger(1, n) }
		local count = math.min(4, 1 + ctx.level)
		for _ = 1, count do
			local w = { ctx.rng:NextInteger(2, n - 1), ctx.rng:NextInteger(1, n) }
			walls[idx(w)] = true
		end
		program = {}
		draw(start)
	end
	local function add(dx, dy, icon)
		if not busy and #program < 10 then
			table.insert(program, { dx, dy, icon })
			draw(start)
		end
	end
	local function arrow(text, x, y, dx, dy)
		tapButton(pad, text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(0.32, 0.3) }, function()
			add(dx, dy, text)
		end)
	end
	arrow(MG.Up, 0.5, 0.17, 0, -1)
	arrow(MG.Left, 0.17, 0.5, -1, 0)
	arrow(MG.Right2, 0.83, 0.5, 1, 0)
	arrow(MG.Down, 0.5, 0.83, 0, 1)
	tapButton(bottom, TG.Clear, { LayoutOrder = 1 }, function()
		if not busy then
			program = {}
			draw(start)
		end
	end)
	tapButton(bottom, TG.Run, { LayoutOrder = 2, BackgroundColor3 = UI.Colors.good }, function()
		if busy or not ctx.alive() then
			return
		end
		busy = true
		local bot = { start[1], start[2] }
		local ok = false
		for _, step in ipairs(program) do
			local nx, ny = bot[1] + step[1], bot[2] + step[2]
			if nx < 1 or nx > n or ny < 1 or ny > n or walls[idx({ nx, ny })] then
				break -- bonk
			end
			bot = { nx, ny }
			draw(bot)
			task.wait(0.25)
			if bot[1] == flag[1] and bot[2] == flag[2] then
				ok = true
				break
			end
		end
		busy = false
		if not ctx.alive() then
			return
		end
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
			newLevel()
		else
			draw(start)
		end
	end)
	newLevel()
end

-- Business genius: lemonade stand (weather × price × cups → profit; no sums for the player)
function GAMES.lemonade(area, ctx)
	local weatherL, resultL, priceRow, cupsRow, openRow
	if ctx.fit then
		-- UI review C: on a phone weather + result share the top band, price and cups rows sit on the left and a
		-- tall OPEN button on the right (the three old rows were 29-32 px)
		local B = bands(ctx, { 1, FIT.Button or 48, FIT.Button or 48 }, nil)
		weatherL = textCap(label(area, "", { Position = UDim2.fromScale(0, B[1][1]), Size = UDim2.fromScale(0.42, B[1][2]) }), 24)
		resultL = textCap(label(area, "", { Position = UDim2.fromScale(0.44, B[1][1]), Size = UDim2.fromScale(0.56, B[1][2]), Font = UI.T.body, TextColor3 = UI.T.muted, TextWrapped = true }), 20)
		priceRow = row(area, B[2][1], B[2][2], 3)
		priceRow.Size = UDim2.fromScale(0.72, B[2][2])
		cupsRow = row(area, B[3][1], B[3][2], 3)
		cupsRow.Size = UDim2.fromScale(0.72, B[3][2])
		openRow = row(area, B[2][1], 1 - B[2][1], 1)
		openRow.Position = UDim2.fromScale(0.74, B[2][1])
		openRow.Size = UDim2.fromScale(0.26, 1 - B[2][1])
	else
		weatherL = label(area, "", { Size = UDim2.fromScale(1, 0.16) })
		resultL = label(area, "", { Position = UDim2.fromScale(0, 0.17), Size = UDim2.fromScale(1, 0.12), Font = UI.T.body, TextColor3 = UI.T.muted })
		priceRow = row(area, 0.32, 0.18, 3)
		cupsRow = row(area, 0.54, 0.18, 3)
		openRow = row(area, 0.78, 0.2, 1)
	end
	local weather, price, cups = 1, 2, 2
	local priceB, cupsB = {}, {}
	local function refresh()
		weatherL.Text = TG.Weather[weather]
		for i, b in ipairs(priceB) do
			b.BackgroundColor3 = i == price and UI.T.accent or UI.T.panel2
		end
		for i, b in ipairs(cupsB) do
			b.BackgroundColor3 = i == cups and UI.T.accent or UI.T.panel2
		end
	end
	for i, name in ipairs(TG.Prices) do
		priceB[i] = tapButton(priceRow, name, { LayoutOrder = i }, function()
			price = i
			refresh()
		end)
	end
	for i, c in ipairs(TG.Cups) do
		cupsB[i] = tapButton(cupsRow, string.format(TG.CupsLabel, c), { LayoutOrder = i }, function()
			cups = i
			refresh()
		end)
	end
	tapButton(openRow, TG.OpenStand, { BackgroundColor3 = UI.Colors.good }, function()
		if not ctx.alive() then
			return
		end
		-- sunny = lots of thirsty people; fancy prices scare some away
		local demand = ({ 32, 20, 9 })[weather] * ({ 1.2, 1, 0.6 })[price]
		local made = TG.Cups[cups]
		local sold = math.floor(math.min(made, demand))
		local profit = sold * ({ 1, 2, 3 })[price] - made
		resultL.Text = string.format(TG.DayResult, sold, profit)
		local good = profit >= 15
		ctx.feedback(good)
		if good then
			ctx.add(1)
		end
		weather = ctx.rng:NextInteger(1, 3)
		refresh()
	end)
	weather = ctx.rng:NextInteger(1, 3)
	refresh()
end

-- Chess genius: mate in one (white to move). Pieces are letters in circles (no missing glyphs).
function GAMES.mate(area, ctx)
	if UI.isPhone() and not ctx.fit then
		-- morning test fix: on a landscape phone the 260 px area ran past the bottom of the pop-up
		-- (the last rank needed scrolling in a timed puzzle), so the board is smaller there
		area.Size = UDim2.new(1, 0, 0, 190)
	end
	-- UI review C: on a phone the hint sits LEFT of the board, so the board gets the full play-area height
	-- (the play area already fits the screen; 190 px was still too tall at 360 px)
	if ctx.fit then
		textCap(label(area, TG.ChessHint, { Position = UDim2.fromScale(0, 0), Size = UDim2.fromScale(0.3, 1), Font = UI.T.body, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }), 18)
	else
		label(area, TG.ChessHint, { Size = UDim2.fromScale(1, 0.1), Font = UI.T.body })
	end
	local board = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(ctx.fit and 0.62 or 0.5, ctx.fit and 0 or 0.12), Size = UDim2.fromScale(ctx.fit and 0.64 or 1, ctx.fit and 1 or 0.88), BackgroundTransparency = 1, Parent = area }, {
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		UI.new("UIGridLayout", { CellSize = UDim2.fromScale(0.125, 0.125), CellPadding = UDim2.new(), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local squares = {}
	local puzzle, chosen = nil, nil
	local function sq(file: number, rank: number): string
		return string.sub("abcdefgh", file, file) .. rank
	end
	local function draw()
		for name, b in pairs(squares) do
			local p = puzzle.pieces[name]
			local white = p ~= nil and p == string.upper(p)
			-- morning test fix: plain letters looked the same for both sides, so each piece is a
			-- disc: white disc + dark letter = yours, dark disc + white letter = the other side
			local disc = b:FindFirstChild("Piece")
			disc.Visible = p ~= nil
			disc.Text = p and string.upper(p) or ""
			disc.BackgroundColor3 = white and Color3.fromRGB(250, 250, 250) or Color3.fromRGB(30, 30, 36)
			disc.TextColor3 = white and Color3.fromRGB(20, 20, 26) or Color3.fromRGB(250, 250, 250)
			disc:FindFirstChildOfClass("UIStroke").Color = white and Color3.fromRGB(20, 20, 26) or Color3.fromRGB(250, 250, 250)
			b.BackgroundColor3 = b:GetAttribute("Light") and Color3.fromRGB(235, 220, 190) or Color3.fromRGB(150, 110, 80)
			if name == chosen then
				b.BackgroundColor3 = UI.T.accent
			end
		end
	end
	local order = 0
	for rank = 8, 1, -1 do
		for file = 1, 8 do
			order += 1
			local name = sq(file, rank)
			local b = UI.new("TextButton", { Text = "", TextScaled = true, Font = UI.T.title, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order, Parent = board })
			b:SetAttribute("Light", (file + rank) % 2 == 1)
			local disc = UI.new("TextLabel", {
				Name = "Piece",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.8, 0.8),
				Text = "",
				TextScaled = true,
				Font = UI.T.title,
				Visible = false,
				Active = false,
				Parent = b,
			}, {
				UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				UI.new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				UI.new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0.12, 0), PaddingRight = UDim.new(0.12, 0) }),
			})
			disc.ZIndex = b.ZIndex + 1
			squares[name] = b
			b.Activated:Connect(function()
				if not ctx.alive() or not puzzle then
					return
				end
				local p = puzzle.pieces[name]
				if p and p == string.upper(p) then
					chosen = name
				elseif chosen then
					local ok = chosen == puzzle.solution[1] and name == puzzle.solution[2]
					ctx.feedback(ok)
					chosen = nil
					if ok then
						ctx.add(1)
						puzzle = TG.ChessPuzzles[ctx.rng:NextInteger(1, #TG.ChessPuzzles)]
					end
				end
				draw()
			end)
		end
	end
	puzzle = TG.ChessPuzzles[ctx.rng:NextInteger(1, #TG.ChessPuzzles)]
	draw()
end

---------------------------------------------------------------------
-- batch 3: new games. Each reads its look and words from Content.Minigames.Skins[ctx.data.skin][game]
-- (a job, a Lose joke job or an animal), so one game can feel different in different jobs.
---------------------------------------------------------------------
local function skinOf(ctx, game: string)
	local key = ctx.data and ctx.data.skin
	local all = key and MG.Skins and MG.Skins[key]
	return (all and all[game]) or (MG.Skins and MG.Skins.janitor and MG.Skins.janitor[game]) or {}
end

local function pickFrom(ctx, list)
	return list[ctx.rng:NextInteger(1, #list)]
end

local function bigEmoji(parent, text: string, props)
	local l = label(parent, text, { Font = Enum.Font.GothamBold, TextColor3 = WHITE })
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end

local function pop(inst: GuiObject)
	if UI.reducedMotion() then
		return
	end
	local sc = inst:FindFirstChildOfClass("UIScale") or UI.new("UIScale", { Parent = inst })
	sc.Scale = 0.6
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Janitor (and worms): dirty tiles pop up, tap to mop them
function GAMES.mop(area, ctx)
	local sk = skinOf(ctx, "mop")
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = area }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.24, 0, 0.31, 0), CellPadding = UDim2.new(0.013, 0, 0.03, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	local tiles = {}
	for i = 1, 12 do
		local dirty = false
		local b = tapButton(grid, "", { LayoutOrder = i, BackgroundColor3 = sk.tile or Color3.fromRGB(210, 220, 230), TextColor3 = Color3.fromRGB(80, 60, 40) }, function() end)
		local t = { b = b, dirty = false }
		b.Activated:Connect(function()
			if not ctx.alive() then
				return
			end
			if t.dirty then
				t.dirty = false
				b.Text = sk.clean or "✨"
				b.BackgroundColor3 = (sk.tile or Color3.fromRGB(210, 220, 230)):Lerp(WHITE, 0.4)
				pop(b)
				ctx.add(1)
				ctx.feedback(true)
				task.delay(0.35, function()
					if not t.dirty then
						b.Text = ""
						b.BackgroundColor3 = sk.tile or Color3.fromRGB(210, 220, 230)
					end
				end)
			end
		end)
		local _ = dirty
		tiles[i] = t
	end
	task.spawn(function()
		while ctx.alive() do
			local clean = {}
			for _, t in ipairs(tiles) do
				if not t.dirty then
					table.insert(clean, t)
				end
			end
			if #clean > 0 then
				local t = pickFrom(ctx, clean)
				t.dirty = true
				t.b.Text = sk.dirt or "🟤"
				t.b.BackgroundColor3 = (sk.tile or Color3.fromRGB(210, 220, 230)):Lerp(Color3.fromRGB(110, 80, 50), 0.45)
				pop(t.b)
			end
			task.wait(math.max(0.35, 0.8 - ctx.level * 0.08))
		end
	end)
end

-- Sort: a thing drops from the top; tap the bin it belongs in before it lands
function GAMES.trash(area, ctx)
	local sk = skinOf(ctx, "trash")
	local item = bigEmoji(area, "", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0.6, 0, 0.26, 0), Position = UDim2.fromScale(0.5, 0) })
	local bins = row(area, 0.66, 0.32, 2)
	local isLeft = true
	local token = 0
	local function nextItem()
		token += 1
		local my = token
		isLeft = ctx.rng:NextNumber() < 0.5
		item.Text = pickFrom(ctx, isLeft and sk.left or sk.right)
		item.Position = UDim2.fromScale(0.5, 0)
		pop(item)
		local fall = math.max(1.6, 3 - ctx.level * 0.3)
		TweenService:Create(item, TweenInfo.new(fall, Enum.EasingStyle.Linear), { Position = UDim2.fromScale(0.5, 0.38) }):Play()
		task.delay(fall, function()
			if my == token and ctx.alive() then
				ctx.feedback(false) -- too slow: it hit the floor
				nextItem()
			end
		end)
	end
	local function choose(left: boolean)
		if not ctx.alive() then
			return
		end
		local ok = left == isLeft
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
		end
		nextItem()
	end
	tapButton(bins, sk.leftName or MG.Bins.left, { LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(60, 150, 90) }, function()
		choose(true)
	end)
	tapButton(bins, sk.rightName or MG.Bins.right, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(110, 110, 120) }, function()
		choose(false)
	end)
	nextItem()
end

-- Sweep (sweeper, tornado broom, fly and bee): things pop up in 6 spots; tap the good ones in time
function GAMES.sweep(area, ctx)
	local sk = skinOf(ctx, "sweep")
	local street = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(70, 74, 84), Size = UDim2.fromScale(1, 1), Parent = area })
	UI.corner(street, 14)
	UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(240, 210, 60), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.5), Size = UDim2.new(0.9, 0, 0, 4), Parent = street })
	local spots = {}
	for i = 1, 6 do
		local col, rowN = (i - 1) % 3, math.floor((i - 1) / 3)
		local b = tapButton(street, "", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.18 + col * 0.32, 0.27 + rowN * 0.48), Size = UDim2.fromScale(0.26, 0.42), Font = Enum.Font.GothamBold }, function() end)
		local s = { b = b, kind = nil, token = 0 }
		b.Activated:Connect(function()
			if not ctx.alive() or not s.kind then
				return
			end
			local good = s.kind == "good"
			s.kind = nil
			b.Text = good and "💨" or "😾"
			ctx.feedback(good)
			if good then
				ctx.add(1)
			end
			task.delay(0.25, function()
				if not s.kind then
					b.Text = ""
				end
			end)
		end)
		spots[i] = s
	end
	task.spawn(function()
		while ctx.alive() do
			local free = {}
			for _, s in ipairs(spots) do
				if not s.kind then
					table.insert(free, s)
				end
			end
			if #free > 0 then
				local s = pickFrom(ctx, free)
				local bad = sk.bad and ctx.rng:NextNumber() < 0.22
				s.kind = bad and "bad" or "good"
				s.b.Text = pickFrom(ctx, bad and sk.bad or sk.good or { "🍂" })
				pop(s.b)
				s.token += 1
				local my = s.token
				task.delay(math.max(0.9, 1.6 - ctx.level * 0.15), function()
					if s.token == my and s.kind then
						s.kind = nil
						s.b.Text = ""
					end
				end)
			end
			task.wait(math.max(0.3, 0.6 - ctx.level * 0.05))
		end
	end)
end

-- Catch: 3 lanes, move the basket, catch the good things
function GAMES.catch(area, ctx)
	local sk = skinOf(ctx, "catch")
	-- UI review C: the arrow buttons were 0.2 of the area (32 px on a phone)
	local B = bands(ctx, { 1, FIT.Button or 48 }, { { 0, 0.78 }, { 0.8, 0.2 } })
	local field = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 46, 66), Size = UDim2.new(1, 0, B[1][2], 0), ClipsDescendants = true, Parent = area })
	UI.corner(field, 14)
	local lane = 2
	local function laneX(l: number): number
		return (l - 0.5) / 3
	end
	local basket = bigEmoji(field, sk.basket or "🧺", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(laneX(lane), 1), Size = UDim2.fromScale(0.3, 0.42) })
	local function move(l: number)
		lane = math.clamp(l, 1, 3)
		TweenService:Create(basket, TweenInfo.new(0.08), { Position = UDim2.fromScale(laneX(lane), 1) }):Play()
	end
	for l = 1, 3 do -- tap a lane to jump there
		local hit = UI.new("TextButton", { BackgroundTransparency = 1, Text = "", Position = UDim2.fromScale((l - 1) / 3, 0), Size = UDim2.fromScale(1 / 3, 1), ZIndex = 5, Parent = field })
		hit.Activated:Connect(function()
			move(l)
		end)
	end
	local ctl = row(area, B[2][1], B[2][2], 2)
	tapButton(ctl, "⬅️", { LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(70, 110, 200) }, function()
		move(lane - 1)
	end)
	tapButton(ctl, "➡️", { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(70, 110, 200) }, function()
		move(lane + 1)
	end)
	task.spawn(function()
		while ctx.alive() do
			local l = ctx.rng:NextInteger(1, 3)
			local bad = sk.bad and ctx.rng:NextNumber() < 0.28
			local drop = bigEmoji(field, pickFrom(ctx, bad and sk.bad or sk.good or { "🍎" }), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(laneX(l), -0.1), Size = UDim2.fromScale(0.26, 0.34) })
			local fall = math.max(1.1, 2 - ctx.level * 0.2)
			TweenService:Create(drop, TweenInfo.new(fall, Enum.EasingStyle.Linear), { Position = UDim2.fromScale(laneX(l), 0.86) }):Play()
			task.delay(fall, function()
				if drop.Parent and ctx.alive() and lane == l then
					ctx.feedback(not bad)
					if not bad then
						ctx.add(1)
						pop(basket)
					end
				end
				drop:Destroy()
			end)
			task.wait(math.max(0.55, 0.95 - ctx.level * 0.08))
		end
	end)
end

-- Lawyer: link each clue to the evidence that fits
function GAMES.clues(area, ctx)
	local sk = skinOf(ctx, "clues")
	local pairsList = sk.pairs or MG.Skins.lawyer.clues.pairs
	-- UI review C: on a phone the 3 answers sit side by side in one 64 px row (stacked they were 29 px each and
	-- the last one was cut off); the clue card gets the rest, its text capped at QuoteMax
	local B = bands(ctx, { 1, 64 }, { { 0, 0.26 }, { 0.4, 0.6 } })
	local clue = label(area, "", { Size = UDim2.new(1, 0, B[1][2], 0), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(250, 236, 200), TextColor3 = Color3.fromRGB(60, 40, 20), Font = Enum.Font.GothamBold })
	UI.corner(clue, 12)
	if ctx.fit then
		textCap(clue)
		clue.TextWrapped = true
		UI.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = clue })
	else
		label(area, "🔗", { Size = UDim2.new(1, 0, 0.1, 0), Position = UDim2.fromScale(0, 0.28) })
	end
	local opts = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0, B[2][1]), Size = UDim2.fromScale(1, B[2][2]), Parent = area })
	local function optsLayout()
		if ctx.fit then
			UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = opts })
		else
			UI.new("UIListLayout", { Padding = UDim.new(0.03, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = opts })
		end
	end
	optsLayout()
	local function round()
		opts:ClearAllChildren()
		optsLayout()
		local i = ctx.rng:NextInteger(1, #pairsList)
		clue.Text = pairsList[i][1]
		pop(clue)
		local choices = { i }
		while #choices < 3 do
			local j = ctx.rng:NextInteger(1, #pairsList)
			if not table.find(choices, j) then
				table.insert(choices, j)
			end
		end
		for n, j in ipairs(choices) do
			local b = tapButton(opts, pairsList[j][2], { LayoutOrder = ctx.rng:NextInteger(1, 99), Size = ctx.fit and UDim2.fromScale(0.32, 1) or UDim2.fromScale(1, 0.3), BackgroundColor3 = Color3.fromRGB(70, 80, 110), Font = Enum.Font.GothamBold }, function()
				if not ctx.alive() then
					return
				end
				ctx.feedback(j == i)
				if j == i then
					ctx.add(1)
				end
				round()
			end)
			if ctx.fit then
				b.TextWrapped = true
				textCap(b, 20)
			end
			local _ = n
		end
	end
	round()
end

-- Lawyer (and the Lose "NUH-UH!" job): shout OBJECTION! at the story that doesn't add up
function GAMES.objection(area, ctx)
	local sk = skinOf(ctx, "objection")
	local lines = sk.lines or MG.Skins.lawyer.objection.lines
	-- UI review C (design review, phone 784x360): the quote grew to ~44 px and the buttons were cut off at the
	-- bottom. On a phone: the quote is capped at QuoteMax (~28), and quote + buttons are sized to the play area.
	local B = bands(ctx, { 1, 56 }, { { 0, 0.5 }, { 0.58, 0.4 } })
	local face = bigEmoji(area, "🧑", { Size = UDim2.fromScale(0.2, ctx.fit and math.min(0.34, B[1][2]) or 0.34) })
	local bubble = label(area, "", { Position = UDim2.fromScale(0.22, B[1][1]), Size = UDim2.fromScale(0.78, B[1][2]), BackgroundTransparency = 0, BackgroundColor3 = WHITE, TextColor3 = Color3.fromRGB(20, 20, 30), Font = Enum.Font.GothamBold, TextWrapped = true })
	UI.corner(bubble, 14)
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = bubble })
	if ctx.fit then
		textCap(bubble)
		textCap(face, 56)
	end
	local btns = row(area, B[2][1], B[2][2], 2)
	local current = nil
	local last = 0
	local function nextLine()
		local i
		repeat
			i = ctx.rng:NextInteger(1, #lines)
		until i ~= last or #lines < 2
		last = i
		current = lines[i]
		bubble.Text = "“" .. current[1] .. "”"
		face.Text = "🧑"
		pop(bubble)
	end
	local function answer(objected: boolean)
		if not ctx.alive() or not current then
			return
		end
		local ok = objected == current[2]
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
		end
		if objected then
			face.Text = ok and "😳" or "🤨"
			if ok then
				UI.sound("ImportantSlam", 0.4)
			end
		end
		current = nil
		task.delay(0.45, function()
			if ctx.alive() then
				nextLine()
			end
		end)
	end
	tapButton(btns, sk.object or MG.Objection, { LayoutOrder = 1, BackgroundColor3 = Color3.fromRGB(220, 60, 60), Font = Enum.Font.FredokaOne }, function()
		answer(true)
	end)
	tapButton(btns, sk.fine or MG.Fine, { LayoutOrder = 2, BackgroundColor3 = Color3.fromRGB(70, 90, 130) }, function()
		answer(false)
	end)
	nextLine()
end

-- Professor / engineer: tap 5 lights in order; lines connect them
function GAMES.circuit(area, ctx)
	local sk = skinOf(ctx, "circuit")
	local board = UI.new("Frame", { BackgroundColor3 = sk.board or Color3.fromRGB(34, 70, 52), Size = UDim2.fromScale(1, 1), Parent = area })
	UI.corner(board, 14)
	UI.stroke(board, Color3.fromRGB(150, 110, 70), 6, 0)
	local nextN, nodes, wires = 1, {}, {}
	local function wire(a: GuiObject, b: GuiObject)
		local pa = a.AbsolutePosition + a.AbsoluteSize / 2 - board.AbsolutePosition
		local pb = b.AbsolutePosition + b.AbsoluteSize / 2 - board.AbsolutePosition
		local d = pb - pa
		local w = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(255, 240, 150), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((pa.X + pb.X) / 2, (pa.Y + pb.Y) / 2), Size = UDim2.fromOffset(d.Magnitude, 4), Rotation = math.deg(math.atan2(d.Y, d.X)), ZIndex = 1, Parent = board })
		table.insert(wires, w)
	end
	local function newBoard()
		for _, n in ipairs(nodes) do
			n:Destroy()
		end
		for _, w in ipairs(wires) do
			w:Destroy()
		end
		nodes, wires, nextN = {}, {}, 1
		local used = {}
		for n = 1, 5 do
			local cell
			repeat
				cell = ctx.rng:NextInteger(0, 11)
			until not used[cell]
			used[cell] = true
			local cx, cy = cell % 4, math.floor(cell / 4)
			-- UI review C: on a phone the lights are 48 px and the rows spread out (56 px lights 49 px apart overlapped)
			local nodePx = ctx.fit and (FIT.Button or 48) or 56
			local nodeY = ctx.fit and (0.17 + cy * 0.33) or (0.2 + cy * 0.3)
			local b = tapButton(board, tostring(n), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.14 + cx * 0.24 + ctx.rng:NextNumber(-0.04, 0.04), nodeY), Size = UDim2.fromOffset(nodePx, nodePx), BackgroundColor3 = Color3.fromRGB(80, 90, 100), Font = Enum.Font.FredokaOne, ZIndex = 3 }, function() end)
			UI.corner(b, nodePx / 2)
			b.Activated:Connect(function()
				if not ctx.alive() then
					return
				end
				if n == nextN then
					b.BackgroundColor3 = Color3.fromRGB(255, 220, 80)
					b.TextColor3 = Color3.fromRGB(40, 30, 0)
					if n > 1 then
						wire(nodes[n - 1], b)
					end
					nextN += 1
					UI.sound("Pop", 0.3)
					if nextN > 5 then
						ctx.add(1)
						ctx.feedback(true)
						task.delay(0.35, function()
							if ctx.alive() then
								newBoard()
							end
						end)
					end
				elseif n >= nextN then
					ctx.feedback(false)
					for i = 1, 5 do
						nodes[i].BackgroundColor3 = Color3.fromRGB(80, 90, 100)
						nodes[i].TextColor3 = WHITE
					end
					for _, w in ipairs(wires) do
						w:Destroy()
					end
					wires, nextN = {}, 1
				end
			end)
			nodes[n] = b
		end
	end
	newBoard()
end

-- Professor: students doze off; tap the sleepy ones before they snore
function GAMES.sleepy(area, ctx)
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = area }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.31, 0, 0.47, 0), CellPadding = UDim2.new(0.02, 0, 0.04, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	local kids = {}
	for i = 1, 6 do
		local k = { asleep = false, token = 0 }
		k.b = tapButton(grid, MG.Awake, { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(150, 110, 70), Font = Enum.Font.GothamBold }, function()
			if not ctx.alive() then
				return
			end
			if k.asleep then
				k.asleep = false
				k.token += 1
				k.b.Text = MG.Woke
				pop(k.b)
				ctx.add(1)
				ctx.feedback(true)
				task.delay(0.5, function()
					if not k.asleep then
						k.b.Text = MG.Awake
					end
				end)
			else
				ctx.feedback(false)
			end
		end)
		kids[i] = k
	end
	task.spawn(function()
		while ctx.alive() do
			local awake = {}
			for _, k in ipairs(kids) do
				if not k.asleep then
					table.insert(awake, k)
				end
			end
			if #awake > 0 then
				local k = pickFrom(ctx, awake)
				k.asleep = true
				k.token += 1
				local my = k.token
				k.b.Text = MG.Asleep
				pop(k.b)
				task.delay(math.max(1.4, 2.4 - ctx.level * 0.2), function()
					if k.token == my and k.asleep then -- too late: snoring, then they wake by themselves
						k.b.Text = "💤"
						task.delay(0.5, function()
							if k.token == my then
								k.asleep = false
								k.b.Text = MG.Awake
							end
						end)
					end
				end)
			end
			task.wait(math.max(0.45, 0.85 - ctx.level * 0.08))
		end
	end)
end

-- Doctor: tap when the beat is in the zone
function GAMES.rhythm(area, ctx)
	local track = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 30, 30), Size = UDim2.new(1, 0, 0.36, 0), Parent = area })
	UI.corner(track, 12)
	local zoneW = math.max(0.12, 0.2 - ctx.level * 0.02)
	local zoneX = 0.5
	local zone = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(60, 200, 110), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(zoneX, 0), Size = UDim2.fromScale(zoneW, 1), Parent = track })
	UI.corner(zone, 8)
	local dot = bigEmoji(track, "❤️", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(0.12, 0.9), ZIndex = 3 })
	local x, dir = 0, 1
	local speed = 0.55 + ctx.level * 0.12
	local tapped = false
	local btn = tapButton(area, MG.Tap, { Position = UDim2.fromScale(0.15, 0.48), Size = UDim2.fromScale(0.7, 0.48), BackgroundColor3 = Color3.fromRGB(220, 60, 90), Font = Enum.Font.FredokaOne }, function() end)
	btn.Activated:Connect(function()
		if not ctx.alive() or tapped then
			return
		end
		tapped = true
		local ok = math.abs(x - zoneX) <= zoneW / 2 + 0.03
		ctx.feedback(ok)
		if ok then
			ctx.add(1)
			pop(dot)
			zoneX = ctx.rng:NextNumber(0.2, 0.8)
			zone.Position = UDim2.fromScale(zoneX, 0)
		end
	end)
	task.spawn(function()
		local last = os.clock()
		while ctx.alive() do
			local now = os.clock()
			x += dir * speed * (now - last)
			last = now
			if x >= 1 then
				x, dir, tapped = 1, -1, false
			elseif x <= 0 then
				x, dir, tapped = 0, 1, false
			end
			dot.Position = UDim2.fromScale(x, 0.5)
			task.wait()
		end
	end)
end

---------------------------------------------------------------------
-- The framework: start screen, timer, score, server check, result
---------------------------------------------------------------------
-- info: what MinigameService.begin returned. opts.onAgain() = play another; opts.onResult(result)
-- Pop-ups that arrive while a minigame (or its result) is on screen wait until it closes,
-- so e.g. the shift report card doesn't replace the result before the player sees it.
local busy = false
local waiting = {}
function Minigames.later(fn)
	if busy then
		table.insert(waiting, fn)
	else
		fn()
	end
end

function Minigames.play(info, opts)
	opts = opts or {}
	local run = GAMES[info.minigame]
	if not run then
		return
	end
	local m = UI.modal(opts.title or info.title or "", {
		color = UI.T.accent,
		big = true,
		onClose = function()
			busy = false
			local list = waiting
			waiting = {}
			task.delay(0.15, function()
				for _, fn in ipairs(list) do
					-- "Another shift" may have opened a new round already: then wait again
					Minigames.later(function()
						pcall(fn)
					end)
				end
			end)
		end,
	})
	-- set AFTER UI.modal: opening it closes the previous pop-up, whose onClose clears busy
	busy = true
	-- (UI pass #2: no busy key needed: the minigame is a UI.modal, which already hides the HUD)
	if opts.story then
		UI.label(m.content, opts.story, { LayoutOrder = 0, TextColor3 = UI.Colors.gold })
	end
	UI.label(m.content, opts.how or info.how or "", { LayoutOrder = 1 })
	UI.label(m.content, string.format(MG.Goal, info.pass or 0) .. "   " .. string.format(MG.Time, info.seconds or 30), { LayoutOrder = 2, TextColor3 = UI.T.muted })
	local finished = false
	local score = 0
	local running = false
	local startedAt, roundSeconds = nil, info.seconds or 30 -- 1.9.3: for the speed stars
	local function finish()
		if finished then
			return
		end
		finished = true
		running = false
		local r = Remote.call("mg_finish", { game = info.minigame, score = score })
		if opts.onResult then
			pcall(opts.onResult, r)
		end
		if not m.alive() or not r or not r.ok then
			return
		end
		m.clear()
		local good = r.passed == true
		UI.label(m.content, good and string.format(MG.ResultGood, r.score) or string.format(MG.ResultMeh, r.score or 0, r.pass or 0), { LayoutOrder = 1, Font = UI.T.title, TextSize = UI.textSize(22), TextColor3 = good and UI.Colors.good or UI.T.text })
		if good and startedAt then
			-- 1.9.3 (judges): 1-3 stars for how fast you hit the goal
			local used = (os.clock() - startedAt) / math.max(1, roundSeconds)
			local stars = used <= Config.Minigames.ThreeStars and 3 or (used <= Config.Minigames.TwoStars and 2 or 1)
			local st = UI.label(m.content, string.rep("⭐", stars) .. string.rep("☆", 3 - stars) .. "  " .. MG.StarWords[stars], { LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Center, Font = UI.T.title, TextSize = UI.textSize(26), TextColor3 = UI.Colors.gold })
			st.Name = "Stars"
			UI.sound(stars == 3 and "BadgeSparkle" or "LevelUp", 0.4)
		end
		if not good and not r.flagged then
			-- batch 2 #17: "So close!" only when you really were close (half the goal or more)
			local close = (r.score or 0) >= math.max(1, (r.pass or 0) / 2)
			UI.label(m.content, close and MG.FailTip or MG.FailTipLow, { LayoutOrder = 2, TextColor3 = UI.T.muted }) -- 1.9.3: not a dead end
		end
		if r.flagged then
			UI.label(m.content, MG.TooFast, { LayoutOrder = 2, TextColor3 = UI.Colors.bad })
		end
		if (r.coins or 0) > 0 then
			UI.label(m.content, string.format(MG.Pay, r.coins), { LayoutOrder = 3, TextColor3 = UI.Colors.gold })
		end
		UI.sound(good and "LevelUp" or "SadTrombone", 0.5)
		-- UI review C: on a phone "Again" and "Break" sit side by side, so the result card fits without scrolling
		local fitBtns = FIT.FitPhone and UI.isPhone() and opts.onAgain ~= nil
		local btnParent = m.content
		if fitBtns then
			btnParent = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.max(UI.minTouch(), FIT.StartButton or 48)), LayoutOrder = 10, Parent = m.content }, {
				UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, FIT.Gap or 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
		end
		local half = fitBtns and { Size = UDim2.new(0.5, -(FIT.Gap or 8) / 2, 1, 0) } or {}
		if opts.onAgain then
			UI.button(btnParent, MG.Again, function()
				m.close()
				opts.onAgain()
			end, { LayoutOrder = 10, BackgroundColor3 = UI.Colors.good, Size = half.Size })
		end
		UI.button(btnParent, MG.Break, function()
			m.close()
		end, { LayoutOrder = 11, Size = half.Size })
		m.focus()
	end
	local function startRound()
		if running or finished then
			return
		end
		running = true
		-- tell the server the round really starts now (reading the intro doesn't count)
		task.spawn(Remote.call, "mg_go", { game = info.minigame })
		m.clear()
		-- UI review C: on a phone the play area is sized so the whole round fits the pop-up with no scrolling
		-- (at 784x360 the old 170-260 px area pushed the bottom buttons out of sight), and the timer row is
		-- 30 px with the time bar inside it (was a 40 px row + an 8 px bar + a 10 px gap)
		local fitH = fitAreaHeight()
		local topH = fitH and (FIT.TopRow or 30) or 40
		local textH = fitH and UDim2.new(0.33, 0, 1, -8) or UDim2.fromScale(0.33, 1)
		local top =UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, topH), LayoutOrder = 1, Parent = m.content })
		local timeL = label(top, "", { Size = textH, TextXAlignment = Enum.TextXAlignment.Left })
		local scoreL = label(top, "", { Size = textH, Position = UDim2.fromScale(0.33, 0) })
		-- batch 2 #17: the score already reads "⭐ 3 / 6", so this corner stays empty until the goal is reached
		local goalL = label(top, "", { Size = textH, Position = UDim2.fromScale(0.66, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UI.T.muted })
		if fitH then
			for _, l in ipairs({ timeL, scoreL, goalL }) do
				textCap(l, FIT.TopText or 20)
			end
		end
		local barBack = UI.new("Frame", { BackgroundColor3 = UI.T.panel2, Size = UDim2.new(1, 0, 0, 8), LayoutOrder = 2, Parent = m.content })
		if fitH then
			barBack.Parent = top
			barBack.Position = UDim2.new(0, 0, 1, -6)
			barBack.Size = UDim2.new(1, 0, 0, 6)
		end
		UI.corner(barBack, 4)
		local barFill = UI.new("Frame", { BackgroundColor3 = UI.T.accent, Size = UDim2.fromScale(1, 1), Parent = barBack })
		UI.corner(barFill, 4)
		-- batch 3: on phones the play area fits the screen, so the bottom buttons are never cut off
		local vpY = workspace.CurrentCamera.ViewportSize.Y
		local fits = ({ mop = true, trash = true, sweep = true, catch = true, clues = true, objection = true, circuit = true, sleepy = true, rhythm = true })[info.minigame]
		local areaH = fitH or (fits and math.clamp(math.floor(vpY * (UI.isPhone() and 0.46 or 0.34)), 170, 240) or 260)
		local area = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, areaH), LayoutOrder = 3, Parent = m.content })
		local flash = UI.new("Frame", { BackgroundColor3 = UI.Colors.good, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = area })
		-- 1.9.3 (user: minigames were exhausting): the round ends by itself the moment you reach the goal
		local pass = info.pass or math.huge
		local goalHit = false
		local ctx = {
			fit = fitH ~= nil, -- UI review C: games lay out their rows with bands() to fit areaH
			areaH = areaH,
			level = info.level or 1,
			rng = Random.new(info.seed or os.time()),
			data = info.data, -- 1.9.1: game-specific data from the server (e.g. a restaurant menu)
		}
		function ctx.alive(): boolean
			return running and m.alive()
		end
		function ctx.add(n: number)
			score += n
			scoreL.Text = string.format(MG.Score, score, info.pass or 0)
			if not goalHit and score >= pass then
				goalHit = true
				goalL.Text = MG.GoalDone
				goalL.TextColor3 = UI.Colors.good
				task.delay(Config.Minigames.AutoFinishDelay, finish)
			end
		end
		local combo = 0
		function ctx.feedback(ok: boolean)
			-- 1.9.3 (judges): a combo counter for hits in a row
			combo = ok and combo + 1 or 0
			if combo >= 2 then
				scoreL.Text = string.format(MG.Score, score, info.pass or 0) .. "  🔥x" .. combo
			end
			UI.sound(ok and "BrainCellGained" or "CartoonBoing", 0.3)
			if UI.effects() > 0 and not UI.reducedMotion() then
				flash.BackgroundColor3 = ok and UI.Colors.good or UI.Colors.bad
				flash.BackgroundTransparency = 0.6
				TweenService:Create(flash, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
			end
		end
		ctx.add(0)
		run(area, ctx)
		local seconds = info.seconds or 30
		local t0 = os.clock()
		startedAt, roundSeconds = t0, seconds
		task.spawn(function()
			while running and m.alive() do
				local left = math.max(0, seconds - (os.clock() - t0))
				timeL.Text = string.format(MG.Time, math.ceil(left))
				barFill.Size = UDim2.fromScale(left / seconds, 1)
				if left <= 0 then
					break
				end
				task.wait(0.1)
			end
			if m.alive() then -- 1.9.3 audit: closing the pop-up quits; it no longer sends a half-played score
				finish()
			end
		end)
	end
	-- UI review C: a 48 px START on a phone (was 56), so it stays on screen under a long "how to play"
	local startH = (FIT.FitPhone and UI.isPhone()) and math.max(UI.minTouch(), FIT.StartButton or 48) or 56
	UI.button(m.content, MG.Start, startRound, { LayoutOrder = 5, BackgroundColor3 = UI.Colors.good, Size = UDim2.new(1, 0, 0, startH) })
	-- batch 3 test hook: Studio tests fire this to press START (simulated taps don't reach buttons there)
	local hook = Instance.new("BindableEvent")
	hook.Name = "MinigameStartHook"
	hook.Event:Connect(startRound)
	hook.Parent = m.content
	local closeHook = Instance.new("BindableEvent")
	closeHook.Name = "MinigameCloseHook"
	closeHook.Event:Connect(function()
		m.close()
	end)
	closeHook.Parent = m.frame or m.content.Parent
	m.focus()
end

-- batch 3 test hook: the SERVER (Studio tests) can ask this client to start a real round through a normal
-- request, e.g. { action = "losejob_start", args = { id = "memes" } }. Players can't send ToClient events.
Remote.on("testMinigame", function(d)
	local info = Remote.call(tostring(d.action), d.args or {})
	if info and info.ok and info.minigame then
		Minigames.play(info)
	end
end)

return Minigames
