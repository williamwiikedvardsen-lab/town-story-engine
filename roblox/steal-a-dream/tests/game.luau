-- Plays the real game rules with pretend players (looks.luau tests the visuals). Run from this game's folder: lune run tests/game

local fake = require("./fake")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Vector3 = roblox.Vector3
local workspace = fake.game:GetService("Workspace")
local map = workspace.Map
local Config, Rules = fake.module("Config"), fake.module("Rules")

local failed = 0
local function check(name, ok, note)
	print((if ok then "pass  " else "FAIL  ") .. name .. (if note then "  (" .. tostring(note) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

local function bed(number)
	return map.Level1.Beds["Bed" .. number].Monster
end

fake.server()
local amy = fake.join("Amy", 101)
fake.run(0.5)
local plot
for _, p in map.Plots:GetChildren() do
	if p:GetAttribute("Owner") == 101 then
		plot = p
	end
end
check("player gets a base", plot ~= nil)
check("sign shows their name", plot.Sign.Gui.Label.Text == "Amy's Dreams")
check("starts at speed 16", amy:GetAttribute("Speed") == 16)
check("starts in their own base", (fake.at(amy) - plot.Spawn.CFrame.Position).Magnitude < 8)

-- Goes to a monster, takes the dream and runs home. Returns whether they got home with it.
local function steal(number)
	local monster = bed(number)
	local home = plot.Spawn.CFrame.Position
	fake.walk(amy, monster.CFrame.Position + Vector3.new(0, 0, 8))
	fake.run(40, nil, nil, function() return monster.Prompt.Enabled end)
	local kind = monster:GetAttribute("Bubble")
	fake.fire(monster.Prompt, "Triggered", amy)
	check("took a " .. kind .. " from bed " .. number, amy:GetAttribute("Carrying") == kind)
	local told = #fake.told
	fake.walk(amy, home)
	fake.run(0.2)
	local caught = false
	for i = told + 1, #fake.told do
		caught = caught or fake.told[i][2] == "Caught"
	end
	return not caught, kind
end

local function dreams()
	local found = {}
	for _, pad in plot.Slots:GetChildren() do
		if pad:GetAttribute("Dream") ~= "" then
			table.insert(found, pad)
		end
	end
	return found
end

-- A normal dream must be escapable at starting speed, and a nightmare must not be.
local results = { Dream = {}, Nightmare = {} }
for try = 1, 30 do
	local home, kind = steal((try - 1) % 8 + 1)
	table.insert(results[kind], home)
	if #results.Dream >= 9 and #results.Nightmare >= 2 then
		break
	end
end
check("normal dreams: always escapes at speed 16", not table.find(results.Dream, false), #results.Dream .. " tries")
check("nightmares: always caught at speed 16", #results.Nightmare > 0 and not table.find(results.Nightmare, true), #results.Nightmare .. " tries")
fake.run(4)
check("base is never over full", #dreams() == math.min(8, #results.Dream), #dreams() .. " dreams")
local expected = 0
for _, pad in dreams() do
	expected += Rules.pay(pad:GetAttribute("Dream"), pad:GetAttribute("Mutation"))
end
check("income adds up", math.abs(amy:GetAttribute("Income") - expected) < 1e-6, expected .. " Zs per second")
local before = amy:GetAttribute("Zs")
fake.run(10)
check("pays every second", math.abs(amy:GetAttribute("Zs") - before - expected * 10) <= expected + 0.01, amy:GetAttribute("Zs") - before)

local sold = false
for _, message in fake.told do
	sold = sold or message[2] == "Sold"
end
check("a ninth dream sells the weakest", sold or #results.Dream < 9)

-- Training
local belt = plot.Treadmill.Belt
fake.walk(amy, belt.CFrame.Position)
local started = fake.now
fake.run(120, nil, nil, function() return amy:GetAttribute("Speed") >= 18 end)
check("treadmill trains speed", amy:GetAttribute("Speed") == 18 and amy:GetAttribute("OnTreadmill"), string.format("+2 speed in %.0f seconds", fake.now - started))
check("character really gets faster", amy.Character:FindFirstChildOfClass("Humanoid").WalkSpeed == 18)

-- Shop
local buy = fake.game:GetService("ReplicatedStorage").Remotes.Buy
fake.run(400, nil, 20, function() return amy:GetAttribute("Zs") >= 300 end)
local zs, speed = amy:GetAttribute("Zs"), amy:GetAttribute("Speed")
fake.fire(buy, "OnServerEvent", amy, "Shoes")
check("shoes cost 100 and give +2", zs - amy:GetAttribute("Zs") == 100 and amy:GetAttribute("Speed") == speed + 2)
fake.fire(buy, "OnServerEvent", amy, "Hat")
check("hat raises the super rare chance", Rules.superRareChance(amy:GetAttribute("Hat")) == 0.06)
check("hat and shoes are on the character", #amy.Character.DreamGear:GetChildren() > 8)
for _ = 1, 20 do -- keep buying until there is not enough left
	fake.fire(buy, "OnServerEvent", amy, "Treadmill")
	fake.fire(buy, "OnServerEvent", amy, "Shoes")
	fake.fire(buy, "OnServerEvent", amy, "Hat")
end
zs = amy:GetAttribute("Zs")
local tooExpensive = true
for kind in Config.Shop do
	local item = Rules.nextItem(kind, amy:GetAttribute(kind))
	tooExpensive = tooExpensive and (not item or item.Price > zs)
end
check("can't buy without enough Zs", zs >= 0 and tooExpensive, zs .. " Zs left")
fake.fire(buy, "OnServerEvent", amy, "Nonsense")
fake.fire(buy, "OnServerEvent", amy, { 1 })
fake.fire(buy, "OnServerEvent", amy)
check("nonsense shop requests do nothing", amy:GetAttribute("Zs") == zs)

-- With a little training, nightmares can be escaped too.
local escaped
for try = 1, 40 do
	local home, kind = steal((try - 1) % 8 + 1)
	if kind == "Nightmare" then
		escaped = home
		break
	end
end
check("nightmares can be escaped at speed " .. amy:GetAttribute("Speed"), escaped == true)

-- A second player can't take a dream that is already gone, and losing your character loses the dream.
local bob = fake.join("Bob", 202)
fake.run(0.5)
local free
for i = 1, 8 do
	if bed(i).Prompt.Enabled then
		free = bed(i)
		break
	end
end
fake.fire(free.Prompt, "Triggered", amy)
fake.fire(free.Prompt, "Triggered", bob)
check("only one player gets each dream", amy:GetAttribute("Carrying") ~= "" and bob:GetAttribute("Carrying") == "")
amy.Character:FindFirstChildOfClass("Humanoid").Health = 0
fake.run(3)
amy.Character:Destroy()
fake.character(amy)
fake.run(1)
check("respawning clears the dream", amy:GetAttribute("Carrying") == "")
fake.run(12)
check("the monster goes back to bed", free:GetAttribute("State") == "Sleep" and free:GetAttribute("Bubble") ~= "")

-- Saving
local saved = { Zs = amy:GetAttribute("Zs"), Speed = amy:GetAttribute("Speed"), count = #dreams() }
fake.leave(bob)
fake.leave(amy)
check("base is cleared for the next player", plot:GetAttribute("Owner") == 0 and #dreams() == 0)
amy = fake.join("Amy", 101)
fake.run(0.5)
check("progress comes back after leaving", amy:GetAttribute("Speed") == saved.Speed and amy:GetAttribute("Zs") >= saved.Zs and #dreams() == saved.count)
fake.leave(amy)
local kept = fake.stores.StealADream1.player_101
fake.storeBroken = true
amy = fake.join("Amy", 101)
fake.run(10)
fake.leave(amy)
check("a loading problem never wipes a save", fake.stores.StealADream1.player_101 == kept)

-- Luck, over lots of rolls
local counts, rolls = {}, 200000
for _ = 1, rolls do
	local id = Rules.rollMutation(math.random)
	counts[id] = (counts[id] or 0) + 1
end
for _, mutation in Config.Mutations do
	local seen = (counts[mutation.Id] or 0) / rolls
	check(mutation.Id .. " chance", math.abs(seen - mutation.Chance) < mutation.Chance * 0.25, string.format("1 in %.0f", 1 / seen))
end
counts = {}
for _ = 1, rolls do
	local rarity = Config.Dreams[Rules.rollDream(1, "Dream", 0, math.random)].Rarity
	counts[rarity] = (counts[rarity] or 0) + 1
end
check("super rare chance", math.abs(counts.SuperRare / rolls - 0.05) < 0.004, string.format("%.1f%%", counts.SuperRare / rolls * 100))

check("no errors while playing", #fake.errors == 0, #fake.errors .. " errors")
print(if failed == 0 then "\nAll good!" else "\n" .. failed .. " problems")
process.exit(if failed == 0 then 0 else 1)
