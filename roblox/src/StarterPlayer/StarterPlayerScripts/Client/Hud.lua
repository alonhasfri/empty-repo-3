-- Hud: the main screen, laid out like a real simulator game.
--   Top-left:     brain counter (movable in Settings)
--   Left:         2-column grid of activity buttons (icons + labels)
--   Top-center:   title banner + "STEP X OF Y" tutorial card
--   Right:        settings/staff buttons, big SHOP and MAP buttons
--   Bottom-center: brain bar (like a level bar) + meter + pass buttons (cash-grab look)
--   Right-bottom: Dr. Wrinkles speech bubble
-- Everything re-themes with your brain (lobby and Lose path = loud cash grab).

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local Shared = ReplicatedStorage.Shared
local Brain = require(Shared.Brain)
local Config = require(Shared.Config)
local Narration = require(Shared.Narration)
local Content = require(Shared.Content)

local UI = require(script.Parent.UI)

local Hud = {}
Hud.onMenu = nil
Hud.onAdmin = nil
Hud.onStation = nil
Hud.onChoosePath = nil
Hud.onBuyPass = nil
Hud.onSaveSettings = nil

local themed = {}
local function themedPart(fn)
	table.insert(themed, fn)
	fn(UI.T)
end
UI.onTheme(function(T)
	for _, fn in ipairs(themed) do
		pcall(fn, T)
	end
end)

local function outlined(label: TextLabel, thickness: number?)
	local s = label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = thickness or 2
	s.Parent = label
	return s
end

-- 1.7.2: HUD buttons stay thumb-sized on small phones (48 px AFTER the device shrink)
local MT = UI.minTouch()

-- UI review B (Dec 13, Config.UIPassHud): sizes in REAL screen pixels -> mockup pixels (the HUD's UIScale shrinks
-- everything by UI.D on phones, so a 14 px label drew at ~12 px)
local UPH = Config.UIPassHud or {}
local function realPx(real: number?, minMock: number?): number
	return math.max(minMock or 0, math.ceil((tonumber(real) or 0) / math.max(0.1, UI.D or 1)))
end
local function hudText(): number
	return realPx(UPH.MinTextReal or 14, 14)
end
-- the emoji at the start of a line ("💼 Pick a job" -> "💼", "Pick a job"), when an icon is drawn instead
local function splitLeadEmoji(s: string?): (string?, string)
	s = tostring(s or "")
	local lead, rest = string.match(s, "^([\128-\255]+)%s+(.*)$")
	if lead and rest then
		return lead, rest
	end
	return nil, s
end
-- #9: a real icon (Config.Icons via UI.icon) in `holder`; hidden when there is no uploaded icon for `key`.
-- Returns true when the icon is shown (the caller then drops the emoji from its text).
local function setLineIcon(holder: Frame, key: string?, emoji: string?): boolean
	if not (UPH.UseIcons and key and UI.iconImage(key)) then
		key = nil
	end
	if holder:GetAttribute("IconKey") ~= (key or "") then
		holder:SetAttribute("IconKey", key or "")
		for _, c in ipairs(holder:GetChildren()) do
			c:Destroy()
		end
		if key then
			pcall(UI.icon, holder, key, emoji or "", { Size = UDim2.fromScale(1, 1) }, true)
		end
	end
	holder.Visible = key ~= nil
	return key ~= nil
end

-- UI pass (Dec 13) #2: HUD parts that hide while the phone, a pop-up or a minigame is open (UI.hudHidden).
-- hudVis remembers what the game wants each part to show, so it comes back exactly as it should.
local hudWant = setmetatable({}, { __mode = "k" })
local function hudVis(el: GuiObject, want: boolean)
	hudWant[el] = want
	el.Visible = want and not UI.hudHidden()
end
local function hudWanted(el: GuiObject): boolean
	local w = hudWant[el]
	if w == nil then
		return el.Visible
	end
	return w
end
UI.onHudHidden(function(hidden: boolean)
	for el, w in pairs(hudWant) do
		if el.Parent then
			el.Visible = w and not hidden
		end
	end
end)

local function text(parent, props)
	local l = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
		Parent = parent,
	})
	for k, v in pairs(props) do
		l[k] = v
	end
	return l
end

---------------------------------------------------------------------
-- TOP-LEFT: brain counter
---------------------------------------------------------------------
-- batch 2 rebuild (user: "it simply does not look the same"): every number below is MEASURED from the toy mockup
-- (844x390). The mockup border sits INSIDE its boxes, a Roblox UIStroke sits OUTSIDE, so each frame here is the
-- mockup box minus its border (card 236 wide with a 3 px border = a 230 px frame).
local top = UI.new("Frame", { Name = "Counter", Position = UDim2.new(0, 17, 0, 15), Size = UDim2.fromOffset(230, 132), Parent = UI.gui })
local topScale = UI.new("UIScale", { Parent = top })
-- 1.9.6 (user: "it doesn't look like the UI we decided"): laid out like the mockups: a rounded icon tile, the number
-- with "brain cells" under it, IQ and coins stacked on the right, and the next step + GO INSIDE the same card
local brainTile = UI.new("Frame", { Name = "BrainTile", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.new(1, 1, 1), Parent = top }, {
	UI.new("UICorner", { CornerRadius = UDim.new(0, 14) }),
	UI.new("UIGradient", { Name = "TileGradient", Rotation = 90 }),
})
local brainIcon = text(brainTile, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), Text = "" })
-- batch 2 rebuild: the mockup white line-art brain (tools/png_white/brainline.png), 22 px in the 40 px tile
local brainArt = UI.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(Config.UI.BrainLineIcon), ScaleType = Enum.ScaleType.Fit, Parent = brainTile })
UI.emojiUntilLoaded(brainArt, "🧠")
local cellsLabel = text(top, { Position = UDim2.fromOffset(66, 19), Size = UDim2.new(1, -132, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, Text = "86,000,000,000" })
outlined(cellsLabel, 2.5)
local cellsSub = text(top, { Position = UDim2.fromOffset(58, 35), Size = UDim2.new(1, -136, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Text = Content.HudCard and Content.HudCard.BrainCells or "brain cells", Visible = false }) -- (the mockup: just the number)
local chipRow = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 13), Size = UDim2.fromOffset(84, 40), Parent = top }, {
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 9), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
})
local iqChip = UI.chip(chipRow, "IQ 100", Color3.fromRGB(255, 170, 40), { TextSize = 12, Size = UDim2.fromOffset(10, 14), LayoutOrder = 1 })
local coinChip = UI.chip(chipRow, "", Color3.fromRGB(230, 180, 30), { TextSize = 12, Size = UDim2.fromOffset(10, 14), Visible = false, LayoutOrder = 2 })
for _, c in ipairs({ iqChip, coinChip }) do
	local p = c:FindFirstChildOfClass("UIPadding")
	if p then
		p.PaddingLeft, p.PaddingRight = UDim.new(0, 5), UDim.new(0, 5) -- (mockup: 7 px inside a 2 px border)
	end
	UI.corner(c, 7)
end
-- 1.9.6 brain looks: the card is painted in your brain's look (fancy / glass / toy / cash grab / washed)
UI.skin(top)
UI.onLook(function(L, key)
	-- full 3D: gloss and rim on the card in the chunky looks (its side and shadow are the backing behind it)
	if key == "toy" or key == "cashgrab" then
		UI.shine(top)
	end
	for _, n in ipairs({ "Gloss", "Rim" }) do
		local p = top:FindFirstChild(n)
		if p then
			p.Visible = key == "toy" or key == "cashgrab"
		end
	end
	cellsLabel.Font = L.title
	cellsLabel.TextColor3 = L.text
	local st = cellsLabel:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 1 -- the mockups: a clean number, no heavy outline
	end
	-- batch 2 rebuild: the toy number has a hard 2 px shadow (text-shadow: 0 2px 0 #12245e)
	local chunkyText = key == "toy" or key == "cashgrab"
	UI.dropShadow(cellsLabel, chunkyText and L.stroke or nil, 2)
	cellsSub.TextColor3 = L.muted
	cellsSub.Font = L.body
	local tg = brainTile:FindFirstChild("TileGradient")
	tg.Color = ColorSequence.new(L.badge1 or L.prim1, L.badge2 or L.prim2)
	local ts = brainTile:FindFirstChildOfClass("UIStroke") or UI.new("UIStroke", { Parent = brainTile })
	ts.Color, ts.Thickness, ts.Transparency = L.stroke, (key == "toy" or key == "cashgrab") and 3 or 0, 0
	-- (the mockup tile: a 3 px border and a 3 px raised edge)
	if (key == "toy" or key == "cashgrab") and not brainTile:FindFirstChild("Lip") then
		UI.addLip(brainTile, L.stroke, 3)
	end
	if brainTile:FindFirstChild("Lip") then
		brainTile.Lip.BackgroundColor3 = L.stroke
		brainTile.Lip.Visible = key == "toy" or key == "cashgrab"
	end
	iqChip.Font = L.font
	coinChip.Font = L.font
	for _, c in ipairs({ iqChip, coinChip }) do
		local cs = c:FindFirstChildOfClass("UIStroke") or UI.new("UIStroke", { Parent = c })
		cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cs.Color, cs.Thickness, cs.Transparency = L.stroke, (key == "toy" or key == "cashgrab") and 2 or 1, (key == "toy" or key == "cashgrab") and 0 or 0.6
	end
	if L.titleFace then
		pcall(function()
			cellsLabel.FontFace = Font.new(L.titleFace, Enum.FontWeight.Bold)
		end)
	end
	-- the washed-out look: no bright chips either
	if key == "washed" then
		iqChip.BackgroundColor3, coinChip.BackgroundColor3 = L.inner, L.inner
		iqChip.TextColor3, coinChip.TextColor3 = L.text, L.text
	else
		-- the mockups: a yellow IQ chip and a green coin chip, dark text
		iqChip.BackgroundColor3, coinChip.BackgroundColor3 = Color3.fromRGB(255, 210, 63), Color3.fromRGB(95, 224, 143)
		iqChip.TextColor3, coinChip.TextColor3 = Color3.fromRGB(58, 42, 0), Color3.fromRGB(8, 53, 26)
	end
end)

-- 1.9 (UI judge): ONE chip row under the counter card for status and career (no floating status lines)
local P19 = Content.Phone19
local infoRow = UI.new("Frame", { Name = "Chips", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, 4), Size = UDim2.new(1, 60, 0, 22), Parent = top }, {
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
})
local function updateChips(st)
	for _, c in ipairs(infoRow:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local chips = {}
	if st.stage and st.stage ~= "human" and st.stageEmoji then
		table.insert(chips, { st.stageEmoji .. " " .. tostring(st.stageName or ""), UI.T.accent })
	end
	if st.job and st.path == "Gain" then
		table.insert(chips, { string.format(P19.ChipJob, tostring((st.career and st.career.title) or st.job)), Color3.fromRGB(70, 160, 110), "jobs" })
	end
	if st.frozen then
		table.insert(chips, { P19.ChipStress, UI.Colors.bad })
	end
	if st.comeback then
		table.insert(chips, { P19.ChipComeback, Color3.fromRGB(150, 90, 200) })
	end
	if st.canSave == false then
		table.insert(chips, { P19.ChipNoSave, UI.Colors.bad })
	end
	for i, c in ipairs(chips) do
		if i > 3 then
			break -- never more than one tidy row
		end
		local ts = UPH.MinTextReal and math.max(UI.textSize(12), hudText()) or UI.textSize(12) -- #8: >= 14 px on screen
		local label = c[1]
		local lead, rest = nil, label
		if c[3] then
			lead, rest = splitLeadEmoji(label)
		end
		local chip = UI.chip(infoRow, label, c[2], { LayoutOrder = i, TextSize = ts, Size = UDim2.fromOffset(10, ts + 8) })
		-- #9: the job chip shows the real Jobs icon instead of 💼
		if c[3] and lead then
			local isz = realPx(UPH.IconReal or 18, 14)
			local holder = UI.new("Frame", { Name = "ChipIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -(isz + 3), 0.5, 0), Size = UDim2.fromOffset(isz, isz), Parent = chip })
			if setLineIcon(holder, c[3], lead) then
				chip.Text = rest
				local pad = chip:FindFirstChildOfClass("UIPadding")
				if pad then
					pad.PaddingLeft = UDim.new(0, 8 + isz + 3)
				end
			else
				holder:Destroy()
			end
		end
	end
	infoRow.Visible = #chips > 0 and not st.dead
end

-- 1.9 Gain path redesign: the progress path strip (Job → Shift → Promotion → Next job), under the chips
local PS = Content.PathStrip
local stackH = 96 -- how tall the counter + chips (+ strip) column is; the activity buttons sit under it
local strip = UI.new("Frame", { Name = "PathStrip", Position = UDim2.fromOffset(11, 62), Size = UDim2.new(1, -22, 0, 58), Visible = false, Parent = top })
UI.corner(strip, 13)
-- batch 2 rebuild: the card grows with its inner row whenever that row appears (after the calm start too)
local stripH = 58 -- (UI review B #3: taller when the next-step line wraps to 2 lines)
local function cardHeight(): number
	if not strip.Visible then
		return 64
	end
	return UPH.CardGoalTwoLines and (62 + stripH + 10) or 132
end
strip:GetPropertyChangedSignal("Visible"):Connect(function()
	top.Size = UDim2.fromOffset(230, cardHeight())
end) -- 1.9.6: an inner row of the card (the mockups), not a second box
-- batch 2 #5: everything on the strip stops 82 px from the right, so it never runs under GO (64 px + margins)
local stepsRow = UI.new("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -82, 0, 16), Parent = strip }, { -- 1.9.6: hidden (the mockups show only the next step)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local stepLabels = {} -- batch 2 sweep: step names at 10 px with 2 px gaps so all four fit (needed 131 px of 118)
for i, name in ipairs(PS.Steps) do
	stepLabels[i] = UI.new("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), Font = Enum.Font.GothamBold, TextSize = 10, Text = (i > 1 and "› " or "") .. name, LayoutOrder = i, Parent = stepsRow })
end
local stripText = UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 13), Size = UDim2.new(1, -80, 0, 17), Font = Enum.Font.GothamMedium, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), Text = "", Parent = strip }, { UI.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }) }) -- 1.9.1: longer "next step" lines shrink to fit
-- UI review B #9: the real icon of where GO takes you (Jobs, Library, Work...) instead of the line's emoji
local stripIcon = UI.new("Frame", { Name = "GoalIcon", BackgroundTransparency = 1, Visible = false, Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(18, 18), Parent = strip })
local stripBar = UI.new("Frame", { Position = UDim2.fromOffset(10, 35), Size = UDim2.new(1, -80, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 66, 90), Parent = strip })
UI.corner(stripBar, 4)
local stripFill = UI.new("Frame", { Size = UDim2.fromScale(0, 1), Parent = stripBar })
UI.corner(stripFill, 4)
-- batch 2 sweep: GO is finger-sized (it was 40x28 on phones)
local stripGo = UI.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 9), Size = UDim2.fromOffset(50, 40), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = PS.Go, Parent = strip })
UI.corner(stripGo, 10)
-- 1.9.6 brain looks: the strip is a look panel, GO is the look's main button
UI.skin(stripGo, "primary")
UI.onLook(function(L)
	strip.BackgroundColor3 = L.inner -- the card's inner row
	strip.BackgroundTransparency = L.innerT or 0
	stripText.TextColor3 = L.text
	stripText.Font = L.font
	stripGo.TextColor3 = L.primText
	stripGo.Font = L.title == Enum.Font.Merriweather and Enum.Font.GothamBlack or L.title -- (the thin serif read faint on a small button)
	stripGo.TextSize = 16 -- (mockup: 16 px bold, a 3 px border and a 4 px lip)
	UI.dropShadow(stripGo, (L.strokeW and L.strokeW >= 3) and L.prim2:Lerp(Color3.new(0, 0, 0), 0.45) or nil, 2)
	local gs = stripGo:FindFirstChild("LookStroke") or stripGo:FindFirstChildOfClass("UIStroke") or UI.new("UIStroke", { Name = "LookStroke", Parent = stripGo })
	gs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local chunky = L.strokeW and L.strokeW >= 3
	gs.Color, gs.Thickness, gs.Transparency = L.primStroke or L.stroke, chunky and 3 or 1, chunky and 0 or 0.5
	if chunky and not stripGo:FindFirstChild("Lip") then
		UI.addLip(stripGo, L.stroke, 4)
	elseif stripGo:FindFirstChild("Lip") then
		stripGo.Lip.Visible = chunky and true or false
		stripGo.Lip.BackgroundColor3 = L.stroke
	end
	stripFill.BackgroundColor3 = L.accent
	-- the mockup: a dark track (the look outline colour) under the yellow fill
	stripBar.BackgroundColor3 = L.strokeW and L.strokeW >= 3 and (L.lip or L.stroke) or L.inner -- (toy: navy; cash grab: deep purple, not its yellow outline)
	stripBar.BackgroundTransparency = L.strokeW and L.strokeW >= 3 and 0 or (L.innerT or 0)
end)
local stripTarget = nil
-- batch 4: tap the strip (not GO) to see your whole Brain Road (every milestone and what it unlocks)
local stripTap = UI.new("TextButton", { Name = "RoadTap", BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -70, 1, 0), ZIndex = 3, Parent = strip })
stripTap.Activated:Connect(function()
	if Hud.onStation then
		Hud.onStation("road")
	end
end)
-- UI review B #3 (Config.UIPassHud.CardGoalTwoLines): the next-step line used to be one 13 px line squeezed
-- left of GO and always ended in "…". Now it runs across the whole card on up to 2 lines (>= 14 px on screen),
-- with the progress bar and GO in a row under it. The card grows to fit.
local function stripLayout()
	if not UPH.CardGoalTwoLines then
		return
	end
	local t = hudText()
	local lineH = math.ceil(t * 1.25)
	local go = typeof(UPH.GoButtonReal) == "Vector2" and UPH.GoButtonReal or Vector2.new(56, 44)
	local goW, goH = realPx(go.X, 50), realPx(go.Y, 40)
	local isz = realPx(UPH.IconReal or 18, 16)
	stripIcon.Size = UDim2.fromOffset(isz, isz)
	stripIcon.Position = UDim2.fromOffset(10, 5 + math.floor((lineH - isz) / 2))
	local ix = stripIcon.Visible and (10 + isz + 5) or 10
	-- one line when the text fits on one, else up to CardGoalLines (the card only grows when it must)
	local maxLines = math.max(1, UPH.CardGoalLines or 2)
	local lines = maxLines
	local ok, size = pcall(function()
		return game:GetService("TextService"):GetTextSize(stripText.Text, t, stripText.Font, Vector2.new(math.max(40, 230 - 22 - ix - 8), 1000))
	end)
	if ok and typeof(size) == "Vector2" then
		lines = math.clamp(math.ceil(size.Y / lineH - 0.1), 1, maxLines)
	end
	local textH = lineH * lines
	local c = stripText:FindFirstChildOfClass("UITextSizeConstraint")
	if c then
		c:Destroy() -- (it capped the line at 13 px and shrank it to 8)
	end
	stripText.TextScaled = false
	stripText.TextSize = t
	stripText.TextWrapped = true
	stripText.TextTruncate = Enum.TextTruncate.AtEnd -- (only if even 2 lines are not enough)
	stripText.TextYAlignment = Enum.TextYAlignment.Top
	stripText.Position = UDim2.fromOffset(ix, 5)
	stripText.Size = UDim2.new(1, -(ix + 8), 0, textH)
	local rowY = 5 + textH + 3
	stripGo.Size = UDim2.fromOffset(goW, goH)
	stripGo.Position = UDim2.new(1, -9, 0, rowY)
	stripBar.Position = UDim2.fromOffset(10, rowY + math.floor((goH - 8) / 2))
	stripBar.Size = UDim2.new(1, -(10 + goW + 9 + 10), 0, 8)
	stripTap.Size = UDim2.new(1, -(goW + 14), 1, 0)
	stripH = rowY + goH + 6
	strip.Size = UDim2.new(1, -22, 0, stripH)
	top.Size = UDim2.fromOffset(230, cardHeight())
end
stripGo.Activated:Connect(function()
	Hud.tutorialEvent("go") -- batch 2 #3: the tutorial's "Tap GO" step
	if stripTarget and Hud.onStation then
		Hud.onStation(stripTarget)
	end
end)
-- 1.9.1 fun fixes ("no visible short-term goal on Lose"): the strip shows the NEXT animal form and how close you
-- are (log scale, like the brain shrinking feels), with the stages Human › Barely human › Animal › Rock.
local function updateLoseStrip(st)
	stripFill.BackgroundColor3 = UI.look().accent -- 1.9.6: the strip itself is painted by the brain look
	local stages = Brain.Stages
	local cells = math.max(1, st.cells or 1)
	local idx = #stages
	for i, s in ipairs(stages) do
		if cells <= s.max and not s.secret then
			idx = i
			break
		end
	end
	-- the next (lower) non-secret stage
	local nextI = idx - 1
	while nextI >= 1 and stages[nextI].secret do
		nextI -= 1
	end
	local cur, nxt = stages[idx], stages[nextI]
	for i, l in ipairs(stepLabels) do
		l.Text = (i > 1 and "› " or "") .. (PS.LoseSteps[i] or "")
		local active = (cur.key == "human" and i == 1) or (cur.key == "barelyhuman" and i == 2) or (cur.key ~= "human" and cur.key ~= "barelyhuman" and cur.key ~= "dead" and i == 3) or (cur.key == "dead" and i == 4)
		l.TextColor3 = active and UI.look().accent or UI.look().muted
	end
	if not nxt then
		stripText.Text = PS.LoseDone
		stripFill.Size = UDim2.fromScale(1, 1)
		stripTarget = "scroller"
		return
	end
	local top = (cur.key == "human") and Config.LoseStartCells or cur.max
	local share = (math.log(top) - math.log(cells)) / math.max(0.001, math.log(top) - math.log(math.max(1, nxt.max)))
	stripText.Text = string.format(PS.LoseNext, nxt.emoji, nxt.name, math.clamp(math.floor(share * 100), 0, 99))
	stripFill.Size = UDim2.fromScale(math.clamp(share, 0.02, 1), 1)
	stripTarget = "scroller"
end

-- 1.9.3 harsh review #2: a calm start. For the first Config.UI.CalmStartSeconds only the brain card,
-- the goal line and the phone show; the progress strip and the Quick Play column fade in after.
local calmUntil = os.clock() + (Config.UI.CalmStartSeconds or 0)
local function calm(): boolean
	return os.clock() < calmUntil
end

local function updateStrip(st)
	local human = st.stage == "human" or st.stage == "barelyhuman" or st.stage == nil
	if st.path == "Lose" and not st.dead then
		strip.Visible = not calm()
		stackH = 150
		pcall(updateLoseStrip, st)
		setLineIcon(stripIcon, nil) -- (the Lose line starts with the next animal: fun content, its emoji stays)
		stripLayout()
		return
	end
	local show = st.path == "Gain" and not st.dead and human
	strip.Visible = show and not calm()
	stackH = show and 150 or 96
	if not show then
		return
	end
	for i, l in ipairs(stepLabels) do
		l.Text = (i > 1 and "› " or "") .. PS.Steps[i]
	end
	stripFill.BackgroundColor3 = UI.look().accent -- 1.9.6: the strip itself is painted by the brain look
	local c = st.career
	local step, msg, share, go = 1, PS.PickJob, 0, "jobs"
	-- 1.9.1 (user: "make the progression easier to know what you're gonna do next"): every line says the
	-- next action AND what it gets you (the next title, what unlocks), and GO takes you there.
	local needLevel = Config.Inventions and Config.Inventions.NeedLevel or 3
	local sci = c and c.jobId == "scientist"
	if (st.stress or 0) >= Config.PathStrip.StressBreakAt then
		step, msg, share, go = c and 2 or 1, PS.Break, (st.stress or 0) / 100, "coffee"
	elseif not c and (st.iq or 0) < PS.FirstJobIQ then
		step, msg, share, go = 1, string.format(PS.ReadFirst, PS.FirstJobIQ), (st.iq or 0) / PS.FirstJobIQ, "library"
	elseif not c then
		step, msg, share, go = 1, PS.PickJob, 0, "jobs"
	elseif c.project then
		step, msg, share, go = 4, string.format(PS.Project, c.project.icon, c.project.name, c.project.phase or 1), ((c.project.phase or 1) - 1) / 6, "lab"
	elseif sci and c.level >= needLevel and not (c.nextXP and c.xp >= c.nextXP) then
		step, msg, share, go = 4, PS.Invent, 1, "lab"
	elseif c.level >= 4 then
		step, msg, share = 4, st.geniusOpen and PS.Genius or PS.Top, 1
		go = st.geniusOpen and "genius" or "jobs"
	elseif c.nextXP and c.xp >= c.nextXP then
		step, msg, share, go = 3, string.format(PS.PromoIQ, c.nextIQ or 0, c.nextTitle or "?"), 1, "library"
	else
		local unlock = (sci and c.level + 1 == needLevel) and PS.UnlocksInventions or PS.UnlocksPay
		step, msg, share, go = 2, string.format(PS.Promo, c.xp or 0, c.nextXP or 1, c.nextTitle or "?", unlock), (c.xp or 0) / math.max(1, c.nextXP or 1), "work"
	end
	for i, l in ipairs(stepLabels) do
		local L = UI.look()
		l.TextColor3 = i == step and L.accent or (i < step and L.text or L.muted)
	end
	-- UI review B #9: the real icon of where GO goes replaces the line's first emoji (💼 ⭐ 📚 ☕ 🔬 ...)
	local lead, rest = splitLeadEmoji(msg)
	if lead and setLineIcon(stripIcon, go, lead) then
		msg = rest
	else
		setLineIcon(stripIcon, nil)
	end
	stripText.Text = msg
	stripLayout()
	stripFill.Size = UDim2.fromScale(math.clamp(share, 0.02, 1), 1)
	stripTarget = go
end

---------------------------------------------------------------------
-- LEFT: activity grid
---------------------------------------------------------------------
local ACTIVITIES = {
	none = {},
	-- 1.9 phone = main menu: only the Phone and Quick Play stay on the screen (plus 🆘 Unstuck top right);
	-- every other activity is an app in the phone now
	-- batch 2 #6: Store, Items and Vs Mode are phone apps now; 1.9.6 (user): Quick Play removed. On screen: Phone (and 🆘)
	Lose = {
		{ key = "phone", icon = "📱", name = "Phone", color = Color3.fromRGB(150, 80, 250) },
	},
	Gain = {
		{ key = "phone", icon = "📱", name = "Phone", color = Color3.fromRGB(150, 80, 250) },
	},
}

local grid = UI.new("ScrollingFrame", {
	Name = "Activities",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 8, 0, 74),
	Size = UDim2.new(0, 132, 1, -250),
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 0, -- 1.9.3: its 3 px bar showed as a stray white line on phones
	BorderSizePixel = 0,
	Selectable = false,
	Parent = UI.gui,
}, {
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(math.max(60, MT), math.max(60, MT)), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 2) }),
	UI.new("UISizeConstraint", { MinSize = Vector2.new(132, 140) }),
})

-- 1.9.1: the right-edge slot for the 📱 Phone button (Config.UI.PhoneButtonY = height on screen)
local phoneSlot = UI.new("Frame", {
	Name = "PhoneSlot",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -17, 0, 107), -- (set on every scale change below: the mockup puts it 104 px down, 14 from the edge)
	Size = UDim2.fromOffset(62, 68), -- batch 2 rebuild: the mockup phone button is 68x74 with its 3 px border
	Parent = UI.gui,
})

local function iconButton(parent, item, order: number, onClick)
	local T = UI.T
	local b = UI.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		-- 1.9 UI overhaul: ONE neutral tile colour (the judge: "every button a different saturated colour");
		-- the activity's own colour is only a thin stripe at the top, so tiles stay recognisable
		BackgroundColor3 = T.bg,
		BackgroundTransparency = 0.15,
		LayoutOrder = order,
		Selectable = true,
		Size = UDim2.fromOffset(math.max(60, MT), math.max(60, MT)),
		Parent = parent,
	})
	UI.skin(b, "tile") -- 1.9.6 brain looks (the button's own colour stripe is gone: the look carries it)
	local emoji = text(b, { Position = UDim2.new(0.2, 0, 0, 6), Size = UDim2.new(0.6, 0, 0.5, 0), Text = item.icon })
	-- 1.9.1 real icon art instead of the emoji (UI.iconImage / UI.drawPhoneIcon)
	local art, tint, rot = UI.iconImage(item.key)
	if art or item.key == "phone" then
		emoji.Text = ""
		if art then
			-- 1.9.6 brain looks: the colourful icon sits right on the look-coloured button (as in the mockups)
			local tile = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(0.7, 0, 0.66, 0), BackgroundTransparency = 1, Parent = b }, {
				UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }),
			})
			local img = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = art, ImageColor3 = UI.look().iconTint or tint or Color3.new(1, 1, 1), Rotation = rot or 0, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), Parent = tile })
			UI.watchIcon(img, function() -- 1.9.3: picture failed to load: show the emoji again
				tile:Destroy()
				emoji.Text = item.icon
			end)
		elseif item.key == "phone" then
			UI.drawPhoneIcon(b, { Position = UDim2.new(0.15, 0, 0, 3), Size = UDim2.new(0.7, 0, 0.6, 0) })
		else
			UI.new("ImageLabel", { BackgroundTransparency = 1, Image = art, ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0.12, 0, 0, 2), Size = UDim2.new(0.76, 0, 0.62, 0), Parent = b })
		end
	end
	-- labels: a fixed 13 px white bold label (never auto-scaled, so "Quick Play" matches its neighbours)
	local name = text(b, { Position = UDim2.new(0, 2, 1, -20), Size = UDim2.new(1, -4, 0, 16), Text = item.name, Font = UI.look().font, TextColor3 = UI.look().text, TextScaled = true })
	UI.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 9, Parent = name }) -- shrinks long names like "Quick Play" to fit instead of cutting them
	if item.key == "phone" then
		UI.shine(b) -- (full 3D: gloss and rim on the Phone button)
		-- batch 2 rebuild: the mockup Phone label: 12 px white with a hard purple shadow
		name.TextScaled = false
		name.TextSize = 12
		name.Name = "PhoneLabel"
		if UPH.MinTextReal then
			-- UI review B #8: >= 14 px on screen (it was 12 mockup px = ~11 real)
			local t = hudText()
			name.TextSize = t
			name.Position = UDim2.new(0, 2, 1, -(t + 5))
			name.Size = UDim2.new(1, -4, 0, t + 2)
		end
		UI.onLook(function(L, key)
			if not name.Parent then
				return -- (bug sweep: this phone button was rebuilt; the old label is gone)
			end
			name.Font = L.font
			UI.dropShadow(name, (key == "toy" or key == "cashgrab") and (L.tile2 or L.stroke):Lerp(Color3.new(0, 0, 0), 0.45) or nil, 2)
		end)
	end
	local scale = UI.new("UIScale", { Parent = b })
	local function s(v)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		s(1.08)
	end)
	b.MouseLeave:Connect(function()
		s(1)
	end)
	b.SelectionGained:Connect(function()
		s(1.1)
	end)
	b.SelectionLost:Connect(function()
		s(1)
	end)
	b.MouseButton1Down:Connect(function()
		s(0.9)
	end)
	b.Activated:Connect(function()
		s(1)
		UI.sound("CartoonBoing", 0.25)
		onClick()
	end)
	if T.wobble and UI.effects() > 0 and not UI.reducedMotion() then
		b.Rotation = math.random(-6, 6)
	end
	return b
end

local gridPath = "?"
-- batch 2 menu check: with Quick Play gone the rail is empty, and an empty list still drew a thin white line
local gridHasItems = false
local function buildGrid(path: string?)
	local key = path or "none"
	if key == gridPath then
		return
	end
	gridPath = key
	for _, c in ipairs(grid:GetChildren()) do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	Hud.targets = { go = stripGo } -- batch 2 #3: GO stays a tutorial target when the rail is rebuilt
	-- 1.8.1 UI review: one tidy column with at most Config.UI.HudMaxButtons; the rest go in "➕ More"
	-- 1.9.1 (user: "the phone button should be on the right"): the 📱 Phone sits alone on the right edge
	for _, c in ipairs(phoneSlot:GetChildren()) do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local all = {}
	for _, item in ipairs(ACTIVITIES[key] or {}) do
		if item.key == "phone" then
			local b = iconButton(phoneSlot, item, 1, function()
				if Hud.onStation then
					Hud.onStation(item.key)
				end
			end)
			b.Size = UDim2.fromScale(1, 1)
			Hud.targets[item.key] = b
		else
			table.insert(all, item)
		end
	end
	local maxB = Config.UI.HudMaxButtons
	local shown = #all > maxB and maxB - 1 or #all
	gridHasItems = #all > 0
	hudVis(grid, hudWanted(grid) and gridHasItems)
	for i = 1, shown do
		local item = all[i]
		Hud.targets[item.key] = iconButton(grid, item, i, function()
			if Hud.onStation then
				Hud.onStation(item.key)
			end
		end)
	end
	if #all > shown then
		local more = iconButton(grid, { key = "more", icon = "➕", name = Content.HudMore.Button, color = Color3.fromRGB(70, 70, 90) }, shown + 1, function()
			local m = UI.modal(Content.HudMore.Title, { color = Color3.fromRGB(70, 70, 90) })
			for i, item in ipairs(all) do
				UI.button(m.content, item.icon .. "  " .. item.name, function()
					m.close()
					if Hud.onStation then
						Hud.onStation(item.key)
					end
				end, { LayoutOrder = i, BackgroundColor3 = item.color })
			end
			m.focus()
		end)
		-- the tutorial points at a hidden activity's button: point it at "More" instead
		for i = shown + 1, #all do
			Hud.targets[all[i].key] = more
		end
	end
end
-- 1.9.1: icons follow the brain level, so rebuild the buttons when the icon style changes
local iconStyle = nil
Hud.refreshIcons = function()
	local s = UI.popupStyle and UI.popupStyle() or ""
	if s ~= iconStyle then
		iconStyle = s
		local p = gridPath
		gridPath = "?"
		buildGrid(p ~= "none" and p or nil)
	end
end
UI.onTheme(function()
	local p = gridPath
	gridPath = "?"
	buildGrid(p ~= "none" and p or nil)
end)

---------------------------------------------------------------------
-- TOP-CENTER: title banner + tutorial card
---------------------------------------------------------------------
local banner = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(330, 54), Parent = UI.gui })
local bannerTitle = text(banner, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 32), Text = "BRAINVILLE", TextColor3 = Color3.fromRGB(255, 205, 50) })
outlined(bannerTitle, 2.5)
local bannerSub = text(banner, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 16), Text = "PICK • A • PATH" })
outlined(bannerSub, 1.5)
themedPart(function(T)
	banner.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	banner.BackgroundTransparency = 0.35
	UI.corner(banner, 16)
	bannerTitle.Font = T.title
	bannerSub.Font = T.font
end)

local tutorial = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(330, 82), Visible = false, Parent = UI.gui })
UI.corner(tutorial, 14)
UI.stroke(tutorial, Color3.fromRGB(10, 40, 120), 3, 0)
UI.gradient(tutorial, Color3.fromRGB(70, 140, 255), Color3.fromRGB(30, 80, 200), 90)
tutorial.BackgroundColor3 = Color3.new(1, 1, 1)
local tutStep = text(tutorial, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -40, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 220, 60), Text = "STEP 1 OF 5" })
outlined(tutStep, 1.5)
local tutTitle = text(tutorial, { Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
outlined(tutTitle, 2.5)
local tutDesc = text(tutorial, { Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Font = Enum.Font.GothamBold, Text = "" })
local tutClose = UI.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(36, 36), Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Parent = tutorial })

local TUTORIAL = {
	Lose = {
		{ event = "reading", title = "SKIP A TEXT BOX!", desc = "When a text pops up, smash SKIP fast. Reading = smarter (bad)." },
		{ event = "clickbait", title = "CLICK THE CLICKBAIT!", desc = "Open 📱 Phone → ClickNews and fall for the dumbest headline." },
		{ event = "steal", title = "PLAY A COPYCAT GAME!", desc = "Open 📱 Phone → Steal A and pick the dumbest game." },
		{ event = "comments", title = "POST A DUMB COMMENT!", desc = "Open 📱 Phone → Comments. Dumber = more cells lost." },
		{ event = "scroller", title = "DOOMSCROLL!", desc = "Open 📱 Phone → BrainTok and swipe through videos." },
	},
	Gain = {
		{ event = "library", title = "READ A BOOK!", desc = "Tap 📚 Library, read for 10 seconds, then answer." },
		{ event = "theater", title = "WATCH JACK B!", desc = "Open 📱 Phone → Jack B and learn a fun fact." },
		{ event = "job", title = "GET A JOB!", desc = "Open 📱 Phone → Jobs and pick one your IQ allows." },
		{ event = "work", title = "GO TO WORK!", desc = "Tap 🛠 Work (take the 🚌 bus or Hoppr) and finish a task." },
	},
}
-- (1.4) The old small card is retired: the cinematic Tutorial module replaces it.
local tutState = { path = nil, step = 1, hidden = true }

local function showTutorial()
	local list = tutState.path and TUTORIAL[tutState.path]
	if not list or tutState.hidden or tutState.step > #list then
		tutorial.Visible = false
		return
	end
	local s = list[tutState.step]
	tutorial.Visible = true
	tutStep.Text = "STEP " .. tutState.step .. " OF " .. #list
	tutTitle.Text = s.title
	tutDesc.Text = s.desc
end
tutClose.Activated:Connect(function()
	tutState.hidden = true
	showTutorial()
end)

Hud.targets = {}
Hud.targets.go = stripGo -- batch 2 #3: the tutorial arrow can point at GO
-- Where the tutorial arrow should point
function Hud.target(key: string)
	-- 1.9: everything but Quick Play lives in the phone, so the tutorial arrow points at the Phone button
	return Hud.targets[key] or Hud.targets.phone
end

function Hud.tutorialEvent(event: string)
	if Hud.onTutorialEvent then
		Hud.onTutorialEvent(event)
		return
	end
	local list = tutState.path and TUTORIAL[tutState.path]
	if not list or tutState.step > #list then
		return
	end
	if list[tutState.step].event == event then
		tutState.step += 1
		UI.sound("LevelUp", 0.6)
		if tutState.step > #list then
			UI.toast("🎉 Tutorial complete! You're on your own now.", UI.Colors.good)
		end
		if Hud.onSaveSettings then
			Hud.onSaveSettings({ ["tut" .. tutState.path] = tutState.step })
		end
		showTutorial()
	end
end

---------------------------------------------------------------------
-- TOP-RIGHT: settings / staff; RIGHT: big SHOP and MAP buttons
---------------------------------------------------------------------
local corner = UI.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(3 * MT + 16, MT + 2), BackgroundTransparency = 1, Parent = UI.gui }, {
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 12) }),
})
local function roundButton(parent, icon: string, color: Color3, order: number, onClick, iconKey: string?)
	local b = UI.new("TextButton", { Text = icon, TextScaled = true, BackgroundColor3 = color, Size = UDim2.fromOffset(MT, MT), LayoutOrder = order, AutoButtonColor = true, Parent = parent }, {
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	if iconKey and UI.iconImage(iconKey) then -- 1.9.3: 3D icon instead of the emoji
		b.Text = ""
		UI.icon(b, iconKey, icon, { Size = UDim2.fromScale(1, 1) }, true) -- (a round coloured button already)
	end
	-- batch 2 menu check: rounded squares with a raised lip like the mockups (they were circles)
	UI.corner(b, 16) -- (mockup: 50 px with a 3 px border and radius 16)
	UI.litFromAbove(b) -- (3D pass: lit from above like the mockup buttons)
	UI.stroke(b, Color3.new(0, 0, 0), 2, 0.3)
	local pad = b:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 5)
	end
	local st = b:FindFirstChildOfClass("UIStroke")
	UI.onLook(function(L, key)
		local chunky = key == "toy" or key == "cashgrab"
		if st then
			st.Color, st.Thickness, st.Transparency = L.stroke, chunky and 3 or 1.5, 0
		end
		local lip = b:FindFirstChild("Lip")
		if chunky and not lip then
			UI.addLip(b, L.stroke, 4)
		elseif lip then
			lip.BackgroundColor3 = L.stroke
			lip.Visible = chunky
		end
	end)
	b.Activated:Connect(onClick)
	return b
end
local settingsBtn = roundButton(corner, "⚙️", Color3.fromRGB(30, 30, 40), 2, function()
	if Hud.onMenu then
		Hud.onMenu()
	end
end, "settings")
local adminBtn = roundButton(corner, "🛠", Color3.fromRGB(170, 50, 90), 1, function()
	if Hud.onAdmin then
		Hud.onAdmin()
	end
end, "admin")
adminBtn.Visible = false
-- 1.5: a way out if you get stuck (furniture, odd corners, falling behind things)
local unstuckBtn = roundButton(corner, Content.Unstuck.Button, Color3.fromRGB(200, 120, 30), 0, function()
	if Hud.onUnstuck then
		Hud.onUnstuck()
	end
end, "unstuck")
unstuckBtn.Name = "Unstuck"

-- 1.8.5 (user: "SHOP and MAP are huge"): they are small round icons in the same top-right row now
corner.Size = UDim2.fromOffset(5 * MT + 40, MT + 2)
local function bigButton(label: string, _sub: string, c1: Color3, c2: Color3, order: number, onClick)
	local icon = string.match(label, "^(%S+)") or label
	local b = roundButton(corner, icon, Color3.new(1, 1, 1), -10 + order, onClick)
	local g = UI.gradient(b, c1, c2, 0)
	return b, g
end
local shopBtn, shopGrad = bigButton("🛒 SHOP", "", Color3.fromRGB(255, 80, 200), Color3.fromRGB(255, 200, 40), 1, function()
	if Hud.onStation then
		Hud.onStation("shop")
	end
end)
Hud.shopButton = shopBtn
local mapBtn = bigButton("🗺 MAP", Content.Bus.MapButtonSub, Color3.fromRGB(40, 200, 120), Color3.fromRGB(40, 140, 240), 2, function()
	if Hud.onStation then
		Hud.onStation("map")
	end
end)
Hud.mapButton = mapBtn
-- rainbow shimmer on the shop button (cash-grab energy)
task.spawn(function()
	local h = 0
	while true do
		task.wait(0.05)
		if shopBtn.Visible and not UI.settings.reduceFlashing and UI.tier == "cashgrab" and UI.effects() > 0 then
			h = (h + 0.01) % 1
			shopGrad.Color = ColorSequence.new(Color3.fromHSV(h, 0.8, 1), Color3.fromHSV((h + 0.25) % 1, 0.8, 1))
		else
			task.wait(1) -- idle: check rarely instead of 20 times a second
		end
	end
end)

---------------------------------------------------------------------
-- BOTTOM-CENTER: brain bar, meter and pass buttons
---------------------------------------------------------------------
local bottom = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(400, 72 + math.max(40, MT)), BackgroundTransparency = 1, Parent = UI.gui })
local meterLabel = text(bottom, { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 16), Text = "", Font = Enum.Font.GothamBold })
outlined(meterLabel, 1.5)
local meterBack = UI.new("Frame", { Position = UDim2.fromOffset(60, 18), Size = UDim2.new(1, -120, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, Parent = bottom })
UI.corner(meterBack, 4)
local meterFill = UI.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = meterBack })
UI.corner(meterFill, 4)
local meterGrad = UI.gradient(meterFill, Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 90), 0)
local halfLine = UI.new("Frame", { Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = meterBack })

-- UI review B #10 (Config.UIPassHud.StressUnderCard): the stress / embarrassment bar moves from the bottom middle
-- (it fought the thumbstick on phones) to a small dark box just under the player card. It is a child of the
-- card, so it follows the card (Settings position, big counter) and hides with it behind menus (hudVis).
local stressBox = nil
local function stressLayout()
	if not stressBox then
		return
	end
	local t = hudText()
	local barH = UPH.StressBarH or 8
	meterLabel.TextScaled = false
	meterLabel.TextSize = t
	meterLabel.TextXAlignment = Enum.TextXAlignment.Left
	meterLabel.TextTruncate = Enum.TextTruncate.AtEnd
	meterLabel.Position = UDim2.fromOffset(9, 4)
	meterLabel.Size = UDim2.new(1, -18, 0, t + 2)
	meterBack.Position = UDim2.fromOffset(9, t + 9)
	meterBack.Size = UDim2.new(1, -18, 0, barH)
	stressBox.Size = UDim2.new(1, 0, 0, t + 9 + barH + 7)
	-- under the chips row when it shows, else right under the card
	local chipsOn = infoRow.Visible and #infoRow:GetChildren() > 1
	stressBox.Position = UDim2.new(0, 0, 1, chipsOn and (4 + infoRow.Size.Y.Offset + 4) or 6)
end
if UPH.StressUnderCard then
	stressBox = UI.new("Frame", { Name = "StressBox", BackgroundColor3 = Color3.fromRGB(14, 16, 28), BackgroundTransparency = 0.35, Visible = false, Parent = top })
	UI.corner(stressBox, 10)
	meterLabel.Parent = stressBox
	meterBack.Parent = stressBox
	pcall(stressLayout)
	UI.onScale(function()
		pcall(stressLayout)
	end)
end

local bar = UI.new("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(20, 20, 30), BackgroundTransparency = 0.15, Parent = bottom })
bar.Visible = false -- 1.9 (UI judge): IQ already shows on the counter card; this bar duplicated it
UI.corner(bar, 10)
UI.stroke(bar, Color3.new(0, 0, 0), 2.5, 0)
local barFill = UI.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(0.5, -6, 1, -6), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar })
UI.corner(barFill, 8)
local barGrad = UI.gradient(barFill, Color3.fromRGB(80, 150, 255), Color3.fromRGB(40, 90, 230), 90)
local barLeft = text(bar, { Position = UDim2.fromOffset(12, 3), Size = UDim2.new(0.6, 0, 1, -6), TextXAlignment = Enum.TextXAlignment.Left, Text = "Human" })
outlined(barLeft, 2)
local barRight = text(bar, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 3), Size = UDim2.new(0.4, 0, 1, -6), TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
outlined(barRight, 2)

local PH = math.max(40, MT) -- pass button height
local passRow = UI.new("Frame", { Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, PH), BackgroundTransparency = 1, Parent = bottom }, {
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }),
})
local PASS_BUTTONS = {
	Lose = {
		{ key = "BuyBrain", label = "🎩 DUNCE CAP", c1 = Color3.fromRGB(255, 150, 40), c2 = Color3.fromRGB(240, 90, 20) },
		{ key = "GoldenSkip", label = "⏭ GOLD SKIP", c1 = Color3.fromRGB(90, 140, 255), c2 = Color3.fromRGB(40, 80, 220) },
		{ key = "ExtraLoudDeath", label = "📢 LOUD ENDING", c1 = Color3.fromRGB(255, 70, 90), c2 = Color3.fromRGB(200, 30, 60) },
	},
	Gain = {
		{ key = "ExtraHints", label = "💡 HINTS", c1 = Color3.fromRGB(90, 140, 255), c2 = Color3.fromRGB(40, 80, 220) },
		{ key = "VIPLibrary", label = "📚 VIP", c1 = Color3.fromRGB(255, 150, 40), c2 = Color3.fromRGB(240, 90, 20) },
	},
}
local passPath = "?"
-- vacation checks (honest money): only show a pass button when it can really be bought: it has a real
-- pass ID, you don't own it yet, and it isn't retired (Extra Hints only helped the removed Skill Gates)
local function sellable(k: string): boolean
	local pass = Config.GamePasses[k]
	local perks = UI.state and UI.state.perks or {}
	if not pass or (pass.id or 0) == 0 or perks[k] then
		return false
	end
	return not (k == "ExtraHints" and Config.Features.Gates == false)
end
local realPrice = {} -- [pass id] = price in Robux read from Roblox (the Config price is only a fallback)
local function buildPasses(path: string?)
	local key = path or "none"
	for _, p in ipairs(PASS_BUTTONS[path or ""] or {}) do
		key ..= sellable(p.key) and ("+" .. p.key) or ""
	end
	if key == passPath then
		return
	end
	passPath = key
	for _, c in ipairs(passRow:GetChildren()) do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	-- selene: allow(shadowing)
	local PH = math.max(40, UI.minTouch()) -- 1.8: measured now, not when the HUD was first built
	for i, p in ipairs(PASS_BUTTONS[path or ""] or {}) do
		local pass = Config.GamePasses[p.key]
		if not sellable(p.key) then
			continue
		end
		local b = UI.new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(122, PH), LayoutOrder = i, Parent = passRow })
		UI.corner(b, 10)
		UI.stroke(b, Color3.new(0, 0, 0), 2.5, 0)
		UI.gradient(b, p.c1, p.c2, 90)
		local t = text(b, { Position = UDim2.fromOffset(6, PH / 2 - 18), Size = UDim2.new(1, -12, 0, 22), Text = p.label })
		outlined(t, 2)
		local price = text(b, { Position = UDim2.fromOffset(6, PH / 2 + 3), Size = UDim2.new(1, -12, 0, 14), Text = "R$ " .. tostring(realPrice[pass.id] or pass.price or "?"), TextColor3 = Color3.fromRGB(150, 255, 150) })
		outlined(price, 1.5)
		if not realPrice[pass.id] then
			task.spawn(function() -- the real price from Roblox, so the button never shows a wrong number
				local ok, info = pcall(function()
					return game:GetService("MarketplaceService"):GetProductInfo(pass.id, Enum.InfoType.GamePass)
				end)
				if ok and info and typeof(info.PriceInRobux) == "number" then
					realPrice[pass.id] = info.PriceInRobux
					if price.Parent then
						price.Text = "R$ " .. tostring(info.PriceInRobux)
					end
				end
			end)
		end
		b.Activated:Connect(function()
			if Hud.onBuyPass then
				Hud.onBuyPass(p.key)
			end
		end)
	end
end

-- Lobby: two DOORS on the screen (no physical doors in the world)
local doorDim = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 6, 25), BackgroundTransparency = 0.35, Visible = false, ZIndex = 15, Parent = UI.gui })
local pickRow = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(560, 340), BackgroundTransparency = 1, ZIndex = 16, Parent = UI.gui })
local doorsTitle = text(pickRow, { Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, 0, 0, 40), Text = "🚪 PICK A DOOR 🚪", TextColor3 = Color3.fromRGB(255, 215, 60), ZIndex = 17 })
outlined(doorsTitle, 3)
local doorsSub = text(pickRow, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 20), Text = "Are you smart enough to get smarter, or dumb enough to get dumber?", Font = Enum.Font.GothamBold, ZIndex = 17 })
outlined(doorsSub, 1.5)
local doorsForced = false
local doorSceneOpen, doorSceneFailed = false, false -- batch 2 #9: the 3D door scene state
Hud.doorScene = nil -- set by ClientMain: the DoorChoice module (show / hide)
local doorLabels = {}

local DOORS = {
	{ path = "Lose", title = "LOSE A BRAIN CELL", sub = "≈2 hour chaos run", face = "🤪", c1 = Color3.fromRGB(255, 80, 200), c2 = Color3.fromRGB(170, 20, 120), frame = Color3.fromRGB(255, 220, 60) },
	{ path = "Gain", title = "GAIN A BRAIN CELL", sub = "the long road to genius", face = "🤓", c1 = Color3.fromRGB(90, 160, 255), c2 = Color3.fromRGB(30, 70, 200), frame = Color3.fromRGB(230, 230, 240) },
}
for i, info in ipairs(DOORS) do
	local slot = UI.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(i == 1 and 0.27 or 0.73, 0, 0, 62), Size = UDim2.fromOffset(220, 276), Selectable = true, ZIndex = 17, Parent = pickRow })
	-- sign above the door
	local plaque = text(slot, { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 30), Text = info.title, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(30, 25, 45), ZIndex = 18 })
	UI.corner(plaque, 10)
	outlined(plaque, 2)
	doorLabels[i] = plaque
	-- the frame + light behind the door
	local frameP = UI.new("Frame", { Position = UDim2.fromOffset(20, 36), Size = UDim2.fromOffset(180, 214), BackgroundColor3 = info.frame, ZIndex = 18, Parent = slot })
	UI.corner(frameP, 90)
	UI.stroke(frameP, Color3.new(0, 0, 0), 3, 0)
	local light = UI.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(160, 204), BackgroundColor3 = Color3.fromRGB(255, 250, 220), ZIndex = 19, Parent = frameP })
	UI.corner(light, 80)
	-- the door itself (swings open when you pick it)
	local door = UI.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(160, 204), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 20, Parent = frameP })
	UI.corner(door, 80)
	UI.gradient(door, info.c1, info.c2, 90)
	for _, pnl in ipairs({ { 22, 70 }, { 22, 132 } }) do
		local panel = UI.new("Frame", { Position = UDim2.fromOffset(pnl[1], pnl[2]), Size = UDim2.fromOffset(116, 50), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.8, ZIndex = 21, Parent = door })
		UI.corner(panel, 10)
	end
	local window = text(door, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(52, 52), Text = info.face, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 22 })
	UI.corner(window, 26)
	local knob = UI.new("Frame", { Position = UDim2.fromOffset(132, 110), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.fromRGB(255, 210, 60), ZIndex = 22, Parent = door })
	UI.corner(knob, 8)
	UI.stroke(knob, Color3.new(0, 0, 0), 1.5, 0)
	local sub = text(slot, { Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 20), Text = info.sub, TextColor3 = Color3.fromRGB(255, 250, 200), ZIndex = 18 })
	outlined(sub, 1.5)
	local glow = frameP:FindFirstChildOfClass("UIStroke")
	local scale = UI.new("UIScale", { Parent = slot })
	local function hover(on)
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = on and 1.06 or 1 }):Play()
		glow.Color = on and Color3.fromRGB(255, 255, 255) or Color3.new(0, 0, 0)
		glow.Thickness = on and 5 or 3
	end
	slot.MouseEnter:Connect(function()
		hover(true)
	end)
	slot.MouseLeave:Connect(function()
		hover(false)
	end)
	slot.SelectionGained:Connect(function()
		hover(true)
	end)
	slot.SelectionLost:Connect(function()
		hover(false)
	end)
	local busy = false
	slot.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		UI.sound("CartoonBoing")
		-- the door swings open into the light
		TweenService:Create(door, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(14, 204) }):Play()
		task.wait(0.55)
		doorsForced = false
		pickRow.Visible = false
		doorDim.Visible = false
		door.Size = UDim2.fromOffset(160, 204)
		busy = false
		local p = DOORS[i].path
		-- April-Fools-style swapped signs: the sign decides, not the door
		if doorLabels[i]:GetAttribute("Swapped") then
			p = (p == "Lose") and "Gain" or "Lose"
		end
		if Hud.onChoosePath then
			Hud.onChoosePath(p)
		end
	end)
end

-- Open the door screen again (e.g. to switch paths from Settings)
function Hud.openDoors()
	doorsForced = true
	if Hud.doorScene and not doorSceneFailed then
		return -- the next update opens the 3D door scene
	end
	pickRow.Visible = true
	doorDim.Visible = true
end

-- Admin fun: swap the door signs
function Hud.swapDoorSigns()
	local a, b = doorLabels[1], doorLabels[2]
	a.Text, b.Text = b.Text, a.Text
	a:SetAttribute("Swapped", not a:GetAttribute("Swapped"))
	b:SetAttribute("Swapped", not b:GetAttribute("Swapped"))
end

---------------------------------------------------------------------
-- Dr. Wrinkles (right side, above the jump button)
---------------------------------------------------------------------
local bubble = UI.new("Frame", { Name = "DrWrinkles", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -150), Size = UDim2.fromOffset(300, 74), Parent = UI.gui })
local bubbleScale = UI.new("UIScale", { Scale = 0, Parent = bubble })
local face = text(bubble, { Position = UDim2.fromOffset(-14, 6), Size = UDim2.fromOffset(62, 62), Text = "🧠", BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(255, 160, 200) })
UI.corner(face, 31)
UI.stroke(face, Color3.new(1, 1, 1), 3, 0)
local moodBadge = text(face, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 6, 1, 6), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), Text = "🎤" })
UI.corner(moodBadge, 12)
local nameLabel = text(bubble, { Position = UDim2.fromOffset(54, 4), Size = UDim2.new(1, -62, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Text = Narration.Name })
nameLabel.TextStrokeTransparency = 0.35 -- 1.8.5: the speaker name was faint on light cards
nameLabel.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
local speech = text(bubble, { Position = UDim2.fromOffset(54, 24), Size = UDim2.new(1, -62, 1, -28), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Font = Enum.Font.GothamMedium, Text = "" })
UI.new("UITextSizeConstraint", { MaxTextSize = 16, Parent = speech })
UI.skin(bubble) -- 1.9.6 brain looks
UI.onLook(function(L)
	speech.TextColor3 = L.text
	speech.Font = L.body
end)

local MOOD = {
	host = { emoji = "🎤", font = Enum.Font.FredokaOne, color = Color3.fromRGB(255, 205, 60), title = "Dr. Wrinkles • Game Show Host" },
	librarian = { emoji = "📚", font = Enum.Font.GothamMedium, color = Color3.fromRGB(190, 210, 255), title = "Dr. Wrinkles • Librarian" },
	brainrot = { emoji = "📱", font = Enum.Font.Cartoon, color = Color3.fromRGB(255, 90, 200), title = "dr wrinkles 💀" },
	caveman = { emoji = "🦴", font = Enum.Font.Fantasy, color = Color3.fromRGB(200, 150, 100), title = "WRINKL" },
}
local sayToken = 0
---------------------------------------------------------------------
-- 1.6: current objective (a small banner under the title, e.g. "🏫 Go to school!")
---------------------------------------------------------------------
local objectiveLabel = UI.new("TextLabel", {
	Name = "Objective",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 52), -- batch 2 rebuild: under the goal line (set on scale changes below)
	Size = UDim2.fromOffset(300, 22),
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	BackgroundTransparency = 0.5,
	TextColor3 = Color3.fromRGB(255, 225, 120),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	Text = "",
	Visible = false,
	Parent = UI.gui,
}, {
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }),
})
UI.new("UITextSizeConstraint", { MaxTextSize = 16, Parent = objectiveLabel }) -- 1.9.3: no giant banner on phones
UI.corner(objectiveLabel, 10)
UI.skin(objectiveLabel, "pill") -- 1.9.6 brain looks: a pill like the mockups (toy: white with dark text)
UI.onLook(function(L)
	objectiveLabel.TextColor3 = L.pop.text
	objectiveLabel.Font = L.font
end)
UI.autoScale(objectiveLabel)
UI.onScale(function()
	objectiveLabel.Position = UDim2.new(0.5, 0, 0, UI.mockY(55))
end)
function Hud.objective(msg: string?)
	objectiveLabel.Text = msg or ""
	hudVis(objectiveLabel, msg ~= nil and msg ~= "")
end

function Hud.say(msg: string, mood: string?)
	local look = MOOD[mood or "host"] or MOOD.host
	nameLabel.Text = look.title
	nameLabel.TextColor3 = UI.T.accent -- 1.9 kit: the name in the accent colour
	nameLabel.Font = UI.T.font
	moodBadge.Text = look.emoji
	speech.Font = UI.T.body -- 1.9 kit: one font (moods only change the badge and title)
	sayToken += 1
	local my = sayToken
	speech.Text = ""
	TweenService:Create(bubbleScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = UI.D }):Play()
	task.spawn(function()
		-- 1.9.3: reveal whole characters (MaxVisibleGraphemes); cutting the text by bytes split emoji
		-- into a broken "�" mid-typing
		speech.MaxVisibleGraphemes = 0
		speech.Text = msg
		local total = utf8.len(msg) or #msg
		for i = 1, total do
			if my ~= sayToken then
				return
			end
			speech.MaxVisibleGraphemes = i
			if i % 2 == 0 then
				task.wait(0.012)
			end
		end
		speech.MaxVisibleGraphemes = -1
		task.wait(Config.UI.BubbleSeconds) -- 1.9: auto-hides
		if my == sayToken then
			TweenService:Create(bubbleScale, TweenInfo.new(0.2), { Scale = 0 }):Play()
		end
	end)
end

---------------------------------------------------------------------
-- Small status line + debug overlay
---------------------------------------------------------------------
local status = text(UI.gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 200), Size = UDim2.fromOffset(240, 14), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(255, 220, 120), Text = "" })
outlined(status, 1)

local debugLabel = UI.new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 220),
	Size = UDim2.fromOffset(250, 92),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.35,
	Font = Enum.Font.Code,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextColor3 = Color3.fromRGB(120, 255, 120),
	Visible = false,
	Parent = UI.gui,
})
UI.corner(debugLabel, 8)
function Hud.toggleDebug()
	debugLabel.Visible = not debugLabel.Visible
end
task.spawn(function()
	local frames, last = 0, os.clock()
	RunService.RenderStepped:Connect(function()
		frames += 1
	end)
	while true do
		task.wait(1)
		if debugLabel.Visible then
			local st = UI.state
			local ping = 0
			pcall(function()
				ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			debugLabel.Text = string.format(
				" FPS: %d\n Ping: %d ms\n Tier: %s  Stage: %s\n Path: %s  Rank: %s\n Saving: %s",
				math.floor(frames / (os.clock() - last)), -- 1.9.3 audit: %d needs a whole number
				math.floor(ping),
				st and st.tier or "?",
				st and st.stage or "?",
				st and tostring(st.path) or "?",
				st and Config.RankNames[st.rank or 0] or "?",
				st and (st.canSave and "on" or "OFF") or "?"
			)
		end
		frames, last = 0, os.clock()
	end
end)

---------------------------------------------------------------------
-- Counter position (Settings) and drag
---------------------------------------------------------------------
local dragging = false
local counterTopLeft = true
function Hud.layoutCounter(s)
	if dragging then
		return
	end
	local where = s.counterPos or "topleft"
	topScale.Scale = (s.counterBig and 1.3 or 1) * UI.D
	if where == "topcenter" then
		top.AnchorPoint = Vector2.new(0.5, 0)
		top.Position = UDim2.new(0.5, 0, 0, 150)
	elseif where == "topright" then
		top.AnchorPoint = Vector2.new(1, 0)
		top.Position = UDim2.new(1, -190, 0, 64)
	elseif where == "bottomright" then
		top.AnchorPoint = Vector2.new(1, 1)
		top.Position = UDim2.new(1, -10, 1, -240)
	elseif where == "custom" and s.counterX and s.counterY then
		top.AnchorPoint = Vector2.new(0, 0)
		top.Position = UDim2.fromScale(s.counterX, s.counterY)
	else
		top.AnchorPoint = Vector2.new(0, 0)
		top.Position = UDim2.new(0, 17, 0, 15)
	end
	counterTopLeft = (where == "topleft" or where == nil)
	grid.Position = UDim2.new(0, 8, 0, counterTopLeft and (6 + stackH * UI.D) or 8) -- 1.9: room for the chip row
end

function Hud.dragCounter(onDone)
	if dragging then
		return
	end
	dragging = true
	UI.toast("✋ Drag the brain counter where you want it, then let go.")
	local conns = {}
	local startPos, startInput = nil, nil
	table.insert(conns, top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			startPos = top.AbsolutePosition
			startInput = input.Position
		end
	end))
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if startInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startInput
			top.AnchorPoint = Vector2.new(0, 0)
			top.Position = UDim2.fromOffset(startPos.X + delta.X, startPos.Y + delta.Y)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if startInput and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			startInput = nil
			for _, c in ipairs(conns) do
				c:Disconnect()
			end
			dragging = false
			local screen = UI.gui.AbsoluteSize
			local x = math.clamp(top.AbsolutePosition.X / math.max(1, screen.X), 0, 0.95)
			local y = math.clamp(top.AbsolutePosition.Y / math.max(1, screen.Y), 0, 0.95)
			top.Position = UDim2.fromScale(x, y)
			if onDone then
				onDone(x, y)
			end
		end
	end))
end

---------------------------------------------------------------------
-- Device scaling: every block follows the screen size
---------------------------------------------------------------------
for _, inst in ipairs({ grid, banner, tutorial, corner, bottom, pickRow, status, phoneSlot }) do -- 1.9.3: + phone button
	UI.autoScale(inst)
end
-- 1.8 (screenshot check): the thumb-size minimum depends on the real screen size, which isn't known
-- when the HUD is first built, so re-size the touch targets whenever the scale changes...
UI.onScale(function(d)
	local mt = UI.minTouch()
	-- small phones: GO grows a little too (it stays inside its 58 px row)
	stripGo.Size = UDim2.fromOffset(math.max(50, math.min(60, mt + 6)), math.max(40, math.min(48, mt - 4)))
	pcall(stripLayout) -- UI review B #3/#8: the 2-line card row (GO 56x44 on screen) when Config.UIPassHud is on
	-- batch 2 rebuild: the mockup spots (12 px from the top, 14 from the right; phone 104 px down)
	corner.Position = UDim2.new(1, -17 * d, 0, UI.mockY(15))
	phoneSlot.Position = UDim2.new(1, -17 * d, 0, UI.mockY(107))
	-- UI review B #8: the small corner buttons (🛠 staff, 🆘 unstuck) are never under 44 real px
	local cb = math.max(mt, realPx(UPH.CornerButtonMinReal or 0))
	corner.Size = UDim2.fromOffset(5 * cb + 40, cb + 2)
	for _, b in ipairs(corner:GetChildren()) do
		if b:IsA("TextButton") then
			b.Size = UDim2.fromOffset(cb, cb)
		end
	end
	-- UI review B #8: the Phone button ~56 real px tall (it was ~63), label >= 14 px
	if UPH.PhoneButtonReal then
		local h = realPx(UPH.PhoneButtonReal, 44)
		phoneSlot.Size = UDim2.fromOffset(math.floor(h * 62 / 68 + 0.5), h)
		local pb = phoneSlot:FindFirstChildWhichIsA("TextButton")
		local lbl = pb and pb:FindFirstChild("PhoneLabel")
		if lbl and lbl:IsA("TextLabel") and UPH.MinTextReal then
			local t = hudText()
			lbl.TextSize = t
			lbl.Position = UDim2.new(0, 2, 1, -(t + 5))
			lbl.Size = UDim2.new(1, -4, 0, t + 2)
		end
	end
	-- UI review B #8: every HUD text >= 14 px on screen (the card's IQ / coin chips, the chips row, the objective
	-- pill and the lobby subtitle were 11-13 px)
	if UPH.MinTextReal then
		local t = hudText()
		for _, c in ipairs({ iqChip, coinChip }) do
			c.TextSize = t
			c.Size = UDim2.fromOffset(10, t + 3)
		end
		local cl = chipRow:FindFirstChildOfClass("UIListLayout")
		if cl then
			cl.Padding = UDim.new(0, math.max(2, 40 - 2 * (t + 3)))
		end
		chipRow.Size = UDim2.fromOffset(84, math.max(40, 2 * (t + 3) + 2))
		chipRow.Position = UDim2.new(1, -14, 0, math.max(6, 13 - math.max(0, (2 * (t + 3) + 2) - 40) / 2))
		infoRow.Size = UDim2.new(1, 60, 0, t + 8)
		local cons = objectiveLabel:FindFirstChildOfClass("UITextSizeConstraint")
		if cons then
			cons.MinTextSize, cons.MaxTextSize = math.min(t, 100), math.max(16, t)
		end
		objectiveLabel.TextScaled = false
		objectiveLabel.TextSize = t
		objectiveLabel.TextTruncate = Enum.TextTruncate.AtEnd
		objectiveLabel.Size = UDim2.fromOffset(330, t + 10)
		bannerSub.Size = UDim2.new(1, 0, 0, t + 2)
		banner.Size = UDim2.fromOffset(330, 36 + t + 4)
	end
	local cell = math.max(60, mt)
	local gl = grid:FindFirstChildOfClass("UIGridLayout")
	if gl then
		gl.CellSize = UDim2.fromOffset(cell, cell)
	end
	grid.Size = UDim2.new(0, cell + 10, 1, -250) -- 1.8.1 UI review: ONE tidy column
	local ph = math.max(40, mt)
	bottom.Size = UDim2.fromOffset(400, passRow.Visible and (72 + ph) or 68)
	passRow.Size = UDim2.new(1, 0, 0, ph)
	for _, b in ipairs(passRow:GetChildren()) do
		if b:IsA("TextButton") then
			b.Size = UDim2.fromOffset(122, ph)
		end
	end
end)
-- ...and keep the bottom bar fully on screen (a UIScale grows it past the bottom edge on big screens)
-- 1.9.3: gadgets live in the Roblox hotbar now (bottom centre): lift the bar above it when you have any
local function hotbarLift(): number
	local Players = game:GetService("Players")
	local bp = Players.LocalPlayer:FindFirstChildOfClass("Backpack")
	if bp and bp:FindFirstChildOfClass("Tool") then
		return Config.UI.HotbarLift
	end
	local ch = Players.LocalPlayer.Character
	return (ch and ch:FindFirstChildOfClass("Tool")) and Config.UI.HotbarLift or 0
end
local function fitBottom()
	local lift = hotbarLift()
	-- measure the overflow with the bar at its normal spot, then add the hotbar lift once
	bottom.Position = UDim2.new(0.5, 0, 1, -6)
	task.defer(function()
		local limit = UI.gui.AbsoluteSize.Y - 6
		local lowest = bottom.AbsolutePosition.Y + bottom.AbsoluteSize.Y
		for _, d in ipairs(bottom:GetDescendants()) do
			if d:IsA("GuiObject") and d.Visible then
				lowest = math.max(lowest, d.AbsolutePosition.Y + d.AbsoluteSize.Y)
			end
		end
		local y = -6 - math.max(0, lowest - limit)
		if lift > 0 and meterBack:IsDescendantOf(bottom) then -- (UI review B #10: not when the bar sits under the card)
			-- with gadgets: put the stress bar itself `lift` px above the bottom edge (over the hotbar)
			local meterBottom = meterBack.AbsolutePosition.Y + meterBack.AbsoluteSize.Y
			local want = UI.gui.AbsoluteSize.Y - lift
			y = -6 - math.max(0, meterBottom - want)
		end
		bottom.Position = UDim2.new(0.5, 0, 1, y)
	end)
end
UI.onScale(fitBottom)
task.spawn(function()
	local last = -1
	while true do
		task.wait(1)
		local lift = hotbarLift()
		if lift ~= last then
			last = lift
			fitBottom()
		end
	end
end)
UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBottom)
UI.onScale(function(d)
	topScale.Scale = ((UI.settings and UI.settings.counterBig) and 1.3 or 1) * d
	grid.Position = UDim2.new(0, 8, 0, counterTopLeft and (6 + stackH * d) or 8)
	tutorial.Position = UDim2.new(0.5, 0, 0, 2 + 60 * d)
	bubble.Position = UDim2.new(1, -10, 1, -(150 * d))
	status.Position = UDim2.new(1, -10, 0, 6 + 200 * d)
	if bubbleScale.Scale > 0 then
		bubbleScale.Scale = d
	end
end)

-- UI pass #2: the player card and the stress bar are always wanted; they only hide behind menus
hudVis(top, hudWanted(top))
hudVis(bottom, hudWanted(bottom))
-- 1.9.3: hide Dr. Wrinkles while a pop-up or the phone is open (the right third got crowded on phones)
RunService.Heartbeat:Connect(function()
	local want = not UI.isModalOpen()
	if bubble.Visible ~= want then
		bubble.Visible = want
	end
end)

---------------------------------------------------------------------
-- Update from server state
---------------------------------------------------------------------
local BANNERS = {
	none = { "BRAINVILLE", "PICK • YOUR • PATH" },
	Lose = { "LOSE A BRAIN CELL", "SKIP • CLICK • SCROLL" },
	Gain = { "GAIN A BRAIN CELL", "READ • LEARN • THINK" },
}

local function progress(st): (number, string)
	if st.path == "Gain" then
		local nextIq
		for _, g in ipairs(Config.Gates) do
			if g.name == st.gate then
				nextIq = g.iq
			end
		end
		if nextIq then
			local target = Brain.cellsForIQ(nextIq)
			local from = st.comeback and 1 or Config.GainStartCells
			local p = math.clamp((st.cells - from) / math.max(1, target - from), 0, 1)
			return p, st.atGate and "🚧 GATE!" or ("IQ " .. nextIq .. " gate")
		end
		-- 1.9.3: no Skill Gates any more: show IQ progress towards genius level instead
		local iq = tonumber(st.iq) or 0
		return math.clamp((iq - 70) / (200 - 70), 0, 1), "🧠 IQ " .. math.floor(iq)
	elseif st.path == "Lose" then
		local p = 1 - math.clamp(math.log10(math.max(1, st.cells)) / math.log10(Config.LoseStartCells), 0, 1)
		return p, math.floor(p * 100) .. "% gone"
	end
	return 0, ""
end

---------------------------------------------------------------------
-- 1.6: animal power button (bottom right, above the jump button)
---------------------------------------------------------------------
local currentPower = nil
local powerBtn = UI.new("TextButton", {
	Name = "AnimalPower",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -128), -- 1.9.3 harsh review #8: ABOVE the jump button (beside it, it sat on the sprint button)
	Size = UDim2.fromOffset(120, 52),
	BackgroundColor3 = Color3.fromRGB(255, 170, 40),
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	Text = "",
	Visible = false,
	Parent = UI.gui,
}, {
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
})
UI.corner(powerBtn, 16)
UI.stroke(powerBtn, Color3.new(0, 0, 0), 2, 0.3)
UI.autoScale(powerBtn)
powerBtn.Activated:Connect(function()
	if Hud.onPower then
		Hud.onPower()
	end
end)
function Hud.hasPower(): boolean
	return currentPower ~= nil
end
local function updatePower(st)
	local power = st and not st.dead and Config.Animals.Powers[st.stage] or nil
	currentPower = power
	hudVis(powerBtn, power ~= nil)
	if power then
		powerBtn.Text = Content.Animals.Powers[power] or power
	end
end

-- 1.9.3 core loop (user: "gameplay is boring"; 3 judges: "rewards are just numbers"): every brain-cell or
-- coin change is FELT: a big "+1.2B 🧠" floats up from the counter, the counter bounces, coins fly in.
local lastCells, lastCoins = nil, nil
local counterScale = UI.new("UIScale", { Parent = top })
local function bounceCounter()
	if UI.reducedMotion() then
		return
	end
	counterScale.Scale = 1.12
	TweenService:Create(counterScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
local function rewardFeedback(st)
	local cells, coins = tonumber(st.cells), tonumber(st.coins)
	if lastCells and cells and cells ~= lastCells and not st.dead then
		-- batch 2: the second floating "+1.2B 🧠" under the counter is gone (Hud.delta already shows the change)
		bounceCounter()
	end
	if lastCoins and coins and coins > lastCoins then
		bounceCounter() -- batch 2: the 💰 bags that flew around your avatar are gone
	end
	lastCells, lastCoins = cells, coins
end

function Hud.update(st)
	pcall(rewardFeedback, st)
	updatePower(st)
	UI.setTier(st.tier)
	UI.refreshLook() -- 1.9.6 brain looks
	if st.settings then
		Hud.layoutCounter(st.settings)
		if tutState.path ~= st.path then
			tutState.path = st.path
			tutState.step = st.path and (st.settings["tut" .. st.path] or 1) or 1
			showTutorial()
		end
	end
	local path = (not st.dead) and st.path or nil
	buildGrid(path)
	buildPasses(st.tier == "cashgrab" and path or nil)
	-- 1.8.1 UI review: passes live in the 🛒 Shop only (Config.UI.HudPassButtons), not on the HUD
	passRow.Visible = Config.UI.HudPassButtons == true and st.tier == "cashgrab" and path ~= nil
	bottom.Size = UDim2.fromOffset(400, passRow.Visible and 112 or 68)

	cellsLabel.Text = st.cellsText
	iqChip.Text = (string.gsub(tostring(st.iqText or ""), "IQ:%s*", "IQ ")) -- (the mockup: "IQ 75")
	coinChip.Visible = st.path ~= nil and (st.coins or 0) > 0 -- 1.9.3 (judges): no coin chip until you have coins -- 1.9.1: the Lose path earns coins now (Golden Brains, new forms)
	-- the mockup: just the number with thousands commas ("1,062") in the green chip
	local n = tostring(math.floor(st.coins or 0))
	local withCommas = n:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	coinChip.Text = withCommas
	local b = BANNERS[path or "none"]
	bannerTitle.Text = b[1]
	bannerSub.Text = b[2]
	hudVis(banner, path == nil) -- 1.8.1 UI review: the big title only in the lobby ("pick a path")

	-- brain bar
	local p, right = progress(st)
	TweenService:Create(barFill, TweenInfo.new(0.4), { Size = UDim2.new(math.max(0.03, p), -6, 1, -6) }):Play()
	barLeft.Text = (st.stage ~= "human" and (st.stageEmoji .. " " .. st.stageName .. "  •  ") or "") .. st.iqText
	barRight.Text = right
	barGrad.Color = st.path == "Lose" and ColorSequence.new(Color3.fromRGB(255, 90, 180), Color3.fromRGB(200, 40, 140)) or ColorSequence.new(Color3.fromRGB(80, 150, 255), Color3.fromRGB(40, 90, 230))
	bar.Visible = false -- 1.9: hidden for good (IQ is on the counter card)

	-- meter
	if st.path == "Lose" and not st.dead then
		meterBack.Visible = not st.meterBroken
		halfLine.Visible = true
		meterGrad.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 90))
		local CH = Content.UIPassHud or {}
		meterLabel.Text = st.meterBroken and (CH.NoShame or "🗿 too dumb to be embarrassed") or (st.hiding and (CH.Hiding or "🌳 HIDING BEHIND A BUSH") or (CH.Embarrass or "😳 embarrassment (stay under ½)"))
		meterFill.Size = UDim2.fromScale(math.clamp(st.embarrass / 100, 0, 1), 1)
	elseif st.path == "Gain" then
		meterBack.Visible = true
		halfLine.Visible = false
		meterGrad.Color = ColorSequence.new(Color3.fromRGB(120, 220, 140), Color3.fromRGB(255, 140, 40))
		-- 1.9 (UI judge): no more "Overflow ×999 (…)" joke text here, just the stress bar
		local CH = Content.UIPassHud or {}
		meterLabel.Text = st.frozen and (CH.TooStressed or "😵 TOO STRESSED: take a break!") or (CH.Stress or "😰 stress")
		meterFill.Size = UDim2.fromScale(math.clamp(st.stress / 100, 0, 1), 1)
	else
		meterBack.Visible = false
		meterLabel.Text = ""
	end
	if stressBox then
		stressBox.Visible = meterLabel.Text ~= ""
	end

	-- 1.9: status and career moved to the chip row under the counter (updateChips)
	status.Text = ""

	adminBtn.Visible = (st.rank or 0) >= 1
	-- batch 2 #9: the 3D door scene (DoorChoice) when it can be built; the 2D picker is the fallback
	local wantDoors = (path == nil and not st.dead) or doorsForced
	if wantDoors and Hud.doorScene and not doorSceneFailed then
		pickRow.Visible = false
		doorDim.Visible = false
		if not doorSceneOpen then
			doorSceneOpen = true
			local ok, shown = pcall(Hud.doorScene.show, function(p)
				doorSceneOpen = false
				doorsForced = false
				if Hud.onChoosePath then
					Hud.onChoosePath(p)
				end
			end)
			if not ok or not shown then
				doorSceneFailed = true
				doorSceneOpen = false
			end
		end
	else
		if not wantDoors and doorSceneOpen and Hud.doorScene then
			doorSceneOpen = false
			pcall(Hud.doorScene.hide)
		end
		pickRow.Visible = wantDoors
	end
	doorDim.Visible = pickRow.Visible
	hudVis(grid, path ~= nil and not calm() and gridHasItems) -- 1.9.3 calm start
	corner.Visible = not st.dead
	-- 1.9: Shop, Map and Settings are phone apps now; ⚙️ only stays in the lobby (no phone apps yet)
	shopBtn.Visible = false
	mapBtn.Visible = false
	settingsBtn.Visible = path == nil
	updateChips(st)
	updateStrip(st)
	top.Size = UDim2.fromOffset(230, cardHeight()) -- (mockup: 236 x 138 with its border) -- 1.9.6: one card (the next step sits inside it)
	pcall(Hud.refreshIcons) -- 1.9.1 brain-level icons
	if UPH.CardGoalTwoLines or stressBox then
		-- UI review B #3/#10: the left column under the card = the (taller) card + chips + the stress box
		pcall(stressLayout)
		local h = cardHeight() + (infoRow.Visible and (infoRow.Size.Y.Offset + 8) or 4)
		if stressBox and stressBox.Visible then
			h += stressBox.Size.Y.Offset + 6
		end
		stackH = math.max(stackH, h + 4)
	end
	grid.Position = UDim2.new(0, 8, 0, counterTopLeft and (6 + stackH * UI.D) or 8)
end

function Hud.delta(amount: number, up: boolean, iq: number?, pct: number?)
	-- 1.9.1 fun fixes 2: the pop also says what it means: "+1.2B  (+0.6 IQ)" or "−3.1M  (−2.2%)"
	local extra = ""
	if iq and math.abs(iq) >= 0.05 then
		extra = string.format("  (%s%.1f IQ)", iq >= 0 and "+" or "−", math.abs(iq))
	elseif pct and pct >= 0.05 then
		extra = string.format("  (−%.1f%%)", pct)
	end
	-- short like the counter ("+856.8M", not 11 digits), and to the RIGHT of the counter so it never covers the path strip
	local short = Brain.formatNumber(amount)
	if amount >= 1000 then
		local v, i = amount, 0
		while v >= 1000 and i < #Config.NumberSuffixes do
			v /= 1000
			i += 1
		end
		short = string.format("%.1f", v) .. Config.NumberSuffixes[i]
	end
	local t = text(top, {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(1, 10, 0, 14),
		Size = UDim2.fromOffset(240, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = up and UI.Colors.good or UI.Colors.bad,
		Text = (up and "+" or "−") .. short .. extra,
	})
	outlined(t, 2)
	TweenService:Create(t, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Position = t.Position + UDim2.fromOffset(0, up and -18 or 18), TextTransparency = 1 }):Play()
	task.delay(1.3, function()
		t:Destroy()
	end)
	if not UI.settings.reduceFlashing then
		local base = (UI.settings.counterBig and 1.3 or 1) * UI.D
		topScale.Scale = base * (up and 1.06 or 0.95)
		TweenService:Create(topScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = base }):Play()
	end
	local _ = brainIcon
	-- batch 2 (user: remove the floating numbers/emojis): no more giant number in the middle of the screen;
	-- the small +/- next to the counter (above) is the one that stays
end

function Hud.bigCounter(amount: number, up: boolean, title: string?)
	local big = text(UI.gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(520, 120),
		TextColor3 = up and UI.Colors.good or UI.Colors.bad,
		Text = (title and (title .. "\n") or "") .. (up and "+" or "−") .. Brain.shortNumber(amount) .. " 🧠",
		ZIndex = 40,
	})
	outlined(big, 4)
	local sc = UI.new("UIScale", { Scale = UI.reducedMotion() and UI.D or 0.3 * UI.D, Parent = big })
	if not UI.reducedMotion() then
		TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = UI.D }):Play()
	end
	task.delay(1.6, function()
		TweenService:Create(big, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.7)
		big:Destroy()
	end)
end


-- 1.9.3 calm start (see calm() above): the Quick Play column waits too, then everything fades in
task.spawn(function()
	task.wait((Config.UI.CalmStartSeconds or 0) + 0.1)
	local st = UI.state or {}
	hudVis(grid, st.path ~= nil and gridHasItems)
	pcall(updateStrip, st)
end)


---------------------------------------------------------------------
-- batch 2 #5 (overlaps): on touch screens, keep the Phone button and the animal power button ABOVE
-- Roblox's jump button and the Dr. Wrinkles bubble to its LEFT, on every phone size. Each element
-- keeps its normal spot (its "base") and is only nudged while it would overlap.
---------------------------------------------------------------------
do
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local base, lastSet = {}, {}
	local function rect(g: GuiObject)
		local sg = g:FindFirstAncestorWhichIsA("ScreenGui")
		local origin = sg and sg.AbsolutePosition or Vector2.zero
		return g.AbsolutePosition + origin, g.AbsoluteSize
	end
	local function hits(p1, s1, p2, s2, pad)
		return p1.X < p2.X + s2.X + pad and p2.X < p1.X + s1.X + pad and p1.Y < p2.Y + s2.Y + pad and p2.Y < p1.Y + s1.Y + pad
	end
	-- order matters: the power button keeps its spot first, then the phone, then the bubble
	local ITEMS = { { powerBtn, { "up", "left" } }, { phoneSlot, { "up", "left" } }, { bubble, { "left", "up" } } }
	local shift = {} -- [el] = Vector2 pixels currently applied on top of its base
	local function anyHit(p, sz, blockers)
		for _, b in ipairs(blockers) do
			if hits(p, sz, b[1], b[2], 6) then
				return b
			end
		end
		return nil
	end
	local function pass()
		local blockers = {}
		local tg = playerGui:FindFirstChild("TouchGui")
		local jump = tg and tg.Enabled and tg:FindFirstChild("JumpButton", true)
		if jump and jump:IsA("GuiObject") and jump.Visible and jump.AbsoluteSize.X > 0 then
			local p, sz = rect(jump)
			table.insert(blockers, { p, sz })
		end
		local cp, cs = rect(corner)
		table.insert(blockers, { cp, cs })
		local minY = cp.Y + cs.Y + 4
		for _, item in ipairs(ITEMS) do
			local el, dirs = item[1], item[2]
			if lastSet[el] == nil or el.Position ~= lastSet[el] then
				base[el] = el.Position -- first time, or someone else moved it (scale change): the new normal spot
				shift[el] = Vector2.zero
			end
			if el.Visible and el.AbsoluteSize.X > 2 then
				-- where it sits at its normal spot (AbsolutePosition still shows the spot from the last pass)
				local now, sz = rect(el)
				local p0 = now - (shift[el] or Vector2.zero)
				local best = p0
				if anyHit(p0, sz, blockers) then
					for _, dir in ipairs(dirs) do
						local p = p0
						for _ = 1, 4 do
							local b = anyHit(p, sz, blockers)
							if not b then
								break
							end
							p = dir == "up" and Vector2.new(p.X, b[1].Y - 10 - sz.Y) or Vector2.new(b[1].X - 10 - sz.X, p.Y)
						end
						if p.Y >= minY and p.X >= 0 and not anyHit(p, sz, blockers) then
							best = p
							break
						end
					end
				end
				shift[el] = best - p0
				table.insert(blockers, { best, sz })
			else
				shift[el] = Vector2.zero
			end
			local d = shift[el]
			el.Position = base[el] + UDim2.fromOffset(math.floor(d.X + 0.5), math.floor(d.Y + 0.5))
			lastSet[el] = el.Position
		end
	end
	task.spawn(function()
		while true do
			pcall(pass)
			task.wait(0.25)
		end
	end)
end

return Hud
