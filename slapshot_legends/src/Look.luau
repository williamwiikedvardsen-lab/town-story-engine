-- Builds the blocks of a skater: on the ice, and as a 3D picture in the gear shop.
local Rig = require(script.Parent.Rig)
local Look = {}

local SHAPES = { Sphere = Enum.MeshType.Sphere, Head = Enum.MeshType.Head }
local FONT = Font.new("rbxasset://fonts/families/Bangers.json")
local LIMB = {}
for i, n in Rig.LIMBS do
	LIMB[n] = i
end
Look.LIMB = LIMB

Look.TRAILS = {
	Frost = { { 120, 200, 255 } }, Gold = { { 255, 214, 80 }, { 255, 160, 20 } }, Toxic = { { 150, 255, 80 }, { 30, 200, 90 } }, Fire = { { 255, 220, 80 }, { 255, 60, 20 } },
	Galaxy = { { 255, 110, 230 }, { 130, 80, 255 }, { 50, 60, 200 } }, Rainbow = { { 255, 70, 70 }, { 255, 210, 60 }, { 80, 230, 110 }, { 70, 160, 255 }, { 200, 90, 255 } },
}
function Look.trail(id)
	local list, keys = Look.TRAILS[id] or Look.TRAILS.Frost, {}
	for i, c in list do
		table.insert(keys, ColorSequenceKeypoint.new(if #list == 1 then 0 else (i - 1) / (#list - 1), Color3.fromRGB(c[1], c[2], c[3])))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, keys[1].Value))
	end
	return ColorSequence.new(keys)
end

function Look.part(d)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = d.name, d.size, d.color, Enum.Material[d.material]
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = d.size.X * d.size.Y * d.size.Z > 0.15
	p.Transparency = d.transparency or 0
	if SHAPES[d.shape] then
		local m = Instance.new("SpecialMesh")
		m.MeshType = SHAPES[d.shape]
		if d.shape == "Head" then
			m.Scale = Vector3.one * 1.25
			local face = Instance.new("Decal")
			face.Name, face.Face, face.Texture = "face", Enum.NormalId.Front, "rbxasset://textures/face.png"
			face.Parent = p
		end
		m.Parent = p
	end
	if d.text then
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = "Number", Enum.NormalId[d.face], Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Size, t.Text, t.TextScaled, t.TextColor3 = 1, UDim2.fromScale(1, 1), d.text, true, d.ink
		t.FontFace = FONT
		t.Parent = g
		g.Parent = p
	end
	return p
end

-- A skater inside a ViewportFrame. only = names of limbs, or nil for everything.
-- Returns a function that moves it: step(seconds, dance or nil)
function Look.doll(view, team, number, skin, gear, only)
	local state = Rig.state(false)
	state.phase = 0
	local parts, list = {}, Rig.parts(team, number, false, skin, gear)
	for _, d in list do
		if not only or table.find(only, d.limb) then
			local p = Look.part(d)
			p.Parent = view
			table.insert(parts, { p = p, limb = LIMB[d.limb], cf = d.cf })
		end
	end
	local function step(dt, dance)
		local pose = Rig.pose(state, { x = 0, z = 0, a = -math.pi / 2, vx = 0, vz = 0, puck = Vector3.new(1.2, 0, -3), cheer = dance ~= nil, dance = dance }, dt)
		for _, q in parts do
			q.p.CFrame = pose[q.limb] * q.cf
		end
	end
	step(1 / 60)
	return step
end

-- the ice machine the scorer rides on. Returns a list of { part, place }
function Look.machine(parent, team)
	local color = if team == 1 then Color3.fromRGB(216, 38, 47) else Color3.fromRGB(31, 95, 191)
	local cream, ink = Color3.fromRGB(255, 246, 227), Color3.fromRGB(22, 32, 44)
	local list = {}
	local function add(x, y, z, px, py, pz, c, material, round)
		local p = Look.part({ name = "Machine", size = Vector3.new(x, y, z), color = c, material = material or "SmoothPlastic" })
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Parent = parent
		table.insert(list, { p = p, cf = CFrame.new(px, py, pz) })
	end
	add(5, 2.6, 8.4, 0, 2.2, 0, cream)
	add(5.1, 0.7, 8.5, 0, 2, 0, color)
	add(4.4, 1.6, 4.6, 0, 4.2, 1.2, color)
	add(4.8, 0.35, 5, 0, 5.1, 1.2, cream)
	add(5.4, 0.8, 1.2, 0, 0.7, 4.6, ink)
	for _, x in { -1, 1 } do
		add(0.8, 0.8, 0.3, x * 1.6, 2.9, -4.3, Color3.fromRGB(255, 232, 150), "Neon")
		for _, z in { -2.6, 2.6 } do
			add(0.8, 2, 2, x * 2.5, 1, z, ink, nil, true)
		end
	end
	return list
end

return Look
