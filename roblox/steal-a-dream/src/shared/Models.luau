-- What every character looks like. A character is a list of simple shapes, each stuck to a "bone" that can move.
-- Characters face -Z and stand on Y = 0. Cylinders are long along X, like normal Roblox cylinders.

local rgb = Color3.fromRGB
local v3 = Vector3.new

local WHITE, BLACK = rgb(250, 250, 255), rgb(35, 32, 45)
local PINK = rgb(255, 150, 170)

local Models = {}

local function model(bones)
	local m = { bones = {}, parts = {} }
	for _, bone in bones do
		table.insert(m.bones, { name = bone[1], parent = bone[2], pivot = bone[3] })
	end
	local function add(shape)
		return function(bone, size, pos, color, opts)
			opts = opts or {}
			table.insert(m.parts, {
				bone = bone, shape = shape, size = size, pos = pos, color = color,
				rot = opts.rot or Vector3.zero, tag = opts.tag, neon = opts.neon, alpha = opts.alpha or 0,
			})
		end
	end
	m.ball, m.box, m.cyl = add("ball"), add("box"), add("cyl")
	return m
end

-- Two shiny eyes. gap is the distance between them.
local function eyes(m, bone, center, gap, size, tag)
	for _, side in { -1, 1 } do
		local at = center + v3(side * gap / 2, 0, 0)
		m.ball(bone, v3(size, size * 1.25, size * 0.5), at, BLACK, { tag = tag })
		m.ball(bone, v3(size * 0.4, size * 0.4, size * 0.3), at + v3(-size * 0.16, size * 0.3, -size * 0.2), WHITE, { tag = tag })
	end
end

local function cheeks(m, bone, center, gap, size)
	for _, side in { -1, 1 } do
		m.ball(bone, v3(size, size * 0.6, size * 0.4), center + v3(side * gap / 2, 0, 0), PINK)
	end
end

do -- Sleepy Puppy, the level 1 monster
	local FUR, DARK, CREAM = rgb(236, 178, 112), rgb(160, 98, 58), rgb(255, 240, 215)
	local BLUE, RED = rgb(95, 130, 245), rgb(235, 70, 85)
	local m = model({
		{ "body", nil, v3(0, 2.6, 0) },
		{ "head", "body", v3(0, 4.2, -2.2) },
		{ "earL", "head", v3(-2.0, 6.7, -2.9) },
		{ "earR", "head", v3(2.0, 6.7, -2.9) },
		{ "jaw", "head", v3(0, 4.5, -4.4) },
		{ "cap", "head", v3(0, 7.2, -2.7) },
		{ "capTip", "cap", v3(0.5, 9.0, -2.4) },
		{ "tail", "body", v3(0, 3.6, 2.9) },
		{ "legFL", "body", v3(-1.35, 2.2, -1.8) },
		{ "legFR", "body", v3(1.35, 2.2, -1.8) },
		{ "legBL", "body", v3(-1.35, 2.2, 1.9) },
		{ "legBR", "body", v3(1.35, 2.2, 1.9) },
	})
	m.ball("body", v3(4.7, 4.2, 6.6), v3(0, 3.0, 0.1), FUR)
	m.ball("body", v3(3.6, 3.0, 4.6), v3(0, 2.3, -0.9), CREAM)
	m.ball("body", v3(2.6, 1.6, 2.6), v3(0.9, 4.4, 1.2), DARK)
	m.cyl("body", v3(0.7, 3.5, 3.5), v3(0, 4.0, -2.3), RED, { rot = v3(0, 90, 0) })
	m.ball("body", v3(0.9, 0.9, 0.5), v3(0, 2.3, -3.2), rgb(255, 210, 70))
	m.ball("head", v3(5.4, 4.7, 4.7), v3(0, 5.7, -3.0), FUR)
	m.ball("head", v3(1.9, 2.1, 1.2), v3(1.25, 6.2, -4.75), DARK)
	m.ball("head", v3(2.7, 1.9, 2.0), v3(0, 4.95, -5.05), CREAM)
	m.ball("head", v3(1.15, 0.8, 0.7), v3(0, 5.55, -5.95), BLACK)
	m.ball("head", v3(0.35, 0.2, 0.2), v3(-0.2, 5.75, -6.22), WHITE)
	cheeks(m, "head", v3(0, 5.05, -4.85), 3.7, 0.9)
	eyes(m, "head", v3(0, 6.25, -5.25), 2.5, 0.85, "open")
	for _, side in { -1, 1 } do
		-- sleeping eyes: two little bars that make a smile shape
		for _, half in { -1, 1 } do
			m.box("head", v3(0.5, 0.15, 0.2), v3(side * 1.25 + half * 0.2, 6.1, -5.32), BLACK,
				{ rot = v3(0, 0, half * 22), tag = "closed" })
		end
		m.box("head", v3(1.15, 0.26, 0.3), v3(side * 1.25, 7.0, -5.15), rgb(110, 62, 38), { rot = v3(0, 0, side * 20), tag = "angry" })
		local ear, leg = if side < 0 then "earL" else "earR", if side < 0 then "L" else "R"
		m.ball(ear, v3(1.3, 3.5, 2.1), v3(side * 2.55, 5.4, -2.9), DARK, { rot = v3(0, 0, side * 12) })
		for _, place in { { "legF", -1.8 }, { "legB", 1.9 } } do
			m.ball(place[1] .. leg, v3(1.55, 2.6, 1.7), v3(side * 1.35, 1.4, place[2]), FUR)
			m.ball(place[1] .. leg, v3(1.75, 0.95, 2.1), v3(side * 1.35, 0.48, place[2] - 0.25), CREAM)
		end
	end
	m.ball("jaw", v3(1.7, 0.7, 1.5), v3(0, 4.2, -4.9), rgb(140, 50, 65), { tag = "open" })
	m.ball("jaw", v3(1.0, 0.35, 1.7), v3(0, 4.25, -5.35), rgb(255, 120, 140), { tag = "open" })
	m.ball("tail", v3(0.95, 0.95, 2.8), v3(0, 4.5, 3.6), FUR, { rot = v3(-45, 0, 0) })
	m.ball("tail", v3(0.9, 0.9, 1.1), v3(0, 5.35, 4.45), CREAM, { rot = v3(-45, 0, 0) })
	m.cyl("cap", v3(0.8, 3.4, 3.4), v3(0, 7.65, -2.8), WHITE, { rot = v3(0, 0, 90) })
	m.ball("cap", v3(2.9, 2.5, 2.9), v3(0.05, 8.3, -2.7), BLUE)
	m.cyl("cap", v3(0.3, 2.75, 2.75), v3(0.1, 8.75, -2.65), WHITE, { rot = v3(0, 0, 84) })
	m.ball("capTip", v3(1.7, 2.1, 1.7), v3(0.95, 9.5, -2.3), BLUE, { rot = v3(0, 0, -50) })
	m.ball("capTip", v3(1.15, 1.15, 1.15), v3(1.95, 9.75, -2.2), WHITE)
	Models.Puppy = m
end

do
	local WOOL, FACE = rgb(248, 246, 255), rgb(90, 80, 110)
	local m = model({
		{ "body", nil, v3(0, 2, 0) },
		{ "head", "body", v3(0, 2.3, -1.1) },
		{ "wingL", "body", v3(-0.9, 2.6, 0.1) },
		{ "wingR", "body", v3(0.9, 2.6, 0.1) },
		{ "legs", "body", v3(0, 1.4, 0) },
	})
	m.ball("body", v3(2.3, 1.9, 2.5), v3(0, 2, 0), WOOL)
	for _, p in { { -0.7, 2.5, -0.6 }, { 0.7, 2.5, -0.6 }, { 0, 2.8, 0 }, { -0.7, 2.5, 0.7 }, { 0.7, 2.5, 0.7 }, { -0.9, 1.8, 0 }, { 0.9, 1.8, 0 }, { 0, 2.1, 1.1 } } do
		m.ball("body", v3(1.15, 1.1, 1.15), v3(p[1], p[2], p[3]), WOOL)
	end
	m.ball("head", v3(1.35, 1.4, 1.2), v3(0, 2.45, -1.55), FACE)
	m.ball("head", v3(1.2, 0.7, 0.9), v3(0, 3.1, -1.4), WOOL)
	for _, side in { -1, 1 } do
		m.ball("head", v3(0.8, 0.35, 0.35), v3(side * 0.85, 2.65, -1.4), FACE, { rot = v3(0, 0, -side * 20) })
		m.ball("head", v3(0.42, 0.52, 0.25), v3(side * 0.32, 2.55, -2.05), WHITE)
		m.ball("head", v3(0.22, 0.32, 0.2), v3(side * 0.3, 2.53, -2.14), BLACK)
		local wing = if side < 0 then "wingL" else "wingR"
		m.ball(wing, v3(1.7, 0.25, 1.0), v3(side * 1.75, 2.75, 0.1), rgb(255, 225, 130))
		m.ball(wing, v3(1.2, 0.22, 0.8), v3(side * 1.6, 2.7, 0.6), rgb(255, 240, 180))
		for _, z in { -0.6, 0.6 } do
			m.ball("legs", v3(0.4, 0.9, 0.4), v3(side * 0.5, 0.95, z), FACE)
		end
	end
	Models.FlyingSheep = m
end

do
	local MINT, DEEP = rgb(90, 215, 195), rgb(50, 165, 160)
	local m = model({
		{ "body", nil, v3(0, 0, 0) },
		{ "head", "body", v3(0, 2.4, 0) },
		{ "jaw", "body", v3(0, 1.35, -0.45) },
		{ "armL", "body", v3(-0.6, 1.5, 0) },
		{ "armR", "body", v3(0.6, 1.5, 0) },
	})
	m.ball("body", v3(1.35, 3.0, 1.15), v3(0, 1.45, 0), MINT)
	m.ball("body", v3(1.5, 0.7, 1.3), v3(0, 0.35, 0), DEEP)
	eyes(m, "body", v3(0, 2.0, -0.5), 0.6, 0.34)
	cheeks(m, "body", v3(0, 1.65, -0.5), 0.95, 0.28)
	m.ball("jaw", v3(0.62, 0.42, 0.3), v3(0, 1.38, -0.53), rgb(130, 40, 60))
	m.ball("jaw", v3(0.36, 0.2, 0.2), v3(0, 1.28, -0.62), PINK)
	m.ball("head", v3(0.75, 1.3, 0.75), v3(0, 2.9, 0), DEEP)
	m.box("head", v3(1.15, 1.5, 0.45), v3(0, 3.9, 0.1), MINT)
	for row = 0, 3 do
		m.box("head", v3(1.0, 0.24, 0.55), v3(0, 3.38 + row * 0.36, -0.35), if row % 2 == 0 then WHITE else rgb(160, 210, 255))
	end
	m.ball("head", v3(1.0, 0.55, 0.7), v3(0, 4.75, -0.3), WHITE)
	m.ball("head", v3(0.5, 0.45, 0.5), v3(0.15, 5.05, -0.3), rgb(255, 120, 150))
	for _, side in { -1, 1 } do
		m.ball(if side < 0 then "armL" else "armR", v3(1.0, 0.34, 0.34), v3(side * 1.0, 1.45, 0), DEEP)
	end
	Models.TalkingToothbrush = m
end

do
	local A, B = rgb(255, 120, 130), rgb(255, 235, 225)
	local m = model({
		{ "foot", nil, v3(0, 0, 0) },
		{ "mid", "foot", v3(0, 1.0, 0.3) },
		{ "top", "mid", v3(0, 2.3, 0.3) },
	})
	m.ball("foot", v3(1.6, 1.35, 2.9), v3(0, 0.68, -0.4), A)
	m.ball("foot", v3(1.5, 1.2, 1.2), v3(0, 0.66, -1.35), rgb(255, 205, 90))
	m.ball("foot", v3(1.45, 1.4, 1.3), v3(0, 0.75, 0.6), rgb(255, 205, 90))
	for i = 0, 4 do
		m.cyl(if i < 3 then "mid" else "top", v3(0.5, 1.5, 1.5), v3(0, 1.35 + i * 0.47, 0.3), if i % 2 == 0 then B else A, { rot = v3(0, 0, 90) })
	end
	m.cyl("top", v3(0.5, 1.8, 1.8), v3(0, 3.75, 0.3), B, { rot = v3(0, 0, 90) })
	m.ball("top", v3(1.35, 0.2, 1.35), v3(0, 3.96, 0.3), rgb(150, 60, 80))
	eyes(m, "top", v3(0, 3.1, -0.48), 0.66, 0.36)
	cheeks(m, "top", v3(0, 2.72, -0.44), 1.0, 0.28)
	m.ball("top", v3(0.45, 0.25, 0.2), v3(0, 2.68, -0.47), rgb(130, 40, 60))
	Models.DancingSock = m
end

do
	local NAVY, ORANGE, PILLOW = rgb(70, 85, 150), rgb(255, 165, 60), rgb(255, 250, 240)
	local m = model({
		{ "body", nil, v3(0, 0.2, 0) },
		{ "head", "body", v3(0, 2.6, 0) },
		{ "wingL", "body", v3(-1.05, 2.5, 0) },
		{ "wingR", "body", v3(1.05, 2.5, 0) },
		{ "footL", nil, v3(-0.55, 0.1, 0) },
		{ "footR", nil, v3(0.55, 0.1, 0) },
	})
	m.ball("body", v3(2.5, 2.9, 2.1), v3(0, 1.65, 0), NAVY)
	m.ball("body", v3(2.0, 2.3, 1.2), v3(0, 1.55, -0.55), PILLOW)
	for _, corner in { { -0.85, 0.75 }, { 0.85, 0.75 }, { -0.85, 2.3 }, { 0.85, 2.3 } } do
		m.ball("body", v3(0.55, 0.5, 0.5), v3(corner[1], corner[2], -0.75), PILLOW)
	end
	m.ball("body", v3(0.18, 0.18, 0.12), v3(0, 1.5, -1.15), rgb(210, 200, 225))
	m.ball("head", v3(1.95, 1.75, 1.8), v3(0, 3.35, 0), NAVY)
	for _, side in { -1, 1 } do
		m.ball("head", v3(0.95, 1.05, 0.5), v3(side * 0.36, 3.35, -0.68), WHITE)
		m.ball(if side < 0 then "wingL" else "wingR", v3(0.4, 1.7, 1.0), v3(side * 1.3, 1.75, 0), NAVY, { rot = v3(0, 0, side * 14) })
		m.ball(if side < 0 then "footL" else "footR", v3(0.95, 0.35, 1.3), v3(side * 0.55, 0.18, -0.35), ORANGE)
	end
	eyes(m, "head", v3(0, 3.42, -0.9), 0.72, 0.32)
	m.ball("head", v3(0.55, 0.35, 0.65), v3(0, 3.1, -1.05), ORANGE)
	cheeks(m, "head", v3(0, 3.05, -0.85), 1.15, 0.28)
	Models.PillowPenguin = m
end

do
	local RED, GOLD = rgb(240, 85, 85), rgb(255, 205, 80)
	local m = model({
		{ "body", nil, v3(0, 0.3, 0) },
		{ "bells", "body", v3(0, 3.1, 0) },
		{ "hammer", "body", v3(0, 2.9, 0) },
		{ "brows", "body", v3(0, 2.4, -0.7) },
		{ "footL", nil, v3(-0.7, 0.5, 0) },
		{ "footR", nil, v3(0.7, 0.5, 0) },
	})
	m.cyl("body", v3(1.2, 3.0, 3.0), v3(0, 1.85, 0), RED, { rot = v3(0, 90, 0) })
	m.cyl("body", v3(0.2, 2.45, 2.45), v3(0, 1.85, -0.58), WHITE, { rot = v3(0, 90, 0) })
	for i = 0, 11 do
		local a = math.rad(i * 30)
		m.ball("body", v3(0.16, 0.16, 0.1), v3(math.sin(a) * 1.02, 1.85 + math.cos(a) * 1.02, -0.69), RED)
	end
	eyes(m, "body", v3(0, 2.05, -0.7), 0.85, 0.36)
	m.ball("body", v3(0.8, 0.2, 0.15), v3(0, 1.3, -0.7), BLACK)
	for _, side in { -1, 1 } do
		m.box("brows", v3(0.62, 0.17, 0.15), v3(side * 0.43, 2.42, -0.75), BLACK, { rot = v3(0, 0, side * 24) })
		m.ball("bells", v3(1.25, 0.95, 1.0), v3(side * 0.85, 3.45, 0), GOLD, { rot = v3(0, 0, -side * 28) })
		m.ball(if side < 0 then "footL" else "footR", v3(0.65, 0.7, 0.8), v3(side * 0.9, 0.35, 0), GOLD)
	end
	m.cyl("hammer", v3(1.1, 0.16, 0.16), v3(0, 3.5, 0), BLACK, { rot = v3(0, 0, 90) })
	m.ball("hammer", v3(0.5, 0.42, 0.42), v3(0, 4.05, 0), BLACK)
	Models.GrumpyAlarmClock = m
end

do
	local CAKE, EDGE, SYRUP, BUTTER = rgb(250, 200, 125), rgb(214, 145, 75), rgb(170, 88, 40), rgb(255, 236, 120)
	local m = model({
		{ "plate", nil, v3(0, 0, 0) },
		{ "cake1", "plate", v3(0, 0.3, 0) },
		{ "cake2", "cake1", v3(0, 0.95, 0) },
		{ "head", "cake2", v3(0, 1.65, 0) },
		{ "earL", "head", v3(-0.8, 3.1, 0) },
		{ "earR", "head", v3(0.8, 3.1, 0) },
		{ "tail", "cake1", v3(0.3, 0.8, 1.3) },
	})
	m.cyl("plate", v3(0.25, 4.1, 4.1), v3(0, 0.13, 0), WHITE, { rot = v3(0, 0, 90) })
	for i, name in { "cake1", "cake2" } do
		local y = 0.58 + (i - 1) * 0.62
		m.cyl(name, v3(0.56, 3.3 - i * 0.12, 3.3 - i * 0.12), v3(0, y, 0), EDGE, { rot = v3(0, 0, 90) })
		m.cyl(name, v3(0.2, 3.1 - i * 0.12, 3.1 - i * 0.12), v3(0, y + 0.24, 0), CAKE, { rot = v3(0, 0, 90) })
	end
	m.ball("cake2", v3(2.5, 0.35, 2.5), v3(0, 1.6, 0), SYRUP)
	for _, drip in { { -1.0, -1.15 }, { 0.2, -1.5 }, { 1.15, -0.95 } } do
		m.ball("cake2", v3(0.5, 1.0, 0.4), v3(drip[1], 1.2, drip[2]), SYRUP)
	end
	m.ball("head", v3(2.6, 2.0, 2.1), v3(0, 2.55, 0), CAKE)
	m.ball("head", v3(1.0, 0.65, 0.5), v3(0, 2.25, -0.95), rgb(255, 240, 215))
	eyes(m, "head", v3(0, 2.72, -0.92), 1.15, 0.4)
	cheeks(m, "head", v3(0, 2.3, -0.9), 1.65, 0.36)
	m.ball("head", v3(0.26, 0.18, 0.16), v3(0, 2.42, -1.2), PINK)
	m.box("head", v3(0.8, 0.26, 0.8), v3(0, 3.6, 0), BUTTER, { rot = v3(0, 20, 0) })
	for _, side in { -1, 1 } do
		local ear = if side < 0 then "earL" else "earR"
		m.ball(ear, v3(0.8, 1.25, 0.45), v3(side * 0.85, 3.45, 0), EDGE, { rot = v3(0, 0, -side * 18) })
		m.ball(ear, v3(0.42, 0.75, 0.3), v3(side * 0.84, 3.4, -0.16), PINK, { rot = v3(0, 0, -side * 18) })
		for _, tilt in { -8, 8 } do
			m.box("head", v3(0.85, 0.06, 0.06), v3(side * 1.25, 2.3 + tilt * 0.012, -0.85), BLACK, { rot = v3(0, side * 20, side * tilt) })
		end
	end
	m.ball("tail", v3(0.5, 0.5, 1.7), v3(0.3, 1.25, 2.0), EDGE, { rot = v3(-38, 0, 0) })
	m.ball("tail", v3(0.55, 1.2, 0.55), v3(0.3, 2.2, 2.6), CAKE)
	Models.PancakeCat = m
end

do
	local PAPER, INK, RED = rgb(240, 238, 225), rgb(70, 75, 110), rgb(235, 60, 75)
	local m = model({
		{ "low", nil, v3(0, 0.6, 0) },
		{ "top", "low", v3(0, 1.75, 0.55) },
		{ "armL", "low", v3(-1.3, 1.5, 0) },
		{ "armR", "low", v3(1.3, 1.5, 0) },
		{ "footL", nil, v3(-0.7, 0.6, 0) },
		{ "footR", nil, v3(0.7, 0.6, 0) },
	})
	m.box("low", v3(2.8, 1.2, 1.3), v3(0, 1.15, 0), PAPER)
	m.box("low", v3(2.5, 0.2, 1.1), v3(0, 1.76, -0.05), rgb(120, 30, 50))
	m.ball("low", v3(1.3, 0.35, 1.3), v3(0, 1.9, -0.35), rgb(255, 110, 130))
	m.box("top", v3(2.8, 1.8, 1.3), v3(0, 2.85, 0), PAPER)
	for i = 0, 2 do
		m.box("top", v3(2.0, 0.09, 0.06), v3(0, 3.55 - i * 0.25, -0.67), rgb(150, 190, 235))
	end
	m.box("low", v3(2.0, 0.09, 0.06), v3(0, 1.05, -0.67), rgb(150, 190, 235))
	for i = -2, 2 do
		m.box("top", v3(0.36, 0.36, 0.2), v3(i * 0.55, 1.95, -0.56), WHITE, { rot = v3(0, 0, 45) })
		if i < 2 then
			m.box("low", v3(0.32, 0.32, 0.2), v3(i * 0.55 + 0.27, 1.8, -0.56), WHITE, { rot = v3(0, 0, 45) })
		end
	end
	for _, side in { -1, 1 } do
		m.ball("top", v3(0.85, 0.85, 0.3), v3(side * 0.62, 2.85, -0.66), rgb(255, 225, 90), { neon = true })
		m.ball("top", v3(0.28, 0.5, 0.2), v3(side * 0.55, 2.82, -0.8), BLACK)
		m.box("top", v3(1.0, 0.22, 0.2), v3(side * 0.64, 3.3, -0.76), INK, { rot = v3(0, 0, side * 22) })
		local arm = if side < 0 then "armL" else "armR"
		m.cyl(arm, v3(1.7, 0.36, 0.36), v3(side * 2.05, 1.5, 0), rgb(255, 200, 70))
		m.ball(arm, v3(0.5, 0.36, 0.36), v3(side * 2.95, 1.5, 0), INK)
		m.ball(if side < 0 then "footL" else "footR", v3(0.9, 0.6, 1.2), v3(side * 0.7, 0.3, -0.15), INK)
	end
	m.box("top", v3(0.7, 0.16, 0.06), v3(0.9, 3.45, -0.7), RED, { rot = v3(0, 0, 45) })
	m.box("top", v3(0.7, 0.16, 0.06), v3(0.9, 3.45, -0.7), RED, { rot = v3(0, 0, -45) })
	Models.HomeworkMonster = m
end

do
	local SKIN, NAIL, SLEEVE = rgb(120, 95, 190), rgb(190, 255, 120), rgb(50, 42, 80)
	local bones = { { "palm", nil, v3(0, 0.9, 0.8) }, { "eye", "palm", v3(0, 1.9, -0.1) }, { "wrist", "palm", v3(0, 1.3, 1.1) } }
	local fingers = { { "f1", -1.2, -0.25, 24 }, { "f2", -0.65, -0.85, 9 }, { "f3", 0, -1.0, 0 }, { "f4", 0.65, -0.85, -9 }, { "f5", 1.25, 0.1, -38 } }
	for _, f in fingers do
		table.insert(bones, { f[1], "palm", v3(f[2], 1.35, f[3]) })
		table.insert(bones, { f[1] .. "b", f[1], v3(f[2], 1.55, f[3] - 0.95) })
	end
	local m = model(bones)
	m.ball("palm", v3(2.9, 1.2, 2.6), v3(0, 1.4, 0.2), SKIN)
	for _, f in fingers do
		m.ball(f[1], v3(0.72, 0.75, 1.35), v3(f[2], 1.48, f[3] - 0.45), SKIN)
		m.ball(f[1] .. "b", v3(0.62, 1.5, 0.66), v3(f[2], 0.85, f[3] - 1.05), SKIN)
		m.ball(f[1] .. "b", v3(0.46, 0.55, 0.3), v3(f[2], 0.3, f[3] - 1.3), NAIL)
	end
	m.ball("eye", v3(1.5, 1.4, 1.4), v3(0, 2.2, -0.1), WHITE)
	m.ball("eye", v3(0.8, 0.85, 0.4), v3(0, 2.25, -0.7), rgb(255, 80, 95))
	m.ball("eye", v3(0.3, 0.6, 0.3), v3(0, 2.25, -0.85), BLACK)
	m.cyl("wrist", v3(1.5, 1.7, 1.7), v3(0, 1.45, 1.7), SKIN, { rot = v3(0, 90, 0) })
	m.cyl("wrist", v3(0.9, 2.3, 2.3), v3(0, 1.45, 2.35), SLEEVE, { rot = v3(0, 90, 0) })
	m.cyl("wrist", v3(0.25, 2.5, 2.5), v3(0, 1.45, 1.9), rgb(255, 205, 80), { rot = v3(0, 90, 0) })
	Models.UnderBedHand = m
end

do -- a dream bubble. Its middle is at Y = 0.
	local function bubble(name, skin, mist, glow)
		local m = model({ { "skin", nil, Vector3.zero }, { "swirl", "skin", Vector3.zero } })
		m.ball("skin", v3(4, 4, 4), Vector3.zero, skin, { alpha = 0.6 })
		m.ball("skin", v3(1.1, 0.7, 0.3), v3(-0.85, 1.05, -1.42), WHITE, { rot = v3(35, 30, 20), alpha = 0.1 })
		m.ball("skin", v3(0.35, 0.35, 0.2), v3(-1.3, 0.35, -1.4), WHITE, { rot = v3(10, 40, 0), alpha = 0.1 })
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			m.ball("swirl", v3(1.25, 0.95, 1.25), v3(math.cos(a) * 0.75, math.sin(a * 2) * 0.3, math.sin(a) * 0.75), mist, { alpha = 0.25 })
		end
		m.ball("swirl", v3(0.9, 0.9, 0.9), Vector3.zero, glow, { neon = true })
		Models[name] = m
	end
	bubble("DreamBubble", rgb(165, 215, 255), rgb(255, 190, 235), rgb(255, 245, 190))
	bubble("NightmareBubble", rgb(95, 50, 140), rgb(60, 30, 85), rgb(255, 60, 85))
end

-- Things players wear. Y = 0 is the top of the head, or the bottom of the foot.
local function wearable(name, build)
	local m = model({ { "root", nil, Vector3.zero } })
	build(m)
	Models[name] = m
end

wearable("Hat1", function(m) -- Striped Nightcap
	local BLUE = rgb(95, 130, 245)
	m.cyl("root", v3(0.3, 1.45, 1.45), v3(0, 0, 0), WHITE, { rot = v3(0, 0, 90) })
	m.ball("root", v3(1.25, 1.2, 1.25), v3(0, 0.25, 0), BLUE)
	m.cyl("root", v3(0.14, 1.16, 1.16), v3(0.03, 0.5, 0), WHITE, { rot = v3(0, 0, 82) })
	m.ball("root", v3(0.7, 1.0, 0.7), v3(0.35, 0.85, 0), BLUE, { rot = v3(0, 0, -55) })
	m.ball("root", v3(0.45, 0.45, 0.45), v3(0.85, 0.85, 0), WHITE)
end)
wearable("Hat2", function(m) -- Cupcake Hat
	m.cyl("root", v3(0.55, 1.25, 1.25), v3(0, 0.15, 0), rgb(255, 160, 90), { rot = v3(0, 0, 90) })
	m.ball("root", v3(1.6, 0.65, 1.6), v3(0, 0.5, 0), rgb(255, 170, 210))
	m.ball("root", v3(1.15, 0.6, 1.15), v3(0, 0.85, 0), rgb(255, 190, 222))
	m.ball("root", v3(0.65, 0.5, 0.65), v3(0, 1.15, 0), rgb(255, 210, 232))
	m.ball("root", v3(0.38, 0.38, 0.38), v3(0, 1.45, 0), rgb(235, 50, 70))
end)
wearable("Hat3", function(m) -- Owl Hat
	local BROWN = rgb(150, 105, 75)
	m.ball("root", v3(1.5, 1.4, 1.45), v3(0, 0.3, 0), BROWN)
	for _, side in { -1, 1 } do
		m.ball("root", v3(0.35, 0.7, 0.3), v3(side * 0.5, 0.95, 0), BROWN, { rot = v3(0, 0, -side * 25) })
		m.ball("root", v3(0.62, 0.62, 0.25), v3(side * 0.3, 0.5, -0.6), rgb(255, 235, 170))
		m.ball("root", v3(0.28, 0.34, 0.18), v3(side * 0.28, 0.5, -0.72), BLACK)
	end
	m.ball("root", v3(0.2, 0.28, 0.3), v3(0, 0.3, -0.74), rgb(255, 170, 60))
end)
wearable("Shoes1", function(m) -- Fuzzy Slippers
	local PUFF = rgb(255, 175, 205)
	m.ball("root", v3(1.2, 0.75, 1.7), v3(0, 0.3, -0.15), PUFF)
	for _, side in { -1, 1 } do
		m.ball("root", v3(0.28, 0.75, 0.25), v3(side * 0.25, 0.75, -0.5), WHITE, { rot = v3(0, 0, -side * 15) })
		m.ball("root", v3(0.14, 0.17, 0.1), v3(side * 0.2, 0.42, -0.93), BLACK)
	end
end)
wearable("Shoes2", function(m) -- Jelly Sneakers
	m.ball("root", v3(1.2, 0.35, 1.75), v3(0, 0.08, -0.15), WHITE)
	m.ball("root", v3(1.1, 0.8, 1.6), v3(0, 0.38, -0.12), rgb(110, 235, 190), { alpha = 0.2 })
	m.box("root", v3(0.6, 0.08, 0.5), v3(0, 0.74, -0.35), rgb(255, 110, 160), { rot = v3(14, 0, 0) })
end)
wearable("Shoes3", function(m) -- Troll Boots
	local GREEN = rgb(105, 155, 75)
	m.ball("root", v3(1.35, 0.95, 1.9), v3(0, 0.35, -0.2), GREEN)
	m.cyl("root", v3(0.45, 1.3, 1.3), v3(0, 0.85, 0.05), rgb(140, 95, 60), { rot = v3(0, 0, 90) })
	for i = -1, 1 do
		m.ball("root", v3(0.3, 0.32, 0.34), v3(i * 0.36, 0.22, -1.1), rgb(250, 240, 210))
	end
end)

return Models
