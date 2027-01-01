-- Turns one shape from Models into a real Roblox part.

local Build = {}

function Build.part(shape)
	local part = Instance.new("Part")
	part.Name = shape.bone
	part.Size = shape.size
	part.Color = shape.color
	part.Transparency = shape.alpha
	part.Material = if shape.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	if shape.shape == "cyl" then
		part.Shape = Enum.PartType.Cylinder
	elseif shape.shape == "ball" then
		-- A sphere mesh can be stretched into an egg shape. A normal Ball part can't.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	return part
end

return Build
