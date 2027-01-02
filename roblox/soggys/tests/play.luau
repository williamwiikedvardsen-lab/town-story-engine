-- Plays the whole game with the player's side too: models, slide, flashlight, hiding, getting caught.
-- Run: lune run tests/play you       (models, slide, hiding, getting caught)
--      lune run tests/play him       (he follows you up the tower and down the slide)
--      lune run tests/play run       (can you run away?)
--      lune run tests/play older     (do the models also load in an older Roblox?)

local args = require("@lune/process").args
local part, seed = args[1] or "you", tonumber(args[2]) or 0
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
fake.fps = 30

fake.older = part == "older"

local good = true
local function check(name, ok, note)
	print((if ok then "ok    " else "WRONG ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	good = good and ok == true
end

local Layout, Nav, Ride, Config = fake.module("Layout"), fake.module("Nav"), fake.module("Ride"), fake.module("Config")
local workspace = fake.game:GetService("Workspace")
local soggy, camera = workspace.Soggy, fake.camera
local me = fake.join("Tester", 1)
local root, humanoid = me.Character.HumanoidRootPart, me.Character:FindFirstChildOfClass("Humanoid")
local function state() return soggy:GetAttribute("State") end
local function told(name)
	for _, t in fake.told do
		if t[2] == name then
			return t
		end
	end
	return nil
end

local looks, cover
fake.server()
fake.client()
fake.run(9)
if part == "you" then
local data = {}
for _, model in fake.game:GetService("ReplicatedStorage").Models:GetChildren() do
	if not model:GetAttribute("Lobby") then
		table.insert(data, model)
	end
end
local points = 0
for _, mesh in fake.meshes do
	points += #mesh.points
end
check("all 3D models load", #fake.meshes == #data, #fake.meshes .. " models, " .. points .. " points")
looks = workspace:FindFirstChild("SoggyLooks")
check("Soggy has all his pieces", looks and #looks:GetChildren() == 15, looks and #looks:GetChildren())
cover = me.PlayerGui.Screen:GetChildren()[3]
check("the black cover opens", cover.BackgroundTransparency > 0.95, cover.BackgroundTransparency)
local lowest = math.huge
for _, part in looks:GetChildren() do
	if string.find(part.Name, "Foot") then
		lowest = math.min(lowest, part.CFrame.Position.Y - part.Size.Y / 2)
	end
end
check("his feet are on the podium", math.abs(lowest + 2) < 0.25, string.format("%.2f", lowest))
local posters = {}
for _, thing in workspace.ParkLooks:GetChildren() do
	if thing.Name == "Poster" then
		table.insert(posters, thing:GetChildren()[1]:GetChildren()[1])
	end
end
check("the pictures load and the posters hang", #fake.pictures == 3 and #posters == 8 and fake.images[posters[1]] ~= nil, #fake.pictures .. " pictures, " .. #posters .. " posters")
local before = fake.images[posters[1]]
check("the flashlight model is in your hand", me.Character.Flashlight:FindFirstChild("Torch") ~= nil)

-- running uses up your breath
fake.press("Run", true)
humanoid.MoveDirection = Vector3.xAxis
fake.run(1)
local fast = humanoid.WalkSpeed
fake.run(5)
local slow = humanoid.WalkSpeed
fake.press("Run", false)
humanoid.MoveDirection = Vector3.zero
check("you run, then get tired", fast == Config.Player.Run and slow == Config.Player.Walk, fast .. " then " .. slow)

fake.press("Light", true)
fake.run(0.1)
local off = not me.Character.Flashlight.Handle.Light.Enabled and not workspace.MyBeam:GetChildren()[1].Enabled
fake.press("Light", true)
fake.run(0.1)
check("the flashlight turns off and on", off and me.Character.Flashlight.Handle.Light.Enabled)

-- up the stairs and down the slide
fake.place(me, Vector3.new(54, 3, -46))
local function climb()
	local trip = fake.walker(me, Vector3.new(60, 44, -26))
	local began = fake.now
	fake.run(90, trip.step, function() return trip.done or told("Caught") end)
	return trip.done, fake.now - began
end
local senses = {}
for _, sense in { "SeeDark", "SeeLight", "Feel", "Hear" } do -- Soggy leaves you alone until it is time to get caught
	senses[sense], Config.Soggy[sense] = Config.Soggy[sense], 0
end
local up, took = climb()
check("you can walk up the tower", up and fake.at(me).Y > 46, string.format("%.0f s", took))
local function slide()
	local began, fastest, before, biggest = fake.now, 0, nil, 0
	local away = 0
	fake.place(me, Vector3.new(60, 47, -19.5), Vector3.zAxis)
	fake.run(25, function()
		local at = fake.at(me)
		if before and humanoid.Sit and fake.now - began > 1 then
			fastest = math.max(fastest, (at - before).Magnitude * fake.fps)
			local gap = math.huge
			for s = 0, Ride.length, 0.5 do
				gap = math.min(gap, (Ride.at(s) - camera.CFrame.Position).Magnitude)
			end
			away = math.max(away, gap)
		end
		before = at
	end, function() return fake.now - began > 1 and not humanoid.Sit end)
	return fake.now - began, fastest, away
end
local time, fastest, away = slide()
check("the slide takes you down", time > 4 and time < 14 and fake.at(me).Y < 2, string.format("%.1f s, top speed %.0f", time, fastest))
check("the camera stays inside the tube", away < 4.3, string.format("%.1f studs from the middle", away))
fake.emitted = 0
fake.run(3)
check("you land in the water with a splash", fake.emitted > 0 and fake.at(me).Y < -6 and camera.CameraType == Enum.CameraType.Custom, string.format("y %.1f", fake.at(me).Y))

-- caught: scare, black screen, back at the gate with the normal camera
table.clear(fake.told)
fake.run(8)
fake.place(me, Nav.spots[Nav.nearest(soggy.CFrame.Position + soggy.CFrame.LookVector * 20)] + Vector3.new(0, 3, 0))
fake.place(me, Vector3.new(60, 47, -36)) -- up in the tower, where he does not see you
fake.run(90, nil, function() return state() == "Patrol" end)
fake.run(0.2)
check("Soggy is gone from the posters", fake.images[posters[1]] ~= before and fake.images[posters[8]] ~= before)
for sense, far in senses do
	Config.Soggy[sense] = far
end
if not told("Caught") then
	fake.place(me, Nav.spots[Nav.nearest(soggy.CFrame.Position + soggy.CFrame.LookVector * 20)] + Vector3.new(0, 3, 0))
end
local got = told("Caught") == nil and fake.run(160, nil, function() return told("Caught") ~= nil end)
check("he catches you", got)
fake.run(0.6)
local face = looks.SoggyFace.CFrame.Position
local ahead = camera.CFrame:PointToObjectSpace(face)
check("his face is right in front of you", ahead.Z < -2 and ahead.Z > -7 and math.abs(ahead.X) < 2.5 and math.abs(ahead.Y) < 2.5, tostring(ahead))
check("there is a scream", (fake.played[Config.Sounds.Scream[1]] or 0) > 0)
fake.run(1.2)
check("the screen goes black", cover.BackgroundTransparency < 0.05)
fake.run(5)
check("then you can play again", cover.BackgroundTransparency > 0.95 and camera.CameraType == Enum.CameraType.Custom and not root.Anchored and (fake.at(me) - Vector3.new(-77, 3, 0)).Magnitude < 9)

check("a new night has begun, and he is back on the posters", state() == "Statue" and fake.images[posters[1]] == before)

-- hiding
local hide = workspace.Hides:GetChildren()[2]
fake.place(me, hide.CFrame.Position)
fake.fire(hide.HidePrompt, "Triggered", me)
fake.run(1)
check("hiding turns your light off and shows the peephole", camera.CameraType == Enum.CameraType.Scriptable and not me.Character.Flashlight.Handle.Light.Enabled and fake.actions.Leave ~= nil)
fake.press("Leave", true)
fake.run(0.5)
check("you come out again", camera.CameraType == Enum.CameraType.Custom and me:GetAttribute("Hidden") == nil and fake.actions.Leave == nil)

end

if part == "him" then
-- he chases you up the tower and comes down the slide after you
local followed, rode = 0, false
for round = 1, 8 do
	fake.seed(round + 40)
	table.clear(fake.told)
	fake.run(2)
	if state() == "Statue" then
		fake.run(80, nil, function() return state() == "Patrol" end)
	end
	fake.place(me, Vector3.new(60, 47, -36), -Vector3.zAxis)
	fake.run(200, nil, function() return state() == "Chase" or told("Caught") end)
	-- wait until he is up here too, then jump in
	fake.run(60, nil, function() return told("Caught") or (state() == "Chase" and soggy.CFrame.Position.Y > 40 and (soggy.CFrame.Position - fake.at(me)).Magnitude < 20) end)
	if not told("Caught") and state() == "Chase" then
		followed += 1
		fake.place(me, Vector3.new(60, 47, -19.5), Vector3.zAxis)
		fake.run(25, function() rode = rode or state() == "Slide" end, function() return rode and state() ~= "Slide" end)
		if rode then
			break
		end
	end
	fake.run(6)
end
check("he comes up the tower after you", followed > 0, followed)
check("he even slides after you", rode, state())
local feet = soggy.CFrame.Position
check("he lands on the pool floor", math.abs(feet.Y + 10) < 2.5, tostring(feet))

end

if part == "run" then
-- how long can you run from him in the open?
local escapes, tries = {}, {}
for _, light in { true, false } do
local lasted, away = {}, 0
for round = 1, 12 do
	fake.seed(round + 90 + seed * 100)
	table.clear(fake.told)
	fake.run(14)
	fake.run(120, nil, function() return state() == "Patrol" end)
	table.clear(fake.told)
	-- every time somewhere else, and not always equally close
	fake.place(me, Vector3.new(60, 47, -36))
	fake.run(round * 37 % 11 * 2.5)
	fake.run(60, nil, function() return state() == "Patrol" and soggy.CFrame.Position.Y < 1 end)
	table.clear(fake.told)
	local ahead = Nav.nearest(soggy.CFrame.Position + soggy.CFrame.LookVector * (24 + round * 5 % 11))
	if not ahead then
		continue
	end
	fake.place(me, Nav.spots[ahead] + Vector3.new(0, 3, 0))
	fake.run(10, nil, function() return state() == "Notice" end)
	fake.run(0.5) -- half a second of "oh no!"
	if state() == "Notice" then
		local from, goal, trip = fake.now, 1, nil
		fake.press("Run", true)
		if not light then
			fake.press("Light", true)
		end
		fake.run(90, function(dt)
			if not trip or trip.done then
				-- keep running to a place on the other side from him
				local best = -math.huge
				local away = (fake.at(me) - soggy.CFrame.Position).Unit
				for _, p in Layout.patrol do
					local way = p + Vector3.new(0, 3, 0) - fake.at(me)
					if way.Magnitude > 20 and way.Unit:Dot(away) > best then
						best, goal = way.Unit:Dot(away), p
					end
				end
				trip = fake.walker(me, goal)
			end
			trip.step(dt)
		end, function() return told("Caught") or (state() ~= "Chase" and state() ~= "Notice") end)
		fake.press("Run", false)
		if not light then
			fake.press("Light", true)
		end
		away += if told("Caught") then 0 else 1
		table.insert(lasted, string.format("%.0f s %s", fake.now - from, if told("Caught") then "caught" else "got away"))
	end
end
print("light " .. (if light then "on:  " else "off: ") .. table.concat(lasted, ", "))
escapes[light], tries[light] = away, #lasted
end
	local on, off = escapes[true] / tries[true], escapes[false] / tries[false]
	check("you can get away, and it is easier with your light off", off > on and off >= 0.4 and on <= 0.6, string.format("light on %d of %d, light off %d of %d", escapes[true], tries[true], escapes[false], tries[false]))

end

if part == "older" then
	local points, park = 0, 0
	for _, model in fake.game:GetService("ReplicatedStorage").Models:GetChildren() do
		park += if model:GetAttribute("Lobby") then 0 else 1
	end
	for _, mesh in fake.meshes do
		points += #mesh.points
	end
	check("all 3D models load in an older Roblox", #fake.meshes == park, #fake.meshes .. " models, " .. points .. " points")
end

print(if #fake.errors == 0 and good then "ALL GOOD" else "SOMETHING IS WRONG, errors: " .. #fake.errors)
