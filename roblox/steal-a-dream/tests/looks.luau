-- Runs the real visuals (animations, screen, effects) for one steal, one catch and some training,
-- and makes sure nothing breaks. Run from this game's folder: lune run tests/looks

local fake = require("./fake")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Vector3 = roblox.Vector3
local workspace = fake.game:GetService("Workspace")
local map = workspace.Map
fake.fps = 30

local failed = 0
local function check(name, ok, note)
	print((if ok then "pass  " else "FAIL  ") .. name .. (if note then "  (" .. tostring(note) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

-- Any broken number would make a character vanish or fly away.
local function allSane()
	for _, part in workspace.Visuals:GetChildren() do
		local at, size = part.CFrame.Position, part.Size
		if at ~= at or at.Magnitude > 1000 or size ~= size or math.min(size.X, size.Y, size.Z) <= 0 or math.max(size.X, size.Y, size.Z) > 40 then
			return false
		end
	end
	return true
end

-- The game asks for two lucky numbers per bubble: the kind, then the mutation.
local function nextBubbles(kind, mutation)
	local second = false
	fake.roll = function()
		second = not second
		return if second then kind else mutation
	end
end
nextBubbles(0.9, 0.01) -- golden dreams

fake.server()
local amy = fake.join("Amy", 101)
fake.client()
fake.run(1)
check("monsters and bubbles are drawn", #workspace.Visuals:GetChildren() > 200, #workspace.Visuals:GetChildren() .. " parts")
local screen = amy.PlayerGui.DreamScreen

local plot
for _, p in map.Plots:GetChildren() do
	if p:GetAttribute("Owner") == 101 then
		plot = p
	end
end

local seen, sane = {}, true
local function watch()
	local state = map.Level1.Beds.Bed1.Monster:GetAttribute("State")
	seen[state] = true
	sane = sane and allSane()
end

local function steal()
	local monster = map.Level1.Beds.Bed1.Monster
	fake.place(amy, monster.CFrame.Position + Vector3.new(0, 2.6, 8))
	fake.fire(monster.Prompt, "Triggered", amy)
	fake.run(0.5, watch)
end

steal()
nextBubbles(0.05, 0.001) -- then a rainbow nightmare
fake.walk(amy, plot.Spawn.CFrame.Position, 20, watch)
local banner = false
fake.run(4, function()
	watch()
	for _, label in screen:GetDescendants() do
		banner = banner or (label:IsA("TextLabel") and string.find(label.Text, "^Golden ") ~= nil)
	end
end)
check("the banner shows the mutated dream", banner)
check("the dream sits on its pillow", plot.Slots.Slot1:GetAttribute("Mutation") == "Golden")

fake.run(8, watch)
check("a rainbow nightmare appears", map.Level1.Beds.Bed1.Monster:GetAttribute("Bubble") == "Nightmare" and map.Level1.Beds.Bed1.Monster:GetAttribute("Mutation") == "Rainbow")
steal()
fake.run(5, watch) -- standing still, so the puppy catches them
check("getting caught drops the dream", amy:GetAttribute("Carrying") == "")
fake.run(8, watch)
for _, state in { "Sleep", "Wake", "Chase", "GiveUp", "Caught", "Return" } do
	check("puppy animation: " .. state, seen[state])
end

fake.walk(amy, plot.Treadmill.Belt.CFrame.Position)
fake.run(8, watch)
check("speed is on the screen", screen:FindFirstChild("Frame") ~= nil and amy:GetAttribute("Speed") > 16)
amy:SetAttribute("Zs", 5000)
for _, button in screen:GetDescendants() do
	if button:IsA("TextButton") then
		for _, name in { "MouseEnter", "MouseButton1Down", "MouseButton1Up", "Activated", "MouseLeave" } do
			fake.fire(button, name)
		end
	end
end
fake.run(2, watch)
check("shop buttons buy things", amy:GetAttribute("Shoes") == 1 or amy:GetAttribute("Hat") == 1)
check("every part stays in a sensible place", sane)
local parts = #workspace.Visuals:GetChildren()
fake.run(6)
check("effects clean up after themselves", #workspace.Visuals:GetChildren() <= parts + 20, #workspace.Visuals:GetChildren() .. " parts")
check("no errors", #fake.errors == 0, #fake.errors .. " errors")
print(if failed == 0 then "\nAll good!" else "\n" .. failed .. " problems")
process.exit(if failed == 0 then 0 else 1)
