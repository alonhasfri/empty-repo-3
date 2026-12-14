-- PhoneOS (1.7): the phone changes with your brain, not just its colors.
--   toy  (Lose path, or Gain IQ under 95): big chunky icons, 2 per row, loud.
--   cozy (Gain IQ 95-120): a clean 3x3 phone. Brain Bank (basic) unlocks.
--   real (Gain IQ 120+): a real-feeling phone OS: status bar, swipe between home
--        pages, a dock, labelled 4-column grid, Hoppr rides, Brain Bank and Shifts.
-- Animals don't get a phone at all (see AnimalUI).
-- Settings -> "Simple phone" gives everyone the same plain phone.
-- Text: Content.Life. Numbers: Config.PhoneTiers / Config.Life.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local PhoneOS = {}
PhoneOS.badges = {} -- [appKey] = true: that app has news (red dot on its tile)
-- 1.8.7 phone pass: true on a sideways phone screen (wide and short), where the in-game phone is wide too
-- 1.9: the phone is always tall now (main menu on the right), so it is never "wide"
function PhoneOS.wide(): boolean
	return false
end
PhoneOS.stations = nil -- the Stations module (set by ClientMain)
PhoneOS.classicPhone = nil -- the old phone function (set by ClientMain)
PhoneOS.animalUI = nil -- function() for animals (set by ClientMain)
PhoneOS.beforeOpen = nil -- function(appKey, go) for the Lose-path "brain lag" (set by LoseFX)
PhoneOS.label = nil -- function(text) -> text, scrambles app labels on the Lose path (set by LoseFX)

local TL = Content.Life
local C = UI.Colors
local WHITE = Color3.new(1, 1, 1)
local SOFT = Color3.fromRGB(200, 205, 215)

local EXTRA = {
	hoppr = { key = "hoppr", c1 = Color3.fromRGB(40, 40, 50), c2 = Color3.fromRGB(255, 200, 40) },
	bank = { key = "bank", c1 = Color3.fromRGB(40, 160, 120), c2 = Color3.fromRGB(20, 90, 70) },
	shifts = { key = "shifts", c1 = Color3.fromRGB(255, 120, 60), c2 = Color3.fromRGB(200, 60, 40) },
}
for key, a in pairs(EXTRA) do
	a.icon = TL.Apps[key].icon
	a.name = TL.Apps[key].name
end
-- 1.9 phone = main menu: everything that used to be a HUD button is an app now
local P19 = Content.Phone19
local MORE = {
	items = { c1 = Color3.fromRGB(70, 200, 190), c2 = Color3.fromRGB(20, 120, 130) },
	badges = { c1 = Color3.fromRGB(240, 190, 60), c2 = Color3.fromRGB(190, 120, 20) },
	help = { c1 = Color3.fromRGB(60, 64, 80), c2 = Color3.fromRGB(30, 32, 40) },
	gate = { c1 = Color3.fromRGB(250, 200, 60), c2 = Color3.fromRGB(220, 130, 30) },
	coffee = { c1 = Color3.fromRGB(150, 100, 60), c2 = Color3.fromRGB(90, 55, 30) },
	nap = { c1 = Color3.fromRGB(110, 110, 210), c2 = Color3.fromRGB(60, 60, 150) },
	pigeons = { c1 = Color3.fromRGB(160, 160, 170), c2 = Color3.fromRGB(100, 100, 115) },
	events = { c1 = Color3.fromRGB(255, 120, 160), c2 = Color3.fromRGB(200, 60, 110) },
	genius = { c1 = Color3.fromRGB(255, 215, 80), c2 = Color3.fromRGB(200, 140, 30) },
	home = { c1 = Color3.fromRGB(120, 200, 120), c2 = Color3.fromRGB(50, 140, 70) }, -- 1.9.1
	town = { c1 = Color3.fromRGB(100, 160, 240), c2 = Color3.fromRGB(40, 90, 180) }, -- 1.9.1 town board
	jokejobs = { c1 = Color3.fromRGB(255, 150, 200), c2 = Color3.fromRGB(200, 70, 140) }, -- 1.9.1 Lose joke jobs
	camera = { c1 = Color3.fromRGB(90, 90, 100), c2 = Color3.fromRGB(40, 40, 50) }, -- 1.9.1 photo mode
}
for key, a in pairs(MORE) do
	a.key = key
	a.icon = P19.Apps[key].icon
	a.name = P19.Apps[key].name
	EXTRA[key] = a
end
-- 1.9.3: daily quests
EXTRA.quests = { key = "quests", icon = Content.Quests.App.icon, name = Content.Quests.App.name, c1 = Color3.fromRGB(255, 190, 70), c2 = Color3.fromRGB(230, 110, 40) }
-- batch 4: the Brain Road (every milestone on your path)
EXTRA.spin = { key = "spin", icon = Content.Cosmetics.App.icon, name = Content.Cosmetics.App.name, c1 = Color3.fromRGB(240, 120, 220), c2 = Color3.fromRGB(150, 60, 170) } -- batch 4
EXTRA.road = { key = "road", icon = Content.BrainRoad.App.icon, name = Content.BrainRoad.App.name, c1 = Color3.fromRGB(120, 220, 160), c2 = Color3.fromRGB(40, 150, 110) }
PhoneOS.EXTRA = EXTRA

local function isAnimal(st): boolean
	return st.stage ~= nil and st.stage ~= "human" and st.stage ~= "barelyhuman"
end

-- Which phone this brain gets
function PhoneOS.tier(st): string
	st = st or UI.state or {}
	if UI.settings and UI.settings.classicHud then
		return "classic"
	end
	if st.path ~= "Gain" then
		return "toy"
	end
	local iq = st.iq or 0
	if iq >= Config.PhoneTiers.RealIQ then
		return "real"
	elseif iq >= Config.PhoneTiers.CozyIQ then
		return "cozy"
	end
	return "toy"
end

local function appsFor(st, tier: string)
	local base = (PhoneOS.stations and PhoneOS.stations.PHONE_APPS or {})[st.path or ""] or {}
	local list = {}
	for _, a in ipairs(base) do
		table.insert(list, a)
	end
	local function addBefore(app)
		-- extra apps go before Settings
		local n = #list
		if n > 0 and list[n].key == "settings" then
			table.insert(list, n, app)
		else
			table.insert(list, app)
		end
	end
	if tier == "real" then
		addBefore(EXTRA.hoppr)
		addBefore(EXTRA.bank)
		if st.path == "Gain" then
			addBefore(EXTRA.shifts)
		end
	elseif tier == "cozy" then
		addBefore(EXTRA.bank)
	end
	if #list == 0 then
		return list -- no path yet: no apps
	end
	-- 1.9: the old HUD activity buttons live in the phone now
	if st.path == "Gain" then
		if Config.Features.Gates ~= false then -- 1.9.3: Skill Gates removed
			addBefore(EXTRA.gate)
		end
		addBefore(EXTRA.coffee)
		addBefore(EXTRA.nap)
		addBefore(EXTRA.pigeons)
		if st.geniusOpen then
			addBefore(EXTRA.genius) -- 1.9 Genius Crossroads (server sets geniusOpen)
		end
	end
	if st.path == "Lose" then
		addBefore(EXTRA.jokejobs) -- 1.9.1 joke jobs
	end
	if st.eventInvite or st.eventsDone or st.inEvent then
		addBefore(EXTRA.events) -- 1.9 big life events
	end
	addBefore(EXTRA.quests) -- 1.9.3 daily quests
	addBefore(EXTRA.home) -- 1.9.1 your own home (every path, animals too)
	addBefore(EXTRA.town) -- 1.9.1 town board
	addBefore(EXTRA.camera) -- 1.9.1 photo mode with stickers
	addBefore(EXTRA.badges)
	addBefore(EXTRA.help)
	table.insert(list, 1, EXTRA.items)
	-- the old Gadgets app is the Items app now
	for i = #list, 1, -1 do
		if list[i].key == "gadgets" then
			table.remove(list, i)
		end
	end
	-- batch 2 #10: Vs Mode only once one of its roles is open to you (it was a dead end for most players)
	if not st.vsOpen then
		for i = #list, 1, -1 do
			if list[i].key == "together" then
				table.remove(list, i)
			end
		end
	end
	-- 1.9.3: only the daily apps (Config.UI.PhoneApps); everything else is a place or a rail button
	local keep = Config.UI.PhoneApps and Config.UI.PhoneApps[st.path or ""]
	if keep then
		for i = #list, 1, -1 do
			if not table.find(keep, list[i].key) then
				table.remove(list, i)
			end
		end
	end
	return list
end

local function phoneOpts(color: Color3)
	return { phone = true, color = color, onHome = function()
		PhoneOS.open()
	end }
end

local function openApp(app)
	local function go()
		UI.sound("CartoonBoing", 0.2)
		if app.key == "settings" then
			PhoneOS.stations.settings()
		elseif app.key == "hoppr" then
			PhoneOS.hoppr()
		elseif app.key == "bank" then
			PhoneOS.bank()
		elseif app.key == "shifts" or app.key == "work" then -- 1.9.4 (user): ONE Work app: your job, your shift and work tasks
			PhoneOS.shifts()
		elseif app.key == "items" then
			PhoneOS.items()
		elseif app.key == "quests" then
			PhoneOS.quests()
		elseif app.key == "road" then
			PhoneOS.road()
		elseif app.key == "spin" then
			PhoneOS.spin()
		elseif app.key == "more" then
			PhoneOS.more()
		elseif app.key == "help" then
			PhoneOS.help()
		elseif app.key == "badges" then
			PhoneOS.stations.badges()
		elseif (app.key == "events" or app.key == "genius" or app.key == "home" or app.key == "town" or app.key == "jokejobs" or app.key == "camera") and PhoneOS.stations[app.key] then
			PhoneOS.stations[app.key]()
		elseif PhoneOS.stations.route then
			PhoneOS.stations.route(app.key)
		end
	end
	if PhoneOS.beforeOpen then
		PhoneOS.beforeOpen(app.key, go)
	else
		go()
	end
end

PhoneOS.openApp = openApp -- 1.9.4: the bug sweep opens every app the normal way

local function appLabel(text: string): string
	if PhoneOS.label then
		return PhoneOS.label(text)
	end
	return text
end

-- One app icon (icons never scramble, so the phone always still works)
local function appIcon(parent, app, order: number, size: number, labelH: number)
	local cell = UI.new("TextButton", { Text = "", BackgroundTransparency = 1, LayoutOrder = order, Selectable = true, Parent = parent }, {
		-- 1.8.1 fix: icon and name stacked in ONE column, so the name always sits right under its own icon
		-- (before, the name was pinned to the cell bottom and lined up with the next row's icon)
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- the icon follows the cell width (up to `size`), so narrow phones never get overlapping icons
	local icon = UI.new("Frame", { Size = UDim2.fromScale(0.78, 1), LayoutOrder = 1, BackgroundColor3 = WHITE, Parent = cell }, { -- square: the aspect constraint makes height = width
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Width }),
		UI.new("UISizeConstraint", { MaxSize = Vector2.new(size, size) }),
	})
	UI.corner(icon, math.floor(size * 0.27))
	-- batch 2 (user picked "A: light tiles"): colourful icons sit on a light tile; emoji-only apps keep their colours
	if UI.iconImage(app.iconKey or app.key) then
		UI.gradient(icon, Config.UI.IconTile, Config.UI.IconTile2, 90)
	else
		UI.gradient(icon, app.c1, app.c2, 45)
	end
	-- batch 2 (user: the phone in the mockup style too): chunky looks give every app tile the mockup button
	-- treatment: a 3 px dark border and a 4 px raised edge (a bit more room under the tile for that edge)
	local key = UI.popupStyle()
	if key == "toy" or key == "cashgrab" then
		local L = UI.look()
		UI.stroke(icon, L.stroke, 3, 0)
		UI.addLip(icon, L.lip or L.stroke, 4)
		local lay = cell:FindFirstChildOfClass("UIListLayout")
		if lay then
			lay.Padding = UDim.new(0, 8)
		end
	end
	local pad = math.floor(size * 0.17)
	local art, tint, rot = UI.iconImage(app.iconKey or app.key) -- 1.9.1 real icon art (by brain level) where we have it, the emoji otherwise
	if art then
		local p2 = math.floor(size * (tint and 0.2 or 0.04)) -- batch 2 (user: icons looked tiny): less padding
		local img = UI.new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = art, ImageColor3 = tint or Color3.new(1, 1, 1), Rotation = rot or 0, ScaleType = Enum.ScaleType.Fit, Parent = icon }, {
			UI.new("UIPadding", { PaddingTop = UDim.new(0, p2), PaddingBottom = UDim.new(0, p2), PaddingLeft = UDim.new(0, p2), PaddingRight = UDim.new(0, p2) }),
		})
		UI.emojiUntilLoaded(img, app.icon)
		UI.watchIcon(img, function() -- 1.9.3: the picture failed to load: show the emoji instead of an empty square
			img:Destroy()
			UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = app.icon, TextScaled = true, Parent = icon }, {
				UI.new("UIPadding", { PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad), PaddingLeft = UDim.new(0, pad), PaddingRight = UDim.new(0, pad) }),
			})
		end)
	else
		UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = app.icon, TextScaled = true, Parent = icon }, {
			UI.new("UIPadding", { PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad), PaddingLeft = UDim.new(0, pad), PaddingRight = UDim.new(0, pad) }),
		})
	end
	if labelH > 0 then
		UI.new("TextLabel", { BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, labelH), Text = appLabel(app.name), Font = UI.look().font, TextScaled = true, TextColor3 = WHITE, Parent = cell }, {
			UI.new("UITextSizeConstraint", { MaxTextSize = 13 }), -- (one size for every app name, like the mockup labels)
		})
	end
	-- 1.9.4 (user: "the notification doesn't show which app has it"): a red dot on the app that has news
	if PhoneOS.badges[app.key] then
		local dot = UI.new("Frame", { Name = "AppDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.92, 0.08), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.fromRGB(255, 60, 70), ZIndex = icon.ZIndex + 3, Parent = icon })
		UI.corner(dot, 8)
		UI.stroke(dot, Color3.new(1, 1, 1), 2, 0)
	end
	cell.Activated:Connect(function()
		openApp(app)
	end)
	return cell
end

---------------------------------------------------------------------
-- Home screens
---------------------------------------------------------------------
-- 1.9: a slim clock + brain strip (the phone frame draws the status bar above it)
local function wallpaper(parent, st, tier: string, order: number)
	local h = 64
	local wall = UI.new("Frame", { BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, h), LayoutOrder = order, Parent = parent })
	UI.corner(wall, 18)
	if tier == "toy" then
		UI.gradient(wall, Color3.fromRGB(255, 60, 200), Color3.fromRGB(255, 220, 40), 20)
	elseif tier == "cozy" then
		UI.gradient(wall, Color3.fromRGB(240, 170, 110), Color3.fromRGB(150, 110, 200), 60)
	else
		UI.gradient(wall, Color3.fromRGB(30, 50, 90), Color3.fromRGB(70, 110, 160), 90)
	end
	UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 4), Text = os.date("%H:%M"), Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE, Parent = wall })
	local sub = "🧠 " .. tostring(st.cellsText or "") .. ((st.iq and st.path == "Gain") and ("  •  IQ " .. math.floor(st.iq)) or "")
	UI.new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -22), Text = sub, Font = Enum.Font.GothamMedium, TextScaled = true, TextColor3 = Color3.fromRGB(255, 245, 255), Parent = wall })
end

-- 1.9 phone = main menu (docs/reference/phone_target.jpg): ONE home for every brain tier:
-- 3 labelled icons per row, and a dock at the bottom with Items, Maps and Settings.
-- 1.9.3 (user: "too many buttons, important ones first so you don't have to scroll"): the home screen is
-- ONE screen: the most useful apps for your path (Config.UI.PhoneFirst) + Settings + a More tile.
-- Everything else sits on the More page. On a phone screen the wallpaper strip is dropped (the phone's
-- status bar already shows the time) so three rows fit without scrolling.
local function splitApps(st, tier: string)
	local apps = appsFor(st, tier)
	local byKey = {}
	for _, a in ipairs(apps) do
		byKey[a.key] = a
	end
	local first, used = {}, {}
	for _, key in ipairs(Config.UI.PhoneFirst[st.path or ""] or {}) do
		-- with a job, Work matters and Jobs can wait; without one it's the other way round
		local skip = key == "jobs" and st.job -- 1.9.3: Work stays (it tells you where the Job Board is)
		if byKey[key] and not skip and #first < Config.UI.PhoneHomeSlots then
			local a = byKey[key]
			if key == "map" then
				a = table.clone(a)
				a.icon, a.name, a.iconKey = P19.BusApp.icon, P19.BusApp.name, "bus"
			end
			table.insert(first, a)
			used[key] = true
		end
	end
	if byKey.settings then
		table.insert(first, byKey.settings)
		used.settings = true
	end
	local rest = {}
	for _, a in ipairs(apps) do
		if not used[a.key] then
			table.insert(rest, a)
		end
	end
	return first, rest, #apps
end

local function appGrid(parent, list, order: number)
	local cols = Config.UI.PhoneColumns
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(1 / cols - 0.06, 0, 0, 78), CellPadding = UDim2.new(0.06, 0, 0, 14), SortOrder = Enum.SortOrder.LayoutOrder }), -- 1.9.6 (user): more space between apps
	})
	for i, app in ipairs(list) do
		appIcon(grid, app, i, 54, 16)
	end
	return grid
end

local function home(m, st, tier: string)
	local first, rest, total = splitApps(st, tier)
	if not UI.isPhone() then
		wallpaper(m.content, st, tier, 1)
	end
	if total == 0 then
		UI.label(m.content, "Pick a path first to unlock your apps.", { TextColor3 = WHITE, LayoutOrder = 3 })
		return
	end
	PhoneOS.badges.more = nil
	for _, a in ipairs(rest) do
		if PhoneOS.badges[a.key] then
			PhoneOS.badges.more = true -- an app with news is on the More page
		end
	end
	if #rest > 0 then
		table.insert(first, { key = "more", icon = P19.MoreApp.icon, name = P19.MoreApp.name, c1 = Color3.fromRGB(90, 95, 110), c2 = Color3.fromRGB(50, 54, 66) })
	end
	appGrid(m.content, first, 2)
end

function PhoneOS.more()
	local st = UI.state or {}
	local tier = PhoneOS.tier(st)
	local _, rest = splitApps(st, tier)
	local color = tier == "real" and Color3.fromRGB(40, 44, 56) or (tier == "cozy" and Color3.fromRGB(180, 120, 90) or Color3.fromRGB(255, 60, 180))
	local m = UI.modal("", phoneOpts(color))
	UI.label(m.content, P19.MoreTitle, { TextColor3 = WHITE, LayoutOrder = 1 })
	appGrid(m.content, rest, 2)
	m.focus()
end

function PhoneOS.open()
	local st = UI.state or {}
	if isAnimal(st) and PhoneOS.animalUI and not workspace:GetAttribute("Inv_translator") then -- 1.9.1: the Universal Translator lets animals use the real phone
		PhoneOS.animalUI()
		return
	end
	local tier = PhoneOS.tier(st)
	if tier == "classic" and PhoneOS.classicPhone then
		PhoneOS.classicPhone()
		return
	end
	if PhoneOS.stations and PhoneOS.stations.onEvent then
		pcall(PhoneOS.stations.onEvent, "phone")
	end
	local color = tier == "real" and Color3.fromRGB(40, 44, 56) or (tier == "cozy" and Color3.fromRGB(180, 120, 90) or Color3.fromRGB(255, 60, 180))
	local m = UI.modal("", { phone = true, color = color })
	home(m, st, tier)
	m.focus()
end

---------------------------------------------------------------------
-- 1.9 Items: every gadget and secret invention in one place
---------------------------------------------------------------------
local function itemRow(parent, order: number, icon: string, name: string, desc: string, dim: boolean, iconKey: string?)
	-- morning test fix: the description used TextScaled in a 28 px box, so long ones shrank to
	-- unreadable; now it wraps at a fixed readable size and the card grows to fit
	local card = UI.new("Frame", { BackgroundColor3 = UI.T.panel, BackgroundTransparency = dim and 0.5 or 0, Size = UDim2.new(1, 0, 0, 64), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent }, {
		UI.new("UIPadding", { PaddingBottom = UDim.new(0, 8) }),
	})
	UI.corner(card, 12)
	UI.icon(card, iconKey, icon, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(48, 48) }) -- 1.9.3: 3D icon when we have one
	UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 6), Size = UDim2.new(1, -70, 0, 22), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = UI.T.font, TextColor3 = UI.T.text, Text = name, Parent = card })
	UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(62, 30), Size = UDim2.new(1, -70, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = UI.textSize(14), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = UI.T.body, TextColor3 = UI.T.muted, Text = desc, Parent = card })
	return card
end

local function plainLabel(parent, text: string, order: number)
	return UI.label(parent, text, { TextColor3 = WHITE, LayoutOrder = order })
end

-- 1.9.3: Daily Quests (QuestService): 3 small goals, progress bars, coins; a red dot on the Phone button
-- when something is new or finished
local questDot = nil
local function setDot(on: boolean)
	PhoneOS.badges.quests = on or nil -- 1.9.4: the same dot shows on the app tile itself
	local slot = UI.gui and UI.gui:FindFirstChild("PhoneSlot")
	if not slot then
		return
	end
	if not questDot or not questDot.Parent then
		questDot = UI.new("Frame", { Name = "QuestDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.88, 0.12), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.fromRGB(255, 60, 70), ZIndex = 20, Parent = slot })
		UI.corner(questDot, 8)
		UI.stroke(questDot, Color3.new(1, 1, 1), 2, 0)
	end
	questDot.Visible = on
end
Remote.on("quests", function(d)
	setDot(d.seen ~= true)
end)

function PhoneOS.quests()
	local r = Remote.call("quests_get")
	if not r.ok then
		return
	end
	setDot(false)
	local TQ = Content.Quests
	local m = UI.modal("", phoneOpts(Color3.fromRGB(255, 160, 60)))
	UI.label(m.content, TQ.Title, { TextColor3 = WHITE, Font = UI.T.title, TextSize = UI.textSize(20), LayoutOrder = 1 })
	UI.label(m.content, string.format(TQ.Sub, r.coins or 0, r.allBonus or 0), { TextColor3 = SOFT, LayoutOrder = 2 })
	for i, q in ipairs(r.list or {}) do
		local card = UI.new("Frame", { BackgroundColor3 = UI.T.panel, Size = UDim2.new(1, 0, 0, 62), LayoutOrder = 2 + i, Parent = m.content })
		UI.corner(card, 12)
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Font = UI.T.font, TextColor3 = q.done and UI.Colors.good or WHITE, Text = (q.done and "✅ " or "") .. q.text, Parent = card })
		local back = UI.new("Frame", { BackgroundColor3 = UI.T.panel2, Position = UDim2.new(0, 10, 0, 36), Size = UDim2.new(1, -80, 0, 14), Parent = card })
		UI.corner(back, 7)
		local fill = UI.new("Frame", { BackgroundColor3 = q.done and UI.Colors.good or Color3.fromRGB(255, 170, 60), Size = UDim2.fromScale(math.clamp(q.count / math.max(1, q.goal), 0, 1), 1), Parent = back })
		UI.corner(fill, 7)
		UI.new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 32), Size = UDim2.fromOffset(60, 22), TextScaled = true, Font = UI.T.font, TextColor3 = SOFT, Text = q.count .. "/" .. q.goal, Parent = card })
	end
	if r.bonus then
		UI.label(m.content, TQ.BonusGot, { TextColor3 = UI.Colors.gold, LayoutOrder = 10 })
	end
	m.focus()
end

-- batch 3 (user: "I don't like the inventory"): a backpack. Your coins and phone sit as pills on the
-- top flap; items are cards on wooden shelves (2 per row on a phone, 3 on a big screen). Tap a card:
-- it opens big on top with what it does and a clear USE button. Not-yet-invented items are locked "?"
-- cards with a hint. The Lose path gets a silly pocket with the same look.
function PhoneOS.items()
	local st = UI.state or {}
	local TI = Content.Items3
	local m = UI.modal(P19.ItemsTitle, phoneOpts(Color3.fromRGB(120, 80, 50)))
	-- the top flap: coins + phone pills
	local flap = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(150, 100, 60), Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 1, Parent = m.content }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	UI.corner(flap, 14)
	UI.stroke(flap, Color3.fromRGB(90, 60, 35), 3, 0)
	local function pill(text: string)
		local p = UI.new("TextLabel", { BackgroundColor3 = Color3.fromRGB(255, 244, 220), Size = UDim2.new(0, 0, 0, 32), AutomaticSize = Enum.AutomaticSize.X, Text = "  " .. text .. "  ", TextSize = UI.textSize(15), Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(70, 45, 25), Parent = flap })
		UI.corner(p, 16)
		return p
	end
	pill(string.format(P19.ItemsCoins, math.floor(st.coins or 0)))
	if st.phoneModel then
		pill(string.format(P19.ItemsPhone, tostring(st.phoneModel)))
	end
	-- the "open" item, big, above the shelves
	local detail = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(255, 248, 232), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = m.content }, {
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	UI.corner(detail, 14)
	UI.stroke(detail, Color3.fromRGB(230, 180, 90), 3, 0)
	local function openDetail(item)
		detail:ClearAllChildren()
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = detail })
		UI.corner(detail, 14)
		UI.stroke(detail, Color3.fromRGB(230, 180, 90), 3, 0)
		detail.Visible = true
		UI.icon(detail, (not item.locked) and item.key or nil, item.locked and "❔" or item.icon, { Size = UDim2.fromOffset(64, 64) })
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -72, 0, 26), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(60, 40, 20), Text = item.name, Parent = detail })
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(72, 28), Size = UDim2.new(1, -72, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = UI.textSize(14), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(90, 70, 50), Text = item.locked and (TI.LockedHint .. "\n" .. (item.desc or "")) or (item.desc or ""), Parent = detail })
		UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 70), Parent = detail }) -- room for the text
		if item.use then
			local cd = (item.cooldown or 0) > 0
			UI.button(detail, cd and string.format(TI.Wait, item.cooldown) or TI.Use, function()
				item.use()
			end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(120, 46), BackgroundColor3 = cd and Color3.fromRGB(150, 150, 150) or UI.Colors.good })
		end
		if m.content:IsA("ScrollingFrame") then
			m.content.CanvasPosition = Vector2.zero
		end
	end
	-- the shelves
	local shelf = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(110, 72, 42), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = m.content }, {
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
		UI.new("UIGridLayout", { CellSize = UDim2.new(UI.isPhone() and 0.48 or 0.315, 0, 0, 120), CellPadding = UDim2.fromOffset(6, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.corner(shelf, 12)
	local n = 0
	local firstItem = nil
	-- test hook for Studio: opens the first card (simulated taps don't reach buttons there)
	local hook = Instance.new("BindableEvent")
	hook.Name = "ItemsTestHook"
	hook.Event:Connect(function()
		if firstItem then
			openDetail(firstItem)
		end
	end)
	hook.Parent = m.content
	local function card(item)
		n += 1
		firstItem = firstItem or item
		local c = UI.new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = item.locked and Color3.fromRGB(80, 60, 45) or Color3.fromRGB(255, 244, 220), LayoutOrder = n, Parent = shelf })
		UI.corner(c, 12)
		UI.stroke(c, item.locked and Color3.fromRGB(60, 40, 30) or Color3.fromRGB(230, 180, 90), 2, 0)
		UI.addLip(c, c.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.35), 4) -- the batch 2 3D block edge
		-- the wooden plank under each card (the shelf board)
		UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(70, 45, 25), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.new(1.06, 0, 0, 8), Parent = c })
		UI.icon(c, (not item.locked) and item.key or nil, item.locked and "❔" or item.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(56, 56) })
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 4, 0, 72), Size = UDim2.new(1, -8, 0, 20), TextScaled = true, ZIndex = 5, Font = Enum.Font.GothamBold, TextColor3 = item.locked and Color3.fromRGB(200, 180, 160) or Color3.fromRGB(60, 40, 20), Text = item.locked and TI.Locked or item.name, Parent = c })
		local tag = item.locked and TI.TagLocked or ((item.cooldown or 0) > 0 and string.format(TI.Wait, item.cooldown) or (item.use and TI.TagReady or TI.TagOwned))
		local t = UI.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 95), Size = UDim2.new(0, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = item.locked and Color3.fromRGB(60, 45, 35) or Color3.fromRGB(80, 190, 110), Text = "  " .. tag .. "  ", TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), Parent = c })
		UI.corner(t, 9)
		c.Activated:Connect(function()
			UI.sound("Click", 0.3)
			openDetail(item)
		end)
	end
	if st.path ~= "Gain" then
		for _, it in ipairs(TI.LosePocket) do
			card({ icon = it[1], name = it[2], desc = it[3] })
		end
		m.focus()
		return
	end
	for perk, on in pairs(st.perks or {}) do
		if on then
			card({ icon = "⭐", name = tostring(perk), desc = TI.Perk })
		end
	end
	local r = Remote.call("inventions_list")
	if r and r.ok then
		local list = table.clone(r.inventions or {})
		table.sort(list, function(a, b)
			return (a.owned and 1 or 0) > (b.owned and 1 or 0)
		end)
		for _, inv in ipairs(list) do
			local item = { key = inv.key, icon = inv.icon, name = inv.name, desc = inv.desc, cooldown = inv.cooldown, locked = not inv.owned }
			if inv.owned then
				item.use = function()
					if inv.key == "remote" then
						PhoneOS.stations.gadgets() -- the TV remote needs a place
						return
					end
					local res = Remote.call("invention_use", { key = inv.key })
					if res and res.msg then
						UI.toast(res.msg, res.ok and UI.Colors.good or UI.Colors.bad)
					end
					m.close()
				end
			end
			card(item)
		end
	end
	if n == 0 then
		plainLabel(m.content, P19.ItemsEmpty, 4)
	end
	m.focus()
end

---------------------------------------------------------------------
-- batch 4 (user: "easier to see progression and what you need to do next"): the Brain Road.
-- Every milestone on your path as a road: done ✅, the next one big with a progress bar, a GO button,
-- and the ones after it 🔒 with what they unlock. Gain = IQ milestones, Lose = the forms down to the rock.
---------------------------------------------------------------------
function PhoneOS.road()
	local st = UI.state or {}
	local TR = Content.BrainRoad
	local Brain = require(ReplicatedStorage.Shared.Brain)
	local m = UI.modal(TR.Title, phoneOpts(Color3.fromRGB(40, 150, 110)))
	if st.path ~= "Gain" and st.path ~= "Lose" then
		plainLabel(m.content, TR.NoPath, 1)
		m.focus()
		return
	end
	local gain = st.path == "Gain"
	local TE = Content.Endgame
	plainLabel(m.content, (gain and TR.GainIntro or TR.LoseIntro) .. (((st.prestige or 0) > 0) and ("   " .. string.format(TE.Prestige, st.prestige)) or ""), 1)
	plainLabel(m.content, string.format(TE.RoadEnd, Config.Endgame.Coins), 900)
	if gain and st.smartestTitle then -- the end of the smart road: switch sides and keep your stuff
		UI.button(m.content, TE.Switch, function()
			m.close()
			local r = Remote.call("prestige_switch")
			if r and not r.ok and r.msg then
				UI.toast(tostring(r.msg))
			end
		end, { LayoutOrder = 901, BackgroundColor3 = Color3.fromRGB(150, 80, 220) })
	end
	-- build the list: { icon, name, gives, done, share }
	local list = {}
	if gain then
		local iq = st.iq or 0
		local prev = 50
		for _, ms in ipairs(TR.Gain) do
			local share = math.clamp((iq - prev) / math.max(1, ms.iq - prev), 0, 1)
			table.insert(list, { icon = ms.icon, name = ms.name .. "  (IQ " .. ms.iq .. ")", gives = ms.gives, done = iq >= ms.iq and (not ms.job or st.career ~= nil), share = ms.job and iq >= ms.iq and 0.5 or share })
			prev = ms.iq
		end
	else
		local cells = math.max(1, st.cells or 1)
		local prevMax = Config.LoseStartCells or 86e9
		for _, ms in ipairs(TR.Lose) do
			local s
			for _, x in ipairs(Brain.Stages) do
				if x.key == ms.stage then
					s = x
				end
			end
			if s then
				local target = math.max(1, s.max)
				local share = math.clamp((math.log(prevMax) - math.log(cells)) / math.max(0.001, math.log(prevMax) - math.log(target)), 0, 1)
				table.insert(list, { icon = s.emoji, name = s.name, gives = ms.gives, done = cells <= s.max, share = share })
				prevMax = math.max(target, 1)
			end
		end
	end
	local nextShown = false
	for i, it in ipairs(list) do
		local isNext = not it.done and not nextShown
		if isNext then
			nextShown = true
		end
		local card = UI.new("Frame", { BackgroundColor3 = isNext and Color3.fromRGB(255, 248, 225) or (it.done and Color3.fromRGB(225, 245, 230) or Color3.fromRGB(232, 234, 240)), Size = UDim2.new(1, 0, 0, isNext and 116 or 70), LayoutOrder = 10 + i, Parent = m.content })
		UI.corner(card, 12)
		UI.stroke(card, isNext and Color3.fromRGB(240, 180, 40) or Color3.fromRGB(0, 0, 0), isNext and 3 or 1, isNext and 0 or 0.8)
		local dark = isNext or it.done
		local txt = dark and Color3.fromRGB(40, 40, 50) or Color3.fromRGB(105, 110, 125)
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(44, 44), TextScaled = true, Text = it.done and TR.Done or it.icon, Parent = card })
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 6), Size = UDim2.new(1, -66, 0, 20), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, TextColor3 = txt, Text = (isNext and TR.Now .. "  " or (it.done and "" or TR.Later .. " ")) .. it.name, Parent = card })
		UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 28), Size = UDim2.new(1, -66, 0, 38), TextWrapped = true, TextScaled = true, TextSize = UI.textSize(12), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextColor3 = txt, Text = it.gives, Parent = card }, { UI.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }) })
		if isNext then
			-- UI pass (Dec 13) #11: a slimmer GO, and the bar and "% there" stop well before it (they crowded it)
			local goSize = (Config.UIPass and Config.UIPass.RoadGoSize) or Vector2.new(96, 44)
			local barW = -(goSize.X + 28)
			local bar = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(220, 215, 200), Position = UDim2.new(0, 10, 0, 74), Size = UDim2.new(1, barW, 0, 12), Parent = card })
			UI.corner(bar, 6)
			local fill = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(60, 190, 110), Size = UDim2.fromScale(math.clamp(it.share, 0.03, 1), 1), Parent = bar })
			UI.corner(fill, 6)
			UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 90), Size = UDim2.new(1, barW, 0, 18), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(60, 120, 80), Text = string.format(TR.Percent, math.floor(it.share * 100)), Parent = card })
			UI.button(card, TR.Go, function()
				m.close()
				local target = "scroller"
				if gain then
					local c = st.career
					target = (st.iq or 0) < 75 and "library" or (c and "work" or "jobs")
				end
				if st.stage and st.stage ~= "human" and st.stage ~= "barelyhuman" then
					return -- animals: the 🐾 menu is the way (the strip's GO handles it)
				end
				PhoneOS.stations.open(target)
			end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(goSize.X, math.max(44, goSize.Y)), BackgroundColor3 = UI.Colors.good })
		end
	end
	m.focus()
end

---------------------------------------------------------------------
-- batch 4: 🎡 Daily Spin (free, cosmetics only, odds shown) + the wardrobe
---------------------------------------------------------------------
function PhoneOS.spin()
	local TC = Content.Cosmetics
	local CC = Config.Cosmetics
	local r = Remote.call("spin_state")
	if not r or not r.ok then
		return
	end
	local m = UI.modal(TC.Title, phoneOpts(Color3.fromRGB(200, 90, 200)))
	PhoneOS.spinModal = m
	local UPP = Config.UIPassPhone
	local fitWheel = UPP ~= nil and UPP.SpinFitWheel == true
	-- UI review A #4: the wheel comes first and fits the space left, the Spin button is pinned above the Home bar
	-- (it was cut off by the Home bar, under the wheel); the "one free spin" line moves under the wheel
	plainLabel(m.content, TC.Free, fitWheel and 2 or 1)
	-- the wheel: 12 slices around a circle, a pointer on top
	local holder = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 190), LayoutOrder = fitWheel and 1 or 2, Parent = m.content })
	local wheel = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(160, 160), BackgroundColor3 = Color3.fromRGB(255, 245, 230), Parent = holder })
	UI.corner(wheel, 80)
	UI.stroke(wheel, Color3.fromRGB(120, 60, 140), 4, 0)
	local tierColor = { common = Color3.fromRGB(210, 214, 222), rare = Color3.fromRGB(110, 170, 255), legendary = Color3.fromRGB(255, 205, 60) }
	local wheelItems = {} -- (the ending trophies are never on the wheel)
	for _, it in ipairs(CC.Items) do
		if tierColor[it.tier] then
			table.insert(wheelItems, it)
		end
	end
	local n = #wheelItems
	local dots = {}
	for i, it in ipairs(wheelItems) do
		local a = (i - 1) / n * math.pi * 2
		local dot = UI.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(a) * 60, 0.5, -math.cos(a) * 60), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = tierColor[it.tier], TextScaled = true, Text = (TC.Names[it.key] or { "?" })[1], Rotation = math.deg(a), Parent = wheel })
		UI.corner(dot, 15)
		table.insert(dots, { dot = dot, a = a })
	end
	UI.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(28, 24), BackgroundTransparency = 1, TextScaled = true, Text = "🔻", Parent = holder })
	-- UI review A #4: size the wheel to the phone's free height (the 160 px wheel was cut off on short phones)
	local function sizeWheel(px: number)
		holder.Size = UDim2.new(1, 0, 0, px)
		local d = px - 30 -- (room for the pointer on top)
		wheel.Size = UDim2.fromOffset(d, d)
		local wc = wheel:FindFirstChildOfClass("UICorner")
		if wc then
			wc.CornerRadius = UDim.new(0, d / 2)
		end
		local dotSize = math.max(20, math.floor(d * 30 / 160))
		local rad = d * 60 / 160
		for _, x in ipairs(dots) do
			x.dot.Size = UDim2.fromOffset(dotSize, dotSize)
			x.dot.Position = UDim2.new(0.5, math.sin(x.a) * rad, 0.5, -math.cos(x.a) * rad)
			local dc = x.dot:FindFirstChildOfClass("UICorner")
			if dc then
				dc.CornerRadius = UDim.new(0, dotSize / 2)
			end
		end
	end
	if fitWheel then
		local function fit()
			if not m.alive() then
				return
			end
			-- the content's height in phone (unscaled) pixels: divide by the phone's own scale as it is NOW
			local sc = m.frame and m.frame:FindFirstChildOfClass("UIScale")
			local k = math.max(0.1, sc and sc.Scale or UI.D)
			local free = m.content.AbsoluteSize.Y / k - 16 -- (the list's top/bottom padding)
			-- (minus the other lines in the list, so the odds always stay on screen: honest money)
			for _, c in ipairs(m.content:GetChildren()) do
				if c:IsA("GuiObject") and c ~= holder and c.Visible then
					free -= c.AbsoluteSize.Y / k + 8
				end
			end
			sizeWheel(math.clamp(math.floor(free), UPP.SpinWheelMin or 110, UPP.SpinWheelMax or 190))
		end
		task.defer(fit)
		local c1 = m.content:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		local sc = m.frame and m.frame:FindFirstChildOfClass("UIScale")
		local c2 = sc and sc:GetPropertyChangedSignal("Scale"):Connect(fit)
		holder.Destroying:Connect(function()
			c1:Disconnect()
			if c2 then
				c2:Disconnect()
			end
		end)
	end
	plainLabel(m.content, string.format(TC.Odds, CC.Odds.common, CC.Odds.rare, CC.Odds.legendary), 3)
	plainLabel(m.content, string.format(TC.Dupe, CC.DuplicateCoins.common, CC.DuplicateCoins.rare, CC.DuplicateCoins.legendary), 4)
	local result = plainLabel(m.content, "", 5)
	local spinBtn
	local function nextText(secs)
		return string.format(TC.NextIn, math.floor(secs / 3600), math.floor(secs % 3600 / 60))
	end
	local footer = fitWheel and UI.phoneFooter(m) or nil
	spinBtn = UI.button(footer or m.content, r.canSpin and TC.Spin or nextText(r.nextIn or 0), function()
		if not r.canSpin then
			UI.toast(TC.ComeBack)
			return
		end
		r.canSpin = false
		local res = Remote.call("spin_go")
		if not res or not res.ok then
			UI.toast(tostring(res and res.msg or TC.ComeBack))
			return
		end
		-- spin: several turns, then stop with the prize under the pointer
		local idx = 1
		for i, it in ipairs(wheelItems) do
			if it.key == res.key then
				idx = i
			end
		end
		local final = 360 * 5 - (idx - 1) / n * 360
		UI.sound("CartoonBoing", 0.4)
		game:GetService("TweenService"):Create(wheel, TweenInfo.new(UI.reducedMotion() and 0.2 or 3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = final }):Play()
		task.delay(UI.reducedMotion() and 0.3 or 3.1, function()
			if not m.alive() then
				return
			end
			local nm = TC.Names[res.key] or { "?", res.key }
			if res.duplicate then
				result.Text = string.format(TC.WonDupe, nm[1], nm[2], res.coins or 0)
			else
				result.Text = (TC.TierNames[res.tier] or "") .. "  " .. string.format(TC.Won, nm[1], nm[2])
			end
			UI.sound(res.tier == "legendary" and "Fanfare" or "LevelUp", 0.6)
			if footer then
				UI.toast(result.Text) -- (UI review A #4: the prize line is under the wheel: say it where you can see it)
			end
			spinBtn.Text = nextText(86400)
			PhoneOS.spinWardrobe(m)
		end)
	end, { LayoutOrder = 6, BackgroundColor3 = r.canSpin and UI.Colors.good or Color3.fromRGB(150, 150, 160), Size = footer and UDim2.fromScale(1, 1) or UDim2.new(1, 0, 0, 56) })
	if footer then
		UI.skinTree(footer) -- (outside the scrolling content: give it the look's 3D button too)
	end
	PhoneOS.spinWardrobe(m, r)
	m.focus()
end

-- the wardrobe grid under the wheel (rebuilt after a spin or a change)
function PhoneOS.spinWardrobe(m, r)
	local TC = Content.Cosmetics
	r = r or Remote.call("spin_state")
	if not r or not r.ok or not m.alive() then
		return
	end
	local old = m.content:FindFirstChild("Wardrobe")
	if old then
		old:Destroy()
	end
	local box = UI.new("Frame", { Name = "Wardrobe", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 10, Parent = m.content }, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UI.label(box, TC.Wardrobe, { LayoutOrder = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold })
	if r.animal then
		UI.label(box, TC.AnimalNote, { LayoutOrder = 2, TextColor3 = Color3.new(1, 1, 1) })
	end
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = box }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.31, 0, 0, 74), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local any = false
	for i, it in ipairs(Config.Cosmetics.Items) do
		if r.owned and r.owned[it.key] then
			any = true
			local nm = TC.Names[it.key] or { "?", it.key }
			local on = r.hat == it.key or r.trail == it.key
			local b = UI.new("TextButton", { Text = nm[1] .. "\n" .. nm[2] .. (on and ("\n✅ " .. TC.Wearing) or ""), TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(40, 30, 50), BackgroundColor3 = on and Color3.fromRGB(190, 240, 200) or Color3.fromRGB(255, 245, 230), LayoutOrder = i, Parent = grid }, {
				UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
			})
			UI.corner(b, 10)
			UI.stroke(b, Color3.fromRGB(120, 60, 140), 2, 0)
			UI.addLip(b, Color3.fromRGB(120, 60, 140), 3)
			b.Activated:Connect(function()
				Remote.call("cosmetic_wear", { key = it.key })
				UI.sound("Pop", 0.3)
				PhoneOS.spinWardrobe(m)
			end)
		end
	end
	if not any then
		UI.label(box, TC.Empty, { LayoutOrder = 4, TextColor3 = Color3.fromRGB(220, 220, 230) })
	end
end

---------------------------------------------------------------------
-- 1.9 Help
---------------------------------------------------------------------
function PhoneOS.help()
	local m = UI.modal(P19.HelpTitle, phoneOpts(Color3.fromRGB(40, 44, 56)))
	for i, line in ipairs(P19.HelpLines) do
		plainLabel(m.content, line, i)
	end
	UI.button(m.content, P19.HelpTutorial, function()
		m.close()
		if PhoneOS.stations.onReplayTutorial then
			PhoneOS.stations.onReplayTutorial()
		end
	end, { LayoutOrder = 20 })
	UI.button(m.content, P19.HelpWhatsNew, function()
		PhoneOS.stations.whatsNew()
	end, { LayoutOrder = 21 })
	m.focus()
end


---------------------------------------------------------------------
-- Hoppr: ride-hail
---------------------------------------------------------------------
local function whiteLabel(parent, text: string, order: number, props)
	local l = UI.label(parent, text, { TextColor3 = WHITE, LayoutOrder = order })
	for k, v in pairs(props or {}) do
		l[k] = v
	end
	return l
end

local riding = nil -- the open ride screen, so "rideDone" can close it

function PhoneOS.hoppr()
	local r = Remote.call("ride_places")
	if not r.ok then
		return
	end
	local m = UI.modal(TL.Ride.Title, phoneOpts(Color3.fromRGB(40, 40, 50)))
	local function quoteScreen(place)
		local q = Remote.call("ride_quote", { key = place.key })
		if not q.ok then
			UI.toast("⛔ " .. tostring(q.msg or ""), C.bad)
			return
		end
		m.clear()
		whiteLabel(m.content, "📍 " .. tostring(q.name), 1, { Font = Enum.Font.GothamBold, TextSize = UI.textSize(20) })
		whiteLabel(m.content, string.format(TL.Ride.Fare, q.fare) .. "   •   " .. string.format(TL.Ride.Eta, q.eta), 2)
		whiteLabel(m.content, "💰 " .. tostring(q.coins) .. "  •  " .. tostring(q.distance) .. " studs", 3, { TextColor3 = SOFT })
		if q.busy then
			whiteLabel(m.content, TL.Ride.Busy, 4, { TextColor3 = Color3.fromRGB(255, 210, 90) })
		end
		UI.button(m.content, string.format(TL.Ride.Confirm, q.fare), function()
			local b = Remote.call("ride_book", { key = place.key })
			if not b.ok then
				UI.toast("⛔ " .. tostring(b.msg or ""), C.bad)
				return
			end
			local ride = b.ride
			m.clear()
			whiteLabel(m.content, TL.Ride.Coming, 1, { Font = Enum.Font.GothamBold, TextSize = UI.textSize(20) })
			local card = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(245, 245, 240), Size = UDim2.new(1, 0, 0, 96), LayoutOrder = 2, Parent = m.content })
			UI.corner(card, 14)
			UI.new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), Text = string.format(TL.Ride.PlateCard, ride.color, ride.model, ride.plate, ride.driver), Font = Enum.Font.GothamBold, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(20, 20, 24), Parent = card })
			local timer = whiteLabel(m.content, string.format(TL.Ride.Eta, ride.eta), 3)
			riding = m
			task.spawn(function()
				for t = ride.eta, 1, -1 do
					if not m.alive() then
						return
					end
					timer.Text = string.format(TL.Ride.Eta, t)
					task.wait(1)
				end
				if m.alive() then
					timer.Text = string.format(TL.Ride.Riding, tostring(ride.name))
					UI.sound("Whoosh", 0.4)
				end
			end)
		end, { LayoutOrder = 10, BackgroundColor3 = Color3.fromRGB(255, 200, 40), TextColor3 = Color3.new(0, 0, 0) })
		UI.button(m.content, TL.Ride.Cancel, function()
			PhoneOS.hoppr()
		end, { LayoutOrder = 11 })
		whiteLabel(m.content, TL.Ride.Free, 12, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	end
	whiteLabel(m.content, TL.Ride.WhereTo, 1, { Font = Enum.Font.GothamBold, TextSize = UI.textSize(22) })
	for i, place in ipairs(r.places) do
		UI.button(m.content, place.name, function()
			quoteScreen(place)
		end, { LayoutOrder = 10 + i, TextSize = UI.textSize(14) })
	end
	whiteLabel(m.content, TL.Ride.Free, 999, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	m.focus()
end

-- 1.7.3: a friend nearby booked Hoppr; join their ride (the fare is shown before you pay)
Remote.on("rideInvite", function(d)
	local m = UI.modal(TL.Ride.Title, { color = Color3.fromRGB(40, 40, 50) })
	UI.label(m.content, string.format(TL.Ride.Invite, tostring(d.from), tostring(d.name), tonumber(d.fare) or 0), { LayoutOrder = 1 })
	UI.button(m.content, string.format(TL.Ride.Join, tonumber(d.fare) or 0), function()
		m.close()
		local r = Remote.call("ride_join", { leaderId = d.leaderId })
		UI.toast((r.ok and "" or "⛔ ") .. tostring(r.msg or ""), r.ok and C.good or C.bad)
		if r.ok then
			riding = nil
		end
	end, { LayoutOrder = 2, BackgroundColor3 = C.good })
	UI.button(m.content, TL.Ride.NoThanks, function()
		m.close()
	end, { LayoutOrder = 3 })
	m.focus()
	-- the invite expires when the car leaves
	task.delay(tonumber(d.seconds) or 5, function()
		if m.alive and m.alive() then
			m.close()
		end
	end)
end)

Remote.on("rideDone", function(d)
	if riding and riding.alive() then
		riding.close()
	end
	riding = nil
	if d.refunded then
		UI.toast(string.format(TL.Ride.Refunded, tonumber(d.fare) or 0), C.good, 6)
		return
	end
	UI.toast(string.format(TL.Ride.Receipt, tostring(d.name), tonumber(d.fare) or 0, tostring(d.plate)), C.good, 6)
end)

---------------------------------------------------------------------
-- Brain Bank
---------------------------------------------------------------------
function PhoneOS.bank()
	local r = Remote.call("bank_state")
	if not r.ok then
		return
	end
	local m = UI.modal(TL.Bank.Title, phoneOpts(Color3.fromRGB(40, 160, 120)))
	whiteLabel(m.content, string.format(TL.Bank.Checking, r.checking), 1, { Font = Enum.Font.GothamBold, TextSize = UI.textSize(18) })
	whiteLabel(m.content, string.format(TL.Bank.Savings, r.savings), 2, { Font = Enum.Font.GothamBold, TextSize = UI.textSize(18) })
	whiteLabel(m.content, string.format(TL.Bank.Rate, r.rate, math.floor(r.every / 60)), 3, { TextColor3 = SOFT })
	local nextLabel = whiteLabel(m.content, "", 4, { TextColor3 = SOFT })
	task.spawn(function()
		local left = r.nextIn
		while m.alive() and left >= 0 do
			nextLabel.Text = string.format(TL.Bank.NextIn, math.floor(left / 60), left % 60)
			task.wait(1)
			left -= 1
		end
	end)
	local function move(dir: string, amount: number)
		if amount <= 0 then
			UI.toast(TL.Bank.Amount)
			return
		end
		local res = Remote.call("bank_move", { dir = dir, amount = amount })
		if res.ok then
			UI.sound("LevelUp", 0.3)
			PhoneOS.bank()
		elseif res.msg then
			UI.toast("⛔ " .. res.msg, C.bad)
		end
	end
	local order = 10
	for _, amount in ipairs({ 10, 50 }) do
		order += 1
		UI.button(m.content, string.format(TL.Bank.Save, amount), function()
			move("save", amount)
		end, { LayoutOrder = order, BackgroundColor3 = Color3.fromRGB(40, 160, 120), TextColor3 = WHITE })
	end
	UI.button(m.content, string.format(TL.Bank.Save, r.checking), function()
		move("save", r.checking)
	end, { LayoutOrder = 13, BackgroundColor3 = Color3.fromRGB(40, 160, 120), TextColor3 = WHITE })
	for i, amount in ipairs({ 10, 50 }) do
		UI.button(m.content, string.format(TL.Bank.Take, amount), function()
			move("take", amount)
		end, { LayoutOrder = 20 + i })
	end
	UI.button(m.content, string.format(TL.Bank.Take, r.savings), function()
		move("take", r.savings)
	end, { LayoutOrder = 23 })
	local hl
	hl = UI.button(m.content, string.format(TL.Bank.HardLife, r.hardLife and "ON" or "OFF"), function()
		UI.settings.hardLife = not UI.settings.hardLife
		Remote.call("settings", UI.settings)
		hl.Text = string.format(TL.Bank.HardLife, UI.settings.hardLife and "ON" or "OFF")
	end, { LayoutOrder = 30 })
	whiteLabel(m.content, string.format(TL.Bank.HardLifeInfo, r.bill), 31, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	whiteLabel(m.content, TL.Bank.Note, 32, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	m.focus()
end

---------------------------------------------------------------------
-- Shifts and payslips
---------------------------------------------------------------------
function PhoneOS.shifts(payslip)
	local r = Remote.call("shift_status")
	if not r.ok then
		return
	end
	local m = UI.modal(TL.Shift.Title, phoneOpts(Color3.fromRGB(255, 120, 60)))
	if payslip then
		local p = payslip
		local card = UI.new("Frame", { BackgroundColor3 = Color3.fromRGB(250, 248, 240), Size = UDim2.new(1, 0, 0, 10), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = m.content }, {
			UI.new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		})
		UI.corner(card, 12)
		UI.label(card, string.format(TL.Shift.Payslip, tostring(p.job), tostring(p.minutes), p.tasks, p.wages, p.bonus, p.total), { TextColor3 = Color3.fromRGB(20, 20, 24), Font = Enum.Font.Code })
	end
	if not r.job then
		-- 1.9.6 (the mockups): a card with a button, not a dead-end line of text
		UI.rowCard(m.content, { icon = "💼", iconKey = "jobs", title = TL.Shift.NoJobTitle or "No job yet", sub = TL.Shift.NoJob, order = 2,
			button = TL.Shift.FindJob or "Find a job", color = Color3.fromRGB(47, 179, 76), onClick = function()
				if PhoneOS.stations and PhoneOS.stations.route then
					PhoneOS.stations.route("jobs")
				end
			end })
		m.focus()
		return
	end
	whiteLabel(m.content, "💼 " .. r.job .. " • " .. tostring(r.place), 3, { Font = Enum.Font.GothamBold })
	local status = whiteLabel(m.content, "", 4)
	local onShiftFor = r.shiftSeconds
	local untilNext = r.untilNext
	local since = r.since
	task.spawn(function()
		while m.alive() do
			if r.onShift then
				status.Text = string.format(TL.Shift.OnShiftFor, math.floor(onShiftFor / 60), onShiftFor % 60)
				onShiftFor += 1
			elseif since <= r.grace then
				status.Text = string.format(TL.Shift.StartedAgo, since, r.grace)
			else
				status.Text = string.format(TL.Shift.NextIn, math.floor(untilNext / 60), untilNext % 60)
			end
			task.wait(1)
			since += 1
			untilNext -= 1
			if untilNext < 0 then
				untilNext += Config.Life.Shift.EverySeconds
				since = 0
			end
		end
	end)
	if r.onShift then
		UI.button(m.content, TL.Shift.ClockOut, function()
			local res = Remote.call("shift_out")
			if res.ok then
				UI.sound("LevelUp", 0.4)
				PhoneOS.shifts(res.payslip)
			elseif res.msg then
				UI.toast("⛔ " .. res.msg, C.bad)
			end
		end, { LayoutOrder = 10, BackgroundColor3 = Color3.fromRGB(230, 80, 70), TextColor3 = WHITE })
	else
		UI.button(m.content, TL.Shift.ClockIn, function()
			local res = Remote.call("shift_in")
			if res.ok then
				UI.toast(res.msg, res.onTime and C.good or C.gold, 5)
				PhoneOS.shifts()
			else
				UI.toast("⛔ " .. tostring(res.msg or ""), C.bad)
				if res.notAtWork then -- 1.9.4: the bus takes you to work (Hoppr was merged into the Bus)
					m.close()
					local tx = Remote.call("taxi", { key = "work" })
					if tx and tx.msg then
						UI.toast(tostring(tx.msg), tx.ok and C.good or C.bad)
					end
				end
			end
		end, { LayoutOrder = 10, BackgroundColor3 = Color3.fromRGB(70, 200, 110), TextColor3 = WHITE })
	end
	UI.button(m.content, TL.Shift.DoTask, function()
		m.close()
		if PhoneOS.stations.route then
			PhoneOS.stations.route("work")
		end
	end, { LayoutOrder = 11, BackgroundColor3 = Color3.fromRGB(255, 160, 60), TextColor3 = WHITE })
	whiteLabel(m.content, string.format(TL.Shift.BonusInfo, r.bonus, r.grace), 20, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	whiteLabel(m.content, TL.Shift.Tip, 21, { TextColor3 = SOFT, TextSize = UI.textSize(13) })
	m.focus()
end

return PhoneOS
