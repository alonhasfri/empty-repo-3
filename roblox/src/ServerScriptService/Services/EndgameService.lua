-- EndgameService (batch 4): both endings are worth the same, and then you can switch sides (Prestige).
--   smart ending: World's Smartest (after you pick your title)  -> "UTOPIA LAUNCH!" party
--   dumb ending:  your brain goes POOF (after you pick again / come back) -> "MAXIMUM CHAOS PARTY!"
-- Each ending: Config.Endgame.Coins coins (the same for both), +1 Prestige, and the first time a permanent trophy
-- cosmetic (🏆 Brain Trophy / 🦆 Chaos Crown) in your wardrobe. Prestige: start the other path and keep your
-- stuff (coins, inventions, cosmetics, badges). Lose -> Gain was already the "come back smart" button; Gain ->
-- Lose is new ("prestige_switch", only after the smart ending). Save fields (nil-safe): endings, prestige.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Content = require(ReplicatedStorage.Shared.Content)

local Net = require(script.Parent.Net)
local DataService = require(script.Parent.DataService)
local BrainService = require(script.Parent.BrainService)
local WorldService = require(script.Parent.WorldService)

local EndgameService = {}
local CE = Config.Endgame
local TE = Content.Endgame

function EndgameService.reward(player: Player, kind: string, partyDelay: number?)
	local data = DataService.get(player)
	if not data or (kind ~= "smart" and kind ~= "chaos") then
		return
	end
	data.endings = data.endings or {}
	local first = (data.endings[kind] or 0) == 0
	data.endings[kind] = (data.endings[kind] or 0) + 1
	data.prestige = (data.prestige or 0) + 1
	data.coins = (data.coins or 0) + CE.Coins
	local trophy = nil
	if first then
		trophy = kind == "smart" and "trophy_smart" or "trophy_chaos"
		data.cosmetics = data.cosmetics or {}
		data.cosmetics.owned = data.cosmetics.owned or {}
		data.cosmetics.owned[trophy] = true
	end
	BrainService.push(player)
	-- vacation checks: the reward is given (and saved) at once; only the party screen may wait
	local party = { kind = kind, coins = CE.Coins, trophy = trophy, prestige = data.prestige }
	if partyDelay and partyDelay > 0 then
		task.delay(partyDelay, function()
			if player.Parent then
				Net.send(player, "endingParty", party)
			end
		end)
	else
		Net.send(player, "endingParty", party)
	end
end

Net.on("prestige_switch", function(player)
	local data = DataService.get(player)
	if not data or data.path ~= "Gain" or not data.smartestTitle then
		return { ok = false, msg = TE.NotYet }
	end
	BrainService.startPath(player, "Lose")
	data.smartestTitle = nil
	task.delay(0.5, function()
		WorldService.teleport(player, "lose")
	end)
	BrainService.toast(player, string.format(TE.Switched, data.prestige or 0), "LevelUp")
	return { ok = true }
end)

return EndgameService
