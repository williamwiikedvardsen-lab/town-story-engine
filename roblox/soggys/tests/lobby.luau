-- Tests the lobby. Run: lune run tests/lobby pads     (groups, full pads, leaving, cheaters)
--                       lune run tests/lobby friends  (friends only)
--                       lune run tests/lobby travel   (what happens when Roblox can't bring you there)
--                       lune run tests/lobby arrive   (the park waits for the whole group)
--                       lune run tests/lobby screen   (the player's side: signs and the menu)
--                       lune run tests/lobby studio   (in Studio the night begins in the same place)

local part = require("@lune/process").args[1] or "pads"
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
fake.fps = 30

local good = true
local function check(name, ok, note)
	print((if ok then "ok    " else "WRONG ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	good = good and ok == true
end

local Layout, Config = fake.module("Layout"), fake.module("Config")
local workspace = fake.game:GetService("Workspace")
local remotes = fake.game:GetService("ReplicatedStorage").Remotes
fake.where = if part == "arrive" then "park" elseif part == "studio" then "studio" else "lobby"
local UP = Vector3.new(0, 3.2, 0)
local padParts = workspace.Lobby.Pads
local function pad(i)
	return padParts["Pad" .. i]
end
local function on(player, i, x, z)
	fake.place(player, Layout.lobby.pads[i] + UP + Vector3.new(x or 0, 0, z or 0))
end
local function away(player, i)
	local at = fake.at(player) - Layout.lobby.pads[i]
	return Vector3.new(at.X, 0, at.Z).Magnitude > Layout.lobby.size
end
local function say(player, ...)
	fake.fire(remotes.Pad, "OnServerEvent", player, ...)
end
local function told(player, what)
	for _, t in fake.told do
		if t[1] == player and t[3] == what then
			return true
		end
	end
	return false
end
local function is(i, state, count)
	local p = pad(i)
	return p:GetAttribute("State") == state and (not count or p:GetAttribute("Count") == count)
end

if part == "pads" then
	local a, b, c, d = fake.join("Ann", 1), fake.join("Bo", 2), fake.join("Cy", 3), fake.join("Di", 4)
	fake.server()
	fake.run(1)
	check("this server is the lobby, and the night does not run", workspace:GetAttribute("Place") == "Lobby" and workspace:GetAttribute("Night") == nil)
	check("there are six pads, and all are free", #Layout.lobby.pads == 6 and is(1, "Free") and is(6, "Free"))
	on(a, 1)
	fake.run(0.5)
	check("step on a pad: you may choose", is(1, "Choosing") and pad(1):GetAttribute("HostId") == 1 and a:GetAttribute("Pad") == 1)
	on(b, 1, 2)
	fake.run(1)
	check("somebody else has to wait until you have chosen", is(1, "Choosing", 1))
	say(b, "open", 5, false)
	for _, nonsense in { { 0 }, { 6 }, { 2.5 }, { "3" }, { 0 / 0 }, { -1 }, { math.huge } } do
		say(a, "open", nonsense[1], false)
	end
	say(a, nil)
	say(a, {})
	fake.run(0.5)
	check("only you can choose, and only 1 to 5", is(1, "Choosing"))
	say(a, "open", 3, false)
	fake.run(0.5)
	check("a pad for three: both of you are in", is(1, "Open", 2) and pad(1):GetAttribute("Most") == 3)
	on(b, 1, 20)
	fake.run(0.5)
	check("walk off the pad and you are out", is(1, "Open", 1) and b:GetAttribute("Pad") == nil)
	say(b, "now")
	fake.run(0.8)
	check("only the one who made the game can start it", is(1, "Open", 1))
	on(b, 1, 2)
	on(c, 1, -2)
	fake.run(0.5)
	local left = pad(1):GetAttribute("Start") - workspace:GetServerTimeNow()
	check("when it is full it starts soon", is(1, "Open", 3) and left < Config.Lobby.Full + 0.1, string.format("%.1f s", left))
	on(d, 1, 0, 3)
	fake.run(0.5)
	check("number four gets pushed off a pad for three", is(1, "Open", 3) and away(d, 1) and told(d, "full"))
	on(c, 1, 30)
	fake.run(0.5)
	check("if somebody leaves, there is more time again", pad(1):GetAttribute("Start") - workspace:GetServerTimeNow() > 8)
	on(d, 2)
	fake.run(0.5)
	check("another pad works at the same time", is(2, "Choosing", 1) and is(1, "Open", 2))
	on(a, 1, 30)
	fake.run(0.5)
	check("if the one who chose walks away, the next one may choose", is(1, "Choosing", 1) and pad(1):GetAttribute("HostId") == 2)
	say(b, "open", 2, false)
	fake.run(0.3)
	say(b, "leave")
	fake.run(0.5)
	check("the leave button puts you next to the pad", is(1, "Free", 0) and away(b, 1))
	on(b, 1, 1)
	on(c, 1, -1)
	fake.run(0.3)
	say(b, "open", 5, false)
	fake.run(0.3)
	check("nobody has traveled yet", #fake.trips == 0)
	say(b, "now")
	fake.run(1.2)
	check("start now: hold on", is(1, "Going", 2) and b.Character.HumanoidRootPart.Anchored)
	fake.run(3)
	local trip = fake.trips[1]
	check("both go to a park of their own", #fake.trips == 1 and #trip.players == 2 and string.find(trip.id, "guid") == 1 and trip.data.party == 2)
	check("and the pad is free again", is(1, "Free", 0))
	say(d, "open", 1, true)
	fake.run(6)
	check("alone you leave right away", #fake.trips == 2 and #fake.trips[2].players == 1 and fake.trips[2].data.party == 1 and fake.trips[2].id ~= trip.id)
	on(a, 3)
	fake.run(0.5)
	say(a, "open", 4, false)
	fake.run(Config.Lobby.Wait - 1)
	check("a pad waits half a minute for others", is(3, "Open", 1) and #fake.trips == 2)
	fake.run(5)
	check("and then you go, even if nobody came", #fake.trips == 3)
end

if part == "friends" then
	local a, b, c = fake.join("Ann", 1), fake.join("Bo", 2), fake.join("Cy", 3)
	fake.friends["1 2"] = true
	fake.server()
	fake.run(0.5)
	on(a, 4)
	on(c, 4, 2)
	fake.run(0.5)
	say(a, "open", 4, true)
	on(b, 4, -2)
	fake.run(1.5)
	check("a friend may join", is(4, "Open", 2) and pad(4):GetAttribute("Friends") == true)
	check("somebody else gets pushed off", away(c, 4) and told(c, "friends") and not told(b, "friends"))
	on(c, 4, 0, 2)
	fake.run(1)
	check("and again when they try again", is(4, "Open", 2) and away(c, 4))
	fake.friends["3 1"] = true
	fake.run(35, function() on(a, 4); on(b, 4, -2) end, function() return #fake.trips > 0 end)
	check("the friends leave together", #fake.trips == 1 and #fake.trips[1].players == 2)
end

if part == "travel" then
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.server()
	for _, kind in { "error", "later" } do
		fake.broken = kind
		table.clear(fake.told)
		table.clear(fake.trips)
		on(a, 5)
		on(b, 5, 2)
		fake.run(0.5)
		say(a, "open", 2, false)
		fake.run(25)
		check(`{kind}: it tries three times with the same park`, #fake.trips == 3 and string.find(fake.trips[1].id, "guid") == 1 and fake.trips[1].id == fake.trips[3].id, #fake.trips)
		check(`{kind}: then you can walk again, and it says so`, is(5, "Free") and told(a, "failed") and told(b, "failed") and not a.Character.HumanoidRootPart.Anchored and away(a, 5))
	end
	fake.broken = nil
	on(a, 5)
	fake.run(0.5)
	say(a, "open", 1)
	fake.run(8)
	check("next time it works", #fake.trips == 4 and a.Parent == nil)
end

if part == "arrive" then
	fake.server()
	fake.run(0.5)
	check("the lobby is not in the park's server", workspace:FindFirstChild("Lobby") == nil and workspace.Start.Enabled and workspace:GetAttribute("Place") == "Park")
	local function come(name, id, party)
		local player = fake.join(name, id, true)
		fake.join_[player] = { TeleportData = { party = party } }
		fake.fire(fake.game:GetService("Players"), "PlayerAdded", player)
		return player
	end
	local a = come("Ann", 1, 3)
	fake.run(4)
	check("the night waits for the others", workspace:GetAttribute("Night") == nil)
	local b = come("Bo", 2, 3)
	fake.run(4)
	check("it still waits", workspace:GetAttribute("Night") == nil)
	local c = come("Cy", 3, 3)
	fake.run(0.5)
	local since = workspace:GetServerTimeNow() - (workspace:GetAttribute("Night") or 0)
	check("when all three are there, it is midnight", since < 1, since)
	local near = 0
	for _, player in { a, b, c } do
		near = math.max(near, (fake.at(player) - Layout.start.Position).Magnitude)
	end
	check("all of them stand at the gate", near < 9, near)
	fake.fire(remotes.Home, "OnServerEvent", c)
	fake.run(2)
	check("one of them goes back to the lobby", #fake.trips == 1 and (fake.trips[1].id or "") == "" and c.Parent == nil)
	fake.leave(a)
	fake.leave(b)
	fake.run(0.5)
	check("the night stops when everybody is gone", workspace:GetAttribute("Night") == nil)
	a = come("Ann", 4, 5)
	fake.run(Config.Lobby.Gather + 1)
	check("it does not wait forever", workspace:GetAttribute("Night") ~= nil)
	local late = come("Late", 5, 5)
	fake.run(0.5)
	check("who comes late is at the gate too", (fake.at(late) - Layout.start.Position).Magnitude < 9 and late:GetAttribute("InPark"))
	come("Cheat", 6, "many")
	come("Cheat", 7, -3)
	fake.run(1)
end

if part == "screen" then
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	a.Character.HumanoidRootPart.CFrame *= roblox.CFrame.new()
	fake.server()
	fake.client()
	fake.run(8)
	local looks = workspace.LobbyLooks
	local menu = a.PlayerGui.LobbyMenu.Panel
	local function sign(i)
		local words = {}
		for _, label in looks["PadText" .. i]:GetDescendants() do
			if label:IsA("TextLabel") then
				table.insert(words, label)
			end
		end
		table.sort(words, function(a, b) return a.Position.Y.Scale < b.Position.Y.Scale end)
		return words[1].Text .. " | " .. words[2].Text
	end
	local function press(text)
		for _, b in menu:GetDescendants() do
			if b:IsA("TextButton") and b.Text == text then
				fake.fire(b, "Activated")
				return true
			end
		end
		return false
	end
	check("only the models of the lobby and the shop were loaded", #fake.meshes < 85 and #fake.meshes > 70, #fake.meshes)
	check("the signs say what to do", sign(1) == "STEP ON | to make a game" and not menu.Visible, sign(1))
	check("the title is gone and you can look around", a.PlayerGui.Screen:FindFirstChildOfClass("Frame") ~= nil)
	local head = looks.SoggyHead.CFrame
	on(a, 2)
	fake.run(4)
	check("the giant head turns to you", (looks.SoggyHead.CFrame.LookVector - head.LookVector).Magnitude > 0.05)
	check("the menu opens", menu.Visible and menu.Choose.Visible and sign(2) == "Ann | is choosing...", sign(2))
	press("4")
	press("FRIENDS ONLY")
	press("MAKE THE GAME")
	fake.friends["1 2"] = true
	on(b, 2, 2)
	fake.run(1.5)
	check("the sign shows how many, for whom and how long", string.find(sign(2), "^2 / 4 | friends of Ann   2%d s$") ~= nil, sign(2))
	check("now there is a start button", menu.Visible and menu.Wait.Visible and not menu.Choose.Visible)
	check("the menu says it too", string.find(menu:FindFirstChildOfClass("TextLabel").Text, "2 of 4 players") ~= nil, menu:FindFirstChildOfClass("TextLabel").Text)
	press("LEAVE")
	fake.run(0.5)
	check("leaving closes the menu", not menu.Visible and sign(2) == "Bo | is choosing...", sign(2))
	on(a, 2)
	fake.run(0.5)
	check("when somebody else chooses, you wait", menu.Visible and not menu.Choose.Visible and string.find(menu:FindFirstChildOfClass("TextLabel").Text, "Bo is choosing") ~= nil)
	say(b, "open", 2, false)
	fake.run(3)
	check("the water shoots up before you go", pad(2).Jets.Water.Enabled)
	fake.broken = "error"
	fake.run(4)
	local black = a.PlayerGui.Screen:GetChildren()
	local dark = 1
	for _, frame in black do
		if frame:IsA("Frame") and frame.Size.X.Scale == 1 then
			dark = frame.BackgroundTransparency
		end
	end
	check("the screen goes black", dark < 0.05, dark)
	fake.run(8)
	for _, frame in black do
		if frame:IsA("Frame") and frame.Size.X.Scale == 1 then
			dark = frame.BackgroundTransparency
		end
	end
	check("and comes back if it did not work", dark > 0.95, dark)
end

if part == "studio" then
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.server()
	fake.client()
	fake.run(6)
	on(a, 6)
	on(b, 6, 2)
	fake.run(0.5)
	say(a, "open", 2)
	fake.run(8)
	check("nobody travels in Studio", #fake.trips == 0)
	check("the night begins right here", workspace:GetAttribute("Night") ~= nil and a:GetAttribute("InPark") and b:GetAttribute("InPark"))
	check("both are at the gate", (fake.at(a) - Layout.start.Position).Magnitude < 9 and (fake.at(b) - Layout.start.Position).Magnitude < 9)
	fake.run(12)
	check("the lobby is gone and the park is there", workspace:FindFirstChild("LobbyLooks") == nil and workspace:FindFirstChild("ParkLooks") ~= nil and a.PlayerGui:FindFirstChild("LobbyMenu") == nil)
	check("you have your flashlight", a.Character:FindFirstChild("Flashlight") ~= nil and #fake.meshes > 120, #fake.meshes)
	check("and both can walk", not a.Character.HumanoidRootPart.Anchored and not b.Character.HumanoidRootPart.Anchored)
end

print(if #fake.errors == 0 and good then "ALL GOOD" else "SOMETHING IS WRONG, errors: " .. #fake.errors)
