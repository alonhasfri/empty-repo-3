-- ShopService: game passes (honest joke passes on the Lose path, fair ones on the Gain path)
-- and pass perks that staff can gift.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)

local ShopService = {}

-- vacation checks (honest money): the price shown is the real one from Roblox (cached 10 min);
-- Config's price is only used while a pass has no ID yet or Roblox can't be reached
local priceCache = {} -- [id] = { price, at }
local function realPrice(pass): number
	if (pass.id or 0) == 0 then
		return pass.price
	end
	local c = priceCache[pass.id]
	if c and os.clock() - c.at < 600 then
		return c.price
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(pass.id, Enum.InfoType.GamePass)
	end)
	if ok and info and typeof(info.PriceInRobux) == "number" then
		priceCache[pass.id] = { price = info.PriceInRobux, at = os.clock() }
		return info.PriceInRobux
	end
	return pass.price
end

local function passKeyById(id: number): string?
	for key, pass in pairs(Config.GamePasses) do
		if pass.id ~= 0 and pass.id == id then
			return key
		end
	end
	return nil
end

-- Applies a pass's effect. chargeCells = true on a real purchase.
function ShopService.grant(player, key: string, chargeCells: boolean)
	local data = DataService.get(player)
	local pass = Config.GamePasses[key]
	if not data or not pass then
		return false
	end
	data.perks[key] = true
	if key == "BuyBrain" then
		data.perks.DunceCap = true
	end
	if chargeCells and pass.cellsLost > 0 and data.path == "Lose" and not data.dead then
		BrainService.setCells(player, data.cells - pass.cellsLost)
		BrainService.toast(player, "🧠📉 " .. pass.name .. " cost you " .. require(ReplicatedStorage.Shared.Brain).formatNumber(pass.cellsLost) .. " brain cells.", "RecordScratch")
	end
	BrainService.applyCharacter(player)
	BrainService.push(player)
	BrainService.toast(player, "✅ You got: " .. pass.name, "BadgeSparkle")
	return true
end

Net.on("shop_list", function(player)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	local list = {}
	-- Astronaut Early Access (1.4) is only offered at IQ 160+ while nobody has invented Space Travel
	local Brain = require(ReplicatedStorage.Shared.Brain)
	local astroOffered = data.perks.AstronautEarly == true
		or (not BrainService.spaceInvented() and Brain.iq(data.cells) >= Config.Space.AstronautIQ)
	for key, pass in pairs(Config.GamePasses) do
		-- 1.9.3: Extra Hints only helped Skill Gates, which are gone: never sell it (honest money)
		local retired = key == "ExtraHints" and Config.Features.Gates == false
		if not retired and (pass.path == data.path or pass.path == "Any") and (key ~= "AstronautEarly" or astroOffered) then
			table.insert(list, {
				key = key,
				id = pass.id,
				name = pass.name,
				desc = pass.desc,
				price = realPrice(pass),
				cellsLost = pass.cellsLost,
				owned = data.perks[key] == true,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.price < b.price
	end)
	return {
		ok = true,
		passes = list,
		enabled = BrainService.feature("Purchases"),
		reminder = data.path == "Lose" and "Reminder: passes are optional. You can finish the whole game for free." or "Passes never buy brain cells. You can finish the whole game for free.",
	}
end)

function ShopService.checkOwned(player)
	for key, pass in pairs(Config.GamePasses) do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			local data = DataService.get(player)
			if ok and owns and data and not data.perks[key] then
				ShopService.grant(player, key, false)
			end
		end
	end
end

function ShopService.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local key = passKeyById(passId)
		if not key then
			return
		end
		-- vacation checks: ask Roblox whether they really own it before granting (try twice)
		for attempt = 1, 2 do
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			if ok then
				if owns then
					ShopService.grant(player, key, true)
				end
				return
			end
			if attempt == 1 then
				task.wait(2)
			end
		end
		-- Roblox didn't answer: the join check (ShopService.checkOwned) grants it next time they join
	end)
end

return ShopService
