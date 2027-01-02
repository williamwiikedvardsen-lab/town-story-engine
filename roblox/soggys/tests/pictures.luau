-- Saves real moments from the game (where the camera, Soggy and you are), so art/night.py can draw them.
-- Run: lune run tests/pictures <folder>         (shots.json: Soggy, Chomps and the wave pool)
--      lune run tests/pictures <folder> river   (river.json: the penguins)
--      lune run tests/pictures <folder> under   (under.json: the staff basement, the Lifeguard and the two endings)
--      lune run tests/pictures <folder> lobby   (lobby.json: the lobby, on a phone screen)
--      lune run tests/pictures <folder> shop    (shop.json: the gift shop, on a phone screen)
--      lune run tests/pictures <folder> dressed (dressed.json: costumes and swim rings in the park)

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local folder, which = require("@lune/process").args[1], require("@lune/process").args[2]
if which == "lobby" or which == "shop" then
	fake.where = "lobby"
end
local workspace = fake.game:GetService("Workspace")
local soggy = workspace.Soggy
local me = fake.join("Tester", 1)
local root, humanoid = me.Character.HumanoidRootPart, me.Character:FindFirstChildOfClass("Humanoid")
local Layout, Ride = fake.module("Layout"), fake.module("Ride")
local shots = {}

local function numbers(frame)
	return { frame:GetComponents() }
end
local models = fake.game:GetService("ReplicatedStorage").Models
local Shop = fake.module("Shop")
local friends = {} -- players you can see in the park
local function dressed(player)
	return Shop.worn(player, "Costume").who ~= nil
end
local function costumes() -- the folders with the costumes players wear
	local out = {}
	for _, folder in workspace:GetChildren() do
		if string.find(folder.Name, "Costume%d+Looks$") then
			table.insert(out, folder.Name)
		end
	end
	return out
end
local function save(name, hideMe)
	local parts = {}
	local function add(part, always)
		local data = models:FindFirstChild(part.Name)
		if data and part.Transparency < 0.97 and (always or data:GetAttribute("Who") or data:GetAttribute("Moves") or data:GetAttribute("Floats")) then
			local size = part.Size
			table.insert(parts, { name = part.Name, at = numbers(part.CFrame), size = { size.X, size.Y, size.Z }, clear = part.Transparency, tint = { part.Color.R * 255, part.Color.G * 255, part.Color.B * 255 } })
		end
	end
	local folders = { "SoggyLooks", "ChompsLooks", "ParkLooks", "EndingScene", "GuardLooks" }
	for i = 1, #Layout.cellar.costumes do
		table.insert(folders, "Soggy" .. (200 + i) .. "Looks")
	end
	for i = 1, 5 + #Layout.river.statues do
		table.insert(folders, "Penguin" .. (if i > 5 then i + 5 else i) .. "Looks")
	end
	table.move(costumes(), 1, #costumes(), #folders + 1, folders)
	for _, folder in folders do
		if workspace:FindFirstChild(folder) then
			for _, part in if folder == "EndingScene" then workspace[folder]:GetDescendants() else workspace[folder]:GetChildren() do
				if part:IsA("BasePart") then
					add(part, folder == "EndingScene")
				end
			end
		end
	end
	local scene = workspace:FindFirstChild("EndingScene")
	local people = {}
	for _, friend in friends do
		if not dressed(friend) then
			table.insert(people, numbers(friend.Character.HumanoidRootPart.CFrame))
		end
	end
	shots[name] = { people = people,
		parts = parts, camera = numbers(fake.camera.CFrame), fov = fake.camera.FieldOfView, me = numbers(if scene and scene:FindFirstChild("You") then scene.You.HumanoidRootPart.CFrame else root.CFrame), sit = humanoid.Sit, show = not hideMe and not dressed(me),
		beam = numbers(workspace.MyBeam.CFrame), torch = workspace.MyBeam:GetChildren()[1].Enabled, glow = workspace.MyBeam:GetChildren()[3].Enabled,
		eyes = workspace.ParkLooks.CrocEyes.Color.R, creek = scene ~= nil, tunnel = which == "river", under = which == "under" and workspace.Lights.Cellar1.Light.Enabled, beacon = workspace.TruckSpot.Light.Enabled,
	}
end

-- ---------- the lobby ----------
if which == "lobby" or which == "shop" then
	fake.saved.player_1 = { tickets = 420 }
	local players = { me, fake.join("LunaPlays", 2), fake.join("Max", 3), fake.join("Kiwi", 4) }
	me.DisplayName = "You"
	local camera, remotes = fake.camera, fake.game:GetService("ReplicatedStorage").Remotes
	camera.ViewportSize = roblox.Vector2.new(844, 390) -- a phone, held sideways
	fake.server()
	fake.client()
	fake.run(4)
	local UP, pads = Vector3.new(0, 3.2, 0), Layout.lobby.pads

	-- where everything on the screen is, in pixels
	local function screen()
		local out = {}
		local function walk(thing, x, y, w, h, scale)
			for _, child in thing:GetChildren() do
				if child:IsA("GuiObject") and child.Visible then
					local own = child:FindFirstChildOfClass("UIScale")
					local k = scale * (if own then own.Scale else 1)
					local size, at, anchor = child.Size, child.Position, child.AnchorPoint
					local cw, ch = (size.X.Scale * w / k * k + size.X.Offset * k), (size.Y.Scale * h + size.Y.Offset * k)
					local cx, cy = x + at.X.Scale * w + at.X.Offset * scale - anchor.X * cw, y + at.Y.Scale * h + at.Y.Offset * scale - anchor.Y * ch
					local text = (child:IsA("TextLabel") or child:IsA("TextButton")) and child.Text or ""
					local c, tc = child.BackgroundColor3, if text ~= "" then child.TextColor3 else child.BackgroundColor3
					table.insert(out, {
						at = { cx, cy, cw, ch }, back = { c.R, c.G, c.B, 1 - child.BackgroundTransparency }, text = text, round = child:FindFirstChildOfClass("UICorner") ~= nil,
						ink = { tc.R, tc.G, tc.B, if text ~= "" then 1 - child.TextTransparency else 0 }, big = if text ~= "" then child.TextSize * k else 0, z = child.ZIndex,
						typed = text ~= "" and string.find(child.FontFace.Family, "SpecialElite") ~= nil,
						side = if text ~= "" then string.match(tostring(child.TextXAlignment), "%a+$") else nil,
					})
					walk(child, cx, cy, cw, ch, k)
				end
			end
		end
		for _, name in { "LobbyMenu", "ShopMenu", "Screen" } do
			local gui = me.PlayerGui:FindFirstChild(name)
			if gui then -- (drawn in the order they were made, like in Roblox)
				walk(gui, 0, 0, camera.ViewportSize.X, camera.ViewportSize.Y, 1)
			end
		end
				return out
	end
	local function picture(name, hideMe)
		local parts, signs, people = {}, {}, {}
		local everything = workspace.LobbyLooks:GetDescendants()
		for _, folder in costumes() do
			table.move(workspace[folder]:GetDescendants(), 1, #workspace[folder]:GetDescendants(), #everything + 1, everything)
		end
		for _, part in everything do
			if part:IsA("MeshPart") and part.Transparency < 0.97 then
				table.insert(parts, { name = part.Name, at = numbers(part.CFrame), size = { part.Size.X, part.Size.Y, part.Size.Z }, clear = part.Transparency, tint = { part.Color.R * 255, part.Color.G * 255, part.Color.B * 255 } })
			elseif part:FindFirstChild("SurfaceGui") then
				for _, label in part.SurfaceGui:GetChildren() do
					if label.Text ~= "" then
						local c = label.TextColor3
						table.insert(signs, { at = numbers(part.CFrame), y = (0.5 - label.Position.Y.Scale) * part.Size.Y, big = label.TextSize / part.SurfaceGui.PixelsPerStud, text = label.Text, color = { c.R * 255, c.G * 255, c.B * 255 }, wide = part.Size.X * 0.94, typed = string.find(label.FontFace.Family, "SpecialElite") ~= nil })
					end
				end
			end
		end
		for i, player in players do
			if not (hideMe and i == 1) and not dressed(player) then
				table.insert(people, numbers(player.Character.HumanoidRootPart.CFrame))
			end
		end
		local glows = {}
		for i, at in pads do
			local c = workspace.Lobby.Pads["Pad" .. i].Light.Color
			table.insert(glows, { at = { at.X, at.Y + 2, at.Z }, color = { c.R * 255, c.G * 255, c.B * 255 } })
		end
		local lamps, twin, beam = {}, workspace.LobbyLooks:FindFirstChild("You"), nil
		for _, spot in workspace.Lobby.Lights:GetChildren() do
			if string.find(spot.Name, "^Shop") then
				local at, c = spot.CFrame.Position, spot.Light.Color
				table.insert(lamps, { at = { at.X, at.Y, at.Z }, color = { c.R * 255, c.G * 255, c.B * 255 }, power = spot.Light.Brightness * spot.Light.Range })
			end
		end
		if twin then
			local at = twin.TryLamp.CFrame.Position
			table.insert(lamps, { at = { at.X, at.Y, at.Z }, color = { 255, 222, 180 }, power = 20 })
		end
		if twin and twin:FindFirstChild("TryBeam") and twin.TryBeam.Spot.Enabled then
			local c = twin.TryBeam.Spot.Color
			beam = { at = numbers(twin.TryBeam.CFrame), color = { c.R * 255, c.G * 255, c.B * 255 }, power = twin.TryBeam.Spot.Brightness }
		end
		if twin then
			twin = if twin.Head.LocalTransparencyModifier == 1 then nil else numbers(twin.HumanoidRootPart.CFrame)
		end
		shots[name] = { lamps = lamps, twin = twin, beam = beam, lobby = true, parts = parts, signs = signs, people = people, glows = glows, screen = screen(), view = { 844, 390 }, camera = numbers(camera.CFrame), fov = camera.FieldOfView,
			eyes = 0, water = workspace.Lobby.Pads.Pad1.Jets.Water.Enabled and 1 or 0 }
	end
	if which == "shop" then
		local shop = Layout.lobby.shop
		local gui = me.PlayerGui.ShopMenu
		local function click(text)
			for _, thing in gui:GetDescendants() do
				if (thing:IsA("TextLabel") or thing:IsA("TextButton")) and string.find(thing.Text, text, 1, true) then
					fake.fire(if thing:IsA("TextButton") then thing else thing.Parent, "Activated")
					break
				end
			end
			fake.run(0.6)
		end
		players[2]:SetAttribute("Owned", ",Penguin,Donut,")
		players[2]:SetAttribute("Costume", "Penguin")
		players[2]:SetAttribute("Swim", "Donut")
		local front = shop.at * CFrame.new(-3, 3.2, -15)
		fake.place(me, front.Position, shop.at.LookVector * -1 + Vector3.new(0, -0.05, 0))
		fake.place(players[2], (shop.at * CFrame.new(4.2, 3.2, -8.5)).Position, shop.at.LookVector + Vector3.new(0.4, 0, 0))
		fake.place(players[3], Layout.lobby.pads[2] + UP)
		fake.place(players[4], Layout.lobby.pads[4] + UP)
		fake.run(2)
		picture("gifts")
		fake.place(players[2], (shop.at * CFrame.new(-2, 3.2, -8)).Position, -shop.at.LookVector)
		gui.Enter.Name = "Enter"
		fake.fire(gui.Enter, "Activated")
		fake.run(2)
		click("Soggy costume")
		picture("tryon")
		click("LIGHTS")
		click("No costume")
		click("Red light")
		click("COSTUMES")
		click("No costume")
		click("LIGHTS")
		picture("trylight")
		click("RINGS")
		click("Baby croc")
		fake.run(0.4)
		picture("tryring")
		click("X")
		fs.writeFile(folder .. "/shop.json", serde.encode("json", shots))
		print("saved, errors: " .. #fake.errors)
		return
	end
	local function say(player, ...)
		fake.fire(remotes.Pad, "OnServerEvent", player, ...)
	end
	for i, at in { Vector3.new(-157, 3.2, 3), pads[4] + UP, pads[6] + UP + Vector3.new(-1, 0, 2), pads[6] + UP + Vector3.new(1, 0, -2) } do
		fake.place(players[i], at, Vector3.xAxis)
	end
	fake.run(1)
	say(players[3], "open", 4, false)
	say(players[2], "open", 2, true)
	me.CameraMinZoomDistance = 12
	fake.run(9)
	picture("lot")
	fake.place(me, pads[5] + UP, Vector3.new(1, 0, 0.25))
	fake.run(1)
	for _, b in me.PlayerGui.LobbyMenu.Panel:GetDescendants() do
		if b:IsA("TextButton") and (b.Text == "4" or b.Text == "FRIENDS ONLY") then
			fake.fire(b, "Activated")
		end
	end
	fake.run(0.5)
	picture("menu")
	say(me, "open", 4, false)
	fake.place(players[3], pads[5] + UP + Vector3.new(2.5, 0, -2), Vector3.xAxis)
	fake.place(players[4], pads[5] + UP + Vector3.new(1.5, 0, 3), Vector3.xAxis)
	fake.run(6)
	picture("group")
	fs.writeFile(folder .. "/lobby.json", serde.encode("json", shots))
	print("saved, errors: " .. #fake.errors)
	return
end

-- Only the player's side runs; here we move Soggy's invisible part by hand.
local speed = 0
local function act(state, at, facing, seconds, pace, target)
	soggy:SetAttribute("State", state)
	soggy:SetAttribute("Target", if target then 1 else 0)
	local flat = Vector3.new(facing.X, 0, facing.Z).Unit
	for i = 1, math.ceil(seconds * 30) do
		local left = seconds - i / 30
		soggy.CFrame = CFrame.lookAlong(at - flat * left * (pace or 0), flat)
		fake.run(1 / 30)
	end
end
fake.fps = 30
local function stand(at, facing)
	fake.place(me, at, facing)
	fake.run(0.5)
end

-- ---------- costumes ----------
if which == "dressed" then
	local a, b, c = fake.join("LunaPlays", 2), fake.join("Max", 3), fake.join("Kiwi", 4)
	friends = { a, b, c }
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - 20)
	fake.client()
	fake.run(9)
	local function wear(player, costume, swim, at, facing, speed)
		player:SetAttribute("Costume", costume)
		player:SetAttribute("Swim", swim)
		player:SetAttribute("Ring", swim ~= nil)
		fake.place(player, at, facing)
		player.Character.HumanoidRootPart.AssemblyLinearVelocity = facing.Unit * (speed or 0)
	end
	me.CameraMinZoomDistance, me.CameraMaxZoomDistance = 0.5, 0.5
	local here, way = Vector3.new(-50, 3, 40), Vector3.new(-0.74, 0, -0.67).Unit
	local right = Vector3.new(-way.Z, 0, way.X)
	local function spot(ahead, side) return here + way * ahead + right * side end
	-- your friend comes to you... and who is that behind them?
	fake.place(b, Vector3.new(0, 500, 0))
	fake.place(c, Vector3.new(0, 500, 0))
	stand(here, way + Vector3.new(0, 0.06, 0))
	for i = 1, 41 do
		wear(a, "Soggy", nil, spot(7.5, 1.9), -way, 12)
		soggy:SetAttribute("State", "Patrol")
		soggy.CFrame = CFrame.lookAlong(spot(14 + (41 - i) * 0.25, -3) - Vector3.new(0, 3, 0), (right * 0.3 - way).Unit)
		fake.run(1 / 30)
	end
	save("twins", true)
	-- all of you, with your rings
	soggy.CFrame = CFrame.new(60, 0, -40)
	wear(a, "Soggy", "Melon", spot(9.5, -5), -way)
	wear(b, "Guard", "Donut", spot(10.5, 0.2), -way)
	wear(c, "Penguin", "Croc", spot(9.5, 5.2), -way)
	stand(here, way + Vector3.new(0, 0.02, 0))
	fake.run(2)
	save("party", true)
	fs.writeFile(folder .. "/dressed.json", serde.encode("json", shots))
	print("saved, errors: " .. #fake.errors)
	return
end

-- ---------- Penguin River ----------
if which == "river" then
	local HOUR, river = fake.module("Config").Night.HourSeconds, Layout.river
	local penguins = workspace.Penguins
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - 2.1 * HOUR)
	fake.client()
	fake.run(9)
	local UP = Vector3.new(0, 3, 0)
	local function put(i, at, toward) -- one penguin, looking at something
		penguins["Penguin" .. i].CFrame = CFrame.lookAlong(at, Vector3.new(toward.X - at.X, 0, toward.Z - at.Z).Unit)
	end
	local door = Vector3.new(river.doors[1].mid, 0, river.doors[1].z)
	soggy.CFrame = CFrame.new(-60, 0, -40)
	stand(door + Vector3.new(6, 3, -17), Vector3.new(-0.36, 0.2, 1))
	save("river")

	-- the hall: 13 of them, and 5 are not made of plastic
	local hall = river.patrol[5]
	stand(Vector3.new(4, 3, 112), Vector3.new(-1, 0, 0.16))
	save("parade", true)

	-- you look back, and one of them is right there
	local at = Vector3.new(-8, 3, 110)
	local back = Vector3.new(1, 0, -0.1).Unit
	fake.place(me, at, -back)
	put(1, at - UP + back * 5.6 + Vector3.new(0, 0, 0.9), at)
	put(2, at - UP + back * 13 + Vector3.new(0, 0, -4.5), at)
	put(4, at - UP + back * 20 + Vector3.new(0, 0, 3), at)
	fake.run(1)
	fake.place(me, at, back)
	fake.run(0.5)
	save("behind", true)

	-- Soggy does not fit in
	fake.place(me, door + Vector3.new(0.5, 3, 15), -Vector3.zAxis)
	act("Search", door + Vector3.new(0, 0, -5), Vector3.zAxis, 3.4, 0)
	save("door", true)
	soggy.CFrame = CFrame.new(-60, 0, -40)

	-- from inside a cabin you see them walk
	local number = #Layout.cabins
	local cabin = Layout.cabins[number]
	me:SetAttribute("Hidden", number)
	fake.place(me, (cabin * CFrame.new(0, 3.3, 0.9)).Position)
	root.Anchored = true
	for i = 1, 45 do
		for k = 1, 3 do
			local side = (i / 30 - 1.5) * 6 + ({ 1.5, 7.5, -5 })[k]
			local spot = cabin * CFrame.new(side, 0, ({ -9, -13, -17 })[k])
			penguins["Penguin" .. k].CFrame = CFrame.lookAlong(spot.Position, cabin.RightVector)
		end
		fake.run(1 / 30)
	end
	save("cabin", true)
	me:SetAttribute("Hidden", nil)
	root.Anchored = false

	-- too late
	fake.place(me, at, -back)
	for k = 1, 3 do
		put(k, at - UP + back * (3 + k) + Vector3.new(0, 0, k * 2 - 4), at)
	end
	fake.run(0.5)
	fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Penguins", 2.3, 2.3)
	fake.run(0.6)
	save("peck", true)
	fs.writeFile(folder .. "/river.json", serde.encode("json", shots))
	print("saved, errors: " .. #fake.errors)
	return
end

-- ---------- the staff basement ----------
if which == "under" then
	local HOUR, cellar = fake.module("Config").Night.HourSeconds, Layout.cellar
	local guard, UP = workspace.Guard, Vector3.new(0, 3, 0)
	soggy.CFrame = CFrame.new(-60, 0, -40)
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - 3.0 * HOUR + 9 * 1)
	fake.client()
	fake.run(11)
	-- what the Lifeguard does, by hand. He walks `pace` studs per second and ends at `at`.
	local function he(what, at, toward, seconds, pace)
		guard:SetAttribute("State", what)
		guard:SetAttribute("Snores", false)
		local way = Vector3.new(toward.X - at.X, 0, toward.Z - at.Z).Unit
		for i = 1, math.ceil(seconds * 30) do
			guard.CFrame = CFrame.lookAlong(at - way * (seconds - i / 30) * (pace or 0), way)
			fake.run(1 / 30)
		end
	end
	local function me_(at, toward)
		fake.place(me, at + UP, Vector3.new(toward.X - at.X, toward.Y - at.Y - 3, toward.Z - at.Z))
		fake.run(0.5)
	end
	me_(Vector3.new(39, 0, 27), Vector3.new(50, 5, 18.5))
	save("hut")
	me_(Vector3.new(47.5, cellar.floor, 38), Vector3.new(45.7, cellar.floor + 5, 52))
	he("Sleep", cellar.chair.Position, (cellar.chair * CFrame.new(0, 0, -9)).Position, 1)
	save("sleep", true)
	me_(Vector3.new(47.5, 0, 19), Vector3.new(74, cellar.floor + 1, 19))
	he("Listen", cellar.landing + Vector3.new(-1, 0, 0), Vector3.new(40, 0, 19), 2.2)
	save("stairs", true)
	me_(Vector3.new(53, cellar.floor, 27), Vector3.new(78, cellar.floor + 5, 27))
	he("Hunt", Vector3.new(63, cellar.floor, 27.2), Vector3.new(50, 0, 27), 2.1, 11)
	save("hunt", true)
	me_(Vector3.new(55, cellar.floor, -19), Vector3.new(59, cellar.floor + 4, -32))
	guard.CFrame = cellar.chair
	fake.run(1)
	save("costumes", true)
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - (4.72 + 6 / HOUR) * HOUR)
	me_(Vector3.new(60, 0, -16), Vector3.new(80, 6, -24))
	for _ = 1, 60 do
		if workspace.TruckSpot.Light.Enabled then
			break
		end
		fake.run(1 / 30)
	end
	save("arms")
	me_(Vector3.new(50, cellar.floor, 27), Vector3.new(78, cellar.floor + 5, 27))
	guard.CFrame = CFrame.new(55, cellar.floor, 27)
	fake.run(0.5)
	guard:SetAttribute("State", "Catch")
	fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Guard", 3.4, 3.4)
	fake.run(0.6)
	save("grab", true)
	fake.run(8)
	guard:SetAttribute("State", "Sleep")
	fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Escaped, "OnClientEvent", "Truck", 2, 4, true)
	fake.run(6.3)
	save("truck")
	fake.run(12)
	fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Escaped, "OnClientEvent", "Staff", 3, 4, true)
	fake.run(6)
	save("bus1", true)
	fake.run(5)
	save("bus2", true)
	fs.writeFile(folder .. "/under.json", serde.encode("json", shots))
	print("saved, errors: " .. #fake.errors)
	return
end

fake.client()
fake.run(9)
save("start")
stand(Vector3.new(-26, -1, 9), Vector3.new(10, 0, -9))
fake.run(6)
save("statue")
stand(Vector3.new(-50, 3, 40), Vector3.new(-1, 0, -0.9))
act("Patrol", Vector3.new(-64, 0, 29), Vector3.new(0.5, 0, 1), 2, 7.5)
save("walk")
stand(Vector3.new(-22, 3, -34), Vector3.new(1, 0, 0.05))
act("Chase", Vector3.new(-6, 0, -32.5), Vector3.new(-1, 0, 0), 2.03, 18, true)
save("chase")
soggy.CFrame = CFrame.new(-60, 0, -40)
soggy:SetAttribute("State", "Patrol")
fake.place(me, Vector3.new(60, 47, -19.5), Vector3.zAxis)
fake.run(1.5)
save("ride1")
fake.run(1.9)
save("ride2")
fake.run(6)
me:SetAttribute("Hidden", 2)
fake.place(me, (Layout.cabins[2] * CFrame.new(0, 3.3, 0.9)).Position)
root.Anchored = true
fake.run(1)
local front = Layout.cabins[2] * CFrame.new(0.8, 0, -7.5)
act("Search", front.Position, -front.LookVector, 2.6, 0)
save("hide", true)
me:SetAttribute("Hidden", nil)
root.Anchored = false
stand(Vector3.new(-40, 3, -40), Vector3.zAxis)
act("Chase", Vector3.new(-40, 0, -33), Vector3.new(0, 0, -1), 1, 15, true)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Soggy", 0.8, 1.4)
soggy:SetAttribute("State", "Catch")
fake.run(0.55)
save("scare", true)

-- the wave pool: here we move the time and Chomps by hand
fake.run(8)
soggy:SetAttribute("Target", 0)
soggy:SetAttribute("State", "Patrol")
soggy.CFrame = CFrame.new(-60, 0, 30)
if not workspace.MyBeam:GetChildren()[1].Enabled then
	fake.press("Light", true)
end
local chomps = workspace.Chomps
local HOUR = fake.module("Config").Night.HourSeconds
local function setTime(time)
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - time * HOUR)
end
local function float(at, facing, seconds, moving)
	for i = 1, math.ceil(seconds * 30) do
		fake.walking = true
		fake.place(me, at - facing * (seconds - i / 30) * (moving or 0), facing)
		root.AssemblyLinearVelocity = facing * (moving or 0)
		fake.run(1 / 30)
	end
end
local function croc(state, at, toward)
	chomps:SetAttribute("State", state)
	chomps.CFrame = CFrame.lookAlong(at, Vector3.new(toward.X, 0, toward.Z).Unit)
end
setTime(1 + 1.3 / HOUR)
croc("Drift", Vector3.new(10, -4, -130), Vector3.zAxis)
stand(Vector3.new(-3, 3, -56), Vector3.new(0.24, 0, -1))
save("gate")
setTime(1.1)
stand(Vector3.new(4, 3, -93), Vector3.new(-0.1, 0, -1))
fake.run(1)
save("bay")
local north = -Vector3.zAxis
croc("Stalk", Vector3.new(9, -4, -130), Vector3.new(-0.25, 0, 1))
float(Vector3.new(4, -3.6, -113), Vector3.new(0.21, 0, -1).Unit, 1.5, 7)
save("eyes")
croc("Dive", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.9, 5)
croc("Lunge", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.24, 0)
save("lunge")
me:SetAttribute("Ring", true)
setTime(1.5)
workspace:SetAttribute("Waves", workspace:GetServerTimeNow())
croc("Drift", Vector3.new(-30, -4, -120), Vector3.zAxis)
float(Vector3.new(6, -3.6, -139), north, 5.2, 4)
save("waves")
me:SetAttribute("Ring", nil)
workspace:SetAttribute("Waves", nil)
croc("Catch", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.2, 0)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Chomps", 1.2, 1.4)
fake.run(0.6)
save("bite", true)
fake.run(8)
me:SetAttribute("Ring", true)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Escaped, "OnClientEvent", "Drain", 1, 2, true)
fake.run(7.4)
save("creek")

fs.writeFile(folder .. "/shots.json", serde.encode("json", shots))
print("saved, errors: " .. #fake.errors)
