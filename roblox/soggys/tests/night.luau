-- Plays whole nights: the clock, the gate, Chomps, the waves, the ways out and playing with a friend.
-- Run: lune run tests/night clock     (one night from midnight to six)
--      lune run tests/night swim      (can you get past Chomps?)
--      lune run tests/night out       (down the drain, with the player's side too)
--      lune run tests/night dawn      (the sun comes up, and Chomps' jump, with the player's side too)
--      lune run tests/night friends   (two players)

local args = require("@lune/process").args
local part, seed = args[1] or "clock", tonumber(args[2]) or 0
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3, Enum = roblox.Vector3, roblox.Enum
fake.fps = 30

local good = true
local function check(name, ok, note)
	print((if ok then "ok    " else "WRONG ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	good = good and ok == true
end

local Layout, Nav, Config = fake.module("Layout"), fake.module("Nav"), fake.module("Config")
local workspace = fake.game:GetService("Workspace")
local soggy, chomps, wall = workspace.Soggy, workspace.Chomps, workspace.Solids.Wall
local HOUR = Config.Night.HourSeconds
local me = fake.join("Tester", 1)
local root = me.Character.HumanoidRootPart
local function told(name)
	for _, t in fake.told do
		if t[2] == name then
			return t
		end
	end
	return nil
end
local function time()
	return (workspace:GetServerTimeNow() - workspace:GetAttribute("Night")) / HOUR
end
-- Moves midnight, so a test does not have to wait.
local function skip(to)
	fake.run((to - time()) * HOUR)
end
local SAFE = Vector3.new(60, 47, -36) -- up in the tower
local hide = workspace.Hides:GetChildren()[3]
local function stash() -- hide in a cabin, where nobody finds you
	fake.place(me, hide.CFrame.Position)
	fake.fire(hide.HidePrompt, "Triggered", me)
end
local function unhide()
	fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Leave, "OnServerEvent", me)
end

fake.server()
if part == "out" or part == "dawn" then
	fake.client()
	fake.run(6)
else
	fake.run(0.5)
end

if part == "clock" then
	check("the night starts when you join", workspace:GetAttribute("Night") ~= nil and time() < 0.05)
	check("the gate is closed", wall.GateSolid.CanCollide and #Nav.path(Vector3.new(2, 0, -60), Vector3.new(2, 0, -88)) == 0)
	check("Chomps is asleep", chomps:GetAttribute("State") == "Sleep")
	stash()
	local waves, before, visits = {}, nil, 0
	skip(1.05)
	unhide()
	hide = workspace.Hides:GetChildren()[11] -- one by the wave pool
	stash()
	fake.run(HOUR * 4.93, function()
		local now = workspace:GetAttribute("Waves")
		if (now ~= nil) ~= (before ~= nil) then
			table.insert(waves, string.format("%.2f", time()))
			assert(wall.GrateSolid.CanCollide == (now == nil), "the grate must be open only during the waves")
		end
		before = now
		if soggy.CFrame.Position.Z < -80 then
			visits += 1
		end
	end, function() return told("Caught") ~= nil end)
	check("nobody finds you in your cabin all night", told("Caught") == nil, string.format("%.2f", time()))
	check("the gate is open now", not wall.GateSolid.CanCollide and #Nav.path(Vector3.new(2, 0, -60), Vector3.new(2, 0, -88)) > 0)
	check("the waves come once every hour from one o'clock", #waves == 10, table.concat(waves, " "))
	check("Soggy also walks around the wave pool", visits > 300, string.format("%.0f s", visits / 30))
	check("Chomps is awake", chomps:GetAttribute("State") == "Drift", chomps:GetAttribute("State"))
	fake.run(4)
	local out = told("Escaped")
	check("at six you are free", out and out[3] == "Dawn" and out[4] == 1 and out[6] == true, out and table.concat({ out[3], out[4], out[5] }, " "))
	check("that is saved", fake.saved.player_1 and fake.saved.player_1.ways.Dawn == true)
	fake.run(Config.Night.EndingSeconds)
	check("then a new night begins", time() < 0.1 and wall.GateSolid.CanCollide and chomps:GetAttribute("State") == "Sleep" and me:GetAttribute("Away") == nil and not root.Anchored)
end

if part == "swim" then
	for _, sense in { "SeeDark", "SeeLight", "Feel", "Hear" } do
		Config.Soggy[sense] = 0 -- this test is only about Chomps
	end
	-- From the beach to the island, and from there into the mouth when the waves come.
	local function trips(careful, count, fast)
		local island, mouth, ways, tries = 0, 0, {}, 0
		for round = 1, count do
			fake.seed(round + seed * 50 + (if careful then 500 else 0))
			table.clear(fake.told)
			if time() > 5.2 or time() < 1 then
				stash()
				if time() > 1 then
					skip(6)
					fake.run(Config.Night.EndingSeconds + 1)
					stash()
				end
				skip(1.02)
			end
			-- a quiet moment, right after the waves
			unhide()
			me:SetAttribute("Hidden", nil)
			fake.place(me, Vector3.new(6, 3, -95))
			local began = fake.now
			local trip = fake.swimmer(me, Vector3.new(-13, 0, -148), careful, fast)
			fake.run(75, trip.step, function() return trip.done or told("Caught") end)
			tries += 1
			if not told("Caught") then
				island += 1
			end
			table.insert(ways, string.format("%.0f s %s", fake.now - began, if trip.done then "ok" else told("Caught") and told("Caught")[3] or "slow"))
			fake.run(3)
			if me:GetAttribute("Away") == nil then
				fake.place(me, Vector3.new(6, 3, -95))
			end
			if time() > 1 then
				fake.run(6)
			end
		end
		print((if careful then "careful: " elseif fast then "fast: " else "rushing: ") .. table.concat(ways, ", "))
		return island / tries
	end
	local rush = trips(false, 20)
	local fast = trips(false, 20, true)
	local slow = trips(true, 12)
	check("lying still helps against Chomps", slow >= 0.7 and slow > rush and rush <= 0.65 and fast <= 0.75 and rush >= 0.1, string.format("swimming %.0f%%, swimming fast %.0f%%, careful %.0f%%", rush * 100, fast * 100, slow * 100))

	-- while he feels nothing, he never bites
	table.clear(fake.told)
	stash()
	skip(math.ceil(time()) + 0.02)
	unhide()
	fake.place(me, Vector3.new(10, -3.8, -130))
	local near, still = math.huge, 0
	fake.run(35, function()
		fake.walking = true
		root.AssemblyLinearVelocity = Vector3.zero
		near = math.min(near, (chomps.CFrame.Position - fake.at(me)).Magnitude)
	end, function() return told("Caught") end)
	check("if you lie still he never bites", told("Caught") == nil, string.format("he came as close as %.0f studs", near))
end

if part == "out" then
	local screen = me.PlayerGui.Screen
	local function says(text)
		for _, thing in screen:GetDescendants() do
			if thing:IsA("TextLabel") and string.find(thing.Text, text, 1, true) and thing.TextTransparency < 0.5 then
				return true
			end
		end
		return false
	end
	local big = false
	fake.run(3, function() big = big or says("12 AM") end)
	check("the big letters say 12 AM and there is a clock", big and says("12:0"))
	stash()
	skip(1.01)
	local looks = workspace.ParkLooks
	fake.run(5)
	local door = looks:FindFirstChild("WaveDoor")
	check("the gate swings open", door.CFrame.Position.Z < -78, string.format("%.1f", door.CFrame.Position.Z))
	check("the lamps by the wave pool are on", workspace.Lights.Lamp8.Light.Brightness > 1)
	check("the big bell rang", (fake.played[Config.Sounds.Bell[1]] or 0) >= 1, fake.played[Config.Sounds.Bell[1]])

	-- take the ring
	unhide()
	fake.place(me, Vector3.new(-12.5, 2, -149))
	fake.run(0.1)
	fake.fire(workspace.RingSpot.RingPrompt, "Triggered", me)
	fake.run(0.3)
	local worn = 0
	for _, thing in looks:GetChildren() do
		if thing.Name == "SwimRing" and thing.Transparency == 0 then
			worn += 1
		end
	end
	check("you wear the swim ring, and the one on the post is gone", me:GetAttribute("Ring") == true and worn == 1, worn)
	fake.place(me, hide.CFrame.Position)
	stash()
	skip(1.52)
	unhide()
	fake.place(me, Vector3.new(4, -3.8, -150))
	fake.run(3, function()
		fake.walking = true
		root.AssemblyLinearVelocity = Vector3.zero
	end)
	check("the waves push you to the beach", fake.at(me).Z > -149, string.format("%.1f studs", fake.at(me).Z + 150))
	local trip = fake.swimmer(me, Vector3.new(2, 0, -188))
	fake.run(20, trip.step, function() return told("Escaped") end)
	local out = told("Escaped")
	check("you swim into the mouth and get out", out ~= nil and out[3] == "Drain", told("Caught") and told("Caught")[3])
	fake.run(0.8)
	check("everything spins", fake.camera.CameraType == Enum.CameraType.Scriptable)
	fake.run(6)
	local scene = workspace:FindFirstChild("EndingScene")
	check("you float away on the creek", scene ~= nil and scene:FindFirstChild("You") ~= nil and scene:FindFirstChild("SwimRing") ~= nil and fake.camera.CFrame.Position.Y > 800)
	check("the sun is up", fake.game:GetService("Lighting").ClockTime > 6)
	check("it says how you got out", says("YOU GOT OUT") and says("down the drain") and says("1 of 2"))
	fake.run(9)
	check("then it is night again and you are at the gate", workspace:FindFirstChild("EndingScene") == nil and fake.game:GetService("Lighting").ClockTime < 1 and time() < 0.15 and not root.Anchored and fake.at(me).X < -65 and fake.camera.CameraType == Enum.CameraType.Custom)
	check("your ring is gone", me:GetAttribute("Ring") == nil)
	check("the screen is clear", screen:GetChildren()[3].BackgroundTransparency > 0.95 and not says("YOU GOT OUT"))
end

if part == "dawn" then
	local cover = me.PlayerGui.Screen:GetChildren()[3]
	stash()
	skip(1.05)
	unhide()
	-- swim around until he gets you
	fake.place(me, Vector3.new(20, -3.8, -140))
	local seen, states = {}, {}
	local lunged = false
	local got = fake.run(60, function(dt)
		local state = chomps:GetAttribute("State")
		if not seen[state] then
			seen[state] = true
			table.insert(states, state)
		end
		fake.walking = true
		if not root.Anchored then
			fake.place(me, Vector3.new(20 + math.sin(fake.now * 0.9) * 3, -3.8, -140))
			root.AssemblyLinearVelocity = Vector3.new(6, 0, 0)
		end
	end, function() return told("Caught") end)
	check("he sneaks up, dives and bites", got and told("Caught")[3] == "Chomps" and seen.Stalk and seen.Dive and seen.Lunge, table.concat(states, " "))
	fake.run(0.6)
	local looks = workspace.ChompsLooks
	local face = fake.camera.CFrame:PointToObjectSpace(looks.ChompsFace.CFrame.Position)
	check("his mouth is right in front of you", face.Z < -2 and face.Z > -12 and math.abs(face.X) < 2.5 and math.abs(face.Y) < 5, tostring(face))
	fake.run(1.5)
	local text = ""
	for _, thing in cover:GetChildren() do
		if thing:IsA("TextLabel") then
			text ..= thing.Text .. " | "
		end
	end
	check("the screen says who it was and what time", string.find(text, "CHOMPS GOT YOU") ~= nil and string.find(text, "at 1:0") ~= nil, text)
	fake.run(4)
	check("the night starts over", time() < 0.1 and cover.BackgroundTransparency > 0.95 and not root.Anchored)

	-- without a ring the mouth swallows you
	table.clear(fake.told)
	stash()
	skip(1.55)
	unhide()
	fake.place(me, Vector3.new(2, -3.8, -186))
	fake.run(0.2)
	check("without a ring the drain gets you", told("Caught") ~= nil and told("Caught")[3] == "Drain")
	fake.run(6)
	table.clear(fake.told)
	stash()
	skip(6.02)
	fake.run(5)
	check("at six the sun comes up", told("Escaped") ~= nil and fake.game:GetService("Lighting").ClockTime > 3 and soggy:GetAttribute("State") == "Statue")
	fake.run(10)
	check("and then it is midnight again", time() < 0.1 and fake.game:GetService("Lighting").ClockTime < 1 and cover.BackgroundTransparency > 0.95 and me:GetAttribute("Hidden") == nil)
end

if part == "friends" then
	stash()
	skip(0.3)
	local friend = fake.join("Friend", 2)
	fake.run(1)
	check("a friend comes into the same night", time() > 0.29 and time() < 0.4)
	fake.run(150, function()
		if soggy:GetAttribute("State") == "Patrol" and friend:GetAttribute("Away") == nil then
			fake.place(friend, soggy.CFrame.Position + soggy.CFrame.LookVector * 12 + Vector3.new(0, 3, 0))
			fake.walking = true
		end
	end, function() return friend:GetAttribute("Away") end)
	check("your friend gets caught", friend:GetAttribute("Away") == true)
	local before = time()
	fake.run(Config.CatchSeconds + 1)
	check("the night goes on, and they wait", time() > before and friend:GetAttribute("Back") ~= nil and friend.Character.HumanoidRootPart.Anchored)
	fake.run(Config.Night.ReturnSeconds)
	check("then they come back", friend:GetAttribute("Away") == nil and friend:GetAttribute("Back") == nil and not friend.Character.HumanoidRootPart.Anchored and time() > before)
	-- now both get caught
	local function bait(player)
		fake.run(150, function()
			if soggy:GetAttribute("State") == "Patrol" and player:GetAttribute("Away") == nil then
				fake.place(player, soggy.CFrame.Position + soggy.CFrame.LookVector * 12 + Vector3.new(0, 3, 0))
			end
		end, function() return player:GetAttribute("Away") end)
	end
	fake.run(8)
	unhide()
	bait(friend)
	bait(me)
	local both = friend:GetAttribute("Away") and me:GetAttribute("Away")
	fake.run(Config.CatchSeconds + 0.5)
	check("if everybody is caught the night starts over", both and time() < 0.05 and friend:GetAttribute("Away") == nil and me:GetAttribute("Away") == nil, string.format("%.2f", time()))
	fake.leave(friend)
	fake.run(1)
	check("a friend can leave", #fake.players == 1)
	stash()
	skip(5.98)
	local humanoid = me.Character:FindFirstChildOfClass("Humanoid")
	humanoid.Health = 0
	skip(6.01)
	local late = fake.join("Late", 3)
	fake.run(2)
	humanoid.Health = 100
	fake.run(Config.Night.EndingSeconds)
	check("a new night also comes if nobody could see the sun rise", time() < 0.1 and late:GetAttribute("Away") == nil and me:GetAttribute("Away") == nil, string.format("%.2f", time()))
end

print(if #fake.errors == 0 and good then "ALL GOOD" else "SOMETHING IS WRONG, errors: " .. #fake.errors)
