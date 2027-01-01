-- The hockey players: which blocks they are made of, and how they move.
-- Elbows and knees are worked out from where the hands and feet should be, so skates stay on the ice
-- and both hands stay on the stick.
local Rig = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, abs, clamp, exp, max, min = math.sin, math.cos, math.abs, math.clamp, math.exp, math.max, math.min

local INK, CREAM, SKIN = rgb(22, 32, 44), rgb(255, 246, 227), rgb(255, 214, 180)
local TEAMS = { rgb(216, 38, 47), rgb(31, 95, 191) }
local DARK = { rgb(158, 22, 34), rgb(20, 66, 142) }
local STEEL, WOOD, LEATHER = rgb(190, 200, 210), rgb(176, 120, 72), rgb(150, 92, 52)

Rig.LIMBS = { "Hips", "Chest", "Head", "ArmR", "ForeR", "ArmL", "ForeL", "ThighR", "ShinR", "FootR", "ThighL", "ShinL", "FootL", "Stick", "Blade" }
local THIGH, SHIN, ARM, FORE, ANKLE = 1.2, 1.2, 1.1, 1.15, 0.62

local GOLD = rgb(246, 184, 28)
-- ---------------------------------------------------------------- gear from the shop
local STICKS = {
	Wood = { shaft = WOOD, grip = CREAM, blade = INK, tape = CREAM, material = "Wood" },
	Candy = { shaft = CREAM, grip = TEAMS[1], blade = CREAM, tape = TEAMS[1], rings = TEAMS[1] },
	Ice = { shaft = rgb(150, 222, 255), grip = rgb(226, 248, 255), blade = rgb(110, 200, 250), tape = rgb(226, 248, 255), rings = rgb(226, 248, 255) },
	Toxic = { shaft = rgb(120, 255, 90), grip = INK, blade = rgb(120, 255, 90), tape = INK, material = "Neon" },
	Lava = { shaft = rgb(44, 30, 34), grip = rgb(255, 110, 30), blade = rgb(255, 110, 30), tape = rgb(44, 30, 34), rings = rgb(255, 120, 30), glow = true },
	Gold = { shaft = GOLD, grip = CREAM, blade = rgb(255, 205, 70), tape = CREAM, rings = rgb(190, 130, 14), material = "Metal" },
}
local function hat(add, name, color)
	if name == "Mohawk" then
		for i = 0, 5 do
			add("Head", "Hair", 0.3, 0.75 - abs(i - 2) * 0.1, 0.34, 0, 1.72 - (i - 2) ^ 2 * 0.05, -0.55 + i * 0.27, if i % 2 == 0 then GOLD else CREAM).cf *= A(-0.5 + i * 0.25, 0, 0)
		end
	elseif name == "TopHat" then
		add("Head", "Brim", 2.1, 0.16, 2.1, 0, 1.5, 0.08, INK)
		add("Head", "HatTop", 1.3, 1.25, 1.3, 0, 2.15, 0.08, INK)
		add("Head", "HatBand", 1.36, 0.3, 1.36, 0, 1.72, 0.08, color)
	elseif name == "Viking" then
		add("Head", "HornBand", 1.5, 0.24, 1.5, 0, 1.1, 0.08, GOLD, nil, { material = "Metal" })
		for _, s in { -1, 1 } do
			add("Head", "Horn", 0.7, 0.42, 0.42, s * 1, 1.15, 0.08, CREAM).cf *= A(0, 0, s * 0.25)
			add("Head", "Horn", 0.34, 0.75, 0.34, s * 1.38, 1.55, 0.08, CREAM).cf *= A(0, 0, s * -0.2)
			add("Head", "HornTip", 0.2, 0.5, 0.2, s * 1.4, 2.05, 0.08, rgb(214, 190, 150)).cf *= A(0, 0, s * 0.25)
		end
	elseif name == "Halo" then
		for i = 0, 9 do
			local a = i / 10 * 2 * math.pi
			add("Head", "Halo", 0.16, 0.16, 0.58, cos(a) * 0.85, 2.25, 0.08 + sin(a) * 0.85, rgb(255, 232, 130), nil, { material = "Neon" }).cf *= A(0, -a, 0)
		end
	elseif name == "Crown" then
		add("Head", "CrownBand", 1.5, 0.36, 1.5, 0, 1.5, 0.08, GOLD, nil, { material = "Metal" })
		for i = 0, 7 do
			local a = i / 8 * 2 * math.pi + math.pi / 8
			add("Head", "CrownTip", 0.3, 0.6, 0.3, cos(a) * 0.72, 1.9, 0.08 + sin(a) * 0.72, GOLD, nil, { material = "Metal" }).cf *= A(0, -a, 0)
		end
		for i, c in { TEAMS[1], TEAMS[2], rgb(60, 190, 110) } do
			add("Head", "Jewel", 0.26, 0.26, 0.1, (i - 2) * 0.48, 1.5, -0.7, c, nil, { material = "Neon" })
		end
	end
end
local function shirt(add, tube, name, color, dark)
	local neon, metal = { material = "Neon" }, { material = "Metal" }
	if name == "Stripes" then
		for i = 0, 2 do
			tube("Chest", "Stripe", 2.03 + i * 0.05, 0.13, 1.39 + i * 0.03, 0, 0.56 + i * 0.27, 0, CREAM)
		end
	elseif name == "Checker" then
		for _, s in { -1, 1 } do -- small plates around both sides
			for i = 0, 4 do
				for k = 0, 2 do
					if (i + k) % 2 == 0 then
						local a = (i - 2.5) * 0.52
						local r, mid = if k == 2 then 0.7 else 0.66, if k == 2 then 0.37 else 0.32
						add("Chest", "Check", 0.37, 0.25, 0.14, s * (mid + r * cos(a)), 0.56 + k * 0.25, r * sin(a), CREAM).cf *= A(0, math.pi / 2 - s * a, 0)
					end
				end
			end
		end
	elseif name == "Midnight" then
		tube("Chest", "Night", 2.03, 0.6, 1.39, 0, 0.72, 0, INK)
		for _, n in { "ForeR", "ForeL" } do
			tube(n, "NightSleeve", 0.8, 0.36, 0.82, 0, -0.26, 0, INK)
		end
	elseif name == "Bolt" then
		for _, s in { -1, 1 } do
			add("Chest", "Bolt", 0.2, 0.52, 0.16, s * 0.86, 1.2, -0.57, GOLD, nil, neon).cf *= A(0, s * -0.7, s * -0.45)
			add("Chest", "Bolt", 0.42, 0.16, 0.16, s * 0.84, 0.97, -0.57, GOLD, nil, neon).cf *= A(0, s * -0.7, 0)
			add("Chest", "Bolt", 0.2, 0.52, 0.16, s * 0.78, 0.72, -0.54, GOLD, nil, neon).cf *= A(0, s * -0.7, s * -0.45)
		end
		for _, n in { "ArmR", "ArmL" } do
			tube(n, "BoltSleeve", 0.91, 0.12, 0.93, 0, -0.62, 0, GOLD, neon)
		end
	elseif name == "Royal" then
		tube("Chest", "RoyalHem", 2.08, 0.24, 1.44, 0, 0.22, 0, GOLD, metal)
		tube("Chest", "RoyalCollar", 1.02, 0.17, 0.96, 0, 1.9, 0, GOLD, metal)
		for _, n in { "ArmR", "ArmL" } do
			tube(n, "RoyalSleeve", 0.91, 0.24, 0.93, 0, -0.62, 0, GOLD, metal)
			add(n, "RoyalPad", 1.13, 0.5, 1.17, 0, 0.16, 0, GOLD, "Sphere", metal)
		end
	end
end

-- ---------------------------------------------------------------- the blocks
-- Every block belongs to a limb. cf is measured from the joint; limbs hang down from their joint.
-- crew = { logo, a, b } or nil; paint = the color of the team logo
function Rig.parts(team, number, goalie, skin, gear, crew, paint)
	local list = {}
	local color, dark = TEAMS[team], DARK[team]
	skin = skin or SKIN
	gear = if goalie then {} else gear or {}
	local wood = STICKS[gear.Stick] or STICKS.Wood
	local trim = paint or CREAM -- the shirt stays red or blue, so you always know who to pass to
	local function add(limb, name, x, y, z, px, py, pz, c, shape, extra)
		local p = { limb = limb, name = name, size = V(x, y, z), cf = C(px, py, pz), color = c, shape = shape or "Block", material = "SmoothPlastic" }
		for k, v in extra or {} do
			p[k] = v
		end
		table.insert(list, p)
		return p
	end
	-- A standing pipe. Roblox pipes are always round, so a wide one is two round sides with a flat middle.
	local function tube(limb, name, wide, tall, deep, px, py, pz, c, extra)
		local flat = if wide - deep > 0.3 then (wide - deep) / 2 else 0
		local d = if flat > 0 then deep else (wide + deep) / 2
		for _, x in if flat > 0 then { -flat, flat } else { 0 } do
			add(limb, name, tall, d, d, px + x, py, pz, c, "Cylinder", extra).cf *= A(0, 0, math.pi / 2)
		end
		if flat > 0 then
			add(limb, name, flat * 2, tall, d, px, py, pz, c, nil, extra)
		end
	end
	local function egg(limb, name, x, y, z, px, py, pz, c, extra)
		return add(limb, name, x, y, z, px, py, pz, c, "Sphere", extra)
	end
	local NIGHT = rgb(38, 50, 66) -- a little lighter than INK, so black things get some shape

	-- ---- hips and chest
	tube("Hips", "Pants", 1.86, 0.95, 1.3, 0, 0.02, 0, INK)
	tube("Hips", "Belt", 1.92, 0.14, 1.36, 0, 0.4, 0, NIGHT)
	tube("Chest", "Jersey", 1.98, 1, 1.34, 0, 0.56, 0, color)
	tube("Chest", "JerseyTop", 2.16, 0.62, 1.42, 0, 1.2, 0, color)
	egg("Chest", "Shoulders", 2.5, 1, 1.5, 0, 1.46, 0, color)
	tube("Chest", "Hem", 2.06, 0.2, 1.42, 0, 0.22, 0, trim)
	tube("Chest", "HemTrim", 2.05, 0.09, 1.41, 0, 0.04, 0, INK)
	tube("Chest", "HemLine", 2.05, 0.07, 1.41, 0, 0.4, 0, INK)
	tube("Chest", "Collar", 0.98, 0.16, 0.92, 0, 1.9, 0, trim)
	tube("Chest", "Neck", 0.64, 0.4, 0.64, 0, 2, 0, skin)
	add("Chest", "BackNumber", 1.16, 0.98, 0.2, 0, 1.02, 0.67, color, nil, { text = tostring(number), face = "Back", ink = CREAM })
	if crew then
		add("Chest", "CrewLogo", 0.94, 0.94, 0.16, 0, 1, -0.71, INK, nil, { crew = crew })
	else
		egg("Chest", "Crest", 1, 0.82, 0.3, 0, 1, -0.69, CREAM)
		egg("Chest", "CrestRing", 0.82, 0.64, 0.3, 0, 1, -0.705, dark)
		add("Chest", "CrestPuck", 0.48, 0.2, 0.14, 0, 1, -0.81, CREAM).cf *= A(0, 0, -0.35)
	end

	-- ---- head and helmet
	add("Head", "Head", 1.84, 0.92, 0.92, 0, 0.55, 0, skin, "Head") -- the same shape as a classic Roblox head
	local shell = if goalie then CREAM else color
	local hair = rgb(74, 46, 30)
	egg("Head", "Helmet", 1.5, 1.12, 1.68, 0, 1.06, 0.1, shell)
	egg("Head", "HelmetBack", 1.42, 1.1, 1.1, 0, 0.78, 0.36, shell)
	tube("Head", "Brim", 1.42, 0.09, 1.56, 0, 1, 0.04, if goalie then color else dark)
	egg("Head", "Hair", 1.02, 0.5, 0.5, 0, 0.24, 0.36, hair)
	for _, s in { -1, 1 } do
		egg("Head", "Ear", 0.24, 0.72, 0.66, s * 0.62, 0.68, 0.12, shell)
		egg("Head", "EarHole", 0.1, 0.3, 0.28, s * 0.72, 0.62, 0.1, INK)
		add("Head", "Strap", 0.05, 0.42, 0.09, s * 0.57, 0.2, -0.08, INK).cf *= A(-0.25, 0, s * -0.12)
		add("Head", "Ridge", 0.13, 0.1, 0.8, s * 0.24, 1.55, 0.12, if goalie then color else CREAM)
		if not goalie then
			for i = 0, 1 do
				egg("Head", "Vent", 0.2, 0.2, 0.36, s * 0.5, 1.4, -0.1 + i * 0.42, INK).cf *= A(0, 0, s * -0.6)
			end
		end
	end
	if goalie then
		for i = -2, 2 do
			add("Head", "Cage", 0.055, 0.78, 0.055, i * 0.23, 0.5, -0.78 + 0.05 * i * i, STEEL)
		end
		for i = 0, 2 do
			for _, s in { -1, 1 } do
				add("Head", "Cage", 0.56, 0.055, 0.055, s * 0.25, 0.22 + i * 0.28, -0.72, STEEL).cf *= A(0, s * -0.42, 0)
			end
		end
		egg("Head", "Chin", 1.06, 0.42, 0.7, 0, 0.02, -0.34, CREAM)
	else
		local glass = { transparency = 0.5, material = "Glass" }
		add("Head", "Visor", 0.72, 0.36, 0.05, 0, 0.8, -0.79, rgb(176, 222, 242), nil, glass)
		for _, s in { -1, 1 } do
			add("Head", "Visor", 0.36, 0.36, 0.05, s * 0.49, 0.8, -0.68, rgb(176, 222, 242), nil, glass).cf *= A(0, s * -0.65, 0)
		end
	end

	-- ---- arms with gloves, legs with socks and skates
	for _, n in { "R", "L" } do
		local s = if n == "R" then 1 else -1
		local arm, fore, thigh, shin, foot = "Arm" .. n, "Fore" .. n, "Thigh" .. n, "Shin" .. n, "Foot" .. n
		egg(arm, "Shoulder", 1.08, 1.06, 1.12, s * 0.02, -0.06, 0, color)
		tube(arm, "Sleeve", 0.84, 0.9, 0.86, 0, -0.56, 0, color)
		tube(arm, "SleeveStripe", 0.89, 0.2, 0.91, 0, -0.62, 0, trim)
		tube(arm, "SleeveTrim", 0.88, 0.07, 0.9, 0, -0.78, 0, INK)
		tube(arm, "SleeveLine", 0.88, 0.07, 0.9, 0, -0.46, 0, INK)
		egg(fore, "Elbow", 0.85, 0.85, 0.87, 0, 0, 0, color)
		tube(fore, "Cuff", 0.76, 0.56, 0.78, 0, -0.28, 0, color)
		tube(fore, "GloveCuff", 0.94, 0.3, 0.98, 0, -0.62, 0, if goalie then CREAM else dark)
		tube(fore, "GloveCuffTrim", 0.97, 0.07, 1.01, 0, -0.5, 0, trim)
		egg(fore, "Glove", 0.84, 0.86, 0.88, 0, -1.08, 0, INK)
		if not goalie then
			for i = 0, 2 do -- the padded rolls on the back of a hockey glove
				egg(fore, "GloveRoll", 0.78 - i * 0.05, 0.26, 0.34, 0, -0.86 - i * 0.22, -0.32 + i * 0.03, if i == 1 then color else NIGHT)
			end
			egg(fore, "Thumb", 0.3, 0.52, 0.34, s * -0.38, -1.06, -0.12, NIGHT)
		end
		tube(thigh, "Short", 1.02, 1.05, 1.14, 0, -0.46, 0, INK)
		tube(thigh, "ShortEnd", 1.08, 0.2, 1.2, 0, -0.96, 0, NIGHT)
		egg(thigh, "HipPad", 1.04, 0.8, 1.16, 0, -0.04, 0, INK)
		add(thigh, "SideStripe", 0.1, 0.82, 0.24, s * 0.49, -0.46, 0, color)
		egg(shin, "Knee", 0.92, 0.9, 1, 0, -0.04, -0.03, color)
		tube(shin, "Sock", 0.84, 0.66, 0.92, 0, -0.38, 0, color)
		tube(shin, "SockLow", 0.76, 0.5, 0.82, 0, -0.86, 0, color)
		tube(shin, "SockStripe", 0.88, 0.2, 0.96, 0, -0.5, 0, trim)
		tube(shin, "SockTrim", 0.87, 0.07, 0.95, 0, -0.66, 0, INK)
		tube(shin, "SockLine", 0.87, 0.07, 0.95, 0, -0.34, 0, INK)
		tube(foot, "Ankle", 0.76, 0.52, 0.84, 0, 0.16, 0.08, INK)
		tube(foot, "AnkleTrim", 0.79, 0.08, 0.87, 0, 0.4, 0.08, NIGHT)
		egg(foot, "Heel", 0.74, 0.66, 0.76, 0, -0.06, 0.2, INK)
		add(foot, "Boot", 0.66, 0.4, 0.86, 0, -0.14, -0.26, INK)
		egg(foot, "Instep", 0.68, 0.54, 1.16, 0, 0, -0.26, INK)
		egg(foot, "Toe", 0.76, 0.5, 0.72, 0, -0.12, -0.74, NIGHT)
		add(foot, "Tongue", 0.42, 0.5, 0.1, 0, 0.36, -0.34, trim).cf *= A(-0.3, 0, 0)
		for i = 0, 2 do
			add(foot, "Lace", 0.44, 0.05, 0.08, 0, 0.25 - i * 0.06, -0.38 - i * 0.15, CREAM).cf *= A(-0.5, 0, 0)
		end
		add(foot, "Holder", 0.17, 0.2, 0.34, 0, -0.4, -0.62, CREAM)
		add(foot, "Holder", 0.17, 0.2, 0.34, 0, -0.4, 0.2, CREAM)
		add(foot, "HolderBar", 0.15, 0.08, 1.34, 0, -0.48, -0.2, CREAM)
		add(foot, "Steel", 0.07, 0.13, 1.5, 0, -0.56, -0.22, STEEL, nil, { material = "Metal" })
		add(foot, "SteelTip", 0.07, 0.11, 0.22, 0, -0.52, -1.02, STEEL, nil, { material = "Metal" }).cf *= A(0.5, 0, 0)
		if goalie then
			add(shin, "Pad", 0.96, 1.85, 0.46, 0, -0.45, -0.66, CREAM)
			for _, q in { -1, 1 } do
				tube(shin, "PadRoll", 0.46, 1.85, 0.5, q * 0.5, -0.45, -0.64, CREAM)
			end
			for _, y in { -0.95, -0.12 } do
				add(shin, "PadStripe", 1.1, 0.24, 0.5, 0, y, -0.67, color)
			end
			for i = 0, 1 do
				add(shin, "PadLine", 1, 0.06, 0.48, 0, -0.42 - i * 0.2, -0.665, NIGHT)
			end
			egg(shin, "PadTop", 1.34, 0.7, 0.56, 0, 0.46, -0.64, CREAM)
			egg(thigh, "PadKnee", 1.1, 0.8, 0.5, 0, -0.62, -0.42, NIGHT)
		end
	end
	if goalie then
		add("ForeR", "Blocker", 1.1, 1.5, 0.24, 0, -0.85, -0.62, CREAM)
		for _, q in { -1, 1 } do
			tube("ForeR", "BlockerRoll", 0.3, 1.5, 0.3, q * 0.56, -0.85, -0.62, CREAM)
		end
		add("ForeR", "BlockerStripe", 1.12, 0.3, 0.28, 0, -0.6, -0.62, color)
		add("ForeR", "BlockerStripe", 1.12, 0.1, 0.28, 0, -0.98, -0.62, NIGHT)
		egg("ForeL", "Catcher", 1.75, 1.8, 0.62, 0, -1.35, -0.3, CREAM) -- a real catching glove: rim, pocket, cuff
		egg("ForeL", "CatcherRim", 1.5, 1.55, 0.62, 0, -1.36, -0.35, color)
		egg("ForeL", "CatcherPocket", 1.18, 1.22, 0.62, 0, -1.38, -0.4, LEATHER)
		tube("ForeL", "CatcherCuff", 1.16, 0.5, 1.1, 0, -0.5, -0.04, CREAM)
		tube("ForeL", "CatcherTrim", 1.19, 0.12, 1.13, 0, -0.5, -0.04, color)
	end

	-- ---- the stick: the joint is the heel of the blade, the shaft goes up
	local glow = if wood.glow or wood.material == "Neon" then "Neon" else nil
	local stuff = { material = wood.material or "SmoothPlastic" }
	local shaft = if goalie then CREAM else wood.shaft
	add("Stick", "Shaft", 0.15, 3.3, 0.23, 0, 1.95, 0, shaft, nil, stuff)
	add("Stick", "Hosel", 0.13, 0.5, 0.3, 0, 0.42, -0.03, shaft, nil, stuff).cf *= A(0.12, 0, 0)
	for _, b in { { 0.95, 0.34, wood.rings or INK }, { 1.24, 0.1, CREAM }, { 1.44, 0.18, wood.rings or color } } do -- the paint on the shaft
		add("Stick", "Paint", 0.16, b[2], 0.24, 0, b[1], 0, b[3], nil, { material = if wood.glow then "Neon" else nil })
	end
	if wood.rings then
		for i = 0, 2 do
			add("Stick", "Ring", 0.17, 0.2, 0.25, 0, 1.85 + i * 0.5, 0, wood.rings, nil, { material = if wood.glow then "Neon" else nil })
		end
	end
	add("Stick", "Grip", 0.18, 1, 0.26, 0, 4.05, 0, wood.grip)
	for i = 0, 5 do -- tape around the grip
		add("Stick", "GripTape", 0.21, 0.07, 0.29, 0, 3.64 + i * 0.165, 0, if wood.grip == CREAM then rgb(214, 204, 184) else wood.grip).cf *= A(0.22, 0, 0)
	end
	egg("Stick", "Knob", 0.34, 0.24, 0.4, 0, 4.6, 0, if wood.grip == INK then CREAM else wood.grip)
	local high = if goalie then 0.74 else 0.5
	if goalie then
		add("Stick", "Paddle", 0.18, 1.8, 0.62, 0, 1.05, -0.12, CREAM)
		add("Stick", "PaddleStripe", 0.2, 0.5, 0.64, 0, 1.35, -0.12, color)
	end
	-- the blade bends around the puck, and has tape in the middle
	local x, z, bend = 0, 0.04, 0
	for i = 1, 6 do
		bend += if i > 1 then 0.085 else 0
		local long = 0.28
		local cx, cz = x - sin(bend) * long / 2, z - cos(bend) * long / 2
		local taped = i >= 2 and i <= 5
		add("Blade", "BladePart", if taped then 0.15 else 0.11, high * (if i == 6 then 0.9 else 1), long + 0.03, cx, high / 2 + 0.02, cz, if taped then wood.tape else wood.blade, nil, { material = glow }).cf *= A(0, bend, 0)
		if taped then
			add("Blade", "TapeLine", 0.165, high + 0.01, 0.04, cx, high / 2 + 0.02, cz, if wood.tape == INK then NIGHT else INK).cf *= A(0.1, bend, 0)
		end
		x, z = x - sin(bend) * long, z - cos(bend) * long
	end
	add("Blade", "BladeToe", 0.11, high * 0.9, high * 0.9, x, high * 0.45 + 0.02, z, wood.blade, "Cylinder", { material = glow }).cf *= A(0, bend, 0)
	hat(add, gear.Helmet, color)
	shirt(add, tube, gear.Jersey, color, dark)
	return list
end

-- ---------------------------------------------------------------- bones
-- A limb that hangs from a to b, with its front toward `front`
local function bone(a, b, front)
	local y = a - b
	y = if y.Magnitude < 1e-3 then V(0, 1, 0) else y.Unit
	local x = y:Cross(-front)
	x = if x.Magnitude < 1e-3 then V(1, 0, 0) else x.Unit
	return CFrame.fromMatrix(a, x, y, x:Cross(y))
end
-- Two bones that reach from a toward t and bend toward pole. Returns the joint and where it really ends.
local function reach(a, t, l1, l2, pole)
	local way = t - a
	local d = clamp(way.Magnitude, 0.3, l1 + l2 - 0.02)
	local dir = if way.Magnitude < 1e-3 then V(0, -1, 0) else way.Unit
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude < 1e-3 then V(0, 0, -1) else side.Unit
	local k = clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
	return a + dir * (l1 * k) + side * (l1 * math.sqrt(1 - k * k)), a + dir * d
end

-- ---------------------------------------------------------------- moves with the stick
-- { seconds, blade place (right, up, back), chest turn, lean }
local REST = V(1.15, 0.06, -2.3)
local MOVES = {
	Shot = { { 0.07, V(1, 0.06, -2.5), 0.15, 0.1 }, { 0.17, V(-0.6, 1.2, -3.2), 0.75, 0.25 }, { 0.34, V(-1.1, 2.3, -2.7), 0.85, 0.15 }, { 0.6, REST, 0, 0 } },
	Lift = { { 0.05, V(1, 0.05, -2.2), -0.15, 0.3 }, { 0.18, V(0.7, 1.5, -3.3), 0.2, -0.15 }, { 0.38, V(0.5, 3, -2.9), 0.25, -0.28 }, { 0.62, REST, 0, 0 } },
	Pass = { { 0.06, V(0.9, 0.06, -2.6), 0.1, 0.1 }, { 0.17, V(-0.7, 0.35, -3.1), 0.5, 0.1 }, { 0.3, V(-0.8, 0.4, -2.9), 0.5, 0.05 }, { 0.48, REST, 0, 0 } },
	Flick = { { 0.15, V(2, 0.06, -1.2), -0.6, 0.2 }, { 0.24, V(0.7, 0.3, -3.4), 0.35, 0.28 }, { 0.36, V(-0.3, 1.6, -3.5), 0.65, 0.3 }, { 0.5, V(0.2, 0.9, -3.3), 0.3, 0.3 }, { 0.72, REST, 0, 0 } },
	Check = { { 0.08, V(0.9, 0.9, -1.8), 0.55, 0.5 }, { 0.28, V(0.9, 1, -1.9), 0.6, 0.45 }, { 0.5, REST, 0, 0 } },
}

function Rig.state(goalie)
	return {
		goalie = goalie, phase = math.random() * 6, v = V(0, 0, 0), push = V(0, 0, 0), stride = 0, roll = 0, lean = 0, brake = 0, fall = 0, turn = 0, head = 0,
		blade = REST, charge = 0, cheer = 0, down = 0, glove = 0, catch = V(-1.8, 2.4, -1.2), hips = 2.5, move = nil, clock = 0, deke = 0,
	}
end
function Rig.play(s, name)
	if MOVES[name] then
		s.move = { name = name, t = 0, from = s.blade, turn = s.turn, lean = s.lean }
	end
end

-- o: x, z, a, vx, vz, and true/false: charging, stunned, cheer, down, glove; puck = Vector3 in the world,
-- carrying = the puck is on this stick. Returns a list of CFrames in the order of Rig.LIMBS.
function Rig.pose(s, o, dt)
	s.clock += dt
	local function soft(now, want, speed)
		return now + (want - now) * (1 - exp(-speed * dt))
	end
	local root = CFrame.lookAt(V(o.x, 0, o.z), V(o.x + cos(o.a), 0, o.z + sin(o.a)))
	local v = root:VectorToObjectSpace(V(o.vx, 0, o.vz)) -- right is +X, forward is -Z
	local speed = v.Magnitude
	if dt > 0 then
		local world = V(o.vx, 0, o.vz)
		s.push = s.push:Lerp(root:VectorToObjectSpace((world - s.v) / dt), 1 - exp(-9 * dt))
		s.v = world
	end
	local puck = root:PointToObjectSpace(o.puck)
	local quick = clamp(speed / 24, 0, 1.2)
	local braking = not (s.move and s.move.name == "Flick") and speed > 3 and v.Unit:Dot(s.push) < -24
	local fall = soft(s.fall, if o.stunned then 1 else 0, if o.stunned then 14 else 7)
	s.fall = fall
	s.brake = soft(s.brake, if braking and not s.goalie and not o.stunned then clamp(speed / 14, 0, 1) else 0, 11)
	s.stride = soft(s.stride, if braking or o.stunned then 0 else clamp(speed / 15, 0, 1), 8)
	s.phase += dt * (3.5 + 4.5 * quick) * (if speed > 1 then 1 else 0)
	s.roll = soft(s.roll, clamp(-s.push.X / 120, -0.42, 0.42), 8)
	s.charge = soft(s.charge, if o.charging then 1 else 0, if o.charging then 7 else 30)
	s.cheer = soft(s.cheer, if o.cheer then 1 else 0, 7)
	s.down = soft(s.down, if o.down then 1 else 0, if o.down then 22 else 7)
	s.glove = soft(s.glove, if o.glove then 1 else 0, if o.glove then 24 else 8)
	local stride, cheer = s.stride, s.cheer
	local dance, beat = o.dance, s.clock * 9
	if o.cheer then
		s.party = (s.party or 0) + dt
	elseif cheer < 0.05 then
		s.party = 0
	end

	-- ---- the stick and the turn of the chest
	local blade, turn, lean = REST + V(0, 0, 0.15 * sin(s.clock * 2)), 0, 0.22 + 0.3 * quick
	if s.goalie then
		blade, lean = V(0.5, 0.06, -2.2), 0.42
	elseif o.carrying then
		blade = V(clamp(puck.X + 0.86, -1.9, 2.6), 0.06, clamp(puck.Z + 0.85, -3.1, -1.3))
		turn = -(blade.X - 1.1) * 0.25
	end
	if s.charge > 0.02 then
		local k = s.charge
		blade = blade:Lerp(V(2.5, 2.9, 1.1), k * k * (3 - 2 * k))
		turn -= 0.85 * k
		lean += 0.08 * k
	end
	local move, rate = s.move, 26
	-- the flick: cup the puck, snap the wrists, push off with the back skate
	local function bump(t, a, b, c, d) -- 0 -> 1 from a to b, and back from c to d
		local k = clamp((t - a) / (b - a), 0, 1) * (1 - clamp((t - c) / (d - c), 0, 1))
		return k * k * (3 - 2 * k)
	end
	local ft = if move and move.name == "Flick" then move.t + dt else 9
	local dash, load = bump(ft, 0.14, 0.27, 0.4, 0.7), bump(ft, 0, 0.13, 0.15, 0.24)
	local wrist = -0.55 * load + 1.15 * bump(ft, 0.17, 0.26, 0.34, 0.6)
	if move then
		move.t += dt
		local from, at, t0, t1, l0 = move.from, 0, move.turn, nil, move.lean
		for _, key in MOVES[move.name] do
			if move.t <= key[1] then
				local k = (move.t - at) / (key[1] - at)
				k = k * k * (3 - 2 * k)
				blade, t1 = from:Lerp(if key[2] == REST then blade else key[2], k), t0 + (key[3] - t0) * k
				turn = t1
				lean = l0 + ((if key[2] == REST then lean else 0.35 + key[4]) - l0) * k
				break
			end
			from, at, t0, l0 = key[2], key[1], key[3], 0.35 + key[4]
		end
		rate = 90
		if not t1 then
			s.move = nil
		end
	end
	if cheer > 0.02 then
		blade = blade:Lerp(V(2.7, 9 + 0.4 * sin(s.clock * 11), -0.9), cheer)
		lean, turn = lean * (1 - cheer) - 0.12 * cheer, turn * (1 - cheer)
		if dance == "KneeSlide" then
			blade = blade:Lerp(V(5.4, 4.6, -0.6), cheer)
			lean = -0.5 * cheer
		elseif dance == "Guitar" then
			blade = blade:Lerp(V(2.3, 2.5 + 0.12 * sin(beat * 2), -1.3), cheer)
			lean, turn = (0.1 + 0.3 * max(sin(beat * 0.5), 0)) * cheer, 0.25 * sin(beat * 0.5) * cheer
		elseif dance == "Flex" then
			blade = blade:Lerp(V(2.6, 8.4, 0.5), cheer)
			turn = 0.55 * sin(beat * 0.45) * cheer
		elseif dance == "Wiggle" then
			blade = blade:Lerp(V(2.2 + 1.6 * sin(beat), 0.9, -1.6), cheer)
			turn, lean = 0.5 * sin(beat) * cheer, 0.1 * cheer
		end
	end
	if fall > 0.02 then
		blade = blade:Lerp(V(2.4, 0.3, -1.5), fall)
		lean, turn = lean * (1 - fall) - 0.55 * fall, turn * (1 - fall) + 0.25 * fall
	end
	lean = lean * (1 - s.brake) - 0.12 * s.brake
	s.blade = s.blade:Lerp(blade, 1 - exp(-rate * dt))
	s.turn, s.lean = soft(s.turn, turn, rate), soft(s.lean, lean, if move then 60 else 12)
	blade = s.blade

	-- ---- body
	local bob = sin(s.phase * 2) * 0.07 * stride
	local height = 2.8 - 0.2 * quick - 0.3 * s.charge - 0.3 * s.brake + bob + cheer * (0.18 + 0.16 * abs(sin(s.clock * 7)))
	if s.goalie then
		height = 1.85 - 0.5 * s.down + 0.12 * s.glove
	end
	local knees = if dance == "KneeSlide" and not s.goalie then cheer else 0
	height = height * (1 - knees) + 1.5 * knees
	height = height * (1 - fall) + 0.78 * fall - 0.3 * load - 0.42 * dash
	s.hips = soft(s.hips, height, 20)
	local sway = sin(s.phase) * 0.09 * stride -- the weight moves from skate to skate
	if dance == "Wiggle" then
		sway = sway * (1 - cheer) - 0.2 * sin(beat) * cheer
	end
	local lie = A(0, 0, s.roll + sway) -- leans into the turn
	local sideways = -1.15 * s.brake
	local hips = lie * C(sway * 1.6, s.hips, 0.1 * quick) * A(-0.25 * s.lean * (1 - fall) + 0.55 * fall, sideways + s.turn * 0.25, 0)
	local chest = hips * C(0, 0.35, 0) * A(0, -sideways * 0.8 + s.turn * 0.75, 0) * A(-s.lean * 0.9, 0, -sway * 0.8)
	local look = clamp(math.atan2(-puck.X, -puck.Z), -1, 1) * (1 - cheer) * (1 - fall)
	s.head = soft(s.head, look, 9)
	local neck = (chest * C(0, 1.88, 0)).Position
	local _, chestYaw = chest:ToEulerAnglesYXZ()
	local nod = -s.lean * 0.35 * (1 - fall) + cheer * 0.25 + fall * 0.4
	local head = C(neck) * A(0, chestYaw * 0.35 + s.head * 0.8, 0) * A(nod, 0, s.roll * 0.5)

	-- ---- legs: the skates know where they want to be, the knees follow
	local out = {}
	local legs = {}
	for i, side in { 1, -1 } do
		local ph = s.phase + (if side == 1 then 0 else math.pi)
		local up, c = sin(ph), cos(ph)
		local out_ = max(up, 0) * stride -- pushing out and back
		local x = side * (0.52 + 0.85 * out_)
		local z = 0.05 + 1.15 * out_ - 0.5 * max(-up, 0) * stride
		local y = ANKLE + (if c < 0 and up > 0 then 0.42 * up * -c * 2 else 0) * stride
		local yaw = -side * (0.1 + 0.45 * out_)
		if stride < 0.3 then -- gliding: one skate a little in front
			z += side * 0.22 * (1 - stride / 0.3)
		end
		if load > 0.02 then -- gather: skates wide
			x, z = x + side * 0.3 * load, z + side * 0.25 * load
		end
		if dash > 0.02 then -- the front skate glides, the back skate pushes
			if side == 1 then
				x, y, z, yaw = x * (1 - dash) + 1 * dash, y * (1 - dash) + 1.05 * dash, z * (1 - dash) + 2.15 * dash, yaw * (1 - dash) - 0.6 * dash
			else
				x, y, z, yaw = x * (1 - dash) - 0.35 * dash, y * (1 - dash) + ANKLE * dash, z * (1 - dash) - 0.75 * dash, yaw * (1 - dash)
			end
		end
		if s.brake > 0.02 then -- hockey stop: both skates sideways
			local b = s.brake
			x, z, yaw = x * (1 - b) + side * 0.35 * b, z * (1 - b) + (-0.55 + side * -0.55) * b, yaw * (1 - b) + sideways * 1.1
		end
		if s.goalie then
			local shuffle = clamp(abs(v.X) / 8, 0, 1) * max(up, 0) * 0.35
			x, y, z, yaw = side * (1.05 + shuffle + 1.25 * s.down), ANKLE - 0.12 * s.down, 0.1 + 0.55 * s.down, -side * (0.2 + 0.9 * s.down)
		end
		if knees > 0.02 then -- down on the knees, skates behind
			x, y, z, yaw = x * (1 - knees) + side * 0.75 * knees, y * (1 - knees) + 0.5 * knees, z * (1 - knees) + 1.35 * knees, yaw * (1 - knees)
		end
		if fall > 0.02 then -- sitting on the ice, skates in the air
			x, y, z = x * (1 - fall) + side * 0.75 * fall, y * (1 - fall) + (1.1 + 0.35 * sin(s.clock * 13 + side)) * fall, z * (1 - fall) - 1.9 * fall
			yaw *= 1 - fall
		end
		local hip = (hips * C(side * 0.5, -0.1, 0)).Position
		local pole = if s.goalie then V(side * (0.5 - 0.9 * s.down), -0.4 * s.down, -1) else V(side * 0.35, 0, -1)
		if s.brake > 0.3 then
			pole = A(0, sideways, 0):VectorToWorldSpace(pole)
		end
		if knees > 0.02 then
			pole = pole:Lerp(V(side * 0.2, -1, -0.9), knees)
		end
		local knee, ankle = reach(hip, V(x, y, z), THIGH, SHIN, pole)
		local front = A(0, yaw, 0):VectorToWorldSpace(V(0, 0, -1))
		legs[i] = {
			bone(hip, knee, front), bone(knee, ankle, if s.goalie and s.down > 0.3 then V(0, 0.25, -1) else front),
			C(ankle) * A(0, yaw, 0) * A(fall * 0.9 - knees * 1.3, 0, -side * 0.35 * out_ + s.roll * 0.6),
		}
	end

	-- ---- arms: both hands on the stick
	local top = (chest * V(-0.35 + 0.5 * s.charge, 0.62 + 0.5 * s.charge, -1.35 + 0.2 * s.charge))
	if s.goalie then
		top = chest * V(0.95, 0.55, -1.15) -- only one hand on the stick
	end
	if cheer > 0.02 then
		local hand = V(1.5, 2.9, -0.5)
		if dance == "KneeSlide" then
			hand = V(2.6, 2.5, -0.4)
		elseif dance == "Guitar" then
			hand = V(-1.5, 1.5, -1.1)
		elseif dance == "Flex" then
			hand = V(1.75, 2.35 + 0.3 * sin(beat), -0.35)
		elseif dance == "Wiggle" then
			hand = V(0.9 + 0.9 * sin(beat), 0, -1)
		end
		top = top:Lerp(chest * hand, cheer)
	end
	local along = blade - top
	local shaft = if along.Magnitude < 0.1 then V(0, -1, 0) else along.Unit
	local handL, handR = top, top + shaft * 1.45
	if s.goalie then
		handR = top
		local want = V(-1.9, 2.3, -1.1)
		if s.glove > 0.02 then -- the glove goes to the puck
			want = want:Lerp(V(clamp(puck.X, -2.6, 2), clamp(puck.Y, 1.5, 6), clamp(puck.Z, -1.8, -0.8)), s.glove)
		end
		s.catch = s.catch:Lerp(want, 1 - exp(-22 * dt))
		handL = s.catch
	elseif cheer > 0.02 or fall > 0.02 then
		local k = max(cheer, fall)
		local left, right = V(-1.5, 2.8 + 0.3 * sin(s.clock * 11 + 1), -0.5), nil
		if dance == "KneeSlide" then
			left = V(-2.6, 2.5, -0.4)
		elseif dance == "Flex" then
			left = V(-1.75, 2.35 + 0.3 * sin(beat), -0.35)
		elseif dance == "Wiggle" then
			left = V(-0.9 + 0.9 * sin(beat), 0, -1)
		elseif dance == "Guitar" then
			left = V(-1.5, 1.5, -1.1)
			right = top + shaft * (2.3 + 0.35 * sin(beat * 2.5)) -- the strumming hand
		end
		handL = handL:Lerp(if cheer > fall then chest * left else chest * V(-2.1, 0.3, 0.9), k)
		handR = handR:Lerp(if cheer > fall then right or top else handR, k)
	end
	local arms = {}
	for i, side in { 1, -1 } do
		local shoulder = (chest * C(side * 1.32, 1.5, 0)).Position
		local pole = chest:VectorToWorldSpace(V(side * 1, -0.7, if cheer > 0.5 then -0.2 else 0.7))
		local elbow, hand = reach(shoulder, if side == 1 then handR else handL, ARM, FORE, pole)
		local front = chest.LookVector
		arms[i] = { bone(shoulder, elbow, front), bone(elbow, hand, if s.goalie then V(0, 0, -1) else front) }
	end

	-- the stick goes through the hands; the blade lies flat on the ice, or follows the swing
	local up = -shaft
	local ahead = V(0, 0, -1)
	local heel = blade
	if (heel - top).Magnitude > 4.5 then
		heel = top + shaft * 4.5
	end
	local open = clamp((heel.Y - 0.1) / 1.5, 0, 1)
	local stick = bone(heel + up, heel, ahead) * C(0, -1, 0)
	local flat = C(heel) * A(0, s.turn * 0.5, 0)
	local bladeCf = if s.goalie then C(heel) * A(0, 0.7, 0) else flat:Lerp(stick, open * (1 - 0.6 * max(dash, 0))) * A(0, 0, wrist)

	if dance == "IceMachine" and cheer > 0.02 then -- standing on top of the ice machine
		root *= C(0, 5.3 * cheer, 0)
	end
	local local_ = { hips, chest, head, arms[1][1], arms[1][2], arms[2][1], arms[2][2], legs[1][1], legs[1][2], legs[1][3], legs[2][1], legs[2][2], legs[2][3], stick, bladeCf }
	for i, cf in local_ do
		out[i] = root * cf
	end
	return out
end

return Rig
