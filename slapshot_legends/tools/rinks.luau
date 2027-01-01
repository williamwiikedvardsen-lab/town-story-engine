-- The worlds around the ice: a frozen lake, a city rooftop and a pirate ship. Used by build.luau.
local CFrame = require("@lune/roblox").CFrame
return function(k, parent)
	local V, C, M, rgb, part, disc, ball, words, wedge, new = k.V, k.C, k.M, k.rgb, k.part, k.disc, k.ball, k.words, k.wedge, k.new
	local Enum, F, decor = k.Enum, k.F, k.decor
	local RED, BLUE, CREAM, GOLD, INK, WOOD, DARKWOOD, SNOW, BULB = k.RED, k.BLUE, k.CREAM, k.GOLD, k.INK, k.WOOD, k.DARKWOOD, k.SNOW, k.BULB
	local R = math.random
	local function bulb(m, pos, color, d)
		ball(m, "Bulb", d or 1, pos, color or BULB, M.Neon).CastShadow = false
	end
	local function rope(m, a, b, color, w)
		part(m, "Rope", V(w or 0.2, w or 0.2, (a - b).Magnitude), CFrame.lookAt((a + b) / 2, b), color or INK, nil, decor)
	end
	local function lights(m, a, b, n, colors) -- a string of lamps that hangs a little
		local last = a
		for i = 1, n do
			local u = i / n
			local p = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * 4, 0)
			rope(m, last, p, INK, 0.15)
			if i < n then bulb(m, p - V(0, 0.5, 0), colors[i % #colors + 1], 1.1) end
			last = p
		end
	end

	-- ------------------------------------------------ FROZEN LAKE, at night
	math.randomseed(31)
	local m = new("Model", parent, { Name = "RinkLake" })
	disc(m, "LakeIce", 420, 0.6, V(0, -0.95, 0), rgb(92, 150, 200), nil, decor)
	for _ = 1, 50 do -- cracks
		part(m, "Crack", V(10 + R() * 30, 0.05, 0.25), C((R() * 2 - 1) * 180, -0.6, (R() < 0.5 and -1 or 1) * (62 + R() * 100)) * CFrame.Angles(0, R() * 3, 0), rgb(190, 226, 246), nil, decor)
	end
	local function pine(x, z, h)
		disc(m, "Trunk", h * 0.1, h * 0.3, V(x, h * 0.12 - 1, z), DARKWOOD, nil, decor)
		for i = 0, 3 do
			local d = h * (0.54 - i * 0.12)
			disc(m, "Branch", d, h * 0.17, V(x, h * (0.3 + i * 0.19) - 1, z), i % 2 == 0 and rgb(24, 66, 84) or rgb(34, 86, 98), nil, decor)
			disc(m, "TreeSnow", d * 0.8, h * 0.05, V(x, h * (0.4 + i * 0.19) - 1, z), rgb(206, 226, 246), nil, decor)
		end
	end
	for i = 1, 64 do
		local a = i / 64 * 2 * math.pi
		local r = 205 + R() * 34
		pine(math.cos(a) * r, math.sin(a) * r, 26 + R() * 26)
	end
	for i = 1, 30 do
		local a = i / 30 * 2 * math.pi
		ball(m, "Bank", 0, V(math.cos(a) * 200, -3, math.sin(a) * 200), rgb(196, 218, 242), nil, V(60 + R() * 20, 18 + R() * 12, 40 + R() * 20)).CastShadow = false
	end
	for i = 1, 16 do -- dark mountains
		local a = i / 16 * 2 * math.pi
		local s = 150 + R() * 90
		part(m, "Mountain", V(s, s, s), C(math.cos(a) * 400, -s * 0.3, math.sin(a) * 400) * CFrame.Angles(0, R() * 6, 0) * k.PEAK, rgb(58, 78, 128), nil, decor)
		part(m, "Peak", V(s * 0.4, s * 0.4, s * 0.4), C(math.cos(a) * 400, -s * 0.3 + s * 0.866 - s * 0.346 + 1, math.sin(a) * 400) * CFrame.Angles(0, R() * 6, 0) * k.PEAK, rgb(190, 212, 244), nil, decor)
	end
	ball(m, "Moon", 44, V(330, 190, -150), rgb(255, 250, 226), M.Neon).CastShadow = false
	for _ = 1, 90 do
		local a, h = R() * 2 * math.pi, 0.25 + R() * 1.1
		ball(m, "Star", 1.6 + R() * 2, V(math.cos(a) * math.cos(h) * 480, math.sin(h) * 480, math.sin(a) * math.cos(h) * 480), rgb(236, 244, 255), M.Neon).CastShadow = false
	end
	for b, color in { rgb(70, 255, 170), rgb(90, 220, 255), rgb(190, 110, 255) } do -- northern lights
		for side = -1, 1, 2 do
			local last = nil
			for i = 0, 15 do
				local z = -260 + i * 34
				local p = V(side * (300 + b * 22 + math.sin(i * 0.7 + b) * 34), 76 + b * 24 + math.sin(i * 0.5 + b * 2) * 12, z)
				if last then
					part(m, "Aurora", V(0.5, 46 - b * 6, (p - last).Magnitude + 1), CFrame.lookAt((p + last) / 2, p), color, M.Neon, { CanCollide = false, CastShadow = false, Transparency = 0.62 + b * 0.05 })
				end
				last = p
			end
		end
	end
	for s = -1, 1, 2 do
		for t = -1, 1, 2 do -- poles with lamps around the ice
			for i = 0, 2 do
				local x, z = s * (14 + i * 27), t * 79
				disc(m, "Pole", 1, 27, V(x, 12, z), DARKWOOD, M.Wood, decor)
				bulb(m, V(x, 26.5, z), BULB, 2.4)
			end
			lights(m, V(s * 14, 25, t * 79), V(s * 68, 25, t * 79), 14, { BULB, RED, rgb(90, 180, 255) })
			-- igloo with a warm door
			local x, z = s * 150, t * 70
			ball(m, "Igloo", 0, V(x, 0, z), rgb(226, 240, 252), nil, V(34, 28, 34)).CastShadow = false
			for ring = 1, 3 do disc(m, "IglooLine", math.sqrt(1 - (ring * 3.4 / 14) ^ 2) * 34.3, 0.3, V(x, ring * 3.4, z), rgb(160, 196, 226), nil, decor) end
			local door = CFrame.lookAt(V(x, 0, z), V(0, 0, 0))
			part(m, "IglooDoor", V(11, 9, 8), door * C(0, 3.4, -15.5), rgb(210, 230, 246), nil, decor)
			part(m, "IglooGlow", V(7, 6.4, 0.4), door * C(0, 2.6, -19.7), rgb(255, 190, 90), M.Neon, decor)
			-- camp fire
			local fx, fz = s * 142, t * 30
			for i = 0, 4 do part(m, "Log", V(0.9, 0.9, 6), C(fx, 0.2, fz) * CFrame.Angles(0.35, i * 1.26, 0) * C(0, 0, 2), DARKWOOD, M.Wood, decor) end
			for i = 0, 2 do part(m, "Flame", V(2.6 - i * 0.7, 3, 2.6 - i * 0.7), C(fx, 1.6 + i * 1.7, fz) * CFrame.Angles(0, i * 0.8, 0), ({ rgb(255, 90, 30), rgb(255, 160, 40), rgb(255, 226, 120) })[i + 1], M.Neon, decor) end
		end
	end

	-- ------------------------------------------------ CITY ROOFTOP
	math.randomseed(44)
	m = new("Model", parent, { Name = "RinkRooftop" })
	part(m, "Roof", V(300, 120, 196), C(0, -61.7, 0), rgb(66, 70, 92), M.Concrete)
	for _, t in { -1, 1 } do
		part(m, "Parapet", V(300, 5, 3), C(0, 0.6, t * 97), rgb(92, 96, 122), nil, decor)
		part(m, "ParapetGlow", V(300, 0.6, 3.3), C(0, 3.2, t * 97), t < 0 and rgb(70, 220, 255) or rgb(255, 72, 170), M.Neon, decor)
		part(m, "Parapet", V(3, 5, 196), C(t * 149, 0.6, 0), rgb(92, 96, 122), nil, decor)
		part(m, "ParapetGlow", V(3.3, 0.6, 196), C(t * 149, 3.2, 0), t < 0 and RED or BLUE, M.Neon, decor)
	end
	local lit = { rgb(255, 214, 130), rgb(255, 190, 110), rgb(150, 210, 255), rgb(255, 236, 190) }
	local function tower(x, z, w, d, top, color)
		part(m, "Tower", V(w, top + 160, d), C(x, top / 2 - 80, z), color, nil, decor)
		part(m, "TowerTop", V(w + 2, 2, d + 2), C(x, top, z), color:Lerp(INK, 0.4), nil, decor)
		local face = math.abs(x) / 210 > math.abs(z) / 150 -- which side looks at the rink
		local wide = face and d or w
		local cols = math.floor(wide / 9)
		for y = top - 7, math.max(top - 78, -34), -9 do
			for c = 1, cols do
				if R() < 0.62 then
					local o = (c - (cols + 1) / 2) * 9
					local size = face and V(0.5, 4.6, 5.4) or V(5.4, 4.6, 0.5)
					local at = face and V(x - math.sign(x) * (w / 2 + 0.1), y, z + o) or V(x + o, y, z - math.sign(z) * (d / 2 + 0.1))
					part(m, "TowerWindow", size, C(at), lit[R(#lit)], M.Neon, decor)
				end
			end
		end
	end
	local walls = { rgb(70, 62, 110), rgb(54, 66, 116), rgb(92, 62, 112), rgb(46, 52, 92) }
	for i = -3, 3 do
		for _, t in { -1, 1 } do
			tower(i * 52 + R(-6, 6), t * (150 + R(0, 30)), 36 + R(0, 10), 34, 24 + R(0, 74), walls[R(#walls)])
			tower(i * 64 + 20, t * 250, 50, 40, 70 + R(0, 90), walls[R(#walls)])
		end
	end
	for i = -2, 2 do
		for _, s in { -1, 1 } do
			tower(s * (204 + R(0, 26)), i * 46, 36, 36 + R(0, 6), 30 + R(0, 52), walls[R(#walls)])
			tower(s * 300, i * 70, 52, 54, 80 + R(0, 90), walls[R(#walls)])
		end
	end
	for s = -1, 1, 2 do
		-- big neon signs over the two ends
		local x = s * 168
		local face = s > 0 and F.Left or F.Right
		for i, a in { { "PUCK'S PIZZA", rgb(255, 84, 84), -66 }, { "POLAR POP", rgb(80, 220, 255), 66 } } do
			local sign = part(m, "NeonSign", V(1, 13, 52), C(x, 40 + i * 3, a[3]), rgb(22, 20, 40), nil, decor)
			words(sign, face, a[1], a[2])
			for _, y in { -7, 7 } do part(m, "NeonEdge", V(1.3, 0.7, 53), C(x, 40 + i * 3 + y, a[3]), a[2], M.Neon, decor) end
			for _, z in { -18, 18 } do part(m, "SignLeg", V(1, 40, 1), C(x + s, 14 + i * 3, a[3] + z), rgb(60, 60, 84), nil, decor) end
		end
		for t = -1, 1, 2 do
			local wx, wz = s * 118, t * 82 -- water tower
			for _, q in { { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } } do part(m, "TankLeg", V(1, 18, 1), C(wx + q[1], 7, wz + q[2]), rgb(70, 60, 70), nil, decor) end
			disc(m, "Tank", 17, 13, V(wx, 21, wz), rgb(150, 96, 74), M.Wood, decor)
			for i = 0, 3 do disc(m, "TankHat", 18 - i * 4.6, 1.8, V(wx, 28.4 + i * 1.7, wz), rgb(96, 62, 60), nil, decor) end
			for i = 0, 1 do -- air machines
				part(m, "AirBox", V(12, 7, 9), C(s * (70 - i * 18), 2, t * 89.5), rgb(150, 156, 176), nil, decor)
				disc(m, "AirFan", 6, 0.5, V(s * (70 - i * 18), 5.7, t * 89.5), rgb(60, 64, 84), nil, decor)
			end
			for i = 0, 2 do
				disc(m, "Pole", 1, 26, V(s * (14 + i * 27), 12, t * 84), rgb(60, 64, 90), nil, decor)
				bulb(m, V(s * (14 + i * 27), 25.5, t * 84), t < 0 and rgb(70, 220, 255) or rgb(255, 92, 180), 2.2)
			end
			lights(m, V(s * 14, 25, t * 84), V(s * 68, 25, t * 84), 14, { rgb(255, 92, 180), rgb(70, 220, 255), BULB })
		end
	end

	-- ------------------------------------------------ PIRATE SHIP, frozen in the ice
	math.randomseed(58)
	m = new("Model", parent, { Name = "RinkPirate" })
	local plank = { rgb(150, 98, 58), rgb(164, 108, 64), rgb(138, 90, 54) }
	for i = -10, 10 do part(m, "Deck", V(2 * (116 + 74 * math.sqrt(math.max(1 - (i * 9.2 / 97) ^ 2, 0))), 1, 9.2), C(0, -1.05 - (i % 2) * 0.03, i * 9.2), plank[i % 3 + 1], M.WoodPlanks, decor) end
	for _, t in { -1, 1 } do -- the sides of the ship
		part(m, "Hull", V(232, 16, 3), C(0, 1, t * 97), DARKWOOD, M.WoodPlanks, decor)
		part(m, "HullRail", V(232, 2, 5), C(0, 10, t * 97), GOLD, nil, decor)
		for i = -5, 5 do part(m, "HullPost", V(3, 20, 4.4), C(i * 22, 2, t * 97), WOOD, M.Wood, decor) end
		for _, s in { -1, 1 } do -- the ends bend together
			for i = 0, 3 do
				local a0, a1 = i / 4 * math.pi / 2, (i + 1) / 4 * math.pi / 2
				local p0, p1 = V(s * (116 + math.sin(a0) * 74), 1 + i * 1.5, t * math.cos(a0) * 97), V(s * (116 + math.sin(a1) * 74), 1 + i * 1.5, t * math.cos(a1) * 97)
				part(m, "Hull", V(3, 16 + i * 3, (p1 - p0).Magnitude + 2), CFrame.lookAt((p0 + p1) / 2, p1), DARKWOOD, M.WoodPlanks, decor)
				part(m, "HullRail", V(5, 2, (p1 - p0).Magnitude + 2), CFrame.lookAt((p0 + p1) / 2, p1) * C(0, 9 + i * 1.5, 0), GOLD, nil, decor)
			end
		end
	end
	local function skull(cf, k_)
		local function b(n, w, h, d, x, y, z, c) part(m, n, V(w, h, d) * k_, cf * C(x * k_, y * k_, z * k_), c, nil, decor) end
		b("Skull", 5, 4, 0.5, 0, 1, 0, CREAM); b("Skull", 3, 1.6, 0.5, 0, -1.6, 0, CREAM)
		b("Eye", 1.3, 1.4, 0.7, -1.2, 1, 0, INK); b("Eye", 1.3, 1.4, 0.7, 1.2, 1, 0, INK); b("Nose", 0.5, 0.7, 0.7, 0, -0.5, 0, INK)
		for i = -1, 1 do b("Tooth", 0.15, 1, 0.7, i * 0.7, -1.9, 0, INK) end
		for _, q in { -1, 1 } do part(m, "Bone", V(9, 1, 0.4) * k_, cf * C(0, -3.6 * k_, 0.1) * CFrame.Angles(0, 0, q * 0.45), CREAM, nil, decor) end
	end
	for _, s in { -1, 1 } do
		for i, t in { -1, 1 } do -- four masts with sails
			local x, z = s * 46, t * 88
			disc(m, "Mast", 4, 96, V(x, 44, z), DARKWOOD, M.Wood, decor)
			for j, w in { { 34, 52 }, { 62, 40 } } do
				part(m, "Yard", V(w[2] + 6, 1.6, 1.6), C(x, w[1] + 12, z), WOOD, M.Wood, decor)
				for c = 0, 5 do -- striped, puffed out
					part(m, "Sail", V(w[2] / 6 + 0.1, 22, 0.6), C(x + (c - 2.5) * w[2] / 6, w[1], z - t * (2 + 2.4 * math.sin((c + 0.5) / 6 * math.pi))), c % 2 == 0 and (s < 0 and RED or BLUE) or CREAM, M.Fabric, decor)
				end
			end
			part(m, "Nest", V(8, 4, 8), C(x, 82, z), WOOD, M.WoodPlanks, decor)
			local flag = C(x + 7, 93, z)
			part(m, "Flag", V(13, 8, 0.3), flag, INK, M.Fabric, decor)
			skull(flag * C(0, 0.6, -t * 0.3), 0.75)
			for q = -2, 2, 4 do rope(m, V(x + q * 12, 10, t * 97), V(x, 76, z), rgb(90, 66, 44), 0.5) end
			lights(m, V(s * 6, 25, t * 79), V(s * 68, 25, t * 79), 14, { BULB, GOLD })
			for j = 0, 2 do disc(m, "Pole", 1.2, 27, V(s * (8 + j * 30), 12, t * 79), DARKWOOD, M.Wood, decor) end
		end
		-- the captain's house with a giant skull
		local x = s * 158
		part(m, "House", V(24, 30, 74), C(x + s * 4, 12, 0), rgb(128, 82, 50), M.WoodPlanks, decor)
		part(m, "HouseRoof", V(30, 3, 82), C(x + s * 4, 28, 0), s < 0 and RED or BLUE, nil, decor)
		for i = -3, 3 do if math.abs(i) > 1 then
			part(m, "HouseWindow", V(0.5, 8, 6), C(x - s * 8.2, 14, i * 10), rgb(255, 206, 110), M.Neon, decor)
			part(m, "HouseBar", V(0.8, 8, 0.6), C(x - s * 8.3, 14, i * 10), DARKWOOD, nil, decor)
		end end
		skull(CFrame.lookAt(V(x - s * 2, 46, 0), V(0, 46, 0)) * C(0, 0, 0), 4)
		for _, t in { -1, 1 } do
			-- treasure and barrels on the deck
			local cx, cz = s * 128, t * 58
			for i = 0, 2 do
				disc(m, "Barrel", 6, 8, V(cx - s * i * 7, 2.6, cz + t * (14 + i * 2)), WOOD, M.Wood, decor)
				for _, y in { 0.4, 4.8 } do disc(m, "BarrelRing", 6.3, 0.7, V(cx - s * i * 7, y, cz + t * (14 + i * 2)), INK, nil, decor) end
			end
			local chest = CFrame.lookAt(V(cx, 0, cz - t * 14), V(0, 0, 0))
			part(m, "Chest", V(12, 6, 8), chest * C(0, 1.6, 0), rgb(140, 66, 44), M.WoodPlanks, decor)
			part(m, "ChestLid", V(12, 3, 8), chest * C(0, 8, 5) * CFrame.Angles(-1, 0, 0), rgb(140, 66, 44), M.WoodPlanks, decor)
			part(m, "ChestBand", V(1.4, 6.2, 8.2), chest * C(0, 1.6, 0), GOLD, nil, decor)
			for i = 1, 9 do ball(m, "Coin", 2.6, (chest * C((R() - 0.5) * 9, 5 + R() * 2, (R() - 0.5) * 5)).Position, GOLD, M.Metal).CastShadow = false end
			-- cannons
			for i = 0, 1 do
				local cf = C(s * (84 + i * 18), 3, t * 90) * CFrame.Angles(0, t * math.pi / 2, 0.1)
				part(m, "Cannon", V(12, 4, 4), cf, INK, nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, CastShadow = false })
				part(m, "CannonBand", V(1, 4.6, 4.6), cf * C(4, 0, 0), GOLD, nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, CastShadow = false })
			end
			-- a frozen sea monster
			local a = V(s * 176, -6, t * 84)
			for i = 0, 13 do
				local u = i / 13
				local p = a + V(-s * math.sin(u * 2.6) * 26, u * 74, -t * math.sin(u * 4.4) * 16)
				ball(m, "Tentacle", 15 - u * 11, p, i % 2 == 0 and rgb(134, 74, 176) or rgb(156, 92, 196)).CastShadow = false
				if i > 1 and i < 12 then ball(m, "Sucker", 5 - u * 2.6, p + V(-s * (7 - u * 5), 1, 0), rgb(240, 176, 214)).CastShadow = false end
			end
		end
	end
	for i = 1, 26 do -- icebergs
		local a = i / 26 * 2 * math.pi
		local r, h = 240 + R() * 130, 40 + R() * 60
		part(m, "Iceberg", V(h, h, h), C(math.cos(a) * r, -h * 0.25, math.sin(a) * r) * CFrame.Angles(0, R() * 6, 0) * k.PEAK, ({ rgb(206, 240, 246), rgb(176, 224, 238), rgb(228, 248, 250) })[i % 3 + 1], nil, decor)
	end
	for i = 1, 12 do
		local a = i / 12 * 2 * math.pi
		for c = 0, 2 do ball(m, "Cloud", 0, V(math.cos(a) * 430 + c * 26, 150 + i % 4 * 16, math.sin(a) * 430 + c * 14), rgb(250, 253, 255), nil, V(60 - c * 8, 24 - c * 3, 34)).CastShadow = false end
	end
end
