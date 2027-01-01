-- Runs on each player's own computer. It starts all the visuals and keeps them moving, once per frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Monsters = require(script.Parent:WaitForChild("Monsters"))
local Bubbles = require(script.Parent:WaitForChild("Bubbles"))
local Bases = require(script.Parent:WaitForChild("Bases"))
local Screen = require(script.Parent:WaitForChild("Screen"))
local Fx = require(script.Parent:WaitForChild("Fx"))

local me = Players.LocalPlayer
local Map = workspace:WaitForChild("Map")

Monsters.start(Map:WaitForChild("Level1"):WaitForChild("Beds"))
Bases.start(Map:WaitForChild("Plots"))
Bases.revealed = Screen.reveal

local shake, fov, tumble = 0, 70, 0

local function parts()
	local character = me.Character
	return character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart")
end

ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Tell").OnClientEvent:Connect(function(what, ...)
	if what == "Sold" then
		Screen.sold(...)
	elseif what == "Bought" then
		Screen.bought(...)
	elseif what == "Caught" then
		local direction = ...
		Screen.caught()
		shake = 1
		tumble = 1.1
		local humanoid, root = parts()
		if humanoid then
			Fx.burst(root.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 90), 10, 12)
			humanoid.PlatformStand = true -- lets the character roll over
			root.AssemblyLinearVelocity = direction * 34 + Vector3.new(0, 32, 0)
			root.AssemblyAngularVelocity = Vector3.new(direction.Z, 0, -direction.X) * 9
		end
	end
end)

-- Holding a dream makes you float: this pushes up a little while you are in the air.
local lift
local function float(root)
	local carrying = (me:GetAttribute("Carrying") or "") ~= ""
	if not lift or lift.Parent ~= root then
		lift = Instance.new("VectorForce")
		lift.Name = "DreamFloat"
		lift.RelativeTo = Enum.ActuatorRelativeTo.World
		lift.ApplyAtCenterOfMass = true
		lift.Attachment0 = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment") or Instance.new("Attachment", root)
		lift.Parent = root
	end
	lift.Force = Vector3.new(0, if carrying then root.AssemblyMass * workspace.Gravity * Config.CarryFloat else 0, 0)
end

-- On the treadmill you stand still, so play the character's own run animation in place.
local runTrack, runOwner
local function treadmillRun(humanoid)
	if runOwner ~= humanoid then
		runOwner, runTrack = humanoid, nil
		local animate = me.Character:FindFirstChild("Animate")
		local run = animate and animate:FindFirstChild("run")
		local animation = run and run:FindFirstChildOfClass("Animation")
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animation and animator then
			runTrack = animator:LoadAnimation(animation)
			runTrack.Priority = Enum.AnimationPriority.Action
			runTrack.Looped = true
		else
			runOwner = nil -- not loaded yet, try again next frame
		end
	end
	if runTrack then
		local should = me:GetAttribute("OnTreadmill") == true and humanoid.MoveDirection.Magnitude < 0.1
		if should and not runTrack.IsPlaying then
			runTrack:Play(0.2)
			runTrack:AdjustSpeed(1.2)
		elseif not should and runTrack.IsPlaying then
			runTrack:Stop(0.2)
		end
	end
end

Players.PlayerRemoving:Connect(Bubbles.left)

RunService.RenderStepped:Connect(function(dt)
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position

	-- Order matters: monsters hand over bubbles, bases catch them, and the rest stay with their player.
	Monsters.step(dt, now, eye)
	Bases.step(dt, now, eye)
	for _, player in Players:GetPlayers() do
		Bubbles.step(player, dt, now)
	end
	Fx.step(dt)
	Screen.step(dt, now)

	local humanoid, root = parts()
	if humanoid and root then
		float(root)
		treadmillRun(humanoid)
		if tumble > 0 then
			tumble -= dt
			if tumble <= 0 then
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
		shake = math.max(0, shake - dt * 2.2)
		local power = shake * shake * 0.9
		humanoid.CameraOffset = Vector3.new(math.sin(now * 61) * power, math.sin(now * 53) * power, 0)
	end
	-- The view opens up a little while you are being chased.
	fov += ((if Monsters.isChasing(me.UserId) == "Chase" then 80 else 70) - fov) * (1 - math.exp(-5 * dt))
	camera.FieldOfView = fov
end)
