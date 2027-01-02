--!native
-- Finds the way for Soggy and the penguins. Uses a grid of spots they fit in, made together with the map.

local Layout = require(script.Parent.Layout)

local Nav = {}
local CELL = 2
local spots, cells, links = {}, {}, {}

local function key(x, z)
	return x * 1000 + z
end
do
	local walk = Layout.walk
	for i = 1, #walk, 3 do
		local spot = #spots + 1
		spots[spot] = Vector3.new(walk[i], walk[i + 1], walk[i + 2])
		local k = key(walk[i], walk[i + 2])
		cells[k] = cells[k] or {}
		table.insert(cells[k], spot)
	end
	local function beside(spot, dx, dz)
		local p = spots[spot]
		for _, other in cells[key(p.X + dx, p.Z + dz)] or {} do
			if math.abs(spots[other].Y - p.Y) < 1.7 then
				return other
			end
		end
		return nil
	end
	for spot in spots do
		local mine = {}
		for _, d in { { CELL, 0 }, { -CELL, 0 }, { 0, CELL }, { 0, -CELL } } do
			local other = beside(spot, d[1], d[2])
			if other then
				table.insert(mine, { other, 2 })
			end
		end
		for _, d in { { CELL, CELL }, { CELL, -CELL }, { -CELL, CELL }, { -CELL, -CELL } } do
			local a, b = beside(spot, d[1], 0), beside(spot, 0, d[2])
			local corner = a and b and beside(a, 0, d[2])
			if corner then
				table.insert(mine, { corner, 2.83 })
			end
		end
		links[spot] = mine
	end
end
Nav.spots = spots

-- While the gate to the wave pool is closed, nobody walks through it.
local doorway, shut = {}, true
for spot, p in spots do
	local gate = Layout.gate
	if math.abs(p.Z - gate.z) < 3 and p.X > gate.x0 - 1 and p.X < gate.x1 + 1 then
		doorway[spot] = true
	end
end
function Nav.gate(open)
	shut = not open
end

-- The doors of the tunnel: too low for Soggy, and closed for everybody until two o'clock.
local low, closed = {}, true
for spot, p in spots do
	for _, door in Layout.river.doors do
		if math.abs(p.Z - door.z) < 3 and p.X > door.x0 - 1 and p.X < door.x1 + 1 then
			low[spot] = true
		end
	end
end
function Nav.tunnel(open)
	closed = not open
end

-- The door of the staff basement. Only the Lifeguard goes through it.
local stairs, locked = {}, true
for spot, p in spots do
	local door = Layout.cellar.door
	if p.X > door.X - 0.5 and p.X < door.X + 4 and math.abs(p.Z - door.Z) < 4 then
		stairs[spot] = true
	end
end
function Nav.cellar(open)
	locked = not open
end

-- The closest spot to a place. Being on the wrong floor counts a lot.
function Nav.nearest(at)
	local cx, cz = math.round(at.X / CELL) * CELL, math.round(at.Z / CELL) * CELL
	local best, found = math.huge, nil
	for ring = 0, 12 do
		for dx = -ring, ring do
			for dz = -ring, ring do
				if math.max(math.abs(dx), math.abs(dz)) == ring then
					for _, spot in cells[key(cx + dx * CELL, cz + dz * CELL)] or {} do
						local p = spots[spot]
						local gap = Vector3.new(p.X - at.X, (p.Y - at.Y) * 2, p.Z - at.Z).Magnitude
						if gap < best then
							best, found = gap, spot
						end
					end
				end
			end
		end
		if found and best < (ring + 1) * CELL then
			break
		end
	end
	return found
end

-- Can he walk in a straight line from a to b?
function Nav.straight(a, b)
	local gap = b - a
	local flat = Vector3.new(gap.X, 0, gap.Z).Magnitude
	local steps = math.ceil(flat)
	for i = 1, steps - 1 do
		local p = a + gap * (i / steps)
		local good = false
		for _, spot in cells[key(math.round(p.X / CELL) * CELL, math.round(p.Z / CELL) * CELL)] or {} do
			if math.abs(spots[spot].Y - p.Y) < 1.1 then
				good = true
				break
			end
		end
		if not good then
			return false
		end
	end
	return true
end

-- The way from one place to another, as a list of points. who = "small" fits through the low doors, "guard" may go into the basement, "player" can do both. Uses A*, which always tries the most promising spot first.
function Nav.path(from, to, who)
	local start, goal = Nav.nearest(from), Nav.nearest(to)
	if not start or not goal then
		return {}
	end
	local target = spots[goal]
	local narrow = closed or (who ~= "small" and who ~= "player")
	local upstairs = locked or (who ~= "guard" and who ~= "player")
	local heap, size = { start }, 1
	local score, cost, came, done = { [start] = 0 }, { [start] = 0 }, {}, {}
	while size > 0 do
		local now = heap[1]
		heap[1] = heap[size]
		heap[size] = nil
		size -= 1
		local i = 1
		while true do
			local small, l = i, i * 2
			if l <= size and score[heap[l]] < score[heap[small]] then
				small = l
			end
			if l + 1 <= size and score[heap[l + 1]] < score[heap[small]] then
				small = l + 1
			end
			if small == i then
				break
			end
			heap[i], heap[small] = heap[small], heap[i]
			i = small
		end
		if now == goal then
			break
		end
		if not done[now] then
			done[now] = true
			for _, link in links[now] do
				local other, more = link[1], cost[now] + link[2]
				if not done[other] and not (shut and doorway[other]) and not (narrow and low[other]) and not (upstairs and stairs[other]) and more < (cost[other] or math.huge) then
					cost[other], came[other] = more, now
					score[other] = more + (spots[other] - target).Magnitude * 1.25 -- a bit greedy, which is much faster
					size += 1
					heap[size] = other
					local j = size
					while j > 1 and score[heap[j // 2]] > score[heap[j]] do
						heap[j], heap[j // 2] = heap[j // 2], heap[j]
						j //= 2
					end
				end
			end
		end
	end
	if start ~= goal and not came[goal] then
		return {}
	end
	local way, spot = {}, goal
	while spot do
		table.insert(way, 1, spots[spot])
		spot = came[spot]
	end
	-- cut corners wherever he can walk straight
	local short, at, i = {}, from, 1
	while i <= #way do
		local last = i
		for j = math.min(#way, i + 14), i + 1, -1 do
			if Nav.straight(at, way[j]) then
				last = j
				break
			end
		end
		at = way[last]
		table.insert(short, at)
		i = last + 1
	end
	return short
end

return Nav
