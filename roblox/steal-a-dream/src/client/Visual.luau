-- A character you can see: makes its parts once, then moves them every frame.

local Shared = game:GetService("ReplicatedStorage").Shared
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Paint = require(Shared.Paint)
local Build = require(Shared.Build)

local Visual = {}
Visual.__index = Visual

local folder = Instance.new("Folder")
folder.Name = "Visuals"
folder.Parent = workspace
Visual.folder = folder

local NO_POSE = {}

function Visual.new(modelName, scale, mutation)
	local self = setmetatable({}, Visual)
	self.model = Models[modelName]
	self.scale = scale or 1
	self.parts, self.frames, self.sizes = {}, {}, {}
	for i, shape in self.model.parts do
		local part = Build.part(shape)
		part.Anchored = true
		part.CastShadow = shape.alpha < 0.5
		part.Parent = folder
		self.parts[i] = part
		self.sizes[i] = Vector3.zero
	end
	self:paint(mutation or "", 0)
	return self
end

function Visual:paint(mutation, t)
	self.mutation = mutation
	for i, shape in self.model.parts do
		local color, shine, alpha = Paint.color(mutation, shape.color, shape.alpha, t, shape.pos.Y)
		local part = self.parts[i]
		part.Color = color
		if mutation ~= self.painted then
			part.Reflectance = shine
			part.Transparency = alpha
		end
	end
	self.painted = mutation
	self.shown = nil
end

-- Shows only the shapes with these tags (open eyes, closed eyes, angry eyebrows).
function Visual:show(key, tags)
	if self.shown == key then
		return
	end
	self.shown = key
	for i, shape in self.model.parts do
		if shape.tag then
			self.parts[i].Transparency = if tags[shape.tag] then shape.alpha else 1
		end
	end
end

function Visual:draw(root, pose, squash, scale)
	local parts, frames, sizes = self.parts, self.frames, self.sizes
	Rig.solve(self.model, root, pose or NO_POSE, self.scale * (scale or 1), squash, function(i, at, size)
		frames[i] = at
		-- Changing a size is slow, so skip changes too small to see.
		if (size - sizes[i]).Magnitude > 0.012 then
			sizes[i] = size
			parts[i].Size = size
		end
	end)
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Visual:destroy()
	for _, part in self.parts do
		part:Destroy()
	end
end

return Visual
