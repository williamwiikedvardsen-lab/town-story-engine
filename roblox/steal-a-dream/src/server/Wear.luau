-- Puts hats and shoes on a character.

local Shared = game:GetService("ReplicatedStorage").Shared
local Models = require(Shared.Models)
local Build = require(Shared.Build)

local Wear = {}

local function attach(folder, limb, modelName, offset, scale)
	for _, shape in Models[modelName].parts do
		local part = Build.part(shape)
		part.Size *= scale
		local weld = Instance.new("Weld")
		weld.Part0 = limb
		weld.Part1 = part
		weld.C0 = CFrame.new(offset + shape.pos * scale)
			* CFrame.Angles(math.rad(shape.rot.X), math.rad(shape.rot.Y), math.rad(shape.rot.Z))
		weld.Parent = part
		part.Parent = folder
	end
end

function Wear.update(character, gear)
	local old = character:FindFirstChild("DreamGear")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "DreamGear"
	local head = character:FindFirstChild("Head")
	if head and Models["Hat" .. gear.Hat] then
		attach(folder, head, "Hat" .. gear.Hat, Vector3.new(0, head.Size.Y * 0.42, 0), math.clamp(head.Size.Y / 1.2, 0.8, 1.6))
	end
	for _, names in { { "LeftFoot", "Left Leg" }, { "RightFoot", "Right Leg" } } do
		local foot = character:FindFirstChild(names[1]) or character:FindFirstChild(names[2])
		if foot and Models["Shoes" .. gear.Shoes] then
			attach(folder, foot, "Shoes" .. gear.Shoes, Vector3.new(0, -foot.Size.Y / 2, 0), math.clamp(foot.Size.X, 0.8, 1.4))
		end
	end
	folder.Parent = character
end

return Wear
