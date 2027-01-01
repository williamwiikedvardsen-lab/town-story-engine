-- Looks after the players: their flashlight, hiding, getting caught and coming back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Hunter = require(script.Parent.Hunter)

local solids = workspace:WaitForChild("Solids")
local root = workspace:WaitForChild("Soggy")
local state = {} -- player -> { hidden, safe, started, caught, best }

local look = RaycastParams.new()
look.FilterType = Enum.RaycastFilterType.Include
look.FilterDescendantsInstances = { solids:WaitForChild("Wall"), solids:WaitForChild("Tube") }

-- green water in the deep end
local water = workspace.Terrain
water.WaterColor = Color3.fromRGB(38, 62, 30)
water.WaterTransparency, water.WaterReflectance = 0.35, 0.5
water.WaterWaveSize, water.WaterWaveSpeed = 0.03, 3
water:FillBlock(CFrame.new(12, Layout.water - 2, 0), Vector3.new(48, 4, 56), Enum.Material.Water)

local function body(player)
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if part and humanoid and humanoid.Health > 0 then
		return part, humanoid, character
	end
	return nil
end

local function torch(player)
	local _, _, character = body(player)
	local tool = character and character:FindFirstChild("Flashlight")
	return tool, tool and tool.Handle.Light
end

local world = {}

function world.people()
	local list = {}
	for player, s in state do
		local part = body(player)
		if part and not s.caught then
			local v = part.AssemblyLinearVelocity
			local _, light = torch(player)
			table.insert(list, {
				player = player,
				at = part.Position,
				moving = Vector3.new(v.X, 0, v.Z).Magnitude,
				hidden = s.hidden and Layout.cabins[s.hidden],
				torch = light and light.Enabled,
				safe = os.clock() < s.safe,
			})
		end
	end
	return list
end

function world.clear(a, b)
	return workspace:Raycast(a, b - a, look) == nil
end

function world.blackout()
	workspace:SetAttribute("Blackout", workspace:GetServerTimeNow())
end

local function startAgain(player)
	local s, part = state[player], body(player)
	if s and part then
		s.hidden, s.caught = nil, false
		s.safe, s.started = os.clock() + Config.SafeSeconds, os.clock()
		player:SetAttribute("Hidden", nil)
		part.Anchored = false
		part.AssemblyLinearVelocity = Vector3.zero
		player.Character:PivotTo(Layout.start * CFrame.new(math.random(-6, 6), 3.2, 0))
	end
end

function world.catch(player)
	local s, part = state[player], body(player)
	if not s or not part or s.caught then
		return
	end
	s.caught = true
	part.Anchored = true
	local lasted = math.floor(os.clock() - s.started)
	s.best = math.max(s.best, lasted)
	Remotes.Caught:FireClient(player, lasted, s.best)
	task.delay(Config.CatchSeconds, startAgain, player)
end

local hunter = Hunter.new(root, world, Random.new())

-- ---------- hiding ----------
local function leave(player)
	local s, part = state[player], body(player)
	if s and s.hidden and not s.caught and part then
		player.Character:PivotTo(Layout.cabins[s.hidden] * CFrame.new(0, 3.2, -5.2))
		part.Anchored = false
		s.hidden = nil
		player:SetAttribute("Hidden", nil)
	end
end

for index, prompt in workspace:WaitForChild("Hides"):GetChildren() do
	local cabin = prompt:GetAttribute("Cabin")
	prompt.HidePrompt.Triggered:Connect(function(player)
		local s, part = state[player], body(player)
		if not s or not part or s.hidden or s.caught then
			return
		end
		for _, other in state do
			if other.hidden == cabin then
				return -- someone is already in there
			end
		end
		s.hidden = cabin
		part.Anchored = true
		player.Character:PivotTo(Layout.cabins[cabin] * CFrame.new(0, 3.3, 0.9))
		player:SetAttribute("Hidden", cabin)
	end)
end
Remotes.Leave.OnServerEvent:Connect(leave)

Remotes.Torch.OnServerEvent:Connect(function(player, on)
	local _, light = torch(player)
	if light then
		light.Enabled = on == true
	end
end)

-- ---------- joining ----------
local function giveTorch(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		if not character:IsDescendantOf(workspace) then
			character.AncestryChanged:Wait()
		end
		local tool = ReplicatedStorage.Flashlight:Clone()
		tool.Parent = character -- a tool inside the character is held right away
		humanoid.WalkSpeed = Config.Player.Walk
	end
end

local function joined(player)
	state[player] = { safe = os.clock() + Config.SafeSeconds, started = os.clock(), best = 0 }
	local function ready(character)
		local s = state[player]
		if s then
			s.hidden, s.caught, s.started = nil, false, os.clock()
			s.safe = os.clock() + Config.SafeSeconds
			player:SetAttribute("Hidden", nil)
			giveTorch(character)
		end
	end
	player.CharacterAdded:Connect(ready)
	if player.Character then
		ready(player.Character)
	end
end

Players.PlayerAdded:Connect(joined)
Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(joined, player)
end

RunService.Heartbeat:Connect(function(dt)
	hunter:update(math.min(dt, 0.1))
end)
