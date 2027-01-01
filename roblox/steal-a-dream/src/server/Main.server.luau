-- The boss of the game. It gives each player a base, pays them, trains them and runs the shop.
-- Anything that matters (Zs, speed, who got caught) is decided here so players can't cheat it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Data = require(script.Parent.Data)
local Monsters = require(script.Parent.Monsters)
local Wear = require(script.Parent.Wear)

local Remotes = ReplicatedStorage.Remotes
local Map = workspace.Map
local random = Random.new()

local playing = {} -- player -> { data, plot, canSave }

local function roll()
	return random:NextNumber()
end

local function plotIncome(state)
	local total = 0
	for _, dream in state.data.Dreams do
		total += Rules.pay(dream.Id, dream.Mutation)
	end
	return total
end

-- Copies the important numbers onto the player so their screen can show them.
local function share(player)
	local state = playing[player]
	if not state then
		return
	end
	local data = state.data
	local speed = Rules.speed(data.Training, data.Gear.Shoes)
	player:SetAttribute("Zs", data.Zs)
	player:SetAttribute("Income", plotIncome(state))
	player:SetAttribute("Training", data.Training)
	player:SetAttribute("Speed", speed)
	for kind, tier in data.Gear do
		player:SetAttribute(kind, tier)
	end
	player.leaderstats.Zs.Value = math.floor(data.Zs)
	player.leaderstats.Speed.Value = speed
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = speed
		humanoid.JumpPower = if player:GetAttribute("Carrying") ~= "" then Config.CarryJump else Config.BaseJump
	end
end

local function carry(player, kind, mutation)
	player:SetAttribute("CarryMutation", mutation)
	player:SetAttribute("Carrying", kind)
	share(player)
end

local function showSlot(plot, slot, dream, justHatched)
	local pad = plot.Slots["Slot" .. slot]
	pad:SetAttribute("Born", if justHatched then workspace:GetServerTimeNow() else 0)
	pad:SetAttribute("Mutation", if dream then dream.Mutation else "")
	pad:SetAttribute("Dream", if dream then dream.Id else "")
end

-- The player made it home: open the bubble and put the dream on a pillow.
local function openDream(player)
	local state = playing[player]
	local dreams = state.data.Dreams
	local kind, mutation = player:GetAttribute("Carrying"), player:GetAttribute("CarryMutation")
	local id = Rules.rollDream(1, kind, state.data.Gear.Hat, roll)
	local new = { Id = id, Mutation = mutation }
	local pay = Rules.pay(id, mutation)

	local used, worst = {}, nil
	for i, dream in dreams do
		used[dream.Slot] = true
		if not worst or Rules.pay(dream.Id, dream.Mutation) < Rules.pay(dreams[worst].Id, dreams[worst].Mutation) then
			worst = i
		end
	end
	for slot = 1, Config.Slots do
		if not used[slot] then
			new.Slot = slot
			break
		end
	end
	local sold
	if not new.Slot then
		-- No room: the weakest dream is sold. That can be the new one.
		if Rules.pay(dreams[worst].Id, dreams[worst].Mutation) < pay then
			sold = table.remove(dreams, worst)
			new.Slot = sold.Slot
		else
			sold = new
		end
		state.data.Zs += Rules.pay(sold.Id, sold.Mutation) * Config.SellSeconds
	end
	if new.Slot then
		table.insert(dreams, new)
		showSlot(state.plot, new.Slot, new, true)
	end
	if sold then
		Remotes.Tell:FireClient(player, "Sold", sold.Id, sold.Mutation, Rules.pay(sold.Id, sold.Mutation) * Config.SellSeconds)
	end
	carry(player, "", "")
end

local function inside(position, part, height)
	local gap = part.Position - position
	return math.abs(gap.X) <= part.Size.X / 2 and math.abs(gap.Z) <= part.Size.Z / 2 and math.abs(gap.Y) < height
end

local function checkPlaces(dt)
	for player, state in playing do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local onTreadmill = false
		if root then
			if player:GetAttribute("Carrying") ~= "" and inside(root.Position, state.plot.Floor, 30) then
				openDream(player)
			end
			onTreadmill = inside(root.Position, state.plot.Treadmill.Belt, 7)
			if onTreadmill then
				state.data.Training += Config.Shop.Treadmill[state.data.Gear.Treadmill].Value * dt
				share(player)
			end
		end
		if player:GetAttribute("OnTreadmill") ~= onTreadmill then
			player:SetAttribute("OnTreadmill", onTreadmill)
		end
	end
end

local function payEveryone()
	for player, state in playing do
		state.data.Zs += plotIncome(state)
		share(player)
	end
end

Remotes.Buy.OnServerEvent:Connect(function(player, kind)
	local state = playing[player]
	if not state or type(kind) ~= "string" or not Config.Shop[kind] then
		return
	end
	local item, tier = Rules.nextItem(kind, state.data.Gear[kind])
	if not item or state.data.Zs < item.Price then
		return
	end
	state.data.Zs -= item.Price
	state.data.Gear[kind] = tier
	share(player)
	if player.Character then
		Wear.update(player.Character, state.data.Gear)
	end
	Remotes.Tell:FireClient(player, "Bought", kind, tier)
end)

local function freePlot()
	for _, plot in Map.Plots:GetChildren() do
		if plot:GetAttribute("Owner") == 0 then
			return plot
		end
	end
	return nil
end

local function join(player)
	local plot = freePlot()
	if not plot then
		player:Kick("This dream is full! Please join again.")
		return
	end
	plot:SetAttribute("Owner", player.UserId)
	player.RespawnLocation = plot.Spawn
	player:SetAttribute("Carrying", "")
	player:SetAttribute("CarryMutation", "")

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Zs", "Speed" } do
		local value = Instance.new("NumberValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player

	local data, canSave = Data.load(player)
	if not player.Parent then -- they left while we were loading
		plot:SetAttribute("Owner", 0)
		return
	end
	playing[player] = { data = data, plot = plot, canSave = canSave }
	plot.Sign.Gui.Label.Text = player.DisplayName .. "'s Dreams"
	for _, dream in data.Dreams do
		showSlot(plot, dream.Slot, dream, false)
	end

	local function ready(character)
		character:WaitForChild("HumanoidRootPart")
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.UseJumpPower = true
		carry(player, "", "")
		Wear.update(character, data.Gear)
		task.wait()
		character:PivotTo(plot.Spawn.CFrame + Vector3.new(0, 4, 0))
	end
	player.CharacterAdded:Connect(ready)
	-- Roblox swaps the feet when it loads someone's outfit, so the shoes go on again.
	player.CharacterAppearanceLoaded:Connect(function(character)
		Wear.update(character, data.Gear)
	end)
	if player.Character then
		ready(player.Character)
	end
	share(player)
end

local function leave(player)
	local state = playing[player]
	if not state then
		return
	end
	playing[player] = nil
	for slot = 1, Config.Slots do
		showSlot(state.plot, slot, nil, false)
	end
	state.plot.Sign.Gui.Label.Text = "Empty Base"
	state.plot:SetAttribute("Owner", 0)
	if state.canSave then
		Data.save(player, state.data)
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

Monsters.start(1, Map.Level1.Beds, {
	canSteal = function(player)
		return playing[player] ~= nil and player:GetAttribute("Carrying") == ""
	end,
	stole = carry,
	isCarrying = function(player)
		return playing[player] ~= nil and player:GetAttribute("Carrying") ~= ""
	end,
	caught = function(player, direction)
		carry(player, "", "")
		Remotes.Tell:FireClient(player, "Caught", direction)
	end,
})

local placesClock, payClock = 0, 0
RunService.Heartbeat:Connect(function(dt)
	Monsters.step(dt)
	placesClock += dt
	if placesClock >= 0.1 then
		checkPlaces(placesClock)
		placesClock = 0
	end
	payClock += dt
	if payClock >= 1 then
		payClock -= 1
		payEveryone()
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for player, state in playing do
			if state.canSave then
				task.spawn(Data.save, player, state.data)
			end
		end
	end
end)

-- The server is closing: save everyone, and wait until it is done.
game:BindToClose(function()
	local waiting = 0
	for player, state in playing do
		if state.canSave then
			waiting += 1
			task.spawn(function()
				Data.save(player, state.data)
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait(0.1)
	end
end)
