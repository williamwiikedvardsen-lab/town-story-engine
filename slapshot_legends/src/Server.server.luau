-- Runs the match: teams, bots, score, powers, spins and saving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local DataStoreService = game:GetService("DataStoreService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Spins = require(Shared.Spins)
local Sim = require(Shared.Sim)
local Remotes = ReplicatedStorage.Remotes
local State = ReplicatedStorage.State
local PuckState = workspace.PuckState
local Gear = require(Shared.Gear)
local Commentator = require(Shared.Commentator)
local TextService = game:GetService("TextService")
local Teams = game:GetService("Teams")

PhysicsService:RegisterCollisionGroup("Skaters")
PhysicsService:CollisionGroupSetCollidable("Skaters", "Skaters", false)

local models = {} -- id -> character model
local owners = {} -- id -> Player
local profiles = {} -- Player -> saved data
local botCount = 0
local names = {} -- Player -> the name they picked, checked by Roblox

local function nameOf(player)
	return names[player] or player.DisplayName
end
local voice = Commentator.new(Config, math.random, function(text, big)
	for _, player in owners do -- only the players on the ice hear it
		Remotes.Fx:FireClient(player, "Say", text, big)
	end
end)

local function push(model, v)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	task.spawn(function()
		for i = 1, 10 do
			if not root.Parent then
				return
			end
			local k = 1 - i / 11
			root.AssemblyLinearVelocity = Vector3.new(v.X * k, root.AssemblyLinearVelocity.Y, v.Z * k)
			RunService.Heartbeat:Wait()
		end
	end)
end

local sim
sim = Sim.new(Config, {
	impulse = function(e, vx, vz)
		local v = Vector3.new(vx, 0, vz)
		if owners[e.id] then
			Remotes.Fx:FireClient(owners[e.id], "Impulse", v)
		else
			push(models[e.id], v)
		end
	end,
	event = function(name, d)
		voice:event(name, d)
		local e = d.ent
		local at = if e then Vector3.new(e.x, 0, e.z) else Vector3.new(sim.puck.x, 0, sim.puck.z)
		if name == "Power" then
			local player = owners[e.id]
			if player then
				player:SetAttribute("PowerReadyAt", workspace:GetServerTimeNow() + Config.STYLES[d.style].cooldown)
			end
			if d.style == "Wall" then
				local wall = Instance.new("Part")
				wall.Name = "IceWall"
				wall.Anchored = true
				wall.Material = Enum.Material.Ice
				wall.Color = Color3.fromRGB(150, 225, 255)
				wall.Transparency = 0.25
				wall.Size = Vector3.new(16, 8, 1)
				wall.CFrame = CFrame.lookAt(at + Vector3.new(e.fx * 8, 4, e.fz * 8), at + Vector3.new(e.fx * 20, 4, e.fz * 20))
				wall.Parent = workspace
				task.delay(3, wall.Destroy, wall)
			elseif d.style == "BlackHole" then
				local h = sim.holes[#sim.holes]
				at = Vector3.new(h.x, 0, h.z)
			end
		end
		Remotes.Fx:FireAllClients(name, at, d.style or d.cannon, e and e.team, models[e and e.id])
	end,
}, math.random)

-- ---------------------------------------------------------------- saving
local store
pcall(function()
	store = DataStoreService:GetDataStore("SlapshotLegends_v1")
end)

local function save(player)
	local data = profiles[player]
	if store and data and data.canSave then
		local copy = table.clone(data)
		copy.canSave = nil
		local ok, err = pcall(store.SetAsync, store, "p" .. player.UserId, copy)
		if not ok then
			warn("Could not save", player.Name, err)
		end
	end
end

local function sendProfile(player)
	local d = profiles[player]
	if d then
		Remotes.Profile:FireClient(player, { spins = d.spins, style = d.style, stored = d.stored, pity = d.pity, name = d.name })
	end
end

local function load(player)
	local data = { spins = Config.START_SPINS, style = "Flash", pity = 0, goals = 0, wins = 0, day = 0, canSave = false }
	if store then
		local ok, saved = pcall(store.GetAsync, store, "p" .. player.UserId)
		data.canSave = ok -- if loading failed we never overwrite the old save
		if ok and type(saved) == "table" then
			for k, v in saved do
				data[k] = v
			end
		end
	end
	if not Config.STYLES[data.style] then
		data.style = "Flash"
	end
	if data.stored and not Config.STYLES[data.stored] then
		data.stored = nil
	end
	local today = os.time() // 86400
	if data.day ~= today then
		if data.day ~= 0 then
			data.spins += 1 -- daily gift
		end
		data.day = today
	end
	return data
end

-- Everybody can see and hear these names, so Roblox's own text filter has to say yes first.
-- Returns the name, or nil and what is wrong with it.
local function checkName(player, wanted)
	if type(wanted) ~= "string" or #wanted > 100 or not utf8.len(wanted) then
		return nil, "Try another name"
	end
	local clean = ""
	for _, c in utf8.codes(wanted) do -- only letters and spaces
		if c == 32 or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 192 and c <= 591 and c ~= 215 and c ~= 247) then
			clean ..= utf8.char(c)
		end
	end
	clean = clean:gsub("%s+", " "):match("^%s*(.-)%s*$")
	local length = utf8.len(clean)
	if length < 2 then
		return nil, "Use at least 2 letters"
	elseif length > Config.NAME_MAX then
		return nil, `Use {Config.NAME_MAX} letters or less`
	end
	local ok, allowed = pcall(function()
		return TextService:FilterStringAsync(clean, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return nil, "Could not check the name. Try again!"
	elseif allowed ~= clean then
		return nil, "That name is not allowed. Try another!"
	end
	return clean
end

local topScorers -- filled in further down
local function useName(player, name)
	names[player] = name
	local e = sim.ents["p" .. player.UserId]
	if e then
		e.name = nameOf(player)
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = nameOf(player)
	end
	topScorers()
end

local busy = {}
Remotes.Menu.OnServerInvoke = function(player, what, value)
	local d = profiles[player]
	if not d or busy[player] then
		return nil
	end
	busy[player] = true
	if what == "Name" then
		local name, problem = checkName(player, value)
		if name and player.Parent then
			d.name = name
			useName(player, name)
		end
		task.wait(0.4)
		busy[player] = nil
		return { name = name, problem = problem }
	end
	task.delay(0.4, function()
		busy[player] = nil
	end)
	if what == "Spin" and d.spins > 0 then
		d.spins -= 1
		d.style = Spins.roll(Config, d, math.random)
	elseif what == "Swap" then
		d.style, d.stored = d.stored or "Flash", d.style
	else
		return nil
	end
	local e = sim.ents["p" .. player.UserId]
	if e then
		e.style = d.style
	end
	player:SetAttribute("Style", d.style)
	return { spins = d.spins, style = d.style, stored = d.stored, pity = d.pity }
end

-- ---------------------------------------------------------------- skaters
local function spot(e)
	local d = if e.team == 1 then -1 else 1
	if e.goalie then
		return d * 77, 0
	end
	return d * (if e.lane == 0 then 9 else 20), e.lane * 22
end

local function place(e)
	local model = models[e.id]
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if root then
		local x, z = spot(e)
		local at = Vector3.new(x, 3.2, z)
		model:PivotTo(CFrame.lookAt(at, at + Vector3.new(if e.team == 1 then 1 else -1, 0, 0)))
		root.AssemblyLinearVelocity = Vector3.zero
		e.x, e.z = x, z
	end
end

local function dress(model, e, number)
	for _, o in model:GetDescendants() do
		if o:IsA("BasePart") then
			o.CollisionGroup = "Skaters"
		end
	end
	Gear.apply(model, e.team, number, { helmet = e.bot, goalie = e.goalie })
end

local function giveStick(model, kind)
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if root and not model:FindFirstChild("Stick") then
		local stick = ServerStorage[kind or "Stick"]:Clone()
		stick.Name = "Stick"
		for _, p in stick:GetChildren() do
			p.CFrame = root.CFrame * p.CFrame
			p.Anchored = false
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, p
			w.Parent = p
		end
		stick.Parent = model
	end
end

local function freeLane(team)
	local used = {}
	for _, e in sim.ents do
		if e.team == team and not e.goalie then
			used[e.lane] = true
		end
	end
	for _, lane in { 0, -1, 1 } do
		if not used[lane] then
			return lane
		end
	end
	return 0
end

local function addBot(team, goalie)
	botCount += 1
	local id = "bot" .. botCount
	local model = ServerStorage.Skater:Clone()
	model.Name = if goalie then "Goalie" else "Bot " .. botCount
	local style = Spins.roll(Config, { pity = 0 }, math.random)
	local name = if goalie then Config.GOALIE_NAMES[team] else nil
	if not name then -- a bot name nobody has right now
		local free = table.clone(Config.BOT_NAMES)
		for _, o in sim.ents do
			local i = table.find(free, o.name)
			if i then
				table.remove(free, i)
			end
		end
		name = free[math.random(#free)]
	end
	local e = sim:add(id, team, { bot = true, goalie = goalie, lane = if goalie then 0 else freeLane(team), style = style, name = name })
	dress(model, e, if goalie then 1 else 10 + botCount * 7 % 89)
	models[id] = model
	place(e)
	model.Parent = workspace.Bots
	giveStick(model, if goalie then "GoalieStick" else "Stick")
	local root = model.HumanoidRootPart
	root:SetNetworkOwner(nil)
	-- a hard hit should slide you, not make you fall over
	for _, s in { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll } do
		model.Humanoid:SetStateEnabled(s, false)
	end
	if goalie then
		model.Humanoid.AutoRotate = false
		local a = Instance.new("Attachment")
		a.Parent = root
		local align = Instance.new("AlignOrientation")
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.Attachment0 = a
		align.RigidityEnabled = true
		align.CFrame = root.CFrame.Rotation
		align.Parent = root
	end
	return e
end

local function removeEnt(id)
	sim:remove(id)
	if models[id] and not owners[id] then
		models[id]:Destroy()
	end
	models[id], owners[id] = nil, nil
end

local function count(team, bots)
	local n = 0
	for _, e in sim.ents do
		if e.team == team and not e.goalie and e.bot == bots then
			n += 1
		end
	end
	return n
end

local function fillBots()
	for team = 1, 2 do
		local want = math.max(0, Config.TEAM_SIZE - count(team, false))
		while count(team, true) > want do
			for id, e in sim.ents do
				if e.team == team and e.bot and not e.goalie then
					removeEnt(id)
					break
				end
			end
		end
		while count(team, true) < want do
			addBot(team, false)
		end
	end
end

local function humans()
	return count(1, false) + count(2, false)
end

-- The boards in the stadium and in the lobby
local boards = { Red = {}, Blue = {}, Time = {} }
for _, o in workspace.Arena:GetDescendants() do
	if o:IsA("TextLabel") and boards[o.Name] then
		table.insert(boards[o.Name], o)
	end
end
local function board(name, value)
	for _, l in boards[name] do
		l.Text = value
	end
end
function topScorers()
	local list = {}
	for player, d in profiles do
		table.insert(list, { name = nameOf(player), goals = d.goals })
	end
	table.sort(list, function(a, b)
		return a.goals > b.goals
	end)
	for _, o in workspace.Lobby.TopScorers:GetDescendants() do
		local i = o:IsA("TextLabel") and tonumber(o.Name:match("^Row(%d)$"))
		if i then
			o.Text = if list[i] then `{i}.  {list[i].name}   {list[i].goals}` else `{i}.  ---`
		end
	end
end

local function suitUp(player, e)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	models[e.id] = character
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	humanoid.Sit = false
	humanoid.DisplayName = nameOf(player)
	dress(character, e, player.UserId % 98 + 2)
	giveStick(character)
	place(e)
	return true
end

-- From the lobby onto the ice. wanted = 1, 2 or 0 (any team)
local function enter(player, wanted)
	local data = profiles[player]
	if not data or player:GetAttribute("InMatch") or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local a, b = count(1, false), count(2, false)
	local team = if a <= b then 1 else 2
	if (wanted == 1 or wanted == 2) and count(wanted, false) < Config.TEAM_SIZE and count(wanted, false) <= count(3 - wanted, false) then
		team = wanted
	end
	if count(team, false) >= Config.TEAM_SIZE then
		Remotes.Fx:FireClient(player, "Notice", "The match is full. Try again soon!")
		return
	end
	local id = "p" .. player.UserId
	-- a bot leaves first so there is a free starting place
	for botId, e in sim.ents do
		if e.team == team and e.bot and not e.goalie then
			removeEnt(botId)
			break
		end
	end
	owners[id] = player
	local e = sim:add(id, team, { name = nameOf(player), style = data.style, lane = freeLane(team), absent = true })
	player:SetAttribute("Team", team)
	player:SetAttribute("PowerReadyAt", 0)
	player:SetAttribute("InMatch", true)
	player.Team = Teams:FindFirstChild(if team == 1 then "Red" else "Blue")
	suitUp(player, e)
	fillBots()
end

local function leave(player)
	if not player:GetAttribute("InMatch") then
		return
	end
	player:SetAttribute("InMatch", false)
	player.Team = nil
	removeEnt("p" .. player.UserId)
	fillBots()
	player:LoadCharacter() -- back to the lobby in your own clothes
end

local function join(player)
	if profiles[player] then
		return
	end
	local data = load(player)
	if not player.Parent then
		return
	end
	profiles[player] = data
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, n in { "Goals", "Wins" } do
		local v = Instance.new("IntValue")
		v.Name, v.Value = n, data[n:lower()]
		v.Parent = stats
	end
	stats.Parent = player
	player:SetAttribute("InMatch", false)
	player:SetAttribute("Style", data.style)
	player:SetAttribute("PowerReadyAt", 0)
	player.CharacterAdded:Connect(function(character)
		-- somebody who resets during a match comes straight back onto the ice
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Humanoid", 10)
		task.wait(0.3)
		local e = sim.ents["p" .. player.UserId]
		if e and player.Character == character then
			suitUp(player, e)
		end
	end)
	player.CharacterAppearanceLoaded:Connect(function(character)
		local e = sim.ents["p" .. player.UserId]
		if e and models[e.id] == character then
			dress(character, e, player.UserId % 98 + 2)
		end
	end)
	sendProfile(player)
	topScorers()
	if data.name then -- the rules can change, so an old name is checked again
		local name = checkName(player, data.name)
		if name and player.Parent and not names[player] then
			useName(player, name)
		end
	end
end

-- stand on a pad by the stadium gate to play
local padTime = {}
for i = 1, 3 do
	local pad = workspace.Lobby["Pad" .. i]
	pad.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if player and os.clock() - (padTime[player] or 0) > 2 then
			padTime[player] = os.clock()
			enter(player, pad:GetAttribute("Team"))
		end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player], busy[player], padTime[player] = nil, nil, nil
	removeEnt("p" .. player.UserId)
	fillBots()
	topScorers()
end)

Remotes.Action.OnServerEvent:Connect(function(player, what, ax, az)
	if what == "Ready" then
		sendProfile(player)
	elseif what == "Play" then
		enter(player, 0)
	elseif what == "Leave" then
		leave(player)
	end
	local id = "p" .. player.UserId
	local e = sim.ents[id]
	if not e then
		return
	end
	if what == "Charge" then
		if sim:canAct(e) then
			e.charging = sim.time
		end
	elseif what == "Shoot" then
		if type(ax) == "number" and type(az) == "number" and math.abs(ax) < 1e4 and math.abs(az) < 1e4 then
			local charge = if e.charging then (sim.time - e.charging) / Config.CHARGE_TIME else 0
			e.charging = nil
			sim:shoot(id, ax, az, charge)
		end
	elseif what == "Pass" then
		sim:pass(id)
	elseif what == "Check" then
		-- one button: dribble with the puck, check without it
		if sim.puck.carrier == e then
			sim:dribble(id)
		else
			sim:check(id)
		end
	elseif what == "Power" then
		sim:power(id)
	end
end)

-- ---------------------------------------------------------------- every frame
local scored = nil
local sent = 0
RunService.Heartbeat:Connect(function(dt)
	for id, e in sim.ents do
		local model = models[id]
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		local alive = root ~= nil and humanoid ~= nil and humanoid.Health > 0
		if not alive and sim.puck.carrier == e then
			sim:drop(e, 0, 0)
		end
		e.absent = not alive
		if alive then
			e.x, e.z = root.Position.X, root.Position.Z
			if not e.bot then
				local look = root.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude > 0.01 then
					e.fx, e.fz = flat.Unit.X, flat.Unit.Z
				end
				local v = humanoid.MoveDirection
				e.mx, e.mz = v.X, v.Z
			elseif not e.goalie and math.abs(e.mx) + math.abs(e.mz) > 0.1 then
				local flat = Vector3.new(e.mx, 0, e.mz).Unit
				e.fx, e.fz = flat.X, flat.Z
			end
		end
	end
	local goal = sim:step(math.min(dt, 0.1))
	voice:step(sim)
	if goal then
		sim.frozen = true
		scored = goal
	end
	for id, e in sim.ents do
		local humanoid = models[id] and models[id]:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local speed = sim:speedOf(e)
			if humanoid.WalkSpeed ~= speed then
				humanoid.WalkSpeed = speed
			end
			if e.bot then
				humanoid:Move(Vector3.new(e.mx, 0, e.mz))
			end
			local ghost = e.phantom > sim.time
			if models[id]:GetAttribute("Ghost") ~= ghost then
				models[id]:SetAttribute("Ghost", ghost)
			end
		end
	end
	sent += dt
	if sent > 1 / 30 then
		sent = 0
		local p = sim.puck
		PuckState:SetAttribute("P", Vector3.new(p.x, 0.5, p.z))
		PuckState:SetAttribute("V", if sim.frozen then Vector3.zero else Vector3.new(p.vx, 0, p.vz))
		PuckState.Carrier.Value = p.carrier and models[p.carrier.id] or nil
	end
end)

-- ---------------------------------------------------------------- the match
local function say(message, sub)
	State:SetAttribute("Message", message)
	State:SetAttribute("Sub", sub or "")
end

local function showTime(t)
	t = math.max(0, math.ceil(t))
	if State:GetAttribute("Time") ~= t then
		State:SetAttribute("Time", t)
		board("Time", string.format("%d:%02d", t // 60, t % 60))
	end
end

local function faceoff()
	sim:reset()
	voice:faceoff()
	sim.frozen = true
	for _, e in sim.ents do
		place(e)
	end
	for i = 3, 1, -1 do
		say(tostring(i), "GET READY")
		task.wait(1)
	end
	scored = nil
	sim.frozen = false
	say("GO!")
	task.delay(1, function()
		if State:GetAttribute("Message") == "GO!" then
			say("")
		end
	end)
end

local score = { 0, 0 }
local function showScore()
	State:SetAttribute("Red", score[1])
	State:SetAttribute("Blue", score[2])
	board("Red", tostring(score[1]))
	board("Blue", tostring(score[2]))
end

local function goalScored()
	local team = scored
	scored = nil
	score[team] += 1
	showScore()
	local e = sim.puck.lastHit
	voice:goal(team, e, sim.puck.z, score[1], score[2])
	local name = "OWN GOAL!"
	if e and e.team == team then
		local player = owners[e.id]
		name = "Scored by " .. (e.name or "?")
		if player and profiles[player] then
			profiles[player].goals += 1
			player.leaderstats.Goals.Value += 1
			topScorers()
		end
	end
	Remotes.Fx:FireAllClients("Goal", Vector3.new(if team == 1 then Config.GOAL_X else -Config.GOAL_X, 0, 0), nil, team)
	say(Config.TEAM_NAMES[team] .. " SCORES!", name)
	task.wait(3)
end

local function period(seconds, golden)
	local left = seconds
	faceoff()
	while left > 0 do
		left -= task.wait()
		showTime(left)
		if humans() == 0 then
			break
		end
		if scored then
			goalScored()
			if golden then
				return
			end
			if left > 0 then
				faceoff()
			end
		end
	end
	sim.frozen = true
end

for team = 1, 2 do
	addBot(team, true)
end
fillBots()
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end

task.spawn(function()
	while true do
		task.wait(120)
		for player in profiles do
			task.spawn(save, player)
		end
	end
end)
game:BindToClose(function()
	local left = 0
	for player in profiles do
		left += 1
		task.spawn(function()
			save(player)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end)

while true do
	-- wait for somebody to walk onto the ice
	sim.frozen = true
	score = { 0, 0 }
	showScore()
	showTime(Config.MATCH_SECONDS)
	say("")
	State:SetAttribute("Phase", "Waiting")
	while humans() == 0 do
		task.wait(0.25)
	end
	for i = Config.WAIT_SECONDS, 1, -1 do
		say("WARM UP", `Match starts in {i}`)
		State:SetAttribute("Waiting", i)
		task.wait(1)
		if humans() == 0 then
			break
		end
	end
	State:SetAttribute("Waiting", 0)
	if humans() == 0 then
		continue
	end
	State:SetAttribute("Phase", "Playing")
	voice:start()
	period(Config.MATCH_SECONDS, false)
	if score[1] == score[2] and humans() > 0 then
		say("OVERTIME!", "Next goal wins")
		voice:overtime()
		task.wait(2.5)
		period(Config.OVERTIME_SECONDS, true)
	end
	sim.frozen = true
	if humans() == 0 then
		continue
	end
	State:SetAttribute("Phase", "Over")
	voice:over(score[1], score[2])
	if score[1] == score[2] then
		say("IT'S A TIE!", "Back to the lobby...")
	else
		local winner = if score[1] > score[2] then 1 else 2
		say(Config.TEAM_NAMES[winner] .. " WINS!", "Winners get +1 spin")
		for id, e in sim.ents do
			local player = owners[id]
			if player and e.team == winner and profiles[player] then
				profiles[player].wins += 1
				profiles[player].spins += 1
				player.leaderstats.Wins.Value += 1
				sendProfile(player)
			end
		end
	end
	task.wait(6)
	for _, player in Players:GetPlayers() do
		task.spawn(leave, player)
	end
end
