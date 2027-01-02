-- Every server is either the lobby or the park of one group (see Travel). In Studio one server is both.
-- This looks after the night and the players: their flashlight, hiding, getting caught, finding a way out and coming back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Nav = require(Shared.Nav)
local Shop = require(Shared.Shop)
local Guard = require(script.Parent.Guard)
local Hunter = require(script.Parent.Hunter)
local Croc = require(script.Parent.Croc)
local Flock = require(script.Parent.Flock)
local Lobby = require(script.Parent.Lobby)
local Night = require(script.Parent.Night)
local Saves = require(script.Parent.Saves)
local Travel = require(script.Parent.Travel)
local Wallet = require(script.Parent.Wallet)

local solids = workspace:WaitForChild("Solids")
-- player -> { hidden = cabin number, safe = until when nobody hurts them, away = caught or out of the park, turn = counts up
--   each time they come back, whole = here since midnight and not caught yet, save = ways found and best time }
local state = {}

local look = RaycastParams.new()
look.FilterType = Enum.RaycastFilterType.Include
look.FilterDescendantsInstances = { solids:WaitForChild("Wall"), solids:WaitForChild("Tube") }

-- green water in the deep end
local water = workspace.Terrain
water.WaterColor = Color3.fromRGB(38, 62, 30)
water.WaterTransparency, water.WaterReflectance = 0.35, 0.5
water.WaterWaveSize, water.WaterWaveSpeed = 0.03, 3
water:FillBlock(CFrame.new(12, Layout.water - 2, 0), Vector3.new(48, 4, 56), Enum.Material.Water)
local bay = Layout.wave
water:FillBlock(CFrame.new(2, bay.water - 6, -152), Vector3.new(88, 12, 104), Enum.Material.Water) -- the wave pool
water:FillBlock(CFrame.new(Layout.ending.X, Layout.ending.Y - 3.3, -38), Vector3.new(24, 4, 84), Enum.Material.Water) -- the creek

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
		if part and not s.away then
			local v = part.AssemblyLinearVelocity
			local _, light = torch(player)
			table.insert(list, {
				player = player,
				at = part.Position,
				going = Vector3.new(v.X, 0, v.Z),
				moving = Vector3.new(v.X, 0, v.Z).Magnitude,
				up = v.Y,
				hidden = s.hidden and Layout.cabins[s.hidden],
				torch = light and light.Enabled,
				shine = Shop.worn(player, "Light").seen, -- some flashlights can be seen from further away
				safe = os.clock() < s.safe,
				look = if s.hidden or os.clock() - s.lookAt > 1 then 0 else s.look, -- which penguins they see
			})
		end
	end
	return list
end

function world.clear(a, b)
	return workspace:Raycast(a, b - a, look) == nil
end

-- The lights in the tunnel go out for a moment.
function world.blink()
	workspace:SetAttribute("Blink", workspace:GetServerTimeNow())
end

function world.blackout()
	workspace:SetAttribute("Blackout", workspace:GetServerTimeNow())
end

local night, soggy, chomps, flock, guard

local function place(player, at)
	local part = body(player)
	if part then
		part.AssemblyLinearVelocity = Vector3.zero
		player.Character:PivotTo(at)
	end
	return part
end

-- Back at the gate, ready to go.
local function startAgain(player)
	local s = state[player]
	if s then
		s.turn += 1
		s.hidden, s.away, s.safe = nil, false, os.clock() + Config.SafeSeconds
		for _, name in { "Hidden", "Away", "Back", "Ring", "Key" } do
			player:SetAttribute(name, nil)
		end
		local part = place(player, Layout.start * CFrame.new(math.random(-6, 6), 3.2, 0))
		if part then
			part.Anchored = false
		end
	end
end

local function everyoneAway()
	for _, s in state do
		if not s.away then
			return false
		end
	end
	return true
end

-- You are out of the game for a moment. Alone (or if everybody is out) the night starts over; otherwise you come back a little later.
local function goAway(player, seconds)
	local s, part = state[player], body(player)
	s.away = true
	player:SetAttribute("Away", true)
	part.Anchored = true
	local turn = s.turn
	task.delay(seconds, function()
		if state[player] ~= s or s.turn ~= turn then
			return -- a new night already started
		end
		if everyoneAway() then
			night:start()
			return
		end
		place(player, Layout.start * CFrame.new(0, 3.2, 0))
		player:SetAttribute("Back", workspace:GetServerTimeNow() + Config.Night.ReturnSeconds)
		task.wait(Config.Night.ReturnSeconds)
		if state[player] == s and s.turn == turn then
			startAgain(player)
		end
	end)
end

function world.catch(player, who)
	local s = state[player]
	if not s or s.away or not body(player) then
		return
	end
	local time = night:time()
	if s.whole then
		s.save.best = math.max(s.save.best, time)
	end
	s.whole = false
	Remotes.Caught:FireClient(player, who, time, s.save.best)
	goAway(player, Config.CatchSeconds)
end

-- This player found a way out!
function world.escape(player, way)
	local s = state[player]
	if not s or s.away or not body(player) then
		return
	end
	local new = not s.save.ways[way]
	s.save.ways[way] = true
	if s.whole then
		s.save.best = math.max(s.save.best, night:time())
	end
	local found, all = 0, 0
	for name in Config.Ways do
		all += 1
		found += if s.save.ways[name] then 1 else 0
	end
	Remotes.Escaped:FireClient(player, way, found, all, new)
	Wallet.earn(player, Config.Tickets.Way + (if new then Config.Tickets.NewWay else 0))
	task.spawn(Wallet.flush, player, s.save)
	goAway(player, Config.Night.EndingSeconds)
end

soggy = Hunter.new(workspace:WaitForChild("Soggy"), world, Random.new())
chomps = Croc.new(workspace:WaitForChild("Chomps"), world, Random.new())
flock = Flock.new(workspace:WaitForChild("Penguins"), world, Random.new())
guard = Guard.new(workspace:WaitForChild("Guard"), world, Random.new())

-- ---------- the night ----------
local function solid(name, on)
	local part = solids.Wall:WaitForChild(name)
	part.CanCollide, part.CanQuery = on, on
end

night = Night.new({
	midnight = function()
		solid("GateSolid", true)
		solid("GrateSolid", true)
		solid("ShutterEast", true)
		solid("ShutterWest", true)
		solid("HutSolid", true)
		Nav.cellar(false)
		Nav.gate(false)
		Nav.tunnel(false)
		soggy:reset()
		chomps:reset()
		flock:reset()
		guard:reset()
		for player, s in state do
			s.whole = true
			startAgain(player)
		end
	end,
	hour = function(hour)
		soggy.hour, chomps.hour = hour, hour
		if hour == 1 then
			solid("GateSolid", false)
			Nav.gate(true)
		elseif hour == 2 then
			solid("ShutterEast", false)
			solid("ShutterWest", false)
			Nav.tunnel(true)
		elseif hour == Config.Guard.WakeHour then
			solid("HutSolid", false)
			Nav.cellar(true)
		end
		for player, s in state do
			if not s.away and Config.Tickets.Hour[hour] then
				Wallet.earn(player, Config.Tickets.Hour[hour])
			end
		end
	end,
	waves = function(on)
		chomps.waves = on
		solid("GrateSolid", not on)
	end,
	dawn = function()
		for player in state do
			world.escape(player, "Dawn")
		end
		soggy:reset() -- in daylight he is only a statue
		chomps:reset()
		flock:reset()
		guard:reset()
		task.delay(Config.Night.EndingSeconds + 0.5, function()
			if night.running and night.over then
				night:start() -- somebody joined just now, or was not here: the next night begins anyway
			end
		end)
	end,
})

-- The mouth of the big crocodile swallows everything that comes close. Only with a swim ring you get through.
local function drain()
	local mouth = Layout.wave.mouth
	for player, s in state do
		local part = body(player)
		if part and not s.away and part.Position.Z < mouth.z - 1 and part.Position.X > mouth.x0 - 2 and part.Position.X < mouth.x1 + 2 then
			if player:GetAttribute("Ring") then
				world.escape(player, "Drain")
			else
				world.catch(player, "Drain")
			end
		end
	end
end

workspace:WaitForChild("RingSpot").RingPrompt.Triggered:Connect(function(player)
	local s = state[player]
	if s and not s.away then
		player:SetAttribute("Ring", true)
	end
end)

-- ---------- the staff basement ----------
-- Everybody gets their own key, so friends don't have to fight about it.
workspace:WaitForChild("KeySpot").KeyPrompt.Triggered:Connect(function(player)
	local s = state[player]
	if s and not s.away then
		player:SetAttribute("Key", true)
		guard:noise(Layout.cellar.key, 14, player)
	end
end)

local exit = workspace:WaitForChild("ExitSpot").ExitPrompt
exit.PromptButtonHoldBegan:Connect(function(player) -- the old lock makes a lot of noise
	if state[player] then
		guard:noise(Layout.cellar.exit, if player:GetAttribute("Key") then 95 else 40, player)
	end
end)
exit.Triggered:Connect(function(player)
	if player:GetAttribute("Key") then
		world.escape(player, "Staff")
	end
end)

-- The garbage truck beeps, and for a moment he can't hear much else. But he comes to find out what it is.
local climb = workspace:WaitForChild("DumpSpot").DumpPrompt
climb.Triggered:Connect(function(player)
	if climb.Enabled then
		world.escape(player, "Truck")
	end
end)
local function truck(time)
	local seconds = (time - Config.Truck.At) * Config.Night.HourSeconds
	local here = seconds > 0 and seconds < Config.Truck.Seconds
	if here and not guard.truck then
		guard:noise(Layout.cellar.dumpster - Vector3.new(7, 0, 0), 1000)
	end
	guard.truck = here
	climb.Enabled = here and seconds > Config.Truck.Arrive
end

-- ---------- hiding ----------
local function leave(player)
	local s, part = state[player], body(player)
	if s and s.hidden and not s.away and part then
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
		if not s or not part or s.hidden or s.away then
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
	local s, part = state[player], body(player)
	if s and part and not s.away and not s.hidden and os.clock() > s.safe then
		guard:noise(part.Position, Config.Guard.Click, player)
	end
end)

-- Every player's computer tells which penguins are on the screen: 1 is the first, 2 the second, 4 the third... added together.
Remotes.Look.OnServerEvent:Connect(function(player, look)
	local s = state[player]
	if s and type(look) == "number" and look >= 0 and look < 32 and look % 1 == 0 then
		s.look, s.lookAt = look, os.clock()
	end
end)

-- ---------- joining ----------
local function pickLight(player, light) -- the one they bought
	local kind, old = Shop.worn(player, "Light"), ReplicatedStorage.Flashlight.Handle.Light
	light.Color, light.Range, light.Brightness = kind.color, math.min(60, old.Range * kind.range), old.Brightness * kind.bright
end

local function giveTorch(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		if not character:IsDescendantOf(workspace) then
			character.AncestryChanged:Wait()
		end
		local tool = ReplicatedStorage.Flashlight:Clone()
		pickLight(player, tool.Handle.Light)
		tool.Parent = character -- a tool inside the character is held right away
		humanoid.WalkSpeed = Config.Player.Walk
	end
end

-- The first one here starts the night, as soon as the rest of the group has arrived.
local waiting = false
local function gather(player)
	if night.running or waiting then
		return
	end
	local party, since = Travel.party(player), os.clock()
	waiting = true
	while os.clock() - since < Config.Lobby.Gather do
		local here = 0
		for _ in state do
			here += 1
		end
		if here >= party or here == 0 then
			break
		end
		task.wait(0.2)
	end
	waiting = false
	if not night.running and next(state) then
		night:start()
	end
end

local function joined(player)
	player:SetAttribute("InPark", true)
	local s = { look = 0, lookAt = 0, safe = os.clock() + Config.SafeSeconds, turn = 0, away = false, whole = not night.running, save = { ways = {}, best = 0 } }
	state[player] = s
	task.spawn(function()
		local old = Saves.load(player)
		for way in old.ways do
			s.save.ways[way] = true
		end
		s.save.best = math.max(s.save.best, old.best)
		if state[player] == s then
			Wallet.open(player, old)
			local _, light = torch(player)
			if light then
				pickLight(player, light)
			end
		end
	end)
	local function ready(character)
		if state[player] == s then
			if s.hidden then
				s.hidden = nil
				player:SetAttribute("Hidden", nil)
			end
			player:SetAttribute("Ring", nil)
			player:SetAttribute("Key", nil)
			s.safe = os.clock() + Config.SafeSeconds
			giveTorch(player, character)
		end
	end
	player.CharacterAdded:Connect(ready)
	if player.Character then
		ready(player.Character)
	end
	gather(player)
	if night.running and s.turn == 0 then -- the night had already begun
		startAgain(player)
	end
end

-- In the lobby a sign shows each player how far they came.
local function visiting(player)
	local save = Saves.load(player)
	local found, all = 0, 0
	for name in Config.Ways do
		all += 1
		found += if save.ways[name] then 1 else 0
	end
	player:SetAttribute("Best", save.best)
	player:SetAttribute("Found", found)
	player:SetAttribute("Ways", all)
	if player.Parent then
		Wallet.open(player, save)
	end
end

local function everybody(f)
	Players.PlayerAdded:Connect(f)
	for _, player in Players:GetPlayers() do
		task.spawn(f, player)
	end
end

if Travel.inPark() then
	workspace:SetAttribute("Place", "Park")
	workspace.Start.Enabled = true
	workspace.Lobby:Destroy()
	everybody(joined)
	Remotes.Home.OnServerEvent:Connect(function(player)
		Wallet.flush(player, state[player] and state[player].save) -- first save, so the lobby knows about the new tickets
		Travel.home(player)
	end)
else
	workspace:SetAttribute("Place", "Lobby")
	everybody(visiting)
	Lobby.open(function(group)
		if Travel.works() then
			for _, player in group do
				if player.Parent then
					Wallet.flush(player)
				end
			end
			return Travel.go(group)
		end
		workspace.Start.Enabled = true
		for _, player in group do
			if player.Parent then
				player.RespawnLocation = workspace.Start
				task.spawn(joined, player)
			end
		end
		return true
	end)
end

Players.PlayerRemoving:Connect(function(player)
	local s = state[player]
	if not s then
		Wallet.close(player) -- they only were in the lobby
		return
	end
	state[player] = nil
	if next(state) == nil then
		night:stop()
	elseif everyoneAway() then
		night:start()
	end
	Wallet.close(player, s.save)
end)
game:BindToClose(Wallet.finish)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	night:update()
	if night.running and not night.over then
		soggy:update(dt)
		chomps:update(dt)
		flock:update(dt, night:time())
		guard:update(dt, night:time())
		truck(night:time())
		drain()
	end
end)
