-- Draws Soggy. The server only says where he is and what he is doing; all his movement is made here, every frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)

local me = Players.LocalPlayer
local Duck = {}

local ORDER = { "Body", "Head", "Jaw", "ArmL", "ArmR", "HandL", "HandR", "LegL", "LegR", "FootL", "FootR" }
local sin, cos, abs, rad = math.sin, math.cos, math.abs, math.rad

-- Poses: joint -> { turn x, turn y, turn z (degrees), move x, move y, move z }.
-- +x swings a limb forward, -x on the body leans forward, -x on the jaw opens it.
local function shaky(t, speed, seed)
	return math.noise(t * speed, seed, 0.5)
end

local function step(p, swing)
	local l, r = sin(p), sin(p + math.pi)
	return {
		LegL = { l * swing, 0, 0 }, LegR = { r * swing, 0, 0 },
		FootL = { -l * swing * 0.7 + math.max(0, cos(p)) * 16, 0, 0 }, FootR = { -r * swing * 0.7 + math.max(0, cos(p + math.pi)) * 16, 0, 0 },
	}
end

local Pose = {}

function Pose.Statue(t)
	return {
		Body = { 0, 0, 0 }, Head = { 0, 0, 6 }, Jaw = { -7, 0, 0 },
		ArmL = { 8, 0, -58 }, ArmR = { 8, 0, 58 }, HandL = { 12, 0, -24 }, HandR = { 12, 0, 24 },
	}
end
Pose.Gone = Pose.Statue

function Pose.Stand(t)
	return {
		Body = { -2 + sin(t * 1.3) * 1.5, 0, 2, 0, sin(t * 1.3) * 0.04, 0 }, Head = { -4 + shaky(t, 0.3, 1) * 16, shaky(t, 0.35, 2) * 95, 13 + shaky(t, 0.4, 3) * 14 },
		Jaw = { -6 - abs(sin(t * 1.3)) * 4, 0, 0 }, ArmL = { 5 + sin(t * 1.1) * 3, 0, -5 }, ArmR = { 3 + sin(t * 1.2 + 1) * 3, 0, 5 },
		HandL = { 8, 0, 0 }, HandR = { 6, 0, 0 },
	}
end

function Pose.Walk(t, p)
	local pose = step(p, 25)
	pose.Body = { -5, sin(p) * 7, cos(p) * 8, 0, abs(sin(p)) * 0.2 - 0.06, 0 } -- a wet, heavy waddle
	pose.Head = { -3 + sin(p * 2) * 3, -sin(p) * 9 + shaky(t, 0.4, 2) * 50, 15 - cos(p) * 5 }
	pose.Jaw = { -7 - abs(sin(p)) * 7, 0, 0 }
	pose.ArmL, pose.ArmR = { -sin(p) * 20 + 6, 0, -5 }, { sin(p) * 20 + 6, 0, 5 }
	pose.HandL, pose.HandR = { 8 - sin(p - 0.8) * 12, 0, 0 }, { 8 + sin(p - 0.8) * 12, 0, 0 }
	return pose
end

function Pose.Look(t, p, moving)
	if moving then
		local pose = Pose.Walk(t, p)
		pose.Body[1], pose.Head[2] = -13, sin(t * 2.2) * 55
		return pose
	end
	return {
		Body = { -17, 0, 0, 0, -0.1, -0.3 }, Head = { 6, sin(t * 0.9) * 16, -24 + sin(t * 0.7) * 20 }, Jaw = { -10 - shaky(t, 3, 4) * 8, 0, 0 },
		ArmL = { 22, 0, -12 }, ArmR = { 30 + sin(t * 2) * 6, 0, 10 }, HandL = { 26, 0, 0 }, HandR = { 34 + sin(t * 2.4) * 14, 0, 0 },
	}
end

function Pose.Notice(t, _, _, since)
	local open = math.min(1, since / 0.45)
	return {
		Body = { 5 * open, 0, 0, 0, 0.1 * open, 0 }, Head = { 4, shaky(t, 22, 1) * 12 * open, 30 * open + shaky(t, 26, 2) * 10 }, Jaw = { -36 * open, 0, 0 },
		ArmL = { 24 * open, 0, -34 * open }, ArmR = { 24 * open, 0, 34 * open }, HandL = { 40 * open, 0, 0 }, HandR = { 40 * open, 0, 0 },
	}
end

function Pose.Chase(t, p)
	local pose = step(p, 40)
	pose.Body = { -19, sin(p) * 6, cos(p) * 7, 0, abs(sin(p)) * 0.32 - 0.1, 0 }
	pose.Head = { 15 + sin(p * 2) * 4, 0, 10 + shaky(t, 9, 3) * 26 }
	pose.Jaw = { -24 - abs(sin(t * 11)) * 13, 0, 0 }
	pose.ArmL, pose.ArmR = { 88 + sin(p * 2) * 12, 0, -6 }, { 96 + sin(p * 2 + 1.6) * 12, 0, 6 }
	pose.HandL, pose.HandR = { 10 + sin(t * 13) * 20, 0, 0 }, { 6 + sin(t * 12 + 2) * 20, 0, 0 }
	return pose
end

function Pose.Slide(t)
	return {
		Body = { -80, 0, sin(t * 5) * 5, 0, -1.3, 1.5 }, Head = { 52, 0, sin(t * 7) * 12 }, Jaw = { -34, 0, 0 },
		ArmL = { 150 + sin(t * 9) * 14, 0, -12 }, ArmR = { 150 + sin(t * 9 + 2) * 14, 0, 12 }, HandL = { 14, 0, 0 }, HandR = { 14, 0, 0 },
		LegL = { -8 + sin(t * 12) * 12, 0, 0 }, LegR = { -8 - sin(t * 12) * 12, 0, 0 }, FootL = { -50, 0, 0 }, FootR = { -50, 0, 0 },
	}
end

function Pose.Catch(t, _, _, since)
	local open = math.min(1, since / 0.16)
	return {
		Body = { -14 * open, 0, 0, 0, 0, -0.6 * open }, Head = { 8, shaky(t, 30, 5) * 14, 12 + shaky(t, 34, 6) * 22 }, Jaw = { -44 * open + shaky(t, 30, 7) * 10, 0, 0 },
		ArmL = { 104 * open, 0, 10 }, ArmR = { 112 * open, 0, -10 }, HandL = { 20 + sin(t * 25) * 16, 0, 0 }, HandR = { 20 - sin(t * 25) * 16, 0, 0 },
	}
end
Pose.Scare = Pose.Catch

local root, pieces, sounds
local shown, now, phase, pace = nil, {}, 0, 0
local parts, frames = {}, {}
for _, joint in ORDER do
	now[joint] = { 0, 0, 0, 0, 0, 0 }
end

function Duck.start(meshes)
	root = workspace:WaitForChild("Soggy")
	pieces = {}
	local folder = Instance.new("Folder")
	folder.Name = "SoggyLooks"
	for _, data in ReplicatedStorage:WaitForChild("Models"):GetChildren() do
		local joint, mesh = data:GetAttribute("Joint"), meshes[data.Name]
		if joint and mesh then
			mesh.Parent = folder
			table.insert(pieces, { part = mesh, joint = joint, offset = CFrame.new(data:GetAttribute("Center") - Layout.joints[joint].at) })
			if data.Name == "SoggySpark" then
				local glow = Instance.new("PointLight")
				glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 50, 30), 7, 1.2
				glow.Parent = mesh
			end
		end
	end
	local heart = Instance.new("Part") -- his sounds come from here
	heart.Size, heart.Transparency, heart.Anchored = Vector3.one, 1, true
	heart.CanCollide, heart.CanQuery, heart.CanTouch = false, false, false
	heart.Parent = folder
	sounds = { heart = heart }
	for name, far in { Step = 75, Splash = 75, Thud = 90 } do
		local sound = Instance.new("Sound")
		sound.SoundId, sound.Volume = Config.Sounds[name][1], Config.Sounds[name][2] * 1.6
		sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 8, far
		sound.Parent = heart
		sounds[name] = sound
	end
	folder.Parent = workspace
	Duck.at = Layout.podium.Position
end

local function slap(fast)
	sounds.Step.PlaybackSpeed = 0.42 + math.random() * 0.08
	sounds.Step.TimePosition = 0
	sounds.Step:Play()
	task.delay(0.22, sounds.Step.Stop, sounds.Step)
	if Duck.at.Y < Layout.water then
		sounds.Splash.PlaybackSpeed = 0.9 + math.random() * 0.3
		sounds.Splash:Play()
	elseif fast then
		sounds.Thud.PlaybackSpeed = 0.5 + math.random() * 0.1
		sounds.Thud:Play()
	end
end

-- Call every frame. `scare` puts him right in front of the camera instead of where the server says he is.
function Duck.draw(dt, t, scare)
	local state = root:GetAttribute("State") or "Statue"
	if state ~= Duck.state then
		Duck.state, Duck.since = state, t
	end
	local goal = root.CFrame
	if not shown or (shown.Position - goal.Position).Magnitude > 14 then
		shown = goal
	end
	local before = shown.Position
	shown = shown:Lerp(goal, 1 - math.exp(-11 * dt))
	local moved = (shown.Position - before).Magnitude
	pace += (moved / dt - pace) * (1 - math.exp(-8 * dt))
	local fast = state == "Chase" or state == "Notice"
	local last = phase
	phase += moved / (if fast then 8.2 else 6) * 2 * math.pi
	Duck.at, Duck.pace = shown.Position, pace

	local moving = pace > 1
	local kind = if scare then "Scare"
		elseif state == "Patrol" then (if moving then "Walk" else "Stand")
		elseif state == "Search" then "Look"
		elseif state == "Chase" then (if moving then "Chase" else "Notice")
		else state
	if kind ~= Duck.kind then
		Duck.kind, Duck.kindAt = kind, t
	end
	local want = Pose[kind](t, phase, moving, t - Duck.kindAt)
	if state ~= "Gone" and not scare and moving and math.floor(phase / math.pi) ~= math.floor(last / math.pi) and state ~= "Slide" then
		slap(fast)
	end

	-- He turns his head toward you: as a statue, when he notices you and while he chases you.
	local head = me.Character and me.Character:FindFirstChild("Head")
	if head and want.Head and not scare and (kind == "Statue" or fast) and t - Duck.kindAt > (if kind == "Statue" then 3 else 0) then
		local to = shown:PointToObjectSpace(head.Position) - Vector3.new(0, 7.6, 0)
		if to.Magnitude < 90 then
			want.Head[2] = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -78, 78)
			want.Head[1] += math.clamp(math.deg(math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))), -30, 30)
		end
	end

	local ease = 1 - math.exp(-(if scare or kind == "Notice" or kind == "Catch" then 26 elseif kind == "Statue" then 1.1 else 12) * dt)
	for joint, n in now do
		local w = want[joint]
		for k = 1, 6 do
			n[k] += ((w and w[k] or 0) - n[k]) * ease
		end
	end

	local base = scare or shown
	local solved = {}
	for _, joint in ORDER do
		local info, n = Layout.joints[joint], now[joint]
		local parent = info.parent
		local from = if parent then solved[parent] * CFrame.new(info.at - Layout.joints[parent].at) else base * CFrame.new(info.at)
		solved[joint] = from * CFrame.new(n[4], n[5], n[6]) * CFrame.Angles(rad(n[1]), rad(n[2]), rad(n[3]))
	end
	if state == "Gone" and not scare then
		for joint, frame in solved do
			solved[joint] = frame - Vector3.new(0, 500, 0)
		end
	end
	for i, piece in pieces do
		parts[i], frames[i] = piece.part, solved[piece.joint] * piece.offset
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	sounds.heart.CFrame = solved.Body
	Duck.solved = solved
end

return Duck
