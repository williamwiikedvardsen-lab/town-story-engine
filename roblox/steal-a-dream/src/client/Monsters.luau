-- Draws and animates the sleeping monsters. The server only says where they are and what they are doing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Poses = require(Shared.Poses)
local Rig = require(Shared.Rig)
local Visual = require(script.Parent.Visual)
local Bubbles = require(script.Parent.Bubbles)
local Fx = require(script.Parent.Fx)

local Monsters = {}
local all = {}

local STRIDE = 10 -- studs the puppy covers in one gallop
local HOME_YAW = math.pi -- asleep, it faces the players
local DUST = Color3.fromRGB(215, 200, 245)
local BUBBLE_AT = Vector3.new(0.5, 11.5, 0)

local TAGS = {
	Sleep = { closed = true },
	Happy = { open = true },
	Angry = { open = true, angry = true },
}

function Monsters.start(beds)
	for _, bed in beds:GetChildren() do
		local root = bed:WaitForChild("Monster")
		local monster = {
			root = root, home = root.Position, at = root.Position, yaw = HOME_YAW, lean = 0,
			phase = 0, pose = {}, squash = Vector3.one,
			visual = Visual.new("Puppy"),
			offset = math.random() * 10, -- so they don't all breathe together
			snore = math.random() * 2, dots = {},
		}
		for i = 1, 2 do
			monster.dots[i] = Visual.new("DreamBubble", 0.14 * i)
		end
		table.insert(all, monster)
	end
end

local function turnTo(from, to, amount)
	local gap = (to - from + math.pi) % (math.pi * 2) - math.pi
	return from + gap * amount, gap
end

local function step(monster, dt, now, eye)
	local root, visual = monster.root, monster.visual
	local state = root:GetAttribute("State")
	local t = now - (root:GetAttribute("StateAt") or now)
	local follow = 1 - math.exp(-14 * dt)

	-- Glide to where the server says the monster is.
	local before = monster.at
	monster.at = before:Lerp(root.Position, follow)
	local moved = (monster.at - before) * Vector3.new(1, 0, 1)
	local lastPhase = monster.phase
	monster.phase += moved.Magnitude / STRIDE

	local wantYaw = HOME_YAW
	if state == "Wake" or state == "Chase" or state == "Caught" or state == "GiveUp" then
		local target = Players:GetPlayerByUserId(root:GetAttribute("Target") or 0)
		local body = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		wantYaw = monster.yaw
		if state == "Chase" and moved.Magnitude > 0.01 then
			wantYaw = math.atan2(-moved.X, -moved.Z)
		elseif body then
			local gap = body.Position - monster.at
			wantYaw = math.atan2(-gap.X, -gap.Z)
		end
	elseif state == "Return" and moved.Magnitude > 0.01 then
		wantYaw = math.atan2(-moved.X, -moved.Z)
	end
	local gap
	monster.yaw, gap = turnTo(monster.yaw, wantYaw, 1 - math.exp(-9 * dt))
	monster.lean += (math.clamp(gap, -0.5, 0.5) * 0.6 - monster.lean) * follow

	local pose, squash
	if state == "Sleep" then
		pose, squash = Poses.Puppy.Sleep(now + monster.offset)
	elseif state == "Wake" then
		pose, squash = Poses.Puppy.Wake(t)
	elseif state == "Chase" then
		pose, squash = Poses.Puppy.Run(monster.phase, monster.lean)
	elseif state == "Return" then
		pose, squash = Poses.Puppy.Return(monster.phase)
	else
		pose, squash = Poses.Puppy[state](t)
	end

	-- Things that happen once, at the start of an action.
	if state ~= monster.state then
		if monster.state then
			if state == "Wake" then
				Fx.word("!", monster.at + Vector3.new(0, 11, 0), Color3.fromRGB(255, 90, 100), 5, 1)
			elseif state == "GiveUp" then
				Fx.dust(monster.at, 2.4, DUST)
			elseif state == "Caught" then
				Fx.word("BONK!", monster.at + Vector3.new(0, 10, 0), Color3.fromRGB(255, 215, 80), 4, 1.1)
			end
		end
		monster.state = state
	end

	if (monster.at - eye).Magnitude > 420 then
		return
	end

	Rig.ease(monster.pose, pose, 1 - math.exp(-22 * dt))
	monster.squash = monster.squash:Lerp(squash, 1 - math.exp(-24 * dt))

	local angry = root:GetAttribute("Angry")
	local paint = if angry then "Nightmare" else ""
	if visual.painted ~= paint then
		visual:paint(paint, 0)
	end
	local face = if state == "Sleep" then "Sleep"
		elseif state == "Chase" or (state == "Wake" and t > 0.8) then "Angry"
		else "Happy"
	visual:show(face, TAGS[face])
	local ground = CFrame.new(monster.at) * CFrame.Angles(0, monster.yaw, 0)
	visual:draw(ground, monster.pose, monster.squash)

	if state == "Chase" and math.floor(monster.phase + 0.45) > math.floor(lastPhase + 0.45) then
		Fx.dust((ground * CFrame.new(0, 0.4, 2.5)).Position, 1.7, DUST)
	elseif state == "Sleep" then
		monster.snore -= dt
		if monster.snore <= 0 and (monster.at - eye).Magnitude < 160 then
			monster.snore = 1.7
			Fx.word("Z", (ground * CFrame.new(3.4, 4.5, -3.5)).Position, Color3.fromRGB(200, 215, 255), 2, 1.8)
		end
	end

	-- The dream floating over its head.
	local kind, mutation = root:GetAttribute("Bubble") or "", root:GetAttribute("Mutation") or ""
	local spot = monster.home + BUBBLE_AT
	if kind ~= "" and not monster.bubble then
		monster.bubble = Bubbles.new(kind, mutation, spot)
	elseif kind == "" and monster.bubble then
		-- Someone took it. Their bubble starts right here so it flies into their hands.
		Bubbles.handOver(root:GetAttribute("Target") or 0, monster.bubble)
		monster.bubble = nil
	end
	for i, dot in monster.dots do
		local size = if monster.bubble then math.min(1, monster.bubble.age * 2.5) else 0
		local bob = math.sin(now * 2 - i * 0.8) * 0.15
		dot:draw(CFrame.new(monster.home + Vector3.new(0.2 - i * 0.15, 5.9 + i * 1.15 + bob, -1.2 + i * 0.4)), nil, nil, math.max(0.02, size))
	end
	if monster.bubble then
		monster.bubble:idle(spot, now + monster.offset, dt)
	end
end

function Monsters.step(dt, now, eye)
	for _, monster in all do
		step(monster, dt, now, eye)
	end
end

-- Is a monster chasing this player right now?
function Monsters.isChasing(userId)
	for _, monster in all do
		if (monster.state == "Chase" or monster.state == "Wake") and monster.root:GetAttribute("Target") == userId then
			return monster.state
		end
	end
	return nil
end

return Monsters
