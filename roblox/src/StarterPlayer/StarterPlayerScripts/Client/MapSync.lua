-- MapSync (batch 3, user: "why are there still parts of the map that aren't synced with the style?"):
-- the 1.8 map rebuild added ~19,000 real-asset parts (cars, lamps, trees, detailed houses, the skyline
-- backdrop…) that the style system never touched, so they looked the same in every brain look. This brings
-- them in, on your screen only:
--   regular / smart looks: their own real colours and materials (the realistic town)
--   toon (dumb):           flat smooth plastic, brighter and more colourful
--   lowpoly (really dumb): flat smooth plastic, washed out
-- Glass, neon and see-through parts keep their look. Works in chunks so the switch doesn't freeze a phone.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapSync = {}
local orig = setmetatable({}, { __mode = "k" }) -- [part] = { Color, Material }
local current: string? = nil
local runId = 0

local KEEP = { [Enum.Material.Glass] = true, [Enum.Material.Neon] = true, [Enum.Material.ForceField] = true }

local function groups(): { Instance }
	local out = {}
	local props = workspace:FindFirstChild("Props")
	if props then
		table.insert(out, props)
	end
	local town = workspace:FindFirstChild("Town")
	if town then
		for _, c in ipairs(town:GetChildren()) do
			-- the skyline and the asset buildings that the Styled tag never covered
			if c.Name == "Skyline" or c.Name == "House" or c.Name == "ShopFront" or c.Name == "Decor" or c.Name == "River" or c.Name == "Pavement" then
				table.insert(out, c)
			end
		end
	end
	return out
end

local function toonColor(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.clamp(s * 1.4 + 0.2, 0, 1), math.clamp(v * 0.6 + 0.4, 0, 1))
end

-- the realistic looks have no warm colours (user, Dec 4): reds, oranges and yellows lose most of their colour
local function neutral(c: Color3): Color3
	local h, s, v = c:ToHSV()
	if (h < 0.17 or h > 0.93) and s > 0.12 then
		return Color3.fromHSV(h, s * 0.22, v * 0.92)
	end
	return c
end

local function washed(c: Color3): Color3
	local grey = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return c:Lerp(Color3.new(grey, grey, grey), 0.55):Lerp(Color3.new(1, 1, 1), 0.12)
end

-- vacation checks (SmoothRestyle): every part named "Pavement" we have seen (the only parts that differ
-- between the storybook / textured / realistic / future looks, see apply below)
local pavement = setmetatable({}, { __mode = "k" })
local FLAT = { toon = true, lowpoly = true }
local baseNonFlat = false -- true once a FULL pass in a non-flat look finished (non-Pavement parts are right)

local function apply(p: BasePart, styleName: string)
	if p.Transparency >= 0.5 or CollectionService:HasTag(p, "Styled") then
		return
	end
	if p.Name == "Pavement" then
		pavement[p] = true
	end
	local o = orig[p]
	if not o then
		if KEEP[p.Material] then
			return
		end
		o = { p.Color, p.Material, p:IsA("MeshPart") and p.TextureID or nil }
		orig[p] = o
	end
	-- photo textures on meshes (trees, cars) would keep them photo-real in the flat looks
	if o[3] and o[3] ~= "" then
		local flat = styleName == "toon" or styleName == "lowpoly"
		pcall(function()
			(p :: MeshPart).TextureID = flat and "" or o[3]
		end)
	end
	if styleName == "toon" then
		p.Material = Enum.Material.SmoothPlastic
		p.Color = toonColor(o[1])
	elseif styleName == "lowpoly" then
		p.Material = Enum.Material.SmoothPlastic
		p.Color = washed(o[1])
	elseif p.Name == "Pavement" then
		local sw = Config.Styles.List[styleName] and Config.Styles.List[styleName].sidewalk
		p.Color = sw and sw.P[1] or neutral(o[1])
		p.Material = (sw and sw.M) or o[2]
	else
		p.Color = neutral(o[1])
		p.Material = o[2]
	end
end

-- vacation checks (SmoothRestyle): the same pass, time-budgeted. step() comes from RestyleQueue.ticker and
-- returns false once a newer look started. Between two non-flat looks only "Pavement" parts change colour
-- (every other part gets neutral(own colour) + own material + own texture in all four), so after one full
-- non-flat pass a non-flat -> non-flat switch only repaints the pavement.
local function applySmooth(styleName: string, step: () -> boolean, my: number)
	local function stop()
		if my == runId then
			current = nil -- (half done: the next apply, even of this same look, must run again)
		end
	end
	local SR = Config.SmoothRestyle
	local flat = FLAT[styleName] == true
	if not flat and baseNonFlat and SR.MapSyncPavementOnly ~= false then
		local list = {}
		for p in pairs(pavement) do
			table.insert(list, p)
		end
		for _, p in ipairs(list) do
			if my ~= runId or not step() then
				return stop()
			end
			if p.Parent then
				apply(p, styleName)
			end
		end
		return
	end
	baseNonFlat = false
	for _, g in ipairs(groups()) do
		if g:IsA("BasePart") then
			apply(g, styleName)
		end
		-- walk the tree ourselves (GetChildren per folder) so no single call lists ~19,000 parts in one frame
		local stack = { g }
		while #stack > 0 do
			local node = table.remove(stack)
			for _, p in ipairs(node:GetChildren()) do
				if p:IsA("BasePart") then
					if my ~= runId or not step() then
						return stop() -- a newer look took over
					end
					if p.Parent then
						apply(p, styleName)
					end
				end
				table.insert(stack, p)
			end
		end
	end
	if my == runId then
		baseNonFlat = not flat
	end
end

function MapSync.apply(styleName: string, step: (() -> boolean)?)
	if styleName == current then
		return
	end
	current = styleName
	runId += 1
	local my = runId
	if step then
		applySmooth(styleName, step, my)
		return
	end
	baseNonFlat = false -- (the old path never tracks this; the smooth path does one full pass first)
	local n = 0
	for _, g in ipairs(groups()) do
		if g:IsA("BasePart") then
			apply(g, styleName)
		end
		for _, p in ipairs(g:GetDescendants()) do
			if my ~= runId then
				return -- a newer look took over
			end
			if p:IsA("BasePart") then
				apply(p, styleName)
				n += 1
				if n % 1500 == 0 then
					task.wait() -- spread over frames
				end
			end
		end
	end
end

-- parts that stream in or get added later follow the current look too
task.spawn(function()
	local props = workspace:WaitForChild("Props", 60)
	if props then
		props.DescendantAdded:Connect(function(p)
			if current and p:IsA("BasePart") then
				task.defer(apply, p, current)
			end
		end)
	end
end)

-- vacation checks: STREAMING. The skyline, asset houses, shop fronts, decor, river and pavement under Town
-- also load later (and reload as new parts) when streaming is on; they follow the current look too.
-- (No-op while streaming is off: before, only Props was watched.)
local SYNCED = { Skyline = true, House = true, ShopFront = true, Decor = true, River = true, Pavement = true }
task.spawn(function()
	local Streaming = require(ReplicatedStorage.Shared.Streaming)
	if not Streaming.enabled() then
		return
	end
	local town = workspace:WaitForChild("Town", 60)
	Streaming.onAdded(town, function(p)
		if not current or not p:IsA("BasePart") or not p.Parent then
			return
		end
		-- the folder/model directly under Town that holds this part
		local node: Instance? = p
		while node and node.Parent ~= town do
			node = node.Parent
		end
		if node and SYNCED[node.Name] then
			apply(p :: BasePart, current)
		end
	end)
end)

local _ = Players
return MapSync
