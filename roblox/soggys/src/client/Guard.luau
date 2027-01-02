-- Draws the Lifeguard. The server only says where he is and what he is doing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Puppet = require(script.Parent.Puppet)

local Guard = { at = Layout.cellar.chair.Position, pace = 0, state = "Sleep" }
local sin, cos, abs = math.sin, math.cos, math.abs

local function shaky(t, speed, seed)
	return math.noise(t * speed, seed, 0.5)
end

-- He drags his hook behind him. Whatever his arm does, the end of it stays on the floor.
local function drag(pose, lean)
	pose.Hook = { (lean or -76) - pose.Body[1] - pose.ArmR[1] - pose.HandR[1], 0, 0 }
	return pose
end

-- Poses: joint -> { turn x, turn y, turn z (degrees), move x, move y, move z }
local Pose = {}

function Pose.Sleep(t)
	local breath = sin(t * 2 * math.pi / Config.Guard.Snore[1])
	return {
		Body = { 8 + breath * 2, 0, 0, 0, 1.15 + breath * 0.06, 0.1 }, Head = { -32 - breath * 5, 0, 12 + breath * 2, 0, -0.1, -0.2 }, Jaw = { -14 - breath * 7, 0, 0 },
		LegL = { 76, 0, -7 }, LegR = { 76, 0, 7 }, FootL = { -66, 0, 0 }, FootR = { -66, 0, 0 },
		ArmL = { 26, 0, -14 }, HandL = { 40, 0, 0 }, ArmR = { 20, 0, 20 }, HandR = { 20, 0, 0 }, Hook = { -112, 0, 0 },
	}
end

function Pose.Wake(t, _, since)
	local x = math.min(1, since / 0.5)
	local up = math.clamp((since - 0.7) / 0.7, 0, 1)
	local pose = Pose.Sleep(0)
	pose.Head = { 8 * x, 0, 30 * x + shaky(t, 20, 1) * 10 * x }
	pose.Jaw = { -6, 0, 0 }
	pose.Body = { 8 - 14 * up, 0, 0, 0, 1.15 * (1 - up), -2.5 * up }
	pose.LegL, pose.LegR = { 76 * (1 - up), 0, 0 }, { 76 * (1 - up), 0, 0 }
	pose.FootL, pose.FootR = { -66 * (1 - up), 0, 0 }, { -66 * (1 - up), 0, 0 }
	return pose
end

local function step(p, swing)
	local l, r = sin(p), sin(p + math.pi)
	return {
		LegL = { l * swing, 0, 0 }, LegR = { r * swing, 0, 0 },
		FootL = { -l * swing * 0.7 + math.max(0, cos(p)) * 12, 0, 0 }, FootR = { -r * swing * 0.7 + math.max(0, cos(p + math.pi)) * 12, 0, 0 },
	}
end

function Pose.Walk(t, p)
	local pose = step(p, 23)
	pose.Body = { -8, sin(p) * 8, cos(p) * 7, 0, abs(sin(p)) * 0.22 - 0.08, 0 } -- a slow, heavy sway
	pose.Head = { 2 + sin(p * 2) * 3, -sin(p) * 8 + shaky(t, 0.5, 2) * 40, -cos(p) * 6 }
	pose.Jaw = { -5 - abs(sin(p)) * 5, 0, 0 }
	pose.ArmL, pose.HandL = { -sin(p) * 18 + 10, 0, -9 }, { 22 - sin(p - 0.8) * 10, 0, 0 }
	pose.ArmR, pose.HandR = { -26 + sin(p) * 5, 0, 9 }, { -6, 0, 0 }
	return drag(pose)
end

-- Listening: he does not move at all, only his head turns, very slowly.
function Pose.Listen(t, _, since)
	local x = math.min(1, since / 0.35)
	local turn = sin(since * 0.9) * 52
	return drag({
		Body = { -3 * x, turn * 0.15, 0 }, Head = { 7 * x, turn * x, (turn > 0 and 24 or -24) * x }, Jaw = { 0, 0, 0 },
		ArmL = { 118 * x, 0, -26 * x }, HandL = { 62 * x, 0, 24 * x }, ArmR = { -22, 0, 10 }, HandR = { -6, 0, 0 }, -- a hand behind his ear
	})
end

function Pose.Hunt(t, p)
	local pose = step(p, 34)
	pose.Body = { -19, sin(p) * 7, cos(p) * 8, 0, abs(sin(p)) * 0.34 - 0.12, 0 }
	pose.Head = { 14, shaky(t, 3, 3) * 50, shaky(t, 4, 4) * 30 }
	pose.Jaw = { -18 - abs(sin(t * 7)) * 10, 0, 0 }
	pose.ArmL, pose.HandL = { 84 + sin(p * 2) * 14, sin(t * 2.6) * 16, -8 }, { 12 + sin(t * 9) * 14, 0, 0 } -- feeling the way with one hand
	pose.ArmR, pose.HandR = { -34 + sin(p) * 8, 0, 12 }, { -6, 0, 0 }
	return drag(pose)
end

-- One big swing from the left to the right.
function Pose.Sweep(t, _, since)
	local back, swing = math.min(1, since / 0.45), math.clamp((since - 0.5) / 0.65, 0, 1)
	swing = swing * swing * (3 - 2 * swing)
	local rest = math.clamp((since - 1.3) / 0.5, 0, 1)
	local turn = (80 * back - 165 * swing) * (1 - rest)
	local pose = {
		Body = { -10 * back * (1 - rest), turn, 0 }, Head = { 8, -turn * 0.4, 0 }, Jaw = { -30 * back * (1 - rest), 0, 0 },
		ArmL = { 30, 0, -30 * back }, HandL = { 30, 0, 0 }, ArmR = { 58 * back * (1 - rest) - 22 * rest, 0, 18 }, HandR = { 14 * back * (1 - rest), 0, 0 },
		LegL = { 14 * back * (1 - rest), 0, -5 }, LegR = { -14 * back * (1 - rest), 0, 5 },
	}
	return drag(pose, -76 + 148 * back * (1 - rest))
end

function Pose.Scare(t, _, since)
	local open = math.min(1, since / 0.16)
	return {
		Body = { -10 * open, 0, 0, 0, 0, -0.4 * open }, Head = { 4, shaky(t, 30, 5) * 10, shaky(t, 34, 6) * 18 }, Jaw = { -38 * open + shaky(t, 30, 7) * 8, 0, 0 },
		ArmL = { 100 * open, 0, 12 }, ArmR = { 96 * open, 0, -12 }, HandL = { 26 + sin(t * 22) * 12, 0, 0 }, HandR = { 20, 0, 0 }, Hook = { -60, 0, 0 },
	}
end
Pose.Catch = Pose.Scare
Guard.Pose = Pose

local root, puppet, scrape
local shown, phase, swung, snored, whistled = nil, 0, 0, false, nil

function Guard.start(meshes)
	root = workspace:WaitForChild("Guard")
	puppet = Puppet.new("Guard", meshes, { Step = 90, Thud = 110, Splash = 70, Scrape = 85, Swing = 60, Whistle = 260, Snore = 70 })
	scrape = puppet.sounds.Scrape
	scrape.Looped, scrape.PlaybackSpeed, scrape.Volume = true, 0.32, 0
	scrape:Play()
	whistled = root:GetAttribute("Whistle")
end

-- Call every frame. near: is he close enough to be seen at all? scare puts him right in front of the camera.
function Guard.draw(dt, t, scare, awake)
	local state = root:GetAttribute("State") or "Sleep"
	if state ~= Guard.state or not Guard.since then
		Guard.state, Guard.since = state, t
		if state == "Sweep" then
			task.delay(0.5, puppet.play, puppet, "Swing", 0.5)
		elseif state == "Wake" then
			puppet:play("Whistle", 0.55)
		end
	end
	local whistle = root:GetAttribute("Whistle")
	if whistle ~= whistled then -- he comes up into the park
		whistled = whistle
		for i = 0, 2 do
			task.delay(i * 0.45, puppet.play, puppet, "Whistle", 2.1)
		end
	end
	local goal = root.CFrame
	if not shown or (shown.Position - goal.Position).Magnitude > 14 then
		shown = goal
	end
	local before = shown.Position
	shown = shown:Lerp(goal, 1 - math.exp(-9 * dt))
	local moved = (shown.Position - before).Magnitude
	Guard.pace += (moved / dt - Guard.pace) * (1 - math.exp(-8 * dt))
	Guard.at = shown.Position
	local last = phase
	phase += moved / (if state == "Hunt" then 10 else 7.5) * 2 * math.pi
	local moving = Guard.pace > 0.8
	local since = t - Guard.since
	if moving and not scare and math.floor(phase / math.pi) ~= math.floor(last / math.pi) then
		puppet:play("Thud", 0.42 + math.random() * 0.08)
		for _, puddle in Layout.cellar.puddles do
			if (puddle.at - Guard.at).Magnitude < puddle.size + 1 then
				puppet:play("Splash", 0.7 + math.random() * 0.2)
			end
		end
	end
	scrape.Volume += ((if moving and not scare then math.clamp(Guard.pace / 12, 0.25, 1) * Config.Sounds.Scrape[2] * 1.6 else 0) - scrape.Volume) * (1 - math.exp(-10 * dt))
	scrape.PlaybackSpeed = 0.26 + Guard.pace * 0.006

	local snoring = root:GetAttribute("Snores") == true -- while he snores he hears nearly nothing
	if snoring ~= snored then
		snored = snoring
		if snoring and awake then
			puppet:play("Snore", 0.3)
		end
	end
	if not awake and not scare then
		return -- the door is still closed, so nobody can see him
	end
	local kind = if scare then "Scare" elseif (state == "Walk" or state == "Hunt") and not moving then "Listen" else state
	if kind ~= Guard.kind then
		Guard.kind, Guard.kindAt = kind, t
	end
	local want = if kind == "Sleep" then Pose.Sleep(since) elseif kind == "Walk" or kind == "Hunt" then Pose[kind](t, phase) else Pose[kind](t, phase, t - Guard.kindAt)
	puppet:ease(want, 1 - math.exp(-(if kind == "Scare" or kind == "Catch" then 26 elseif kind == "Sweep" then 18 elseif kind == "Wake" then 12 else 8) * dt))
	puppet:show(scare or shown)
end

return Guard
