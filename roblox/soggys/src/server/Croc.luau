-- The brain of Chomps. He lives in the wave pool and is as good as blind, but he feels every move you make in the water.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config).Chomps
local Layout = require(Shared.Layout)

local Croc = {}
Croc.__index = Croc

local pool = Layout.wave
local WEST, EAST, NORTH, SHORE = pool.x0 + 5, pool.x1 - 5, pool.north + 10, -112 -- where the water is deep enough for him
local ROUND = pool.islandSize + 6.5 -- he swims around the island

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function inside(at)
	local p = Vector3.new(math.clamp(at.X, WEST, EAST), pool.water, math.clamp(at.Z, NORTH, SHORE))
	local out = flat(p - pool.island)
	if out.Magnitude < ROUND then
		p = pool.island + (if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis) * ROUND
	end
	return p
end

function Croc.new(root, world, random)
	local self = setmetatable({ root = root, world = world, random = random }, Croc)
	self:reset()
	return self
end

function Croc:reset()
	self.clock, self.hour, self.heading, self.pause, self.people = 0, 0, 0, 0, {}
	self.waves, self.bored = false, false
	self.at = inside(Vector3.new(20, 0, -165))
	self.goal = self.at
	self:set("Sleep")
	self:show()
end

function Croc:set(state, player)
	self.state, self.since, self.target = state, self.clock, player
	self.root:SetAttribute("State", state)
	self.root:SetAttribute("Target", if player then player.UserId else 0)
end

function Croc:show()
	self.root.CFrame = CFrame.new(self.at) * CFrame.Angles(0, self.heading, 0)
end

function Croc:face(direction, amount)
	if math.abs(direction.X) + math.abs(direction.Z) > 0.01 then
		local want = math.atan2(-direction.X, -direction.Z)
		local gap = (want - self.heading + math.pi) % (2 * math.pi) - math.pi
		self.heading += gap * amount
	end
end

-- Swims toward a place, around the island. Returns how far is left.
function Croc:swim(to, speed, dt)
	local gap = flat(to - self.at)
	local far = gap.Magnitude
	if far < 0.5 then
		return far
	end
	local way = gap.Unit
	local toIsland = flat(pool.island - self.at)
	local ahead = toIsland:Dot(way)
	if ahead > 0 and ahead < far and (toIsland - way * ahead).Magnitude < ROUND then
		-- the island is in the way: go along its edge, on the shorter side
		local side = Vector3.new(-toIsland.Z, 0, toIsland.X).Unit
		if side:Dot(way) < 0 then
			side = -side
		end
		local close = math.clamp(1 - (toIsland.Magnitude - ROUND) / 14, 0, 1)
		way = (way * (1 - close) + side * close).Unit
	end
	self.at = inside(self.at + way * math.min(far, speed * dt))
	self:face(way, 1 - math.exp(-4 * dt))
	return flat(to - self.at).Magnitude
end

function Croc:person(player)
	for _, person in self.people do
		if person.player == player then
			return person
		end
	end
	return nil
end

-- Does he feel this player? Only when they move in the water, and never while the wave machine runs.
function Croc:feels(person)
	if self.waves or person.safe or person.moving < 2.5 or not Layout.wet(person.at) then
		return false
	end
	return flat(person.at - self.at).Magnitude < Config.Feel + person.moving * Config.FeelMore
end

function Croc:closest()
	local best, found = math.huge, nil
	for _, person in self.people do
		local far = flat(person.at - self.at).Magnitude
		if far < best and self:feels(person) then
			best, found = far, person
		end
	end
	return found, best
end

-- He likes to lie between the beach and the island.
function Croc:somewhere(awayFrom)
	local best, score = self.at, -math.huge
	local far = if not awayFrom and self.random:NextNumber() < 0.65 then pool.island.Z + 8 else NORTH
	for _ = 1, 6 do
		local p = inside(Vector3.new(WEST + self.random:NextNumber() * (EAST - WEST), 0, far + self.random:NextNumber() * (SHORE - far)))
		local good = if awayFrom then flat(p - awayFrom).Magnitude else self.random:NextNumber()
		if good > score then
			best, score = p, good
		end
	end
	return best
end

local act = {}

function act.Sleep(self)
	if self.hour >= Config.WakeHour then
		self:set("Drift")
	end
end

function act.Drift(self, dt)
	local person = self:closest()
	if person then
		self.spot = person.at
		self:set("Stalk", person.player)
		return
	end
	if self.pause > self.clock then
		return
	end
	if self:swim(self.goal, if self.bored then Config.Drift * 1.7 else Config.Drift, dt) < 2 then
		self.bored = false
		self.pause = self.clock + 1.5 + self.random:NextNumber() * 3
		self.goal = self:somewhere()
	end
end

-- He comes closer to where he last felt something.
function act.Stalk(self, dt)
	local person, far = self:closest()
	if person then
		self.spot, self.felt = person.at, self.clock
		if person.player ~= self.target then
			self.target = person.player
			self.root:SetAttribute("Target", person.player.UserId)
		end
		if far < Config.Strike then
			self:set("Dive", person.player)
			self.aim = person.at
			return
		end
	end
	local left = self:swim(self.spot, Config.Stalk + self.hour * Config.PerHour, dt)
	if left < 4 or flat(inside(self.spot) - self.at).Magnitude < 1 then
		self:set("Listen", self.target)
	end
end

-- Nothing moves. He lies still and waits, sometimes very close to you.
function act.Listen(self, dt)
	local person = self:closest()
	if person then
		self.spot = person.at
		self:set("Stalk", person.player)
	elseif self.clock - self.since > Config.Listen then
		self.goal = self:somewhere(self.at)
		self.pause, self.bored = 0, true -- nobody there. He swims far away.
		self:set("Drift")
	else
		self:face(flat(self.spot - self.at), 1 - math.exp(-1.5 * dt))
	end
end

-- Under water, right below you.
function act.Dive(self, dt)
	local left = Config.DiveSeconds - (self.clock - self.since)
	local person = self:person(self.target)
	if person and left > Config.AimSeconds then
		self.aim = person.at + person.going * (left + 0.2) -- where you will be, if you just keep going
	end
	local gap = flat(self.aim - self.at)
	self:face(gap, 1 - math.exp(-9 * dt))
	if gap.Magnitude > 9 then -- his mouth is far in front of him
		self.at = inside(self.at + gap.Unit * math.min(gap.Magnitude - 9, 24 * dt))
	end
	if left <= 0 then
		self:face(gap, 1)
		self.bite = false
		self:set("Lunge", self.target)
	end
end

function act.Lunge(self)
	local time = self.clock - self.since
	if time > 0.2 and not self.bite then
		self.bite = true
		for _, person in self.people do
			local near = flat(person.at - self.aim).Magnitude < Config.Reach and flat(person.at - self.at).Magnitude < 17
			if near and not person.safe and not person.hidden and person.at.Y < pool.water + 7 then
				self:set("Catch", person.player)
				self.world.catch(person.player, "Chomps")
				return
			end
		end
	end
	if time > 1.1 then
		self:set("Sink")
	end
end

function act.Sink(self)
	if self.clock - self.since > Config.Rest then
		self.goal = self:somewhere(self.at)
		self.pause = 0
		self:set("Drift")
	end
end
act.Catch = act.Sink

function Croc:update(dt)
	self.clock += dt
	self.people = self.world.people()
	act[self.state](self, dt)
	self:show()
end

return Croc
