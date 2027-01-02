-- Draws the penguins. While you look at one it is frozen, exactly like the plastic ones. What they do when nobody looks, you only hear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Puppet = require(script.Parent.Puppet)

local me = Players.LocalPlayer
local look = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Look")
local Flock = { near = math.huge }
local sin, abs = math.sin, math.abs

local COLORS = { Color3.fromRGB(196, 54, 46), Color3.fromRGB(70, 122, 190), Color3.fromRGB(92, 150, 84), Color3.fromRGB(214, 160, 54), Color3.fromRGB(150, 84, 170) }
local FAR = 95 -- further away you can't really see them

-- Poses, like Soggy's. +x swings a flipper forward, -x on the body leans forward, -x on the jaw opens it.
-- The last number: how much the head turns to you (0 to 1).
local CALM = {
	{ {}, 0 },
	{ { Head = { 0, 0, 5 } }, 0.4 },
	{ { Body = { 0, 0, 3 }, Head = { -4, 0, -6 }, FlipL = { 0, 0, -12 } }, 0.3 },
}
local CURIOUS = {
	{ { Body = { -4, 0, 0 }, Head = { 4, 0, 24 } }, 1 },
	{ { Head = { 6, 0, -28 }, FlipL = { 0, 0, -22 }, FlipR = { 0, 0, 22 } }, 1 },
	{ { Body = { 0, 0, 5 }, Head = { -8, 0, 10 }, Jaw = { -13, 0, 0 }, FlipR = { 60, 0, 20 } }, 1 }, -- one flipper up, as if it waves
	{ { Body = { -7, 0, 0 }, Head = { 12, 0, -14 }, Jaw = { -6, 0, 0 } }, 1 },
}
local HUNGRY = {
	{ { Body = { -13, 0, 0 }, Head = { 12, 0, 16 }, Jaw = { -46, 0, 0 }, FlipL = { 84, 0, -16 }, FlipR = { 74, 0, 20 }, FootL = { 0, 0, 0, 0, 0, -0.5 } }, 1 },
	{ { Body = { -9, 0, 4 }, Head = { 8, 0, -32 }, Jaw = { -54, 0, 0 }, FlipL = { 20, 0, -66 }, FlipR = { 20, 0, 66 } }, 1 },
	{ { Body = { -18, 0, -3 }, Head = { 20, 0, 6 }, Jaw = { -38, 0, 0 }, FlipL = { 104, 0, 4 }, FlipR = { 96, 0, -6 }, FootR = { 0, 0, 0, 0, 0, -0.6 } }, 1 },
}

-- p: where they are in their step
local function waddle(p)
	return {
		Body = { -7, sin(p) * 8, sin(p) * 11, 0, abs(sin(p)) * 0.14, 0 }, Head = { 6, -sin(p) * 8, -sin(p) * 9 }, Jaw = { -8 - abs(sin(p)) * 10, 0, 0 },
		FlipL = { sin(p) * 14, 0, -30 }, FlipR = { -sin(p) * 14, 0, 30 },
		FootL = { -12 * sin(p), 0, 0, 0, math.max(0, sin(p)) * 0.35, -0.35 * sin(p + 1.5) }, FootR = { 12 * sin(p), 0, 0, 0, math.max(0, -sin(p)) * 0.35, 0.35 * sin(p + 1.5) },
	}
end

Flock.waddle = waddle

local function scareFace(t, since, seed)
	local open = math.min(1, since / 0.14)
	local function shaky(speed, k)
		return math.noise(t * speed, k + seed, 0.5)
	end
	return {
		Body = { -10 * open, 0, 0 }, Head = { 9 + shaky(26, 1) * 10, shaky(25, 2) * 16, shaky(28, 3) * 34 }, Jaw = { -60 * open + shaky(32, 4) * 16, 0, 0 },
		FlipL = { 88 + sin(t * 27) * 20, 0, -24 }, FlipR = { 88 + sin(t * 25 + 1) * 20, 0, 24 },
	}
end

local birds, plastic = {}, {}
local plasticThere = true
local eyes = RaycastParams.new()
eyes.FilterType = Enum.RaycastFilterType.Include
eyes.FilterDescendantsInstances = {} -- (in the lobby there are no walls in the way)

function Flock.start(meshes)
	eyes.FilterDescendantsInstances = { workspace:WaitForChild("Solids").Wall }
	for i = 1, #Layout.river.homes do
		local puppet = Puppet.new("Penguin", meshes, { Step = 60 }, i, { PenguinHat = i % 2 == 0 })
		for _, piece in puppet.pieces do
			if piece.part.Name == "PenguinScarf" or piece.part.Name == "PenguinHat" then
				piece.part.Color = COLORS[i]
			end
		end
		birds[i] = { puppet = puppet, root = workspace:WaitForChild("Penguins"):WaitForChild("Penguin" .. i), bit = 2 ^ (i - 1), seed = i * 7.3, pace = 0, nextStep = 0, number = i }
	end
	-- the ones that really are made of plastic
	for i, place in Layout.river.statues do
		local puppet = Puppet.new("Penguin", meshes, {}, 10 + i, { PenguinHat = i % 2 == 1, PenguinSpark = true })
		for _, piece in puppet.pieces do
			if piece.part.Name == "PenguinScarf" or piece.part.Name == "PenguinHat" then
				piece.part.Color = COLORS[(i * 3) % 5 + 1]
			end
		end
		puppet:ease(CALM[i % 3 + 1][1], 1)
		puppet:show(place)
		plastic[i] = puppet.folder
	end
end

-- Is a penguin that stands here on my screen, with nothing in front of it?
function Flock.visible(camera, at)
	local from = camera.CFrame
	local tall = math.tan(math.rad(camera.FieldOfView) / 2)
	local wide = tall * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local side = from.RightVector * 1.2
	for _, point in { at + Vector3.new(0, 5.1, 0), at + Vector3.new(0, 2.4, 0) + side, at + Vector3.new(0, 2.4, 0) - side, at + Vector3.new(0, 0.6, 0) } do
		local p = from:PointToObjectSpace(point)
		if p.Z < -0.3 and abs(p.X / p.Z) < wide * 1.06 and abs(p.Y / p.Z) < tall * 1.06 and not workspace:Raycast(from.Position, point - from.Position, eyes) then
			return true
		end
	end
	return false
end

-- Turns the head of a pose to my head.
local function stare(pose, frame, much)
	local head = me.Character and me.Character:FindFirstChild("Head")
	if not head or much == 0 then
		return pose
	end
	local out = table.clone(pose)
	local h = table.clone(out.Head or { 0, 0, 0 })
	local to = frame:PointToObjectSpace(head.Position) - Vector3.new(0, 5, 0)
	h[2] = (h[2] or 0) + math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -75, 75) * much
	out.Head = h
	return out
end

-- Where the closest one is.
function Flock.closest(from)
	local best, found = math.huge, from
	for _, bird in birds do
		local at = bird.root.Position
		if (at - from).Magnitude < best then
			best, found = (at - from).Magnitude, at
		end
	end
	return found
end

local told, toldAt = 0, 0

-- Call every frame. awake: is it two o'clock yet? watching: do my eyes count right now? (Not while I hide, and not while the lights are out.)
-- scare is where to put them when they got you: { frame, since }.
function Flock.draw(dt, t, awake, watching, scare)
	local camera = workspace.CurrentCamera
	local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local here = if mine then mine.Position else camera.CFrame.Position
	local seen = 0
	-- far away from the tunnel you can't see the plastic ones, and the game runs better without them
	local want = camera.CFrame.Position.Z > (if plasticThere then -15 else 0)
	if want ~= plasticThere then
		plasticThere = want
		for _, folder in plastic do
			folder.Parent = if want then workspace else nil
		end
	end
	Flock.near, Flock.behind, Flock.coming = math.huge, math.huge, false
	local closest = {}
	for i, bird in birds do
		local goal = bird.root.CFrame
		bird.shown = bird.shown or goal
		local far = (goal.Position - here).Magnitude
		Flock.near = math.min(Flock.near, far)
		table.insert(closest, { bird = bird, far = far })
		if not scare then
			local sees = not awake or watching and (bird.shown.Position - camera.CFrame.Position).Magnitude < FAR and Flock.visible(camera, bird.shown.Position)
			if sees then
				seen += if awake then bird.bit else 0
				if not bird.held or (bird.shown.Position - goal.Position).Magnitude > 7 then
					bird.held, bird.shown = true, goal
					-- it stands differently every time
					if not bird.posedAt or (bird.posedAt - goal.Position).Magnitude > 1.5 then
						bird.posedAt = goal.Position
						local list = if far < 13 then HUNGRY elseif far < 32 then CURIOUS else CALM
						local choice = list[math.random(1, #list)]
						bird.puppet:ease(stare(choice[1], goal, choice[2]), 1)
					end
					bird.puppet:show(bird.shown)
				end
				bird.pace = 0
			else
				bird.held = false
				Flock.behind = math.min(Flock.behind, far)
				local before = bird.shown.Position
				bird.shown = if (before - goal.Position).Magnitude > 9 then goal else bird.shown:Lerp(goal, 1 - math.exp(-12 * dt))
				local moved = (bird.shown.Position - before).Magnitude / dt
				bird.pace += (moved - bird.pace) * (1 - math.exp(-8 * dt))
				if bird.pace > 1.5 then
					Flock.coming = Flock.coming or (awake and far < 42)
					bird.posedAt = nil
					bird.puppet:ease(waddle(t * 11 + bird.seed), 1 - math.exp(-14 * dt))
					if t > bird.nextStep and far < 60 then -- little plastic feet
						bird.nextStep = t + 2.6 / (bird.pace + 3)
						local step = bird.puppet:play("Step", 1.7 + math.random() * 0.35)
						task.delay(0.12, step.Stop, step)
					end
				end
				bird.puppet:show(bird.shown)
			end
		end
	end
	if seen ~= told or (seen > 0 and t > toldAt + 0.35) then
		told, toldAt = seen, t
		look:FireServer(seen)
	end
	if scare then
		table.sort(closest, function(a, b)
			return a.far < b.far
		end)
		for i, c in closest do
			local bird = c.bird
			bird.held, bird.posedAt = false, nil
			if i <= 3 then -- one in front of you, and two that look over its shoulders
				local place = scare.frame * (if i == 1 then CFrame.identity else CFrame.new(if i == 2 then -2.5 else 2.5, 0, 3) * CFrame.Angles(0, if i == 2 then -0.5 else 0.5, 0))
				bird.puppet:ease(scareFace(t, t - scare.since, i * 3), 1 - math.exp(-28 * dt))
				bird.puppet:show(place)
			end
		end
	end
end

return Flock
