-- Everything that moves in the staff basement: its door, the lights, the key and the costumes. And the garbage truck.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Bay = require(script.Parent.Bay)
local Flock = require(script.Parent.Flock)
local Mood = require(script.Parent.Mood)
local Puppet = require(script.Parent.Puppet)
local Screen = require(script.Parent.Screen)

local me = Players.LocalPlayer
local models = ReplicatedStorage:WaitForChild("Models")
local place = Layout.cellar
local Cellar = { inside = false, shake = 0 }
local door, arms, lights, costumes, key = {}, {}, {}, {}, nil
local near, nextSplash, nextBeep, fell, beep = nil, 0, 0, false, nil
local OVER = Vector3.new(84.5, 13.4, 0) -- the top of the wall, where the arms of the truck turn

-- An empty Soggy on a hook: everything hangs down.
local function limp(i, yaw)
	local k = math.sin(i * 2.4) * 6
	return {
		Body = { 3, 0, k * 0.4 }, Head = { -40, yaw, k }, Jaw = { -16, 0, 0 }, ArmL = { 5, 0, 2 }, ArmR = { 4, 0, -2 }, HandL = { 4, 0, 3 }, HandR = { 3, 0, -3 },
		LegL = { -2, 0, -2 }, LegR = { 2, 0, 2 }, FootL = { -42, 0, 0 }, FootR = { -46, 0, 0 },
	}
end

function Cellar.start(meshes, parent)
	local function take(list, name, offset)
		if meshes[name] then
			meshes[name].Parent = parent
			table.insert(list, { part = meshes[name], center = (offset or CFrame.identity) * CFrame.new(models[name]:GetAttribute("Center")) })
		end
	end
	take(door, "HutDoor")
	take(door, "HutWords")
	take(arms, "TruckArms")
	take(arms, "TruckBeacon")
	if meshes.StaffKey then
		key = meshes.StaffKey
		key.CFrame = CFrame.new(place.key + models.StaffKey:GetAttribute("Center"))
		key.Parent = parent
	end
	for _, post in workspace:WaitForChild("Lights"):GetChildren() do
		if post:GetAttribute("Under") then
			table.insert(lights, post.Light)
		end
	end
	for i, at in place.costumes do
		local puppet = Puppet.new("Soggy", meshes, {}, 200 + i, { SoggySpark = true })
		puppet:ease(limp(i, 0), 1)
		puppet:show(at)
		puppet.folder.Parent = nil
		costumes[i] = { puppet = puppet, at = at, yaw = 0 }
	end
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = Config.Sounds.Whistle[1], 1.3, 0.9
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 20, 260
	sound.Parent = workspace:WaitForChild("TruckSpot")
	beep = sound
	workspace:WaitForChild("ExitSpot").ExitPrompt.Triggered:Connect(function()
		if not me:GetAttribute("Key") then
			Screen.hint("Locked. Somewhere there must be a key.", 4)
		end
	end)
end

-- One of the costumes turns its head to you, but only while you don't look at it.
local function stare(dt)
	local camera = workspace.CurrentCamera
	local one = costumes[math.floor(Bay.time * 4) % #costumes + 1]
	local head = me.Character and me.Character:FindFirstChild("Head")
	if not one or not head or Flock.visible(camera, one.at.Position + Vector3.new(0, 3, 0)) then
		return
	end
	local to = one.at:PointToObjectSpace(head.Position)
	local yaw = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -80, 80)
	if math.abs(yaw - one.yaw) > 12 then
		one.yaw = yaw
		local pose = limp(0, yaw)
		pose.Head[1] = -8
		one.puppet:ease(pose, 1)
		one.puppet:show(one.at)
	end
end

-- root is my own body, or nil. at is the place I see and hear from.
function Cellar.update(dt, t, root, at)
	Cellar.inside = Layout.zone(at) == "Under"
	local hut = (at - place.door).Magnitude
	local want = Cellar.inside or (Bay.time >= Config.Guard.WakeHour and hut < 40)
	if want ~= near then -- nobody can see the basement from far away, so it sleeps
		near = want
		for _, light in lights do
			light.Enabled = want
		end
		for _, costume in costumes do
			costume.puppet.folder.Parent = if want then workspace else nil
		end
	end

	-- at three o'clock something kicks the door out. It falls flat on the ground.
	local seconds = (Bay.time - Config.Guard.WakeHour) * Config.Night.HourSeconds
	local fall = math.clamp(seconds / 0.5, 0, 1)
	local bounce = if seconds > 0.5 and seconds < 1 then math.sin((seconds - 0.5) * 2 * math.pi) * 5 else 0
	local lies = CFrame.new(place.door) * CFrame.Angles(0, 0, math.rad(math.min(88, 88 * fall * fall) - bounce))
	for _, piece in door do
		piece.part.CFrame = lies * piece.center
	end
	if fall >= 1 and not fell then
		fell = true
		if seconds < 3 and not Mood.quiet then
			Mood.play("Thud", 0.28)
			Mood.play("Rattle", 0.24)
			Cellar.shake = math.clamp(1.3 - hut / 130, 0.25, 1)
		end
	elseif fall < 1 then
		fell = false
	end
	Cellar.shake *= math.exp(-2.2 * dt)

	if key then
		local mine = me:GetAttribute("Key") == true
		key.Transparency = if mine then 1 else 0
		workspace.KeySpot.KeyPrompt.Enabled = not mine
	end
	if Cellar.inside then
		stare(dt)
		if root and not root.Anchored then
			local v = root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			if speed > 2.5 and t > nextSplash then
				for _, puddle in place.puddles do
					local gap = root.Position - puddle.at
					if Vector3.new(gap.X, 0, gap.Z).Magnitude < puddle.size then
						nextSplash = t + 5 / (speed + 2)
						Mood.play("Wade", 1.5 + math.random() * 0.4)
						Bay.ripple(root.Position, 1.2 + speed * 0.14, place.floor + 0.08)
						break
					end
				end
			end
		end
	end

	-- the garbage truck: its arms come over the wall, beeping
	local late = (Bay.time - Config.Truck.At) * Config.Night.HourSeconds
	local out = math.clamp(late / Config.Truck.Arrive, 0, 1) * math.clamp((Config.Truck.Seconds - late) / 3, 0, 1)
	out = out * out * (3 - 2 * out)
	local here = late > 0 and late < Config.Truck.Seconds
	local frame = CFrame.new(OVER.X, OVER.Y, place.dumpster.Z) * CFrame.Angles(0, 0, math.rad(-118 * (1 - out)))
	local flash = math.sin(t * 9) > 0
	for _, piece in arms do
		piece.part.CFrame = frame * piece.center
		piece.part.Transparency = if out > 0 then 0 else 1
		if piece.part.Name == "TruckBeacon" then
			piece.part.Color = if flash then Color3.fromRGB(255, 160, 50) else Color3.fromRGB(70, 40, 20)
		end
	end
	workspace.TruckSpot.Light.Enabled = here and flash
	if here and t > nextBeep then
		nextBeep = t + 0.95
		beep.TimePosition = 0
		beep:Play()
	end
end

return Cellar
