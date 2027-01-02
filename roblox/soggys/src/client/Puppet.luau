-- A mascot made of pieces that turn on joints. Used by Duck (Soggy), Croc (Chomps), Flock (the penguins), Guard, and for the costumes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)

local Puppet = {}
Puppet.__index = Puppet
local rad = math.rad

-- who is the mascot's name. hear says how far away you can hear his sounds: { Step = 75 }
-- If there are many of them, each one has a number and gets copies of the pieces. without = { PieceName = true } leaves pieces out. size: 0.5 makes it half as big.
function Puppet.new(who, meshes, hear, number, without, size)
	local self = setmetatable({ joints = Layout.joints[who], order = {}, now = {}, pieces = {}, parts = {}, frames = {}, solved = {}, sounds = {}, size = size or 1 }, Puppet)
	-- parents first
	local placed, count = {}, 0
	for _ in self.joints do
		count += 1
	end
	while #self.order < count do
		for name, joint in self.joints do
			if not placed[name] and (not joint.parent or placed[joint.parent]) then
				placed[name] = true
				table.insert(self.order, name)
				self.now[name] = { 0, 0, 0, 0, 0, 0 }
			end
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = who .. (number or "") .. "Looks"
	for _, data in ReplicatedStorage:WaitForChild("Models"):GetChildren() do
		local mesh = meshes[data.Name]
		if data:GetAttribute("Who") == who and mesh and not (without and without[data.Name]) then
			local joint = data:GetAttribute("Joint")
			if number then
				mesh = mesh:Clone()
				mesh.Size = data:GetAttribute("Size") * self.size
			end
			mesh.Parent = folder
			table.insert(self.pieces, { part = mesh, joint = joint, offset = CFrame.new((data:GetAttribute("Center") - self.joints[joint].at) * self.size) })
		end
	end
	local heart = Instance.new("Part") -- his sounds come from here
	heart.Size, heart.Transparency, heart.Anchored = Vector3.one, 1, true
	heart.CanCollide, heart.CanQuery, heart.CanTouch = false, false, false
	heart.Parent = folder
	self.heart = heart
	for name, far in hear do
		local sound = Instance.new("Sound")
		sound.SoundId, sound.Volume = Config.Sounds[name][1], Config.Sounds[name][2] * 1.6
		sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 8, far
		sound.Parent = heart
		self.sounds[name] = sound
	end
	folder.Parent = workspace
	self.folder = folder
	return self
end

-- Moves every joint a bit closer to the pose: joint -> { turn x, turn y, turn z (degrees), move x, move y, move z }
function Puppet:ease(want, amount)
	for joint, n in self.now do
		local w = want[joint]
		for k = 1, 6 do
			n[k] += ((w and w[k] or 0) - n[k]) * amount
		end
	end
end

-- Puts all pieces in place around `base`.
function Puppet:show(base)
	local solved, k = self.solved, self.size
	for _, name in self.order do
		local joint, n = self.joints[name], self.now[name]
		local from = if joint.parent then solved[joint.parent] * CFrame.new((joint.at - self.joints[joint.parent].at) * k) else base * CFrame.new(joint.at * k)
		solved[name] = from * CFrame.new(n[4] * k, n[5] * k, n[6] * k) * CFrame.Angles(rad(n[1]), rad(n[2]), rad(n[3]))
	end
	for i, piece in self.pieces do
		self.parts[i], self.frames[i] = piece.part, solved[piece.joint] * piece.offset
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	self.heart.CFrame = solved.Body
end

function Puppet:play(name, speed)
	local sound = self.sounds[name]
	sound.PlaybackSpeed = speed
	sound.TimePosition = 0
	sound:Play()
	return sound
end

return Puppet
