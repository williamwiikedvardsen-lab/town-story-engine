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
local Rig = luau.load(fs.readFile("src/Rig.luau"), { environment = env })()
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
local world = new("Model", workspace, { Name = "World" }) -- the ground
local top = new("Model", workspace, { Name = "StadiumTop" }) -- roofs and floodlights: put away at the other rinks
local nature = new("Model", workspace, { Name = "Nature" }) -- so are the trees, the village and the mountains
local ICE = rgb(238, 248, 253)
local NAVY, STEEL, SEAT, BULB = rgb(30, 42, 66), rgb(74, 90, 116), rgb(52, 68, 98), rgb(255, 224, 150)
local glow = { CanCollide = false, CastShadow = false, CanQuery = false }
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
for i = -2, 2, 2 do -- freshly cleaned stripes
	part(arena, "Stripe", V(23, 0.02, 2 * W), C(i * 23, 0, 0), rgb(224, 240, 251), M.SmoothPlastic, { CanCollide = false, CastShadow = false, Reflectance = 0.08 })
end
line(0, 0, 1.6, 2 * W, RED)
for i = -11, 11 do line(0, i * 3.9, 0.7, 1.6, WHITE, 0.035) end
math.randomseed(3)
for _ = 1, 60 do -- skate marks
	local x, z = (math.random() * 2 - 1) * 82, (math.random() * 2 - 1) * 34
	part(arena, "Scratch", V(5 + math.random() * 9, 0.03, 0.1), C(x, 0.012, z) * CFrame.Angles(0, math.random() * 3.1, 0), rgb(240, 249, 253), M.SmoothPlastic, decor)
end
for _, s in { -1, 1 } do
	line(s * 28, 0, 1.8, 2 * W, BLUE)
	line(s * Config.GOAL_X, 0, 0.5, 2 * W - 9, RED)
	disc(arena, "Crease", 19, 0.05, V(s * (Config.GOAL_X - 0.5), 0.02, 0), s > 0 and rgb(122, 182, 240) or rgb(244, 150, 150), nil, decor)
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
			part(arena, "GlassPost", V(0.3, 6.2, 0.25), cf * C(side * 0.6, 7.5, -len / 2 + k * len / math.max(1, math.floor(len / 11.5))), rgb(176, 192, 208), M.Metal, decor)
		end
		if len > 30 and len < 60 then
			local p = part(arena, "Ad", V(0.1, 2.5, 34), cf * C(side * -0.06, 2.35, 0), team, nil, decor)
			words(p, side > 0 and F.Left or F.Right, "LEGENDS PLAY HERE", CREAM)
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
-- s = which way it looks, gx = where the goal line is, move = where the middle of the rink is
local function goal(parent, name, s, gx, move)
	local g = new("Model", parent, { Name = name })
	local h, d, H = Config.GOAL_HALF, Config.GOAL_DEPTH, Config.GOAL_H
	local function pipe(a, b, r, color, mat)
		local len = (b - a).Magnitude
		return part(g, "Pipe", V(len, r, r), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), color, mat, { Shape = Enum.PartType.Cylinder, CanCollide = r > 0.5 })
	end
	for _, t in { -1, 1 } do
		local z = t * (h + 0.3)
		pipe(V(s * gx, 0, z), V(s * gx, H, z), 0.75, RED)
		ball(g, "Joint", 0.78, V(s * gx, H, z), RED)
		pipe(V(s * gx, H, z), V(s * (gx + d * 0.85), (H - 0.2), z), 0.4, CREAM)
		pipe(V(s * (gx + d * 0.85), (H - 0.2), z), V(s * (gx + d), 0.3, z), 0.4, CREAM)
		pipe(V(s * gx, 0.25, z), V(s * (gx + d), 0.25, z), 0.5, RED)
		part(g, "SideWall", V(d, (H - 0.2), 0.4), C(s * (gx + d / 2), 3.5, z), WHITE, nil, { Transparency = 1, CastShadow = false })
		for i = 1, 5 do pipe(V(s * (gx + i * d / 6), 0.2, z), V(s * (gx + i * d / 6), H, z), 0.1, WHITE) end
		for i = 1, 5 do pipe(V(s * gx, i * 1.2, z), V(s * (gx + d * (1 - 0.15 * i / 6)), i * 1.2, z), 0.1, WHITE) end
	end
	pipe(V(s * gx, H, -h - 0.3), V(s * gx, H, h + 0.3), 0.75, RED)
	pipe(V(s * (gx + d * 0.85), (H - 0.2), -h - 0.3), V(s * (gx + d * 0.85), (H - 0.2), h + 0.3), 0.4, CREAM)
	pipe(V(s * (gx + d), 0.25, -h - 0.3), V(s * (gx + d), 0.25, h + 0.3), 0.5, RED)
	part(g, "BackWall", V(0.4, (H - 0.2), 2 * h + 1), C(s * (gx + d - 0.6), 3.5, 0), WHITE, nil, { Transparency = 1, CastShadow = false })
	for i = 0, 12 do local z = -h + i * h / 6; pipe(V(s * (gx + d), 0.2, z), V(s * (gx + d * 0.85), (H - 0.2), z), 0.1, WHITE); pipe(V(s * (gx + d * 0.85), (H - 0.2), z), V(s * gx, H, z), 0.1, WHITE) end
	for i = 1, 6 do local k = i / (H - 0.2); pipe(V(s * (gx + d * (1 - 0.15 * k)), (H - 0.2) * k, -h - 0.3), V(s * (gx + d * (1 - 0.15 * k)), (H - 0.2) * k, h + 0.3), 0.1, WHITE) end
	-- the red light behind the goal
	local lamp = part(g, "Lamp", V(1.1, 1.1, 1.1), C(s * (gx + d + 1.6), H + 1.6, 0), rgb(120, 24, 24), nil, { CanCollide = false })
	new("SpecialMesh", lamp, { MeshType = Enum.MeshType.Sphere })
	new("PointLight", lamp, { Name = "Glow", Color = rgb(255, 60, 40), Range = 14, Brightness = 2, Enabled = false })
	pipe(V(s * (gx + d + 1.6), 0, 0), V(s * (gx + d + 1.6), H + 1.2, 0), 0.35, rgb(70, 84, 100), M.Metal)
	if move then
		for _, p in g:GetDescendants() do if p:IsA("BasePart") then p.CFrame = C(move) * p.CFrame end end
	end
	return g
end
goal(arena, "RedGoal", -1, Config.GOAL_X)
goal(arena, "BlueGoal", 1, Config.GOAL_X)

-- ------------------------------------------------ nature and building blocks
local function tree(x, z, h, y, lit)
	local m = new("Model", nature, { Name = "Pine" })
	y = (y or 0) - 0.7
	local a, b = rgb(38, 104, 92), rgb(58, 132, 104)
	disc(m, "Trunk", h * 0.1, h * 0.3, V(x, y + h * 0.12, z), DARKWOOD, M.Wood, glow)
	for i = 0, 4 do
		local d = h * (0.56 - i * 0.105)
		disc(m, "Branch", d, h * 0.15, V(x, y + h * (0.28 + i * 0.16), z), i % 2 == 0 and a or b, nil, { CanCollide = false })
		disc(m, "TreeSnow", d * 0.76, h * 0.04, V(x, y + h * (0.37 + i * 0.16), z), SNOW, nil, glow)
		if lit then
			for k = 0, 6 - i do
				local w = k / (7 - i) * 2 * math.pi + i
				ball(m, "TreeLight", h * 0.032, V(x + math.cos(w) * d * 0.5, y + h * (0.25 + i * 0.16), z + math.sin(w) * d * 0.5), ({ BULB, RED, rgb(90, 180, 255) })[(k + i) % 3 + 1], M.Neon).CastShadow = false
			end
		end
	end
	ball(m, "Top", h * 0.1, V(x, y + h * 1.06, z), lit and GOLD or SNOW, lit and M.Neon or nil)
end
local function mound(x, z, a, b, h)
	ball(nature, "Mound", 0, V(x, -0.9, z), SNOW, M.Snow, V(a, h, b))
end
local function person(parent, x, y, z, yaw, shirt, skin, hat)
	local f = new("Model", parent, { Name = "Fan" })
	local cf = C(x, y, z) * CFrame.Angles(0, yaw, 0)
	local function p(n, size, off, color) return part(f, n, size, cf * off, color, nil, decor) end
	p("Body", V(1.7, 1.9, 0.95), C(0, 0.95, 0), shirt)
	local cheer = math.random() < 0.3 and 2.7 or 0.5
	for _, t in { -1, 1 } do p("Arm", V(0.6, 1.7, 0.6), C(t * 1.16, 1.6, 0) * CFrame.Angles(cheer, 0, 0) * C(0, -0.7, 0), shirt) end
	p("Head", V(1.15, 1.15, 1.15), C(0, 2.5, 0), skin)
	p("Scarf", V(1.3, 0.35, 1.25), C(0, 1.95, 0), hat)
	p("Beanie", V(1.25, 0.55, 1.25), C(0, 3.05, 0), hat)
	ball(f, "Pom", 0.55, (cf * C(0, 3.5, 0)).Position, CREAM)
end

-- the stands go all the way around the rink. Red fans live behind the red goal, blue fans behind the blue goal.
math.randomseed(7)
local reds = { RED, RED, rgb(178, 28, 40), CREAM, rgb(236, 92, 84) }
local blues = { BLUE, BLUE, rgb(24, 70, 150), CREAM, rgb(92, 158, 232) }
local skins = { rgb(255, 214, 180), rgb(222, 170, 125), rgb(150, 100, 70), rgb(95, 62, 44) }
local crowd = new("Model", workspace, { Name = "Crowd" })
-- each end is its own model, so your device can hide it when the camera stands in it
local ends = { [-1] = new("Model", workspace, { Name = "RedEnd" }), [1] = new("Model", workspace, { Name = "BlueEnd" }) }
local TUNNEL = 9
local function around(off) -- straight pieces that follow the boards, `off` studs outside them. -Z looks at the ice.
	local list = {}
	local function add(pos, n, len, team, isEnd)
		table.insert(list, { cf = CFrame.lookAt(pos, pos - n), n = n, len = len, team = team, isEnd = isEnd })
	end
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			add(V(s * (L - K) / 2, 0, t * (W + off)), V(0, 0, t), L - K, s, false)
			for i = 0, 3 do
				local a = (i + 0.5) / 4 * math.pi / 2
				local n = V(s * math.cos(a), 0, t * math.sin(a))
				add(V(s * (L - K), 0, t * (W - K)) + n * (K + off), n, 2 * (K + off + 3) * math.tan(math.pi / 16), s, true)
			end
			add(V(s * (L + off), 0, t * (W - K + TUNNEL) / 2), V(s, 0, 0), W - K - TUNNEL, s, true)
		end
	end
	return list
end
for row = 1, 4 do
	local top = 1.5 + row * 3.2
	for _, g in around(7 + row * 6) do
		if row < 4 or not g.isEnd then
			local home = g.isEnd and ends[g.team] or arena
			part(home, "Step", V(g.len, 0.8, 6), g.cf * C(0, top - 0.4, 0), row % 2 == 0 and STEEL or rgb(88, 106, 134), M.SmoothPlastic, { CastShadow = false })
			part(home, "Riser", V(g.len, 3.2, 0.5), g.cf * C(0, top - 1.8, -2.9), NAVY, M.SmoothPlastic, { CastShadow = false })
			part(home, "Bench", V(g.len - 1, 0.5, 1.8), g.cf * C(0, top + 1.2, 1), g.team < 0 and RED or BLUE, nil, decor)
			local n = math.floor(g.len / 4.4)
			for i = 1, n do
				if math.random() < (g.isEnd and 0.8 or 0.76) then
					local at = (g.cf * C((i - (n + 1) / 2) * 4.4 + math.random() - 0.5, top + 1.5, 0.9)).Position
					local team = math.random() < 0.88 and g.team or -g.team
					local wear = team < 0 and reds or blues
					person(g.isEnd and ends[g.team] or crowd, at.X, at.Y, at.Z, math.atan2(g.n.X, g.n.Z), wear[math.random(#wear)], skins[math.random(#skins)], wear[math.random(#wear)])
				end
			end
			if row == 2 and g.len > 9 and math.random() < 0.5 then -- fans with a sign
				local board = part(home, "FanSign", V(8, 2.6, 0.2), g.cf * C(g.isEnd and 0 or g.len * 0.2, top + 6.4, 1.6), CREAM, nil, decor)
				words(board, F.Front, ({ g.team < 0 and "GO RED!" or "GO BLUE!", "TOP CORNER!", "LIFT IT!", "SHOOOOT!" })[math.random(4)], g.team < 0 and RED or BLUE)
			end
		end
	end
end
for _, g in around(28) do -- the wall behind the two ends
	if g.isEnd then
		part(ends[g.team], "EndWall", V(g.len, 15, 1), g.cf * C(0, 7, 0), NAVY, nil, { CastShadow = false })
		part(ends[g.team], "EndRail", V(g.len, 1, 1.6), g.cf * C(0, 15, 0), g.team < 0 and RED or BLUE, nil, decor)
		part(ends[g.team], "EndSnow", V(g.len, 0.5, 1.9), g.cf * C(0, 15.7, 0), SNOW, nil, decor)
		for _, x in { -0.25, 0.25 } do ball(ends[g.team], "RailLight", 0.9, (g.cf * C(g.len * x, 16.4, 0)).Position, BULB, M.Neon).CastShadow = false end
	end
end
for _, t in { -1, 1 } do -- the two long sides have a roof
	local back, half = t * (W + 35), L - K
	part(top, "BackWall", V(2 * half, 27, 1), C(0, 12.5, back), NAVY, nil, { CastShadow = false })
	local roof = C(0, 28.5, t * (W + 21)) * CFrame.Angles(t * math.rad(-7), 0, 0)
	part(top, "RoofSnow", V(2 * half + 2, 1.3, 32), roof * C(0, 1, 0), SNOW, M.Snow, decor)
	for _, s in { -1, 1 } do
		local color = s < 0 and RED or BLUE
		part(top, "Roof", V(half + 2, 1, 34), roof * C(s * (half + 2) / 2, 0, 0), color, nil, { CastShadow = false })
		part(top, "SideCap", V(1, 29, 24), C(s * half, 12.5, t * (W + 23.5)), NAVY, nil, { CastShadow = false })
		part(top, "SideStripe", V(1.3, 2, 24.2), C(s * half, 21, t * (W + 23.5)), color, nil, decor)
		-- the big sign along the edge of the roof, with warm lamps under it
		local front = t * (W + 3.8)
		local ribbon = part(top, "Ribbon", V(half + 1.6, 3, 0.8), C(s * (half + 1.6) / 2, 25.6, front), NAVY, nil, decor)
		words(ribbon, t > 0 and F.Front or F.Back, s < 0 and "GO RED!    GO RED!    GO RED!" or "GO BLUE!    GO BLUE!    GO BLUE!", s < 0 and rgb(255, 120, 110) or rgb(130, 196, 255))
		part(top, "RibbonTrim", V(half + 1.6, 0.35, 1), C(s * (half + 1.6) / 2, 27.2, front), color, M.Neon, decor)
		for i = 0, 10 do ball(top, "RoofLight", 1, V(s * (3 + i * 6.4), 23.6, front), BULB, M.Neon).CastShadow = false end
		for i = 0, 2 do -- banners on the wall behind the fans
			part(top, "WallBanner", V(8, 8, 0.3), C(s * (12 + i * 22), 20.5, back - t * 0.8), i % 2 == 0 and color or CREAM, M.Fabric, decor)
			ball(top, "WallPuck", 0, V(s * (12 + i * 22), 20.5, back - t * 1), i % 2 == 0 and CREAM or color, nil, V(4.4, 4.4, 0.4)).CastShadow = false
		end
	end
end
-- team benches beside the ice
for _, s in { -1, 1 } do
	local z, color = -(W + 6), s < 0 and RED or BLUE
	local x = s * 24
	part(arena, "BenchFloor", V(28, 2, 6.5), C(x, 0.3, z), STEEL, nil, { CastShadow = false })
	part(arena, "BenchSeat", V(26, 0.5, 1.8), C(x, 2.9, z - 1.4), CREAM, nil, decor)
	part(arena, "BenchBack", V(28, 5.4, 0.5), C(x, 3.9, z - 3.2), color, nil, decor)
	for i = 0, 5 do
		local g = person(arena, x - 10.5 + i * 4.2, 3.2, z - 1.3, math.pi, color, skins[i % 4 + 1], i == 5 and INK or color)
	end
end
-- a tunnel behind each goal, with the ice machine waiting inside
for _, s in { -1, 1 } do
	local home, color = ends[s], s < 0 and RED or BLUE
	local function at(off, y, z) return C(s * (L + off), y, z) end
	for _, t in { -1, 1 } do
		part(home, "TunnelWall", V(20, 12, 1), at(18, 5.5, t * TUNNEL), NAVY, nil, { CastShadow = false })
		part(home, "TunnelEdge", V(0.6, 11, 1.4), at(7.8, 5.5, t * TUNNEL), color, M.Neon, decor)
	end
	part(home, "TunnelRoof", V(20, 1, 19), at(18, 11.5, 0), NAVY, nil, { CastShadow = false })
	part(home, "TunnelBack", V(1, 12, 18), at(27.5, 5.5, 0), rgb(18, 26, 42), nil, { CastShadow = false })
	part(home, "TunnelFloor", V(20, 1, 18), at(18, -0.2, 0), rgb(200, 214, 228), nil, decor)
	local sgn = part(home, "TunnelSign", V(0.8, 4, 19.4), at(7.6, 13, 0), color, nil, decor)
	words(sgn, s > 0 and F.Left or F.Right, s < 0 and "RED TOWN" or "BLUE TOWN", CREAM)
	part(home, "TunnelSnow", V(1.6, 0.6, 20), at(7.8, 15.3, 0), SNOW, nil, decor)
	-- the ice machine
	part(home, "Machine", V(11, 3.6, 7), at(17, 3.4, 0), CREAM, nil, decor)
	part(home, "MachineStripe", V(11.1, 0.9, 7.1), at(17, 3, 0), color, nil, decor)
	part(home, "MachineTank", V(6, 3, 6.4), at(14.6, 6.4, 0), color, nil, decor)
	part(home, "MachineSeat", V(1.4, 3, 3), at(19.6, 6.4, 0), INK, nil, decor)
	for _, t in { -1, 1 } do
		ball(home, "Headlight", 1, V(s * (L + 11.4), 4.2, t * 2.4), BULB, M.Neon).CastShadow = false
		for _, q in { 13.6, 20.4 } do
			part(home, "Wheel", V(0.9, 2.6, 2.6), at(q, 1.5, t * 3.3) * CFrame.Angles(0, math.pi / 2, 0), INK, nil, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		end
	end
	-- scoreboard over the end
	local x = s * 130
	for _, t in { -1, 1 } do part(arena, "BoardPost", V(2, 34, 2), C(x + s * 1, 14, t * 20), STEEL, M.Metal, { CastShadow = false }) end
	part(arena, "BoardFrame", V(2, 19, 55), C(x, 28, 0), NAVY, nil, { CastShadow = false })
	part(arena, "BoardSnow", V(3.6, 1.4, 56), C(x, 38.1, 0), SNOW, M.Snow, decor)
	local face = s > 0 and F.Left or F.Right
	local front = x - s * 1.1
	local function pane(name, w, hh, y, z, c, str, tc, tag)
		words(part(arena, name, V(0.3, hh, w), C(front, y, z), c, nil, decor), face, str, tc, nil, tag)
	end
	pane("Title", 50, 5, 34, 0, NAVY, "SLAPSHOT LEGENDS", GOLD)
	pane("ScoreRed", 15, 9.6, 25.4, s * -17, RED, "0", CREAM, "Red")
	pane("ScoreTime", 17, 9.6, 25.4, 0, INK, "3:00", CREAM, "Time")
	pane("ScoreBlue", 15, 9.6, 25.4, s * 17, BLUE, "0", CREAM, "Blue")
	for _, y in { 19, 37 } do part(arena, "BoardGlow", V(0.5, 0.4, 54), C(front, y, 0), GOLD, M.Neon, decor) end
	for _, t in { -1, 1 } do -- floodlights
		disc(top, "LampPole", 1.6, 58, V(s * 122, 28, t * 78), STEEL, M.Metal, glow)
		local head = part(top, "LampHead", V(2, 9, 14), CFrame.lookAt(V(s * 121, 58, t * 77), V(0, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0), NAVY, M.Metal, decor)
		for a = -1, 1 do for b = -1, 1, 2 do
			local p = disc(top, "Bulb", 3.4, 0.5, V(0, 0, 0), rgb(255, 246, 220), M.Neon, decor)
			p.CFrame = head.CFrame * C(1.1, b * 2, a * 4.2)
		end end
	end
	for _ = 1, 10 do mound(s * (138 + math.random() * 40), (math.random() * 2 - 1) * 90, 18 + math.random() * 24, 18 + math.random() * 20, 5 + math.random() * 5) end
	-- a ski village on the hills
	local hills = { { 228, -62, 150, 52, 110 }, { 236, 50, 170, 64, 120 } }
	for _, h in hills do ball(nature, "Hill", 0, V(s * h[1], -2, h[2]), SNOW, M.Snow, V(h[3], h[4], h[5])).CastShadow = false end
	local function ground(hx, z)
		local y = 0
		for _, h in hills do
			local q = 1 - ((hx - h[1]) / (h[3] / 2)) ^ 2 - ((z - h[2]) / (h[5] / 2)) ^ 2
			if q > 0 then y = math.max(y, h[4] / 2 * math.sqrt(q) - 2) end
		end
		return y
	end
	for i, c in { { 184, -76 }, { 190, -48 }, { 180, 30 }, { 192, 62 }, { 204, 14 }, { 210, -84 }, { 212, 88 } } do
		local hx, z = c[1], c[2]
		local y = ground(hx, z)
		local cf = CFrame.lookAt(V(s * hx, y, z), V(0, y, z * 0.4))
		local wall = ({ rgb(178, 92, 66), rgb(206, 140, 78), rgb(126, 84, 62) })[i % 3 + 1]
		part(nature, "Hut", V(13, 9, 11), cf * C(0, 3, 0), wall, M.WoodPlanks, decor)
		for _, q in { -1, 1 } do
			part(nature, "HutRoof", V(10.6, 1.2, 13.4), cf * C(q * 3.9, 10.2, 0) * CFrame.Angles(0, 0, q * -0.72), SNOW, M.Snow, decor)
			part(nature, "HutWindow", V(2.8, 3, 0.3), cf * C(q * 3.4, 4.2, -5.6), rgb(255, 206, 110), M.Neon, decor)
		end
		part(nature, "HutGable", V(7.4, 7.4, 10.8), cf * C(0, 7.3, 0) * CFrame.Angles(0, 0, math.pi / 4), wall, M.WoodPlanks, decor)
		part(nature, "HutDoor", V(2.4, 5, 0.3), cf * C(0, 2.6, -5.6), DARKWOOD, M.Wood, decor)
	end
	for i = 1, 26 do
		local hx, z = 160 + math.random() * 74, (math.random() * 2 - 1) * 108
		tree(s * hx, z, 15 + math.random() * 13, ground(hx, z), i % 5 == 0)
	end
	-- ski lift
	local a, b = V(s * 176, 40, -104), V(s * 214, 62, 104)
	part(nature, "LiftRope", V(0.35, 0.35, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), INK, M.Metal, decor)
	for i = 0, 7 do
		local p = a:Lerp(b, (i + 0.5) / 8)
		part(nature, "LiftArm", V(0.4, 4, 0.4), C(p.X, p.Y - 2, p.Z), INK, M.Metal, decor)
		part(nature, "LiftCar", V(4.6, 4.6, 6), C(p.X, p.Y - 6, p.Z), i % 2 == 0 and RED or GOLD, nil, decor)
		part(nature, "LiftWindow", V(4.8, 1.8, 5), C(p.X, p.Y - 5.4, p.Z), rgb(255, 232, 180), M.Neon, decor)
	end
	for i = -9, 9 do tree(i * 15 + math.random() * 8 + s * 4, -(112 + math.random() * 46), 20 + math.random() * 18) end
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
	part(nature, "Mountain", V(size, size, size), C(x, y, z) * turn * PEAK, ({ rgb(96, 108, 158), rgb(116, 128, 176), rgb(138, 146, 190) })[i % 3 + 1], M.Slate, { CanCollide = false, CastShadow = false })
	local cap = size * 0.4
	part(nature, "Peak", V(cap, cap, cap), C(x, y + h - cap * 0.866 + 1.5, z) * turn * PEAK, SNOW, nil, decor)
end

-- ------------------------------------------------ lobby: a little winter town beside the stadium
local lobby = new("Model", workspace, { Name = "Lobby" })
local LZ = 190
disc(lobby, "Plaza", 112, 1.2, V(0, -0.9, LZ), rgb(178, 184, 204), M.Slate)
for i = 0, 47 do -- two rings of coloured stones
	local a = i / 48 * 2 * math.pi
	part(lobby, "Stone", V(3, 0.1, 6.6), C(math.cos(a) * 53, -0.28, LZ + math.sin(a) * 53) * CFrame.Angles(0, -a, 0), i % 2 == 0 and rgb(206, 92, 88) or rgb(92, 128, 196), M.Slate, decor)
	if i % 2 == 0 then part(lobby, "Stone", V(2, 0.1, 5.4), C(math.cos(a) * 24, -0.2, LZ + math.sin(a) * 24) * CFrame.Angles(0, -a, 0), i % 4 == 0 and CREAM or GOLD, M.Slate, decor) end
end
disc(lobby, "PlazaRing", 46, 1.2, V(0, -0.82, LZ), rgb(132, 142, 172), M.Slate)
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
sign(lobby, V(31.5, 6.2, 0.3), C(0, 24, GATE + 2.2) * CFrame.Angles(0, math.pi, 0), "SLAPSHOT LEGENDS", RED, CREAM)
part(lobby, "GateDoor", V(32, 20, 1), C(0, 10, GATE - 2), rgb(70, 46, 30), M.WoodPlanks)
-- the front of the stadium: banners, lit windows and lamps
for _, t in { -1, 1 } do
	local color = t < 0 and RED or BLUE
	for i = 0, 2 do
		local x, z = t * (31 + i * 15), W + 35.8
		part(lobby, "FrontPillar", V(2, 27, 2), C(x - t * 5.5, 12.5, z), STEEL, nil, decor)
		part(lobby, "FrontWindow", V(6.5, 9, 0.4), C(x + t * 2, 7, z), rgb(255, 210, 124), M.Neon, decor)
		part(lobby, "FrontBar", V(0.5, 9, 0.7), C(x + t * 2, 7, z), NAVY, nil, decor)
		part(lobby, "FrontBar", V(6.5, 0.5, 0.7), C(x + t * 2, 7, z), NAVY, nil, decor)
		part(lobby, "FrontBanner", V(6.5, 8, 0.4), C(x + t * 2, 18, z), i % 2 == 0 and color or CREAM, M.Fabric, decor)
		ball(lobby, "FrontPuck", 0, V(x + t * 2, 18, z + 0.3), i % 2 == 0 and CREAM or color, nil, V(4, 4, 0.5))
	end
	for i = 0, 7 do ball(lobby, "FrontLight", 1.1, V(t * (27 + i * 5.6), 24.4, W + 37), BULB, M.Neon) end
	tree(t * 32, GATE + 8, 24, 0, true)
	for i = 0, 4 do -- small lanterns along the path
		disc(lobby, "Lantern", 1.1, 1.6, V(t * 12.6, 0.5, GATE + 24 + i * 7), INK, M.Metal, { CanCollide = false })
		ball(lobby, "LanternLight", 1.2, V(t * 12.6, 1.8, GATE + 24 + i * 7), BULB, M.Neon)
	end
	-- market stall
	local cf = CFrame.lookAt(V(t * 27, 0, LZ + 42), V(0, 0, LZ + 14))
	part(lobby, "StallTable", V(11, 3.4, 3.6), cf * C(0, 1.4, 0), WOOD, M.WoodPlanks)
	for _, x in { -5, 5 } do part(lobby, "StallPost", V(0.6, 9.6, 0.6), cf * C(x, 4.5, 2), DARKWOOD, M.Wood, decor); part(lobby, "StallPost", V(0.6, 8.4, 0.6), cf * C(x, 4, -1.4), DARKWOOD, M.Wood, decor) end
	for i = 0, 5 do part(lobby, "StallCloth", V(2.05, 0.35, 6.6), cf * C(-5.1 + i * 2.05, 8.9, 0) * CFrame.Angles(0.24, 0, 0), i % 2 == 0 and color or CREAM, M.Fabric, decor) end
	for i = 0, 4 do
		if t < 0 then
			disc(lobby, "Cup", 0.9, 1.1, (cf * C(-4 + i * 2, 3.7, -0.4)).Position, i % 2 == 0 and RED or CREAM, nil, glow)
		else
			disc(lobby, "ShopPuck", 1.6, 0.5, (cf * C(-4 + i * 2, 3.4 + i % 2 * 0.5, -0.4)).Position, INK, nil, glow)
		end
	end
	local board = part(lobby, "StallSign", V(8, 2, 0.3), cf * C(0, 1.6, -2), INK, nil, decor)
	words(board, F.Front, t < 0 and "HOT COCOA" or "LUCKY PUCKS", GOLD)
end
-- pads to join a match
for i, d in { { "RED", RED, -14 }, { "PLAY", GOLD, 0 }, { "BLUE", BLUE, 14 } } do
	disc(lobby, "PadRim", 12, 0.8, V(d[3], 0, GATE + 14), CREAM)
	local p = disc(lobby, "Pad" .. i, 10.4, 1, V(d[3], 0.05, GATE + 14), d[2], nil, { CanCollide = false })
	p:SetAttribute("Team", i == 1 and 1 or i == 3 and 2 or 0)
	local flat = part(lobby, "PadText", V(8.4, 0.05, 4.4), C(d[3], 0.62, GATE + 14), d[2], nil, decor)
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
words(poster, F.Front, "NEW STYLES!", RED)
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
-- strings of lights between the street lamps
do
	local posts = {}
	for i = 1, 8 do
		local a = (i - 0.5) / 8 * 2 * math.pi
		posts[i] = V(math.cos(a) * 50, 13.6, LZ + math.sin(a) * 50)
	end
	for i, a in posts do
		local b = posts[i % 8 + 1]
		if math.abs(a.X) > 16 and math.abs(b.X) > 16 and a.X * b.X > 0 or i == 2 then
			local last = a
			for k = 1, 10 do
				local u = k / 10
				local p = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * 2.6, 0)
				part(lobby, "Wire", V(0.14, 0.14, (p - last).Magnitude), CFrame.lookAt((p + last) / 2, p), INK, nil, glow)
				if k < 10 then ball(lobby, "PartyLight", 0.8, p - V(0, 0.4, 0), ({ BULB, RED, rgb(90, 180, 255) })[k % 3 + 1], M.Neon).CastShadow = false end
				last = p
			end
		end
	end
end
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
	tree(math.cos(a) * r, LZ + 8 + math.sin(a) * r * 0.95, 20 + math.random() * 18, 0, i % 6 == 0)
end
for _ = 1, 26 do
	local a = math.rad(-30 + math.random() * 240)
	mound(math.cos(a) * (68 + math.random() * 30), LZ + math.sin(a) * (68 + math.random() * 30), 14 + math.random() * 16, 14 + math.random() * 16, 4 + math.random() * 3)
end
for _, t in { -1, 1 } do for i = 0, 3 do
	disc(lobby, "FencePost", 0.9, 4, V(t * 15.6, 1.4, 112 + i * 9), DARKWOOD, M.Wood)
	if i < 3 then part(lobby, "FenceRail", V(0.4, 0.6, 9), C(t * 15.6, 2.4, 116.5 + i * 9), WOOD, M.Wood) end
end end
for i = 1, 23 do -- invisible edge so nobody walks away. Number 0 is open: the way to the training hall
	local a = i / 24 * 2 * math.pi
	part(lobby, "Edge", V(24, 60, 1), C(math.cos(a) * 86, 28, LZ + math.sin(a) * 86) * CFrame.Angles(0, -a + math.pi / 2, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
end
-- ------------------------------------------------ the training hall: walk in from the square, four goals in a row
do
	local T = Config.TRAINING
	local X, Z, RX, RZ, K2 = T.x, T.z, T.rules.RINK_X, T.rules.RINK_Z, T.rules.CORNER
	-- make room: no trees or snow heaps here
	for _, place in { nature, lobby } do
		for _, o in place:GetChildren() do
			local p = o:IsA("BasePart") and o or o:IsA("Model") and o:FindFirstChildWhichIsA("BasePart")
			if p and (o.Name == "Pine" or o.Name == "Mound" or o.Name == "Hill") then
				local at, r = p.CFrame.Position, math.max(p.Size.X, p.Size.Z) / 2
				if at.X > 70 and at.X < X + RX + 16 + r and math.abs(at.Z - Z) < (at.X > X - RX - 12 and RZ + 12 + r or 16 + r) then o:Destroy() end
			end
		end
	end
	local hall = new("Model", workspace, { Name = "Training" })
	local function h(name, size, x, y, z, color, mat, extra) return part(hall, name, size, C(X + x, y, Z + z), color, mat, extra) end
	-- floor and ice
	h("HallFloor", V(2 * RX + 26, 1, 2 * RZ + 24), 3, -0.62, 0, rgb(150, 160, 182), M.Slate)
	part(hall, "HallPath", V(50, 1, 20), C(70, -0.72, Z), rgb(160, 171, 183), M.Slate)
	h("HallIce", V(2 * RX, 1, 2 * (RZ - K2)), 0, -0.5, 0, ICE, nil, { Reflectance = 0.08 })
	h("HallIce", V(2 * (RX - K2), 1, 2 * RZ), 0, -0.501, 0, ICE, nil, { Reflectance = 0.08 })
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do
		part(hall, "IceCorner", V(0.99, 2 * K2, 2 * K2), C(X + a * (RX - K2), -0.5, Z + b * (RZ - K2)) * UP, ICE, nil, { Shape = Enum.PartType.Cylinder, Reflectance = 0.08 })
	end end
	-- painted lines: a goal line, a blue line, a start ring, and a crease for every goal
	local flat = { CanCollide = false, CastShadow = false, CanQuery = false }
	h("Line", V(0.5, 0.04, 2 * RZ - 6), T.rules.GOAL_X, 0.02, 0, RED, nil, flat)
	h("Line", V(1.4, 0.04, 2 * RZ - 0.4), -4, 0.02, 0, BLUE, nil, flat)
	disc(hall, "Ring", 20, 0.04, V(X - 24, 0.015, Z), RED, nil, flat); disc(hall, "Ring", 18.8, 0.05, V(X - 24, 0.02, Z), ICE, nil, flat)
	words(h("IceWords", V(15, 0.02, 6), -24, 0.06, 0, ICE, nil, { Transparency = 1, CanCollide = false, CastShadow = false, CanQuery = false }), F.Top, "TRAINING", RED)
	for i, z in T.rules.GOALS do
		local keeper = table.find(T.keepers, z) ~= nil
		local color = keeper and RED or rgb(60, 160, 104)
		local g = goal(hall, "Goal" .. i, 1, T.rules.GOAL_X, V(X, 0, Z + z))
		for _, p in g:GetChildren() do if p.Name == "Lamp" or p.Color == rgb(70, 84, 100) then p:Destroy() end end -- the sign is there instead
		part(hall, "Crease", V(6, 0.04, 14), C(X + T.rules.GOAL_X - 3, 0.01, Z + z), rgb(150, 205, 240), nil, flat)
		-- a sign over every goal tells you if somebody is home
		h("SignPost", V(0.7, 9, 0.7), T.rules.GOAL_X + 9, 4.5, z, STEEL, M.Metal, decor)
		h("GoalSign", V(0.6, 3.6, 12), T.rules.GOAL_X + 8.6, 10.6, z, CREAM, nil, decor)
		words(h("GoalSign", V(0.6, 2.9, 11.3), T.rules.GOAL_X + 8.4, 10.6, z, color, nil, decor), F.Left, keeper and "GOALIE" or "EMPTY", CREAM)
	end
	for _, at in T.dummies do disc(hall, "Spot", 5.4, 0.04, V(X + at[1], 0.03, Z + at[2]), GOLD, nil, flat); disc(hall, "Spot", 4.4, 0.05, V(X + at[1], 0.035, Z + at[2]), ICE, nil, flat) end
	-- boards, with a door in the west
	local function board(x, z, len, yaw)
		local cf = C(X + x, 0, Z + z) * CFrame.Angles(0, yaw, 0)
		part(hall, "Board", V(0.8, 3.6, len), cf * C(0, 1.8, 0), WHITE, nil, { CastShadow = false })
		part(hall, "BoardKick", V(0.9, 0.7, len), cf * C(0, 0.35, 0), GOLD, nil, decor)
		part(hall, "BoardCap", V(1.1, 0.4, len), cf * C(0, 3.7, 0), BLUE, nil, decor)
		part(hall, "BoardStop", V(0.8, 30, len), cf * C(0, 15, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
	end
	local DOOR = T.door
	for _, t in { -1, 1 } do
		board(0, t * (RZ + 0.4), 2 * (RX - K2), math.pi / 2)
		local long = RZ - K2 - DOOR
		board(-RX - 0.4, t * (DOOR + long / 2), long, 0)
		for _, s in { -1, 1 } do for i = 0, 5 do
			local a = (i + 0.5) / 6 * math.pi / 2
			board(s * (RX - K2 + math.cos(a) * (K2 + 0.4)), t * (RZ - K2 + math.sin(a) * (K2 + 0.4)), 2 * K2 * math.sin(math.pi / 24) + 0.5, -a * s * t)
		end end
		-- the way in: fences and a gate with a sign
		part(hall, "GateFence", V(28, 3, 0.8), C(88, 1.2, Z + t * 10), WOOD, M.WoodPlanks)
		part(hall, "GateStop", V(32, 40, 0.8), C(88, 20, Z + t * 10.4), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
		for i = 0, 2 do ball(hall, "GateLight", 1.5, V(78 + i * 10, 3.6, Z + t * 10), BULB, M.Neon) end
	end
	board(RX + 0.4, 0, 2 * (RZ - K2), 0)
	-- banners and floodlights around the ice
	for _, t in { -1, 1 } do
		for i = 0, 3 do
			local x = -30 + i * 19
			h("BannerPole", V(0.5, 15, 0.5), x, 7, t * (RZ + 5), STEEL, M.Metal, decor)
			h("Banner", V(6, 8, 0.3), x, 10.4, t * (RZ + 4.8), i % 2 == 0 and RED or BLUE, M.Fabric, decor)
			ball(hall, "BannerPuck", 0, V(X + x, 10.6, Z + t * (RZ + 4.6)), CREAM, nil, V(3.8, 3.8, 0.4))
		end
		for _, x in { -RX - 2, RX + 2 } do
			h("LightPole", V(1, 30, 1), x, 14, t * (RZ + 3), STEEL, M.Metal, decor)
			local lamp = h("LightHead", V(2, 3.4, 7), x, 29.4, t * (RZ + 3), INK, nil, decor)
			lamp.CFrame = CFrame.lookAt(lamp.CFrame.Position, V(X, 0, Z)) * CFrame.Angles(0, math.pi / 2, 0)
			for i = -1, 1 do part(hall, "LightBulb", V(0.3, 2.4, 1.8), lamp.CFrame * C(1.1 * (lamp.CFrame:PointToObjectSpace(V(X, 0, Z)).X > 0 and 1 or -1), 0, i * 2.2), BULB, M.Neon, decor) end
		end
	end
	-- the front is put away while you skate, so it never hides the picture
	local front = new("Model", hall, { Name = "Front" })
	for _, t in { -1, 1 } do
		part(front, "GatePost", V(3, 17, 3), C(X - RX - 6, 7.5, Z + t * 10.5), WOOD, M.WoodPlanks)
		part(front, "GateCap", V(4, 1, 4), C(X - RX - 6, 16.4, Z + t * 10.5), SNOW, M.Snow, decor)
		part(front, "GateBand", V(3.3, 1.4, 3.3), C(X - RX - 6, 11, Z + t * 10.5), t < 0 and RED or BLUE, nil, decor)
	end
	part(front, "GateBeam", V(2, 6, 26), C(X - RX - 6, 20, Z), INK, nil, decor)
	part(front, "GateSnow", V(3, 1, 27), C(X - RX - 6, 23.4, Z), SNOW, M.Snow, decor)
	words(part(front, "GateSign", V(0.3, 5, 24), C(X - RX - 7.1, 20, Z), RED, nil, decor), F.Left, "TRAINING", CREAM)
	for i = 0, 8 do ball(front, "GateBulb", 0.9, V(X - RX - 7.3, 16.6, Z - 10 + i * 2.5), BULB, M.Neon) end
	-- signposts: one right in front of the spawn, one where the path begins
	for _, at in { { 19, 208, math.pi }, { 56, 204, math.rad(100) } } do
		local sp = C(at[1], 0, at[2]) * CFrame.Angles(0, at[3], 0)
		part(lobby, "SignPole", V(0.8, 9, 0.8), sp * C(0, 4, 0), DARKWOOD, M.Wood, decor)
		words(part(lobby, "TrainingSign", V(11, 3, 0.5), sp * C(0, 7.6, -0.5), GOLD, nil, decor), F.Front, "TRAINING  >", INK)
	end
	for _, p in hall:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanTouch = false
			if p.Parent.Name:sub(1, 4) == "Goal" then p.CanCollide, p.CastShadow = false, false end
		end
	end
end

-- mini games: a booth on each side of the path
for _, t in { -1, 1 } do
	local cf = CFrame.lookAt(V(t * 31, 0, 131), V(t * 10, 0, LZ))
	local color = t < 0 and RED or BLUE
	part(lobby, "BoothFloor", V(18, 1, 14), cf * C(0, -0.3, 0), CREAM)
	part(lobby, "BoothBack", V(18, 12, 1), cf * C(0, 6, 6), color, nil)
	for _, x in { -8.5, 8.5 } do part(lobby, "BoothPost", V(1, 13, 1), cf * C(x, 6.3, -6), DARKWOOD, M.Wood) end
	for i = 0, 5 do part(lobby, "BoothCloth", V(3.1, 0.5, 15), cf * C(-7.7 + i * 3.08, 13.2, 0) * CFrame.Angles(-0.08, 0, 0), i % 2 == 0 and color or CREAM, M.Fabric, decor) end
	local sgn = part(lobby, "BoothSign", V(18, 4.4, 0.8), cf * C(0, 16, -5.6), INK, nil, decor)
	words(sgn, F.Front, t < 0 and "TARGET SHOOT" or "ICE RACE", GOLD)
	for i = 0, 6 do ball(lobby, "BoothLight", 0.8, (cf * C(-8.4 + i * 2.8, 13.2, -7.3)).Position, BULB, M.Neon) end
	if t < 0 then
		for i, c in { CREAM, RED, CREAM, RED } do disc(lobby, "BigTarget", 9 - i * 2, 0.4, V(0, 0, 0), c, nil, decor).CFrame = cf * C(0, 6, 5.4 - i * 0.1) * CFrame.Angles(0, math.pi / 2, 0) end
	else
		for i = 0, 7 do for q = 0, 4 do part(lobby, "Flag", V(1.5, 1.5, 0.2), cf * C(-5.25 + i * 1.5, 3.4 + q * 1.5, 5.3), (i + q) % 2 == 0 and INK or CREAM, nil, decor) end end
	end
	local spot = part(lobby, t < 0 and "TargetSpot" or "RaceSpot", V(6, 5, 2), cf * C(0, 3, -1), RED, nil, { Transparency = 1, CanCollide = false })
	new("ProximityPrompt", spot, { Name = "PlayPrompt", ActionText = "Play", ObjectText = t < 0 and "Target Shoot" or "Ice Race", MaxActivationDistance = 14, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.E, HoldDuration = 0 })
end

-- ------------------------------------------------ the mini games have their own place, far away
do
	local field = new("Model", workspace, { Name = "Field" })
	local FX, FZ = Config.FIELD[1], Config.FIELD[2]
	part(field, "FieldGround", V(1300, 4, 900), C(FX + 150, -2.7, FZ), SNOW, M.Snow)
	local track, smooth = Config.TRACK, {}
	for i = 1, #track do -- a soft curve through all the points
		local a, b, c, d = track[(i - 2) % #track + 1], track[i], track[i % #track + 1], track[(i + 1) % #track + 1]
		for q = 0, 5 do
			local u = q / 6
			local function f(k)
				return 0.5 * (2 * b[k] + (c[k] - a[k]) * u + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * u * u + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * u ^ 3)
			end
			table.insert(smooth, V(FX + f(1), 0, FZ + f(2)))
		end
	end
	local HALF = 13
	local function near(p, skip) -- how close is the middle of the track, not counting this piece
		local best = 1e9
		for i, q in smooth do
			local gap = math.min((i - skip) % #smooth, (skip - i) % #smooth)
			if gap > 3 then best = math.min(best, (q - p).Magnitude) end
		end
		return best
	end
	for i, a in smooth do
		local b = smooth[i % #smooth + 1]
		local cf = CFrame.lookAt((a + b) / 2, b)
		local len = (b - a).Magnitude
		part(field, "TrackIce", V(HALF * 2, 1, len + 4), cf * C(0, -0.45 + (i % 2) * 0.02, 0), i % 2 == 0 and rgb(196, 230, 248) or rgb(208, 236, 250), nil, { Reflectance = 0.08, CastShadow = false })
		for _, t in { -1, 1 } do
			local at = cf * C(t * HALF, 0, 0)
			if near(at.Position, i) > HALF - 1 then
				part(field, "TrackWall", V(1.4, 3.2, len + 2.2), at * C(0, 1.4, 0), i % 2 == 0 and RED or CREAM, nil, { CastShadow = false })
				part(field, "TrackFence", V(1, 40, len + 2.2), at * C(0, 20, 0), CREAM, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
			end
		end
		if i % 6 == 4 then -- arrows on the ice
			for _, t in { -1, 1 } do part(field, "Arrow", V(1.2, 0.06, 6), cf * C(t * 1.9, 0.12, 0) * CFrame.Angles(0, t * 0.8, 0), GOLD, nil, decor) end
		end
	end
	local s0, s1 = smooth[1], smooth[2]
	local line = CFrame.lookAt(s0, s1)
	for i = 0, 12 do for q = 0, 1 do part(field, "StartLine", V(2, 0.06, 2), line * C(-12 + i * 2, 0.14, -3 + q * 2), (i + q) % 2 == 0 and INK or CREAM, nil, decor) end end
	for _, t in { -1, 1 } do
		part(field, "ArchPost", V(2.4, 20, 2.4), line * C(t * 15, 9, -2), t < 0 and RED or BLUE, nil, decor)
		ball(field, "ArchLight", 3.4, (line * C(t * 15, 20.4, -2)).Position, BULB, M.Neon)
	end
	for _, f in { F.Back, F.Front } do words(part(field, "ArchSign", V(33, 5.4, 1.6), line * C(0, 17, -2), INK, nil, decor), f, "ICE RACE", GOLD) end
	math.randomseed(77)
	for _ = 1, 90 do
		local x, z = FX - 220 + math.random() * 640, FZ - 190 + math.random() * 380
		local p = V(x, 0, z)
		if near(p, -99) > 30 and not (math.abs(x - FX - 300) < 62 and z > FZ - 80 and z < FZ + 90) then tree(x, z, 20 + math.random() * 20, 0, math.random() < 0.15) end
	end
	-- the shooting wall
	local SX = FX + 300
	part(field, "ShootIce", V(72, 1, 90), C(SX, -0.4, FZ + 20), ICE, nil, { Reflectance = 0.08, CastShadow = false })
	part(field, "ShootBack", V(64, 30, 2), C(SX, 14, FZ - 24), NAVY, nil, { CastShadow = false })
	part(field, "ShootTop", V(66, 2, 4), C(SX, 29.6, FZ - 24), SNOW, M.Snow, decor)
	for i, t in { -1, 1 } do
		part(field, "ShootSide", V(3, 31, 6), C(SX + t * 33, 14.5, FZ - 23), i == 1 and RED or BLUE, nil, decor)
		for q = 0, 5 do ball(field, "ShootLight", 1.6, V(SX + t * 33, 3 + q * 5, FZ - 19.4), BULB, M.Neon) end
		for q = 0, 6 do part(field, "ShootBoard", V(1.4, 4, 10.2), C(SX + t * 36, 1.6, FZ - 14 + q * 10), q % 2 == 0 and CREAM or GOLD, nil, decor) end
	end
	words(part(field, "ShootSign", V(50, 7, 1), C(SX, 34, FZ - 23) , INK, nil, decor), F.Back, "TARGET SHOOT", GOLD)
	part(field, "ShootLine", V(70, 0.06, 1), C(SX, 0.14, FZ + 22), RED, nil, decor)
end

-- falling snow
for _, p in { { 0, 70, 0, 230, 140 }, { 0, 60, LZ, 170, 170 } } do
	local cloud = part(nature, "SnowCloud", V(p[4], 1, p[5]), C(p[1], p[2], p[3]), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	new("ParticleEmitter", cloud, { Name = "Snow", Rate = 90, Lifetime = R.NumberRange.new(9, 12), Speed = R.NumberRange.new(6, 9), EmissionDirection = F.Bottom, Size = R.NumberSequence.new(0.35), SpreadAngle = R.Vector2.new(18, 18), LightInfluence = 0.4, Texture = "rbxasset://textures/particles/sparkles_main.dds" })
end

-- ------------------------------------------------ the other rinks wait in the storage
local storage = new("Folder", S("ReplicatedStorage"), { Name = "Rinks" })
require("./rinks")({ V = V, C = C, M = M, rgb = rgb, part = part, disc = disc, ball = ball, words = words, wedge = wedge, new = new, Enum = Enum, F = F, decor = decor, PEAK = PEAK,
	RED = RED, BLUE = BLUE, CREAM = CREAM, GOLD = GOLD, INK = INK, WOOD = WOOD, DARKWOOD = DARKWOOD, SNOW = SNOW, BULB = BULB }, storage)
for _, p in storage:GetDescendants() do
	if p:IsA("BasePart") then p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false end
end

-- ------------------------------------------------ puck
local puck = part(workspace, "Puck", V(0.42, 2 * Config.PUCK_R, 2 * Config.PUCK_R), C(0, 0.25, 0) * UP, rgb(18, 18, 22), nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, CanTouch = false })
local a0 = new("Attachment", puck, { Name = "A0", CFrame = C(0, 0, 0.5) })
local a1 = new("Attachment", puck, { Name = "A1", CFrame = C(0, 0, -0.5) })
new("Trail", puck, { Name = "Trail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.25, Enabled = false, LightEmission = 0.6, FaceCamera = true,
	Color = R.ColorSequence.new(rgb(120, 200, 255)) })
new("Fire", puck, { Name = "Fire", Size = 4, Heat = 5, Enabled = false })
new("Folder", workspace, { Name = "Roster" })

-- every block of every player must be a shape that Roblox can draw: a pipe is always round, never oval
for _, goalie in { false, true } do
	for _, jersey in { "None", "Stripes", "Checker", "Midnight", "Bolt", "Royal" } do
		for _, d in Rig.parts(1, 7, goalie, nil, { Jersey = jersey }) do
			assert(d.shape == "Block" or d.shape == "Sphere" or d.shape == "Head" or d.shape == "Cylinder", d.name .. " has a strange shape")
			assert(d.shape ~= "Cylinder" or math.abs(d.size.Y - d.size.Z) < 0.001, d.name .. " is an oval pipe")
		end
	end
end

-- golden statue on the plinth
local statue = new("Model", lobby, { Name = "Statue" })
do
	local st = Rig.state(false)
	local o = { x = 0, z = 0, a = math.pi / 2, vx = 0, vz = 0, puck = V(0, 0, 9), cheer = true }
	local pose
	for _ = 1, 90 do pose = Rig.pose(st, o, 1 / 60) end
	local limb = {}
	for i, n in Rig.LIMBS do limb[n] = i end
	for _, d in Rig.parts(1, 99, false) do
		if d.name ~= "BackNumber" and d.name ~= "Visor" then
			local cf = pose[limb[d.limb]] * d.cf
			local dark = d.color.R + d.color.G + d.color.B < 0.7
			local p = part(statue, d.name, d.size * 2, C(0, 7, LZ) * (C(cf.Position * 2) * cf.Rotation), dark and rgb(168, 112, 20) or GOLD, M.Metal, { CanCollide = false })
			if d.shape ~= "Block" then new("SpecialMesh", p, { MeshType = Enum.MeshType[d.shape], Scale = d.shape == "Head" and V(1.25, 1.25, 1.25) or V(1, 1, 1) }) end
		end
	end
end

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
-- late afternoon: low warm sun, soft purple shadows, and the lamps are on
for k, v in { Ambient = rgb(136, 136, 160), OutdoorAmbient = rgb(160, 162, 188), ColorShift_Top = rgb(255, 196, 140), Brightness = 2.2, ClockTime = 16.5, GeographicLatitude = 35, GlobalShadows = true, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, ExposureCompensation = 0 } do light[k] = v end
new("Atmosphere", light, { Density = 0.26, Offset = 0.15, Color = rgb(244, 208, 204), Decay = rgb(150, 140, 196), Glare = 0.2, Haze = 1.3 })
new("BloomEffect", light, { Intensity = 0.45, Size = 22, Threshold = 1.6 })
new("ColorCorrectionEffect", light, { Saturation = 0.16, Contrast = 0.07 })
local teams = S("Teams")
new("Team", teams, { Name = "Red", TeamColor = R.BrickColor.new("Bright red"), AutoAssignable = false })
new("Team", teams, { Name = "Blue", TeamColor = R.BrickColor.new("Bright blue"), AutoAssignable = false })
local sp = S("StarterPlayer")
sp.CameraMaxZoomDistance = 40
local rs = S("ReplicatedStorage")
local remotes = new("Folder", rs, { Name = "Remotes" })
for _, n in { "Action", "Fx", "Profile" } do new("RemoteEvent", remotes, { Name = n }) end
for _, n in { "Input", "Snap" } do new("UnreliableRemoteEvent", remotes, { Name = n }) end -- small and quick: a lost message does not matter
new("RemoteFunction", remotes, { Name = "Menu" })
local state = new("Configuration", rs, { Name = "State" })
for k, v in { Red = 0, Blue = 0, Time = Config.MATCH_SECONDS, Message = "", Sub = "", Waiting = 0, Phase = "Idle", Live = false, Replay = false, Rink = "Stadium", Crew1 = "", Crew2 = "", Podium = 0, PodiumName = "", PodiumInfo = "" } do state:SetAttribute(k, v) end
local shared = new("Folder", rs, { Name = "Shared" })
for _, n in { "Config", "Spins", "Progress", "Games", "Sim", "Rig", "Net", "Commentator", "Logos", "Crews", "CrewMenu", "CoinShop", "Podium", "HUD", "Look", "Menus", "Arcade", "Rinks", "Training" } do new("ModuleScript", shared, { Name = n, Source = fs.readFile(`src/{n}.luau`) }) end
new("Script", S("ServerScriptService"), { Name = "Server", Source = fs.readFile("src/Server.server.luau") })
new("LocalScript", new("StarterPlayerScripts", sp, { Name = "StarterPlayerScripts" }), { Name = "Client", Source = fs.readFile("src/Client.client.luau") })

-- big things beside the rink throw no shadow, so the ice stays clean and the puck is easy to see
for _, p in workspace:GetDescendants() do
	if p:IsA("BasePart") and (p:IsDescendantOf(world) or p:IsDescendantOf(nature) or p.Name:match("^Gate") or p.Name:match("^Front") or p.Name == "Board" or p.Name == "GlassPost") then p.CastShadow = false end
end
fs.writeFile("SlapshotLegends.rbxl", R.serializePlace(game))

-- parts list for the preview pictures
if process.args[1] then
	local out = {}
	for _, src in { workspace, icons, storage } do
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") then
				local mesh, sg = p:FindFirstChildOfClass("SpecialMesh"), p:FindFirstChildOfClass("SurfaceGui")
				local label = sg and sg:FindFirstChildOfClass("TextLabel")
				if p.Transparency < 1 or label then
					table.insert(out, { n = p.Name, g = p.Parent.Name, top = (function() local o = p; while o.Parent and o.Parent ~= src do o = o.Parent end return o.Name end)(), s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, sh = p.CastShadow,
						shape = mesh and mesh.MeshType.Name or p.ClassName == "WedgePart" and "Wedge" or p.Shape.Name,
						text = label and label.Text, face = sg and sg.Face.Name, tk = label and { label.TextColor3.R, label.TextColor3.G, label.TextColor3.B } })
				end
			end
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
	print("parts", #out)
end
