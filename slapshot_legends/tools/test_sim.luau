-- Plays full bot matches without Roblox and checks the rules. Run: lune run tools/test_sim [matches]
local Config, Spins, Sim = require("../src/Config"), require("../src/Spins"), require("../src/Sim")
local process = require("@lune/process")
local N = tonumber(process.args[1]) or 30
local FIRST = tonumber(process.args[2]) or 1
local n = { Shot = 0, OneTimer = 0, Save = 0, Post = 0, Miss = 0, Hit = 0, Pass = 0, Flick = 0, Fooled = 0, Block = 0, Take = 0, lift = 0, liftGoal = 0, Check = 0 }
local goals, ties, seconds, longest, overlap, crowd, held, steals = { 0, 0 }, 0, 0, 0, 0, 0, 0, 0
local lastTeam, why, ways = nil, "", {}
for m = FIRST, FIRST + N - 1 do
	math.randomseed(m)
	local sim, lifted
	sim = Sim.new(Config, { event = function(name, d)
		if n[name] then n[name] += 1 end
		if name ~= "Take" and name ~= "Check" and name ~= "Flick" and name ~= "Bounce" then why = name .. (if d.lift then " lift" else "") end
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
print(string.format("scoring: lifted %.0f%%  flat %.0f%%   tackles %.1f (hit %.1f)  passes %.1f  flicks %.1f  fooled %.1f  blocks %.1f  puck changes team %.1f", n.liftGoal / math.max(n.lift, 1) * 100, (goals[1] + goals[2] - n.liftGoal) / (shots - n.lift) * 100, n.Check / N, n.Hit / N, n.Pass / N, n.Flick / N, n.Fooled / N, n.Block / N, steals / N))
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
	-- flick: a tackle during it misses, and the tackler falls
	local sim = rink()
	local a, b = sim:add("a", 1, { x = 0, z = 10 }), sim:add("b", 2, { x = 4, z = 13, a = math.pi * 1.2 })
	assert(not sim:flick("a"), "no flick without the puck")
	sim:take(a); assert(sim:flick("a") and not sim:flick("a"), "one flick, then wait")
	assert(sim:check("b")); for _ = 1, 8 do sim:step(1 / 60) end
	assert(a.stun == 0 and b.stun > sim.time, "the tackler should fall")
	-- the whole move, straight and in a turn: up over the sticks, a dash, and the puck comes back
	for _, turn in { 0, 1, -1 } do for _, start in { 0, 25 } do
		local sim = rink(); local a = sim:add("a", 1, { x = -30, vx = start, mx = 1 })
		sim:take(a); run(sim, 40); assert(sim:flick("a"))
		local top, fast, far, x0, back = 0, 0, 0, a.x, nil
		for i = 1, 70 do
			if i > 12 then a.mx, a.mz = 1, turn end
			local was = { sim.puck.x, sim.puck.z }; sim:step(1 / 60); local p = sim.puck
			assert(((p.x - was[1]) ^ 2 + (p.z - was[2]) ^ 2) ^ 0.5 * 60 < 88, "the puck jumps")
			if not p.carrier then assert(not sim:check("a") and not sim:pass("a"), "no tackle or call during your own flick") end
			top = math.max(top, p.y); fast = math.max(fast, math.sqrt(a.vx ^ 2 + a.vz ^ 2)); far = math.max(far, ((p.x - a.x) ^ 2 + (p.z - a.z) ^ 2) ^ 0.5)
			if p.carrier == a and i > 15 and not back then back = i / 60 end
		end
		assert(back and back < 0.8 and top > 1.6 and top < 2.2 and fast > 40 and fast <= Config.FLICK_TOP + 0.1 and far > 5 and far < 8.5, `flick {back} {top} {fast} {far}`)
	end end
	-- it can be stolen: a body in the way stops it
	local sim = rink(); local a = sim:add("a", 1, { x = 0 }); sim:add("b", 2, { x = 11, z = 2.6, a = math.pi })
	sim:take(a); sim:flick("a"); a.mx = 1; for _ = 1, 30 do sim:step(1 / 60) end
	assert(sim.puck.carrier ~= a and sim.puck.flick == nil, "a flick into somebody is lost")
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
-- style levels: a higher level is stronger and has a shorter wait, but not too much
do
	local Progress = require("../src/Progress")
	local top = #Config.STYLE_LEVELS
	for _, id in Config.STYLE_ORDER do
		local waits = {}
		for _, level in { 1, top } do
			local sim = Sim.new(Config, { event = function() end }, math.random); sim.frozen = false
			local a = sim:add("a", 1, { style = id, level = level }); sim:add("b", 2, { x = 6 }); sim.puck.x = 20
			assert(sim:power("a"), id); waits[level] = a.powerAt
			for _ = 1, 300 do sim:step(1 / 60) end
		end
		assert(waits[top] < waits[1] and waits[top] > waits[1] * 0.75, id)
	end
	assert(Sim.strength(Config, 1) == 1 and Sim.strength(Config, top) < 1.5)
	local function pushed(level) -- how far away the cyclone reaches
		local far = 0
		for x = 4, 30 do
			local sim = Sim.new(Config, { event = function() end }, math.random); sim.frozen = false
			sim:add("a", 1, { style = "Cyclone", level = level }); local b = sim:add("b", 2, { x = x }); sim:power("a")
			if b.stun > 0 then far = x end
		end
		return far
	end
	assert(pushed(1) == 12 and pushed(top) == 18, "level 10 must reach further")
	local d = { style = "Flash", styleXp = { Flash = "x", Wall = -4, Magnet = 200, Nope = 9 }, crew = 5 }
	Progress.fix(Config, d, 1, math.random)
	assert(d.styleXp.Flash == nil and d.styleXp.Wall == nil and d.styleXp.Nope == nil and d.styleXp.Magnet == 200 and d.crew == nil)
	local ups = 0
	for _ = 1, 200 do if Progress.addXp(Config, d, 25) then ups += 1 end end
	assert(ups == top - 1 and Progress.styleLevel(Config, d) == top and Progress.styleLevel(Config, d, "Magnet") == 3 and select(3, Progress.level(Config, 9999)) == nil)
	local old = { spins = 4, coins = 10, pity = 0 }; Progress.fix(Config, old, 1, math.random); assert(old.coins == 210 and old.spins == nil)
	-- paid coins: once for every receipt
	local cfg = table.clone(Config); cfg.COIN_PACKS = { { coins = 250, robux = 25, id = 11 }, { coins = 700, robux = 59, id = 0 } }
	d.coins = 5
	assert(Progress.receipt(cfg, d, 11, "a") == 250 and Progress.receipt(cfg, d, 11, "a") == 0 and Progress.receipt(cfg, d, 11, "b") == 250 and d.coins == 505)
	assert(Progress.receipt(cfg, d, 0, "c") == nil and Progress.receipt(cfg, d, 99, "c") == nil and d.coins == 505)
	for i = 1, 200 do Progress.receipt(cfg, d, 11, "r" .. i) end; assert(#d.receipts == 60)
	local best = 0; for _, p in Config.COIN_PACKS do assert(p.coins / p.robux > best, "bigger packs must be a better deal"); best = p.coins / p.robux end
	print("style levels and paid coins ok")
end
-- teams with friends: five players, and one of them tries to cheat
do
	local R, luau, fs = require("@lune/roblox"), require("@lune/luau"), require("@lune/fs")
	local function load(name, more)
		local env = { Color3 = R.Color3, math = math, table = table, string = string, type = type, tonumber = tonumber, assert = assert, setmetatable = setmetatable, pcall = pcall, warn = function(...) error(table.concat({ ... }, " ")) end }
		for k, v in more or {} do env[k] = v end
		return luau.load(fs.readFile(`src/{name}.luau`), { environment = env })()
	end
	local Logos = load("Logos")
	local Crews = load("Crews", { script = { Parent = { Logos = 1 } }, require = function() return Logos end })
	local saved, down, clock, asked, all, playing = {}, false, 100, {}, {}, {}
	local function copy(t) local n = {}; for k, v in t do n[k] = if type(v) == "table" then copy(v) else v end; return n end
	local function server() -- one Roblox server; they all share the same save
		return Crews.new(Config, {
			profile = function(p) return p.d end, id = function(p) return p.id end, username = function(p) return p.name end, nameOf = function(p) return p.name end,
			check = function(_, t) if type(t) ~= "string" or #t < 2 or #t > 14 or t == "Badword" then return nil, "no" end return t end,
			read = function(id) return not down, saved[id] and copy(saved[id]) end,
			update = function(id, f) if down then return false end f(saved[id] and copy(saved[id])); local new = f(saved[id] and copy(saved[id])); if new then saved[id] = copy(new) end; return true, new end, -- Roblox may call it twice
			playing = function(p) return playing[p] end, changed = function() end, invite = function(p, crew, from, id) asked[p] = id end, clock = function() return clock end, newId = function(p) return "t" .. p.id end,
		})
	end
	local c = server()
	for i = 1, 10 do all[i] = { id = i, name = "P" .. i, d = {} } end
	local kim, tim, gus, eve = all[1], all[2], all[3], all[4]
	local look = { name = "Ice Wolves", logo = 1, a = 8, b = 7 }
	for _, bad in { { name = "Badword", logo = 1, a = 1, b = 2 }, { name = "Ok", logo = 99, a = 1, b = 2 }, { name = "Ok", logo = 1, a = 1, b = 1 }, { name = "Ok", logo = 1.5, a = 1, b = 2 }, { name = 5, logo = 1, a = 1, b = 2 }, 7 } do assert(c:act(kim, "Create", bad, all) and not kim.d.crew, "bad team") end
	assert(c:act(kim, "update", {}, all) and c:act(kim, "Nope", nil, all) and c:act(kim, {}, nil, all))
	assert(not c:act(kim, "Create", look, all) and c:public(kim).captain and c:act(kim, "Create", look, all), "only one team")
	assert(c:act(eve, "Join", "t1", all), "nobody joins without being asked")
	assert(c:act(eve, "Invite", 2, all) and c:act(kim, "Invite", 77, all))
	assert(not c:act(kim, "Invite", 2, all) and asked[tim] == "t1" and c:act(kim, "Invite", 2, all), "do not ask all the time")
	playing[gus] = true; assert(c:act(kim, "Invite", 3, all)); playing[gus] = nil
	down = true; assert(c:act(tim, "Join", "t1", all) and not tim.d.crew); down = false
	clock += 21; c:act(kim, "Invite", 2, all)
	assert(not c:act(tim, "Join", "t1", all) and #c:public(kim).members == 2 and not c:public(tim).captain)
	assert(c:act(tim, "Edit", look, all) and c:act(tim, "Kick", 1, all) and c:act(tim, "Invite", 3, all) and c:act(kim, "Kick", 1, all), "only the captain")
	c:act(kim, "Invite", 3, all); clock += 100; assert(c:act(gus, "Join", "t1", all), "old invite")
	for i = 3, 10 do clock += 21; c:act(kim, "Invite", i, all); c:act(all[i], "Join", "t1", all) end
	assert(#saved.t1.members == Config.TEAM_MEMBERS and not all[9].d.crew, "no more than the limit")
	assert(not c:act(kim, "Kick", 3, all) and not gus.d.crew and not c:public(gus))
	local other = server() -- Kim goes to another server and changes the name there
	other:load(kim); assert(other:public(kim).name == "Ice Wolves")
	assert(not other:act(kim, "Edit", { name = "Fire Foxes", logo = 2, a = 1, b = 2 }, { kim }))
	c:load(tim); assert(c:public(tim).name == "Fire Foxes" and c:public(tim).logo == 2)
	assert(not c:won("t1") and saved.t1.wins == 1)
	assert(not other:act(kim, "Leave", nil, { kim }) and saved.t1.members[1].id == 2); c:load(tim); assert(c:public(tim).captain, "the next one is captain")
	gus.d.crew = "t1"; c:load(gus); assert(not gus.d.crew, "a kicked player does not come back")
	saved.t4 = { name = "Zed", members = { { id = 4, name = "P4" } }, logo = 1, a = 2, b = 3, wins = 0 }; c:act(eve, "Leave", nil, all); eve.d.crew = "t4"; c:load(eve)
	local crew, id = c:side({ "t1", "t4", "t1" }, nil); assert(id == "t1" and crew.name == "Fire Foxes")
	assert(select(2, c:side({ "t4", "t1" }, "t4")) == "t4" and c:side({ false, false }, "t1") == nil and c:side({}, nil) == nil)
	local back = Logos.read(Logos.write(crew)); assert(back.name == "Fire Foxes" and back.logo == 2 and back.a == 1 and back.b == 2 and Logos.read("") == nil)
	for i, p in all do if p.d.crew == "t1" then assert(not c:act(p, "Leave", nil, all)) end end
	assert(#saved.t1.members == 0 and c.list.t1 == nil, "an empty team is gone")
	-- the commentator says the team names
	local said = {}
	local v = require("../src/Commentator").new(Config, math.random, function(t) table.insert(said, t) end)
	v.teams = { "Ice Wolves", nil }; v:start(); v.tokens = 2; v:over(3, 1, "Kim")
	assert(string.find(said[1], "Ice Wolves.*Blue") and string.find(said[2], "Ice Wolves.*3 to 1.*layer of the match.*Kim"), said[2])
	v.tokens = 2; v:goal(1, { name = "Kim", team = 1 }, 0, 2, 0); assert(string.find(said[3], "for Ice Wolves") and #said[3] < 300)
	print("teams ok:", said[2])
end
-- spins
local count, rolls, d, since, worst = {0,0,0,0,0}, 300000, { pity = 0 }, 0, 0
for _ = 1, rolls do
	local _, r = Spins.roll(Config, d, math.random); count[r] += 1
	since += 1; if r >= 4 then worst = math.max(worst, since); since = 0 end
end
print("spin % incl. guarantee", count[1]/rolls*100, count[2]/rolls*100, count[3]/rolls*100, count[4]/rolls*100, count[5]/rolls*100, "longest wait", worst)
assert(worst <= Config.PITY)
for _, pity in { 0, 10, Config.PITY - 1 } do -- the chances on the screen must be the real ones, and make 100%
	local odds, got, all = Spins.odds(Config, { pity = pity }), {}, 0
	for _ = 1, 200000 do local id = Spins.roll(Config, { pity = pity }, math.random); got[id] = (got[id] or 0) + 1 end
	for id, chance in odds do all += chance; assert(math.abs((got[id] or 0) / 2000 - chance) < 0.5, id) end
	assert(math.abs(all - 100) < 1e-6)
end
print("shown chances are real")
local sum = 0; for _, r in Config.RARITIES do sum += r.chance end; assert(sum == 100)
