-- Reads the map numbers that art/make_models.py wrote (packed into ReplicatedStorage.Map by tools/build).

local HttpService = game:GetService("HttpService")
local map = HttpService:JSONDecode(script.Parent.Parent:WaitForChild("Map").Value)

local function vector(t)
	return Vector3.new(t[1], t[2], t[3])
end
local function vectors(list)
	local out = {}
	for i, p in list do
		out[i] = vector(p)
	end
	return out
end

local Layout = {
	path = vectors(map.path), patrol = vectors(map.patrol), patrolWave = vectors(map.patrolWave),
	cabins = {}, lamps = {}, joints = {}, places = map.places, walk = map.walk, water = map.water, pool = map.pool, tube = map.tube, top = map.top,
}
for i, c in map.cabins do
	Layout.cabins[i] = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(c[3]), 0) -- the door is on the -Z side
end
for i, l in map.lamps do
	Layout.lamps[i] = CFrame.new(l[1], 0, l[2]) * CFrame.Angles(0, math.rad(l[3]), 0)
end
for who, joints in map.joints do -- each mascot has its own joints
	Layout.joints[who] = {}
	for name, j in joints do
		Layout.joints[who][name] = { parent = j.parent, at = vector(j.at) }
	end
end
Layout.start = CFrame.new(-77, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
Layout.podium = CFrame.new(-16, -2, 0) * CFrame.Angles(0, math.rad(90), 0)

-- ---------- the wave pool ----------
local w = map.wave
Layout.gate = { x0 = map.gate[1], x1 = map.gate[2], z = map.gate[3] } -- in the north wall
Layout.wave = {
	x0 = w.x[1], x1 = w.x[2], north = w.z[1], beach = w.z[2], water = w.water,
	island = Vector3.new(w.island[1], w.water, w.island[2]), islandSize = w.island[3],
	mouth = { x0 = w.mouth[1], x1 = w.mouth[2], z = w.mouth[3] }, ring = vector(w.ring),
}

-- ---------- Penguin River ----------
local r = map.river
local function standing(list)
	local out = {}
	for i, p in list do
		out[i] = CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, math.rad(p[3]), 0)
	end
	return out
end
Layout.river = { doors = {}, high = r.doorHigh, statues = standing(r.statues), homes = standing(r.homes), patrol = vectors(r.patrol), water = r.water }
for i, d in r.doors do
	Layout.river.doors[i] = { x0 = d[1], x1 = d[2], z = d[3], mid = (d[1] + d[2]) / 2 }
end
Layout.glows = map.glows

-- The spot in front of the closest tunnel door (far = -5) or behind it (far = 6).
function Layout.door(at, far)
	local a, b = Layout.river.doors[1], Layout.river.doors[2]
	local door = if math.abs(at.X - a.mid) < math.abs(at.X - b.mid) then a else b
	return Vector3.new(door.mid, 0, door.z + far)
end

-- ---------- the staff basement ----------
local c = map.cellar
Layout.cellar = {
	x0 = c.x[1], x1 = c.x[2], z0 = c.z[1], z1 = c.z[2], floor = c.floor, patrol = vectors(c.patrol), patrolUp = {}, puddles = {}, costumes = {}, lights = c.lights, road = c.road,
	door = Vector3.new(c.door[1], 0, c.door[2]), landing = Vector3.new(c.stair[2] + 4, c.floor, (c.stair[3] + c.stair[4]) / 2), key = vector(c.key), exit = Vector3.new(c.exit[1], c.floor, c.exit[2]),
	chair = CFrame.new(c.chair[1], c.floor, c.chair[2]) * CFrame.Angles(0, math.rad(c.chair[3]), 0), dumpster = Vector3.new(c.dumpster[1], 0, c.dumpster[2]),
}
for i, p in c.puddles do
	Layout.cellar.puddles[i] = { at = Vector3.new(p[1], c.floor, p[2]), size = p[3] * 0.8 }
end
for i, p in c.costumes do
	Layout.cellar.costumes[i] = CFrame.new(p[1], c.floor + 0.35, p[2]) * CFrame.Angles(0, math.rad(p[3]), 0)
end
for _, place in Layout.patrol do -- up in the park he walks around the pool
	if place.Y == 0 then
		table.insert(Layout.cellar.patrolUp, place)
	end
end
Layout.hut = Layout.cellar.door - Vector3.new(6, 0, 0) -- in front of the door of the basement

-- ---------- the lobby: the parking lot in front of the park ----------
local l = map.lobby
Layout.lobby = {
	places = l.places, size = l.size, pads = {}, sign = l.sign, start = CFrame.new(l.start[1], 0, l.start[2]) * CFrame.Angles(0, math.rad(-90), 0),
	board = CFrame.new(l.board[1], 0, l.board[2]) * CFrame.Angles(0, math.rad(l.board[3]), 0), head = { at = vector(l.head.at), scale = l.head.scale },
}
local function frame(p, y)
	return CFrame.new(p[1], y, p[2]) * CFrame.Angles(0, math.rad(p[3]), 0)
end
Layout.lobby.shop = { at = frame(l.shop.at, 0), keeper = frame(l.shop.keeper, 0.5), counter = frame(l.shop.counter, 0), side = frame(l.shop.side, 0), dolls = {} }
for i, p in l.shop.dolls do
	Layout.lobby.shop.dolls[i] = frame(p, 0.7)
end
for i, p in l.pads do
	Layout.lobby.pads[i] = Vector3.new(p[1], 0, p[2])
end

Layout.ending = Vector3.new(0, 901.3, 0) -- the creek outside the park, hidden high up in the sky

-- `at` is the middle of a body, so about 3 above the floor.
function Layout.zone(at)
	local under = Layout.cellar
	return if at.Y < -1 and at.X > under.x0 - 1 and at.Z > under.z0 - 2 and at.Z < under.z1 + 2 then "Under" elseif at.Z < Layout.gate.z then "Wave" elseif at.Z > Layout.river.doors[1].z then "Tunnel" else "Park"
end

-- Is this player in the water of the wave pool? (`at` is the middle of their body)
function Layout.wet(at)
	local p = Layout.wave
	return at.X > p.x0 and at.X < p.x1 and at.Z < p.beach and at.Y < p.water + 2.3
end

return Layout
