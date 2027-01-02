-- Tests the gift shop. Run: lune run tests/shop buy     (buying, and cheaters)
--                           lune run tests/shop save    (two servers, broken saving)
--                           lune run tests/shop earn    (tickets for every hour and every way out)
--                           lune run tests/shop light   (who sees which flashlight)
--                           lune run tests/shop menu    (the shop on your screen)
--                           lune run tests/shop wear    (costumes and rings in the park)
--                           lune run tests/shop studio  (trying everything at home)

local part = require("@lune/process").args[1] or "buy"
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
fake.fps = 30

local good = true
local function check(name, ok, note)
	print((if ok then "ok    " else "WRONG ") .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	good = good and ok == true
end

local Layout, Config, Shop = fake.module("Layout"), fake.module("Config"), fake.module("Shop")
local workspace = fake.game:GetService("Workspace")
local remotes = fake.game:GetService("ReplicatedStorage").Remotes
local UP, HOUR = Vector3.new(0, 3.2, 0), Config.Night.HourSeconds
fake.where = if part == "studio" then "studio" elseif part == "buy" or part == "save" or part == "menu" then "lobby" else "park"
local function ask(player, ...)
	fake.fire(remotes.Shop, "OnServerEvent", player, ...)
	fake.run(0.3)
end
local function answers(player)
	local out = {}
	for _, t in fake.told do
		if t[1] == player and t[2] == "Shop" then
			table.insert(out, t[3])
		end
	end
	return table.concat(out, " ")
end
local function has(player) return player:GetAttribute("Tickets") end
local function modifier(thing) -- (the pretend parts don't know this one until the game changes it)
	local ok, value = pcall(function() return thing.LocalTransparencyModifier end)
	return if ok then value else 0
end
local function ghost(player) return modifier(player.Character.Head) == 1 end

if part == "buy" then
	fake.saved.player_1 = { tickets = 500, ways = { Drain = true }, best = 3.5 }
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.server()
	fake.run(1)
	check("your tickets are there", has(a) == 500 and has(b) == 0, has(a))
	check("what was saved before the shop existed is still there", a:GetAttribute("Found") == 1 and a:GetAttribute("Best") == 3.5)
	check("everybody has the free things", Shop.worn(a, "Light").id == "Old" and Shop.worn(b, "Costume").id == "Me" and Shop.owns(b, (Shop.find("Park"))))
	ask(a, "buy", "Donut")
	check("you buy a ring, and you have it on", has(a) == 420 and Shop.worn(a, "Swim").id == "Donut" and answers(a) == "bought", has(a))
	ask(a, "buy", "Donut")
	check("you can't buy it twice", has(a) == 420)
	ask(a, "buy", "Guard")
	check("not enough tickets: you don't get it", has(a) == 420 and Shop.worn(a, "Costume").id == "Me" and answers(a) == "bought poor", answers(a))
	ask(a, "wear", "Guard")
	check("you can't wear what you don't have", Shop.worn(a, "Costume").id == "Me")
	ask(b, "buy", "Ice")
	check("without tickets you get nothing", has(b) == 0 and Shop.worn(b, "Light").id == "Old")
	-- a cheater tries everything
	for _, nonsense in { { }, { "buy" }, { "buy", 5 }, { "buy", {} }, { "buy", "Banana" }, { "wear", "Soggy" }, { "give", "Soggy" }, { "buy", "Me" }, { "wear", 0 / 0 }, { {}, {} }, { "buy", "Costume" }, { "wear", "Light" } } do
		ask(b, table.unpack(nonsense))
	end
	check("a cheater gets nothing", has(b) == 0 and b:GetAttribute("Owned") == "," and Shop.worn(b, "Costume").id == "Me", b:GetAttribute("Owned"))
	-- two very fast clicks
	fake.fire(remotes.Shop, "OnServerEvent", a, "buy", "Soggy")
	fake.fire(remotes.Shop, "OnServerEvent", a, "buy", "Soggy")
	fake.fire(remotes.Shop, "OnServerEvent", a, "buy", "Penguin")
	fake.run(1)
	check("clicking very fast costs nothing extra", has(a) == 70 and Shop.worn(a, "Costume").id == "Soggy", has(a))
	ask(a, "wear", "Me")
	ask(a, "wear", "Park")
	check("you can take things off again", Shop.worn(a, "Costume").id == "Me" and Shop.worn(a, "Swim").id == "Park")
	ask(a, "wear", "Donut")
	fake.run(6)
	local saved = fake.saved.player_1
	check("everything is saved", saved.tickets == 70 and saved.owned.Donut and saved.owned.Soggy and saved.wearing.Swim == "Donut" and saved.wearing.Costume == "Me" and saved.ways.Drain and saved.best == 3.5)
	ask(a, "wear", "Soggy")
	fake.leave(a)
	fake.run(1)
	check("also if you leave right away", fake.saved.player_1.wearing.Costume == "Soggy")
	a = fake.join("Ann", 1)
	fake.run(1)
	check("when you come back, you still have it all on", has(a) == 70 and Shop.worn(a, "Costume").id == "Soggy" and Shop.worn(a, "Swim").id == "Donut")
end

if part == "save" then
	fake.saved.player_1 = { tickets = 100 }
	local a = fake.join("Ann", 1)
	fake.server()
	fake.run(1)
	fake.saved.player_1.tickets = 30 -- another server already spent some of them
	ask(a, "buy", "Donut")
	check("tickets that are already spent somewhere else don't count", fake.saved.player_1.tickets == 30 and not (fake.saved.player_1.owned or {}).Donut and Shop.worn(a, "Swim").id == "Park" and answers(a) == "poor", answers(a))
	fake.saved.player_1.tickets = 90
	fake.brokenSaves = true
	ask(a, "buy", "Donut")
	check("if saving does not work, you keep your tickets", has(a) == 100 and Shop.worn(a, "Swim").id == "Park" and string.find(answers(a), "failed") ~= nil, answers(a))
	fake.brokenSaves = false
	ask(a, "buy", "Donut")
	check("and then you can try again", has(a) == 10 and fake.saved.player_1.tickets == 10 and Shop.worn(a, "Swim").id == "Donut", has(a))
	-- the lobby saves what you put on before you travel
	fake.place(a, Layout.lobby.pads[1] + UP)
	fake.run(0.5)
	fake.fire(remotes.Shop, "OnServerEvent", a, "wear", "Park")
	fake.fire(remotes.Pad, "OnServerEvent", a, "open", 1, false)
	fake.run(8)
	check("you travel with what you have on", #fake.trips == 1 and fake.saved.player_1.wearing.Swim == "Park", #fake.trips)
	check("the server waits with closing until all is saved", type(fake.closing) == "function")
end

if part == "earn" then
	fake.saved.player_1 = { tickets = 7, ways = { Drain = true }, best = 1 }
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.server()
	fake.run(3)
	local night = workspace:GetAttribute("Night")
	check("the night begins", night ~= nil and has(a) == 7)
	-- both float high above the park, so nobody gets them
	local function safe(player, x)
		fake.place(player, Layout.start.Position + Vector3.new(x, 400, 0))
	end
	safe(a, 0)
	safe(b, 3)
	local hours = {}
	for hour = 1, 2 do
		while workspace:GetServerTimeNow() - night < hour * HOUR + 0.5 do
			safe(a, 0)
			safe(b, 3)
			fake.run(0.5)
		end
		hours[hour] = has(a)
	end
	check("one o'clock: 5 tickets, two o'clock: 10 more", hours[1] == 12 and hours[2] == 22, `{hours[1]} {hours[2]}`)
	check("your friend gets them, too", has(b) == 15, has(b))
	-- another server has given her something in the meantime
	fake.saved.player_1.tickets += 1000
	fake.fire(remotes.Home, "OnServerEvent", a)
	fake.run(2)
	check("going home saves them first, and nothing gets lost", fake.saved.player_1.tickets == 1022 and fake.saved.player_1.ways.Drain == true, fake.saved.player_1.tickets)
	fake.brokenSaves = true
	fake.leave(b)
	fake.run(1)
	fake.brokenSaves = false
	check("nobody crashes when saving is broken", #fake.errors == 0)
end

if part == "light" then
	local a = fake.join("Ann", 1)
	local seen = {}
	fake.server()
	fake.run(2)
	for _, item in Config.Shop.Light do
		a:SetAttribute("Light", item.id)
		a:SetAttribute("Owned", "," .. item.id .. ",")
		-- how far away does he see you? (the same rule as in Hunter.luau)
		seen[item.id] = Config.Soggy.SeeLight * Shop.worn(a, "Light").seen
	end
	check("the red light is harder to see than the old one, the searchlight is easier", seen.Red < seen.Old and seen.Old < seen.Search, `{seen.Red} {seen.Old} {seen.Search}`)
	check("but darkness is still better", seen.Red > Config.Soggy.SeeDark)
	check("the pretty ones change nothing", seen.Ice == seen.Old and seen.Swamp == seen.Old)
	-- and now for real: Soggy looks at somebody 55 studs away
	-- and now for real, with Soggy's own eyes
	local root = roblox.Instance.new("Part")
	local hunter = fake.module("Hunter").new(root, { clear = function() return true end, people = function() return {} end }, { NextNumber = function() return 0.5 end })
	local way = hunter:looking()
	local function sees(id, far, off)
		a:SetAttribute("Light", id)
		return hunter:sees({ at = hunter.at + way * far, torch = not off, shine = Shop.worn(a, "Light").seen })
	end
	check("55 studs away he sees the old light, but not the red one", sees("Old", 55) and not sees("Red", 55) and sees("Red", 40))
	check("85 studs away he only sees the searchlight", sees("Search", 85) and not sees("Old", 85))
	check("light off: 40 studs away he sees nobody", not sees("Old", 40, true) and not sees("Search", 40, true))

	-- the whole game: you stand in front of him and don't move. From how far does he notice you?
	local soggy, most = workspace.Soggy, { Red = 0, Search = 0 }
	for id in most do
		for round = 1, 5 do
			fake.run(200, function() fake.place(a, Vector3.new(0, 900, 0)) end, function() return soggy:GetAttribute("State") == "Patrol" end)
			local far = 110
			fake.run(20, function(dt)
				far -= 6 * dt
				a:SetAttribute("Light", id) -- (the server writes the real one on you every time you get tickets)
				local look = soggy.CFrame.LookVector
				fake.place(a, soggy.CFrame.Position + Vector3.new(look.X * 0.8, 0.6, look.Z * 0.8) * far)
			end, function() return soggy:GetAttribute("State") ~= "Patrol" or far < 20 end)
			most[id] = math.max(most[id], if soggy:GetAttribute("State") == "Notice" then (soggy.CFrame.Position - fake.at(a)).Magnitude else 0)
		end
	end
	check("in the real park it is the same", most.Red > 34 and most.Red < 44 and most.Search > 71 and most.Search < 96, string.format("red %.0f, searchlight %.0f", most.Red, most.Search))
end

if part == "menu" then
	fake.saved.player_1 = { tickets = 300 }
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.server()
	fake.client()
	fake.run(8)
	local gui, looks = a.PlayerGui.ShopMenu, workspace.LobbyLooks
	local panel = gui.Panel
	local function find(text)
		for _, thing in gui:GetDescendants() do
			if (thing:IsA("TextLabel") or thing:IsA("TextButton")) and string.find(thing.Text, text, 1, true) then
				return thing
			end
		end
		return nil
	end
	local function click(text)
		local thing = find(text)
		fake.fire(if thing:IsA("TextButton") then thing else thing.Parent, "Activated")
		fake.run(0.4)
	end
	check("the button shows your tickets", gui.Enter.Visible and gui.Enter.Text == "SHOP   300 tickets" and not panel.Visible, gui.Enter.Text)
	local keeper, soggy = looks:FindFirstChild("PenguinShop1Looks"), looks:FindFirstChild("SoggyShop3Looks")
	check("a penguin works there, and the costumes stand on the stage", keeper ~= nil and soggy ~= nil and looks:FindFirstChild("PenguinShop2Looks") ~= nil and looks:FindFirstChild("GuardShop4Looks") ~= nil)
	local real = fake.game:GetService("ReplicatedStorage").Models.SoggyBody:GetAttribute("Size")
	check("the costume is as small as a player", math.abs(soggy.SoggyBody.Size.Y / real.Y - 0.54) < 0.01)
	-- nobody moves while you look at them
	local shop = Layout.lobby.shop
	local camera = fake.camera
	local function lookAt(at)
		fake.place(a, shop.counter.Position + Vector3.new(-6, 3.2, -14), at - shop.counter.Position)
		fake.run(0.2)
	end
	lookAt(shop.keeper.Position)
	local sum = 0
	local before = keeper.PenguinHead.CFrame
	fake.run(4)
	check("the shopkeeper stands still while you look", (keeper.PenguinHead.CFrame.Position - before.Position).Magnitude < 1e-4 and (keeper.PenguinHead.CFrame.LookVector - before.LookVector).Magnitude < 1e-4)
	local moved, out = 0, 0
	for i = 1, 30 do
		before = keeper.PenguinHead.CFrame
		lookAt(shop.counter.Position + Vector3.new(-60, 0, -140))
		fake.run(1)
		lookAt(shop.keeper.Position)
		moved += if (keeper.PenguinHead.CFrame.LookVector - before.LookVector).Magnitude > 0.02 then 1 else 0
		out += if (keeper.PenguinHead.CFrame.Position - shop.keeper.Position).Magnitude > 9 then 1 else 0
	end
	check("look away, and the next time it stands differently", moved > 24, moved)
	check("sometimes it is not behind the counter any more", out > 2 and out < 16, out)

	-- shopping
	lookAt(shop.keeper.Position)
	fake.fire(workspace.Lobby.ShopSpot.ShopPrompt, "Triggered", a)
	fake.run(2)
	check("the shop opens", panel.Visible and not gui.Enter.Visible and find("GIFT SHOP") ~= nil)
	local twin = looks:FindFirstChild("You")
	check("you see yourself", twin ~= nil and (camera.CFrame.Position - twin.HumanoidRootPart.CFrame.Position).Magnitude < 14)
	local screen = camera.CFrame:PointToObjectSpace(twin.HumanoidRootPart.CFrame.Position)
	check("on the left, so the menu does not cover you", screen.Z < 0 and screen.X / -screen.Z < -0.15, screen.X / -screen.Z)
	check("you stand still while you shop", a.Character.Humanoid.WalkSpeed == 0)
	click("Soggy costume")
	local function costume(name)
		for _, folder in twin:GetChildren() do
			if string.find(folder.Name, "^" .. name .. "Costume") then
				return folder
			end
		end
		return nil
	end
	check("you can try on the Soggy costume", costume("Soggy") ~= nil and modifier(twin.Head) == 1)
	check("but it costs more than you have", find("50 more tickets needed") ~= nil)
	click("50 more tickets")
	check("it tells you how to get tickets", find("Every hour you survive") ~= nil)
	check("so nothing happens", has(a) == 300 and Shop.worn(a, "Costume").id == "Me")
	click("Penguin costume")
	check("the penguin costume fits into your budget", costume("Penguin") ~= nil and costume("Soggy") == nil and find("BUY   200 tickets") ~= nil)
	check("only you see that", workspace:FindFirstChild("PenguinCostume1Looks") == nil and not ghost(a))
	click("BUY   200")
	fake.run(0.5)
	check("bought!", has(a) == 100 and find("100 tickets") ~= nil and find("YOU HAVE THIS ON") ~= nil and find("No refunds") ~= nil and fake.played[Config.Sounds.Coin[1]] == 1)
	click("LIGHTS")
	click("Red light")
	local beam = twin:FindFirstChild("TryBeam")
	check("the red light shines red", beam ~= nil and beam.Spot.Enabled and beam.Spot.Color.R > 0.95 and beam.Spot.Color.G < 0.4 and twin:FindFirstChild("Torch") ~= nil)
	click("RINGS")
	check("no flashlight when you look at rings", not beam.Spot.Enabled and find("Red light") == nil and gui.Panel.Row5.Visible == false)
	click("Melon ring")
	local ring = twin:FindFirstChild("RingMelon")
	check("the melon ring is around you", ring ~= nil and (ring.CFrame.Position - twin.HumanoidRootPart.CFrame.Position).Magnitude < 1.5 and ring.Transparency == 0)
	click("BUY   80")
	fake.run(0.5)
	click("X")
	check("the shop closes", not panel.Visible and looks:FindFirstChild("You") == nil and a.Character.Humanoid.WalkSpeed == Config.Lobby.Walk and tostring(camera.CameraType) == "Enum.CameraType.Custom", tostring(camera.CameraType))
	fake.place(a, Layout.lobby.start.Position + UP)
	fake.run(1.5)
	local mine
	for _, thing in workspace:GetChildren() do
		if string.find(thing.Name, "^PenguinCostume") then
			mine = thing
		end
	end
	check("now everybody sees you as a penguin, with a melon", mine ~= nil and looks:FindFirstChild("RingMelon") ~= nil and ghost(a))
	fake.fire(gui.Enter, "Activated")
	fake.run(1)
	check("the little button opens the shop, too", panel.Visible)
	fake.place(a, Layout.lobby.pads[1] + UP)
	fake.run(1)
	check("on a pad the shop closes, so you can choose", not panel.Visible and not gui.Enter.Visible and a.PlayerGui.LobbyMenu.Panel.Visible)
end

if part == "wear" then
	local a, b = fake.join("Ann", 1), fake.join("Bo", 2)
	fake.client()
	fake.run(9)
	local function costumes(name)
		local out = {}
		for _, thing in workspace:GetChildren() do
			if string.find(thing.Name, "^" .. name .. "Costume") then
				table.insert(out, thing)
			end
		end
		return out
	end
	workspace.Soggy.CFrame = CFrame.new(-60, 0, -40)
	fake.place(a, Vector3.new(-40, 3, 20), Vector3.xAxis)
	fake.place(b, Vector3.new(-28, 3, 20), -Vector3.xAxis)
	fake.run(1)
	check("nobody wears a costume", #costumes("") == 0 and not ghost(b))
	local tool = fake.game:GetService("ReplicatedStorage").Flashlight:Clone()
	tool.Parent = b.Character
	b:SetAttribute("Owned", ",Soggy,Donut,")
	b:SetAttribute("Costume", "Soggy")
	fake.run(1)
	local suit = costumes("Soggy")[1]
	check("your friend looks like Soggy", suit ~= nil and ghost(b))
	check("and still holds a flashlight", modifier(tool.Handle) ~= 1)
	local low, high = math.huge, -math.huge
	for _, piece in suit:GetChildren() do
		if piece:IsA("MeshPart") then
			low, high = math.min(low, piece.CFrame.Y - piece.Size.Y / 2), math.max(high, piece.CFrame.Y + piece.Size.Y / 2)
		end
	end
	local ground = fake.at(b).Y - 3
	low, high = low - ground, high - ground
	check("the feet are on the ground, and it is as tall as a player", math.abs(low) < 0.6 and high > 4.5 and high < 7, string.format("%.1f to %.1f", low, high))
	local function spread(seconds, speed) -- how much the feet move
		local least, most = math.huge, -math.huge
		for i = 1, seconds * 30 do
			b.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(-speed, 0, 0)
			fake.run(1 / 30)
			local x = suit.SoggyFootL.CFrame.X
			least, most = math.min(least, x), math.max(most, x)
		end
		return most - least
	end
	local still, walk = spread(2, 0), spread(2, 12)
	check("the legs walk when your friend walks", still < 0.25 and walk > 0.4, string.format("%.2f %.2f", still, walk))
	b.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	b:SetAttribute("Swim", "Donut")
	fake.run(0.5)
	check("no ring yet: you have to find it on the island", workspace.ParkLooks:FindFirstChild("RingDonut") == nil)
	b:SetAttribute("Ring", true)
	fake.run(0.5)
	local donut = workspace.ParkLooks:FindFirstChild("RingDonut")
	check("the donut ring, big enough for a duck", donut ~= nil and donut.Size.X > 4.7, donut and donut.Size.X)
	b:SetAttribute("Hidden", 2)
	fake.run(0.5)
	check("in a cabin nobody sees the costume", suit.Parent == nil and donut.Transparency == 1)
	b:SetAttribute("Hidden", nil)
	fake.run(0.5)
	check("and then it is back", suit.Parent ~= nil and donut.Transparency == 0)
	b:SetAttribute("Costume", "Me")
	fake.run(0.5)
	check("costume off: your friend is your friend again", #costumes("Soggy") == 0 and not ghost(b))

	-- and me
	a:SetAttribute("Owned", ",Guard,Red,Croc,")
	a:SetAttribute("Costume", "Guard")
	a:SetAttribute("Light", "Red")
	a:SetAttribute("Swim", "Croc")
	fake.run(0.5)
	local beam = workspace.MyBeam:GetChildren()[1]
	check("my red light", beam.Color.R > 0.95 and beam.Color.G < 0.4 and math.abs(beam.Range - 48) < 0.1 and math.abs(beam.Brightness - 6.3) < 0.1, beam.Brightness)
	local mine = costumes("Guard")[1]
	check("I am the Lifeguard, without his hook", mine ~= nil and mine:FindFirstChild("GuardHead") ~= nil and mine:FindFirstChild("GuardHook") == nil)
	a:SetAttribute("Hidden", 1)
	fake.run(0.5)
	check("when I hide, I don't see my own costume", mine.Parent == nil)
	a:SetAttribute("Hidden", nil)
	fake.run(0.5)
	fake.fire(remotes.Caught, "OnClientEvent", "Soggy", 1.2, 1.4)
	fake.run(0.5)
	check("and not in a jump scare", mine.Parent == nil and ghost(a))
	fake.run(8)
	a:SetAttribute("Costume", "Me")
	fake.run(1)
	check("after that I am myself again", not ghost(a))
	a:SetAttribute("Costume", "Guard")
	-- tickets pop up
	local function says(text)
		for _, thing in a.PlayerGui.Screen:GetDescendants() do
			if thing:IsA("TextLabel") and string.find(thing.Text, text, 1, true) and thing.TextTransparency < 0.5 then
				return true
			end
		end
		return false
	end
	a:SetAttribute("Tickets", 20)
	fake.run(2)
	check("nothing pops up when you come in", not says("tickets"))
	a:SetAttribute("Tickets", 35)
	fake.run(2.5)
	check("+15 tickets", says("+15 tickets"))
	fake.run(6)
	check("and it goes away", not says("tickets"))
	a:SetAttribute("Ring", true)
	a:SetAttribute("Tickets", 175)
	fake.fire(remotes.Escaped, "OnClientEvent", "Drain", 1, 4, true)
	fake.run(5)
	local scene = workspace:FindFirstChild("EndingScene")
	local film = false
	for _, thing in scene:GetChildren() do
		film = film or string.find(thing.Name, "^GuardCostume") ~= nil
	end
	check("in the film you wear your costume and your ring", film and scene:FindFirstChild("RingCroc") ~= nil and modifier(scene.You.Head) == 1)
	fake.run(3)
	check("+140 tickets for the way out", says("+140 tickets") and says("YOU GOT OUT"))
	fake.run(20)
	local left = 0
	for _, thing in workspace:GetDescendants() do
		left += if string.find(thing.Name, "^GuardCostume") then 1 else 0
	end
	check("after the film only the costume you wear is left", left == 1 and workspace:FindFirstChild("EndingScene") == nil, left)
	fake.leave(b)
	fake.run(0.5)
	check("a friend who leaves takes the ring along", workspace.ParkLooks:FindFirstChild("RingDonut") == nil)
end

if part == "studio" then
	local a = fake.join("Ann", 1)
	fake.server()
	fake.client()
	fake.run(5)
	check("in Studio you have lots of tickets to try everything", has(a) == Config.Tickets.Studio, has(a))
	ask(a, "buy", "Soggy")
	ask(a, "buy", "Search")
	check("and you can buy things", has(a) == Config.Tickets.Studio - 600 and Shop.worn(a, "Costume").id == "Soggy", has(a))
	check("but that is not saved", fake.saved.player_1 == nil or (fake.saved.player_1.tickets or 0) == 0)
	fake.fire(a.PlayerGui.ShopMenu.Enter, "Activated")
	fake.run(1)
	check("the shop is open", a.PlayerGui.ShopMenu.Panel.Visible)
	fake.place(a, Layout.lobby.pads[2] + UP)
	fake.run(0.5)
	fake.fire(remotes.Pad, "OnServerEvent", a, "open", 1, false)
	fake.run(20)
	check("the night begins, and the shop is gone", a:GetAttribute("InPark") == true and a.PlayerGui:FindFirstChild("ShopMenu") == nil and workspace:FindFirstChild("LobbyLooks") == nil)
	local suits = 0
	for _, thing in workspace:GetChildren() do
		suits += if string.find(thing.Name, "^SoggyCostume") then 1 else 0
	end
	check("you are still dressed as Soggy", suits == 1 and has(a) == Config.Tickets.Studio - 600, suits)
	local tool = a.Character:FindFirstChild("Flashlight")
	check("with the searchlight in your hand", tool ~= nil and tool.Handle.Light.Range == 60 and math.abs(workspace.MyBeam:GetChildren()[1].Brightness - 14) < 0.1, tool and workspace.MyBeam:GetChildren()[1].Brightness)
	check("without falling out of the world", fake.at(a).Y > 1)
end

fake.run(0.5)
print(`errors: {#fake.errors}`)
for i = 1, math.min(5, #fake.errors) do
	print(fake.errors[i])
end
print(if good and #fake.errors == 0 then "ALL GOOD" else "NOT GOOD")
require("@lune/process").exit(if good and #fake.errors == 0 then 0 else 1)
