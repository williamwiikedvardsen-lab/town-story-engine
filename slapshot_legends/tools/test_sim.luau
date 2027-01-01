-- Plays full bot matches without Roblox and checks the rules. Run: lune run tools/test_sim [matches]
local Config, Spins, Sim = require("../src/Config"), require("../src/Spins"), require("../src/Sim")
local process = require("@lune/process")
local N = tonumber(process.args[1]) or 30
local FIRST = tonumber(process.args[2]) or 1
local n = { Shot = 0, OneTimer = 0, Save = 0, Post = 0, Miss = 0, Hit = 0, Pass = 0, Dribble = 0, Fooled = 0, Block = 0, Take = 0, lift = 0, liftGoal = 0, Check = 0 }
local goals, ties, seconds, longest, overlap, crowd, held, steals = { 0, 0 }, 0, 0, 0, 0, 0, 0, 0
local lastTeam, why, ways = nil, "", {}
for m = FIRST, FIRST + N - 1 do
	math.randomseed(m)
	local sim, lifted
	sim = Sim.new(Config, { event = function(name, d)
		if n[name] then n[name] += 1 end
		if name ~= "Take" and name ~= "Check" and name ~= "Dribble" and name ~= "Bounce" then why = name .. (if d.lift then " lift" else "") end
		if name == "Shot" or name == "OneTimer" then lifted = d.lift; if d.lift then n.lift += 1 end end
		if name == "Take" then if lastTeam and lastTeam ~= d.ent.team then local k = why .. (if d.ent.goalie then "+goalie" else ""); ways[k] = (ways[k] or 0) + 1 end; if lastTeam and lastTeam ~= d.ent.team then steals += 1 end lastTeam = d.ent.team end
	end }, math.random)
	for team = 1, 2 do
		sim:add("g" .. team, team, { goalie = true, bot = true })
		for i = 1, 3 do sim:add(team .. "b" .. i, team, { bot = true, lane = i - 2, style = Config.STYLE_ORDER[(m * 3 + team * 3 + i) % 10 + 1] }) end
	end
	local function face()
		sim:reset()
		for _, e in sim.list do
			local d = if e.team == 1 then -1 else 1
			if e.goalie then e.x, e.z = d * 77, 0 else e.x, e.z = d * (if e.lane == 0 then 5 else 18), e.lane * 20 end
		end
	end
	face(); sim.frozen = false
	local quiet, s, dt = 0, { 0, 0 }, 1 / 60
	for _ = 1, 180 * 60 do
		local g = sim:step(dt)
		local p = sim.puck
		if g then
			assert(math.abs(p.z) < Config.GOAL_HALF + 0.3 and p.y < Config.GOAL_H, "a goal must go between the posts and under the bar")
			s[g] += 1; goals[g] += 1; if lifted then n.liftGoal += 1 end
			for _ = 1, 120 do sim:step(dt); assert(math.abs(p.x) > Config.GOAL_X and math.abs(p.x) < Config.GOAL_X + 6 and p.y < 7, "the puck stays in the net") end
			face()
		end
		seconds += dt
		assert(p.x == p.x and math.abs(p.x) <= 95 and math.abs(p.z) <= 45 and p.y >= 0.25 and p.y < 40, `puck escaped {p.x} {p.y} {p.z}`)
		if not p.carrier and math.abs(p.vx) + math.abs(p.vz) < 3 then quiet += dt; longest = math.max(longest, quiet) else quiet = 0 end
		if p.carrier then held += dt end
		local near = 0
		for i, a in sim.list do
			assert(a.x == a.x and math.abs(a.x) < 95 and math.abs(a.z) < 45, "player escaped")
			if not a.goalie and math.abs(a.z) < 5 then assert(math.abs(a.x) < Config.GOAL_X or math.abs(a.x) > Config.GOAL_X + 5, "player inside the goal") end
			if (a.x - p.x) ^ 2 + (a.z - p.z) ^ 2 < 100 and not a.goalie then near += 1 end
			for j = i + 1, #sim.list do
				local b = sim.list[j]
				if a.phantom <= sim.time and b.phantom <= sim.time then overlap = math.max(overlap, 2 * Config.BODY_R - math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)) end
			end
		end
		crowd += near * dt
	end
	if s[1] == s[2] then ties += 1 end
end
local shots = n.Shot + n.OneTimer
print(string.format("matches %d  goals/match %.1f (red %d blue %d)  shots %.1f (lifted %.1f)  saves %.1f  posts %.1f  misses %.1f  ties %d", N, (goals[1] + goals[2]) / N, goals[1], goals[2], shots / N, n.lift / N, n.Save / N, n.Post / N, n.Miss / N, ties))
print(string.format("scoring: lifted %.0f%%  flat %.0f%%   tackles %.1f (hit %.1f)  passes %.1f  dribbles %.1f  fooled %.1f  blocks %.1f  puck changes team %.1f", n.liftGoal / math.max(n.lift, 1) * 100, (goals[1] + goals[2] - n.liftGoal) / (shots - n.lift) * 100, n.Check / N, n.Hit / N, n.Pass / N, n.Dribble / N, n.Fooled / N, n.Block / N, steals / N))
print(string.format("somebody has the puck %.0f%%  players close to the puck %.2f  longest idle puck %.1f s  worst overlap %.2f studs", held / seconds * 100, crowd / seconds, longest, overlap))
print("how the puck changes team", ways)
assert(overlap < 1.2, "players go through each other")
-- the rules, one by one
do
	local log = {}
	local function rink(...)
		log = {}
		local sim = Sim.new(Config, { event = function(name, d) table.insert(log, name) end }, math.random)
		sim.frozen = false
		return sim
	end
	local function run(sim, n) for _ = 1, n do local g = sim:step(1 / 60); if g then return g end end end
	local function put(sim, x, y, z, vx, vy, vz) local p = sim.puck; p.x, p.y, p.z, p.vx, p.vy, p.vz, p.inNet, p.carrier = x, y, z, vx, vy, vz, nil, nil; sim.dead = false end
	local sim = rink()
	-- the goal: in between the posts, out everywhere else, from any side
	local H, G = Config.GOAL_HALF, Config.GOAL_X
	for _, s in { 1, -1 } do
		for z = -14, 14, 0.5 do for y = 0.25, 9.75, 0.5 do
			put(sim, s * (G - 1.5), y, z, s * 110, 0, 0)
			local g = run(sim, 4)
			local off = math.max(math.abs(z) - H, y - Config.GOAL_H + 0.3)
			if off < -0.6 then assert(g == (if s == 1 then 1 else 2), `should be a goal: {z} {y}`) elseif off > 0.9 then assert(not g, `should not be a goal: {z} {y}`) end
			put(sim, s * (G + 8), y, z, -s * 80, 0, 0); assert(not run(sim, 12), "no goal from behind")
			assert(not sim.puck.inNet)
		end end
		for x = G + 0.8, G + 5.5, 0.5 do for _, t in { -1, 1 } do
			put(sim, s * x, 0.25, t * 12, 0, 0, -t * 90); assert(not run(sim, 10) and math.abs(sim.puck.z) > H, "no goal through the side of the net")
			put(sim, s * x, 12, 0, 0, -40, 0); assert(not run(sim, 40), "no goal through the roof")
		end end
	end
	-- nobody can skate through anybody, or into the goal
	local sim = rink()
	local a, b = sim:add("a", 1, { x = -10 }), sim:add("b", 2, { x = 10, a = math.pi })
	a.mx, b.mx = 1, -1
	for _ = 1, 200 do sim:step(1 / 60); assert(math.abs(a.x - b.x) > 2 * Config.BODY_R - 0.3 or math.abs(a.z - b.z) > 2 * Config.BODY_R - 0.3, "walked through") end
	local sim = rink()
	local a = sim:add("a", 1, { x = 60, z = 1 }); a.mx = 1
	sim:take(a); assert(not run(sim, 200) and a.x < G and math.abs(sim.puck.x) < G, "you have to shoot")
	-- a lifted puck flies over a goalie who stands still, and a flat one does not
	local function keeper(lift)
		local sim = rink(); local a = sim:add("a", 1, { x = 52 }); sim:add("g", 2, { goalie = true, x = 77.4, a = math.pi })
		sim:take(a); run(sim, 30); sim:shoot("a", G - sim.puck.x, -sim.puck.z, 0, lift)
		local top = 0
		for _ = 1, 90 do local g = sim:step(1 / 60); top = math.max(top, sim.puck.y); if g then return true, top end end
		return false, top
	end
	local over, n = 0, 0
	for _ = 1, 100 do local g, top = keeper(true); if g then over += 1 end; assert(top > 5); if keeper(false) then n += 1 end end
	assert(over > 60 and n == 0, `lift {over} flat {n}`)
	-- E without the puck asks a friend for it
	local sim = rink(); local me, friend = sim:add("me", 1, { x = 20, z = 20 }), sim:add("f", 1, { bot = true, x = 0 })
	sim:take(friend); run(sim, 20); sim:pass("me")
	for _ = 1, 120 do sim:step(1 / 60) end
	assert(table.find(log, "Pass") and sim.puck.lastHit == me, "a friend should pass when you ask")
	-- dribble: a tackle during it misses, and the tackler falls
	local sim = rink()
	local a, b = sim:add("a", 1, { x = 0, z = 41 }), sim:add("b", 2, { x = 4, z = 41, a = math.pi })
	assert(not sim:dribble("a"), "no dribble without the puck")
	sim:take(a); assert(sim:dribble("a") and not sim:dribble("a"), "one dribble, then wait"); assert(a.vz < 0, "dribble must go away from the boards")
	assert(sim:check("b")); sim:step(1 / 60)
	assert(sim.puck.carrier == a and a.stun == 0 and b.stun > sim.time, "the tackler should fall")
	local sim = rink()
	local a, b = sim:add("a", 1, { x = 0 }), sim:add("b", 2, { x = 5, a = math.pi })
	sim:take(a); assert(sim:check("b")); run(sim, 6); assert(sim.puck.carrier ~= a and a.stun > sim.time, "a normal tackle should work")
	while a.stun > sim.time do sim:step(1 / 60) end
	assert(not sim:hit(a, 1, 0, 10, 1, b), "no second tackle right after you get up")
	print("rules ok")
end
-- the commentator
do
	local Commentator = require("../src/Commentator")
	local said, n = {}, 0
	local function match(alone)
		local c
		local sim = Sim.new(Config, { event = function(name, d) c:event(name, d) end }, math.random)
		c = Commentator.new(Config, function() n = (n * 7 + 3) % 97; return n / 97 end, function(text, big) table.insert(said, text) end)
		c.small = function(self, kind, a, b, x) if kind ~= "Pass" then self.say(self:pick(kind, a and a.name, b and b.name, if type(x) == "table" then x.name else x)) end end -- no dice, no waiting
		local kim, tim = sim:add("k", 1, { name = "Kim", x = 0 }), sim:add("t", 1, { name = "Tim", x = 40 })
		local gus = if alone then nil else sim:add("g", 2, { name = "Gus", goalie = true, bot = true, x = 77.4, a = math.pi })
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
		local function fire(z, block, y)
			c, sim, kim, tim = match(not block)
			sim:take(kim); sim:pass("k"); sim:take(tim)
			tim.x, tim.z = 50, 0; for _ = 1, 30 do sim:step(1 / 60) end
			sim:shoot("t", 80 - sim.puck.x, z - sim.puck.z, 0)
			if y then sim.puck.vx, sim.puck.vz, sim.puck.y, sim.puck.vy = 90, (z - sim.puck.z) * 90 / (80 - sim.puck.x), y, 9 end
			for _ = 1, 60 do if sim:step(1 / 60) then break end end
		end
		fire(12); has("Kim.*Tim SHOOTS"); assert(string.find(said[#said], "misses") or string.find(said[#said], "close"))
		fire(6.8, false, 1); has("Tim SHOOTS.*post")
		fire(0, false, 7); has("Tim.*bar")
		fire(0, false, 11); assert(string.find(said[#said], "over the bar") or string.find(said[#said], "too high"), said[#said])
		fire(0, true); has("Kim.*Tim SHOOTS.*Gus")
		c, sim, kim, tim = match()
		sim:take(tim); sim:shoot("t", 1, 0, 0, true); c:goal(1, sim.puck.lastHit, 0, 1, 0); has("Tim.*SCOOO"); assert(string.find(said[#said], "lifts") or string.find(said[#said], "chips"))
		if #said > 7 and n == 0 then print(said[#said]) end
	end
	print("commentator ok, for example:"); for i = 1, 8 do print("   " .. said[i]) end
end
-- spins
local count, rolls, d, since, worst = {0,0,0,0,0}, 300000, { pity = 0 }, 0, 0
for _ = 1, rolls do
	local _, r = Spins.roll(Config, d, math.random); count[r] += 1
	since += 1; if r >= 4 then worst = math.max(worst, since); since = 0 end
end
print("spin % incl. guarantee", count[1]/rolls*100, count[2]/rolls*100, count[3]/rolls*100, count[4]/rolls*100, count[5]/rolls*100, "longest wait", worst)
assert(worst <= Config.PITY)
local sum = 0; for _, r in Config.RARITIES do sum += r.chance end; assert(sum == 100)
