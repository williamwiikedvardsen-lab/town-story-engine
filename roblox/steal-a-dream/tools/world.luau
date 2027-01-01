-- Builds the map: six bases, the safe line and the giant bedroom. It is saved inside the game file,
-- so it can also be changed by hand in Roblox Studio.

local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local UDim2, Enum = roblox.UDim2, roblox.Enum
local rgb, v3 = Color3.fromRGB, Vector3.new

local function rad(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function make(class, parent, properties)
	local object = Instance.new(class)
	for name, value in properties do
		object[name] = value
	end
	object.Parent = parent
	return object
end

-- shape: "box", "ball" (can be egg shaped) or "cyl" (long along X)
local function part(parent, name, shape, size, at, color, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "ball" then
		make("SpecialMesh", p, { MeshType = Enum.MeshType.Sphere })
	end
	for key, value in extra or {} do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local SOFT = { CanCollide = false, CanQuery = false, CanTouch = false }

local function sign(parent, face, words, color, pixels)
	local gui = make("SurfaceGui", parent, { Name = "Gui", Face = face, PixelsPerStud = pixels or 40, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud })
	local label = make("TextLabel", gui, {
		Name = "Label", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = words, TextScaled = true,
		TextColor3 = color, FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json"),
	})
	make("UIStroke", label, { Thickness = 4, Color = rgb(48, 34, 92) })
	return label
end

local function star(parent, at, size, color)
	for i = 0, 1 do
		part(parent, "Star", "box", v3(size, size, 0.4), at * rad(0, 0, i * 45), color, { Material = Enum.Material.Neon, CanCollide = false })
	end
end

local PLOT_COLORS = { rgb(255, 145, 165), rgb(255, 185, 105), rgb(250, 222, 110), rgb(130, 220, 150), rgb(115, 195, 255), rgb(195, 150, 255) }

local function plot(parent, number, x)
	local color = PLOT_COLORS[number]
	local pale = color:Lerp(rgb(255, 255, 255), 0.55)
	local folder = make("Folder", parent, { Name = "Plot" .. number })
	folder:SetAttribute("Owner", 0)
	part(folder, "Floor", "box", v3(36, 1, 44), v3(x, -0.35, 30), pale, { Material = Enum.Material.Fabric })
	part(folder, "Edge", "box", v3(38, 0.9, 46), v3(x, -0.4, 30), color)

	-- archway with the player's name
	for _, side in { -1, 1 } do
		part(folder, "Post", "cyl", v3(17, 1.6, 1.6), CFrame.new(x + side * 17.5, 8.5, 8) * rad(0, 0, 90), color)
		part(folder, "PostTop", "ball", v3(2.8, 2.8, 2.8), v3(x + side * 17.5, 17.5, 8), rgb(255, 235, 150), { Material = Enum.Material.Neon })
	end
	local board = part(folder, "Sign", "box", v3(34, 4.5, 1), v3(x, 15.5, 8), color)
	sign(board, Enum.NormalId.Front, "Empty Base", rgb(255, 255, 255))

	-- bed
	local bed = make("Folder", folder, { Name = "Bed" })
	part(bed, "Frame", "box", v3(9, 1.6, 13), v3(x - 5.5, 0.9, 44.5), rgb(165, 110, 80))
	part(bed, "Mattress", "box", v3(8.4, 1.2, 12.2), v3(x - 5.5, 2.1, 44.4), rgb(255, 250, 245))
	part(bed, "Blanket", "box", v3(8.8, 1.3, 8), v3(x - 5.5, 2.3, 42.2), color)
	part(bed, "Fold", "box", v3(8.9, 1.35, 1.4), v3(x - 5.5, 2.35, 45.6), rgb(255, 255, 255))
	part(bed, "Pillow", "ball", v3(6.4, 1.9, 3.2), v3(x - 5.5, 3.1, 48.6), rgb(255, 255, 255))
	part(bed, "Headboard", "box", v3(9.6, 6.5, 0.9), v3(x - 5.5, 3.3, 51.3), rgb(165, 110, 80))
	part(bed, "HeadboardTop", "cyl", v3(0.9, 9.6, 9.6), CFrame.new(x - 5.5, 5.4, 51.3) * rad(0, 90, 0), rgb(165, 110, 80))

	-- treadmill
	local treadmill = make("Folder", folder, { Name = "Treadmill" })
	part(treadmill, "Belt", "box", v3(6, 0.9, 11), v3(x + 6.5, 0.6, 43.5), rgb(60, 55, 80))
	for _, side in { -1, 1 } do
		part(treadmill, "Rail", "box", v3(0.8, 1.2, 11.4), v3(x + 6.5 + side * 3.3, 0.75, 43.5), color)
		part(treadmill, "Pole", "box", v3(0.5, 5, 0.5), v3(x + 6.5 + side * 3.3, 3.2, 48.8), rgb(235, 235, 245))
	end
	local screen = part(treadmill, "Screen", "box", v3(7.1, 1.9, 0.6), CFrame.new(x + 6.5, 5.9, 48.9) * rad(15, 0, 0), rgb(60, 55, 80))
	sign(screen, Enum.NormalId.Front, "TRAIN", rgb(150, 225, 255))

	-- pillows for the dreams
	local slots = make("Folder", folder, { Name = "Slots" })
	for i = 1, 8 do
		local side = if i % 2 == 1 then -1 else 1
		local z = 13 + math.floor((i - 1) / 2) * 8
		local pad = part(slots, "Slot" .. i, "cyl", v3(0.9, 5.2, 5.2), CFrame.new(x + side * 14.2, 0.5, z), color)
		pad.CFrame = pad.CFrame * rad(0, 0, 90)
		pad:SetAttribute("Dream", "")
		pad:SetAttribute("Mutation", "")
		pad:SetAttribute("Born", 0)
		part(folder, "PadGlow", "cyl", v3(0.3, 5.7, 5.7), CFrame.new(x + side * 14.2, 0.3, z) * rad(0, 0, 90), rgb(255, 255, 255), { Material = Enum.Material.Neon, CanCollide = false })
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = v3(6, 0.2, 6)
	spawn.CFrame = CFrame.new(x, 0.15, 27)
	spawn.Color = color
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = folder
end

local function toyBlock(parent, at, size, color, letter)
	local block = part(parent, "ToyBlock", "box", v3(size, size, size), at, color)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		sign(block, face, letter, rgb(255, 255, 255), 20).Parent.Name = "Letter"
	end
end

local function crayon(parent, at, length, color)
	part(parent, "Crayon", "cyl", v3(length, 4, 4), at, color)
	part(parent, "CrayonPaper", "cyl", v3(length * 0.6, 4.2, 4.2), at, color:Lerp(rgb(255, 255, 255), 0.35))
	part(parent, "CrayonTip", "ball", v3(6, 3, 3), at * CFrame.new(length / 2, 0, 0), color)
end

local function monsterBed(parent, number, x, z, color)
	local folder = make("Folder", parent, { Name = "Bed" .. number })
	part(folder, "Rug", "cyl", v3(0.12, 25, 25), CFrame.new(x, 0.08, z) * rad(0, 0, 90), color:Lerp(rgb(255, 255, 255), 0.45), SOFT)
	part(folder, "Cushion", "cyl", v3(0.9, 14, 14), CFrame.new(x, 0.45, z) * rad(0, 0, 90), color, SOFT)
	for i = 0, 13 do
		local angle = i / 14 * math.pi * 2
		-- leave the front open so you can see its face
		if math.sin(angle) < 0.75 then
			part(folder, "Rim", "ball", v3(4.2, 2.8, 4.2), v3(x + math.cos(angle) * 7, 1, z + math.sin(angle) * 7), color:Lerp(rgb(255, 255, 255), if i % 2 == 0 then 0.2 else 0), SOFT)
		end
	end
	local monster = part(folder, "Monster", "box", v3(4, 4, 4), v3(x, 0.4, z), rgb(255, 255, 255), SOFT)
	monster.Transparency = 1
	monster.CastShadow = false
	for name, value in { State = "Sleep", StateAt = 0, Bubble = "", Mutation = "", Target = 0, Angry = false } do
		monster:SetAttribute(name, value)
	end
	make("ProximityPrompt", monster, {
		Name = "Prompt", ActionText = "Take the dream", ObjectText = "Sleepy Puppy", HoldDuration = 0.4,
		MaxActivationDistance = 14, RequiresLineOfSight = false, Enabled = false,
	})
end

return function(workspace)
	local map = make("Folder", workspace, { Name = "Map" })

	-- home
	local home = make("Folder", map, { Name = "Home" })
	part(home, "Floor", "box", v3(280, 2, 64), v3(0, -1.1, 30), rgb(112, 92, 182))
	for i = 0, 22 do
		local x = -132 + i * 12
		part(home, "Cloud", "ball", v3(19, 13 + (i * 7 % 5) * 2, 12), v3(x, 3, 63), rgb(240, 236, 255):Lerp(rgb(200, 185, 255), (i % 3) / 3))
	end
	for _, side in { -1, 1 } do
		part(home, "Wall", "box", v3(2, 60, 64), v3(side * 139, 25, 30), rgb(112, 92, 182), { Transparency = 1 })
		for i = 0, 5 do
			part(home, "Cloud", "ball", v3(12, 13 + (i % 2) * 4, 17), v3(side * 138, 3, 6 + i * 11), rgb(240, 236, 255):Lerp(rgb(200, 185, 255), (i % 3) / 3))
		end
	end
	part(home, "BackWall", "box", v3(280, 60, 2), v3(0, 25, 62), rgb(112, 92, 182), { Transparency = 1 })

	local plots = make("Folder", map, { Name = "Plots" })
	for i = 1, 6 do
		plot(plots, i, -110 + (i - 1) * 44)
	end

	-- the safe line
	part(map, "SafeLine", "box", v3(276, 0.25, 1.6), v3(0, 0.05, 0), rgb(140, 255, 190), { Material = Enum.Material.Neon, CanCollide = false })
	for i = 0, 2 do
		local words = part(map, "SafeWords", "box", v3(1, 1, 1), v3(-88 + i * 88, 5, 0), rgb(140, 255, 190), SOFT)
		words.Transparency = 1
		local gui = make("BillboardGui", words, { Size = UDim2.fromScale(20, 4), LightInfluence = 0, MaxDistance = 260 })
		local label = make("TextLabel", gui, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "SAFE LINE", TextScaled = true,
			TextColor3 = rgb(170, 255, 205), FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json"),
		})
		make("UIStroke", label, { Thickness = 3, Color = rgb(48, 34, 92) })
	end

	-- level 1: a giant's bedroom
	local level = make("Folder", map, { Name = "Level1" })
	part(level, "Floor", "box", v3(280, 2, 212), v3(0, -1.1, -106), rgb(138, 110, 205), { Material = Enum.Material.Fabric })
	for i = 0, 13 do
		if i % 2 == 0 then
			part(level, "Stripe", "box", v3(20, 0.1, 212), v3(-130 + i * 20, -0.1, -106), rgb(150, 122, 216), { Material = Enum.Material.Fabric, CanCollide = false })
		end
	end
	for _, side in { -1, 1 } do
		part(level, "SideWall", "box", v3(2, 64, 212), v3(side * 139, 31, -106), rgb(104, 128, 220))
		for i = 0, 10 do
			part(level, "WallStripe", "box", v3(0.3, 64, 9), v3(side * 137.9, 31, -10 - i * 19), rgb(122, 148, 235))
		end
		part(level, "Skirting", "box", v3(1.4, 5, 212), v3(side * 137.5, 2.5, -106), rgb(245, 240, 255))
	end
	part(level, "EndWall", "box", v3(280, 64, 2), v3(0, 31, -212), rgb(104, 128, 220))
	for i = 0, 14 do
		part(level, "WallStripe", "box", v3(9, 64, 0.3), v3(-133 + i * 19, 31, -210.9), rgb(122, 148, 235))
	end
	part(level, "Skirting", "box", v3(280, 5, 1.4), v3(0, 2.5, -210.5), rgb(245, 240, 255))

	-- door to level 2
	local door = make("Folder", level, { Name = "Door" })
	part(door, "Frame", "box", v3(34, 46, 2), v3(0, 23, -210), rgb(245, 240, 255))
	part(door, "Door", "box", v3(28, 42, 1), v3(0, 21, -208.8), rgb(255, 150, 190))
	for _, y in { 11, 31 } do
		part(door, "Panel", "box", v3(20, 15, 0.5), v3(0, y, -208.2), rgb(255, 175, 208))
	end
	part(door, "Knob", "ball", v3(3, 3, 3), v3(11.5, 21, -207), rgb(255, 215, 90))
	local board = part(door, "Board", "box", v3(44, 9, 1.5), v3(0, 52, -208.5), rgb(255, 120, 170))
	sign(board, Enum.NormalId.Back, "LEVEL 2: CANDY LAND (coming soon)", rgb(255, 255, 255))

	-- windows with the moon outside
	for _, side in { -1, 1 } do
		local window = make("Folder", level, { Name = "Window" })
		part(window, "Frame", "box", v3(44, 36, 1.6), v3(side * 72, 36, -210), rgb(245, 240, 255))
		part(window, "Sky", "box", v3(40, 32, 1), v3(side * 72, 36, -209.3), rgb(38, 36, 92))
		if side < 0 then
			part(window, "Moon", "cyl", v3(0.5, 15, 15), CFrame.new(-76, 38, -208.7) * rad(0, 90, 0), rgb(255, 243, 190), { Material = Enum.Material.Neon })
		end
		for i = 0, 5 do
			star(window, CFrame.new(side * 72 - 16 + (i * 13 % 33), 24 + (i * 11 % 25), -208.7), 1.1 + i % 3 * 0.4, rgb(255, 250, 215))
		end
		part(window, "BarAcross", "box", v3(40, 1.2, 1), v3(side * 72, 36, -208.4), rgb(245, 240, 255))
		part(window, "BarDown", "box", v3(1.2, 32, 1), v3(side * 72, 36, -208.4), rgb(245, 240, 255))
		for _, edge in { -1, 1 } do
			part(window, "Curtain", "ball", v3(11, 46, 4), v3(side * 72 + edge * 25, 34, -207), rgb(255, 140, 150))
		end
	end

	-- the beds
	local beds = make("Folder", level, { Name = "Beds" })
	local colors = { rgb(255, 130, 150), rgb(120, 190, 255), rgb(255, 200, 100), rgb(140, 220, 160) }
	for i = 1, 8 do
		monsterBed(beds, i, -112 + (i - 1) * 32, if i % 2 == 0 then -160 else -136, colors[(i - 1) % 4 + 1])
	end

	-- giant toys along the sides, out of the way of the running
	local toys = make("Folder", level, { Name = "Toys" })
	toyBlock(toys, CFrame.new(-126, 7, -28) * rad(0, 20, 0), 14, rgb(255, 120, 130), "Z")
	toyBlock(toys, CFrame.new(-127, 6, -46) * rad(0, -12, 0), 12, rgb(255, 200, 90), "Z")
	toyBlock(toys, CFrame.new(-126, 18.5, -36) * rad(0, 38, 0), 10, rgb(110, 205, 255), "z")
	toyBlock(toys, CFrame.new(127, 7, -70) * rad(0, -18, 0), 14, rgb(140, 220, 150), "A")
	toyBlock(toys, CFrame.new(126, 20, -71) * rad(0, 24, 0), 11, rgb(200, 150, 255), "B")
	crayon(toys, CFrame.new(-127, 2, -84) * rad(0, 78, 0), 30, rgb(255, 110, 120))
	crayon(toys, CFrame.new(-121, 2, -88) * rad(0, 97, 0), 26, rgb(90, 190, 255))
	crayon(toys, CFrame.new(127, 2, -112) * rad(0, 85, 0), 30, rgb(255, 190, 70))
	for i, color in { rgb(255, 110, 120), rgb(255, 180, 80), rgb(250, 225, 100), rgb(130, 215, 150), rgb(110, 185, 255) } do
		part(toys, "Ring", "cyl", v3(3.4, 22 - i * 2.6, 22 - i * 2.6), CFrame.new(124, i * 3.4 - 1.7, -28) * rad(0, 0, 90), color)
	end
	part(toys, "RingTop", "ball", v3(6, 6, 6), v3(124, 19.5, -28), rgb(255, 245, 235))
	for i, color in { rgb(90, 130, 235), rgb(255, 130, 120), rgb(255, 205, 100) } do
		local at = CFrame.new(-60 + i, i * 4 - 2, -196) * rad(0, i * 9 - 18, 0)
		part(toys, "Book", "box", v3(30, 4, 20), at, color)
		part(toys, "Pages", "box", v3(29, 2.8, 19.4), at * CFrame.new(1, 0, 0.8), rgb(255, 250, 235))
	end
	-- the night light
	part(toys, "LampFoot", "cyl", v3(2, 13, 13), CFrame.new(62, 1, -196) * rad(0, 0, 90), rgb(255, 170, 110))
	part(toys, "LampPole", "cyl", v3(20, 2, 2), CFrame.new(62, 11, -196) * rad(0, 0, 90), rgb(245, 240, 255))
	local lamp = part(toys, "LampLight", "ball", v3(18, 14, 18), v3(62, 24, -196), rgb(255, 236, 170), { Material = Enum.Material.Neon })
	make("PointLight", lamp, { Range = 60, Brightness = 2, Color = rgb(255, 225, 160) })
	for i = 0, 11 do
		star(level, CFrame.new((i * 47 % 250) - 125, 44 + i * 5 % 14, -209.5), 2.2, rgb(255, 235, 150))
	end
	return map
end
