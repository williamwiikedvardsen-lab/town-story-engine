-- Reads the map numbers that art/make_models.py wrote (packed into ReplicatedStorage.Map by tools/build).

local HttpService = game:GetService("HttpService")
local map = HttpService:JSONDecode(script.Parent.Parent:WaitForChild("Map").Value)

local function vector(t)
	return Vector3.new(t[1], t[2], t[3])
end

local Layout = { path = {}, patrol = {}, cabins = {}, lamps = {}, joints = {}, places = map.places, walk = map.walk, water = map.water, pool = map.pool, tube = map.tube, top = map.top }
for i, p in map.path do
	Layout.path[i] = vector(p)
end
for i, p in map.patrol do
	Layout.patrol[i] = vector(p)
end
for i, c in map.cabins do
	Layout.cabins[i] = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(c[3]), 0) -- the door is on the -Z side
end
for i, l in map.lamps do
	Layout.lamps[i] = CFrame.new(l[1], 0, l[2]) * CFrame.Angles(0, math.rad(l[3]), 0)
end
for name, j in map.joints do
	Layout.joints[name] = { parent = j.parent, at = vector(j.at) }
end
Layout.start = CFrame.new(-77, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
Layout.podium = CFrame.new(-16, -2, 0) * CFrame.Angles(0, math.rad(90), 0)

return Layout
