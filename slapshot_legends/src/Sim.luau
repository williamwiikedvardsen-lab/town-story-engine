-- The hockey rules: skating, solid bodies, the puck (it can fly), goals, powers, bots and goalies.
-- Uses only plain numbers, so it can be tested outside Roblox.
-- Team 1 (red) attacks toward +X, team 2 (blue) toward -X. Y is up, the ice is 0.
local Sim = {}
Sim.__index = Sim

local sqrt, abs, exp, clamp, min, max, sign = math.sqrt, math.abs, math.exp, math.clamp, math.min, math.max, math.sign

local function unit(x, z)
	local m = sqrt(x * x + z * z)
	if m < 1e-4 then
		return 0, 0, 0
	end
	return x / m, z / m, m
end
local function dist(a, b)
	local dx, dz = a.x - b.x, a.z - b.z
	return sqrt(dx * dx + dz * dz)
end
local function dirOf(team)
	return if team == 1 then 1 else -1
end

-- ---------------------------------------------------------------- skating
-- These functions are also used on the player's own device, so your own skater answers at once.

-- st: stunned, goalie, charging, carrying, fast, phantom, slow, bot
function Sim.topSpeed(c, st)
	if st.stunned then
		return 0
	elseif st.goalie then
		return c.GOALIE_SPEED
	end
	local s = if st.charging then c.CHARGE_SPEED elseif st.carrying then c.CARRY_SPEED else c.SPEED
	if st.bot then
		s *= c.BOT_SPEED
	end
	if st.fast then
		s *= 1.6
	end
	if st.phantom then
		s *= 1.2
	end
	if st.slow then
		s *= 0.4
	end
	return s
end

-- b: x, z, vx, vz, a (the angle it faces). mx, mz = where it wants to go, face = angle it wants to look (or nil)
function Sim.skate(c, b, mx, mz, top, face, dt)
	local m = sqrt(mx * mx + mz * mz)
	if m > 1 then
		mx, mz, m = mx / m, mz / m, 1
	end
	local dx, dz, gap = unit(mx * top - b.vx, mz * top - b.vz)
	local grip = if top > 0 and m > 0.05 then c.ACCEL else c.GLIDE
	local change = min(gap, grip * dt)
	b.vx += dx * change
	b.vz += dz * change
	b.x += b.vx * dt
	b.z += b.vz * dt
	if top > 0 then
		if not face and m > 0.05 then
			face = math.atan2(mz, mx)
		end
		if face then
			local turn = (face - b.a + math.pi) % (2 * math.pi) - math.pi
			b.a += clamp(turn * (1 - exp(-14 * dt)), -11 * dt, 11 * dt)
			b.a = (b.a + math.pi) % (2 * math.pi) - math.pi
		end
	end
end

-- Keeps a point inside the boards. Returns the wall direction if it was outside.
function Sim.boards(c, x, z, r)
	local cx, cz = c.RINK_X - c.CORNER, c.RINK_Z - c.CORNER
	if abs(x) > cx and abs(z) > cz then
		local ox, oz = sign(x) * cx, sign(z) * cz
		local nx, nz, m = unit(x - ox, z - oz)
		if m > c.CORNER - r then
			return ox + nx * (c.CORNER - r), oz + nz * (c.CORNER - r), -nx, -nz
		end
		return x, z
	end
	if abs(x) > c.RINK_X - r then
		return sign(x) * (c.RINK_X - r), z, -sign(x), 0
	elseif abs(z) > c.RINK_Z - r then
		return x, sign(z) * (c.RINK_Z - r), 0, -sign(z)
	end
	return x, z
end

-- The middle of the nearest goal. A match has one goal at each end, the training hall has a row of them at one end.
function Sim.mid(c, z)
	local best = 0
	if c.GOALS then
		best = c.GOALS[1]
		for _, g in c.GOALS do
			if abs(z - g) < abs(z - best) then
				best = g
			end
		end
	end
	return best
end

-- The goals are solid boxes for everybody on the ice.
function Sim.goalBox(c, x, z, r)
	if c.GOALS then
		if x < 0 then
			return x, z
		end
		local m = Sim.mid(c, z)
		local nx, nz
		x, z, nx, nz = Sim.oneGoal(c, x, z - m, r)
		return x, z + m, nx, nz
	end
	return Sim.oneGoal(c, x, z, r)
end
function Sim.oneGoal(c, x, z, r)
	local s = if x > 0 then 1 else -1
	local u = x * s
	local x0, x1, h = c.GOAL_X - c.POST_R, c.GOAL_X + c.GOAL_DEPTH, c.GOAL_HALF + 0.3 + c.POST_R
	local qx, qz = clamp(u, x0, x1), clamp(z, -h, h)
	local dx, dz = u - qx, z - qz
	local d = sqrt(dx * dx + dz * dz)
	if d >= r then
		return x, z
	end
	if d > 1e-4 then
		dx, dz = dx / d, dz / d
		return (qx + dx * r) * s, qz + dz * r, dx * s, dz
	end
	-- the middle is inside the box: go out the shortest way
	local front, back, side = u - x0, x1 - u, h - abs(z)
	if front <= back and front <= side then
		return (x0 - r) * s, z, -s, 0
	elseif back <= side then
		return (x1 + r) * s, z, s, 0
	end
	return x, sign(z + 1e-6) * (h + r), 0, sign(z + 1e-6)
end

local function stopInto(b, nx, nz, bounce)
	if nx then
		local vn = b.vx * nx + b.vz * nz
		if vn < 0 then
			b.vx -= (1 + bounce) * vn * nx
			b.vz -= (1 + bounce) * vn * nz
		end
	end
end
function Sim.solid(c, b)
	local nx, nz
	b.x, b.z, nx, nz = Sim.goalBox(c, b.x, b.z, c.BODY_R)
	stopInto(b, nx, nz, 0.1)
	b.x, b.z, nx, nz = Sim.boards(c, b.x, b.z, c.BODY_R)
	stopInto(b, nx, nz, 0.2)
end

-- Two bodies can never be in the same place. share = how much of the push body a takes (0..1)
function Sim.bump(a, b, r, share)
	local dx, dz, d = unit(a.x - b.x, a.z - b.z)
	if d >= r then
		return false
	end
	if d == 0 then
		dx, dz = 1, 0
	end
	local push = r - d
	a.x += dx * push * share
	a.z += dz * push * share
	b.x -= dx * push * (1 - share)
	b.z -= dz * push * (1 - share)
	local vn = (a.vx - b.vx) * dx + (a.vz - b.vz) * dz
	if vn < 0 then
		vn *= 1.15
		a.vx -= vn * dx * share
		a.vz -= vn * dz * share
		b.vx += vn * dx * (1 - share)
		b.vz += vn * dz * (1 - share)
	end
	return true
end

-- Where the blade of the stick is: a little to the right, in front. sway moves the puck from side to side.
function Sim.blade(e, sway)
	local fx, fz = math.cos(e.a), math.sin(e.a)
	local side = 0.75 + (sway or 0)
	return e.x + fx * 2.9 - fz * side, e.z + fz * 2.9 + fx * side
end

-- ---------------------------------------------------------------- set up
-- hooks.event(name, data) is called when something happens
function Sim.new(config, hooks, random)
	return setmetatable({
		cfg = config, hooks = hooks, random = random, time = 0, frozen = true, dead = false,
		ents = {}, list = {}, walls = {}, holes = {}, heat = 1, team = { { think = 0 }, { think = 0 } },
		puck = { x = 0, y = 0.25, z = 0, vx = 0, vy = 0, vz = 0, carrier = nil, lastTeam = 0, lastHit = nil, cannon = nil },
	}, Sim)
end

function Sim:add(id, team, props)
	local e = {
		id = id, team = team, x = 0, z = 0, vx = 0, vz = 0, a = if team == 1 then 0 else math.pi, mx = 0, mz = 0, face = nil,
		style = "Flash", level = 1, bot = false, goalie = false, lane = 0,
		stun = 0, safe = 0, fast = 0, phantom = 0, magnet = 0, slow = 0, armed = 0, noPick = 0, checkAt = 0, flickAt = 0, dodge = 0, powerAt = 0,
		shotAt = 0, heldAt = 0, down = 0, glove = 0, near = 0, think = 0, call = 0,
	}
	for k, v in props or {} do
		e[k] = v
	end
	self.ents[id] = e
	table.insert(self.list, e)
	return e
end

function Sim:remove(id)
	local e = self.ents[id]
	if e then
		if self.puck.carrier == e then
			self:drop(e, 0, 0, 0)
		end
		if self.puck.to == e then
			self.puck.to = nil
		end
		for _, t in self.team do
			if t.chaser == e then
				t.chaser = nil
			end
		end
		table.remove(self.list, table.find(self.list, e))
		self.ents[id] = nil
	end
end

function Sim:reset()
	local p = self.puck
	p.x, p.y, p.z, p.vx, p.vy, p.vz = 0, 0.25, 0, 0, 0, 0
	p.carrier, p.lastTeam, p.lastHit, p.cannon, p.shotBy, p.to, p.inNet, p.flick = nil, 0, nil, nil, nil, nil, nil, nil
	p.vx, p.vz = 0, (self.random() - 0.5) * 20 -- a small random slide makes the face-off fair
	self.heat, self.dead, self.scorer = 1, false, nil
	table.clear(self.walls)
	table.clear(self.holes)
	for _, e in self.list do
		e.stun, e.safe, e.fast, e.phantom, e.magnet, e.slow, e.armed, e.noPick, e.dodge, e.down, e.glove = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
		e.vx, e.vz, e.a = 0, 0, if e.team == 1 then 0 else math.pi
		e.charging, e.windup, e.lunge, e.react, e.cover, e.want, e.flick = nil, nil, nil, nil, nil, nil, nil
	end
end

function Sim:stateOf(e)
	local t = self.time
	return {
		stunned = self.frozen or e.stun > t, goalie = e.goalie, charging = e.charging ~= nil or e.windup ~= nil, carrying = self.puck.carrier == e,
		fast = e.fast > t, phantom = e.phantom > t, slow = e.slow > t, bot = e.bot,
	}
end

function Sim:canAct(e)
	return e and not self.frozen and not self.dead and e.stun <= self.time
end

function Sim:take(e)
	local p = self.puck
	p.carrier, p.vx, p.vy, p.vz, p.cannon, p.to, p.lifted, p.flick = e, 0, 0, 0, nil, nil, nil, nil
	p.lastTeam, p.lastHit, p.shotBy = e.team, e, nil
	e.heldAt, e.want = self.time, nil
	self.hooks.event("Take", { ent = e })
end

function Sim:drop(e, vx, vz, vy)
	local p = self.puck
	p.carrier, p.vx, p.vy, p.vz, p.shotBy, p.to, p.flick = nil, vx, vy or 0, vz, nil, nil, nil
	e.noPick = self.time + 0.4
	e.charging, e.windup, e.flick = nil, nil, nil
end

-- by = who did it. A skater who was just hit is left alone for a moment.
function Sim:hit(e, dx, dz, force, stun, by)
	if e.goalie or e.phantom > self.time or e.stun > self.time or e.safe > self.time then
		return false
	end
	e.stun = self.time + stun
	e.safe = e.stun + self.cfg.SAFE_TIME
	e.charging, e.windup, e.lunge = nil, nil, nil
	if self.puck.carrier == e then
		self:drop(e, dx * 16 + e.vx * 0.4, dz * 16 + e.vz * 0.4)
	end
	e.noPick = e.stun + 0.1
	e.vx, e.vz = dx * force, dz * force
	e.a = math.atan2(-dz, -dx) -- you fall backwards, away from the hit
	self.hooks.event("Hit", { ent = e, by = by })
	return true
end

-- ---------------------------------------------------------------- shooting, lifting, passing
-- Where a shot in this direction crosses the goal line, or nil if it goes somewhere else
function Sim:goalAim(e, ax, az)
	local c, p = self.cfg, self.puck
	local dir = dirOf(e.team)
	local front = dir * c.GOAL_X - p.x
	if front * dir < 2 or ax * dir <= 0.05 then
		return nil
	end
	return front, p.z + az / ax * front
end

-- Works with the puck on your stick, or as a one-timer when a loose puck is close.
-- lift = true: a slower, high shot that flies over sticks and over the goalie.
function Sim:shoot(id, ax, az, charge, lift)
	local e = self.ents[id]
	if not self:canAct(e) or e.shotAt > self.time then
		return false
	end
	e.charging, e.windup = nil, nil
	ax, az = unit(ax, az)
	local c, p, r = self.cfg, self.puck, self.random
	local oneTimer = p.carrier ~= e
	if (ax == 0 and az == 0) or (oneTimer and (p.carrier ~= nil or e.noPick > self.time or dist(p, e) > 6 or p.y > 3.5)) then
		return false
	end
	local cannon = e.armed > self.time and not lift
	charge = if oneTimer then max(clamp(charge, 0, 1), 0.6) else clamp(charge, 0, 1)
	self.heat = min(c.HEAT_MAX, self.heat + c.HEAT_STEP * (if oneTimer then 2 else 1))
	local v = if lift then c.LIFT_SPEED else (c.SHOT_MIN + (c.SHOT_MAX - c.SHOT_MIN) * charge) * self.heat * (if cannon then 0.9 + 0.4 * (e.blast or 1) else 1)
	local up = if lift then 21 else 3 + charge * 7
	local front, z = self:goalAim(e, ax, az)
	local m = Sim.mid(c, z or 0)
	if front and abs(z - m) < c.GOAL_HALF + c.AIM_HELP then
		z = m + clamp(z - m, -c.GOAL_HALF + 1, c.GOAL_HALF - 1) + (if e.bot then e.miss or 0 else 0)
		e.miss = nil
		ax, az = unit(front, z - p.z)
		local t = sqrt(front * front + (z - p.z) ^ 2) / v
		local y = if lift then c.LIFT_HEIGHT + (r() - 0.5) * 0.9 else 0.5 + charge * 3.4 * r()
		up = clamp((y - p.y) / t + c.GRAVITY * t / 2, 0, if lift then 40 else 30)
	end
	self:drop(e, ax * v, az * v, up)
	p.y = max(p.y, 0.25)
	e.shotAt, e.armed = self.time + 0.35, 0
	p.lastTeam, p.lastHit, p.shotBy = e.team, e, e
	p.cannon, p.lifted = if cannon then e.team else nil, lift
	for _, g in self.list do -- the goalie needs a moment to see it
		if g.goalie and g.team ~= e.team then
			-- sometimes it reads the shot at once, sometimes it is too late. Hard shots are harder to read.
			local read = r() < (if lift then c.GOALIE_SKILL * 0.3 else c.GOALIE_SKILL * (1.1 - 0.4 * charge))
			g.react = self.time + (if read then 0.03 else (if lift then 1.45 else 1) * c.GOALIE_LATE * (0.9 + r() * 0.5))
			g.guess = (r() + r() - 1) * 1.8
		end
	end
	self.hooks.event(if oneTimer then "OneTimer" else "Shot", { ent = e, speed = v, cannon = cannon, lift = lift })
	return true
end

-- how free a straight line is: 0 = blocked, 1 = open
function Sim:open(team, x0, z0, x1, z1, width)
	local dx, dz, d = unit(x1 - x0, z1 - z0)
	local free = 1
	for _, q in self.list do
		if q.team ~= team and not q.goalie then
			local along = (q.x - x0) * dx + (q.z - z0) * dz
			if along > 1 and along < d + 2 then
				local off = abs((q.x - x0) * dz - (q.z - z0) * dx)
				free = min(free, off / width)
			end
		end
	end
	return free
end

function Sim:bestMate(e, ax, az)
	local best, bestScore = nil, nil
	for _, o in self.list do
		if o ~= e and o.team == e.team and not o.goalie and o.stun <= self.time then
			local dx, dz, d = unit(o.x - e.x, o.z - e.z)
			if d > 5 and d < 95 then
				local score = (dx * ax + dz * az) * 22 - d * 0.25 + min(self:open(e.team, e.x, e.z, o.x, o.z, 5), 1) * 16
				if o.call > self.time then
					score += 30
				end
				if not bestScore or score > bestScore then
					best, bestScore = o, score
				end
			end
		end
	end
	return best, bestScore or -99
end

function Sim:pass(id, ax, az, mate)
	local e, p, c = self.ents[id], self.puck, self.cfg
	if not self:canAct(e) then
		return false
	elseif p.flick == e then
		return false -- the puck is in the air, on its way back to you
	elseif p.carrier ~= e then
		e.call = self.time + 1.2 -- "pass it to me!"
		return false
	end
	ax, az = unit(ax or 0, az or 0)
	if ax == 0 and az == 0 then
		ax, az = math.cos(e.a), math.sin(e.a)
	end
	local best = mate or self:bestMate(e, ax, az)
	local v, up = c.PASS_SPEED, 0
	if best then
		local x, z = best.x, best.z
		for _ = 1, 2 do -- aim at where the friend will be
			local t = sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) / v
			x, z = best.x + best.vx * t * 0.9, best.z + best.vz * t * 0.9
		end
		x, z = Sim.boards(c, x, z, 3)
		local d
		ax, az, d = unit(x - p.x, z - p.z)
		v = clamp(d * 1.5, 42, v)
		if self:open(e.team, p.x, p.z, x, z, 3) < 1 then -- somebody is in the way: lift the pass over the sticks
			up = min(22, d / v * c.GRAVITY * 0.42)
		end
	end
	self:drop(e, ax * v, az * v, up)
	p.to = best
	self.team[e.team].think = 0
	self.hooks.event("Pass", { ent = e })
	return true
end

-- ---------------------------------------------------------------- tackles, flicks, powers
function Sim:check(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.checkAt > self.time or self.puck.carrier == e or self.puck.flick == e or e.goalie then
		return false
	end
	e.checkAt = self.time + self.cfg.CHECK_WAIT
	local fx, fz = math.cos(e.a), math.sin(e.a)
	-- help: turn toward the opponent with the puck
	local foe = self.puck.carrier
	if foe and foe.team ~= e.team and dist(foe, e) < 9 then
		local dx, dz = unit(foe.x - e.x, foe.z - e.z)
		if dx * fx + dz * fz > 0.3 then
			fx, fz = dx, dz
			e.a = math.atan2(dz, dx)
		end
	end
	local v = max(e.vx * fx + e.vz * fz, 0)
	v = min(v + 16, 40)
	e.vx, e.vz = fx * v, fz * v
	e.lunge = self.time + 0.3
	self.hooks.event("Check", { ent = e })
	return true
end

-- The flick, step 1: pull the puck back. A tackle that comes now misses, and the tackler slips.
function Sim:flick(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.flickAt > self.time or self.puck.carrier ~= e or e.goalie then
		return false
	end
	e.charging, e.windup = nil, nil
	e.flickAt, e.dodge, e.flick = self.time + self.cfg.FLICK_WAIT, self.time + self.cfg.FLICK_SAFE, self.time
	self.hooks.event("Flick", { ent = e })
	return true
end
local function soft(k)
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
-- Where the puck is during a flick, t seconds after the button. Everything here is also used by the player's own screen.
function Sim.flickSpot(c, e, t)
	local fx, fz = math.cos(e.a), math.sin(e.a)
	local ahead, side, y
	if t < c.FLICK_SNAP then
		local k = soft(t / (c.FLICK_SNAP * 0.85))
		ahead, side, y = 2.9 - 1.1 * k, 0.75 + 0.9 * k, 0.25
	else
		local s = t - c.FLICK_SNAP
		local k = clamp(s / c.FLICK_AIR, 0, 1)
		ahead = 1.8 + 1.1 * soft(k) + c.FLICK_FAR * math.sin(math.pi * k)
		side = 1.65 - 0.9 * soft(k) + c.FLICK_WIDE * math.sin(math.pi * k)
		y = 0.25 + max(0, c.FLICK_UP * s - c.GRAVITY * s * s / 2)
	end
	local x, z = Sim.boards(c, e.x + fx * ahead - fz * side, e.z + fz * ahead + fx * side, c.PUCK_R)
	return x, y, z
end
-- Step 2: the small dash. b = anything with a, vx, vz
function Sim.flickDash(c, b)
	local fx, fz = math.cos(b.a), math.sin(b.a)
	local v = min(max(b.vx * fx + b.vz * fz, 0) + c.FLICK_DASH, c.FLICK_TOP)
	b.vx, b.vz = fx * v, fz * v
end

-- how strong a power is at this level: 1 = normal
function Sim.strength(c, level)
	return 1 + c.LEVEL_POWER * (level - 1)
end

function Sim:power(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.powerAt > self.time then
		return false
	end
	local t, p, style = self.time, self.puck, e.style
	local k = Sim.strength(self.cfg, e.level) -- higher level = bigger and longer
	local fx, fz = math.cos(e.a), math.sin(e.a)
	local function foes(radius, f)
		for _, o in self.list do
			if o.team ~= e.team and not o.goalie and dist(o, e) < radius then
				local dx, dz = unit(o.x - e.x, o.z - e.z)
				if dx == 0 and dz == 0 then
					dx, dz = fx, fz
				end
				f(o, dx, dz)
			end
		end
	end
	if style == "Flash" then
		e.fast = t + 2.2 * k
	elseif style == "Wall" then
		table.insert(self.walls, { x = e.x + fx * 8, z = e.z + fz * 8, nx = fx, nz = fz, half = 8 * k, team = e.team, till = t + 3 * k })
	elseif style == "Bruiser" then
		e.vx, e.vz = fx * 42, fz * 42
		e.lunge = t + 0.45
		foes(8 * k, function(o, dx, dz)
			self:hit(o, dx, dz, 44, 1.4 * k, e)
		end)
	elseif style == "Cannon" then
		e.armed, e.blast = t + 6 * k, k
	elseif style == "Grappler" then
		if p.carrier or dist(p, e) > 50 * k then
			return false -- nothing to grab: keep the power ready
		end
		self:take(e)
	elseif style == "Magnet" then
		e.magnet = t + 4 * k
	elseif style == "Cyclone" then
		foes(13 * k, function(o, dx, dz)
			self:hit(o, dx, dz, 40, k, e)
		end)
	elseif style == "Phantom" then
		e.phantom = t + 3 * k
	elseif style == "TimeKeeper" then
		foes(36 * k, function(o)
			if o.phantom <= t then
				o.slow = t + 2 * k
			end
		end)
	elseif style == "BlackHole" then
		local hole = { x = clamp(e.x + fx * 15, -70, 70), z = clamp(e.z + fz * 15, -36, 36), team = e.team, till = t + 2.6 * k, size = 24 * k }
		table.insert(self.holes, hole)
		local o = p.carrier
		if o and o.team ~= e.team and not o.goalie and o.phantom <= t and dist(o, hole) < hole.size then
			self:drop(o, 0, 0)
			o.noPick = t + 1.4
		end
	end
	e.powerAt = t + self.cfg.STYLES[style].cooldown * (1 - self.cfg.LEVEL_COOLDOWN * (e.level - 1))
	self.hooks.event("Power", { ent = e, style = style })
	return true
end

-- ---------------------------------------------------------------- the puck
function Sim:movePuck(dt)
	local c, p = self.cfg, self.puck
	local R = c.PUCK_R
	local px, py, pz = p.x, p.y, p.z
	if py > 0.26 or p.vy > 0 then
		p.vy -= c.GRAVITY * dt
	end
	local x, y, z = px + p.vx * dt, py + p.vy * dt, pz + p.vz * dt
	if y < 0.25 then -- the ice
		y = 0.25
		if p.vy < -9 then
			p.vy *= -0.38
		else
			p.vy = 0
		end
	end
	local s = if x > 0 or c.GOALS then 1 else -1
	local u, pu = x * s, px * s
	local m = Sim.mid(c, z) -- from here on z is measured from the middle of the goal
	z -= m
	local gx, half, high, back = c.GOAL_X, c.GOAL_HALF + 0.3, c.GOAL_H, c.GOAL_X + c.GOAL_DEPTH

	if p.inNet then -- caught in the net
		if u > back - R then
			u, p.vx = back - R, p.vx * -0.1
		elseif u < gx + R then
			u, p.vx = gx + R, 0
		end
		if abs(z) > half - R then
			z, p.vz = sign(z) * (half - R), p.vz * -0.15
		end
		if y > high - 0.5 then
			y, p.vy = high - 0.5, 0
		end
		p.x, p.y, p.z = u * s, y, z + m
		return nil
	end

	-- posts and crossbar are real round pipes
	local hitPost = false
	for _, side in { -1, 1 } do
		local dx, dz, d = unit(u - gx, z - side * half)
		if d < c.POST_R + R * 0.7 and y < high + c.POST_R then
			local vu = p.vx * s
			local vn = vu * dx + p.vz * dz
			if vn < 0 then
				vu -= 1.65 * vn * dx
				p.vz -= 1.65 * vn * dz
				p.vx = vu * s
				hitPost = vn < -20
			end
			u, z = gx + dx * (c.POST_R + R * 0.7), side * half + dz * (c.POST_R + R * 0.7)
		end
	end
	if abs(z) < half then
		local dx, dy, d = unit(u - gx, y - high)
		if d < c.POST_R + 0.3 then
			local vu = p.vx * s
			local vn = vu * dx + p.vy * dy
			if vn < 0 then
				vu -= 1.65 * vn * dx
				p.vy -= 1.65 * vn * dy
				p.vx = vu * s
				hitPost = vn < -15
			end
			u, y = gx + dx * (c.POST_R + 0.3), high + dy * (c.POST_R + 0.3)
		end
	end
	if hitPost and not self.dead then
		self.hooks.event("Post", { ent = p.shotBy, bar = y > high - 1 })
		p.shotBy = nil
	end
	x = u * s

	-- over the line?
	if pu < gx and u >= gx then
		if abs(z) < half and y < high then
			p.x, p.y, p.z, p.inNet = x, y, z + m, true
			if not self.dead then
				return if s > 0 then 1 else 2
			end
			return nil
		end
		local e = p.shotBy
		p.shotBy = nil
		if e and abs(z) < 22 and s == dirOf(e.team) and not self.dead then
			self.hooks.event("Miss", { ent = e, over = abs(z) < half })
		end
	elseif u > gx and u < back + R and abs(z) < half + R and y < high then
		-- the outside of the net
		p.shotBy = nil
		if py >= high then
			y, p.vy = high, abs(p.vy) * 0.2
			p.vx += s * 30 * dt -- it rolls off the back
		elseif pu >= back + R then
			u, p.vx = back + R, p.vx * -0.3
		else
			z, p.vz = sign(pz - m) * (half + R), p.vz * -0.3
		end
		x = u * s
	end
	z += m

	for _, w in self.walls do
		if p.lastTeam ~= w.team and y < 8 then
			local a = (px - w.x) * w.nx + (pz - w.z) * w.nz
			local b = (x - w.x) * w.nx + (z - w.z) * w.nz
			local side = (x - w.x) * -w.nz + (z - w.z) * w.nx
			if a * b <= 0 and abs(side) < w.half then
				local vn = p.vx * w.nx + p.vz * w.nz
				p.vx -= 1.5 * vn * w.nx
				p.vz -= 1.5 * vn * w.nz
				x, z = px, pz
				p.shotBy = nil
				self.hooks.event("Bounce", {})
			end
		end
	end
	local nx, nz
	x, z, nx, nz = Sim.boards(c, x, z, R)
	if nx then
		local vn = p.vx * nx + p.vz * nz
		if vn < 0 then
			p.vx -= 1.6 * vn * nx
			p.vz -= 1.6 * vn * nz
			p.shotBy = nil
			if vn < -25 then
				self.hooks.event("Bounce", {})
			end
		end
	end
	p.x, p.y, p.z = x, y, z
	return nil
end

-- ---------------------------------------------------------------- hitboxes
-- Round shapes that sit where the model is: { name, side, up, ahead, side, up, ahead, radius }
-- (two ends of a pill, measured from the middle of the player, ahead = the way they look)
local SKATER = {
	{ "Body", 0, 2.5, 0, 0, 3.7, 0.5, 1 },
	{ "Head", 0, 5.65, 0.1, 0, 5.1, 0.95, 0.68 },
	{ "Leg", -0.85, 0.45, 0.3, -0.6, 1.9, 0.1, 0.5 },
	{ "Leg", 0.85, 0.45, 0.3, 0.6, 1.9, 0.1, 0.5 },
}
local STICK = { "Stick", 1.35, 0.3, 2.1, 0.55, 0.3, 3.5, 0.3 } -- the whole blade, also a little sweep to the sides
function Sim.stick()
	return STICK
end
function Sim.shapes(c, e, t, p)
	if not e.goalie then
		return SKATER
	end
	local low = e.down > t
	local h = if low then -0.85 elseif e.glove > t then -0.23 else -0.35 -- a goalie bends its knees
	local cs, cu, ca = -1.9, 2.4, 1.45 -- the glove rests here
	if e.glove > t then -- and goes up to the puck
		local side = (p.z - e.z) * math.cos(e.a) - (p.x - e.x) * math.sin(e.a)
		cs, cu, ca = clamp(side, -2.6, 2), clamp(p.y, 1.5, 5.4), 1.8
	end
	local list = {
		{ "Body", 0, 2.3 + h, 0.1, 0, 3.6 + h, 0.5, 1 },
		{ "Head", 0, 4.85 + h, 0.95, 0, 4.85 + h, 0.95, 0.66 },
		{ "Blocker", 1.5, 2.3 + h, 1.5, 1.5, 3.3 + h, 1.5, 0.55 },
		{ "Glove", cs, cu, ca, cs, cu, ca, 0.75 },
		{ "Stick", 0.44, 0.35, 2.28, -0.85, 0.35, 3.2, 0.25 },
	}
	for _, s in { -1, 1 } do
		if low then
			table.insert(list, { "Pad", s * 0.75, 0.55, 0.9, s * 2.75, 0.5, 0, 0.55 })
		else
			table.insert(list, { "Pad", s * 1.2, 0.45, 0.85, s * 1.25, 1.5, 1.3, 0.55 })
		end
	end
	return list
end
-- How far the puck is from the outside of a shape (below 0 = inside), and the way out
function Sim.gap(e, s, x, y, z)
	local fx, fz = math.cos(e.a), math.sin(e.a)
	local dx, dz = x - e.x, z - e.z
	local side, ahead = dz * fx - dx * fz, dx * fx + dz * fz
	local bs, bu, ba = s[5] - s[2], s[6] - s[3], s[7] - s[4]
	local long = bs * bs + bu * bu + ba * ba
	local k = if long > 0 then clamp(((side - s[2]) * bs + (y - s[3]) * bu + (ahead - s[4]) * ba) / long, 0, 1) else 0
	local ds, du, da = side - s[2] - bs * k, y - s[3] - bu * k, ahead - s[4] - ba * k
	return sqrt(ds * ds + du * du + da * da) - s[8], da * fx - ds * fz, da * fz + ds * fx, ahead
end
-- The shape of this player that the puck touches, or nil
function Sim:touch(e, more)
	local p = self.puck
	if dist(e, p) > 5.5 then
		return nil
	end
	local best, gap, nx, nz = nil, self.cfg.PUCK_TOUCH + (more or 0), 0, 0
	for _, s in Sim.shapes(self.cfg, e, self.time, p) do
		local g, x, z = Sim.gap(e, s, p.x, p.y, p.z)
		if g < gap then
			best, gap, nx, nz = s, g, x, z
		end
	end
	return best, nx, nz
end

function Sim:stepPuck(dt)
	local c, p, t, r = self.cfg, self.puck, self.time, self.random
	local e = p.carrier
	if e then
		if e.flick and t - e.flick >= c.FLICK_SNAP then -- snap!
			local began = e.flick
			self:drop(e, e.vx, e.vz, c.FLICK_UP)
			p.flick, p.began, p.lastTeam, p.lastHit = e, began, e.team, e
			e.noPick = began + c.FLICK_SNAP + c.FLICK_AIR
			Sim.flickDash(c, e)
			return nil
		end
		local x, z = Sim.blade(e, math.sin(t * 7) * 0.3)
		if e.flick then
			local _
			x, _, z = Sim.flickSpot(c, e, t - e.flick)
		end
		local k = 1 - exp(-26 * dt) -- the puck follows the stick softly
		x, z = p.x + (x - p.x) * k + e.vx * dt * (1 - k), p.z + (z - p.z) * k + e.vz * dt * (1 - k)
		x, z = Sim.goalBox(c, x, z, c.PUCK_R)
		p.x, p.z = Sim.boards(c, x, z, c.PUCK_R)
		p.y = 0.25
		if not e.goalie and e.phantom <= t then
			for _, o in self.list do
				if o.team ~= e.team and o.stun <= t then
					if o.goalie and self:touch(o, 0.4) and r() < dt * 5 then -- skating into the goalie is a bad idea
						e.noPick = t + 1
						e.charging, e.windup = nil, nil
						self:take(o)
						self.hooks.event("Save", { ent = o })
						return nil
					elseif not o.goalie and o.magnet > t and o.noPick <= t and dist(o, p) < 9 then
						e.noPick = t + 1
						e.charging, e.windup = nil, nil
						self:take(o)
						return nil
					end
				end
			end
		end
		return nil
	end

	local who = p.flick
	if who then -- the puck flies in front of the one who flicked it, also in a turn
		local x, _, z = Sim.flickSpot(c, who, t - p.began)
		local dx, dz, d = unit(x - p.x, z - p.z)
		if p.inNet or self.dead or who.stun > t or d > 6 or t >= who.noPick then
			p.flick = nil
			p.vx, p.vz = who.vx, who.vz
		else
			local v = min(d / dt, 85)
			p.vx, p.vz = dx * v, dz * v
		end
	end
	for _, h in self.holes do
		local dx, dz, d = unit(h.x - p.x, h.z - p.z)
		if d < 32 then
			local k = exp(-3 * dt)
			p.vx, p.vz = p.vx * k + dx * 150 * dt, p.vz * k + dz * 150 * dt
		end
	end
	if not self.dead then
		for _, o in self.list do
			if o.magnet > t and o.noPick <= t and o.stun <= t and dist(o, p) < 30 then
				local dx, dz = unit(o.x - p.x, o.z - p.z)
				local k = exp(-4 * dt)
				p.vx, p.vz = p.vx * k + dx * 300 * dt, p.vz * k + dz * 300 * dt
			end
		end
	end
	if p.y < 0.3 then
		local f = exp(-(if p.inNet then 4 else 0.45) * dt)
		p.vx *= f
		p.vz *= f
	end
	local speed = sqrt(p.vx * p.vx + p.vy * p.vy + p.vz * p.vz)
	local n = max(1, math.ceil(speed * dt / 0.5))
	for _ = 1, n do
		local goal = self:movePuck(dt / n)
		if goal then
			return goal
		end
		if self.dead then
			continue
		end
		speed = sqrt(p.vx * p.vx + p.vz * p.vz)
		local best, bestD = nil, nil
		for _, o in self.list do
			if o.stun > t then
				continue
			end
			local d = dist(o, p)
			if o.goalie then
				if o.noPick <= t and self:touch(o) then
					local shot = p.shotBy ~= nil and p.lastTeam ~= o.team
					if speed > 85 and p.y < 2.5 and r() < 0.55 then -- too hard to hold: a rebound
						local out = -sign(o.x)
						p.vx, p.vz, p.vy = out * (16 + r() * 16), (if p.z > o.z then 1 else -1) * (18 + r() * 16), 6
						o.noPick, p.shotBy, p.cannon = t + 0.5, nil, nil
						self.hooks.event("Save", { ent = o, rebound = true })
						break
					end
					self:take(o)
					if shot then
						self.hooks.event("Save", { ent = o })
					end
					return nil
				end
			elseif p.cannon and p.cannon ~= o.team and d < 4 and p.y < 5 then
				local dx, dz = unit(p.vx, p.vz)
				self:hit(o, dx, dz, 42, 1.2, p.lastHit)
			elseif o.noPick <= t or o.dummy then
				local reach, _, _, ahead = Sim.gap(o, STICK, p.x, min(p.y, 0.3), p.z)
				if ahead > -0.4 then -- or the skates, but never behind your back
					reach = min(reach, d - 0.3)
				end
				local rising = p.flick ~= nil and t - p.began < c.FLICK_SNAP + c.FLICK_AIR * 0.5 -- a flick goes over the sticks
				if p.y < 1.6 and not rising and not o.dummy and ((p.to == o and reach < c.STICK_PASS) or (reach < (if p.to and p.to.team ~= o.team then c.STICK_STEAL else c.STICK_CATCH) and speed < c.CATCH_SPEED)) then
					if not bestD or reach < bestD then
						best, bestD = o, reach
					end
				elseif d < 3 and speed > 20 and o ~= p.lastHit then -- blocked by a body, a leg or a helmet
					local part, dx, dz = self:touch(o)
					dx, dz = unit(dx or 0, dz or 0)
					local vn = p.vx * dx + p.vz * dz
					if part and vn < 0 then
						p.vx, p.vz = (p.vx - 1.3 * vn * dx) * 0.5, (p.vz - 1.3 * vn * dz) * 0.5
						p.shotBy, p.to, p.flick = nil, nil, nil
						self.hooks.event("Block", { ent = o })
					end
				end
			end
		end
		if best then
			if p.lastTeam ~= best.team then
				self.heat = max(1, self.heat - 0.03)
			end
			self:take(best)
			return nil
		end
	end
	return nil
end

-- ---------------------------------------------------------------- goalies
function Sim:thinkGoalie(e)
	local c, p, t = self.cfg, self.puck, self.time
	local dir = dirOf(e.team)
	local home = -dir * (c.GOAL_X - 2.6)
	-- stand on the line between the puck and the middle of the goal
	local out = max(6, abs(p.x + dir * c.GOAL_X))
	local gz = e.gz or 0 -- the middle of its goal
	local z = gz + clamp((p.z - gz) / out * 4.5, -4.3, 4.3)
	if p.shotBy and p.shotBy.team ~= e.team and p.vx * dir < -20 then
		if e.react and t > e.react then
			local left = (home - p.x) / p.vx
			if left > 0 and left < 1.5 and abs(p.z + p.vz * left - gz) < (if e.gz then 9 else 99) then -- not a shot at the goal next to it
				z = gz + clamp(p.z + p.vz * left - gz, -5.4, 5.4) + (e.guess or 0)
				local y = p.y + p.vy * left - c.GRAVITY * left * left / 2
				if left < 0.45 then
					if y < 1.9 then
						e.down = t + 0.5
					else
						e.glove = t + 0.4
					end
				end
			end
		else
			z = e.z -- has not seen it yet
		end
	else
		e.react = nil
	end
	local dz = z - e.z
	if e.react and t > e.react and abs(dz) > 1 then -- throws itself at the puck
		e.vz = clamp(e.vz + sign(dz) * c.GOALIE_DIVE * 8 / 60, -c.GOALIE_DIVE, c.GOALIE_DIVE)
	end
	e.mx, e.mz = clamp((home - e.x) / 2, -1, 1), clamp(dz / 1.2, -1, 1)
	e.face = math.atan2(clamp(p.z - e.z, -abs(p.x - e.x), abs(p.x - e.x)) * 0.7, dir * max(abs(p.x - e.x), 1))
	if p.carrier == e then
		e.mz = 0
		if t - e.heldAt > 1.1 then
			local mate, score = self:bestMate(e, dir, 0)
			if mate and score > 6 then
				self:pass(e.id, dir, 0, mate)
			elseif t - e.heldAt > 1.8 then -- nobody is free: lift it out along the boards
				local side = if self.random() < 0.5 then 1 else -1
				self:drop(e, dir * 44, side * 30, 20)
				e.noPick = t + 1
				self.hooks.event("Pass", { ent = e })
			end
		end
	end
end

-- ---------------------------------------------------------------- bots
-- Every team has a plan: ONE goes for the puck, the others keep their places.
function Sim:plan(team)
	local plan, p, t = self.team[team], self.puck, self.time
	if t < plan.think then
		return plan
	end
	plan.think = t + 0.2
	local carrier = p.carrier or p.flick
	local mine = carrier ~= nil and carrier.team == team
	local goalX = -dirOf(team) * self.cfg.GOAL_X
	plan.mode = if mine then "attack" elseif carrier then "defend" else "loose"
	-- who goes for the puck
	local best, bestD = nil, nil
	if not (carrier and carrier.goalie) and not mine then
		local x, z = p.x + p.vx * 0.5, p.z + p.vz * 0.5
		x, z = Sim.boards(self.cfg, x, z, 1)
		for _, e in self.list do
			if e.team == team and not e.goalie and e.stun <= t + 0.2 then
				local d = sqrt((e.x - x) ^ 2 + (e.z - z) ^ 2)
				if carrier and (e.x - carrier.x) * sign(goalX - carrier.x) < -2 then
					d += 10 -- it is better to come from our own side
				end
				if e == p.to then
					d -= 25
				end
				if e == plan.chaser then
					d -= 7 -- do not change your mind all the time
				end
				if not e.bot and d > 14 then
					d += 40 -- a real player far away may be doing something else
				end
				if not bestD or d < bestD then
					best, bestD = e, d
				end
			end
		end
	end
	plan.chaser = best
	-- the other bots share two places; the nearest takes each place
	local rest = {}
	for _, e in self.list do
		if e.team == team and e.bot and not e.goalie and e ~= best and e ~= carrier then
			table.insert(rest, e)
		end
	end
	local dir = dirOf(team)
	local u, side = p.x * dir, if p.z > 4 then 1 elseif p.z < -4 then -1 else plan.side or 1
	plan.side = side
	local spots
	if plan.mode == "attack" then
		spots = { { clamp(u + 15, -45, 60), -side * 19 }, { clamp(u - 15, -62, 40), side * 7 } }
		if carrier.goalie then
			spots = { { -38, 22 }, { -38, -22 }, { -10, 0 } }
		end
	elseif plan.mode == "defend" then
		local danger, worst = nil, nil
		for _, o in self.list do
			if o.team ~= team and not o.goalie and o ~= carrier then
				local d = abs(o.x - goalX) + abs(o.z)
				if not worst or d < worst then
					danger, worst = o, d
				end
			end
		end
		spots = { { -80 + (u + 80) * 0.42, p.z * 0.4 } }
		if carrier.goalie then
			spots = { { 20, 14 }, { 5, -14 }, { -25, 0 } }
		elseif danger then
			local dx, dz = unit(goalX - danger.x, -danger.z)
			table.insert(spots, { (danger.x + dx * 6) * dir, danger.z + dz * 6 })
		end
	else
		spots = { { clamp(u - 18, -68, 50), p.z * 0.35 }, { clamp(u + 8, -55, 55), -side * 17 } }
	end
	table.insert(spots, { clamp(u - 30, -68, 20), -side * 8 })
	-- try both ways of sharing and keep the shorter one
	local function cost(a, b)
		local n = 0
		for i, e in rest do
			local spot = spots[if i == 1 then a elseif i == 2 then b else 3]
			n += sqrt((e.x - spot[1] * dir) ^ 2 + (e.z - spot[2]) ^ 2) - (if e.spot == (if i == 1 then a elseif i == 2 then b else 3) then 8 else 0)
		end
		return n
	end
	local a, b = 1, 2
	if cost(2, 1) < cost(1, 2) then
		a, b = 2, 1
	end
	for i, e in rest do
		e.spot = if i == 1 then a elseif i == 2 then b else 3
		e.spotX, e.spotZ = spots[e.spot][1] * dir, spots[e.spot][2]
	end
	return plan
end

-- Skate to a place, around the goals and around other players
function Sim:goTo(e, x, z, close)
	local c = self.cfg
	local gx = c.GOAL_X + c.GOAL_DEPTH / 2
	for _, s in { -1, 1 } do -- a goal in the way?
		local u0, u1 = e.x * s, x * s
		if max(u0, u1) > c.GOAL_X - 2 and abs(z) < 30 then
			local behind0, behind1 = u0 > c.GOAL_X + 1, u1 > c.GOAL_X + 1
			if behind0 ~= behind1 and abs(e.z) < 11 then
				local side = if abs(e.z) > 2 then sign(e.z) else sign(z + 0.01)
				x, z = gx * s, side * 11.5
				if abs(e.z) > 9.5 then
					x = if behind0 then (c.GOAL_X - 8) * s else (c.GOAL_X + 11) * s
				end
			end
		end
	end
	local dx, dz, d = unit(x - e.x, z - e.z)
	local stop = if e.still then 4 else 1.5 -- once you are there, stand still
	if not close and d < stop then
		e.still = true
		e.mx, e.mz = 0, 0
	else
		e.still = false
		local k = if close then 1 else clamp(d / 9, 0.25, 1)
		e.mx, e.mz = dx * k, dz * k
	end
	for _, o in self.list do -- keep some space
		if o ~= e and o ~= self.puck.carrier then
			local ox, oz, od = unit(e.x - o.x, e.z - o.z)
			local room = if o.team == e.team then 9 else 5.5
			if od < room and not (close and o.team ~= e.team) then
				local k = (1 - od / room) * 0.9
				e.mx += ox * k
				e.mz += oz * k
			end
		end
	end
	local m = sqrt(e.mx * e.mx + e.mz * e.mz)
	if m > 1 then
		e.mx, e.mz = e.mx / m, e.mz / m
	elseif m < 0.16 then
		e.mx, e.mz = 0, 0
	end
	-- standing or moving slowly: watch the puck
	e.face = if m < 0.45 then math.atan2(self.puck.z - e.z, self.puck.x - e.x) else nil
end

-- With the puck: look around and pick the best direction
function Sim:carry(e, foe, foeD)
	local c, t, r, p = self.cfg, self.time, self.random, self.puck
	local dir = dirOf(e.team)
	local u = e.x * dir
	e.face = nil
	if t >= e.think then
		e.think = t + 0.13
		local tx, tz = 64, (e.lane == 0 and 5 or e.lane * 9)
		if u > 58 then
			tx, tz = 50, 0 -- too deep: come back to the middle
		end
		local gx, gz = unit(tx - u, tz - e.z)
		local best, bestScore = 0, -99
		for i = 0, 15 do
			local a = i / 16 * 2 * math.pi
			local dx, dz = math.cos(a), math.sin(a)
			local score = (dx * gx + dz * gz) * 1.3
			if e.want then
				score += (dx * math.cos(e.want) + dz * math.sin(e.want)) * 0.5
			end
			for _, o in self.list do
				if o.team ~= e.team and o.stun <= t then
					local ox, oz, od = unit((o.x + o.vx * 0.25) * dir - u, o.z + o.vz * 0.25 - e.z)
					if od < 20 then
						score -= max(0, ox * dx + oz * dz) * (1 - od / 20) * 3.2
					end
				end
			end
			local nx, nz = u + dx * 9, e.z + dz * 9
			local _, _, wall = Sim.boards(c, nx, nz, 4)
			local _, _, net = Sim.goalBox(c, nx, nz, 4)
			if wall then
				score -= 1.2
			end
			if net then
				score -= 2
			end
			if score > bestScore then
				best, bestScore = a, score
			end
		end
		e.want = best
	end
	e.mx, e.mz = math.cos(e.want) * dir, math.sin(e.want)

	local front = c.GOAL_X - u
	if e.windup then
		e.face = math.atan2(e.aimZ - e.z, dir * front)
		if t >= e.windup then
			e.miss = if r() < 0.3 then (if r() < 0.5 then -1 else 1) * r() * 3.5 else 0
			self:shoot(e.id, dir * c.GOAL_X - p.x, e.aimZ - p.z, e.power, e.lift)
			e.windup = nil
		end
		return
	end
	local held = t - e.heldAt
	local pressed = foe ~= nil and foeD < 10 and ((foe.x - e.x) * dir > -3 or foeD < 5)
	-- a friend who shouts for the puck gets it
	for _, o in self.list do
		if o.team == e.team and o ~= e and o.call > t and held > 0.25 and self:open(e.team, e.x, e.z, o.x, o.z, 3) > 0.5 then
			o.call = 0
			self:pass(e.id, 0, 0, o)
			return
		end
	end
	if front > 7 and front < 46 and abs(e.z) < 8 + front * 0.6 and held > 0.55 then
		local lane = self:open(e.team, e.x, e.z, dir * c.GOAL_X, 0, 3)
		local hurry = if front < 28 then 4.5 else 1.8
		if r() < 1 / 60 * hurry * (0.35 + 0.65 * min(lane, 1)) * (if pressed then 1.5 else 1) then
			e.windup = t + 0.3 + r() * 0.15
			e.aimZ = (if r() < 0.5 then -1 else 1) * (2.5 + r() * 3)
			e.lift = front > 11 and front < 32 and r() < (if lane < 1 then 0.6 else 0.35)
			e.power = 0.35 + r() * 0.6
			return
		end
	end
	if held > 0.5 and (pressed or held > 2.4) and r() < 1 / 60 * (if pressed then 2.6 else 1) then
		local mate, score = self:bestMate(e, dir, 0)
		if mate and score > (if pressed then 2 else 12) and self:open(e.team, e.x, e.z, mate.x + mate.vx * 0.4, mate.z + mate.vz * 0.4, 5) >= 0.9 then
			self:pass(e.id, dir, 0, mate)
			return
		end
	end
	if pressed and foeD < 9 and held > 0.3 and r() < 1 / 60 * 0.9 then
		local fx, fz = math.cos(e.a), math.sin(e.a)
		local _, _, wall = Sim.boards(c, e.x + fx * 16, e.z + fz * 16, 2)
		if not wall and self:open(e.team, e.x, e.z, e.x + fx * 14, e.z + fz * 14, 2.6) >= 1 then -- there is room
			self:flick(e.id)
		end
	end
end

function Sim:thinkBot(e, dt)
	local c, p, r, t = self.cfg, self.puck, self.random, self.time
	local dir = dirOf(e.team)
	local plan = self:plan(e.team)
	local carrier = p.carrier or p.flick
	local foe, foeD = nil, 1e9
	for _, o in self.list do
		if o.team ~= e.team and not o.goalie and o.stun <= t then
			local d = dist(o, e)
			if d < foeD then
				foe, foeD = o, d
			end
		end
	end
	if p.flick == e or (carrier == e and e.flick) then
		e.mx, e.mz, e.face = math.cos(e.a), math.sin(e.a), nil -- straight on, after the puck
		return
	elseif carrier == e then
		self:carry(e, foe, foeD)
	elseif plan.chaser == e then
		if carrier then
			-- skate to the goal side of the carrier, then close in
			local d = dist(e, carrier)
			local gx, gz = unit(-dir * c.GOAL_X - carrier.x, -carrier.z)
			local ahead = clamp(d * 0.035, 0, 0.7)
			local gap = if d > 12 then 5 else 1
			self:goTo(e, carrier.x + carrier.vx * ahead + gx * gap, carrier.z + carrier.vz * ahead + gz * gap, true)
			e.near = if d < 6.5 then e.near + dt else 0
			-- one tackle per team now and then, so there is time to play
			if e.near > 0.5 and t > (plan.tackleAt or 0) and carrier.dodge <= t and r() < dt * 1.3 then
				e.a = math.atan2(carrier.z - e.z, carrier.x - e.x)
				if self:check(e.id) then
					plan.tackleAt = t + c.BOT_TACKLE_WAIT * (0.7 + r() * 0.6)
				end
			end
		else
			local look = clamp(dist(e, p) / 40, 0, 0.6)
			local x, z = Sim.boards(c, p.x + p.vx * look, p.z + p.vz * look, 1)
			self:goTo(e, x, z, true)
		end
	elseif e.spotX then
		self:goTo(e, e.spotX, e.spotZ, false)
	end
	if e.powerAt <= t and r() < dt * 0.15 then
		local s, near = e.style, foeD < 10
		local d = dist(e, p)
		local chaser = plan.chaser == e
		local use = if s == "Flash" then carrier == e or (chaser and d > 15)
			elseif s == "Wall" then carrier ~= nil and carrier.team ~= e.team and d < 30 and (p.x - e.x) * dir > 4
			elseif s == "Cannon" then carrier == e and c.GOAL_X - e.x * dir < 55
			elseif s == "Grappler" then carrier == nil and d < 45 and d > 12
			elseif s == "Magnet" then carrier ~= e and d < 24
			elseif s == "Phantom" then carrier == e and near
			elseif s == "TimeKeeper" then foeD < 25
			elseif s == "BlackHole" then carrier ~= e and d < 26
			else near and (carrier == e or chaser)
		if use then
			if s == "Wall" or s == "BlackHole" then
				e.a = math.atan2(p.z - e.z, p.x - e.x)
			end
			self:power(e.id)
		end
	end
end

-- After a goal: the scorer glides away with arms up, friends come to hug
function Sim:celebrate(e)
	local s = self.scorer
	e.face = nil
	if e.goalie then
		e.mx, e.mz = 0, 0
	elseif s and s.team == self.winner then
		local cx, cz = unit(-s.x, -s.z) -- from the scorer to the middle of the rink: the camera is there
		if e == s then
			e.mx, e.mz = cx * 0.35, cz * 0.35
			e.face = math.atan2(cz, cx)
		elseif e.team == s.team then -- friends stand on both sides and look the same way
			local side = if (e.x - s.x) * -cz + (e.z - s.z) * cx > 0 then 1 else -1
			for _, o in self.list do
				if o ~= e and o ~= s and o.team == e.team and not o.goalie and o.id < e.id and o.side == side then
					side = -side
				end
			end
			e.side = side
			local x, z = s.x - cz * side * 5 - cx * 2, s.z + cx * side * 5 - cz * 2
			local dx, dz, d = unit(x - e.x, z - e.z)
			local k = clamp(d / 6, 0, 1)
			e.mx, e.mz = dx * k, dz * k
			if d < 4 then
				e.face = math.atan2(cz, cx)
			end
		else -- the others leave, out of the picture
			local dx, dz, d = unit(e.x - (s.x + cx * 7), e.z - (s.z + cz * 7))
			if d < 20 then
				e.mx, e.mz = dx, dz
			else
				e.mx, e.mz = 0, 0
			end
		end
	else
		e.mx, e.mz = -dirOf(e.team) * 0.3, 0
	end
end

-- ---------------------------------------------------------------- every step
-- Call it 60 times a second. Returns 1 or 2 when that team scores.
function Sim:step(dt)
	self.time += dt
	local t, p, c = self.time, self.puck, self.cfg
	if self.frozen then
		for _, e in self.list do
			if e.bot then
				e.mx, e.mz = 0, 0
			end
			e.vx, e.vz = 0, 0
		end
		return nil
	end
	for _, list in { self.walls, self.holes } do
		for i = #list, 1, -1 do
			if list[i].till <= t then
				table.remove(list, i)
			end
		end
	end
	for _, h in self.holes do
		for _, o in self.list do
			if o.team ~= h.team and not o.goalie and o.phantom <= t and dist(o, h) < h.size then
				o.slow = max(o.slow, t + 0.1)
			end
		end
	end
	for _, e in self.list do
		if e.bot then
			if e.stun > t then
				e.mx, e.mz = 0, 0
			elseif self.dead then
				self:celebrate(e)
			elseif e.goalie then
				self:thinkGoalie(e)
			else
				self:thinkBot(e, dt)
			end
		end
		Sim.skate(c, e, e.mx, e.mz, Sim.topSpeed(c, self:stateOf(e)) * (if self.dead and e.bot then 0.7 else 1), e.face, dt)
	end
	-- solid bodies
	for _ = 1, 2 do
		for i, a in self.list do
			for j = i + 1, #self.list do
				local b = self.list[j]
				if a.phantom <= t and b.phantom <= t then
					Sim.bump(a, b, 2 * c.BODY_R, if a.goalie then 0 elseif b.goalie then 1 else 0.5)
				end
			end
		end
		for _, e in self.list do
			if not e.goalie then
				Sim.solid(c, e)
			end
		end
	end
	for _, e in self.list do
		if e.goalie then -- goalies stay in front of their goal
			local s = -dirOf(e.team)
			e.x, e.z = s * clamp(e.x * s, c.GOAL_X - 6, c.GOAL_X - 2), clamp(e.z - (e.gz or 0), -5.5, 5.5) + (e.gz or 0)
		end
		if e.lunge then
			if e.lunge < t or e.stun > t then
				e.lunge = nil
			elseif not self.dead then
				local fx, fz = math.cos(e.a), math.sin(e.a)
				for _, o in self.list do
					local dx, dz, d = unit(o.x - e.x, o.z - e.z)
					if o.team ~= e.team and not o.goalie and d < c.CHECK_REACH and dx * fx + dz * fz > 0.35 then
						if o.dodge > t then
							e.lunge = nil
							self:hit(e, fx, fz, 24, 0.9)
							self.hooks.event("Fooled", { ent = o, foe = e })
							break
						elseif self:hit(o, dx, dz, 30, c.FALL_TIME, e) then
							e.lunge = nil
							e.vx *= 0.3
							e.vz *= 0.3
							break
						end
					end
				end
			end
		end
	end
	local goal = self:stepPuck(dt)
	if goal then
		self.dead, self.winner, self.scorer = true, goal, p.lastHit
	end
	return goal
end

return Sim
