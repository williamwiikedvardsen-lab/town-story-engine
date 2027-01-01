-- Hockey clothes for any Roblox character (R6 or R15): jersey stripes, number, gloves, pants, skates.
local Gear = {}
local rgb = Color3.fromRGB
Gear.INK, Gear.CREAM, Gear.GOLD = rgb(22, 32, 44), rgb(255, 246, 227), rgb(246, 184, 28)
Gear.TEAMS = { rgb(216, 38, 47), rgb(31, 95, 191) }
local M = Enum.Material

local function add(base, name, size, offset, color, material, mesh)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, color, material or M.SmoothPlastic
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.Anchored = false, false, false, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = base.CFrame * offset
	if mesh then
		local m = Instance.new("SpecialMesh")
		m.MeshType = mesh
		m.Parent = p
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = base, p
	w.Parent = p
	p.Parent = base.Parent
	p:SetAttribute("Gear", true)
	return p
end
local function wrap(base, name, y, h, grow, color, material) -- a band around a body part; y and h are 0..1 of its height
	local s = base.Size
	return add(base, name, Vector3.new(s.X + grow, s.Y * h, s.Z + grow), CFrame.new(0, s.Y * y, 0), color, material)
end
local function label(part, face, text, color)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud = "Number", face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
	g.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Size, t.Text, t.TextScaled, t.TextColor3 = 1, UDim2.fromScale(1, 1), text, true, color
	t.FontFace = Font.new("rbxasset://fonts/families/Bangers.json")
	t.Parent = g
	g.Parent = part
end

local function skate(leg, bottom, width, length)
	add(leg, "Boot", Vector3.new(width, 0.5, length), CFrame.new(0, bottom + 0.42, -0.12), Gear.INK)
	add(leg, "Toe", Vector3.new(width * 0.96, 0.34, 0.4), CFrame.new(0, bottom + 0.34, -length / 2 - 0.1), Gear.INK, nil, Enum.MeshType.Sphere)
	add(leg, "Lace", Vector3.new(width * 0.5, 0.06, 0.5), CFrame.new(0, bottom + 0.69, -0.4), Gear.CREAM)
	add(leg, "Holder", Vector3.new(0.26, 0.16, length * 0.95), CFrame.new(0, bottom + 0.12, -0.12), Gear.CREAM)
	add(leg, "Steel", Vector3.new(0.1, 0.1, length * 1.1), CFrame.new(0, bottom + 0.03, -0.12), rgb(190, 200, 210), M.Metal)
end

function Gear.apply(model, team, number, options)
	options = options or {}
	local color, ink, cream = Gear.TEAMS[team], Gear.INK, Gear.CREAM
	local old = {}
	for _, o in model:GetDescendants() do
		if o:IsA("Shirt") or o:IsA("ShirtGraphic") or o:IsA("Pants") or o:GetAttribute("Gear") then
			table.insert(old, o)
		end
	end
	for _, o in old do
		o:Destroy()
	end
	local body = model:FindFirstChildOfClass("BodyColors")
	if body then
		body:Destroy() -- we colour the parts ourselves
	end
	local function part(name)
		local p = model:FindFirstChild(name)
		return if p and p:IsA("BasePart") then p else nil
	end
	local r6 = part("Torso")
	local torso = r6 or part("UpperTorso")
	if not torso then
		return
	end
	local s = torso.Size
	torso.Color = color
	wrap(torso, "Yoke", 0.4, 0.2, 0.1, cream)
	wrap(torso, "YokeTrim", 0.28, 0.05, 0.12, ink)
	if r6 then
		wrap(torso, "Hem", -0.33, 0.12, 0.08, cream)
		wrap(torso, "HemTrim", -0.43, 0.14, 0.1, ink)
	elseif part("LowerTorso") then
		part("LowerTorso").Color = ink
	end
	local back = add(torso, "BackNumber", Vector3.new(s.X * 0.62, s.Y * 0.56, 0.06), CFrame.new(0, -s.Y * 0.02, s.Z / 2 + 0.05), color)
	label(back, Enum.NormalId.Back, tostring(number), cream)
	local crest = add(torso, "Crest", Vector3.new(s.X * 0.42, s.Y * 0.4, 0.08), CFrame.new(0, -s.Y * 0.03, -s.Z / 2 - 0.05), cream, nil, Enum.MeshType.Sphere)
	add(torso, "CrestPuck", Vector3.new(s.X * 0.26, s.Y * 0.13, 0.12), CFrame.new(0, -s.Y * 0.03, -s.Z / 2 - 0.08) * CFrame.Angles(0, 0, math.rad(-18)), ink)
	crest.CastShadow = false

	for _, side in { "Right", "Left" } do
		local arm = part(side .. " Arm")
		local out = if side == "Right" then 1 else -1
		if arm then
			arm.Color = color
			local a = arm.Size
			add(arm, "Shoulder", Vector3.new(a.X + 0.34, 0.95, a.Z + 0.3), CFrame.new(out * 0.06, a.Y * 0.36, 0), color, nil, Enum.MeshType.Sphere)
			wrap(arm, "Sleeve", 0.02, 0.13, 0.06, cream)
			wrap(arm, "SleeveTrim", -0.08, 0.06, 0.08, ink)
			wrap(arm, "Cuff", -0.2, 0.13, 0.3, color)
			wrap(arm, "Glove", -0.38, 0.25, 0.22, ink)
			for i = -1, 1 do
				add(arm, "Finger", Vector3.new(0.3, 0.34, 0.12), CFrame.new(i * 0.36, -a.Y * 0.4, -a.Z / 2 - 0.13), rgb(52, 66, 84))
			end
		else
			local upper, lower, hand = part(side .. "UpperArm"), part(side .. "LowerArm"), part(side .. "Hand")
			if upper and lower and hand then
				upper.Color, lower.Color = color, color
				add(upper, "Shoulder", upper.Size * 1.2, CFrame.new(out * 0.04, upper.Size.Y * 0.2, 0), color, nil, Enum.MeshType.Sphere)
				wrap(lower, "Sleeve", 0.2, 0.22, 0.06, cream)
				wrap(lower, "SleeveTrim", 0.04, 0.09, 0.08, ink)
				wrap(lower, "Cuff", -0.25, 0.25, 0.25, color)
				add(hand, "Glove", Vector3.new(hand.Size.X + 0.25, hand.Size.Y + 0.35, hand.Size.Z + 0.2), CFrame.new(), ink)
			end
		end
		local leg = part(side .. " Leg")
		if leg then
			leg.Color = cream
			wrap(leg, "Pants", 0.33, 0.36, 0.14, ink)
			wrap(leg, "PantStripe", 0.33, 0.37, 0.02, ink)
			add(leg, "SideStripe", Vector3.new(0.05, leg.Size.Y * 0.36, 0.3), CFrame.new(out * (leg.Size.X / 2 + 0.08), leg.Size.Y * 0.33, 0), color)
			wrap(leg, "Sock", -0.03, 0.16, 0.06, color)
			wrap(leg, "SockTrim", -0.16, 0.05, 0.08, ink)
			skate(leg, -leg.Size.Y / 2, leg.Size.X + 0.08, leg.Size.Z + 0.25)
		else
			local upper, lower, foot = part(side .. "UpperLeg"), part(side .. "LowerLeg"), part(side .. "Foot")
			if upper and lower and foot then
				upper.Color, lower.Color = ink, cream
				wrap(upper, "Pants", 0.05, 0.8, 0.12, ink)
				wrap(lower, "Sock", 0.1, 0.25, 0.06, color)
				wrap(lower, "SockTrim", -0.08, 0.08, 0.08, ink)
				skate(foot, -foot.Size.Y / 2, foot.Size.X + 0.08, foot.Size.Z + 0.1)
			end
		end
	end

	local head = part("Head")
	if options.helmet and head then
		local shell = if options.goalie then cream else color
		add(head, "Helmet", Vector3.new(1.62, 1.3, 1.72), CFrame.new(0, 0.34, 0.05), shell, nil, Enum.MeshType.Sphere)
		add(head, "HelmetBand", Vector3.new(1.42, 0.24, 1.46), CFrame.new(0, 0.3, 0.04), shell)
		add(head, "Ridge", Vector3.new(0.34, 0.2, 1.3), CFrame.new(0, 0.95, 0.05), if options.goalie then color else cream)
		for _, x in { -1, 1 } do
			add(head, "Ear", Vector3.new(0.16, 0.6, 0.55), CFrame.new(x * 0.68, 0.02, 0.1), shell)
			add(head, "Strap", Vector3.new(0.06, 0.5, 0.1), CFrame.new(x * 0.63, -0.38, -0.1), ink)
		end
		if options.goalie then
			for i = -2, 2 do
				add(head, "Cage", Vector3.new(0.06, 0.9, 0.06), CFrame.new(i * 0.24, -0.15, -0.78), rgb(190, 200, 210), M.Metal)
			end
			for i = 0, 2 do
				add(head, "Cage", Vector3.new(1.2, 0.06, 0.06), CFrame.new(0, 0.2 - i * 0.36, -0.79), rgb(190, 200, 210), M.Metal)
			end
			add(head, "Chin", Vector3.new(1.1, 0.3, 0.3), CFrame.new(0, -0.62, -0.62), cream)
		else
			local visor = add(head, "Visor", Vector3.new(1.3, 0.34, 0.08), CFrame.new(0, 0.1, -0.76), rgb(170, 215, 235), M.Glass)
			visor.Transparency = 0.45
		end
	end
	if options.goalie and r6 then
		for _, side in { "Right", "Left" } do
			local leg = part(side .. " Leg")
			add(leg, "Pad", Vector3.new(1.2, 1.9, 0.42), CFrame.new(0, 0.02, -0.72), cream)
			add(leg, "PadStripe", Vector3.new(1.22, 0.3, 0.44), CFrame.new(0, 0.45, -0.72), color)
			add(leg, "PadStripe", Vector3.new(1.22, 0.3, 0.44), CFrame.new(0, -0.35, -0.72), color)
			add(leg, "PadKnee", Vector3.new(1.24, 0.12, 0.5), CFrame.new(0, 0.15, -0.72), ink)
		end
		add(part("Right Arm"), "Blocker", Vector3.new(1.3, 1.5, 0.3), CFrame.new(0, -0.55, -0.72), cream)
		add(part("Right Arm"), "BlockerStripe", Vector3.new(1.32, 0.3, 0.32), CFrame.new(0, -0.55, -0.72), color)
		add(part("Left Arm"), "Catcher", Vector3.new(1.6, 1.5, 0.9), CFrame.new(0, -0.9, -0.3), rgb(150, 92, 52), nil, Enum.MeshType.Sphere)
		add(part("Left Arm"), "CatcherCuff", Vector3.new(1.35, 0.4, 1.3), CFrame.new(0, -0.3, 0), cream)
	end
end

return Gear
