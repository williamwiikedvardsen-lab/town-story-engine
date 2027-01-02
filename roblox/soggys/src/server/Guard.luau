-- The Lifeguard's brain. He can't see anything, but he hears every step.
-- He sleeps in the staff basement until he hears you, or until four o'clock. Then he also comes up into the park.
-- His own noise makes him deaf: while he snores, walks or swings his hook he hears much less than when he stands still and listens.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config).Guard
local Layout = require(Shared.Layout)
local Nav = require(Shared.Nav)
local Ride = require(Shared.Ride)

local Guard = {}
Guard.__index = Guard

function Guard.new(root, world, random)
	local self = setmetatable({ root = root, world = world, random = random }, Guard)
	self:reset()
	return self
end

-- A new night: back in his chair.
function Guard:reset()
	self.clock, self.time, self.heading, self.people, self.path, self.step = 0, 0, 0, {}, {}, 1
	self.at = Layout.cellar.chair.Position
	self:face(Layout.cellar.chair.LookVector, 1)
	self.up, self.goal, self.loud, self.truck = false, nil, 0, false
	self:set("Sleep")
	self:show()
end

function Guard:set(state, player)
	self.state, self.since, self.target = state, self.clock, player
	self.root:SetAttribute("State", state)
	self.root:SetAttribute("Target", if player then player.UserId else 0)
end

function Guard:show()
	self.root.CFrame = CFrame.new(self.at) * CFrame.Angles(0, self.heading, 0)
end

function Guard:face(direction, amount)
	if math.abs(direction.X) + math.abs(direction.Z) > 0.01 then
		local want = math.atan2(-direction.X, -direction.Z)
		self.heading += ((want - self.heading + math.pi) % (2 * math.pi) - math.pi) * amount
	end
end

function Guard:go(to)
	self.path, self.step = Nav.path(self.at, to, "guard"), 1
end

-- Walks along the path. Returns true at the end of it.
function Guard:walk(speed, dt)
	local left = speed * dt
	while left > 0 do
		local point = self.path[self.step]
		if not point then
			return true
		end
		local gap = point - self.at
		local far = gap.Magnitude
		self:face(gap, 1 - math.exp(-6 * dt))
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

-- ---------- ears ----------
-- How far away can you hear this person?
function Guard.loudness(person)
	if person.safe or person.hidden or Ride.inside(person.at) then
		return 0
	end
	local zone = Layout.zone(person.at)
	if zone ~= "Under" and zone ~= "Park" then
		return 0 -- he stays away from the wave pool and the ice tunnel
	end
	local loud = 0
	if person.moving > Config.Still then
		loud = person.moving * (if person.moving > 16 then Config.Run else Config.Walk)
		if zone == "Under" then
			for _, puddle in Layout.cellar.puddles do
				if math.abs(person.at.X - puddle.at.X) < puddle.size and math.abs(person.at.Z - puddle.at.Z) < puddle.size then
					loud *= Config.Splash
					break
				end
			end
		end
	end
	if math.abs(person.up or 0) > 17 then
		loud = math.max(loud, Config.Jump)
	end
	return loud
end

-- How well does he hear right now?
function Guard:ears()
	local ears = Config.Ears[self.state] or 1
	if self.state == "Sleep" then
		ears = if self:snoring(Config.Grace) then Config.Ears.Snore else Config.Ears.Sleep
	end
	if self.truck then
		ears *= 0.4 -- what a noise!
	end
	return ears
end

-- more: count this many seconds after the snoring too. It gives you a moment to stop.
function Guard:snoring(more)
	return self.state == "Sleep" and self.clock % Config.Snore[1] < Config.Snore[2] + (more or 0)
end

-- Something made a noise. Returns true if he heard it.
function Guard:noise(at, loud, player)
	if self.state == "Catch" then
		return false
	end
	local reach = loud * self:ears()
	if (Layout.zone(at) == "Under") ~= (self.at.Y < -2) then
		reach *= 0.55 -- through the floor
	end
	if (at - self.at).Magnitude > reach then
		return false
	end
	if Layout.zone(at) ~= "Under" and not self.up and self.time < Config.UpHour then
		at = Layout.cellar.landing -- he does not go outside yet, but he comes to the stairs
	end
	self.goal, self.loud, self.heard = at, loud, player
	if self.state == "Sleep" then
		self:set("Wake", player)
	elseif self.state ~= "Wake" and self.state ~= "Sweep" then
		if self.state ~= "Hunt" or self.target ~= player then
			self:set("Hunt", player)
			self.replan = 0
		end
	end
	return true
end

function Guard:listen()
	for _, person in self.people do
		local loud = Guard.loudness(person)
		if loud > 0 and self:noise(person.at, loud, person.player) then
			return
		end
	end
end

-- ---------- what he does ----------
-- The next place on his round. He likes to be somewhere near the players.
function Guard:round()
	local places = Layout.cellar.patrol
	if self.time >= Config.UpHour then
		places = Layout.cellar.patrolUp
	end
	local best, score = nil, -math.huge
	for _, place in places do
		local near = math.huge
		for _, person in self.people do
			near = math.min(near, (person.at - place).Magnitude)
		end
		local good = (if near < 400 then -math.abs(near - 28) else 0) + self.random:NextNumber() * 40
		if (place - self.at).Magnitude > 9 and good > score then
			best, score = place, good
		end
	end
	return best
end

function Guard:catch(person)
	self:face(person.at - self.at, 1)
	self:set("Catch", person.player)
	self.world.catch(person.player, "Guard")
end

-- Is somebody this close to him?
function Guard:touching(reach)
	for _, person in self.people do
		local gap = person.at - self.at
		if not person.safe and not person.hidden and Vector3.new(gap.X, 0, gap.Z).Magnitude < reach and gap.Y > -3 and gap.Y < 9
			and self.world.clear(self.at + Vector3.new(0, 4, 0), person.at) then
			return person
		end
	end
	return nil
end

local act = {}

function act.Sleep(self)
	if self.time >= Config.UpHour then
		self:set("Wake")
	end
end

function act.Wake(self)
	if self.clock - self.since > Config.WakeSeconds then
		local spot = Nav.nearest(self.at + Layout.cellar.chair.LookVector * 5)
		self.at = Nav.spots[spot]
		if self.goal then
			self:set("Hunt", self.heard)
			self.replan = 0
		else
			self:set("Walk")
			self.path = {}
		end
	end
end

function act.Walk(self, dt)
	if #self.path == 0 or self:walk(Config.Slow + self:late(), dt) then
		if #self.path > 0 then
			self.path = {}
			self:set("Listen")
			self.pause = Config.Listen[1] + self.random:NextNumber() * (Config.Listen[2] - Config.Listen[1])
			return
		end
		if self.time >= Config.UpHour and not self.up then
			self.up = true -- here he comes
			self.root:SetAttribute("Whistle", (self.root:GetAttribute("Whistle") or 0) + 1)
			self:go(Layout.hut)
			return
		end
		local place = self:round()
		if place then
			self:go(place)
		end
	end
end

-- Completely still. Now he hears everything.
function act.Listen(self)
	if self.clock - self.since > self.pause then
		self:set("Walk")
		self.path = {}
	end
end

function act.Hunt(self, dt)
	if self.replan <= self.clock then
		self.replan = self.clock + 0.3
		self:go(self.goal)
	end
	if self:walk((if self.loud > 50 then Config.Fast else Config.Hunt) + self:late(), dt) then
		self:set("Sweep", self.target)
		self.swung = false
	end
end

-- He swings his long hook through the dark.
function act.Sweep(self)
	local s = self.clock - self.since
	if s > 0.55 and s < 1.25 then
		local person = self:touching(Config.Sweep)
		if person then
			self:catch(person)
			return
		end
	end
	if s > 1.8 then
		self.goal = nil
		self:set("Listen")
		self.pause = Config.Listen[2]
	end
end

function act.Catch(self)
	if self.clock - self.since > 2.4 then
		self.goal = nil
		self:set("Walk")
		self.path = {}
	end
end

function Guard:late()
	return math.max(0, self.time - 3) * Config.PerHour
end

function Guard:update(dt, time)
	self.clock += dt
	self.time = time
	if time < Config.WakeHour then
		return
	end
	self.root:SetAttribute("Snores", self:snoring())
	self.people = self.world.people()
	if self.state ~= "Catch" then
		self:listen()
	end
	act[self.state](self, dt)
	if self.state == "Walk" or self.state == "Listen" or self.state == "Hunt" then
		local person = self:touching(Config.Touch)
		if person then
			self:catch(person)
		end
	end
	self:show()
end

return Guard
