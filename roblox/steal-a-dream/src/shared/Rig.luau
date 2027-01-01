-- Takes a character from Models plus a pose from Poses and works out where every shape goes.

local Rig = {}

local ONE = Vector3.one
local IDENTITY = CFrame.identity

local function prepare(model)
	if model.ready then
		return
	end
	local index = {}
	for i, bone in model.bones do
		index[bone.name] = i
		local parentPivot = if bone.parent then model.bones[index[bone.parent]].pivot else Vector3.zero
		bone.parentIndex = if bone.parent then index[bone.parent] else 0
		bone.offset = CFrame.new(bone.pivot - parentPivot)
	end
	for _, part in model.parts do
		part.boneIndex = index[part.bone]
		part.offset = CFrame.new(part.pos - model.bones[part.boneIndex].pivot)
			* CFrame.Angles(math.rad(part.rot.X), math.rad(part.rot.Y), math.rad(part.rot.Z))
	end
	model.ready = true
end
Rig.prepare = prepare

-- Calls put(partNumber, cframe, size) for every shape.
-- pose: bone name -> CFrame. squash: stretches the whole character (1, 1, 1 is normal).
function Rig.solve(model, root, pose, scale, squash, put)
	prepare(model)
	local world = {}
	for i, bone in model.bones do
		local parent = if bone.parentIndex == 0 then IDENTITY else world[bone.parentIndex]
		world[i] = parent * bone.offset * (pose[bone.name] or IDENTITY)
	end
	squash = squash or ONE
	local still = squash == ONE
	for i, part in model.parts do
		local at = world[part.boneIndex] * part.offset
		local size = part.size * scale
		if not still then
			size = Vector3.new(
				size.X * (at.RightVector * squash).Magnitude,
				size.Y * (at.UpVector * squash).Magnitude,
				size.Z * (at.LookVector * squash).Magnitude
			)
		end
		put(i, root * (at.Rotation + at.Position * squash * scale), size)
	end
end

-- Slides one pose toward another so a character never snaps between two animations.
function Rig.ease(current, target, amount)
	for name, goal in target do
		current[name] = (current[name] or IDENTITY):Lerp(goal, amount)
	end
	for name, now in current do
		if not target[name] then
			current[name] = now:Lerp(IDENTITY, amount)
		end
	end
end

return Rig
