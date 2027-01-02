-- Tests Penguin River. Run: lune run tests/penguins still      (they freeze when you look, and only then)
--                           lune run tests/penguins walk [seed] (through the tunnel without ever looking back)
--                           lune run tests/penguins back [seed] (the same, but you look back every two seconds)
--                           lune run tests/penguins outside     (they come out at night, and cabins help)
--                           lune run tests/penguins scare       (getting caught, with the player's side)
--                           lune run tests/penguins soggy       (Soggy does not fit in the tunnel)

local args = require("@lune/process").args
local part, seed = args[1] or "still", tonumber(args[2]) or 0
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
local soggy, wall, birds = workspace.Soggy, workspace.Solids.Wall, workspace.Penguins:GetChildren()
local HOUR = Config.Night.HourSeconds
local me = fake.join("Tester", 1)
local root = me.Character.HumanoidRootPart
local UP = Vector3.new(0, 3, 0)
local river = Layout.river
local EAST, WEST = Vector3.new(river.doors[1].mid, 0, 56), Vector3.new(river.doors[2].mid, 0, 56)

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
local function stash(cabin)
	fake.place(me, (cabin or hide).CFrame.Position)
	fake.fire((cabin or hide).HidePrompt, "Triggered", me)
end
local function unhide()
	fake.fire(remotes.Leave, "OnServerEvent", me)
end
local function spots()
	local out = {}
	for i, bird in birds do
		out[i] = bird.CFrame.Position
	end
	return out
end
local function moved(before)
	local most = 0
	for i, bird in birds do
		most = math.max(most, (bird.CFrame.Position - before[i]).Magnitude)
	end
	return most
end
local function nearest()
	local best, which = math.huge, nil
	for _, bird in birds do
		local far = (bird.CFrame.Position - fake.at(me)).Magnitude
		if far < best then
			best, which = far, bird
		end
	end
	return best, which
end
local function peace() -- Soggy neither sees nor hears anything in these tests
	for _, sense in { "SeeDark", "SeeLight", "Feel", "Hear" } do
		Config.Soggy[sense] = 0
	end
end

for i = 3, #args do -- try other numbers, like Creep=6
	local key, value = string.match(args[i], "(%a+)=([%d%.]+)")
	Config.Penguins[key] = tonumber(value)
end

fake.server()
if part == "walk" or part == "back" or part == "scare" then
	fake.client()
	fake.run(6)
else
	fake.run(0.5)
end

if part == "still" then
	peace()
	local home = spots()
	check("the shutters are closed", wall.ShutterEast.CanCollide and wall.ShutterWest.CanCollide and #Nav.path(EAST, river.patrol[1], "player") == 0)
	stash()
	skip(1.99)
	check("before two o'clock nobody moves", moved(home) == 0)
	skip(2.02)
	check("then the shutters open", not wall.ShutterEast.CanCollide and not wall.ShutterWest.CanCollide and #Nav.path(EAST, river.patrol[1], "player") > 0)
	unhide()
	local hall = river.patrol[5]
	fake.place(me, hall + UP)
	local function looks(mask)
		fake.fire(remotes.Look, "OnServerEvent", me, mask)
	end
	looks(31)
	fake.run(0.1)
	local before, blinked = spots(), workspace:GetAttribute("Blink")
	fake.run(5, function() looks(31) end, function() return workspace:GetAttribute("Blink") ~= blinked end)
	check("while you look at all of them they don't move at all", moved(before) == 0, moved(before))
	before = spots()
	fake.run(2, function() looks(30) end)
	check("if you forget one, only that one comes", (birds[1].CFrame.Position - before[1]).Magnitude > 3 and (birds[3].CFrame.Position - before[3]).Magnitude < 8, string.format("%.1f studs", (birds[1].CFrame.Position - before[1]).Magnitude))
	for _, nonsense in { -1, 99, 0.5, 0 / 0, "all", true } do
		looks(nonsense)
	end
	fake.run(0.2)
	check("nonsense from a cheater does not break anything", #fake.errors == 0)
	-- the lights go out now and then
	local blinks = 0
	local function others() -- how far away the other four are, all together
		local sum = 0
		for i = 2, 5 do
			sum += (birds[i].CFrame.Position - fake.at(me)).Magnitude
		end
		return sum / 4
	end
	local last = workspace:GetAttribute("Blink")
	local far = others()
	fake.run(45, function()
		looks(31)
		if workspace:GetAttribute("Blink") ~= last then
			last = workspace:GetAttribute("Blink")
			blinks += 1
		end
	end, function() return told("Caught") end)
	local closer = others()
	check("when the lights go out they come closer, but don't bite", blinks >= 2 and closer < far - 3 and not told("Caught"), string.format("%d times, from %.0f to %.0f studs", blinks, far, closer))
	local got = fake.run(8, nil, function() return told("Caught") end)
	check("if you look away they get you", got and told("Caught")[3] == "Penguins")
end

if part == "walk" or part == "back" then
	peace()
	local function trips(how, count)
		local through, list = 0, {}
		for round = 1, count do
			fake.seed(round + seed * 40 + #how * 300)
			table.clear(fake.told)
			if time() > 2 then -- a new night: walk right into them
				fake.run(30, function()
					local _, bird = nearest()
					fake.place(me, bird.CFrame.Position + bird.CFrame.LookVector * 2.5 + UP, bird.CFrame.LookVector)
				end, function() return time() < 1 end)
				table.clear(fake.told)
			end
			jump(2.01)
			local from, to = EAST, WEST
			if round % 2 == 0 then
				from, to = WEST, EAST
			end
			fake.place(me, from + UP)
			fake.run(0.2)
			local trip, began = fake.walker(me, to, nil, river.patrol[5]), fake.now
			local look = 0
			fake.run(60, function(dt)
				trip.step(dt)
				if how == "looking back" and not trip.done then
					look += dt
					if look % 2.2 > 1.5 then -- look at the closest one that is not in front
						local _, bird = nearest()
						local gap = bird.CFrame.Position - fake.at(me)
						fake.place(me, fake.at(me), Vector3.new(gap.X, 0, gap.Z))
					end
				end
			end, function() return trip.done or told("Caught") end)
			if trip.done and not told("Caught") then
				through += 1
			end
			table.insert(list, string.format("%.0f s %s", fake.now - began, if told("Caught") then "caught" else "ok"))
			if told("Caught") then
				fake.run(Config.CatchSeconds + 0.5)
			end
		end
		print(how .. ": " .. table.concat(list, ", "))
		return through / count
	end
	-- ten tries each: with fewer it is mostly luck
	if part == "walk" then
		local through = trips("never looking", 10)
		check("if you never look back they mostly get you", through <= 0.6, string.format("%.0f%% got through", through * 100))
	else
		local through = trips("looking back", 10)
		check("if you look back you mostly get through", through >= 0.6, string.format("%.0f%% got through", through * 100))
	end
end

if part == "outside" then
	peace()
	stash()
	skip(2.45)
	local out = 0
	for _, bird in birds do
		out += if bird.CFrame.Position.Z < 62 then 1 else 0
	end
	check("at first they stay in the tunnel", out == 0)
	local visits, closest = {}, math.huge
	fake.run(HOUR * 2.4, function()
		for i, bird in birds do
			if bird.CFrame.Position.Z < 58 then
				visits[i] = true
			end
		end
		closest = math.min(closest, (nearest()))
	end, function() return told("Caught") end)
	local count = 0
	for _ in visits do
		count += 1
	end
	check("later they come out, one after the other", count == 5, count)
	check("in a cabin they don't get you", not told("Caught"), string.format("they came as close as %.0f studs", closest))
	unhide()
	jump(4.9)
	fake.run(25, function()
		fake.place(me, Vector3.new(4, -3.6, -118))
	end, function() return told("Caught") end)
	check("they don't follow you into the wave pool", not told("Caught"), told("Caught") and told("Caught")[3])
	for _, at in Layout.patrol do -- a place where none of them is close
		fake.place(me, at + UP)
		if at.Y == 0 and nearest() > 28 then
			break
		end
	end
	local began = fake.now
	local got = fake.run(60, nil, function() return told("Caught") end)
	check("outside they do", got and told("Caught")[3] == "Penguins", string.format("%.0f s", fake.now - began))
	fake.run(3)
	local home = 0
	for i, bird in birds do
		home = math.max(home, (bird.CFrame.Position - river.homes[i].Position).Magnitude)
	end
	check("in the new night they are back in the parade", time() < 0.1 and home < 0.1 and wall.ShutterEast.CanCollide)
end

if part == "scare" then
	peace()
	local looks, sound = workspace.ParkLooks, fake.game:GetService("SoundService")
	local shutter = looks:FindFirstChild("Shutter")
	check("the shutter hangs down", shutter.Size.Y > 6)
	local function plastic()
		local n = 0
		for i = 1, #river.statues do
			n += if workspace:FindFirstChild("Penguin" .. 10 + i .. "Looks") then 1 else 0
		end
		return n
	end
	fake.place(me, Vector3.new(0, 3, -60))
	fake.run(0.2)
	local without = plastic()
	fake.place(me, EAST + UP)
	fake.run(0.2)
	check("the plastic ones are only there when you can see them", without == 0 and plastic() == #river.statues)
	stash()
	skip(2.1)
	check("and rolls up at two", shutter.Size.Y < 0.5, string.format("%.2f", shutter.Size.Y))
	unhide()
	fake.place(me, Vector3.new(-26, 1.6, 120), Vector3.new(1, 0, 0))
	fake.run(0.2)
	check("the water makes you slow", me.Character:FindFirstChildOfClass("Humanoid").WalkSpeed < Config.Player.Walk)
	fake.place(me, river.patrol[5] + UP, Vector3.new(1, 0, 0.3))
	fake.run(0.5)
	check("it sounds like a cave in there", sound.AmbientReverb == Enum.ReverbType.Cave and sound.Cave.Volume > 0.05)
	-- a frozen penguin really is frozen on the screen, and the others tip-tap around
	local frozen, steps, waded = 0, 0, false
	local before, seenAt = {}, {}
	fake.run(3, function(dt)
		for i = 1, 5 do
			local body = workspace["Penguin" .. i .. "Looks"].PenguinBody
			local sees = #fake.looked > 0 and bit32.btest(fake.looked[#fake.looked], 2 ^ (i - 1))
			if sees and seenAt[i] then
				frozen = math.max(frozen, (body.CFrame.Position - before[i]).Magnitude)
			end
			before[i], seenAt[i] = body.CFrame.Position, sees
		end
	end, function() return told("Caught") end)
	check("what you see never moves", frozen < 0.01, string.format("%.3f", frozen))
	local got = fake.run(40, nil, function() return told("Caught") end)
	check("they get you", got and told("Caught")[3] == "Penguins")
	fake.run(0.6)
	local faces = {}
	for i = 1, 5 do
		local at = fake.camera.CFrame:PointToObjectSpace(workspace["Penguin" .. i .. "Looks"].PenguinFace.CFrame.Position)
		if at.Z < 0 and at.Z > -12 and math.abs(at.X) < 6 then
			table.insert(faces, at)
		end
	end
	table.sort(faces, function(a, b) return a.Z > b.Z end)
	check("one face is right in front of you, and two look over its shoulders", #faces >= 3 and faces[1].Z > -4 and math.abs(faces[1].X) < 1.5 and math.abs(faces[1].Y) < 1.5, tostring(faces[1]) .. " of " .. #faces)
	fake.run(1.5)
	local words = ""
	for _, thing in me.PlayerGui.Screen:GetDescendants() do
		if thing:IsA("TextLabel") and thing.TextTransparency < 0.5 then
			words ..= thing.Text .. " | "
		end
	end
	check("the screen says who it was", string.find(words, "THE PENGUINS GOT YOU") ~= nil, words)
	fake.run(4)
	check("then a new night begins", time() < 0.1 and not root.Anchored and shutter.Size.Y > 6 and sound.AmbientReverb == Enum.ReverbType.NoReverb)
end

if part == "soggy" then
	stash()
	skip(2.05)
	unhide()
	local caught, doors, chases, closest = 0, 0, 0, math.huge
	for round = 1, 6 do
		fake.seed(round)
		for _, bird in birds do -- the penguins sleep in this test
			fake.fire(remotes.Look, "OnServerEvent", me, 31)
		end
		table.clear(fake.told)
		fake.place(me, EAST + UP)
		local chased = fake.run(60, function()
			fake.fire(remotes.Look, "OnServerEvent", me, 31)
			if soggy:GetAttribute("State") == "Patrol" then
				fake.place(me, soggy.CFrame.Position + soggy.CFrame.LookVector * 30 + UP)
			end
		end, function() return soggy:GetAttribute("State") == "Chase" end)
		chases += if chased then 1 else 0
		fake.place(me, Layout.door(EAST, 12) + UP)
		local most = -math.huge
		fake.run(14, function()
			fake.fire(remotes.Look, "OnServerEvent", me, 31)
			most = math.max(most, soggy.CFrame.Position.Z)
			closest = math.min(closest, (soggy.CFrame.Position - Layout.door(EAST, -5)).Magnitude)
		end, function() return told("Caught") end)
		if told("Caught") then
			print("caught by", told("Caught")[3], "me at", fake.at(me), "soggy at", soggy.CFrame.Position)
			fake.run(4)
			stash()
			skip(2.05)
			unhide()
		end
		caught += if told("Caught") and told("Caught")[3] == "Soggy" then 1 else 0
		doors = math.max(doors, most)
	end
	check("he chases you", chases == 6, chases)
	check("but he can't come into the tunnel", caught == 0 and doors < 61, string.format("he got to z = %.0f", doors))
	check("he comes to the door to look for you", closest < 3, string.format("%.1f studs", closest))
end

print(if #fake.errors == 0 and good then "ALL GOOD" else "SOMETHING IS WRONG, errors: " .. #fake.errors)
