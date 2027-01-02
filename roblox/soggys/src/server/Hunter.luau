-- Soggy's brain. The server moves one invisible part; every player's computer draws the duck on top of it.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config).Soggy
local Layout = require(Shared.Layout)
local Nav = require(Shared.Nav)
local Ride = require(Shared.Ride)

local Hunter = {}
Hunter.__index = Hunter

local EYES = Vector3.new(0, 8, 0)

-- world.people() gives a list of { player, at, moving, hidden, torch, shine, safe }. world.clear(a, b) says if nothing is in the way.
function Hunter.new(root, world, random)
	local self = setmetatable({ root = root, world = world, random = random }, Hunter)
	self:reset()
	return self
end

-- A new night: back on the podium, as if nothing happened.
function Hunter:reset()
	self.clock, self.hour, self.heat, self.lonely, self.heading = 0, 0, 0, 0, 0
	self.path, self.step, self.people = {}, 1, {}
	self.pause, self.stare, self.arrived, self.found, self.places = nil, nil, false, false, {}
	self.at = Layout.podium.Position
	self:face(Layout.podium.LookVector, 1)
	self:set("Statue")
	self:show()
end

function Hunter:set(state, player)
	self.state, self.since, self.target = state, self.clock, player
	self.path, self.step, self.replan = {}, 1, 0
	self.root:SetAttribute("State", state)
	self.root:SetAttribute("Target", if player then player.UserId else 0)
end

function Hunter:show()
	self.root.CFrame = CFrame.new(self.at) * CFrame.Angles(0, self.heading, 0)
end

-- Turns toward a direction. amount 1 is instantly.
function Hunter:face(direction, amount)
	if math.abs(direction.X) + math.abs(direction.Z) > 0.01 then
		local want = math.atan2(-direction.X, -direction.Z)
		local gap = (want - self.heading + math.pi) % (2 * math.pi) - math.pi
		self.heading += gap * amount
	end
end

function Hunter:go(to)
	self.path, self.step = Nav.path(self.at, to), 1
end

-- Walks along the path. Returns true at the end of it.
function Hunter:walk(speed, dt)
	local left = speed * dt
	while left > 0 do
		local point = self.path[self.step]
		if not point then
			return true
		end
		local gap = point - self.at
		local far = gap.Magnitude
		self:face(gap, 1 - math.exp(-9 * dt))
		if far <= left then
			self.at = point
			self.step += 1
			left -= far
		else
			self.at += gap / far * left
			left = 0
		end
	end
	return false
end

function Hunter:looking()
	return Vector3.new(-math.sin(self.heading), 0, -math.cos(self.heading))
end

-- He is too tall for the tunnel, and he never goes into the basement. If you go in there, he only comes to the door.
local function reachable(at)
	local zone = Layout.zone(at)
	return if zone == "Tunnel" then Layout.door(at, -5) elseif zone == "Under" then Layout.hut else at
end

function Hunter:sees(person)
	if person.hidden or person.safe or Ride.inside(person.at) or Layout.zone(person.at) == "Tunnel" or Layout.zone(person.at) == "Under" then
		return false
	end
	local gap = person.at - self.at
	local far = gap.Magnitude
	if far > (if person.torch then Config.SeeLight * (person.shine or 1) else Config.SeeDark) then
		return false
	end
	if far > Config.Feel and self:looking():Dot(gap.Unit) < 0.1 then
		return false -- behind him
	end
	return self.world.clear(self.at + EYES, person.at + Vector3.new(0, 1.5, 0))
end

function Hunter:person(player)
	for _, person in self.people do
		if person.player == player then
			return person
		end
	end
	return nil
end

-- A new place to walk to. He stays around the players, and the longer he has not seen anyone, the closer he comes.
function Hunter:wander(away)
	local best, score = nil, -math.huge
	local ideal = math.max(0, 45 - (self.clock - self.lonely) * 0.8)
	local places = Layout.patrol
	if self.hour >= 1 then -- the gate is open
		places = table.move(Layout.patrolWave, 1, #Layout.patrolWave, #places + 1, table.clone(places))
	end
	for _, place in places do
		local near = math.huge
		for _, person in self.people do
			near = math.min(near, (person.at - place).Magnitude)
		end
		local good = if away then math.min(near, 200) else -math.abs(near - ideal)
		good += self.random:NextNumber() * 30
		if (place - self.at).Magnitude > 12 and good > score then
			best, score = place, good
		end
	end
	return best
end

-- Did he see this player go into a cabin?
function Hunter:knows(player)
	return self.target == player and self.state == "Chase" and self.clock - self.seenAt < 0.8
end

function Hunter:lookAround(at)
	self:set("Search")
	self.places = { at }
	local door = Layout.door(at, -5)
	if (door - at).Magnitude < 4 then
		self.places[1] = { door, Layout.door(at, 6) } -- he bends down and looks into the tunnel
	end
	-- also check the closest cabin and somewhere nearby
	local closest, gap = nil, 45
	for _, cabin in Layout.cabins do
		local door = (cabin * CFrame.new(0, 0, -6.5)).Position
		local far = (door - at).Magnitude
		if far < gap and Layout.zone(door) == Layout.zone(at) then
			closest, gap = { door, cabin.Position }, far
		end
	end
	if closest then
		table.insert(self.places, closest)
	end
	local angle = self.random:NextNumber() * 6.28
	table.insert(self.places, at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 16)
	self.pause = 0
end

function Hunter:catch(player)
	self:set("Catch", player)
	self.world.catch(player, "Soggy")
end

local act = {}

function act.Statue(self, dt)
	for _, person in self.people do
		if (person.at - self.at).Magnitude < Config.WakeNear then
			self.heat += dt
			break
		end
	end
	if self.heat > Config.WakeAfter or (#self.people > 0 and self.clock > 75) then
		self:set("Gone")
		self.world.blackout()
	end
end

-- The lights are out. When they come back, he is not on the podium any more.
function act.Gone(self)
	if self.clock - self.since > 0.7 then
		local place = self:wander(true)
		self.at = Nav.spots[Nav.nearest(place)]
		self.lonely = self.clock
		self:set("Patrol")
	end
end

function act.Patrol(self, dt)
	if self.pause and self.pause > self.clock then
		return
	end
	if #self.path == 0 or self:walk(Config.Walk + self.hour * Config.PerHour, dt) then
		if #self.path > 0 then
			self.pause = self.clock + 1 + self.random:NextNumber() * 2.5
		end
		local place = self:wander(false)
		if place then
			self:go(place)
		end
	end
end

function act.Search(self, dt)
	if self.pause > self.clock then
		if self.stare then
			self:face(self.stare - self.at, 1 - math.exp(-4 * dt))
		end
		return
	end
	if #self.path == 0 or self:walk(Config.Search + self.hour * Config.PerHour, dt) then
		if self.arrived then
			self.arrived = false
			self.pause = self.clock + (if self.stare then 3.2 else 1.6)
			self.path = {}
			return
		end
		local place = table.remove(self.places, 1)
		if not place then
			self:set("Patrol")
			return
		end
		self.stare = if type(place) == "table" then place[2] else nil
		self.arrived = true
		self:go(if type(place) == "table" then place[1] else place)
	end
end

function act.Notice(self, dt)
	local person = self:person(self.target)
	if person then
		self:face(person.at - self.at, 1 - math.exp(-10 * dt))
	end
	if self.clock - self.since > 0.9 then
		local player = self.target
		self:set("Chase", player)
		self.seenAt = self.clock
		self.seen = person and reachable(person.at) or self.at
	end
end

function act.Chase(self, dt)
	local person = self:person(self.target)
	if not person or person.safe then
		self:set("Patrol")
		return
	end
	if self.found and not person.hidden then
		self.found = false
	end
	if self.found then -- you hid while he was watching
		if #self.path == 0 or self:walk(Config.Chase, dt) then
			self:face(person.at - self.at, 1)
			self:catch(person.player)
		end
		return
	end
	if person.hidden and self:knows(person.player) then
		self.found = true
		self:go((person.hidden * CFrame.new(0, 0, -5.5)).Position)
		return
	end
	local sees = self:sees(person)
	if sees then
		self.seenAt, self.seen = self.clock, person.at
	elseif self.clock - self.seenAt < 1.2 and not person.hidden then
		self.seen = reachable(person.at) -- he can guess where you went for a moment
	end

	if Ride.inside(person.at) and (self.at - Ride.top).Magnitude < 16 then
		self:set("Slide", person.player) -- he comes after you!
		self.ride = 0
		return
	end

	if self.replan <= self.clock then
		self.replan = self.clock + 0.25
		self:go(self.seen)
	end
	local speed = math.min(Config.ChaseMost, Config.Chase + (self.clock - self.since) * Config.ChaseGain) + self.hour * Config.PerHour
	local stopped = self:walk(speed, dt)
	local gap = person.at - self.at
	local flat = Vector3.new(gap.X, 0, gap.Z).Magnitude
	-- if he can't get any closer (you are standing on something), he stretches his long arms
	local reach = if stopped then 9.5 else Config.Reach
	if sees and flat < reach and gap.Y > -4 and gap.Y < (if stopped then 13 else 8) then
		self:face(gap, 1)
		self:catch(person.player)
	elseif self.clock - self.seenAt > Config.Forget or (stopped and not sees and self.clock - self.seenAt > 1.5) then
		self:lookAround(self.seen)
	end
end

function act.Slide(self, dt)
	self.ride += Config.Slide * dt
	if self.ride < Ride.length then
		local frame = Ride.frame(self.ride, Config.Slide, 3)
		self.at = frame.Position
		self.root.CFrame = frame
		return true
	end
	local player = self.target
	self.at = Nav.spots[Nav.nearest(Ride.out - Vector3.new(0, 6, 0))]
	local _, out = Ride.at(Ride.length)
	self:face(out, 1)
	self:set("Chase", player)
	self.seenAt, self.seen = self.clock - 1.3, self.at + out * 20
	return false
end

function act.Catch(self)
	if self.clock - self.since > 2.2 then
		self:set("Patrol")
		self.lonely = self.clock
		local place = self:wander(true)
		if place then
			self:go(place)
		end
	end
end

local ALERT = { Patrol = true, Search = true }

function Hunter:update(dt)
	self.clock += dt
	self.people = self.world.people()
	if ALERT[self.state] then
		local closest, gap = nil, math.huge
		for _, person in self.people do
			local far = (person.at - self.at).Magnitude
			if far < gap and self:sees(person) then
				closest, gap = person, far
			elseif person.moving > 16 and far < Config.Hear and not person.safe and not Ride.inside(person.at) and self.state == "Patrol" then
				self:lookAround(reachable(person.at)) -- he heard you running
				self.root:SetAttribute("Heard", (self.root:GetAttribute("Heard") or 0) + 1)
			end
		end
		if closest then
			self.found, self.lonely = false, self.clock
			self:set("Notice", closest.player)
		end
	end
	if not act[self.state](self, dt) then
		self:show()
	end
end

return Hunter
