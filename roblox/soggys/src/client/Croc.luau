-- Draws Chomps. Most of the time you only see two eyes and a small captain's hat on the water.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Puppet = require(script.Parent.Puppet)

local me = Players.LocalPlayer
local Croc = {}
local sin = math.sin

-- Poses, like Soggy's. +x on the body lifts his nose, +x on the jaw closes it.
local function swim(t, speed, wide)
	local p = t * speed
	return {
		Body = { 0, sin(p) * wide * 0.25, 0 }, Head = { 0, -sin(p) * wide * 0.3, 0 }, Jaw = { 0, 0, 0 },
		Tail1 = { 0, sin(p - 0.9) * wide, 0 }, Tail2 = { 0, sin(p - 1.9) * wide * 1.4, 0 },
		ArmL = { -35, 30, 0 }, ArmR = { -35, -30, 0 },
	}
end

local function lunge(t, since)
	local open = if since < 0.2 then math.min(1, since / 0.1) else math.max(0, 1 - (since - 0.2) / 0.07)
	local pose = swim(t, 22, 26)
	pose.Head = { 22 * open, 0, sin(t * 30) * 4 }
	pose.Jaw = { -58 * open, 0, 0 }
	pose.ArmL, pose.ArmR = { 50, 40, -30 }, { 50, -40, 30 }
	return pose
end

local function scareFace(t, since)
	local open = math.min(1, since / 0.12) * (if since > 0.95 then math.max(0, 1 - (since - 0.95) / 0.1) else 1)
	return {
		Head = { 24 * open + math.noise(t * 28, 1, 0.5) * 6, math.noise(t * 25, 2, 0.5) * 10, math.noise(t * 30, 3, 0.5) * 16 }, Jaw = { -62 * open + math.noise(t * 30, 4, 0.5) * 8, 0, 0 },
		ArmL = { 70, 20, -20 + sin(t * 24) * 14 }, ArmR = { 70, -20, 20 + sin(t * 24) * 14 },
	}
end

local root, puppet
local shown, deep, tilt = nil, -9, 0

function Croc.start(meshes)
	root = workspace:WaitForChild("Chomps")
	puppet = Puppet.new("Chomps", meshes, { Splash = 110, Thud = 90 })
	if meshes.ChompsSpark then
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 210, 90), 9, 0.9
		glow.Parent = meshes.ChompsSpark
	end
	Croc.at, Croc.state, Croc.up = root.Position, "Sleep", false
end

local function splash(at, much)
	local drops = workspace.Splash
	drops.CFrame = CFrame.new(at.X, Layout.wave.water + 0.3, at.Z)
	drops.Drops:Emit(much)
end

-- Call every frame. `scare` is where to put him when he got you.
function Croc.draw(dt, t, scare)
	local state = root:GetAttribute("State") or "Sleep"
	if state ~= Croc.state then
		Croc.state, Croc.since = state, t
		if state == "Lunge" then
			splash(shown and shown.Position or root.Position, 140)
			puppet:play("Splash", 0.6)
			puppet:play("Thud", 0.6)
		elseif state == "Sink" then
			puppet:play("Splash", 0.8)
			splash(Croc.at, 60)
		end
	end
	local since = t - (Croc.since or t)
	local goal = root.CFrame
	if not shown or (shown.Position - goal.Position).Magnitude > 30 then
		shown = goal
	end
	local before = shown.Position
	shown = shown:Lerp(goal, 1 - math.exp(-9 * dt))
	Croc.at, Croc.pace = shown.Position, (shown.Position - before).Magnitude / dt
	Croc.eyes = shown * Vector3.new(0, 0, -5.6)

	-- how deep he lies, and how far his nose points up
	local wantDeep, wantTilt, quick, want = 0, 0, 3, nil
	if state == "Sleep" then
		wantDeep, want = -9, swim(t, 1, 4)
	elseif state == "Drift" then
		wantDeep, want = sin(t * 1.3) * 0.12 - 0.1, swim(t, 2.2, 11)
	elseif state == "Stalk" then
		wantDeep, want = sin(t * 2) * 0.06 - 0.35, swim(t, 5.5, 17)
	elseif state == "Listen" then
		wantDeep, want = sin(t * 1.1) * 0.08, swim(t, 1.2, 5)
		local head = me.Character and me.Character:FindFirstChild("Head")
		if head then -- does he look at you? He can't see... right?
			local to = shown:PointToObjectSpace(head.Position)
			want.Head[2] = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -40, 40)
		end
	elseif state == "Dive" then
		wantDeep, wantTilt, quick, want = -7, if since > 0.6 then 48 else -8, 5, swim(t, 12, 20)
	elseif state == "Lunge" or state == "Catch" then
		wantDeep, wantTilt, quick, want = if since < 0.45 then 5.5 else -6, if since < 0.45 then 38 else -16, if since < 0.45 then 13 else 5, lunge(t, since)
	else -- Sink
		wantDeep, quick, want = -7, 2.5, swim(t, 3, 12)
	end
	deep += (wantDeep - deep) * (1 - math.exp(-quick * dt))
	tilt += (wantTilt - tilt) * (1 - math.exp(-quick * dt))
	Croc.up = deep > -1.2 and state ~= "Sleep" -- can you see him?
	Croc.danger = state == "Dive" or state == "Lunge"

	local foam = workspace.Bubbles
	foam.Foam.Enabled = state == "Dive"
	foam.CFrame = CFrame.new(Croc.at.X, Layout.wave.water + 0.1, Croc.at.Z)

	if scare then
		puppet:ease(scareFace(t, t - scare.since), 1 - math.exp(-28 * dt))
		puppet:show(scare.frame)
		return
	end
	puppet:ease(want, 1 - math.exp(-(if state == "Lunge" or state == "Catch" then 30 else 7) * dt))
	puppet:show(shown * CFrame.new(0, deep, 0) * CFrame.Angles(math.rad(tilt), 0, 0))
end

return Croc
