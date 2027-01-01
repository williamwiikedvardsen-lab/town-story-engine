-- The training hall beside the town square: four goals in a row, two of them with a goalie, and two dummies to test powers on.
-- It runs on the player's own device with the same rules as a match, so everybody has their own puck. It gives no coins.
local Training = {}

Training.ME = 101 -- slot numbers that a match never uses
local GOALIES, DUMMIES = { 102, 103 }, { 104, 105 }
local STEP = 1 / 60

-- the numbers of a match, but for a smaller rink with all the goals at one end
function Training.rules(config)
	local c = table.clone(config)
	for k, v in config.TRAINING.rules do
		c[k] = v
	end
	return c
end

-- ctx: config, rules, Sim, Net, listen(message), event(name, data, sim), goal(count)
function Training.new(ctx)
	local Sim, c, place = ctx.Sim, ctx.rules, ctx.config.TRAINING
	local self = { on = false, goals = 0 }
	local sim, me, late, sent, again, loose, lastPuck, scored

	local function puck() -- a new puck on your stick
		local p = sim.puck
		if p.carrier and p.carrier ~= me then
			sim:drop(p.carrier, 0, 0)
		end
		p.inNet, p.flick, p.cannon = nil, nil, nil
		p.x, p.z = Sim.blade(me, 0)
		p.y = 0.25
		me.noPick, again, loose, scored = 0, nil, 0, false
		sim:take(me)
		for _, e in sim.list do
			if e.goalie then -- a moment to get away from the goalie
				e.noPick = sim.time + 0.7
			end
		end
		lastPuck = sim.time
	end

	-- info: name, style, level
	function self.start(info)
		sim = Sim.new(c, {
			event = function(name, d)
				if name == "Save" and not d.rebound then
					again = sim.time + 0.9
				elseif name == "Power" then
					d.ent.powerAt = math.min(d.ent.powerAt, sim.time + place.power) -- no long wait here
				end
				ctx.event(name, d, sim)
			end,
		}, math.random)
		me = sim:add("me", 1, { slot = Training.ME, seq = 0, name = info.name, style = info.style, level = info.level, x = -30 })
		for i, z in place.keepers do
			sim:add("g" .. i, 2, { slot = GOALIES[i], seq = 0, goalie = true, bot = true, gz = z, x = c.GOAL_X - 3, z = z, noPick = 0 })
		end
		for i, at in place.dummies do
			sim:add("d" .. i, 2, { slot = DUMMIES[i], seq = 0, dummy = true, x = at[1], z = at[2], home = at })
		end
		sim.frozen = false
		self.on, self.goals, late, sent, again, loose, lastPuck = true, 0, 0, 1, nil, 0, -9
		puck()
	end
	function self.stop()
		self.on = false
		sim, me = nil, nil
	end

	function self.steer(mx, mz, face, seq)
		me.mx, me.mz, me.face, me.seq = mx, mz, face, seq
	end
	function self.style(style, level)
		if me then
			me.style, me.level, me.powerAt = style, level, 0
		end
	end
	function self.wait() -- seconds until the power is ready
		return me.powerAt - sim.time
	end
	function self.act(what, ax, az)
		if what == "Charge" then
			if sim:canAct(me) then
				me.charging = sim.time
			end
		elseif what == "Shoot" then
			local charge = if me.charging then (sim.time - me.charging) / c.CHARGE_TIME else 0
			me.charging = nil
			sim:shoot("me", ax, az, charge)
		elseif what == "Lift" then
			sim:shoot("me", ax, az, 0, true)
		elseif what == "Pass" then
			if sim.time - lastPuck < 0.4 then
				return -- it came back just before you asked for it: do not pass it away again
			elseif sim.puck.carrier == me then
				sim:pass("me", ax, az)
			elseif not sim.puck.flick and me.stun <= sim.time then
				puck()
			end
		elseif what == "Check" then
			if sim.puck.carrier == me then
				sim:flick("me")
			else
				sim:check("me")
			end
		elseif what == "Power" then
			sim:power("me")
		end
	end

	local function step()
		for _, e in sim.list do
			if e.dummy then -- skates back to its place and looks at you
				local dx, dz = e.home[1] - e.x, e.home[2] - e.z
				local far = math.sqrt(dx * dx + dz * dz)
				local k = if e.stun > sim.time or far < 0.4 then 0 else math.min(far / 6, 0.6) / far
				e.mx, e.mz, e.face = dx * k, dz * k, math.atan2(me.z - e.z, me.x - e.x)
			end
		end
		local p = sim.puck
		if sim:step(STEP) then
			sim.dead, sim.heat = false, 1
			if not scored then -- one puck is one goal
				scored = true
				self.goals += 1
				again = sim.time + 1.3
				ctx.goal(self.goals, Vector3.new(p.x, p.y, p.z))
			end
		end
		-- a puck that lies somewhere for a long time comes back by itself
		loose = if p.carrier == me then 0 else loose + STEP
		if p.carrier and p.carrier.goalie and not again then
			again = sim.time + 0.9
		end
		if (again and sim.time > again or loose > 7) and me.stun <= sim.time then
			puck()
		end
	end

	function self.step(dt)
		late = math.min(late + dt, 0.1)
		while late >= STEP - 1e-4 do
			late -= STEP
			step()
		end
		sent += dt
		if sent > 1 / 31 then
			sent = 0
			local t, list = sim.time, {}
			for i, e in sim.list do
				list[i] = {
					slot = e.slot, x = e.x, z = e.z, vx = e.vx, vz = e.vz, a = e.a, seq = e.seq,
					stunned = e.stun > t, charging = e.charging ~= nil or e.windup ~= nil, phantom = e.phantom > t, fast = e.fast > t, slow = e.slow > t,
					down = e.goalie and e.down > t, glove = e.goalie and e.glove > t, cheer = false,
				}
			end
			ctx.listen(ctx.Net.pack(t, sim.puck, if sim.puck.carrier then sim.puck.carrier.slot else 0, list))
		end
	end
	self.sim = function()
		return sim, me
	end
	return self
end

return Training
