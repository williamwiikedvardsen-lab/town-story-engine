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

-- ---------------------------------------------------------------- the blocks
-- Every block belongs to a limb. cf is measured from the joint; limbs hang down from their joint.
function Rig.parts(team, number, goalie, skin)
	local list = {}
	local color, dark = TEAMS[team], DARK[team]
	skin = skin or SKIN
	local function add(limb, name, x, y, z, px, py, pz, c, shape, extra)
		local p = { limb = limb, name = name, size = V(x, y, z), cf = C(px, py, pz), color = c, shape = shape or "Block", material = "SmoothPlastic" }
		for k, v in extra or {} do
			p[k] = v
		end
		table.insert(list, p)
		return p
	end
	-- hips and chest
	add("Hips", "Pants", 1.95, 0.9, 1.15, 0, 0.05, 0, INK)
	add("Hips", "Belt", 2, 0.16, 1.2, 0, 0.42, 0, color)
	add("Chest", "Jersey", 2.1, 1.75, 1.15, 0, 0.9, 0, color)
	add("Chest", "HemTrim", 2.16, 0.14, 1.21, 0, 0.12, 0, INK)
	add("Chest", "Hem", 2.14, 0.24, 1.19, 0, 0.32, 0, CREAM)
	add("Chest", "Yoke", 2.16, 0.36, 1.21, 0, 1.62, 0, CREAM)
	add("Chest", "YokeTrim", 2.18, 0.1, 1.23, 0, 1.4, 0, INK)
	add("Chest", "Neck", 0.62, 0.34, 0.62, 0, 1.86, 0, skin)
	add("Chest", "BackNumber", 1.5, 1.05, 0.05, 0, 0.88, 0.6, color, nil, { text = tostring(number), face = "Back", ink = CREAM })
	add("Chest", "Crest", 0.95, 0.82, 0.12, 0, 0.86, -0.58, CREAM, "Sphere")
	add("Chest", "CrestPuck", 0.62, 0.26, 0.16, 0, 0.86, -0.61, INK).cf *= A(0, 0, -0.3)
	-- head and helmet
	add("Head", "Head", 1.84, 0.92, 0.92, 0, 0.55, 0, skin, "Head") -- the same shape as a classic Roblox head
	local shell = if goalie then CREAM else color
	add("Head", "Helmet", 1.52, 1.2, 1.62, 0, 0.96, 0.08, shell, "Sphere")
	add("Head", "HelmetBand", 1.34, 0.22, 1.3, 0, 0.94, 0.07, shell)
	add("Head", "Ridge", 0.3, 0.16, 1.15, 0, 1.52, 0.08, if goalie then color else CREAM)
	for _, s in { -1, 1 } do
		add("Head", "Ear", 0.16, 0.55, 0.52, s * 0.64, 0.56, 0.1, shell)
		add("Head", "Strap", 0.06, 0.46, 0.1, s * 0.6, 0.18, -0.1, INK)
	end
	if goalie then
		for i = -2, 2 do
			add("Head", "Cage", 0.06, 0.82, 0.06, i * 0.22, 0.4, -0.72, STEEL)
		end
		for i = 0, 2 do
			add("Head", "Cage", 1.06, 0.06, 0.06, 0, 0.1 + i * 0.32, -0.73, STEEL)
		end
		add("Head", "Chin", 1, 0.26, 0.3, 0, -0.02, -0.58, CREAM)
	else
		add("Head", "Visor", 1.2, 0.26, 0.07, 0, 0.84, -0.68, rgb(170, 215, 235), nil, { transparency = 0.45, material = "Glass" })
	end
	-- arms with gloves, legs with socks and skates
	for _, n in { "R", "L" } do
		local s = if n == "R" then 1 else -1
		local arm, fore, thigh, shin, foot = "Arm" .. n, "Fore" .. n, "Thigh" .. n, "Shin" .. n, "Foot" .. n
		add(arm, "Shoulder", 1.12, 0.95, 1.12, s * 0.04, -0.05, 0, color, "Sphere")
		add(arm, "Sleeve", 0.82, 1.1, 0.82, 0, -0.55, 0, color)
		add(arm, "SleeveStripe", 0.86, 0.2, 0.86, 0, -0.72, 0, CREAM)
		add(arm, "SleeveTrim", 0.88, 0.08, 0.88, 0, -0.88, 0, INK)
		add(fore, "Elbow", 0.84, 0.84, 0.84, 0, 0, 0, color, "Sphere")
		add(fore, "Cuff", 0.76, 0.7, 0.76, 0, -0.35, 0, color)
		add(fore, "GloveCuff", 0.98, 0.36, 0.98, 0, -0.68, 0, if goalie then CREAM else dark)
		add(fore, "Glove", 0.86, 0.62, 0.9, 0, -1.08, 0, INK)
		add(thigh, "Short", 1.02, 1.22, 1.1, 0, -0.55, 0, INK)
		add(thigh, "SideStripe", 0.05, 1.05, 0.34, s * 0.53, -0.5, 0, color)
		add(shin, "Knee", 0.96, 0.96, 1.04, 0, -0.02, 0, INK, "Sphere")
		add(shin, "Sock", 0.84, 1.16, 0.9, 0, -0.6, 0, color)
		add(shin, "SockStripe", 0.88, 0.22, 0.94, 0, -0.62, 0, CREAM)
		add(shin, "SockTrim", 0.89, 0.08, 0.95, 0, -0.82, 0, INK)
		add(foot, "Boot", 0.82, 0.5, 1.25, 0, -0.1, -0.16, INK)
		add(foot, "Ankle", 0.8, 0.4, 0.8, 0, 0.2, 0.06, INK)
		add(foot, "Toe", 0.8, 0.42, 0.5, 0, -0.14, -0.8, INK, "Sphere")
		add(foot, "Lace", 0.4, 0.06, 0.5, 0, 0.17, -0.5, CREAM)
		add(foot, "Holder", 0.24, 0.16, 1.2, 0, -0.42, -0.16, CREAM)
		add(foot, "Steel", 0.1, 0.12, 1.45, 0, -0.55, -0.16, STEEL, nil, { material = "Metal" })
		if goalie then
			add(shin, "Pad", 1.3, 1.75, 0.5, 0, -0.5, -0.62, CREAM)
			add(shin, "PadStripe", 1.32, 0.26, 0.52, 0, -0.95, -0.62, color)
			add(shin, "PadStripe", 1.32, 0.26, 0.52, 0, -0.15, -0.62, color)
			add(shin, "PadKnee", 1.34, 0.1, 0.56, 0, 0.1, -0.62, INK)
			add(thigh, "PadTop", 1.2, 0.8, 0.4, 0, -0.75, -0.66, CREAM)
		end
	end
	if goalie then
		add("ForeR", "Blocker", 1.25, 1.5, 0.3, 0, -0.85, -0.62, CREAM)
		add("ForeR", "BlockerStripe", 1.27, 0.28, 0.32, 0, -0.85, -0.62, color)
		add("ForeL", "Catcher", 1.6, 1.6, 0.75, 0, -1.25, -0.3, LEATHER, "Sphere")
		add("ForeL", "CatcherCuff", 1.15, 0.45, 1.15, 0, -0.55, 0, CREAM)
	end
	-- the stick: the joint is the heel of the blade, the shaft goes up
	add("Stick", "Shaft", 0.2, 4.5, 0.28, 0, 2.35, 0, if goalie then CREAM else WOOD, nil, { material = "Wood" })
	add("Stick", "Grip", 0.26, 0.9, 0.34, 0, 4.1, 0, CREAM)
	add("Stick", "Knob", 0.34, 0.2, 0.42, 0, 4.62, 0, INK)
	if goalie then
		add("Stick", "Paddle", 0.26, 1.7, 0.7, 0, 1, -0.1, CREAM)
	end
	add("Blade", "BladeHeel", 0.2, if goalie then 0.85 else 0.62, 0.9, 0, 0.3, -0.35, INK)
	add("Blade", "BladeTip", 0.2, if goalie then 0.8 else 0.56, 0.7, -0.07, 0.28, -1.05, INK).cf *= A(0, 0.2, 0)
	add("Blade", "BladeTape", 0.24, if goalie then 0.87 else 0.64, 0.36, 0, 0.3, -0.55, CREAM)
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
	local braking = speed > 3 and v.Unit:Dot(s.push) < -24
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

	-- ---- the stick and the turn of the chest
	local blade, turn, lean = REST + V(0, 0, 0.15 * sin(s.clock * 2)), 0, 0.22 + 0.3 * quick
	if s.goalie then
		blade, lean = V(0.5, 0.06, -2.2), 0.42
	elseif o.carrying then
		blade = V(clamp(puck.X + 0.36, -1.9, 2.4), 0.06, clamp(puck.Z + 0.6, -3.1, -1.5))
		turn = -(blade.X - 1.1) * 0.25
	end
	if s.charge > 0.02 then
		local k = s.charge
		blade = blade:Lerp(V(2.5, 2.9, 1.1), k * k * (3 - 2 * k))
		turn -= 0.85 * k
		lean += 0.08 * k
	end
	local move, rate = s.move, 26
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
		height = 2.2 - 0.85 * s.down + 0.12 * s.glove
	end
	height = height * (1 - fall) + 0.78 * fall
	s.hips = soft(s.hips, height, 20)
	local sway = sin(s.phase) * 0.09 * stride -- the weight moves from skate to skate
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
		if s.brake > 0.02 then -- hockey stop: both skates sideways
			local b = s.brake
			x, z, yaw = x * (1 - b) + side * 0.35 * b, z * (1 - b) + (-0.55 + side * -0.55) * b, yaw * (1 - b) + sideways * 1.1
		end
		if s.goalie then
			local shuffle = clamp(abs(v.X) / 8, 0, 1) * max(up, 0) * 0.35
			x, y, z, yaw = side * (1.05 + shuffle + 1.25 * s.down), ANKLE - 0.12 * s.down, 0.1 + 0.55 * s.down, -side * (0.2 + 0.9 * s.down)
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
		local knee, ankle = reach(hip, V(x, y, z), THIGH, SHIN, pole)
		local front = A(0, yaw, 0):VectorToWorldSpace(V(0, 0, -1))
		legs[i] = {
			bone(hip, knee, front), bone(knee, ankle, if s.goalie and s.down > 0.3 then V(0, 0.25, -1) else front),
			C(ankle) * A(0, yaw, 0) * A(fall * 0.9, 0, -side * 0.35 * out_ + s.roll * 0.6),
		}
	end

	-- ---- arms: both hands on the stick
	local top = (chest * V(-0.35 + 0.5 * s.charge, 0.62 + 0.5 * s.charge, -1.35 + 0.2 * s.charge))
	if s.goalie then
		top = chest * V(0.95, 0.55, -1.15) -- only one hand on the stick
	end
	if cheer > 0.02 then
		top = top:Lerp(chest * V(1.5, 2.9, -0.5), cheer)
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
		handL = handL:Lerp(if cheer > fall then chest * V(-1.5, 2.8 + 0.3 * sin(s.clock * 11 + 1), -0.5) else chest * V(-2.1, 0.3, 0.9), k)
		handR = handR:Lerp(if cheer > fall then top else handR, k)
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
	local bladeCf = if s.goalie then C(heel) * A(0, 0.7, 0) else flat:Lerp(stick, open)

	local local_ = { hips, chest, head, arms[1][1], arms[1][2], arms[2][1], arms[2][2], legs[1][1], legs[1][2], legs[1][3], legs[2][1], legs[2][2], legs[2][3], stick, bladeCf }
	for i, cf in local_ do
		out[i] = root * cf
	end
	return out
end

return Rig
