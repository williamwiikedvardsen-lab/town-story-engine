-- Plays full bot matches without Roblox and checks the rules. Run: lune run tools/test_sim [matches]
local Config, Spins, Sim = require("../src/Config"), require("../src/Spins"), require("../src/Sim")
local process = require("@lune/process")
local extra = { Dribble = 0, Fooled = 0 }
local N = tonumber(process.args[1]) or 30
local total, goals, shots, saves, powers, longest, ties = 0, {0,0}, 0, 0, {}, 0, 0
for m = 1, N do
	local rng = Random and Random.new(m) or nil
	math.randomseed(m)
	local sim
	sim = Sim.new(Config, {
		impulse = function(e, x, z) e.kx, e.kz = x, z end,
		event = function(n, d)
			if n == "Shot" or n == "OneTimer" then shots += 1 elseif n == "Save" then saves += 1 elseif n == "Dribble" or n == "Fooled" then extra[n] += 1
			elseif n == "Power" then powers[d.style] = (powers[d.style] or 0) + 1 end
		end }, math.random)
	for team = 1, 2 do
		sim:add("g" .. team, team, { goalie = true, bot = true })
		for i = 1, 3 do sim:add(team .. "b" .. i, team, { bot = true, lane = i - 2, style = Config.STYLE_ORDER[(m * 3 + team * 3 + i) % 10 + 1] }) end
	end
	local function face()
		sim:reset()
		for _, e in sim.ents do
			local d = e.team == 1 and -1 or 1
			e.kx, e.kz = 0, 0
			if e.goalie then e.x, e.z = d * 77, 0 else e.x, e.z = d * (e.lane == 0 and 9 or 20), e.lane * 22 end
		end
	end
	face(); sim.frozen = false
	local dt, quiet, s = 1/60, 0, {0,0}
	for _ = 1, 180 * 60 do
		local g = sim:step(dt)
		if g then s[g] += 1; goals[g] += 1; total += 1; face() end
		for _, e in sim.ents do
			local v = sim:speedOf(e)
			e.x += (e.mx * v + (e.kx or 0)) * dt; e.z += (e.mz * v + (e.kz or 0)) * dt
			e.kx = (e.kx or 0) * 0.9; e.kz = (e.kz or 0) * 0.9
			if not e.goalie and math.abs(e.mx) + math.abs(e.mz) > 0.1 then
				local k = math.sqrt(e.mx^2 + e.mz^2); e.fx, e.fz = e.mx / k, e.mz / k end
			e.x, e.z = sim:inside(e.x, e.z, 1.5)
			assert(e.x == e.x and e.z == e.z, "NaN player")
		end
		local p = sim.puck
		assert(p.x == p.x and math.abs(p.x) <= 95 and math.abs(p.z) <= 45, `puck escaped {p.x} {p.z}`)
		if p.carrier == nil and math.abs(p.vx) + math.abs(p.vz) < 3 then quiet += dt; longest = math.max(longest, quiet) else quiet = 0 end
	end
	if s[1] == s[2] then ties += 1 end
end
print(`matches {N}  goals/match {total / N} (red {goals[1]} blue {goals[2]})  shots {shots / N}  saves {saves / N}  ties {ties}  longest idle puck {longest}`)
print(powers, "dribbles/match", extra.Dribble / N, "fooled/match", extra.Fooled / N)
-- dribble: a check during it misses, and the checker slips
do
	local pushed = {}
	local sim = Sim.new(Config, { impulse = function(e, x, z) pushed[e.id] = { x, z } end, event = function() end }, math.random)
	local a, b = sim:add("a", 1, { x = 0, z = 41 }), sim:add("b", 2, { x = 5, z = 41, fx = -1 })
	sim.frozen = false
	assert(not sim:dribble("a"), "no dribble without the puck")
	sim:take(a)
	assert(sim:dribble("a") and not sim:dribble("a"), "one dribble, then wait")
	assert(pushed.a[2] < 0, "dribble must go away from the boards")
	assert(sim:check("b")); sim:step(1 / 60)
	assert(sim.puck.carrier == a and a.stun == 0 and b.stun > sim.time, "the checker should slip")
	for _ = 1, 110 do sim:step(1 / 60) end
	a.x, a.z, b.x, b.z = 0, 0, 5, 0
	assert(sim:check("b")); sim:step(1 / 60)
	assert(sim.puck.carrier ~= a and a.stun > sim.time, "a normal check should still work")
	print("dribble ok")
end
-- the commentator
do
	local Commentator = require("../src/Commentator")
	local said, n = {}, 0
	local function match()
		local c
		local sim = Sim.new(Config, { impulse = function() end, event = function(name, d) c:event(name, d) end }, math.random)
		c = Commentator.new(Config, function() n = (n * 7 + 3) % 97; return n / 97 end, function(text, big) table.insert(said, text) end)
		c.small = function(self, kind, a, b, x) if kind ~= "Pass" then self.say(self:pick(kind, a and a.name, b and b.name, if type(x) == "table" then x.name else x)) end end -- no dice, no waiting
		local kim, tim = sim:add("k", 1, { name = "Kim", x = 0 }), sim:add("t", 1, { name = "Tim", x = 40 })
		local gus = sim:add("g", 2, { name = "Gus", goalie = true, bot = true, x = 77 })
		sim.frozen = false
		return c, sim, kim, tim, gus
	end
	local function has(...) for _, w in { ... } do assert(string.find(said[#said], w), said[#said] .. " should have: " .. w) end assert(#said[#said] < 300) end
	for _ = 1, 12 do
		local c, sim, kim, tim = match()
		sim:take(kim); sim:pass("k"); sim:take(tim); sim:shoot("t", 1, 0, 1)
		c:goal(1, sim.puck.lastHit, -4, 2, 1); has("Kim.*Tim.*SCOOO", "left", "2 to 1 for red")
		c, sim, kim, tim = match() -- hit it straight from the pass
		sim:take(kim); sim:pass("k"); sim.puck.x = 38; sim:shoot("t", 1, 0, 1)
		c:goal(1, sim.puck.lastHit, 4, 1, 1); has("Kim.*Tim", "SCOOO", "right", "1 to 1")
		c, sim, kim, tim = match() -- alone: no helper
		sim:take(tim); sim:shoot("t", 1, 0, 1)
		c:goal(1, sim.puck.lastHit, 0, 0, 3); has("^Tim.*SCOOO"); assert(not string.find(said[#said], "Kim"))
		c, sim, kim, tim = match()
		sim:take(tim); sim:shoot("t", -1, 0, 1)
		c:goal(2, sim.puck.lastHit, 0, 0, 1); has("Tim.*own goal")
		-- misses, posts and saves, through the real puck rules
		local function fire(z, block)
			local gus
			c, sim, kim, tim, gus = match()
			if not block then gus.absent = true end
			sim:take(kim); sim:pass("k"); sim:take(tim)
			tim.x, tim.z, tim.fx, tim.fz = 50, 0, 1, 0; sim:step(1 / 60)
			sim:shoot("t", 80 - sim.puck.x, z - sim.puck.z, 0)
			for _ = 1, 40 do if sim:step(1 / 60) then break end end
		end
		fire(12); has("Kim.*Tim SHOOTS"); assert(string.find(said[#said], "misses") or string.find(said[#said], "close"))
		fire(6.6); has("Tim SHOOTS.*post")
		fire(0, true); has("Kim.*Tim SHOOTS.*Gus")
		if #said > 7 and n == 0 then print(said[#said]) end
	end
	print("commentator ok, for example:"); for i = 1, 8 do print("   " .. said[i]) end
end
-- spins
local count, n, d, since, worst = {0,0,0,0,0}, 300000, { pity = 0 }, 0, 0
for _ = 1, n do
	local _, r = Spins.roll(Config, d, math.random); count[r] += 1
	since += 1; if r >= 4 then worst = math.max(worst, since); since = 0 end
end
print("spin % incl. guarantee", count[1]/n*100, count[2]/n*100, count[3]/n*100, count[4]/n*100, count[5]/n*100, "longest wait", worst)
assert(worst <= Config.PITY)
local sum = 0; for _, r in Config.RARITIES do sum += r.chance end; assert(sum == 100)
