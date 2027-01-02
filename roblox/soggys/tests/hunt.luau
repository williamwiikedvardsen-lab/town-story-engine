-- Plays hide and seek with Soggy, without the pictures. Run: lune run tests/hunt

local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
fake.fps = 30

local good = true
local function check(name, ok, note)
	print((if ok then "ok    " else "WRONG ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	good = good and ok
end

local Layout, Nav, Ride, Config = fake.module("Layout"), fake.module("Nav"), fake.module("Ride"), fake.module("Config")
local soggy = fake.game:GetService("Workspace").Soggy
local hides = fake.game:GetService("Workspace").Hides
local function state() return soggy:GetAttribute("State") end
local function feet() return soggy.CFrame.Position end

-- paths
Nav.gate(true)
Nav.tunnel(true)
Nav.cellar(true)
local clock, longest, missing = os.clock(), 0, 0
for i = 1, 60 do
	local a, b = Nav.spots[(i * 977) % #Nav.spots + 1], Nav.spots[(i * 3331) % #Nav.spots + 1]
	local from = os.clock()
	local way = Nav.path(a, b, "player")
	longest = math.max(longest, os.clock() - from)
	if #way == 0 or (way[#way] - b).Magnitude > 0.1 then
		missing += 1
	end
end
check("everybody can get from anywhere to anywhere", missing == 0, string.format("slowest path %.1f ms, average %.1f ms", longest * 1000, (os.clock() - clock) / 60 * 1000))

local hall = Layout.river.patrol[4]
check("but Soggy does not fit into the tunnel", #Nav.path(Vector3.new(8, 0, 50), hall) == 0 and #Nav.path(Vector3.new(8, 0, 50), hall, "player") > 0)
Nav.gate(false)
Nav.tunnel(false)
Nav.cellar(false)

-- the slide goes smoothly down, without jumps
local jump, lowest = 0, math.huge
local before = Ride.frame(0, 20, 2)
for s = 0.25, Ride.length, 0.25 do
	local now = Ride.frame(s, 30, 2)
	jump = math.max(jump, (now.Position - Ride.frame(s - 0.25, 30, 2).Position).Magnitude)
	lowest = math.min(lowest, now.LookVector:Dot(before.LookVector))
	before = now
end
check("the slide is smooth", jump < 0.6 and lowest > 0.99, string.format("%.0f studs long, biggest step %.2f", Ride.length, jump))

local me = fake.join("Tester", 1)
fake.server()
local humanoid = me.Character:FindFirstChildOfClass("Humanoid")
check("you get a flashlight", me.Character:FindFirstChild("Flashlight") ~= nil)
check("there is green water", fake.water ~= nil)
check("he starts as a statue", state() == "Statue")

-- waking up
local trip = fake.walker(me, Vector3.new(-58, 0, 0), 12)
local woke = fake.run(60, function(dt) trip.step(dt) end, function() return state() == "Patrol" end)
check("he wakes up after a while", woke, string.format("%.0f s", fake.now))
check("the lights go out when he does", fake.game:GetService("Workspace"):GetAttribute("Blackout") ~= nil)
check("he starts far away from you", (feet() - fake.at(me)).Magnitude > 60, math.floor((feet() - fake.at(me)).Magnitude))

local function reset(at)
	fake.run(Config.CatchSeconds + 0.3)
	fake.place(me, at + Vector3.new(0, 3, 0))
end
local function caught()
	for _, t in fake.told do
		if t[2] == "Caught" then
			return true
		end
	end
	return false
end
local function forget() table.clear(fake.told) end

-- standing in the open: he finds you
local found, times = 0, {}
for round = 1, 6 do
	fake.seed(round)
	forget()
	reset(Layout.patrol[(round * 4) % 11 + 1])
	local from = fake.now
	if fake.run(240, nil, caught) then
		found += 1
		table.insert(times, math.floor(fake.now - from))
	end
end
check("if you just stand there he gets you", found >= 5, table.concat(times, ", ") .. " s")
fake.run(Config.CatchSeconds + 0.2)
check("then you are back at the gate", (fake.at(me) - Vector3.new(-77, 3, 0)).Magnitude < 9 and not me.Character.HumanoidRootPart.Anchored)

-- hiding without being seen: he never gets you
forget()
fake.run(10)
local hide = hides:GetChildren()[3]
local cabin = hide:GetAttribute("Cabin")
fake.run(60, nil, function() return state() == "Patrol" end)
fake.place(me, hide.CFrame.Position)
fake.fire(hide.HidePrompt, "Triggered", me)
check("you can hide in a cabin", me:GetAttribute("Hidden") == cabin and me.Character.HumanoidRootPart.Anchored)
local near = math.huge
fake.run(150, function() near = math.min(near, (feet() - fake.at(me)).Magnitude) end)
check("he does not find you in there", not caught(), string.format("he came as close as %.0f studs", near))
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Leave, "OnServerEvent", me)
check("you can come out", me:GetAttribute("Hidden") == nil and not me.Character.HumanoidRootPart.Anchored and Nav.nearest(fake.at(me)) ~= nil)

-- hiding right in front of him: he opens the door
forget()
fake.run(120, nil, function() return state() == "Chase" end)
fake.place(me, hide.CFrame.Position + Vector3.new(0, 0, -6))
fake.run(3, nil, function() return state() == "Chase" and (feet() - fake.at(me)).Magnitude < 30 end)
if state() == "Chase" then
	fake.fire(hide.HidePrompt, "Triggered", me)
	check("if he sees you hide, he gets you", fake.run(25, nil, caught), state())
else
	check("if he sees you hide, he gets you", false, "he was not chasing: " .. state())
end

-- running away: how much does he catch up?
fake.run(12)
print(#fake.errors == 0 and good and "ALL GOOD" or "SOMETHING IS WRONG")
