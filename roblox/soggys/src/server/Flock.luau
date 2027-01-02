-- The brain of the five penguins. They stand as still as plastic, until nobody looks at them.
-- Each player's computer tells which penguins are on its screen (see Main), so this only has to move the others.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config).Penguins
local Layout = require(Shared.Layout)
local Nav = require(Shared.Nav)
local Ride = require(Shared.Ride)

local Flock = {}
Flock.__index = Flock

local EYES = Vector3.new(0, 4.5, 0)

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

function Flock.new(folder, world, random)
	local self = setmetatable({ world = world, random = random, birds = {} }, Flock)
	for i, home in Layout.river.homes do
		self.birds[i] = { number = i, bit = 2 ^ (i - 1), root = folder:WaitForChild("Penguin" .. i), home = home }
	end
	self:reset()
	return self
end

-- Back to their places in the parade.
function Flock:reset()
	self.clock, self.dark, self.nextBlink = 0, 0, nil
	for _, bird in self.birds do
		bird.at = bird.home.Position
		bird.heading = math.atan2(-bird.home.LookVector.X, -bird.home.LookVector.Z)
		bird.path, bird.step, bird.replan, bird.still, bird.rest, bird.prey = {}, 1, 0, 0, 0, nil
		self:show(bird)
	end
end

function Flock:show(bird)
	bird.root.CFrame = CFrame.new(bird.at) * CFrame.Angles(0, bird.heading, 0)
end

function Flock:face(bird, direction, amount)
	if math.abs(direction.X) + math.abs(direction.Z) > 0.01 then
		local want = math.atan2(-direction.X, -direction.Z)
		local gap = (want - bird.heading + math.pi) % (2 * math.pi) - math.pi
		bird.heading += gap * amount
	end
end

-- Walks toward a place. Returns true when it is there.
function Flock:go(bird, to, speed, dt)
	if self.clock >= bird.replan or #bird.path == 0 then
		bird.replan = self.clock + 0.4 + self.random:NextNumber() * 0.3
		if not bird.to or (bird.to - to).Magnitude > 2 or not bird.path[bird.step] then
			bird.to = to
			bird.path, bird.step = Nav.path(bird.at, to, "small"), 1
		end
	end
	local left = speed * dt
	while left > 0 do
		local point = bird.path[bird.step]
		if not point then
			bird.to = nil
			return true
		end
		local gap = point - bird.at
		local far = gap.Magnitude
		self:face(bird, gap, 1 - math.exp(-10 * dt))
		if far <= left then
			bird.at = point
			bird.step += 1
			left -= far
		else
			bird.at += gap / far * left
			left = 0
		end
	end
	return false
end

-- May this one leave the tunnel already?
function Flock:free(bird)
	return self.time >= Config.Out[bird.number]
end

-- Who does it want? The closest one it knows about. They don't follow you into the deep water: that is where Chomps lives.
function Flock:choose(bird)
	local best, found = Config.Notice, nil
	for _, person in self.people do
		if not person.hidden and not person.safe and not Ride.inside(person.at) and not Layout.wet(person.at) and Layout.zone(person.at) ~= "Under" then
			local far = (person.at - bird.at).Magnitude
			local near = Layout.zone(person.at) == "Tunnel" or self:free(bird) or (person.at - Layout.door(person.at, -5)).Magnitude < 22
			if far < best and near then
				best, found = far, person
			end
		end
	end
	bird.prey, bird.far = found, best
end

-- Nobody around: it goes to stand somewhere else, not too far from the players.
function Flock:wander(bird, dt)
	if bird.rest > self.clock then
		return
	end
	if not bird.goal then
		local places, ideal = Layout.river.patrol, 0
		if self:free(bird) then
			places, ideal = table.clone(Layout.patrol), 30
			table.move(Layout.patrolWave, 1, #Layout.patrolWave, #places + 1, places)
		end
		local score = -math.huge
		for _, place in places do
			local near = math.huge
			for _, person in self.people do
				near = math.min(near, (person.at - place).Magnitude)
			end
			local good = self.random:NextNumber() * 30 - (if ideal > 0 and near < 1000 then math.abs(near - ideal) else 0)
			if good > score then
				score, bird.goal = good, place
			end
		end
	end
	if self:go(bird, bird.goal, Config.Creep + 2, dt) then
		bird.goal = nil
		bird.rest = self.clock + 4 + self.random:NextNumber() * 7
	end
end

-- Every now and then the old lights in the tunnel go out for a moment. Then nobody sees anything...
function Flock:blink()
	local inside = false
	for _, bird in self.birds do
		inside = inside or (bird.prey ~= nil and Layout.zone(bird.prey.at) == "Tunnel")
	end
	local a, b = Config.BlinkEvery[1], Config.BlinkEvery[2]
	if not inside then
		self.nextBlink = nil
	elseif not self.nextBlink then
		self.nextBlink = self.clock + a * 0.6
	elseif self.clock > self.nextBlink then
		self.nextBlink = self.clock + a + self.random:NextNumber() * (b - a)
		self.dark = self.clock + Config.BlinkSeconds
		self.world.blink()
	end
end

-- time is the time in the park: 2.5 means half past two.
function Flock:update(dt, time)
	self.clock += dt
	self.time = time
	if time < Config.WakeHour then
		return
	end
	self.people = self.world.people()
	local order = table.clone(self.birds)
	for _, bird in self.birds do
		self:choose(bird)
	end
	table.sort(order, function(a, b)
		return a.far < b.far or (a.far == b.far and a.number < b.number)
	end)
	self:blink()
	local dark = self.clock < self.dark
	local most = Config.Most + math.floor(time) - Config.WakeHour
	local busy = {}
	for _, bird in order do
		local seen = false
		for _, person in self.people do
			seen = seen or bit32.btest(person.look, bird.bit)
		end
		if seen and not dark then
			bird.still = self.clock + Config.Pause + self.random:NextNumber() * Config.Hesitate
		end
		local person = bird.prey
		local hunts = false
		if person then
			bird.goal = nil
			busy[person.player] = (busy[person.player] or 0) + 1
			hunts = busy[person.player] <= most
		end
		if dark or self.clock >= bird.still then
			if person then
				self:hunt(bird, person, hunts, dark, dt)
			else
				self:wander(bird, dt)
			end
			self:show(bird)
		end
	end
end

function Flock:hunt(bird, person, hunts, dark, dt)
	local gap = person.at - bird.at
	local far = flat(gap).Magnitude
	if hunts and not dark and far < Config.Reach and math.abs(gap.Y - 3) < 4.5 and self.world.clear(bird.at + EYES, person.at + Vector3.new(0, 1.5, 0)) then
		self:face(bird, gap, 1)
		for _, other in self.birds do
			other.still = self.clock + 3
		end
		self.world.catch(person.player, "Penguins")
		return
	end
	local stop = if not hunts then Config.Watch elseif dark then 5.5 else Config.Reach * 0.8
	if far > stop or math.abs(gap.Y - 3) > 4.5 then
		for _, other in self.birds do -- they don't walk through each other
			if other ~= bird and other.prey and other.prey.player == person.player and other.far < bird.far and flat(other.at - bird.at).Magnitude < 2.7 and bird.far < 25 then
				self:face(bird, gap, 1)
				return
			end
		end
		local to = person.at - Vector3.new(0, 3, 0)
		if Layout.zone(to) ~= "Tunnel" and not self:free(bird) then
			to = Layout.door(to, 4) -- it may not go out yet, so it stands in the door
		end
		local brave = math.clamp((self.clock - bird.still - 1) / 2.5, 0, 1) -- how long nobody looked
		local speed = if dark then Config.Creep elseif far < Config.Near then Config.Creep + Config.Follow * person.moving + Config.Brave * brave else Config.Walk + (self.time - Config.WakeHour) * Config.PerHour
		self:go(bird, to, speed, dt)
	end
	if far < Config.Near + 10 then
		self:face(bird, gap, 1)
	end
end

return Flock
