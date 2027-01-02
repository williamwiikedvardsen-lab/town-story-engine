-- Everything that moves in Penguin River: the shutters, the lights that go out, and the cold black water.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Mood = require(script.Parent.Mood)
local Bay = require(script.Parent.Bay)

local models = ReplicatedStorage:WaitForChild("Models")
local River = { inside = false, dark = false, wade = false }
local shutters = {}
local nextRattle, nextSplash, lastBlink = 0, 0, nil

function River.start(meshes, parent)
	for i, door in Layout.river.doors do
		local part = meshes.Shutter and meshes.Shutter:Clone()
		if part then
			part.Parent = parent
			shutters[i] = { part = part, door = door, size = models.Shutter:GetAttribute("Size") }
		end
	end
end

-- root is my own body, or nil. at is the place I see and hear from.
function River.update(t, root, at)
	-- at two o'clock the shutters roll up by themselves
	local seconds = (Bay.time - Config.Penguins.WakeHour) * Config.Night.HourSeconds
	local open = math.clamp(seconds / 5, 0, 1)
	for _, s in shutters do
		local left = math.max(0.03, 1 - open) -- how much of it still hangs down
		s.part.Size = s.size * Vector3.new(1, left, 1)
		s.part.CFrame = CFrame.new(s.door.mid, Layout.river.high - s.size.Y * left / 2, s.door.z + 0.3)
	end
	if open > 0 and open < 1 and t > nextRattle then
		nextRattle = t + 0.3
		if (Layout.door(at, 0) - at).Magnitude < 110 then
			Mood.play("Rattle", 0.3 + math.random() * 0.08)
		end
	end

	River.inside = Layout.zone(at) == "Tunnel" and at.Y < 40
	SoundService.AmbientReverb = if River.inside then Enum.ReverbType.Cave elseif Layout.zone(at) == "Under" then Enum.ReverbType.StoneCorridor else Enum.ReverbType.NoReverb

	-- the lights go out for a moment
	local blink = workspace:GetAttribute("Blink")
	local since = blink and workspace:GetServerTimeNow() - blink
	River.dark = since ~= nil and since >= 0 and since < Config.Penguins.BlinkSeconds
	Mood.tunnelDark = River.dark
	if River.dark and River.inside and blink ~= lastBlink then
		lastBlink = blink
		Mood.play("Thud", 0.55)
	end

	-- the water in the middle is cold, and you are slow in it
	River.wade = root ~= nil and River.inside and root.Position.Y < 2.35
	if River.wade and not root.Anchored then
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if speed > 2.5 and t > nextSplash then
			nextSplash = t + 5 / (speed + 2)
			Mood.play("Wade", 1.3 + math.random() * 0.5)
			Bay.ripple(root.Position, 1.4 + speed * 0.12, Layout.river.water)
		end
	end
end

return River
