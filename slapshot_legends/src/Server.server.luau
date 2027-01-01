-- Runs the match: teams, bots, score, powers, spins and saving.
-- The server decides everything on the ice. It sends the match to all devices 30 times a second,
-- and every device draws the skaters itself (see Client and Rig).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Spins = require(Shared.Spins)
local Progress = require(Shared.Progress)
local Games = require(Shared.Games)
local Sim = require(Shared.Sim)
local Remotes = ReplicatedStorage.Remotes
local Town = workspace:WaitForChild("Lobby")
local State = ReplicatedStorage.State
local Roster = workspace.Roster -- who is on the ice; every device builds its skaters from this
local Net = require(Shared.Net)
local Commentator = require(Shared.Commentator)
local Crews = require(Shared.Crews)
local Logos = require(Shared.Logos)
local TextService = game:GetService("TextService")
local Teams = game:GetService("Teams")

local cards = {} -- id -> Configuration in the roster
local slots = {} -- 1..30 -> id
local owners = {} -- id -> Player
local profiles = {} -- Player -> saved data
local jerseys = 0
local names = {} -- Player -> the name they picked, checked by Roblox

local function nameOf(player)
	return names[player] or player.DisplayName
end
local voice = Commentator.new(Config, math.random, function(text, big)
	for _, player in owners do -- only the players on the ice hear it
		Remotes.Fx:FireClient(player, "Say", text, big)
	end
end)

local track -- filled in further down: counts for the daily quests
local learn -- filled in further down: XP for the style you use
local stars = {} -- skater -> what they did in this match, for the player of the match
local function star(e, what)
	if e and not e.goalie then
		stars[e] = stars[e] or { goal = 0, assist = 0, tackle = 0, fooled = 0 }
		stars[e][what] += 1
	end
end
local sim
sim = Sim.new(Config, {
	event = function(name, d)
		voice:event(name, d)
		if not sim.dead then
			if name == "Hit" and d.by then
				track(owners[d.by.id], "tackle")
				star(d.by, "tackle")
			elseif name == "Fooled" then
				star(d.ent, "fooled")
			elseif d.ent and (name == "Pass" or name == "Flick" or name == "Power") then
				track(owners[d.ent.id], name:lower())
				if name == "Power" then
					learn(owners[d.ent.id], "power")
				end
			end
		end
		local e = d.ent
		local at = if e and name ~= "Post" then Vector3.new(e.x, 0, e.z) else Vector3.new(sim.puck.x, sim.puck.y, sim.puck.z)
		if name == "Power" then
			local player = owners[e.id]
			if player then
				player:SetAttribute("PowerReadyAt", workspace:GetServerTimeNow() + e.powerAt - sim.time)
			end
			if d.style == "Wall" then
				local fx, fz = math.cos(e.a), math.sin(e.a)
				local k = Sim.strength(Config, e.level)
				local wall = Instance.new("Part")
				wall.Name = "IceWall"
				wall.Anchored = true
				wall.Material = Enum.Material.Ice
				wall.Color = Color3.fromRGB(150, 225, 255)
				wall.Transparency = 0.25
				wall.Size = Vector3.new(16 * k, 8, 1)
				wall.CFrame = CFrame.lookAt(at + Vector3.new(fx * 8, 4, fz * 8), at + Vector3.new(fx * 20, 4, fz * 20))
				wall.Parent = workspace
				task.delay(3 * k, wall.Destroy, wall)
			elseif d.style == "BlackHole" then
				local h = sim.holes[#sim.holes]
				at = Vector3.new(h.x, 0, h.z)
			end
		end
		if name ~= "Take" and name ~= "Miss" then
			Remotes.Fx:FireAllClients(name, at, d.style or d.cannon or d.lift and "Lift", e and e.team, e and e.slot or 0)
		end
	end,
}, math.random)

-- ---------------------------------------------------------------- saving
local store
pcall(function()
	store = DataStoreService:GetDataStore("SlapshotLegends_v1")
end)

local function save(player) -- returns true when it is really saved
	local data = profiles[player]
	if store and data and data.canSave then
		local copy = table.clone(data)
		copy.canSave = nil
		local ok, err = pcall(store.SetAsync, store, "p" .. player.UserId, copy)
		if not ok then
			warn("Could not save", player.Name, err)
		end
		return ok
	end
	return false
end

-- teams are saved in their own place, because all the friends share them
local function copy(t)
	local new = {}
	for k, v in t do
		new[k] = if type(v) == "table" then copy(v) else v
	end
	return new
end
local memory = {} -- in Studio without saving, teams work until you press Stop
local function updateCrew(id, change)
	if store then
		local ok, record = pcall(store.UpdateAsync, store, "team_" .. id, change)
		if ok then
			return true, record
		end
		warn("Could not save the team", record)
	end
	if not RunService:IsStudio() then
		return false
	end
	local record = change(memory[id] and copy(memory[id]))
	if record then
		memory[id] = copy(record)
	end
	return true, record
end
local crews -- filled in further down

local function pack(d, player)
	return {
		styleXp = d.styleXp, crew = crews:public(player),
		free = d.free, style = d.style, stored = d.stored, pity = d.pity, name = d.name, coins = d.coins, points = d.points,
		owned = d.owned, gear = d.gear, quests = d.quests, bestRace = d.bestRace, bestTarget = d.bestTarget, arcade = d.arcade,
	}
end
local function sendProfile(player)
	local d = profiles[player]
	if d then
		Remotes.Profile:FireClient(player, pack(d, player))
	end
end
local function today()
	return Progress.today(os.time())
end

-- a small message that slides in on one player's screen
local function toast(player, text, kind)
	Remotes.Fx:FireClient(player, "Toast", text, kind)
end
function track(player, what, n)
	local d = player and profiles[player]
	if d then
		Progress.daily(Config, d, today(), math.random)
		local done = Progress.count(Config, d, what, n)
		if done then
			toast(player, "QUEST DONE! " .. done, "Quest")
			sendProfile(player)
		end
	end
end

-- your card on the ice shows your style and its level
local function showLevel(player)
	local d, e = profiles[player], sim.ents["p" .. player.UserId]
	if not d then
		return
	end
	player:SetAttribute("Style", d.style)
	if e then
		e.style, e.level = d.style, Progress.styleLevel(Config, d)
		cards[e.id]:SetAttribute("Style", e.style)
		cards[e.id]:SetAttribute("Level", e.level)
	end
end
function learn(player, what)
	local d = player and profiles[player]
	if d then
		local level = Progress.addXp(Config, d, Config.STYLE_XP[what])
		if level then
			toast(player, `{Config.STYLES[d.style].name:upper()} IS LEVEL {level}! More power, shorter wait.`, "Rank")
			showLevel(player)
		end
		sendProfile(player)
	end
end

-- ---------------------------------------------------------------- coins for Robux
local isLimited
-- Roblox calls this after somebody paid, and again later until we answer "granted".
-- We only say that when the coins are saved, so paid coins can never get lost.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local wait_ = 0
	while player and player.Parent and not profiles[player] and wait_ < 15 do -- still loading
		wait_ += task.wait(0.5)
	end
	local d = player and profiles[player]
	if not d or not (d.canSave or RunService:IsStudio()) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local coins = Progress.receipt(Config, d, receipt.ProductId, receipt.PurchaseId)
	if not coins then
		warn("This product is not in Config.COIN_PACKS:", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if coins > 0 then
		toast(player, `THANK YOU! +{coins} coins`, "Coins")
		sendProfile(player)
	end
	if d.canSave and not save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
-- In some countries nobody may use Robux for random things. Then that player cannot buy coins,
-- but can still earn coins and spin. If Roblox does not answer we say no, to be safe.
local limited = setmetatable({}, { __mode = "k" })
function isLimited(player)
	if limited[player] == nil then
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if not ok or type(policy) ~= "table" then
			return true
		end
		limited[player] = policy.ArePaidRandomItemsRestricted ~= false
	end
	return limited[player]
end
local function buyCoins(player, i)
	local d, pack = profiles[player], type(i) == "number" and Config.COIN_PACKS[i]
	if not d or not pack or pack.id == 0 then
		return
	elseif not (d.canSave or RunService:IsStudio()) then -- never take money when we cannot save what you get
		toast(player, "The shop is closed right now. Try again later!", "Bad")
		return
	end
	if isLimited(player) then
		toast(player, "Coins cannot be bought in your country. You can still earn them!", "Bad")
		return
	end
	MarketplaceService:PromptProductPurchase(player, pack.id)
end

-- the rank over your head in the town, and in the list of players
local function showRank(player)
	local d = profiles[player]
	if not d then
		return
	end
	local _, rank = Progress.rank(Config, d.points)
	local stats = player:FindFirstChild("leaderstats")
	if stats and stats:FindFirstChild("Rank") then
		stats.Rank.Value = rank.name
	end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("RankTag")
		if not tag then
			tag = Instance.new("BillboardGui")
			tag.Name, tag.Size, tag.StudsOffsetWorldSpace, tag.MaxDistance = "RankTag", UDim2.fromOffset(140, 24), Vector3.new(0, 3.1, 0), 90
			local t = Instance.new("TextLabel")
			t.Name, t.Size, t.BackgroundTransparency, t.TextSize = "Text", UDim2.fromScale(1, 1), 1, 22
			t.FontFace, t.TextStrokeTransparency = Font.new("rbxasset://fonts/families/Bangers.json"), 0.1
			t.Parent = tag
			tag.Parent = head
		end
		tag:FindFirstChild("Text").Text = rank.name:upper()
		tag:FindFirstChild("Text").TextColor3 = Color3.fromRGB(rank.color[1], rank.color[2], rank.color[3])
	end
end
-- coins and rank points after a goal or a match
local function reward(player, coins, points, text, kind)
	local d = profiles[player]
	if not d then
		return
	end
	d.coins += coins
	local up = Progress.points(Config, d, points)
	local parts = {}
	if coins > 0 then
		table.insert(parts, `+{coins} coins`)
	end
	if points ~= 0 then
		table.insert(parts, `{if points > 0 then "+" else ""}{points} rank points`)
	end
	toast(player, text .. "  " .. table.concat(parts, ", "), kind or "Coins")
	if up then
		local _, rank = Progress.rank(Config, d.points)
		toast(player, `RANK UP! You are {rank.name} now!`, "Rank")
	end
	showRank(player)
	sendProfile(player)
end

local function load(player)
	local data = { coins = Config.START_COINS, free = Config.FREE_SPINS, style = "Flash", pity = 0, goals = 0, wins = 0, day = 0, canSave = false }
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
	local today = Progress.today(os.time())
	if data.day ~= today then
		if data.day ~= 0 then
			data.coins = (tonumber(data.coins) or 0) + Config.DAILY_COINS -- daily gift
		end
		data.day = today
	end
	Progress.fix(Config, data, today, math.random)
	return data
end

-- Everybody can see and hear these names, so Roblox's own text filter has to say yes first.
-- Returns the name, or nil and what is wrong with it.
local function checkName(player, wanted, most)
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
	elseif length > (most or Config.NAME_MAX) then
		return nil, `Use {most or Config.NAME_MAX} letters or less`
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
		cards[e.id]:SetAttribute("Name", e.name)
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = nameOf(player)
	end
	topScorers()
end

-- ---------------------------------------------------------------- teams with your friends
local showSides -- filled in further down
crews = Crews.new(Config, {
	profile = function(player)
		return profiles[player]
	end,
	check = function(player, text)
		return checkName(player, text, Config.TEAM_NAME_MAX)
	end,
	read = function(id)
		if store then
			local ok, record = pcall(store.GetAsync, store, "team_" .. id)
			if ok then
				return true, record
			end
		end
		return RunService:IsStudio() and memory[id] ~= nil, memory[id] and copy(memory[id])
	end,
	update = updateCrew,
	id = function(player)
		return player.UserId
	end,
	username = function(player)
		return player.Name
	end,
	nameOf = nameOf,
	playing = function(player)
		return player:GetAttribute("InMatch") == true
	end,
	changed = function(player)
		local d = profiles[player]
		player:SetAttribute("Crew", if d and d.crew then d.crew else "")
		sendProfile(player)
		showSides()
	end,
	invite = function(player, crew, from, id)
		Remotes.Fx:FireClient(player, "Invite", { id = id, name = crew.name, logo = crew.logo, a = crew.a, b = crew.b, from = from })
	end,
	clock = os.clock,
	newId = function(player)
		return `{player.UserId}_{os.time()}`
	end,
})
-- which team red and blue play as. Everybody on that side wears the logo.
local sideIds = {}
function showSides()
	for side = 1, 2 do
		local ids = {}
		for id, e in sim.ents do
			local player = owners[id]
			if player and e.team == side then
				table.insert(ids, crews:of(player) and profiles[player].crew or false)
			end
		end
		local crew, id = crews:side(ids, sideIds[side])
		sideIds[side] = id
		voice.teams[side] = crew and crew.name
		local text = Logos.write(crew)
		if State:GetAttribute("Crew" .. side) ~= text then
			State:SetAttribute("Crew" .. side, text)
		end
	end
end
local function sideName(side)
	local crew = sideIds[side] and crews.list[sideIds[side]]
	return if crew then crew.name:upper() else Config.TEAM_NAMES[side]
end

local busy = {}
local crewLooked = {} -- Player -> when we last asked the save about their team
Remotes.Menu.OnServerInvoke = function(player, what, value, id)
	local d = profiles[player]
	if not d then
		return nil
	end
	-- the gear shop and the quests answer at once
	if what == "Look" or what == "Buy" or what == "Wear" or what == "Claim" then
		Progress.daily(Config, d, today(), math.random)
		if (what == "Buy" or what == "Wear") and type(value) == "string" and type(id) == "string" then
			if what == "Buy" then
				Progress.buy(Config, d, value, id)
			else
				Progress.wear(Config, d, value, id)
			end
		elseif what == "Claim" and type(value) == "number" then
			Progress.claim(Config, d, value)
		end
		return pack(d, player)
	elseif what == "Crew" then
		if value == "Look" then -- a friend on another server may have changed the team
			if os.clock() - (crewLooked[player] or -99) > 20 then
				crewLooked[player] = os.clock()
				crews:load(player)
			end
			return pack(d, player)
		end
		local before = d.crew
		local problem = crews:act(player, value, id, Players:GetPlayers())
		if d.crew ~= before and player.Parent then
			task.spawn(save, player)
		end
		local answer = pack(d, player)
		answer.problem = problem
		return answer
	end
	if busy[player] then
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
	local dance = nil
	local back = nil
	if what == "Spin" and (d.free > 0 or d.coins >= Config.SPIN_PRICE) then
		local free = d.free > 0
		if free then
			d.free -= 1
		elseif #d.receipts > 0 and isLimited(player) then
			toast(player, "Spins with bought coins are not allowed in your country", "Bad")
			return nil
		elseif d.coins < Config.SPIN_PRICE then -- asking Roblox can take a moment
			return nil
		end
		if not free then
			d.coins -= Config.SPIN_PRICE
		end
		local style = Spins.roll(Config, d, math.random)
		if style == d.style or style == d.stored then
			back = Config.SAME_STYLE
			d.coins += back
		end
		d.style = style
		dance = Progress.luckyDance(Config, d, math.random)
	elseif what == "Swap" then
		d.style, d.stored = d.stored or "Flash", d.style
	else
		return nil
	end
	showLevel(player)
	local answer = pack(d, player)
	answer.dance, answer.back = dance, back
	return answer
end

-- ---------------------------------------------------------------- skaters
local function spot(e)
	local d = if e.team == 1 then -1 else 1
	if e.goalie then
		return d * (Config.GOAL_X - 2.6), 0
	end
	return d * (if e.lane == 0 then 5 else 18), e.lane * 20
end

local function place(e)
	e.x, e.z = spot(e)
	e.vx, e.vz, e.a = 0, 0, if e.team == 1 then 0 else math.pi
end

-- a card in the roster tells every device how this skater looks
local function addCard(e, number, player, skin, gear, rank)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	slots[slot], e.slot, e.seq = e.id, slot, 0
	local card = Instance.new("Configuration")
	card.Name = tostring(slot)
	for k, v in { Name = e.name, Team = e.team, Number = number, Goalie = e.goalie, UserId = if player then player.UserId else 0, Skin = skin, Rank = rank or 0 } do
		card:SetAttribute(k, v)
	end
	for kind, id in gear or {} do
		card:SetAttribute(kind, id)
	end
	card:SetAttribute("Style", e.style)
	card:SetAttribute("Level", e.level)
	cards[e.id] = card
	card.Parent = Roster
end

local SKINS = { Color3.fromRGB(255, 214, 180), Color3.fromRGB(224, 172, 130), Color3.fromRGB(176, 120, 84), Color3.fromRGB(120, 78, 56), Color3.fromRGB(245, 205, 48) }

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
	jerseys += 1
	local id = "bot" .. jerseys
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
	addCard(e, if goalie then 1 else 10 + jerseys * 7 % 89, nil, SKINS[math.random(#SKINS)], if goalie then nil else Progress.randomGear(Config, math.random))
	place(e)
	return e
end

local function removeEnt(id)
	local e = sim.ents[id]
	if e then
		sim:remove(id)
		stars[e] = nil
		slots[e.slot] = nil
		cards[id]:Destroy()
		cards[id] = nil
	end
	owners[id] = nil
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
	for _, o in Town.TopScorers:GetDescendants() do
		local i = o:IsA("TextLabel") and tonumber(o.Name:match("^Row(%d)$"))
		if i then
			o.Text = if list[i] then `{i}.  {list[i].name}   {list[i].goals}` else `{i}.  ---`
		end
	end
end

-- While you play, your lobby character waits under the floor. Your skater on the ice is a separate body.
local function park(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
			humanoid.UseJumpPower = false
			humanoid.JumpHeight = 0 -- hides the jump button on phones
		end
		root.Anchored = true
		character:PivotTo(CFrame.new(player.UserId % 40 * 6 - 120, -60, 0))
	end
end
local function skinOf(player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.Color else SKINS[1]
end

local joined = {} -- Player -> when they came onto the ice
local games = Games.new(Config, {
	profile = function(player)
		return profiles[player]
	end,
	name = nameOf,
	notice = function(player, text)
		Remotes.Fx:FireClient(player, "Notice", text)
	end,
	count = track,
	pay = function(player, coins, text)
		local d = profiles[player]
		local got = Progress.arcade(Config, d, coins)
		toast(player, text .. (if got > 0 then `  +{got} coins` else "  (You have all the mini game coins for today)"), "Coins")
		sendProfile(player)
	end,
	home = function(player)
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") and not player:GetAttribute("InMatch") then
			character:PivotTo(workspace.Spawn.CFrame * CFrame.new(math.random(-4, 4), 4, math.random(-4, 4)))
		end
	end,
})
RunService.Heartbeat:Connect(function(dt)
	games:step(dt)
end)

-- From the lobby onto the ice. wanted = 1, 2 or 0 (any team)
local function enter(player, wanted)
	local data = profiles[player]
	if not data or player:GetAttribute("InMatch") or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local a, b = count(1, false), count(2, false)
	local team = wanted -- you always get the team you picked, if there is room
	if team ~= 1 and team ~= 2 then
		team = if a <= b then 1 else 2
		local mine = crews:of(player) and data.crew
		for id, e in if mine then sim.ents else {} do -- friends from one team play together, against bots if they have to
			if owners[id] and crews:of(owners[id]) and profiles[owners[id]].crew == mine and count(e.team, false) < Config.TEAM_SIZE then
				team = e.team
				break
			end
		end
	end
	if count(team, false) >= Config.TEAM_SIZE then
		Remotes.Fx:FireClient(player, "Full", if a + b >= 2 * Config.TEAM_SIZE then "Both teams are full. Try again soon!" elseif team == 1 then "There is room on blue!" else "There is room on red!")
		return
	end
	games:quit(player, true)
	local id = "p" .. player.UserId
	-- a bot leaves first so there is a free starting place
	for botId, e in sim.ents do
		if e.team == team and e.bot and not e.goalie then
			removeEnt(botId)
			break
		end
	end
	owners[id] = player
	local e = sim:add(id, team, { name = nameOf(player), style = data.style, level = Progress.styleLevel(Config, data), lane = freeLane(team) })
	addCard(e, player.UserId % 98 + 2, player, skinOf(player), data.gear, (Progress.rank(Config, data.points)))
	joined[player] = sim.time
	place(e)
	player:SetAttribute("Team", team)
	player:SetAttribute("PowerReadyAt", 0)
	player:SetAttribute("InMatch", true)
	player.Team = Teams:FindFirstChild(if team == 1 then "Red" else "Blue")
	park(player)
	fillBots()
	showSides()
end

local function leave(player, over)
	if not player:GetAttribute("InMatch") then
		return
	end
	if not over and State:GetAttribute("Phase") == "Playing" and sim.time - (joined[player] or 0) > Config.MIN_PLAYED then
		reward(player, 0, Config.POINTS.quit, "You left early.", "Bad")
	end
	player:SetAttribute("InMatch", false)
	player.Team = nil
	removeEnt("p" .. player.UserId)
	fillBots()
	showSides()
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
	local rankValue = Instance.new("StringValue")
	rankValue.Name, rankValue.Parent = "Rank", stats
	stats.Parent = player
	player:SetAttribute("InMatch", false)
	player:SetAttribute("Style", data.style)
	player:SetAttribute("PowerReadyAt", 0)
	player.CharacterAdded:Connect(function(character)
		-- somebody who resets during a match comes straight back onto the ice
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Humanoid", 10)
		task.wait(0.3)
		local shield = character:FindFirstChildOfClass("ForceField")
		if shield then -- no spawn shield in this game
			shield:Destroy()
		end
		if player:GetAttribute("InMatch") and player.Character == character then
			park(player)
		end
		showRank(player)
	end)
	showRank(player)
	player:SetAttribute("Crew", data.crew or "")
	sendProfile(player)
	topScorers()
	task.spawn(crews.load, crews, player)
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
	local pad = Town["Pad" .. i]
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
	games:quit(player, true)
	profiles[player], busy[player], padTime[player], joined[player], names[player] = nil, nil, nil, nil, nil
	crewLooked[player] = nil
	crews:forget(player)
	removeEnt("p" .. player.UserId)
	fillBots()
	showSides()
	topScorers()
end)

Remotes.Action.OnServerEvent:Connect(function(player, what, ax, az)
	if what == "Ready" then
		sendProfile(player)
	elseif what == "BuyCoins" then
		buyCoins(player, ax)
	elseif what == "Play" then
		enter(player, 0)
	elseif what == "Leave" then
		leave(player)
	elseif what == "Race" or what == "TargetStart" then
		if not player:GetAttribute("InMatch") then
			if what == "Race" then
				games:race(player)
			else
				games:targetStart(player)
			end
		end
	elseif what == "TargetEnd" then
		games:targetEnd(player, ax, az)
	elseif what == "QuitGame" then
		games:quit(player)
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
	elseif what == "Shoot" or what == "Lift" or what == "Pass" then
		ax, az = tonumber(ax) or 0, tonumber(az) or 0
		if not (math.abs(ax) < 1e4 and math.abs(az) < 1e4) then
			return
		end
		if what == "Pass" then
			sim:pass(id, ax, az)
		elseif what == "Lift" then
			sim:shoot(id, ax, az, 0, true)
		else
			local charge = if e.charging then (sim.time - e.charging) / Config.CHARGE_TIME else 0
			e.charging = nil
			sim:shoot(id, ax, az, charge)
		end
	elseif what == "Check" then
		-- one button: flick with the puck, check without it
		if sim.puck.carrier == e then
			sim:flick(id)
		else
			sim:check(id)
		end
	elseif what == "Power" then
		sim:power(id)
	end
end)

-- where every player wants to skate: 30 small messages a second
Remotes.Input.OnServerEvent:Connect(function(player, mx, mz, face, seq)
	local e = sim.ents["p" .. player.UserId]
	if e and type(mx) == "number" and type(mz) == "number" and type(seq) == "number" and math.abs(mx) <= 1.01 and math.abs(mz) <= 1.01 and seq == seq then
		e.mx, e.mz, e.seq = mx, mz, seq
		e.face = if type(face) == "number" and math.abs(face) < 10 then face else nil
	end
end)

-- ---------------------------------------------------------------- every frame
local scored = nil
local sent, waiting = 0, 0
local onPodium = false
local STEP = 1 / 60
RunService.Heartbeat:Connect(function(dt)
	waiting = math.min(waiting + dt, 0.1)
	while waiting >= STEP - 1e-4 do
		waiting -= STEP
		local goal = sim:step(STEP)
		voice:step(sim)
		if goal then
			scored = goal
		end
	end
	if State:GetAttribute("Live") ~= not sim.frozen then
		State:SetAttribute("Live", not sim.frozen)
	end
	sent += dt
	if sent > 1 / 31 then
		sent = 0
		local t, list = sim.time, {}
		for _, e in sim.list do
			table.insert(list, {
				slot = e.slot, x = e.x, z = e.z, vx = e.vx, vz = e.vz, a = e.a, seq = e.seq,
				stunned = e.stun > t, charging = e.charging ~= nil or e.windup ~= nil, phantom = e.phantom > t, fast = e.fast > t, slow = e.slow > t,
				down = e.goalie and e.down > t, glove = e.goalie and e.glove > t,
				cheer = onPodium and not e.goalie or sim.dead and not e.goalie and sim.winner == e.team and sim.scorer ~= nil and sim.scorer.team == e.team,
			})
		end
		Remotes.Snap:FireAllClients(Net.pack(t, sim.puck, if sim.puck.carrier then sim.puck.carrier.slot else 0, list))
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
	local helper = if e and e.team == team then voice:helper(e) else nil
	local lifted = voice.shot and voice.shot.lift and voice.shot.by == e
	voice:goal(team, e, sim.puck.z, score[1], score[2])
	local name = "OWN GOAL!"
	if e and e.team == team then
		local player = owners[e.id]
		name = "Scored by " .. (e.name or "?")
		star(e, "goal")
		star(helper, "assist")
		if player and profiles[player] then
			profiles[player].goals += 1
			player.leaderstats.Goals.Value += 1
			topScorers()
			reward(player, Config.COINS.goal, Config.POINTS.goal, "GOAL!")
			track(player, "goal")
			learn(player, "goal")
			if lifted then
				track(player, "liftGoal")
			end
		end
		local friend = helper and owners[helper.id]
		if friend then
			reward(friend, Config.COINS.assist, Config.POINTS.assist, "Nice pass!")
			track(friend, "assist")
			learn(friend, "assist")
		end
	end
	Remotes.Fx:FireAllClients("Goal", Vector3.new(if team == 1 then Config.GOAL_X else -Config.GOAL_X, 0, 0), sim.time, team, if e and e.team == team then e.slot else 0)
	say(sideName(team) .. (if sideIds[team] then " SCORE!" else " SCORES!"), name)
	task.wait(Config.CHEER_TIME)
	if humans() > 0 then -- everybody sees the goal again in slow motion
		say("")
		State:SetAttribute("Replay", true)
		task.wait(Config.REPLAY_TIME)
		State:SetAttribute("Replay", false)
	end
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

local function nextRink() -- a new place for every match
	local now, list = State:GetAttribute("Rink"), {}
	for _, id in Config.RINKS do
		if id ~= now then
			table.insert(list, id)
		end
	end
	State:SetAttribute("Rink", list[math.random(#list)])
end

-- the one who did the most. Bots can win too, but they have to be a lot better than the real players.
local function bestPlayer(winner)
	local best, most, bestDid = nil, 0, nil
	for e, did in stars do
		local points = (if e.bot then 0 else Config.MVP_HUMAN) + (if e.team == winner then 0.4 else 0)
		for what, n in did do
			points += n * Config.MVP_POINTS[what]
		end
		if sim.ents[e.id] == e and points > most then
			best, most, bestDid = e, points, did
		end
	end
	return best, bestDid
end
-- the best player dances on a podium in the middle of the ice, the others stand around and throw hats
local function podium(best, did)
	local others = {}
	sim:reset()
	for _, e in sim.list do
		if e ~= best then
			table.insert(others, e)
		end
	end
	table.sort(others, function(a, b)
		return (if a.goalie then 1 else 0) + a.team * 2 < (if b.goalie then 1 else 0) + b.team * 2
	end)
	best.x, best.z, best.a = 0, 0, math.pi / 2
	for i, e in others do -- half a ring behind the podium, everybody looks toward the camera
		local turn = math.pi * (0.06 + 0.88 * (i - 1) / math.max(#others - 1, 1))
		e.x, e.z = -math.cos(turn) * 15, -math.sin(turn) * 9 + 1
		e.a = math.atan2(12 - e.z, -e.x * 0.5)
	end
	local list = {}
	for _, k in { { "goal", "goal" }, { "assist", "assist" }, { "tackle", "tackle" }, { "fooled", "fake" } } do
		local n = did[k[1]]
		if n > 0 then
			table.insert(list, `{n} {k[2]}{if n > 1 then "s" else ""}`)
		end
	end
	State:SetAttribute("PodiumName", (best.name or "?"):upper())
	State:SetAttribute("PodiumInfo", table.concat(list, ", "))
	say("")
	onPodium = true
	State:SetAttribute("Podium", best.slot)
	local player = owners[best.id]
	if player then
		reward(player, Config.MVP_COINS, 0, "PLAYER OF THE MATCH!", "Rank")
	end
	task.wait(Config.PODIUM_TIME)
	onPodium = false
	State:SetAttribute("Podium", 0)
end

local first = true
while true do
	if not first then
		nextRink()
	end
	first = false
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
	table.clear(stars)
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
	local best, did = bestPlayer(if score[1] > score[2] then 1 elseif score[2] > score[1] then 2 else 0)
	voice:over(score[1], score[2], best and best.name)
	if score[1] == score[2] then
		say("IT'S A TIE!", "Back to the lobby...")
	else
		local winner = if score[1] > score[2] then 1 else 2
		say(sideName(winner) .. (if sideIds[winner] then " WIN!" else " WINS!"), `Winners get +{Config.COINS.win} coins`)
	end
	for id, e in sim.ents do
		local player = owners[id]
		if player and profiles[player] and sim.time - (joined[player] or 0) > Config.MIN_PLAYED then
			local how = if score[1] == score[2] then "tie" elseif (score[1] > score[2]) == (e.team == 1) then "win" else "loss"
			track(player, "match")
			learn(player, "play")
			if how == "win" then
				track(player, "win")
				learn(player, "win")
			end
			reward(player, Config.COINS.play + (Config.COINS[how] or 0), Config.POINTS[how], if how == "win" then "YOU WON!" elseif how == "tie" then "TIE!" else "Good game!")
		end
	end
	if score[1] ~= score[2] then
		local winner = if score[1] > score[2] then 1 else 2
		if sideIds[winner] and sideIds[1] ~= sideIds[2] then
			task.spawn(crews.won, crews, sideIds[winner])
		end
		for id, e in sim.ents do
			local player = owners[id]
			if player and e.team == winner and profiles[player] then
				profiles[player].wins += 1
				player.leaderstats.Wins.Value += 1
				sendProfile(player)
			end
		end
	end
	task.wait(3.2)
	if best and sim.ents[best.id] == best and humans() > 0 then
		podium(best, did)
	end
	for _, player in Players:GetPlayers() do
		task.spawn(leave, player, true)
	end
end
