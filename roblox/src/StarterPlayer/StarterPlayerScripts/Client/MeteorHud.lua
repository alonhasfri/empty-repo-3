-- MeteorHud (batch 4): a small pill under the goal line that counts down to the Brain Meteor Shower
-- ("🌠 Meteor Shower in 4:12", shown in the last 10 minutes) and shows the time left while it's on.
-- The server runs the shower (CosmeticService.lua); this only shows the clock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage.Shared.Content)
local UI = require(script.Parent.UI)
local Remote = require(script.Parent.Remote)

local MeteorHud = {}
local TC = Content.Cosmetics
local SOON = 600 -- show the countdown in the last 10 minutes

local gui = Instance.new("ScreenGui")
gui.Name = "MeteorHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local pill = UI.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, UI.isPhone() and 40 or 0, 0, UI.isPhone() and 50 or 58), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(40, 20, 70), BackgroundTransparency = 0.15, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(255, 220, 120), Text = "", Visible = false, Parent = gui })
UI.corner(pill, 13)
UI.stroke(pill, Color3.fromRGB(255, 160, 60), 2, 0.2)
UI.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = pill })

local on, endsAt = false, 0

local function sync(d)
	if d and d.ok ~= false then
		on = d.on == true
		endsAt = os.clock() + (tonumber(d.seconds) or 0)
		if on then
			UI.sound("Whoosh", 0.4)
		end
	end
end

Remote.on("meteorShower", sync)
task.spawn(function()
	sync(Remote.call("meteor_state"))
	while true do
		local left = math.max(0, math.floor(endsAt - os.clock()))
		if on and left > 0 then
			pill.Text = string.format(TC.MeteorNow, left // 60, left % 60)
			pill.Visible = UI.gui.Enabled
		elseif not on and left > 0 and left <= SOON then
			pill.Text = string.format(TC.MeteorSoon, left // 60, left % 60)
			pill.Visible = UI.gui.Enabled
		else
			pill.Visible = false
			if left <= 0 then
				sync(Remote.call("meteor_state")) -- ask again (the clock moved on)
			end
		end
		task.wait(1)
	end
end)

return MeteorHud
