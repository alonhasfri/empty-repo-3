-- CameraSafe.lua (batch 2 #18, playtest: "the camera lands inside things": spawning face-first into a brick
-- wall, the supermarket teleport putting the camera inside the wall, a lamp post filling the PC screen, a
-- crate clipping into the corner at the plaza).
--  1. Things between the camera and you turn see-through instead of pushing the camera into your face
--     (Roblox's Invisicam occlusion mode, set by the server).
--  2. After you spawn or get teleported (bus, GO, Unstuck…), your character turns so the most OPEN side is
--     behind you, where the camera sits, and the camera is put straight behind you.
-- Cutscenes and scripted cameras are left alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraSafe = {}
local player = Players.LocalPlayer
local LOOK = 22 -- studs checked behind you (a bit more than the usual camera distance)
local JUMP = 40 -- moving further than this in one frame counts as a teleport

-- (the see-through setting is set on the server, in Main.server.lua: a client script can not change it)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- how much open room there is from `origin` in direction `dir` (horizontal), up to LOOK studs
local function room(origin: Vector3, dir: Vector3): number
	local hit = workspace:Raycast(origin, dir * LOOK, params)
	return hit and (hit.Position - origin).Magnitude or LOOK
end

local function settle(root: BasePart)
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return -- a cutscene or a scripted camera is in charge
	end
	local char = root.Parent
	params.FilterDescendantsInstances = { char, cam }
	local origin = root.Position + Vector3.new(0, 2, 0)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return
	end
	look = look.Unit
	-- enough room behind already: leave the way you face alone
	if room(origin, -look) >= LOOK * 0.8 then
		return
	end
	-- otherwise face away from the most open of 8 directions (the camera goes there)
	local bestDir, best = nil, -1
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local d = Vector3.new(math.sin(a), 0, math.cos(a))
		local r = room(origin, d)
		if r > best then
			best, bestDir = r, d
		end
	end
	if not bestDir or best <= room(origin, -look) + 2 then
		return
	end
	local pos = root.Position
	root.CFrame = CFrame.lookAt(pos, pos - bestDir) -- face away from the open side
	-- put the camera behind you right away (instead of starting inside the wall)
	cam.CFrame = CFrame.lookAt(origin + bestDir * 12 + Vector3.new(0, 4, 0), origin)
end
CameraSafe.settle = settle

local function watch(char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	task.delay(0.6, function()
		if root.Parent then
			pcall(settle, root)
		end
	end)
	local last = root.Position
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not root.Parent then
			conn:Disconnect()
			return
		end
		local p = root.Position
		if (p - last).Magnitude > JUMP then
			task.delay(0.2, function()
				if root.Parent then
					pcall(settle, root)
				end
			end)
		end
		last = p
	end)
end

if player.Character then
	task.spawn(watch, player.Character)
end
player.CharacterAdded:Connect(watch)

return CameraSafe
