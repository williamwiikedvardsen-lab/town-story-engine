-- Dream bubbles: floating over monsters, trailing behind players, and bursting.

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Poses = require(Shared.Poses)
local Visual = require(script.Parent.Visual)
local Fx = require(script.Parent.Fx)

local Bubbles = {}
local Bubble = {}
Bubble.__index = Bubble

local carried = {} -- userId -> bubble

local mutationColors = {}
for _, mutation in Config.Mutations do
	mutationColors[mutation.Id] = mutation.Color
end

function Bubbles.new(kind, mutation, at)
	local self = setmetatable({}, Bubble)
	self.kind, self.mutation = kind, mutation
	self.visual = Visual.new(if kind == "Nightmare" then "NightmareBubble" else "DreamBubble", 1, mutation)
	self.at, self.speed = at, Vector3.zero
	self.age, self.spin, self.sparkle = 0, 0, 0
	self.color = mutationColors[mutation] or (if kind == "Nightmare" then Color3.fromRGB(160, 70, 220) else Color3.fromRGB(175, 220, 255))
	return self
end

function Bubble:draw(at, now, dt, squash, scale, tilt)
	self.age += dt
	self.spin += dt * (if self.kind == "Nightmare" then 4 else 1.3)
	if self.mutation == "Rainbow" then
		self.visual:paint("Rainbow", now * 2)
	end
	self.visual:draw(CFrame.new(at) * CFrame.Angles(0, 0, tilt or 0), { swirl = CFrame.Angles(self.spin * 0.4, self.spin, 0) }, squash, math.max(0.02, scale))
	-- Mutated bubbles drop sparkles so you can spot them from far away.
	if self.mutation ~= "" then
		self.sparkle -= dt
		if self.sparkle <= 0 then
			self.sparkle = 0.22
			local angle = math.random() * math.pi * 2
			Fx.burst(at + Vector3.new(math.cos(angle) * 2, math.random() * 2 - 1, math.sin(angle) * 2) * scale, self.color, 1, 2)
		end
	end
end

-- Floating over a sleeping monster.
function Bubble:idle(spot, now, dt)
	local drift, squash = Poses.Bubble(now, self.kind)
	self.at = spot + drift
	self:draw(self.at, now, dt, squash, Poses.springy(self.age / 0.8))
end

-- On a soft spring behind the player, so it swings and stretches when they turn.
function Bubble:follow(goal, now, dt)
	dt = math.min(dt, 1 / 30)
	self.speed += ((goal - self.at) * 95 - self.speed * 11) * dt
	self.at += self.speed * dt
	local drift, squash = Poses.Bubble(now, self.kind)
	local fast = math.clamp(math.abs(self.speed.Y) / 90, 0, 0.3)
	squash *= Vector3.new(1 - fast / 2, 1 + fast, 1 - fast / 2)
	self:draw(self.at + drift * 0.5, now, dt, squash, 0.9, math.clamp(-self.speed.X * 0.008, -0.3, 0.3))
end

function Bubble:burst()
	Fx.burst(self.at, self.color, 14, 11)
	Fx.sound("pop")
	self.visual:destroy()
end

function Bubbles.handOver(userId, bubble)
	if carried[userId] then
		carried[userId]:burst()
	end
	carried[userId] = bubble
	bubble.given = 0
	Fx.ring(bubble.at, bubble.color, 9)
end

-- Gives the bubble to whoever needs it next (the base, when the player gets home).
function Bubbles.take(userId)
	local bubble = carried[userId]
	carried[userId] = nil
	return bubble
end

function Bubbles.step(player, dt, now)
	local id = player.UserId
	local kind = player:GetAttribute("Carrying") or ""
	local head = player.Character and player.Character:FindFirstChild("Head")
	local bubble = carried[id]
	if kind ~= "" and head then
		if not bubble then
			bubble = Bubbles.new(kind, player:GetAttribute("CarryMutation") or "", head.Position + Vector3.new(0, 4, 0))
			carried[id] = bubble
		end
		bubble.given = nil
		bubble:follow(head.Position + Vector3.new(0, 3.9, 0), now, dt)
	elseif bubble then
		-- It can arrive a moment before the server says who is carrying it, so wait a little.
		if bubble.given and bubble.given < 0.5 then
			bubble.given += dt
			bubble:idle(bubble.at, now, 0)
		else
			carried[id] = nil
			bubble:burst()
		end
	end
end

function Bubbles.left(player)
	local bubble = Bubbles.take(player.UserId)
	if bubble then
		bubble:burst()
	end
end

return Bubbles
