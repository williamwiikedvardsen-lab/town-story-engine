-- Builds SlapshotLegends.rbxl (and a parts list used for preview pictures). Run: lune run tools/build
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local R = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = R.Instance, R.Vector3, R.CFrame, R.Color3, R.Enum
local Config = require("../src/Config")
local game = Instance.new("DataModel")
local S = function(n) return game:GetService(n) end
local workspace = S("Workspace")
local rgb = Color3.fromRGB
local M = Enum.Material

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do o[k] = v end
	o.Parent = parent
	return o
end
local function part(parent, name, size, cf, color, material, extra)
	local p = new("Part", parent, { Name = name, Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Anchored = true,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	for k, v in extra or {} do p[k] = v end
	return p
end
local V, C = Vector3.new, CFrame.new
local UP = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder up
local RED, BLUE, WHITE = rgb(220, 40, 50), rgb(35, 105, 235), rgb(245, 248, 252)
local decor = { CanCollide = false, CastShadow = false }

-- ------------------------------------------------ arena
local arena = new("Model", workspace, { Name = "Arena" })
local L, W, K = Config.RINK_X, Config.RINK_Z, Config.CORNER
local ICE = rgb(226, 240, 250)
part(arena, "Floor", V(340, 2, 230), C(0, -1.3, 0), rgb(38, 42, 58), M.Concrete)
part(arena, "Ice", V(2 * (L - K), 2, 2 * W), C(0, -1, 0), ICE, M.SmoothPlastic, { Reflectance = 0.06 })
for _, s in { -1, 1 } do
	part(arena, "Ice", V(K, 2, 2 * (W - K)), C(s * (L - K / 2), -1, 0), ICE, M.SmoothPlastic, { Reflectance = 0.06 })
	for _, t in { -1, 1 } do
		part(arena, "IceCorner", V(1.99, 2 * K, 2 * K), C(s * (L - K), -1, t * (W - K)) * UP, ICE, M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Reflectance = 0.06 })
	end
end
-- lines
local function line(x, z, sx, sz, color, h)
	part(arena, "Line", V(sx, 0.04, sz), C(x, h or 0.03, z), color, M.SmoothPlastic, decor)
end
local function circle(x, z, r, color, n)
	for i = 1, n do
		local a = i / n * 2 * math.pi
		part(arena, "Circle", V(0.5, 0.04, 2 * math.pi * r / n + 0.15), C(x, 0.04, z) * CFrame.Angles(0, -a, 0) * C(r, 0, 0), color, M.SmoothPlastic, decor)
	end
end
local function spot(x, z, d, color)
	part(arena, "Spot", V(0.05, d, d), C(x, 0.04, z) * UP, color, M.SmoothPlastic, { Shape = Enum.PartType.Cylinder, CanCollide = false, CastShadow = false })
end
line(0, 0, 1.2, 2 * W, RED)
for _, s in { -1, 1 } do
	line(s * 28, 0, 1.2, 2 * W, BLUE)
	line(s * Config.GOAL_X, 0, 0.5, 2 * W - 9, RED)
	line(s * (Config.GOAL_X - 4), 0, 8, 2 * Config.GOAL_HALF + 4, rgb(130, 195, 250), 0.035)
	for _, t in { -1, 1 } do circle(s * 55, t * 22, 12, RED, 32); spot(s * 55, t * 22, 2.5, RED) end
end
circle(0, 0, 13, BLUE, 36)
spot(0, 0, 3, BLUE)

-- boards and glass all the way around
local pts = {}
for q = 0, 3 do
	local cx = (q == 0 or q == 3) and L - K or -(L - K)
	local cz = q < 2 and W - K or -(W - K)
	for i = 0, 8 do
		local a = (q + i / 8) * math.pi / 2
		table.insert(pts, V(cx + math.cos(a) * K, 0, cz + math.sin(a) * K))
	end
end
for i, a in pts do
	local b = pts[i % #pts + 1]
	local len = (b - a).Magnitude
	if len > 0.1 then
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b) -- inside of the rink is on a known side
		local out = V(mid.X, 0, mid.Z).Unit
		local right = (cf * C(1, 0, 0)).Position - mid
		local side = right:Dot(out) > 0 and 1 or -1
		local team = mid.X > 30 and BLUE or mid.X < -30 and RED or rgb(255, 205, 50)
		part(arena, "Board", V(1, 4, len + 0.3), cf * C(side * 0.5, 2, 0), WHITE)
		part(arena, "Kick", V(1.1, 0.8, len + 0.3), cf * C(side * 0.5, 0.4, 0), rgb(255, 205, 50), nil, decor)
		part(arena, "Rail", V(1.3, 0.4, len + 0.4), cf * C(side * 0.5, 4.2, 0), team, M.Neon, decor)
		part(arena, "Glass", V(0.3, 7, len + 0.1), cf * C(side * 0.6, 7.9, 0), rgb(190, 230, 255), M.Glass, { Transparency = 0.85, CastShadow = false })
		part(arena, "Barrier", V(1, 60, len + 0.3), cf * C(side * 0.6, 30, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
	end
end
-- goals
for _, s in { -1, 1 } do
	local g = new("Model", arena, { Name = s > 0 and "BlueGoal" or "RedGoal" })
	local gx, h, d = Config.GOAL_X, Config.GOAL_HALF, Config.GOAL_DEPTH
	local color = rgb(225, 30, 40)
	for _, t in { -1, 1 } do
		part(g, "Post", V(7, 0.7, 0.7), C(s * gx, 3.5, t * (h + 0.3)) * UP, color, nil, { Shape = Enum.PartType.Cylinder })
		part(g, "Side", V(d, 6.8, 0.3), C(s * (gx + d / 2), 3.4, t * (h + 0.3)), WHITE, M.Fabric, { Transparency = 0.55 })
		for i = 1, 4 do part(g, "Net", V(0.12, 6.8, 0.36), C(s * (gx + i * 1.2), 3.4, t * (h + 0.3)), WHITE, nil, decor) end
	end
	part(g, "Bar", V(0.7, 0.7, 2 * h + 1.3), C(s * gx, 7, 0), color)
	part(g, "Back", V(0.3, 6.8, 2 * h + 0.9), C(s * (gx + d), 3.4, 0), WHITE, M.Fabric, { Transparency = 0.55 })
	part(g, "Top", V(d, 0.3, 2 * h + 0.9), C(s * (gx + d / 2), 6.9, 0), WHITE, M.Fabric, { Transparency = 0.55 })
	for i = -5, 5 do part(g, "Net", V(0.36, 6.8, 0.12), C(s * (gx + d), 3.4, i * 1.2), WHITE, nil, decor) end
	for i = 1, 4 do part(g, "Net", V(0.36, 0.12, 2 * h + 0.9), C(s * (gx + d), i * 1.4, 0), WHITE, nil, decor) end
	-- players cannot walk into the goal (the puck can)
	part(g, "GoalBlock", V(1, 12, 2 * h), C(s * (gx + 0.7), 6, 0), WHITE, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
end
-- stands and crowd on both long sides
math.randomseed(7)
local shirts = { RED, BLUE, rgb(255, 205, 50), rgb(245, 245, 245), rgb(60, 190, 120), rgb(160, 80, 220) }
local skins = { rgb(255, 214, 180), rgb(222, 170, 125), rgb(150, 100, 70), rgb(95, 62, 44) }
local crowd = new("Model", workspace, { Name = "Crowd" })
for _, s in { -1, 1 } do
	for row = 1, 5 do
		local z, top = s * (W + 6 + row * 6), 2 + row * 3.2
		part(arena, "Stand", V(200, top, 6), C(0, top / 2, z), rgb(54, 60, 84), M.Concrete)
		part(arena, "Bench", V(196, 1, 2), C(0, top + 0.5, z + s * 1), s * row % 2 == 0 and rgb(80, 88, 120) or rgb(70, 78, 108), nil, decor)
		for i = -14, 14 do
			if math.random() < 0.72 then
				local x = i * 6.6 + math.random() * 2 - 1
				part(crowd, "Body", V(2.2, 2.6, 1.3), C(x, top + 2.2, z + s * 0.6), shirts[math.random(#shirts)], nil, decor)
				part(crowd, "Head", V(1.4, 1.4, 1.4), C(x, top + 4.2, z + s * 0.6), skins[math.random(#skins)], nil, decor)
			end
		end
	end
	part(arena, "SideWall", V(340, 60, 2), C(0, 29, s * 114), rgb(30, 34, 52), M.Concrete)
	part(arena, "EndWall", V(2, 60, 230), C(s * 169, 29, 0), rgb(30, 34, 52), M.Concrete)
	part(arena, "EndStripe", V(0.6, 3, 220), C(s * 167.6, 26, 0), s > 0 and BLUE or RED, M.Neon, decor)
	part(arena, "SideStripe", V(330, 1.5, 0.6), C(0, 32, s * 112.6), rgb(120, 220, 255), M.Neon, decor)
end
part(arena, "Roof", V(340, 2, 230), C(0, 60, 0), rgb(24, 27, 42), M.Metal)
for x = -2, 2 do
	part(arena, "Truss", V(2, 2, 226), C(x * 50, 55, 0), rgb(70, 76, 100), M.Metal, decor)
	for _, z in { -28, 0, 28 } do
		local lamp = part(arena, "Lamp", V(16, 0.8, 5), C(x * 50, 53.4, z), rgb(255, 252, 240), M.Neon, decor)
		if z ~= 0 then new("SpotLight", lamp, { Face = Enum.NormalId.Bottom, Angle = 110, Range = 60, Brightness = 1.2, Shadows = false }) end
	end
end
-- team signs on the end walls
local function sign(name, cf, size, str, color, face)
	local p = part(arena, name, size, cf, rgb(14, 17, 30), nil, decor)
	local sg = new("SurfaceGui", p, { Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 20, LightInfluence = 0 })
	new("TextLabel", sg, { Size = R.UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = str, TextScaled = true, TextColor3 = color, FontFace = R.Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy) })
end
sign("SignBlue", C(167, 40, 0), V(1, 14, 110), "SLAPSHOT LEGENDS", rgb(140, 190, 255), Enum.NormalId.Left)
sign("SignRed", C(-167, 40, 0), V(1, 14, 110), "SLAPSHOT LEGENDS", rgb(255, 150, 155), Enum.NormalId.Right)

-- ------------------------------------------------ puck
local puck = part(workspace, "Puck", V(0.9, 2.8, 2.8), C(0, 0.5, 0) * UP, rgb(18, 18, 22), nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false })
local a0 = new("Attachment", puck, { Name = "A0", CFrame = C(0, 0, 1.2) })
local a1 = new("Attachment", puck, { Name = "A1", CFrame = C(0, 0, -1.2) })
new("Trail", puck, { Name = "Trail", Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35, Enabled = false, LightEmission = 0.8, FaceCamera = true,
	Color = R.ColorSequence.new(rgb(120, 220, 255)) })
new("Fire", puck, { Name = "Fire", Size = 7, Heat = 6, Enabled = false })
local ps = new("Configuration", workspace, { Name = "PuckState" })
ps:SetAttribute("P", V(0, 0.5, 0)); ps:SetAttribute("V", V(0, 0, 0))
new("ObjectValue", ps, { Name = "Carrier" })
new("Folder", workspace, { Name = "Bots" })

-- ------------------------------------------------ bot and stick
local storage = S("ServerStorage")
local stick = new("Model", storage, { Name = "Stick" }) -- placed relative to the HumanoidRootPart
part(stick, "Shaft", V(0.3, 0.3, 4.9), CFrame.lookAt(V(1, 0.1, -0.9), V(2.2, -2.7, -3.4)) * C(0, 0, -1.9), rgb(196, 140, 80), M.Wood, { CanCollide = false, Massless = true })
part(stick, "Blade", V(0.35, 0.7, 1.9), C(2.2, -2.55, -3.5), rgb(25, 25, 30), nil, { CanCollide = false, Massless = true })

local rig = new("Model", storage, { Name = "Skater" })
local skin, pants = rgb(255, 214, 180), rgb(28, 32, 48)
local function limb(name, size, pos, color, rot)
	return part(rig, name, size, C(pos) * (rot or C()), color, nil, { Anchored = false, CanCollide = name == "HumanoidRootPart" or name == "Torso" })
end
local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 3, 0), skin)
root.Transparency = 1
local torso = limb("Torso", V(2, 2, 1), V(0, 3, 0), RED)
local head = limb("Head", V(1.25, 1.25, 1.25), V(0, 4.63, 0), skin)
local hold = CFrame.Angles(math.rad(50), 0, 0)
local function joint(name, p1, c0, c1)
	p1.CFrame = (name == "RootJoint" and root or torso).CFrame * c0 * c1:Inverse()
	new("Motor6D", name == "RootJoint" and root or torso, { Name = name, Part0 = name == "RootJoint" and root or torso, Part1 = p1, C0 = c0, C1 = c1 })
end
joint("RootJoint", torso, C(), C())
joint("Neck", head, C(0, 1, 0), C(0, -0.63, 0))
joint("Right Shoulder", limb("Right Arm", V(1, 2, 1), V(), RED), C(1.5, 0.5, 0) * hold, C(0, 0.5, 0))
joint("Left Shoulder", limb("Left Arm", V(1, 2, 1), V(), RED), C(-1.5, 0.5, 0) * hold * CFrame.Angles(0, 0, math.rad(18)), C(0, 0.5, 0))
joint("Right Hip", limb("Right Leg", V(1, 2, 1), V(), pants), C(0.5, -1, 0), C(0, 1, 0))
joint("Left Hip", limb("Left Leg", V(1, 2, 1), V(), pants), C(-0.5, -1, 0), C(0, 1, 0))
local function extra(name, base, size, off, color, material)
	local p = part(rig, name, size, base.CFrame * off, color, material, { Anchored = false, CanCollide = false, Massless = true })
	new("WeldConstraint", p, { Part0 = base, Part1 = p })
	return p
end
extra("Helmet", head, V(1.45, 0.75, 1.45), C(0, 0.42, 0.02), rgb(240, 243, 250))
extra("HelmetBack", head, V(1.45, 0.7, 0.5), C(0, -0.1, 0.5), rgb(240, 243, 250))
extra("Visor", head, V(1.35, 0.35, 0.12), C(0, 0.05, -0.68), rgb(40, 50, 75), M.Glass)
extra("Stripe", torso, V(2.04, 0.35, 1.04), C(0, -0.45, 0), WHITE)
for _, n in { "Right Leg", "Left Leg" } do
	local leg = rig:FindFirstChild(n)
	extra("Skate", leg, V(1.06, 0.6, 1.3), C(0, -0.7, -0.12), rgb(16, 16, 20))
	extra("Steel", leg, V(0.14, 0.12, 1.4), C(0, -0.95, -0.12), rgb(200, 208, 220), M.Metal)
end
new("Humanoid", rig, { RigType = Enum.HumanoidRigType.R6, HipHeight = 0, WalkSpeed = 0, JumpPower = 0, UseJumpPower = true, MaxHealth = 100, Health = 100, BreakJointsOnDeath = false })
rig.PrimaryPart = root

-- ------------------------------------------------ settings, remotes and scripts
new("SpawnLocation", workspace, { Name = "Spawn", Size = V(10, 1, 10), CFrame = C(0, -0.45, 30), Anchored = true, Transparency = 1, CanCollide = false, Neutral = true, Duration = 0 })
workspace.Gravity = 196.2
workspace.StreamingEnabled = false
local light = S("Lighting")
for k, v in { Ambient = rgb(120, 128, 150), OutdoorAmbient = rgb(120, 128, 150), Brightness = 2, ClockTime = 14, GlobalShadows = true, EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.5 } do light[k] = v end
new("BloomEffect", light, { Intensity = 0.5, Size = 20, Threshold = 1.6 })
new("ColorCorrectionEffect", light, { Saturation = 0.15, Contrast = 0.08 })
local teams = S("Teams")
new("Team", teams, { Name = "Red", TeamColor = R.BrickColor.new("Bright red"), AutoAssignable = false })
new("Team", teams, { Name = "Blue", TeamColor = R.BrickColor.new("Bright blue"), AutoAssignable = false })
local sp = S("StarterPlayer")
sp.CameraMaxZoomDistance = 40
local rs = S("ReplicatedStorage")
local remotes = new("Folder", rs, { Name = "Remotes" })
for _, n in { "Action", "Fx", "Profile" } do new("RemoteEvent", remotes, { Name = n }) end
new("RemoteFunction", remotes, { Name = "Menu" })
local state = new("Configuration", rs, { Name = "State" })
for k, v in { Red = 0, Blue = 0, Time = Config.MATCH_SECONDS, Message = "", Sub = "" } do state:SetAttribute(k, v) end
local shared = new("Folder", rs, { Name = "Shared" })
for _, n in { "Config", "Spins", "Sim", "HUD" } do new("ModuleScript", shared, { Name = n, Source = fs.readFile(`src/{n}.luau`) }) end
new("Script", S("ServerScriptService"), { Name = "Server", Source = fs.readFile("src/Server.server.luau") })
new("LocalScript", new("StarterPlayerScripts", sp, { Name = "StarterPlayerScripts" }), { Name = "Client", Source = fs.readFile("src/Client.client.luau") })

fs.writeFile("SlapshotLegends.rbxl", R.serializePlace(game))

-- parts list for the preview pictures
if process.args[1] then
	local out = {}
	for _, src in { workspace, storage } do
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				table.insert(out, { n = p.Name, g = p.Parent.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() },
					k = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, cyl = p:IsA("Part") and p.Shape == Enum.PartType.Cylinder })
			end
		end
	end
	fs.writeFile(process.args[1], serde.encode("json", out))
	print("parts", #out)
end
