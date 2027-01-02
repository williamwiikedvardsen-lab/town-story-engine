-- Tests the staff basement and the Lifeguard. Run: lune run tests/guard door   (it is closed until three, and only he goes through it)
--                                                  lune run tests/guard ears   (what he hears and what not)
--                                                  lune run tests/guard key    (somebody sneaks past him to the key and the exit, many times)
--                                                  lune run tests/guard hunt   (he comes, he swings, he catches)
--                                                  lune run tests/guard walls  (the jump scare is never behind a wall)
--                                                  lune run tests/guard up     (from four o'clock he walks around in the park)
--                                                  lune run tests/guard staff  (the staff exit, with the film)
--                                                  lune run tests/guard truck  (the garbage truck, with the film)
--                                                  lune run tests/guard music  (everybody has their own music)

local args = require("@lune/process").args
local part = args[1] or "door"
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
local remotes = fake.game:GetService("ReplicatedStorage").Remotes
local soggy, wall, guard = workspace.Soggy, workspace.Solids.Wall, workspace.Guard
local HOUR = Config.Night.HourSeconds
local me = fake.join("Tester", 1)
local root = me.Character.HumanoidRootPart
local UP = Vector3.new(0, 3, 0)
local under = Layout.cellar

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
local function skip(to)
	fake.run((to - time()) * HOUR)
end
-- Puts the clock forward, without playing what happens in between.
local function jump(to)
	fake.ahead += math.max(0, (to - time()) * HOUR - 0.1)
	fake.run(0.2)
end
local hide = workspace.Hides:GetChildren()[3]
local function stash()
	fake.place(me, hide.CFrame.Position)
	fake.fire(hide.HidePrompt, "Triggered", me)
end
local function unhide()
	fake.fire(remotes.Leave, "OnServerEvent", me)
end
local function peace() -- this is only about the Lifeguard
	for _, sense in { "SeeDark", "SeeLight", "Feel", "Hear" } do
		Config.Soggy[sense] = 0
	end
	Config.Penguins.Most = 0
end
local function state() return guard:GetAttribute("State") end
local function at() return guard.CFrame.Position end
local function still()
	root.AssemblyLinearVelocity = Vector3.zero
	fake.walking = true
end
local function says(text)
	for _, thing in me.PlayerGui.Screen:GetDescendants() do
		if thing:IsA("TextLabel") and string.find(thing.Text, text, 1, true) and thing.TextTransparency < 0.5 then
			return true
		end
	end
	return false
end
-- Puts me somewhere and waits until nobody is safe or hidden any more.
local function stand(spot)
	unhide()
	fake.place(me, spot + UP)
	still()
end

fake.server()
if part == "staff" or part == "truck" or part == "music" or part == "hunt" or part == "walls" then
	fake.client()
	fake.run(6)
else
	fake.run(0.5)
end
if part ~= "music" then
	peace()
end

if part == "door" then
	stash()
	fake.run(8)
	local outside, inside = Layout.hut, under.landing
	check("the door is closed", wall.HutSolid.CanCollide and #Nav.path(outside, inside, "player") == 0 and #Nav.path(outside, inside, "guard") == 0)
	jump(2.98)
	check("before three o'clock he sleeps", state() == "Sleep" and (at() - under.chair.Position).Magnitude < 1)
	skip(3.01)
	check("at three the door is open", not wall.HutSolid.CanCollide and #Nav.path(outside, inside, "player") > 0 and #Nav.path(outside, inside, "guard") > 0)
	check("but Soggy and the penguins don't go in", #Nav.path(outside, inside) == 0 and #Nav.path(outside, inside, "small") == 0)
	local lost = {}
	for i, place in under.patrol do
		if #Nav.path(inside, place, "guard") == 0 or (Nav.spots[Nav.nearest(place)] - place).Magnitude > 2.5 then
			table.insert(lost, i)
		end
	end
	for i, place in under.patrolUp do
		if #Nav.path(inside, place, "guard") == 0 then
			table.insert(lost, "up " .. i)
		end
	end
	for name, place in { key = under.key, exit = under.exit, dumpster = under.dumpster - Vector3.new(6, 0, 0) } do
		local spot = Nav.spots[Nav.nearest(Vector3.new(place.X, if name == "dumpster" then 0 else under.floor, place.Z))]
		local far = Vector3.new(spot.X - place.X, 0, spot.Z - place.Z).Magnitude
		if far > 5 or #Nav.path(inside, spot, "player") == 0 then
			table.insert(lost, name .. " " .. math.floor(far))
		end
	end
	check("you can walk to every corner down there", #lost == 0, table.concat(lost, ", "))
	check("the basement is its own place", Layout.zone(under.landing + UP) == "Under" and Layout.zone(Layout.hut + UP) == "Park" and Layout.zone(Vector3.new(0, -2, 0)) ~= "Under" and Layout.zone(Vector3.new(60, 3, 19)) == "Park")
	-- Soggy runs after you, but only to the door
	unhide()
	Config.Soggy.SeeDark, Config.Soggy.Feel = 33, 11
	local near, deep = math.huge, 0
	fake.place(me, Vector3.new(30, 3, 19) * Vector3.new(-1, 1, 1))
	fake.place(me, under.landing + UP)
	fake.run(25, function()
		still()
		deep = math.min(deep, if soggy.CFrame.Position.X > 50 and soggy.CFrame.Position.Z > 10 and soggy.CFrame.Position.Z < 28 then soggy.CFrame.Position.Y else 0)
	end, function() return told("Caught") end)
	check("Soggy never comes down the stairs", deep > -1 and told("Caught") == nil, told("Caught") and told("Caught")[3])
end

if part == "ears" then
	stash()
	fake.run(8)
	jump(3.02)
	-- from so far away, moving this fast: does he wake up in ten seconds?
	local function wakes(spot, speed, hidden)
		Config.Guard.UpHour = 99
		unhide()
		fake.place(me, spot + UP)
		local woke = fake.run(8, function(dt)
			fake.walking = true
			root.AssemblyLinearVelocity = Vector3.new(speed, 0, 0)
			fake.place(me, spot + UP, Vector3.xAxis)
		end, function() return state() ~= "Sleep" end)
		return woke
	end
	check("standing next to him is fine", not wakes(under.chair.Position + Vector3.new(6, 0, -5), 0))
	check("creeping very slowly too", not wakes(under.chair.Position + Vector3.new(8, 0, -5), 2.5))
	check("walking far away too", not wakes(under.landing, 12))
	check("running down there wakes him", wakes(under.landing, 22), state())
	local goal = at()
	fake.run(3, still)
	check("and he comes to see", (at() - goal).Magnitude > 8, string.format("%.0f studs, %s", (at() - goal).Magnitude, state()))
	check("there was no cheating: he was not told where I am", guard:GetAttribute("Target") == 1)
end

-- Someone who knows the trick: walks only while he snores. And someone who does not.
if part == "key" then
	local function try(trick, round)
		fake.seed(round * 31 + (if trick then 7 else 0))
		table.clear(fake.told)
		if time() > 3.05 then
			stash()
			skip(6)
			fake.run(Config.Night.EndingSeconds + 1)
		end
		stash()
		fake.run(Config.SafeSeconds + 1)
		jump(3.03)
		table.clear(fake.told)
		stand(under.landing)
		fake.run(0.2, still)
		local trips = { Vector3.new(under.key.X, under.floor, under.key.Z - 3), under.exit + Vector3.new(0, 0, 3) }
		local began = fake.now
		for step, goal in trips do
			local trip = fake.walker(me, goal, 12)
			local done = fake.run(60, function(dt)
				local quiet = trick and state() == "Sleep" and guard:GetAttribute("Snores") == false and (fake.at(me) - at()).Magnitude < 22
				if quiet then
					still()
				else
					trip.step(dt)
				end
			end, function() return trip.done or told("Caught") end)
			if told("Caught") or not trip.done then
				print(string.format("      %s, try %d: %s at %s", if trick then "careful" else "careless", round, if told("Caught") then "caught" else "stuck", tostring(fake.at(me))))
				return false, state(), fake.now - began
			end
			if step == 1 then
				fake.fire(workspace.KeySpot.KeyPrompt, "Triggered", me)
				fake.run(0.5, still)
			end
		end
		local calm = state() == "Sleep"
		fake.fire(workspace.ExitSpot.ExitPrompt, "PromptButtonHoldBegan", me)
		fake.run(3.5, still, function() return told("Caught") end)
		if not told("Caught") then
			fake.fire(workspace.ExitSpot.ExitPrompt, "Triggered", me)
		end
		return told("Escaped") ~= nil, calm, fake.now - began
	end
	local smart, calm, dumb, took = 0, 0, 0, 0
	for round = 1, 4 do
		local ok, slept, seconds = try(true, round)
		smart += if ok then 1 else 0
		calm += if slept == true then 1 else 0
		took = math.max(took, seconds)
	end
	for round = 1, 4 do
		local ok = try(false, round)
		dumb += if ok then 1 else 0
	end
	check("if you only move while he snores, you get the key and get out", smart >= 3, string.format("%d of 4, he kept sleeping %d times, %.0f s", smart, calm, took))
	check("if you just walk in, it is much harder", dumb < smart, dumb .. " of 4")
end

if part == "hunt" then
	stash()
	fake.run(8)
	jump(3.02)
	stand(under.exit + Vector3.new(3, 0, 4))
	fake.fire(workspace.ExitSpot.ExitPrompt, "PromptButtonHoldBegan", me)
	check("the exit is locked without the key", told("Escaped") == nil)
	fake.fire(workspace.ExitSpot.ExitPrompt, "Triggered", me)
	check("really", told("Escaped") == nil)
	local seen, last, began = {}, nil, fake.now
	local function watch()
		still()
		if state() ~= last then
			last = state()
			table.insert(seen, string.format("%s %.1f", last, fake.now - began))
		end
	end
	stand(Vector3.new(65, under.floor, 53))
	fake.run(0.3, watch)
	-- a loud run through the big hall, and then quietly around the corner
	stand(Vector3.new(78, under.floor, 27))
	local trip = fake.walker(me, Vector3.new(56, under.floor, 27), 22)
	fake.run(9, function(dt)
		if trip.done then
			trip = fake.walker(me, Vector3.new(if fake.at(me).X < 65 then 78 else 56, under.floor, 27), 22)
		end
		trip.step(dt)
	end, function() return state() ~= "Sleep" end)
	watch()
	trip = fake.walker(me, Vector3.new(63, under.floor, -11), 12)
	local caught = fake.run(6, function(dt)
		trip.step(dt)
		if state() ~= last then
			watch()
		end
	end)
	caught = fake.run(4, watch, function() return told("Caught") end)
	local list = table.concat(seen, ", ")
	check("he wakes up, comes, swings his hook and listens", string.find(list, "Wake.*Hunt.*Sweep.*Listen") ~= nil, list)
	check("if you got away quietly he misses you", not caught)
	if not caught then
		local back = fake.walker(me, Vector3.new(48, under.floor, 27), 22)
		caught = fake.run(40, function(dt)
			if back.done then
				back = fake.walker(me, if fake.at(me).X < 60 then Vector3.new(78, under.floor, 27) else Vector3.new(48, under.floor, 27), 22)
			end
			back.step(dt)
		end, function() return told("Caught") end)
	end
	check("if you keep running he gets you", caught and told("Caught")[3] == "Guard", told("Caught") and told("Caught")[3])
	fake.run(0.5)
	local eye, puppet = fake.camera.CFrame, nil
	for _, folder in workspace:GetChildren() do
		if folder:FindFirstChild("GuardHead") then
			puppet = folder
		end
	end
	local face = puppet and puppet.GuardHead.CFrame.Position
	check("his face is right in front of you", face and (face - eye.Position).Magnitude < 14 and (face - eye.Position).Unit:Dot(eye.LookVector) > 0.85, face and string.format("%.1f studs, %.2f", (face - eye.Position).Magnitude, (face - eye.Position).Unit:Dot(eye.LookVector)))
	local words = false
	fake.run(2.5, function() words = words or says("THE LIFEGUARD GOT YOU") end)
	check("it says who got you", words)
	fake.run(6)
	check("then you can play again", not root.Anchored and time() < 0.2 and state() == "Sleep" and me:GetAttribute("Key") == nil, string.format("%.2f", time()))
end

-- The jump scare must never be behind a wall.
if part == "walls" then
	local params = { FilterType = Enum.RaycastFilterType.Include, FilterDescendantsInstances = { wall } }
	local bad, count = {}, 0
	local spots = {}
	for _, place in under.patrol do
		table.insert(spots, place)
	end
	for _, place in { Vector3.new(50, under.floor, 27), Vector3.new(66, -10, 19), Vector3.new(62, under.floor, 50), Vector3.new(41, under.floor, 27), Vector3.new(-60, 0, 0), Vector3.new(40, 0, 30) } do
		table.insert(spots, place)
	end
	for i, place in spots do
		fake.place(me, place + UP)
		still()
		guard.CFrame = roblox.CFrame.new(place + Vector3.new(if i % 2 == 0 then 4 else -4, 0, if i % 3 == 0 then 4 else -4))
		fake.run(0.6, still)
		fake.fire(remotes.Caught, "OnClientEvent", "Guard", 3.2, 3.2)
		fake.run(0.7)
		local eye, face = fake.camera.CFrame, workspace.GuardLooks.GuardHead.CFrame.Position
		count += 1
		if workspace:Raycast(eye.Position, face - eye.Position, params) or (face - eye.Position).Unit:Dot(eye.LookVector) < 0.85 then
			table.insert(bad, tostring(place))
		end
		fake.run(4)
	end
	check("you see his face, wherever he gets you", #bad == 0, count .. " places" .. (if #bad > 0 then ", not at " .. table.concat(bad, "; ") else ""))
end

if part == "up" then
	stash()
	fake.run(8)
	jump(3.97)
	check("nobody was there, so he still sleeps", state() == "Sleep")
	local out, high, places, last, hour = nil, 0, {}, Vector3.zero, 0
	skip(4.01)
	check("at four he wakes up", state() ~= "Sleep", state())
	local slow = 0
	fake.run(HOUR * 1.9, function()
		if at().Y > -0.5 and not out then
			out = time()
		end
		if out then
			hour += 1
			places[math.floor(at().X / 30) .. " " .. math.floor(at().Z / 30)] = true
		end
		slow = math.max(slow, (at() - last).Magnitude)
		last = at()
	end, function() return told("Caught") end)
	local count = 0
	for _ in places do
		count += 1
	end
	check("he comes up the stairs", out ~= nil and out < 4.5, out and string.format("%.2f", out))
	check("he walks all around the park", count >= 6, count .. " areas")
	check("and nobody finds you in your cabin", told("Caught") == nil)
	check("nobody got stuck", #fake.errors == 0)
end

local function film(way, words)
	local out = told("Escaped")
	check("you get out", out ~= nil and out[3] == way, out and out[3])
	local scene, view, said, twin = nil, nil, false, false
	fake.run(7, function()
		scene = scene or workspace:FindFirstChild("EndingScene")
		twin = twin or (workspace:FindFirstChild("EndingScene") ~= nil and workspace.EndingScene:FindFirstChild("You") ~= nil)
		said = said or (says("YOU GOT OUT") and says(words) and says("1 of 4"))
		view = fake.camera.CFrame.Position
	end)
	check("there is a film", scene ~= nil and view.Y > 800, view)
	check("it says how you got out", said)
	check("the sun is up", fake.game:GetService("Lighting").ClockTime > 6)
	return scene, twin
end

if part == "staff" then
	stash()
	fake.run(8)
	jump(2.995)
	fake.run(2)
	local looks = workspace.ParkLooks
	check("the door lies on the ground", looks.HutDoor.CFrame.UpVector.Y < 0.15 and looks.HutDoor.CFrame.Position.Y < 1.5 and looks.HutDoor.CFrame.Position.X < 46, looks.HutDoor.CFrame.Position)
	stand(under.landing)
	fake.run(1, still)
	local on, costumes = 0, 0
	for _, post in workspace.Lights:GetChildren() do
		if post:GetAttribute("Under") and post.Light.Enabled then
			on += 1
		end
	end
	for _, thing in workspace:GetChildren() do
		if thing:IsA("Folder") and thing:FindFirstChild("SoggyHead") then
			costumes += 1
		end
	end
	check("the lights are on down there, and the costumes hang there", on == #under.lights + 1 and costumes == #under.costumes + 1, on .. " lights, " .. costumes .. " Soggys")
	stand(under.exit + Vector3.new(0, 0, 3))
	fake.fire(workspace.ExitSpot.ExitPrompt, "Triggered", me)
	fake.run(0.6, still)
	check("without the key it tells you it is locked", says("Locked"))
	stand(Vector3.new(under.key.X, under.floor, under.key.Z - 3))
	fake.run(0.1, still)
	fake.fire(workspace.KeySpot.KeyPrompt, "Triggered", me)
	fake.run(0.3, still)
	check("you have the key", me:GetAttribute("Key") == true and looks.StaffKey.Transparency == 1 and not workspace.KeySpot.KeyPrompt.Enabled)
	stand(under.exit + Vector3.new(0, 0, 3))
	fake.fire(workspace.ExitSpot.ExitPrompt, "PromptButtonHoldBegan", me)
	fake.run(3.5, still)
	fake.fire(workspace.ExitSpot.ExitPrompt, "Triggered", me)
	local scene = film("Staff", "you took the staff bus")
	local driver = scene and scene:FindFirstChildWhichIsA("Folder")
	local head = driver and driver:FindFirstChild("SoggyHead")
	fake.run(1.5)
	check("the driver turned around", head ~= nil and head.CFrame.LookVector.Z > 0.6, head and head.CFrame.LookVector)
	fake.run(8)
	check("then you are at the gate again", workspace:FindFirstChild("EndingScene") == nil and not root.Anchored and fake.camera.CameraType == Enum.CameraType.Custom and me:GetAttribute("Key") == nil)
end

if part == "truck" then
	local prompt = workspace.DumpSpot.DumpPrompt
	stash()
	fake.run(8)
	jump(4.6)
	check("the dumpster does nothing", prompt.Enabled == false)
	local arms = workspace.ParkLooks.TruckArms
	check("there is no truck", arms.Transparency == 1)
	unhide()
	fake.place(me, under.dumpster + Vector3.new(-7, 3, 7))
	skip(Config.Truck.At - 0.01)
	local beeps = fake.played[Config.Sounds.Whistle[1]] or 0
	fake.run(2, still)
	check("before the arms are there you can't climb in", prompt.Enabled == false)
	fake.run(4, still)
	check("the truck beeps and its arms come over the wall", arms.Transparency == 0 and (fake.played[Config.Sounds.Whistle[1]] or 0) > beeps + 3 and arms.CFrame.Position.X < 84, arms.CFrame.Position)
	check("now you can climb in", prompt.Enabled == true)
	check("the Lifeguard heard it too", state() == "Hunt" or state() == "Sweep" or state() == "Listen", state())
	fake.fire(prompt, "Triggered", me)
	local scene, twin = film("Truck", "out with the garbage")
	check("you sit in the back of the truck", scene and twin and scene.Truck ~= nil and (scene.Truck.CFrame.Position - fake.camera.CFrame.Position).Magnitude < 90)
	fake.run(9)
	check("then you are at the gate again", workspace:FindFirstChild("EndingScene") == nil and not root.Anchored and time() < 0.2 and prompt.Enabled == false)
end

if part == "music" then
	local sounds = fake.game:GetService("SoundService")
	local function playing()
		local list = {}
		for _, who in { "Soggy", "Chomps", "Penguins", "Guard" } do
			if sounds["Chase" .. who].Volume > 0.2 then
				table.insert(list, who)
			end
		end
		return table.concat(list, " ")
	end
	local songs = {}
	for _, who in { "ChaseSoggy", "ChaseChomps", "ChasePenguins", "ChaseGuard", "Lobby", "Night" } do
		songs[sounds:FindFirstChild(who) and sounds[who].SoundId or Config.Sounds[who][1]] = true
	end
	local count = 0
	for _ in songs do
		count += 1
	end
	check("six different songs", count == 6, count)
	check("nobody is there, so it is quiet", playing() == "")
	local function silence()
		peace()
		unhide()
		fake.run(0.1)
		fake.run(14, function()
			fake.place(me, Vector3.new(60, 47, -36)) -- up in the tower
			still()
		end)
		return playing() == ""
	end
	-- Soggy
	fake.run(4)
	fake.place(me, soggy.CFrame.Position + Vector3.new(-26, 3, 0))
	local heard = fake.run(60, function()
		still()
		if soggy:GetAttribute("State") ~= "Statue" and soggy:GetAttribute("Target") == 0 then
			fake.place(me, soggy.CFrame.Position + soggy.CFrame.LookVector * 18 + Vector3.new(0, 3, 0))
		end
	end, function() return playing() ~= "" or told("Caught") end)
	check("Soggy comes with his music", heard and playing() == "Soggy", playing())
	check("it stops when he lost you", silence())
	peace()
	-- a penguin
	Config.Penguins.Most = 2
	jump(2.3)
	fake.run(1)
	unhide()
	local hall, song = Layout.river.patrol[5], ""
	fake.place(me, hall + UP, Vector3.xAxis)
	fake.run(14, function()
		still()
		if playing() ~= "" then
			song = playing()
		end
	end, function() return song ~= "" or told("Caught") end)
	check("when a penguin sneaks up you hear party music", song == "Penguins", song)
	table.clear(fake.told)
	stash()
	fake.run(0.5)
	check("and it stops right away", playing() == "", playing())
	Config.Penguins.Most = 0
	-- the Lifeguard
	jump(3.02)
	unhide()
	fake.place(me, under.landing + UP)
	local trip = fake.walker(me, Vector3.new(44, under.floor, 27), 22)
	fake.run(25, function(dt)
		if trip.done then
			trip = fake.walker(me, if fake.at(me).X < 60 then Vector3.new(78, under.floor, 12) else Vector3.new(44, under.floor, 27), 22)
		end
		trip.step(dt)
	end, function() return playing() == "Guard" or told("Caught") end)
	check("the Lifeguard has his own music", playing() == "Guard", playing() .. " " .. state())
	check("it stops too", silence(), playing())
	-- Chomps
	jump(3.1)
	unhide()
	local angle = 0
	fake.run(30, function(dt)
		angle += dt * 0.8
		local middle = Vector3.new(0, -3.8, -128)
		fake.place(me, middle + Vector3.new(math.cos(angle) * 16, 0, math.sin(angle) * 10))
		root.AssemblyLinearVelocity = Vector3.new(0, 0, 12)
	end, function() return playing() == "Chomps" or told("Caught") end)
	check("and Chomps has his own music", playing() == "Chomps", playing() .. " " .. tostring(workspace.Chomps:GetAttribute("State")))
end

print(if good and #fake.errors == 0 then "ALL GOOD" else "SOMETHING IS WRONG, errors: " .. #fake.errors)
