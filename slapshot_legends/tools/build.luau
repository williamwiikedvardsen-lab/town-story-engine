-- Builds SlapshotLegends.rbxl (and a parts list used for preview pictures). Run: lune run tools/build
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local R = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = R.Instance, R.Vector3, R.CFrame, R.Color3, R.Enum
local Config = require("../src/Config")
local game = Instance.new("DataModel")
local S = function(n) return game:GetService(n) end
local workspace = S("Workspace")
local rgb = Color3.fromRGB
local M = Enum.Material

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do o[k] = v end
	o.Parent = parent
	return o
end
local function part(parent, name, size, cf, color, material, extra)
	local p = new("Part", parent, { Name = name, Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Anchored = true,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	for k, v in extra or {} do p[k] = v end
	return p
end
local V, C = Vector3.new, CFrame.new
local luau = require("@lune/luau")
local UP = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder up
local RED, BLUE, WHITE = rgb(216, 38, 47), rgb(31, 95, 191), rgb(244, 249, 252)
local INK, CREAM, GOLD, WOOD, DARKWOOD = rgb(22, 32, 44), rgb(255, 246, 227), rgb(246, 184, 28), rgb(164, 108, 64), rgb(104, 66, 40)
local SNOW, PINE, STONE = rgb(244, 249, 252), rgb(44, 104, 78), rgb(150, 160, 172)
local BANGERS = R.Font.new("rbxasset://fonts/families/Bangers.json")
local env = { Instance = Instance, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum, UDim2 = R.UDim2, Font = R.Font, math = math, tostring = tostring, table = table }
local Gear = luau.load(fs.readFile("src/Gear.luau"), { environment = env })()
local decor = { CanCollide = false, CastShadow = false }


local function wedge(parent, name, size, cf, color, material)
	return new("WedgePart", parent, { Name = name, Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Anchored = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
end
local function ball(parent, name, d, pos, color, material, squash) -- squash = {x, y, z} sizes
	local p = part(parent, name, squash or V(d, d, d), C(pos), color, material, { CanCollide = false })
	new("SpecialMesh", p, { MeshType = Enum.MeshType.Sphere })
	return p
end
local function disc(parent, name, d, h, pos, color, material, extra)
	local p = part(parent, name, V(h, d, d), C(pos) * UP, color, material, { Shape = Enum.PartType.Cylinder })
	for k, v in extra or {} do p[k] = v end
	return p
end
-- words on one side of a part
local function words(p, face, str, color, font, name)
	local sg = new("SurfaceGui", p, { Name = "Sign", Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 25, LightInfluence = 0.6 })
	return new("TextLabel", sg, { Name = name or "Text", Size = R.UDim2.fromScale(0.94, 0.9), Position = R.UDim2.fromScale(0.03, 0.05), BackgroundTransparency = 1, Text = str, TextScaled = true, TextColor3 = color, FontFace = font or BANGERS })
end
local F = Enum.NormalId


-- ------------------------------------------------ rink
local L, W, K = Config.RINK_X, Config.RINK_Z, Config.CORNER
local arena = new("Model", workspace, { Name = "Arena" })
local world = new("Model", workspace, { Name = "World" })
local ICE = rgb(214, 234, 243)
part(world, "Ground", V(1100, 4, 1100), C(0, -2.7, 100), SNOW, M.Snow)
part(arena, "Apron", V(216, 1.2, 114), C(0, -1, 0), rgb(120, 132, 146), M.Concrete)
part(arena, "Ice", V(2 * (L - K), 2, 2 * W), C(0, -1, 0), ICE, M.SmoothPlastic, { Reflectance = 0.08 })
for _, s in { -1, 1 } do
	part(arena, "Ice", V(K, 2, 2 * (W - K)), C(s * (L - K / 2), -1, 0), ICE, M.SmoothPlastic, { Reflectance = 0.08 })
	for _, t in { -1, 1 } do
		part(arena, "IceCorner", V(1.99, 2 * K, 2 * K), C(s * (L - K), -1, t * (W - K)) * UP, ICE, M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Reflectance = 0.08 })
	end
end
local function line(x, z, sx, sz, color, h)
	return part(arena, "Line", V(sx, 0.04, sz), C(x, h or 0.03, z), color, M.SmoothPlastic, decor)
end
local function circle(x, z, r, color, n, w)
	for i = 1, n do
		local a = i / n * 2 * math.pi
		part(arena, "Circle", V(w or 0.6, 0.04, 2 * math.pi * r / n + 0.15), C(x, 0.04, z) * CFrame.Angles(0, -a, 0) * C(r, 0, 0), color, M.SmoothPlastic, decor)
	end
end
line(0, 0, 1.6, 2 * W, RED)
for i = -11, 11 do line(0, i * 3.9, 0.7, 1.6, WHITE, 0.035) end
math.randomseed(3)
for _ = 1, 46 do -- skate marks
	local x, z = (math.random() * 2 - 1) * 82, (math.random() * 2 - 1) * 34
	part(arena, "Scratch", V(5 + math.random() * 9, 0.03, 0.1), C(x, 0.012, z) * CFrame.Angles(0, math.random() * 3.1, 0), rgb(240, 249, 253), M.SmoothPlastic, decor)
end
for _, s in { -1, 1 } do
	line(s * 28, 0, 1.8, 2 * W, BLUE)
	line(s * Config.GOAL_X, 0, 0.5, 2 * W - 9, RED)
	disc(arena, "Crease", 19, 0.05, V(s * (Config.GOAL_X - 0.5), 0.02, 0), rgb(120, 186, 232), nil, decor)
	for _, t in { -1, 1 } do
		circle(s * 55, t * 22, 12, RED, 36)
		disc(arena, "Spot", 2.8, 0.05, V(s * 55, 0.04, t * 22), RED, nil, decor)
		for _, q in { -1, 1 } do line(s * 55 + q * 3, t * 22, 0.4, 4.5, RED) end
	end
end
-- centre logo painted in the ice
disc(arena, "Logo", 27, 0.05, V(0, 0.04, 0), BLUE, nil, decor)
disc(arena, "Logo", 25.4, 0.05, V(0, 0.05, 0), CREAM, nil, decor)
disc(arena, "Logo", 23.5, 0.05, V(0, 0.06, 0), RED, nil, decor)
for i, t in { "SLAPSHOT", "LEGENDS" } do
	local p = part(arena, "LogoText", V(i == 1 and 21 or 19, 0.05, 7.4), C(i == 1 and 3.9 or -3.9, 0.1, 0) * CFrame.Angles(0, -math.pi / 2, 0), RED, nil, decor)
	p.Transparency = 1
	words(p, F.Top, t, CREAM)
end

-- boards with (made up) sponsors, and glass
local pts = {}
for q = 0, 3 do
	local cx = (q == 0 or q == 3) and L - K or -(L - K)
	local cz = q < 2 and W - K or -(W - K)
	for i = 0, 8 do
		local a = (q + i / 8) * math.pi / 2
		table.insert(pts, V(cx + math.cos(a) * K, 0, cz + math.sin(a) * K))
	end
end
local ads = { { "POLAR POP", BLUE, CREAM }, { "MAMMOTH MILK", CREAM, INK }, { "PUCK'S PIZZA", RED, CREAM }, { "FROSTY COCOA", rgb(104, 66, 40), CREAM }, { "YETI BOOTS", GOLD, INK }, { "SNOWCAT TIRES", INK, GOLD } }
for i, a in pts do
	local b = pts[i % #pts + 1]
	local len = (b - a).Magnitude
	if len > 0.1 then
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b)
		local right = (cf * C(1, 0, 0)).Position - mid
		local side = right:Dot(V(mid.X, 0, mid.Z).Unit) > 0 and 1 or -1
		local team = mid.X > 30 and BLUE or mid.X < -30 and RED or GOLD
		part(arena, "Board", V(1, 4.4, len + 0.3), cf * C(side * 0.5, 2, 0), WHITE)
		part(arena, "Kick", V(1.1, 0.7, len + 0.3), cf * C(side * 0.5, 0.35, 0), GOLD, nil, decor)
		part(arena, "Rail", V(1.5, 0.5, len + 0.5), cf * C(side * 0.5, 4.3, 0), team, nil, decor)
		part(arena, "Glass", V(0.25, 6, len + 0.1), cf * C(side * 0.6, 7.5, 0), rgb(200, 232, 245), M.Glass, { Transparency = 0.86, CastShadow = false })
		part(arena, "Barrier", V(1, 60, len + 0.3), cf * C(side * 0.6, 30, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
		for k = 0, math.max(1, math.floor(len / 11.5)) do
			part(arena, "GlassPost", V(0.45, 6.2, 0.35), cf * C(side * 0.6, 7.5, -len / 2 + k * len / math.max(1, math.floor(len / 11.5))), rgb(70, 84, 100), M.Metal, decor)
		end
		if len > 100 then
			local n = 6
			for k = 1, n do
				local ad = ads[k]
				local p = part(arena, "Ad", V(0.1, 2.5, 19), cf * C(side * -0.06, 2.35, (k - (n + 1) / 2) * 22), ad[2], nil, decor)
				words(p, side > 0 and F.Left or F.Right, ad[1], ad[3])
			end
		end
	end
end
-- goals: round posts and a real net
for _, s in { -1, 1 } do
	local g = new("Model", arena, { Name = s > 0 and "BlueGoal" or "RedGoal" })
	local gx, h, d = Config.GOAL_X, Config.GOAL_HALF, Config.GOAL_DEPTH
	local function pipe(a, b, r, color, mat)
		local len = (b - a).Magnitude
		return part(g, "Pipe", V(len, r, r), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), color, mat, { Shape = Enum.PartType.Cylinder, CanCollide = r > 0.5 })
	end
	for _, t in { -1, 1 } do
		local z = t * (h + 0.3)
		pipe(V(s * gx, 0, z), V(s * gx, 7.3, z), 0.75, RED)
		ball(g, "Joint", 0.78, V(s * gx, 7.3, z), RED)
		pipe(V(s * gx, 7.3, z), V(s * (gx + d * 0.55), 7, z), 0.4, CREAM)
		pipe(V(s * (gx + d * 0.55), 7, z), V(s * (gx + d), 0.3, z), 0.4, CREAM)
		pipe(V(s * gx, 0.25, z), V(s * (gx + d), 0.25, z), 0.5, RED)
		part(g, "SideWall", V(d, 7, 0.4), C(s * (gx + d / 2), 3.5, z), WHITE, nil, { Transparency = 1, CastShadow = false })
		for i = 1, 5 do pipe(V(s * (gx + i * d / 6), 0.2, z), V(s * (gx + i * d / 6), i < 4 and 7.1 or 7 - (i - 3) * 2.3, z), 0.1, WHITE) end
		for i = 1, 5 do pipe(V(s * gx, i * 1.2, z), V(s * (gx + d * (1 - 0.45 * i / 6)), i * 1.2, z), 0.1, WHITE) end
	end
	pipe(V(s * gx, 7.3, -h - 0.3), V(s * gx, 7.3, h + 0.3), 0.75, RED)
	pipe(V(s * (gx + d * 0.55), 7, -h - 0.3), V(s * (gx + d * 0.55), 7, h + 0.3), 0.4, CREAM)
	pipe(V(s * (gx + d), 0.25, -h - 0.3), V(s * (gx + d), 0.25, h + 0.3), 0.5, RED)
	part(g, "BackWall", V(0.4, 7, 2 * h + 1), C(s * (gx + d - 0.6), 3.5, 0), WHITE, nil, { Transparency = 1, CastShadow = false })
	for i = 0, 12 do local z = -h + i * h / 6; pipe(V(s * (gx + d), 0.2, z), V(s * (gx + d * 0.55), 7, z), 0.1, WHITE); pipe(V(s * (gx + d * 0.55), 7, z), V(s * gx, 7.3, z), 0.1, WHITE) end
	for i = 1, 6 do local k = i / 7; pipe(V(s * (gx + d * (1 - 0.45 * k)), 7 * k, -h - 0.3), V(s * (gx + d * (1 - 0.45 * k)), 7 * k, h + 0.3), 0.1, WHITE) end
	part(g, "GoalBlock", V(1, 12, 2 * h), C(s * (gx + 0.7), 6, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
end

-- ------------------------------------------------ nature and building blocks
local function tree(x, z, h)
	local m = new("Model", world, { Name = "Pine" })
	disc(m, "Trunk", h * 0.1, h * 0.3, V(x, h * 0.12 - 0.7, z), DARKWOOD, M.Wood)
	for i = 0, 4 do
		local d = h * (0.56 - i * 0.105)
		local y = h * (0.26 + i * 0.16) - 0.7
		disc(m, "Branch", d, h * 0.1, V(x, y, z), i % 2 == 0 and PINE or rgb(54, 122, 90), nil, { CanCollide = false })
		disc(m, "Branch", d * 0.8, h * 0.08, V(x, y + h * 0.07, z), i % 2 == 0 and PINE or rgb(54, 122, 90), nil, { CanCollide = false })
		disc(m, "TreeSnow", d * 0.72, h * 0.03, V(x, y + h * 0.115, z), SNOW, nil, { CanCollide = false })
	end
	ball(m, "Top", h * 0.1, V(x, h * 1.06 - 0.7, z), SNOW)
end
local function mound(x, z, a, b, h)
	ball(world, "Mound", 0, V(x, -0.9, z), SNOW, M.Snow, V(a, h, b))
end
local function person(parent, x, y, z, yaw, shirt, skin, hat)
	local f = new("Model", parent, { Name = "Fan" })
	local cf = C(x, y, z) * CFrame.Angles(0, yaw, 0)
	local function p(n, size, off, color) return part(f, n, size, cf * off, color, nil, decor) end
	p("Body", V(1.7, 1.9, 0.95), C(0, 0.95, 0), shirt)
	p("Legs", V(1.6, 0.7, 1.6), C(0, 0.1, -0.5), INK)
	local cheer = math.random() < 0.3 and 2.7 or 0.5
	for _, t in { -1, 1 } do p("Arm", V(0.6, 1.7, 0.6), C(t * 1.16, 1.6, 0) * CFrame.Angles(cheer, 0, 0) * C(0, -0.7, 0), shirt) end
	p("Head", V(1.15, 1.15, 1.15), C(0, 2.5, 0), skin)
	p("Scarf", V(1.3, 0.35, 1.25), C(0, 1.95, 0), hat)
	p("Beanie", V(1.25, 0.55, 1.25), C(0, 3.05, 0), hat)
	ball(f, "Pom", 0.55, (cf * C(0, 3.5, 0)).Position, CREAM)
end

-- wooden stands on both long sides, with snowy roofs
math.randomseed(7)
local shirts = { RED, BLUE, GOLD, CREAM, rgb(60, 140, 100), rgb(196, 104, 52), rgb(70, 90, 120) }
local skins = { rgb(255, 214, 180), rgb(222, 170, 125), rgb(150, 100, 70), rgb(95, 62, 44) }
local crowd = new("Model", workspace, { Name = "Crowd" })
for _, s in { -1, 1 } do
	for row = 1, 4 do
		local z, top = s * (W + 7 + row * 6), 1.5 + row * 3.2
		part(arena, "Step", V(180, 0.8, 6), C(0, top - 0.4, z), row % 2 == 0 and WOOD or rgb(150, 98, 58), M.WoodPlanks)
		part(arena, "Riser", V(180, 3.2, 0.5), C(0, top - 1.8, z - s * 2.9), DARKWOOD, M.WoodPlanks)
		part(arena, "Bench", V(178, 0.5, 1.8), C(0, top + 1.2, z + s * 1), row % 2 == 0 and RED or BLUE, nil, decor)
		for i = -18, 18 do
			if math.random() < 0.68 then
				person(crowd, i * 4.7 + math.random() - 0.5, top + 1.5, z + s * 0.9, s > 0 and 0 or math.pi, shirts[math.random(#shirts)], skins[math.random(#skins)], shirts[math.random(#shirts)])
			end
		end
	end
	local back = s * (W + 35)
	part(arena, "BackWall", V(184, 26, 1), C(0, 12, back), WOOD, M.WoodPlanks)
	for i = -6, 6 do part(arena, "Beam", V(1.6, 30, 1.6), C(i * 15, 14, back), DARKWOOD, M.Wood, decor) end
	for i = -3, 3 do
		part(arena, "Post", V(1.4, 27, 1.4), C(i * 30, 13, s * (W + 9)), DARKWOOD, M.Wood, decor)
	end
	local roof = C(0, 28.5, s * (W + 21)) * CFrame.Angles(s * math.rad(-7), 0, 0)
	part(arena, "Roof", V(190, 1, 34), roof, RED, M.WoodPlanks)
	part(arena, "RoofSnow", V(188, 1.3, 31), roof * C(0, 1, 0), SNOW, M.Snow, decor)
	for i = -15, 15 do -- pennants
		wedge(arena, "Pennant", V(0.2, 2.6, 2.6), C(i * 6, 24.6, s * (W + 4)) * CFrame.Angles(0, math.pi / 2, math.pi), ({ RED, CREAM, BLUE, GOLD })[i % 4 + 1]).CanCollide = false
	end
	part(arena, "PennantRope", V(188, 0.15, 0.15), C(0, 26, s * (W + 4)), INK, nil, decor)
	-- end scoreboards
	local x = s * 128
	for _, t in { -1, 1 } do part(arena, "BoardPost", V(2, 30, 2), C(x + s * 1, 14, t * 18), DARKWOOD, M.Wood) end
	part(arena, "BoardFrame", V(2, 18, 52), C(x, 25, 0), DARKWOOD, M.WoodPlanks)
	part(arena, "BoardSnow", V(3.6, 1.4, 54), C(x, 34.4, 0), SNOW, M.Snow, decor)
	local face = s > 0 and F.Left or F.Right
	local front = x - s * 1.1
	local function pane(name, w, hh, y, z, color, str, tc, tag)
		local p = part(arena, name, V(0.3, hh, w), C(front, y, z), color, nil, decor)
		words(p, face, str, tc, nil, tag)
	end
	pane("Title", 48, 5, 30.5, 0, INK, "SLAPSHOT LEGENDS", GOLD)
	pane("ScoreRed", 14, 9, 22.5, s * -16, RED, "0", CREAM, "Red")
	pane("ScoreTime", 17, 9, 22.5, 0, INK, "3:00", CREAM, "Time")
	pane("ScoreBlue", 14, 9, 22.5, s * 16, BLUE, "0", CREAM, "Blue")
	for _, t in { -1, 1 } do -- floodlights
		disc(arena, "LampPole", 1.4, 46, V(s * 104, 22, t * 58), rgb(70, 84, 100), M.Metal)
		local head = part(arena, "LampHead", V(2, 7, 11), CFrame.lookAt(V(s * 103, 46, t * 57), V(0, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0), rgb(70, 84, 100), M.Metal, decor)
		for a = -1, 1 do for b = -1, 1, 2 do
			local p = disc(arena, "Bulb", 2.6, 0.5, V(0, 0, 0), rgb(255, 244, 214), M.Neon, decor)
			p.CFrame = head.CFrame * C(1.1, b * 1.6, a * 3.3)
		end end
	end
	for _ = 1, 16 do mound(s * (112 + math.random() * 60), (math.random() * 2 - 1) * 90, 18 + math.random() * 24, 18 + math.random() * 20, 5 + math.random() * 5) end
	for i = -6, 6 do tree(s * (142 + math.random() * 40), i * 15 + math.random() * 8, 20 + math.random() * 16) end
	for i = -11, 11 do tree(i * 15 + math.random() * 8, -(118 + math.random() * 40), 20 + math.random() * 18) end
end
-- mountains all around
math.randomseed(11)
local PEAK = CFrame.Angles(0, 0, math.rad(54.74)) * CFrame.Angles(0, math.rad(45), 0) -- a cube standing on its corner
for i = 1, 30 do
	local a = i / 30 * 2 * math.pi
	local r, size = 400 + (i % 3) * 55, 120 + math.random() * 90
	local h = size * 0.866
	local turn = CFrame.Angles(0, math.random() * 6, 0)
	local y = -size * (0.25 + math.random() * 0.2)
	local x, z = math.cos(a) * r, 100 + math.sin(a) * r
	part(world, "Mountain", V(size, size, size), C(x, y, z) * turn * PEAK, ({ rgb(104, 128, 154), rgb(120, 144, 168), rgb(136, 158, 180) })[i % 3 + 1], M.Slate, { CanCollide = false, CastShadow = false })
	local cap = size * 0.4
	part(world, "Peak", V(cap, cap, cap), C(x, y + h - cap * 0.866 + 1.5, z) * turn * PEAK, SNOW, nil, decor)
end

-- ------------------------------------------------ lobby: a little winter town beside the stadium
local lobby = new("Model", workspace, { Name = "Lobby" })
local LZ = 190
disc(lobby, "Plaza", 112, 1.2, V(0, -0.9, LZ), rgb(176, 186, 196), M.Slate)
disc(lobby, "PlazaRing", 46, 1.2, V(0, -0.82, LZ), rgb(140, 152, 166), M.Slate)
part(lobby, "Path", V(30, 1.2, 60), C(0, -0.88, 118), rgb(160, 171, 183), M.Slate)
local function sign(parent, size, cf, str, bg, color, tag)
	local p = part(parent, "SignBoard", size, cf, bg, nil, decor)
	words(p, F.Front, str, color, nil, tag)
	return p
end
-- statue in the middle
disc(lobby, "Plinth", 16, 3, V(0, 1, LZ), STONE, M.Slate)
disc(lobby, "Plinth", 12, 3, V(0, 3.6, LZ), rgb(186, 196, 206), M.Slate)
disc(lobby, "PlinthPuck", 11, 2, V(0, 6, LZ), INK)
-- stadium gate
local GATE = 92
for _, t in { -1, 1 } do
	part(lobby, "GatePost", V(6, 26, 6), C(t * 19, 12, GATE), WOOD, M.WoodPlanks)
	part(lobby, "GateCap", V(8, 1.6, 8), C(t * 19, 25.6, GATE), SNOW, M.Snow, decor)
	part(lobby, "GateBand", V(6.4, 2, 6.4), C(t * 19, 18, GATE), t < 0 and RED or BLUE, nil, decor)
	part(lobby, "Banner", V(4.4, 11, 0.3), C(t * 19, 10.5, GATE + 3.3), t < 0 and RED or BLUE, M.Fabric, decor)
	ball(lobby, "BannerPuck", 0, V(t * 19, 11, GATE + 3.5), CREAM, nil, V(3, 3, 0.4))
end
part(lobby, "GateBeam", V(48, 8, 4), C(0, 24, GATE), DARKWOOD, M.WoodPlanks)
part(lobby, "GateSnow", V(50, 1.6, 6), C(0, 28.6, GATE), SNOW, M.Snow, decor)
sign(lobby, V(40, 6.2, 0.3), C(0, 24, GATE + 2.2) * CFrame.Angles(0, math.pi, 0), "SLAPSHOT LEGENDS", RED, CREAM)
part(lobby, "GateDoor", V(32, 20, 1), C(0, 10, GATE - 2), rgb(70, 46, 30), M.WoodPlanks)
-- pads to join a match
for i, d in { { "RED", RED, -14 }, { "PLAY", GOLD, 0 }, { "BLUE", BLUE, 14 } } do
	disc(lobby, "PadRim", 12, 0.8, V(d[3], 0, GATE + 14), CREAM)
	local p = disc(lobby, "Pad" .. i, 10.4, 1, V(d[3], 0.05, GATE + 14), d[2], nil, { CanCollide = false })
	p:SetAttribute("Team", i == 1 and 1 or i == 3 and 2 or 0)
	local flat = part(lobby, "PadText", V(8.4, 0.05, 4.4), C(d[3], 0.62, GATE + 14) * CFrame.Angles(0, math.pi, 0), d[2], nil, decor)
	flat.Transparency = 1
	words(flat, F.Top, d[1], d[1] == "PLAY" and INK or CREAM)
end
-- the style machine
local machine = new("Model", lobby, { Name = "StyleMachine" })
local mc = C(-37, 0, LZ - 6) * CFrame.Angles(0, math.rad(-80), 0) -- its front looks at the plaza
local function mp(n, size, off, color, mat, e) return part(machine, n, size, mc * off, color, mat, e) end
mp("Base", V(13, 2, 9), C(0, 0.4, 0), INK)
mp("Body", V(12, 7, 8), C(0, 4.5, 0), RED)
mp("BodyTrim", V(12.3, 0.7, 8.3), C(0, 8, 0), CREAM)
mp("Window", V(10.4, 9, 6.6), C(0, 12.7, 0), rgb(190, 228, 244), M.Glass, { Transparency = 0.7, CastShadow = false })
for _, x in { -1, 1 } do for _, z in { -1, 1 } do mp("Corner", V(1, 9.4, 1), C(x * 5.3, 12.8, z * 3.4), CREAM) end end
mp("Lid", V(12.6, 1.6, 8.8), C(0, 18, 0), RED)
mp("LidSnow", V(11.8, 0.9, 8), C(0, 19.1, 0), SNOW, M.Snow)
local ms = mp("Marquee", V(13.5, 3.6, 0.6), C(0, 21.6, -3), GOLD)
words(ms, F.Front, "STYLE DRAFT", INK)
mp("Slot", V(5, 1.2, 0.4), C(0, 3, -4.1), INK)
mp("Crank", V(1.4, 1.4, 1), C(3.9, 5.2, -4.4), CREAM)
mp("CrankArm", V(0.6, 3, 0.5), C(3.9, 6.2, -5), INK)
local poster = mp("Poster", V(6, 2.2, 0.3), C(-1.6, 5.8, -4.1), CREAM)
words(poster, F.Front, "FREE SPINS!", RED)
math.randomseed(5)
for i = 1, 26 do -- cards inside
	local c = ({ rgb(143, 163, 176), rgb(47, 134, 224), rgb(162, 59, 214), rgb(246, 165, 28), rgb(225, 37, 59) })[i % 5 + 1]
	mp("CardPile", V(1.9, 2.6, 0.16), C((math.random() - 0.5) * 7.6, 9.2 + math.random() * 3.4, (math.random() - 0.5) * 4) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3), c, nil, decor)
end
local prompt = mp("PromptSpot", V(4, 4, 1), C(0, 4, -5), RED, nil, { Transparency = 1, CanCollide = false })
new("ProximityPrompt", prompt, { Name = "SpinPrompt", ActionText = "Spin", ObjectText = "Style Draft", MaxActivationDistance = 14, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.E, HoldDuration = 0 })
-- top scorers board
local bc = C(37, 0, LZ - 6) * CFrame.Angles(0, math.rad(80), 0)
local ranks = new("Model", lobby, { Name = "TopScorers" })
local function bp(n, size, off, color, mat) return part(ranks, n, size, bc * off, color, mat, decor) end
for _, x in { -1, 1 } do bp("Leg", V(1.4, 20, 1.4), C(x * 8.6, 9.5, 0), DARKWOOD, M.Wood) end
bp("Back", V(18, 15, 1), C(0, 11, 0), WOOD, M.WoodPlanks)
bp("Snow", V(20, 1.2, 2.6), C(0, 20, 0), SNOW, M.Snow)
words(bp("Head", V(16.6, 3, 0.4), C(0, 16.6, -0.6), RED), F.Front, "TOP SCORERS", CREAM)
for i = 1, 5 do words(bp("Row", V(16.2, 1.8, 0.4), C(0, 15.9 - i * 2.05, -0.55), i % 2 == 1 and CREAM or rgb(236, 224, 200)), F.Front, i .. ".  ---", INK, nil, "Row" .. i) end
-- cabins
local function cabin(x, z, yaw, w, color, name)
	local m = new("Model", lobby, { Name = "Cabin" })
	local cf = C(x, -0.5, z) * CFrame.Angles(0, yaw, 0)
	local function p(n, size, off, c, mat, e) return part(m, n, size, cf * off, c, mat, e) end
	p("Walls", V(w, 11, 15), C(0, 5.5, 0), color, M.WoodPlanks)
	for i = 0, 4 do p("Log", V(w + 0.8, 0.7, 15.8), C(0, 0.6 + i * 2.5, 0), DARKWOOD, M.Wood, decor) end
	for _, t in { 0, math.pi } do
		local half = cf * CFrame.Angles(0, t, 0)
		wedge(m, "Gable", V(w, 7, 7.5), half * C(0, 14.5, -3.75), color, M.WoodPlanks)
		local a = math.atan2(7, 7.5)
		local slope = half * C(0, 14.9, -4.3) * CFrame.Angles(-a, 0, 0)
		part(m, "RoofPanel", V(w + 4, 0.8, 13), slope, INK, M.WoodPlanks)
		part(m, "RoofSnow", V(w + 3.4, 1.2, 11.6), slope * C(0, 0.9, 0.5), SNOW, M.Snow)
	end
	p("Door", V(4, 7.4, 0.5), C(-w * 0.2, 3.9, -7.9), RED, M.WoodPlanks)
	p("Knob", V(0.5, 0.5, 0.5), C(-w * 0.2 + 1.4, 3.8, -8.3), GOLD, M.Metal)
	p("Step", V(6, 0.8, 3), C(-w * 0.2, 0.5, -9), STONE, M.Slate)
	for _, q in { 0.26 } do
		p("WindowFrame", V(5.6, 4.8, 0.5), C(w * q, 5.6, -7.9), CREAM)
		p("Window", V(4.6, 3.8, 0.6), C(w * q, 5.6, -7.95), rgb(255, 214, 120), M.Neon)
		p("Mullion", V(0.3, 3.8, 0.7), C(w * q, 5.6, -7.98), CREAM)
		p("Sill", V(6, 0.6, 1.2), C(w * q, 3.1, -8.2), SNOW, M.Snow)
	end
	p("Chimney", V(3, 8, 3), C(w * 0.3, 19, 3), rgb(150, 84, 66), M.Brick)
	p("ChimneySnow", V(3.6, 0.8, 3.6), C(w * 0.3, 23.2, 3), SNOW, M.Snow)
	if name then words(p("ShopSign", V(w * 0.72, 2.6, 0.4), C(0, 9.2, -8.5), INK), F.Front, name, GOLD) end
end
cabin(-50, LZ + 34, math.rad(-130), 24, rgb(178, 116, 70), "SKATE SHOP")
cabin(50, LZ + 34, math.rad(130), 24, rgb(140, 84, 54), "COCOA HOUSE")
cabin(-66, LZ - 2 - 40, math.rad(-75), 22, rgb(120, 138, 150), nil)
cabin(66, LZ - 2 - 40, math.rad(75), 22, rgb(186, 84, 66), nil)
cabin(0, LZ + 68, math.pi * 0, 30, rgb(160, 104, 64), "LEGENDS LODGE")
-- lamps, benches, snowmen, fire, pines
for i = 1, 8 do
	local a = (i - 0.5) / 8 * 2 * math.pi
	local x, z = math.cos(a) * 50, LZ + math.sin(a) * 50
	if math.abs(x) > 16 then
		disc(lobby, "LampFoot", 2.4, 1, V(x, 0.1, z), INK, M.Metal)
		disc(lobby, "LampPole", 0.7, 12, V(x, 6, z), INK, M.Metal)
		local glow = ball(lobby, "LampGlow", 2.4, V(x, 12.9, z), rgb(255, 222, 150), M.Neon)
		new("PointLight", glow, { Color = rgb(255, 210, 140), Range = 20, Brightness = 0.7 })
		disc(lobby, "LampHat", 2.8, 0.5, V(x, 14.1, z), INK, M.Metal)
		disc(lobby, "LampSnow", 2.3, 0.4, V(x, 14.5, z), SNOW, M.Snow)
	end
end
for _, t in { -1, 1 } do
	local cf = C(t * 15, 0, LZ + 9) * CFrame.Angles(0, t * math.rad(115), 0)
	part(lobby, "BenchSeat", V(8, 0.5, 2.4), cf * C(0, 1.7, 0), WOOD, M.WoodPlanks)
	part(lobby, "BenchBack", V(8, 1.8, 0.4), cf * C(0, 3.1, 1.1), WOOD, M.WoodPlanks)
	for _, x in { -3.2, 3.2 } do part(lobby, "BenchLeg", V(0.5, 1.8, 2), cf * C(x, 0.7, 0), INK, M.Metal) end
	local sx, sz = t * 27, LZ - 32
	ball(lobby, "Snowman", 6, V(sx, 2, sz), SNOW, M.Snow)
	ball(lobby, "Snowman", 4.4, V(sx, 6.2, sz), SNOW, M.Snow)
	ball(lobby, "Snowman", 3.2, V(sx, 9.4, sz), SNOW, M.Snow)
	disc(lobby, "SnowmanScarf", 3, 0.7, V(sx, 7.9, sz), t < 0 and RED or BLUE, M.Fabric)
	disc(lobby, "SnowmanHat", 3.4, 0.3, V(sx, 10.7, sz), INK)
	disc(lobby, "SnowmanHat", 2.2, 1.8, V(sx, 11.7, sz), INK)
	part(lobby, "Carrot", V(0.4, 0.4, 1.6), C(sx, 9.3, sz + 2.1), rgb(240, 130, 40), nil, decor)
	for _, e in { -0.55, 0.55 } do ball(lobby, "Coal", 0.4, V(sx + e, 9.9, sz + 1.5), INK) end
	for k = 0, 2 do ball(lobby, "Coal", 0.45, V(sx, 5.2 + k * 0.9, sz + 2.1 - math.abs(k - 1) * 0.1), INK) end
end
math.randomseed(21)
for i = 1, 46 do
	local a = math.rad(-35 + i / 46 * 250)
	local r = 92 + math.random() * 50
	tree(math.cos(a) * r, LZ + 8 + math.sin(a) * r * 0.95, 20 + math.random() * 18)
end
for _ = 1, 26 do
	local a = math.rad(-30 + math.random() * 240)
	mound(math.cos(a) * (68 + math.random() * 30), LZ + math.sin(a) * (68 + math.random() * 30), 14 + math.random() * 16, 14 + math.random() * 16, 4 + math.random() * 3)
end
for _, t in { -1, 1 } do for i = 0, 3 do
	disc(lobby, "FencePost", 0.9, 4, V(t * 15.6, 1.4, 112 + i * 9), DARKWOOD, M.Wood)
	if i < 3 then part(lobby, "FenceRail", V(0.4, 0.6, 9), C(t * 15.6, 2.4, 116.5 + i * 9), WOOD, M.Wood) end
end end
for i = 0, 23 do -- invisible edge so nobody walks away
	local a = i / 24 * 2 * math.pi
	part(lobby, "Edge", V(24, 60, 1), C(math.cos(a) * 86, 28, LZ + math.sin(a) * 86) * CFrame.Angles(0, -a + math.pi / 2, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
end
-- falling snow
for _, p in { { 0, 70, 0, 230, 140 }, { 0, 60, LZ, 170, 170 } } do
	local cloud = part(world, "SnowCloud", V(p[4], 1, p[5]), C(p[1], p[2], p[3]), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	new("ParticleEmitter", cloud, { Name = "Snow", Rate = 90, Lifetime = R.NumberRange.new(9, 12), Speed = R.NumberRange.new(6, 9), EmissionDirection = F.Bottom, Size = R.NumberSequence.new(0.35), SpreadAngle = R.Vector2.new(18, 18), LightInfluence = 0.4, Texture = "rbxasset://textures/particles/sparkles_main.dds" })
end

-- ------------------------------------------------ puck
local puck = part(workspace, "Puck", V(0.9, 2.8, 2.8), C(0, 0.5, 0) * UP, rgb(18, 18, 22), nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false })
local a0 = new("Attachment", puck, { Name = "A0", CFrame = C(0, 0, 1.2) })
local a1 = new("Attachment", puck, { Name = "A1", CFrame = C(0, 0, -1.2) })
new("Trail", puck, { Name = "Trail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, Enabled = false, LightEmission = 0.8, FaceCamera = true,
	Color = R.ColorSequence.new(rgb(120, 220, 255)) })
new("Fire", puck, { Name = "Fire", Size = 7, Heat = 6, Enabled = false })
local ps = new("Configuration", workspace, { Name = "PuckState" })
ps:SetAttribute("P", V(0, 0.5, 0)); ps:SetAttribute("V", V(0, 0, 0))
new("ObjectValue", ps, { Name = "Carrier" })
new("Folder", workspace, { Name = "Bots" })

-- ------------------------------------------------ bot and stick
local storage = S("ServerStorage")
local function makeStick(name, wide)
	local stick = new("Model", storage, { Name = name }) -- placed relative to the HumanoidRootPart
	local cf = CFrame.lookAt(V(1, 0.5, -0.4), V(2.2, -2.7, -3.4))
	local loose = { CanCollide = false, Massless = true }
	part(stick, "Shaft", V(0.26, 0.32, 4.7), cf * C(0, 0, -2.2), wide and CREAM or WOOD, M.Wood, loose)
	part(stick, "Grip", V(0.32, 0.38, 1.1), cf * C(0, 0, -0.1), CREAM, M.Fabric, loose)
	part(stick, "Knob", V(0.44, 0.5, 0.25), cf * C(0, 0, 0.5), INK, nil, loose)
	if wide then part(stick, "Paddle", V(0.3, 0.8, 1.9), cf * C(0, 0, -3.4), CREAM, nil, loose) end
	part(stick, "Blade", V(0.3, 0.75, 1.5), C(2.2, -2.5, -3.55), INK, nil, loose)
	part(stick, "BladeTip", V(0.3, 0.72, 0.9), C(2.06, -2.48, -4.6) * CFrame.Angles(0, math.rad(18), 0), INK, nil, loose)
	part(stick, "BladeTape", V(0.34, 0.78, 0.5), C(2.2, -2.5, -3.8), CREAM, M.Fabric, loose)
end
makeStick("Stick", false)
makeStick("GoalieStick", true)

local rig = new("Model", storage, { Name = "Skater" })
local skin, pants = rgb(255, 214, 180), rgb(28, 32, 48)
local function limb(name, size, pos, color, rot)
	return part(rig, name, size, C(pos) * (rot or C()), color, nil, { Anchored = false, CanCollide = name == "HumanoidRootPart" or name == "Torso" })
end
local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 3, 0), skin)
root.Transparency = 1
local torso = limb("Torso", V(2, 2, 1), V(0, 3, 0), RED)
local head = limb("Head", V(2, 1, 1), V(0, 4.5, 0), skin)
new("SpecialMesh", head, { MeshType = Enum.MeshType.Head, Scale = V(1.25, 1.25, 1.25) })
new("Decal", head, { Name = "face", Face = F.Front, Texture = "rbxasset://textures/face.png" })
local hold = CFrame.Angles(math.rad(50), 0, 0)
local function joint(name, p1, c0, c1)
	p1.CFrame = (name == "RootJoint" and root or torso).CFrame * c0 * c1:Inverse()
	new("Motor6D", name == "RootJoint" and root or torso, { Name = name, Part0 = name == "RootJoint" and root or torso, Part1 = p1, C0 = c0, C1 = c1 })
end
joint("RootJoint", torso, C(), C())
joint("Neck", head, C(0, 1, 0), C(0, -0.5, 0))
joint("Right Shoulder", limb("Right Arm", V(1, 2, 1), V(), RED), C(1.5, 0.5, 0) * hold, C(0, 0.5, 0))
joint("Left Shoulder", limb("Left Arm", V(1, 2, 1), V(), RED), C(-1.5, 0.5, 0) * hold * CFrame.Angles(0, 0, math.rad(18)), C(0, 0.5, 0))
joint("Right Hip", limb("Right Leg", V(1, 2, 1), V(), pants), C(0.5, -1, 0), C(0, 1, 0))
joint("Left Hip", limb("Left Leg", V(1, 2, 1), V(), pants), C(-0.5, -1, 0), C(0, 1, 0))
new("Humanoid", rig, { RigType = Enum.HumanoidRigType.R6, HipHeight = 0, WalkSpeed = 0, JumpPower = 0, UseJumpPower = true, MaxHealth = 100, Health = 100, BreakJointsOnDeath = false })
rig.PrimaryPart = root

-- golden statue on the plinth
local statue = rig:Clone()
statue.Name = "Statue"
Gear.apply(statue, 1, 99, { helmet = true })
for _, p in storage.Stick:GetChildren() do
	local q = p:Clone(); q.CFrame = root.CFrame * p.CFrame; q.Parent = statue
end
local at = C(0, 8.6, LZ) * CFrame.Angles(0, math.pi, 0)
for _, p in statue:GetDescendants() do
	if p:IsA("BasePart") then
		-- twice the size
		local rel = root.CFrame:Inverse() * p.CFrame
		p.Size = p.Size * 2
		p.CFrame = at * C(0, 4.4, 0) * (C(rel.Position * 2) * rel.Rotation)
		p.Anchored, p.CanCollide = true, false
		p.Color = p.Color == INK and rgb(168, 112, 20) or GOLD
		p.Material = M.Metal
	end
end
for _, o in statue:GetDescendants() do
	if o:IsA("WeldConstraint") or o:IsA("Motor6D") or o:IsA("SurfaceGui") or o:IsA("Decal") or o:IsA("Humanoid") then o:Destroy() end
end
for _, o in statue:GetDescendants() do
	if o:IsA("SpecialMesh") and o.MeshType == Enum.MeshType.Head then o.Scale = V(1.25, 1.25, 1.25) end
end
statue.Parent = lobby

-- ------------------------------------------------ 3D icons used on the cards
local icons = new("Folder", S("ReplicatedStorage"), { Name = "Icons" })
local function icon(name) return new("Model", icons, { Name = name }) end
local A = CFrame.Angles
local function seg(parent, a, b, w, color, mat) return part(parent, "Seg", V(w, w, (b - a).Magnitude + w * 0.35), CFrame.lookAt((a + b) / 2, b), color, mat) end
do local m = icon("Flash")
	for k, c in { rgb(190, 100, 10), rgb(255, 210, 40) } do
		local z, g = k == 1 and 0.3 or -0.15, k == 1 and 0.4 or 0
		part(m, "Bolt", V(1.05 + g, 2.3 + g, 0.56), C(-0.2, 1.05, z) * A(0, 0, -0.53), c)
		part(m, "Bolt", V(1.9 + g, 0.8 + g, 0.6), C(0, 0, z) * A(0, 0, -0.22), c)
		part(m, "Bolt", V(0.8 + g, 2.5 + g, 0.56), C(0.12, -1.15, z) * A(0, 0, -0.53), c)
	end end
do local m = icon("Wall")
	for r = 0, 2 do for i = 0, 2 - r % 2 do
		part(m, "Brick", V(r % 2 == 0 and 1.32 or 1.95, 1.08, 1.1), C((i - (r % 2 == 0 and 1 or 0.5)) * (r % 2 == 0 and 1.42 or 2.1), (r - 1) * 1.18, 0), (r + i) % 2 == 0 and rgb(132, 212, 244) or rgb(176, 232, 250), M.Ice)
	end end
	part(m, "Snow", V(4.5, 0.4, 1.4), C(0, 1.85, 0), SNOW) end
do local m = icon("Bruiser")
	part(m, "Cuff", V(1.9, 1.1, 1.7), C(0, -1.55, 0), CREAM); part(m, "Trim", V(2, 0.3, 1.8), C(0, -1.1, 0), INK)
	part(m, "Palm", V(2.5, 2, 1.8), C(0, 0.1, 0), RED)
	for i = 0, 3 do part(m, "Finger", V(0.58, 1.25, 1.1), C(-0.95 + i * 0.63, 0.75, -0.75), rgb(236, 62, 66)) end
	part(m, "Thumb", V(1.7, 0.62, 0.8), C(0.2, -0.28, -1.2) * A(0, 0, 0.2), rgb(190, 28, 38)) end
do local m = icon("Cannon")
	local b = C(0, 0.35, 0) * A(0, 0.5, 0.42)
	part(m, "Barrel", V(3.4, 1.5, 1.5), b, INK, nil, { Shape = Enum.PartType.Cylinder })
	for _, x in { -1.5, 0, 1.65 } do part(m, "Band", V(0.35, 1.8, 1.8), b * C(x, 0, 0), GOLD, nil, { Shape = Enum.PartType.Cylinder }) end
	part(m, "Hole", V(0.1, 1.1, 1.1), b * C(1.85, 0, 0), rgb(4, 6, 10), nil, { Shape = Enum.PartType.Cylinder })
	local w = C(-0.3, -0.75, 0) * A(0, 0.5, 0)
	for _, z in { -1, 1 } do part(m, "Wheel", V(0.4, 2, 2), w * C(0, 0, z * 1) * A(0, math.pi / 2, 0), WOOD, nil, { Shape = Enum.PartType.Cylinder }); part(m, "Hub", V(0.5, 0.6, 0.6), w * C(0, 0, z * 1) * A(0, math.pi / 2, 0), GOLD, nil, { Shape = Enum.PartType.Cylinder }) end
	ball(m, "Shot", 1, V(2.1, 1.75, -0.9), RED) end
do local m = icon("Grappler")
	local steel, p = rgb(150, 168, 184), {}
	for i = 0, 7 do local a = math.pi * (0.0 - i / 7 * 1.15); table.insert(p, V(math.cos(a) * 1.15, math.sin(a) * 1.15 - 0.55, 0)) end
	for i = 1, 7 do seg(m, p[i], p[i + 1], i % 2 == 0 and 0.55 or 0.5, steel) end
	seg(m, V(1.15, -0.5, 0), V(1.15, 0.7, 0), 0.58, steel); part(m, "Eye", V(1, 0.6, 0.8), C(1.15, 1.1, 0), GOLD)
	seg(m, p[8], V(-0.75, -0.1, 0), 0.44, rgb(206, 218, 228))
	for i = 0, 3 do part(m, "Rope", V(0.5 - i % 2 * 0.06, 0.5, 0.5 - i % 2 * 0.06), C(1.05 - i * 0.24, 1.5 + i * 0.32, 0) * A(0, 0, 0.6), i % 2 == 0 and WOOD or rgb(206, 156, 96)) end end
do local m = icon("Magnet")
	local p = {}
	for i = 0, 8 do local a = math.pi * i / 8; table.insert(p, V(math.cos(a) * 1.25, math.sin(a) * 1.25 + 0.3, 0)) end
	for i = 1, 8 do part(m, "Arc", V(i % 2 == 0 and 0.95 or 0.89, i % 2 == 0 and 0.95 or 0.89, (p[i + 1] - p[i]).Magnitude + 0.35), CFrame.lookAt((p[i] + p[i + 1]) / 2, p[i + 1]), RED) end
	for _, x in { -1.25, 1.25 } do part(m, "Arm", V(0.95, 1.1, 0.95), C(x, -0.25, 0), RED); part(m, "Tip", V(1, 0.8, 1), C(x, -1.2, 0), CREAM) end
	for _, x in { -1.25, 1.25 } do part(m, "Spark", V(0.16, 0.7, 0.16), C(x, -2.05, 0) * A(0, 0, x > 0 and 0.35 or -0.35), GOLD) end end
do local m = icon("Cyclone")
	for i = 0, 6 do
		local d = 0.7 + i * 0.46
		part(m, "Ring", V(0.42, d, d), C(math.sin(i * 1.1) * 0.32, -1.7 + i * 0.56, 0) * A(0.12, 0, 0.1) * UP, i % 2 == 0 and rgb(96, 190, 196) or rgb(214, 242, 242), nil, { Shape = Enum.PartType.Cylinder })
	end end
do local m = icon("Phantom")
	local g = rgb(236, 240, 255)
	ball(m, "Head", 2.7, V(0, 0.7, 0), g); disc(m, "Body", 2.7, 1.9, V(0, -0.25, 0), g)
	for i = 0, 5 do local a = i / 6 * 2 * math.pi; ball(m, "Hem", 1, V(math.cos(a) * 0.88, -1.25, math.sin(a) * 0.88), g) end
	for _, x in { -0.5, 0.5 } do ball(m, "Eye", 0, V(x, 0.75, -1.22), INK, nil, V(0.5, 0.75, 0.35)) end
	ball(m, "Mouth", 0, V(0, 0, -1.3), INK, nil, V(0.5, 0.4, 0.25))
	for _, x in { -1, 1 } do ball(m, "Hand", 0.85, V(x * 1.5, -0.05, -0.4), g) end end
do local m = icon("TimeKeeper")
	local f = A(0, math.pi / 2, 0)
	part(m, "Case", V(0.8, 3.3, 3.3), C(0, -0.25, 0) * f, GOLD, nil, { Shape = Enum.PartType.Cylinder }); part(m, "Face", V(0.9, 2.7, 2.7), C(0, -0.25, 0) * f, CREAM, nil, { Shape = Enum.PartType.Cylinder })
	part(m, "Button", V(0.6, 0.6, 0.6), C(0, 1.75, 0), INK)
	for i = 0, 11 do local a = i / 12 * 2 * math.pi; part(m, "Tick", V(0.12, 0.3, 0.1), C(0, -0.25, -0.47) * A(0, 0, a) * C(0, 1.08, 0), INK) end
	part(m, "Hand", V(0.2, 1.1, 0.12), C(0, -0.25, -0.52) * C(0, 0.45, 0), INK); part(m, "Hand", V(0.2, 0.85, 0.12), C(0, -0.25, -0.55) * A(0, 0, -1.9) * C(0, 0.35, 0), RED) end
do local m = icon("BlackHole")
	ball(m, "Core", 2, V(0, 0, 0), rgb(8, 6, 14))
	for k, r in { { 1.5, rgb(255, 196, 60), 0.3 }, { 1.95, rgb(240, 84, 50), 0.34 }, { 2.35, rgb(140, 40, 110), 0.22 } } do
		for i = 0, 27 do local a = i / 28 * 2 * math.pi
			part(m, "Disk", V(r[3], 0.1, 2 * math.pi * r[1] / 28 + 0.06), A(0.55, 0, 0.3) * A(0, a, 0) * C(r[1], 0, 0), r[2], M.Neon)
		end
	end end

-- ------------------------------------------------ settings, remotes and scripts
new("SpawnLocation", workspace, { Name = "Spawn", Size = V(10, 1, 10), CFrame = C(0, 0, LZ + 30), Anchored = true, Transparency = 1, CanCollide = false, Neutral = true, Duration = 0 })
workspace.Gravity = 196.2
workspace.StreamingEnabled = false
local light = S("Lighting")
for k, v in { Ambient = rgb(118, 130, 150), OutdoorAmbient = rgb(140, 152, 172), Brightness = 2.4, ClockTime = 15.2, GeographicLatitude = 35, GlobalShadows = true, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, ExposureCompensation = -0.1 } do light[k] = v end
new("Atmosphere", light, { Density = 0.24, Offset = 0.1, Color = rgb(206, 224, 240), Decay = rgb(160, 186, 214), Glare = 0, Haze = 1 })
new("BloomEffect", light, { Intensity = 0.25, Size = 18, Threshold = 2 })
new("ColorCorrectionEffect", light, { Saturation = 0.12, Contrast = 0.06 })
local teams = S("Teams")
new("Team", teams, { Name = "Red", TeamColor = R.BrickColor.new("Bright red"), AutoAssignable = false })
new("Team", teams, { Name = "Blue", TeamColor = R.BrickColor.new("Bright blue"), AutoAssignable = false })
local sp = S("StarterPlayer")
sp.CameraMaxZoomDistance = 40
local rs = S("ReplicatedStorage")
local remotes = new("Folder", rs, { Name = "Remotes" })
for _, n in { "Action", "Fx", "Profile" } do new("RemoteEvent", remotes, { Name = n }) end
new("RemoteFunction", remotes, { Name = "Menu" })
local state = new("Configuration", rs, { Name = "State" })
for k, v in { Red = 0, Blue = 0, Time = Config.MATCH_SECONDS, Message = "", Sub = "", Waiting = 0, Phase = "Idle" } do state:SetAttribute(k, v) end
local shared = new("Folder", rs, { Name = "Shared" })
for _, n in { "Config", "Spins", "Sim", "Gear", "Commentator", "HUD" } do new("ModuleScript", shared, { Name = n, Source = fs.readFile(`src/{n}.luau`) }) end
new("Script", S("ServerScriptService"), { Name = "Server", Source = fs.readFile("src/Server.server.luau") })
new("LocalScript", new("StarterPlayerScripts", sp, { Name = "StarterPlayerScripts" }), { Name = "Client", Source = fs.readFile("src/Client.client.luau") })

fs.writeFile("SlapshotLegends.rbxl", R.serializePlace(game))

-- parts list for the preview pictures
if process.args[1] then
	local out = {}
	for t = 1, 2 do for _, g in { false, true } do
		local b = rig:Clone()
		b.Name = (g and "Goalie" or "Player") .. t
		Gear.apply(b, t, g and 1 or 17 - t * 4, { helmet = true, goalie = g })
		for _, p in storage[g and "GoalieStick" or "Stick"]:GetChildren() do local q = p:Clone(); q.CFrame = root.CFrame * p.CFrame; q.Parent = b end
		b.Parent = storage
	end end
	for _, src in { workspace, storage, icons } do
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") then
				local mesh, sg = p:FindFirstChildOfClass("SpecialMesh"), p:FindFirstChildOfClass("SurfaceGui")
				local label = sg and sg:FindFirstChildOfClass("TextLabel")
				if p.Transparency < 1 or label then
					table.insert(out, { n = p.Name, g = p.Parent.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency,
						shape = mesh and mesh.MeshType.Name or p.ClassName == "WedgePart" and "Wedge" or p.Shape.Name,
						text = label and label.Text, face = sg and sg.Face.Name, tk = label and { label.TextColor3.R, label.TextColor3.G, label.TextColor3.B } })
				end
			end
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
	print("parts", #out)
end
