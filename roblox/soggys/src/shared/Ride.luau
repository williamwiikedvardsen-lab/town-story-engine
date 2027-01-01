-- The line down the middle of the slide.

local Layout = require(script.Parent.Layout)
local path = Layout.path

local Ride = {}
local far = { 0 }
for i = 2, #path do
	far[i] = far[i - 1] + (path[i] - path[i - 1]).Magnitude
end
Ride.length = far[#path]
Ride.top = path[1]
Ride.out = path[#path]

-- The place s studs down the slide, and which way it goes there.
function Ride.at(s)
	s = math.clamp(s, 0, Ride.length)
	local i = math.clamp(math.floor(s / Ride.length * (#path - 1)) + 1, 1, #path - 1)
	while i > 1 and far[i] > s do
		i -= 1
	end
	while i < #path - 1 and far[i + 1] < s do
		i += 1
	end
	local t = (s - far[i]) / (far[i + 1] - far[i])
	local a, b = path[math.max(1, i - 1)], path[math.min(#path, i + 2)]
	local before, after = (path[i + 1] - a).Unit, (b - path[i]).Unit
	return path[i]:Lerp(path[i + 1], t), before:Lerp(after, t).Unit
end

-- Something lying `down` studs below the middle of the tube, leaning into turns when it goes fast.
function Ride.frame(s, speed, down)
	local at, ahead = Ride.at(s)
	local _, later = Ride.at(s + 4)
	local _, earlier = Ride.at(s - 4)
	local right = ahead:Cross(Vector3.yAxis).Unit
	local bend = (later - earlier):Dot(right) / 8 -- how sharply it turns
	local lean = math.atan(bend * speed * speed / 120)
	local frame = CFrame.lookAlong(at, ahead) * CFrame.Angles(0, 0, -lean)
	return frame * CFrame.new(0, -down, 0)
end

-- How steep it is here (1 is straight down).
function Ride.slope(s)
	local _, ahead = Ride.at(s)
	return -ahead.Y
end

-- The closest spot on the slide: how far down it is, and how far away it is from `at`.
function Ride.near(at)
	local best, where = math.huge, 0
	for i, p in path do
		local gap = (p - at).Magnitude
		if gap < best then
			best, where = gap, far[i]
		end
	end
	return where, best
end

-- Is this place inside the tube?
function Ride.inside(at)
	local s, gap = Ride.near(at)
	return gap < Layout.tube and s > 2 and s < Ride.length - 4
end

return Ride
