-- The hockey rules: puck, shots, checks, powers, bots and goalies.
-- Uses only plain numbers, so it can be tested outside Roblox.
-- Team 1 (red) attacks toward +X, team 2 (blue) toward -X.
local Sim = {}
Sim.__index = Sim

local PUCK_R = 1.2
local sqrt, abs, exp, clamp = math.sqrt, math.abs, math.exp, math.clamp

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

-- hooks.event(name, data) is called when something happens; hooks.impulse(ent, vx, vz) pushes a player
function Sim.new(config, hooks, random)
	return setmetatable({
		cfg = config, hooks = hooks, random = random, time = 0, frozen = true,
		ents = {}, walls = {}, holes = {}, heat = 1,
		puck = { x = 0, z = 0, vx = 0, vz = 0, carrier = nil, lastTeam = 0, lastHit = nil, cannon = nil },
	}, Sim)
end

function Sim:add(id, team, props)
	local e = {
		id = id, team = team, x = 0, z = 0, fx = if team == 1 then 1 else -1, fz = 0, mx = 0, mz = 0,
		style = "Flash", bot = false, goalie = false, lane = 0, absent = false,
		stun = 0, fast = 0, phantom = 0, magnet = 0, slow = 0, armed = 0, noPick = 0, checkAt = 0, dribbleAt = 0, dodge = 0, powerAt = 0, shotAt = 0, heldAt = 0,
	}
	for k, v in props or {} do
		e[k] = v
	end
	self.ents[id] = e
	return e
end

function Sim:remove(id)
	local e = self.ents[id]
	if e and self.puck.carrier == e then
		self:drop(e, 0, 0)
	end
	self.ents[id] = nil
end

function Sim:reset()
	local p = self.puck
	p.x, p.z, p.vx, p.vz, p.carrier, p.lastTeam, p.lastHit, p.cannon = 0, 0, 0, 0, nil, 0, nil, nil
	p.shotBy = nil
	-- a small random slide makes the face-off fair
	p.vx, p.vz = (self.random() - 0.5) * 24, (self.random() - 0.5) * 12
	self.heat = 1
	table.clear(self.walls)
	table.clear(self.holes)
	for _, e in self.ents do
		e.stun, e.fast, e.phantom, e.magnet, e.slow, e.armed, e.noPick, e.dodge = 0, 0, 0, 0, 0, 0, 0, 0
		e.charging = nil
	end
end

function Sim:speedOf(e)
	local c, t = self.cfg, self.time
	if self.frozen or e.stun > t then
		return 0
	end
	if e.goalie then
		return c.GOALIE_SPEED
	end
	local s = if e.charging then c.CHARGE_SPEED elseif self.puck.carrier == e then c.CARRY_SPEED else c.SPEED
	if e.bot then
		s *= 0.9
	end
	if e.fast > t then
		s *= 1.7
	end
	if e.phantom > t then
		s *= 1.25
	end
	if e.slow > t then
		s *= 0.35
	end
	return s
end

function Sim:canAct(e)
	return e and not e.absent and not self.frozen and e.stun <= self.time
end

function Sim:take(e)
	local p = self.puck
	p.carrier, p.vx, p.vz, p.cannon = e, 0, 0, nil
	p.lastTeam, p.lastHit, p.shotBy = e.team, e, nil
	e.heldAt = self.time
	self.hooks.event("Take", { ent = e })
end

function Sim:drop(e, vx, vz)
	local p = self.puck
	p.carrier, p.vx, p.vz, p.shotBy = nil, vx, vz, nil
	e.noPick = self.time + 0.45
	e.charging = nil
end

function Sim:hit(e, dx, dz, force, stun, by)
	if e.goalie or e.phantom > self.time or e.stun > self.time then
		return false
	end
	e.stun = self.time + stun
	e.charging = nil
	if self.puck.carrier == e then
		self:drop(e, dx * 30, dz * 30)
		e.noPick = e.stun + 0.2
	end
	self.hooks.impulse(e, dx * force, dz * force)
	self.hooks.event("Hit", { ent = e, by = by })
	return true
end

function Sim:canStrike(e)
	local p = self.puck
	return p.carrier == e or (p.carrier == nil and e.noPick <= self.time and dist(p, e) < 8.5)
end

-- Works with the puck on your stick, or as a one-timer when a loose puck is close
function Sim:shoot(id, ax, az, charge)
	local e = self.ents[id]
	if not self:canAct(e) or e.shotAt > self.time then
		return false
	end
	e.charging = nil
	ax, az = unit(ax, az)
	if (ax == 0 and az == 0) or not self:canStrike(e) then
		return false
	end
	local c, p = self.cfg, self.puck
	local oneTimer = p.carrier ~= e
	local cannon = e.armed > self.time
	charge = clamp(charge, 0, 1)
	if oneTimer then
		charge = math.max(charge, 0.6)
	end
	self.heat = math.min(c.HEAT_MAX, self.heat + c.HEAT_STEP * (if oneTimer then 2 else 1))
	local v = (c.SHOT_MIN + (c.SHOT_MAX - c.SHOT_MIN) * charge) * self.heat * (if cannon then 1.35 else 1)
	self:drop(e, ax * v, az * v)
	e.shotAt, e.armed = self.time + 0.35, 0
	p.lastTeam, p.lastHit = e.team, e
	p.cannon = if cannon then e.team else nil
	p.shotBy = e
	self.hooks.event(if oneTimer then "OneTimer" else "Shot", { ent = e, speed = v, cannon = cannon })
	return true
end

function Sim:pass(id)
	local e = self.ents[id]
	local p = self.puck
	if not self:canAct(e) or p.carrier ~= e then
		return false
	end
	local best, bestScore
	for _, o in self.ents do
		if o ~= e and o.team == e.team and not o.goalie and not o.absent then
			local dx, dz, d = unit(o.x - e.x, o.z - e.z)
			local score = (dx * e.fx + dz * e.fz) * 25 - d * 0.4
			for _, q in self.ents do -- avoid passing straight into an opponent
				if q.team ~= e.team then
					local along = (q.x - e.x) * dx + (q.z - e.z) * dz
					if along > 0 and along < d and abs((q.x - e.x) * dz - (q.z - e.z) * dx) < 4 then
						score -= 20
					end
				end
			end
			if not bestScore or score > bestScore then
				best, bestScore = o, score
			end
		end
	end
	local dx, dz = e.fx, e.fz
	local v = self.cfg.PASS_SPEED
	if best then
		-- lead the receiver a little
		local t = dist(e, best) / v
		local s = self:speedOf(best) * 0.7
		dx, dz = unit(best.x + best.mx * s * t - p.x, best.z + best.mz * s * t - p.z)
	end
	self:drop(e, dx * v, dz * v)
	self.hooks.event("Pass", { ent = e })
	return true
end

function Sim:check(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.checkAt > self.time or self.puck.carrier == e then
		return false
	end
	e.checkAt = self.time + self.cfg.CHECK_WAIT
	self.hooks.impulse(e, e.fx * 48, e.fz * 48)
	self.hooks.event("Check", { ent = e })
	e.lunge = self.time + 0.25
	return true
end

-- A quick sidestep with the puck. A check that comes during it misses, and the checker slips.
function Sim:dribble(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.dribbleAt > self.time or self.puck.carrier ~= e then
		return false
	end
	local sx, sz = -e.fz, e.fx
	local foe, foeD = nil, 16
	for _, o in self.ents do
		if o.team ~= e.team and not o.goalie and not o.absent and dist(o, e) < foeD then
			foe, foeD = o, dist(o, e)
		end
	end
	local side = if self.random() < 0.5 then 1 else -1
	if foe then -- away from the nearest opponent
		side = if (foe.x - e.x) * sx + (foe.z - e.z) * sz > 0 then -1 else 1
	end
	local _, _, wall = self:inside(e.x + sx * side * 7, e.z + sz * side * 7, 2)
	if wall then -- not into the boards
		side = -side
	end
	e.dribbleAt, e.dodge = self.time + self.cfg.DRIBBLE_WAIT, self.time + self.cfg.DRIBBLE_SAFE
	self.hooks.impulse(e, sx * side * 62 + e.fx * 32, sz * side * 62 + e.fz * 32)
	self.hooks.event("Dribble", { ent = e })
	return true
end

function Sim:power(id)
	local e = self.ents[id]
	if not self:canAct(e) or e.powerAt > self.time then
		return false
	end
	local t, p, style = self.time, self.puck, e.style
	local function foes(radius, f)
		for _, o in self.ents do
			if o.team ~= e.team and not o.goalie and not o.absent and dist(o, e) < radius then
				local dx, dz = unit(o.x - e.x, o.z - e.z)
				if dx == 0 and dz == 0 then
					dx, dz = e.fx, e.fz
				end
				f(o, dx, dz)
			end
		end
	end
	if style == "Flash" then
		e.fast = t + 2.5
	elseif style == "Wall" then
		table.insert(self.walls, { x = e.x + e.fx * 8, z = e.z + e.fz * 8, nx = e.fx, nz = e.fz, half = 8, team = e.team, till = t + 3 })
	elseif style == "Bruiser" then
		self.hooks.impulse(e, e.fx * 60, e.fz * 60)
		foes(12, function(o, dx, dz)
			self:hit(o, dx, dz, 75, 1.5, e)
		end)
	elseif style == "Cannon" then
		e.armed = t + 6
	elseif style == "Grappler" then
		if p.carrier or dist(p, e) > 55 then
			return false -- nothing to grab: keep the power ready
		end
		self:take(e)
	elseif style == "Magnet" then
		e.magnet = t + 4
	elseif style == "Cyclone" then
		foes(15, function(o, dx, dz)
			self:hit(o, dx, dz, 65, 1, e)
		end)
	elseif style == "Phantom" then
		e.phantom = t + 3.5
	elseif style == "TimeKeeper" then
		foes(38, function(o)
			if o.phantom <= t then
				o.slow = t + 2
			end
		end)
	elseif style == "BlackHole" then
		local hole = { x = e.x + e.fx * 15, z = e.z + e.fz * 15, team = e.team, till = t + 3 }
		hole.x, hole.z = clamp(hole.x, -72, 72), clamp(hole.z, -38, 38)
		table.insert(self.holes, hole)
		local c = p.carrier
		if c and c.team ~= e.team and not c.goalie and c.phantom <= t and dist(c, hole) < 28 then
			self:drop(c, 0, 0)
			c.noPick = t + 1.5
		end
	end
	e.powerAt = t + self.cfg.STYLES[style].cooldown
	self.hooks.event("Power", { ent = e, style = style })
	return true
end

-- Keeps a point inside the boards. Returns the wall normal if it was outside.
function Sim:inside(x, z, r)
	local c = self.cfg
	local lx, lz = c.RINK_X - r, c.RINK_Z - r
	local cx, cz = c.RINK_X - c.CORNER, c.RINK_Z - c.CORNER
	if abs(x) > cx and abs(z) > cz then
		local ox, oz = math.sign(x) * cx, math.sign(z) * cz
		local nx, nz, m = unit(x - ox, z - oz)
		if m > c.CORNER - r then
			return ox + nx * (c.CORNER - r), oz + nz * (c.CORNER - r), -nx, -nz
		end
		return x, z
	end
	if abs(x) > lx then
		return math.sign(x) * lx, z, -math.sign(x), 0
	elseif abs(z) > lz then
		return x, math.sign(z) * lz, 0, -math.sign(z)
	end
	return x, z
end

function Sim:movePuck(dt)
	local c, p = self.cfg, self.puck
	local px, pz = p.x, p.z
	local x, z = px + p.vx * dt, pz + p.vz * dt
	-- goal: must cross the line from the front
	if abs(px) < c.GOAL_X and abs(x) >= c.GOAL_X then
		if abs(z) < c.GOAL_HALF - 0.5 then
			p.x, p.z = x, z
			return if x > 0 then 1 else 2
		elseif abs(z) < c.GOAL_HALF + 0.7 then
			p.vx *= -0.7
			p.vz += (self.random() - 0.5) * 50
			p.shotBy = nil
			self.hooks.event("Post", {})
			return nil
		end
		-- a shot that went wide of the net
		local e = p.shotBy
		p.shotBy = nil
		if e and abs(z) < 24 and (x > 0) == (e.team == 1) then
			self.hooks.event("Miss", { ent = e })
		end
	end
	-- the outside of the net
	if abs(x) >= c.GOAL_X and abs(x) <= c.GOAL_X + c.GOAL_DEPTH and abs(z) <= c.GOAL_HALF + 0.7 then
		if abs(pz) > c.GOAL_HALF + 0.7 then
			p.vz *= -0.6
			z = math.sign(pz) * (c.GOAL_HALF + 0.8)
		else
			p.vx *= -0.6
			x = math.sign(px) * (c.GOAL_X + c.GOAL_DEPTH + 0.1)
		end
	end
	for _, w in self.walls do
		if p.lastTeam ~= w.team then
			local a = (px - w.x) * w.nx + (pz - w.z) * w.nz
			local b = (x - w.x) * w.nx + (z - w.z) * w.nz
			local side = (x - w.x) * -w.nz + (z - w.z) * w.nx
			if a * b <= 0 and abs(side) < w.half then
				local vn = p.vx * w.nx + p.vz * w.nz
				p.vx -= 1.8 * vn * w.nx
				p.vz -= 1.8 * vn * w.nz
				x, z = px, pz
				p.shotBy = nil
				self.hooks.event("Bounce", {})
			end
		end
	end
	local nx, nz
	x, z, nx, nz = self:inside(x, z, PUCK_R)
	if nx then
		local vn = p.vx * nx + p.vz * nz
		if vn < 0 then
			p.vx -= 1.85 * vn * nx
			p.vz -= 1.85 * vn * nz
			p.shotBy = nil
			if vn < -25 then
				self.hooks.event("Bounce", {})
			end
		end
	end
	p.x, p.z = x, z
	return nil
end

function Sim:stepPuck(dt)
	local c, p, t = self.cfg, self.puck, self.time
	local e = p.carrier
	if e then
		local x = e.x + e.fx * 3.2 - e.fz * 2.2
		local z = e.z + e.fz * 3.2 + e.fx * 2.2
		-- you have to shoot: the puck cannot be carried over the goal line or through the net
		if abs(z) < c.GOAL_HALF + 1.5 then
			if abs(e.x) < c.GOAL_X + 2 then
				x = clamp(x, -c.GOAL_X + 1, c.GOAL_X - 1)
			elseif abs(x) < c.GOAL_X + c.GOAL_DEPTH + 1 then
				x = math.sign(e.x) * (c.GOAL_X + c.GOAL_DEPTH + 1)
			end
		end
		p.x, p.z = self:inside(x, z, PUCK_R)
		-- goalies poke the puck away; magnets steal it
		if not e.goalie and e.phantom <= t then
			for _, o in self.ents do
				if o.team ~= e.team and not o.absent and o.stun <= t then
					if o.goalie and dist(o, p) < 3.5 then
						self:take(o)
						self.hooks.event("Save", { ent = o })
						e.noPick = t + 1
						e.charging = nil
						return nil
					elseif not o.goalie and o.magnet > t and o.noPick <= t and dist(o, p) < 10 then
						e.noPick = t + 1
						e.charging = nil
						self:take(o)
						return nil
					end
				end
			end
		end
		return nil
	end

	for _, h in self.holes do
		local dx, dz, d = unit(h.x - p.x, h.z - p.z)
		if d < 40 then
			local k = exp(-3 * dt)
			p.vx, p.vz = p.vx * k + dx * 160 * dt, p.vz * k + dz * 160 * dt
		end
	end
	for _, o in self.ents do
		if o.magnet > t and o.noPick <= t and o.stun <= t and dist(o, p) < 32 then
			local dx, dz = unit(o.x - p.x, o.z - p.z)
			local k = exp(-4 * dt)
			p.vx, p.vz = p.vx * k + dx * 330 * dt, p.vz * k + dz * 330 * dt
		end
	end
	local f = exp(-0.4 * dt)
	p.vx *= f
	p.vz *= f
	local speed = sqrt(p.vx * p.vx + p.vz * p.vz)
	local n = math.max(1, math.ceil(speed * dt))
	for _ = 1, n do
		local goal = self:movePuck(dt / n)
		if goal then
			return goal
		end
		speed = sqrt(p.vx * p.vx + p.vz * p.vz)
		local best, bestD
		for _, o in self.ents do
			if not o.absent and o.stun <= t then
				local d = dist(o, p)
				if p.cannon and p.cannon ~= o.team and not o.goalie and d < 5 then
					local dx, dz = unit(p.vx, p.vz)
					self:hit(o, dx, dz, 70, 1.3)
				elseif o.noPick <= t then
					local reach = if o.goalie then c.GOALIE_REACH else 4.5
					local limit = if o.goalie then c.SAVE_SPEED else c.CATCH_SPEED
					if d < reach and speed < limit and (not bestD or d < bestD) then
						best, bestD = o, d
					end
				end
			end
		end
		if best then
			if best.goalie and speed > 60 and p.lastTeam ~= best.team then
				self.hooks.event("Save", { ent = best })
			end
			if p.lastTeam ~= best.team then
				self.heat = math.max(1, self.heat - 0.03)
			end
			self:take(best)
			return nil
		end
	end
	return nil
end

function Sim:goTo(e, x, z)
	local dx, dz, d = unit(x - e.x, z - e.z)
	local k = clamp(d / 4, 0, 1)
	e.mx, e.mz = dx * k, dz * k
end

function Sim:thinkGoalie(e)
	local c, p = self.cfg, self.puck
	local dir = if e.team == 1 then 1 else -1
	local line = -dir * (c.GOAL_X - 3)
	local z = clamp(p.z * 0.3, -4.5, 4.5)
	if not p.carrier and p.vx * dir < -30 and abs(p.x - line) < 40 then
		z = p.z + p.vz * ((line - p.x) / p.vx) -- where the shot will arrive
		if abs(z) > c.GOAL_HALF + 4 then
			z = clamp(p.z * 0.3, -4.5, 4.5)
		end
	end
	self:goTo(e, line, clamp(z, -5.5, 5.5))
	e.fx, e.fz = dir, 0
	if p.carrier == e and self.time - e.heldAt > 0.8 then
		self:pass(e.id)
	end
end

function Sim:thinkBot(e, chaser, dt)
	local c, p = self.cfg, self.puck
	local r = self.random
	local dir = if e.team == 1 then 1 else -1
	local gx = dir * c.GOAL_X
	local carrier = p.carrier
	local foe, foeD = nil, 1e9
	for _, o in self.ents do
		if o.team ~= e.team and not o.goalie and not o.absent then
			local d = dist(o, e)
			if d < foeD then
				foe, foeD = o, d
			end
		end
	end
	if carrier == e then
		local tx, tz = gx - dir * 16, e.lane * 10
		if (e.x - tx) * dir > 0 then
			tz = 0
		end
		if foe and foeD < 13 and (foe.x - e.x) * dir > -2 then
			tz = e.z + (if e.z > foe.z then 14 else -14)
			tx = e.x + dir * 10
		end
		self:goTo(e, tx, clamp(tz, -38, 38))
		local held = self.time - e.heldAt
		local front = (gx - e.x) * dir
		if front > 5 and front < 50 and abs(e.z) < 30 and held > 0.5 and r() < dt * 1.9 then
			local aim = (r() * 2 - 1) * (c.GOAL_HALF + 1.5)
			self:shoot(e.id, gx - p.x, aim - p.z, 0.25 + r() * 0.6)
		elseif foeD < 9 and held > 0.4 and r() < dt * 1.6 then
			self:pass(e.id)
		elseif foeD < 9 and held > 0.3 and r() < dt * 1.2 then
			self:dribble(e.id)
		end
	elseif chaser == e then
		if carrier then
			self:goTo(e, carrier.x + carrier.mx * 4, carrier.z + carrier.mz * 4)
			if not carrier.goalie and dist(e, carrier) < 7 and r() < dt * 1.8 then
				e.fx, e.fz = unit(carrier.x - e.x, carrier.z - e.z)
				self:check(e.id)
			elseif carrier.goalie then
				self:goTo(e, gx - dir * 25, 0)
			end
		else
			self:goTo(e, p.x + p.vx * 0.3, p.z + p.vz * 0.3)
			-- the puck is stopped: skate right at it
			local dx, dz = unit(p.x - e.x, p.z - e.z)
			if abs(p.vx) + abs(p.vz) < 15 then
				e.mx, e.mz = dx, dz
			end
		end
	elseif carrier and carrier.team == e.team then
		local tx = clamp(carrier.x + dir * 20, -60, 60)
		self:goTo(e, tx, if e.lane == 0 then -math.sign(carrier.z + 0.01) * 14 else e.lane * 22)
	else
		-- defend: between the puck and our goal
		self:goTo(e, p.x * 0.45 - dir * c.GOAL_X * 0.45, p.z * 0.4 + e.lane * 12)
	end
	if e.powerAt <= self.time and r() < dt * 0.35 then
		local s, near = e.style, foeD < 11
		local d = dist(e, p)
		local use = if s == "Flash" then carrier == e or chaser == e
			elseif s == "Wall" then carrier ~= nil and carrier.team ~= e.team and d < 35
			elseif s == "Cannon" then carrier == e and (gx - e.x) * dir < 60
			elseif s == "Grappler" then carrier == nil and d < 50
			elseif s == "Magnet" then carrier ~= e and d < 28
			elseif s == "Phantom" then carrier == e
			elseif s == "TimeKeeper" then foeD < 30
			elseif s == "BlackHole" then carrier ~= e and d < 30
			else near
		if use then
			if s == "Wall" or s == "BlackHole" then
				e.fx, e.fz = unit(p.x - e.x, p.z - e.z)
			end
			self:power(e.id)
		end
	end
end

-- Moves the game forward. Returns 1 or 2 when that team scores.
function Sim:step(dt)
	self.time += dt
	if self.frozen then
		for _, e in self.ents do
			e.mx, e.mz = 0, 0
		end
		return nil
	end
	local t, p = self.time, self.puck
	for i = #self.walls, 1, -1 do
		if self.walls[i].till <= t then
			table.remove(self.walls, i)
		end
	end
	for i = #self.holes, 1, -1 do
		if self.holes[i].till <= t then
			table.remove(self.holes, i)
		end
	end
	for _, h in self.holes do
		for _, o in self.ents do
			if o.team ~= h.team and not o.goalie and o.phantom <= t and dist(o, h) < 28 then
				o.slow = math.max(o.slow, t + 0.1)
			end
		end
	end
	local chaser, chaseD = {}, {}
	for _, e in self.ents do
		if e.bot and not e.goalie and e.stun <= t then
			local d = dist(e, p) + (if e.noPick > t then 15 else 0)
			if not chaseD[e.team] or d < chaseD[e.team] then
				chaser[e.team], chaseD[e.team] = e, d
			end
		end
	end
	for _, e in self.ents do
		if e.stun > t then
			e.mx, e.mz = 0, 0
		elseif e.goalie then
			self:thinkGoalie(e)
		elseif e.bot then
			self:thinkBot(e, chaser[e.team], dt)
		end
		if e.lunge and not e.absent then
			if e.lunge < t or e.stun > t then
				e.lunge = nil
			else
				for _, o in self.ents do
					local dx, dz, d = unit(o.x - e.x, o.z - e.z)
					if o.team ~= e.team and not o.absent and d < 6 and dx * e.fx + dz * e.fz > 0.2 then
						if o.dodge > t then
							e.lunge = nil
							self:hit(e, e.fx, e.fz, 35, 0.8)
							self.hooks.event("Fooled", { ent = o, foe = e })
							break
						elseif self:hit(o, dx, dz, 50, 0.9, e) then
							e.lunge = nil
							break
						end
					end
				end
			end
		end
	end
	return self:stepPuck(dt)
end

return Sim
