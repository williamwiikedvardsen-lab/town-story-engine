-- Packs the map, the models and all the code into SoggysSplashPark.rbxl.
-- Run from this game's folder:  lune run tools/build     (after python art/make_models.py)

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local env = require("./env")

local Vector3, CFrame, Color3, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local NumberSequence, NumberRange, NumberSequenceKeypoint, ColorSequence = roblox.NumberSequence, roblox.NumberRange, roblox.NumberSequenceKeypoint, roblox.ColorSequence
local game = roblox.Instance.new("DataModel")
local layout = serde.decode("json", fs.readFile("art/layout.json"))
local models = serde.decode("json", fs.readFile("art/models.json"))
local pictures = serde.decode("json", fs.readFile("art/pictures.json"))

local function add(class, name, parent, props)
	local object = roblox.Instance.new(class)
	object.Name = name
	for key, value in props or {} do
		object[key] = value
	end
	object.Parent = parent
	return object
end
local function vector(t)
	return Vector3.new(t[1], t[2], t[3])
end
-- One StringValue can't hold more than 200,000 letters, so long text is cut into pages.
local function pages(text, parent)
	for i = 1, math.ceil(#text / 180000) do
		add("StringValue", tostring(i), parent, { Value = string.sub(text, (i - 1) * 180000 + 1, i * 180000) })
	end
end
local function ghost(name, parent, size, at)
	return add("Part", name, parent, { Size = size, CFrame = at, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end

local workspace = game:GetService("Workspace")
workspace.StreamingEnabled = false -- the map is small, so every player can have all of it

-- what players stand on and bump into (the models are only for looks)
local solids = add("Folder", "Solids", workspace)
local kinds = { Wall = add("Folder", "Wall", solids), Rail = add("Folder", "Rail", solids), Tube = add("Folder", "Tube", solids) }
for _, s in layout.solids do
	local part = ghost(s.kind, kinds[s.kind], vector(s.size), CFrame.new(vector(s.at)) * CFrame.Angles(0, math.rad(s.turn[2]), 0) * CFrame.Angles(math.rad(s.turn[1]), 0, 0))
	part.CanCollide, part.CanQuery = true, true
end
-- some more that the game can switch off: the gate to the wave pool, the grate in the crocodile's mouth, and the shutters of the tunnel
local gate, mouth, doors = layout.gate, layout.wave.mouth, layout.river.doors
local function shutter(door)
	return { Vector3.new(door[2] - door[1], layout.river.doorHigh, 1), Vector3.new((door[1] + door[2]) / 2, layout.river.doorHigh / 2, door[3]) }
end
for name, box in {
	GateSolid = { Vector3.new(gate[2] - gate[1], 11.5, 1), Vector3.new((gate[1] + gate[2]) / 2, 5.75, gate[3]) },
	GrateSolid = { Vector3.new(mouth[2] - mouth[1], 20, 1), Vector3.new((mouth[1] + mouth[2]) / 2, -4, mouth[3] + 0.5) },
	HutSolid = { Vector3.new(0.6, 9.9, 8), Vector3.new(layout.cellar.door[1] + 0.2, 4.95, layout.cellar.door[2]) },
	ShutterEast = shutter(doors[1]), ShutterWest = shutter(doors[2]),
} do
	local part = ghost(name, kinds.Wall, box[1], CFrame.new(box[2]))
	part.CanCollide, part.CanQuery = true, true
end
add("SpawnLocation", "Start", workspace, { Size = Vector3.new(14, 0.2, 8), CFrame = CFrame.new(-77, 0.1, 0) * CFrame.Angles(0, math.rad(-90), 0), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, Duration = 0, Neutral = true })

workspace.Start.Enabled = false -- everybody begins in the lobby; the park's own server turns this on

-- The lobby. Servers that only run the park throw all of this away.
local lobby = add("Folder", "Lobby", workspace)
local floors = add("Folder", "Solids", lobby)
for _, s in layout.lobby.solids do
	local part = ghost("Wall", floors, vector(s.size), CFrame.new(vector(s.at)) * CFrame.Angles(0, math.rad(s.turn), 0))
	part.CanCollide, part.CanQuery = true, true
end
local start = layout.lobby.start
add("SpawnLocation", "LobbyStart", lobby, { Size = Vector3.new(14, 0.2, 26), CFrame = CFrame.new(start[1], 0.1, start[2]) * CFrame.Angles(0, math.rad(-90), 0), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, Duration = 0, Neutral = true })
local pads = add("Folder", "Pads", lobby)
for i, p in layout.lobby.pads do
	local pad = ghost("Pad" .. i, pads, Vector3.new(1, 1, 1), CFrame.new(p[1], 0.5, p[2]))
	pad:SetAttribute("State", "Free")
	add("PointLight", "Light", pad, { Range = 15, Brightness = 1.4, Color = Color3.fromRGB(120, 220, 255) })
	local jets = ghost("Jets", pad, Vector3.new(layout.lobby.size * 2 - 1, 0.2, layout.lobby.size * 2 - 1), CFrame.new(p[1], 0.5, p[2]))
	add("ParticleEmitter", "Water", jets, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Rate = 130, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(16, 21), SpreadAngle = roblox.Vector2.new(3, 3),
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -55, 0), Size = NumberSequence.new(0.5, 0.9), Color = ColorSequence.new(Color3.fromRGB(190, 225, 235)), Transparency = NumberSequence.new(0.35, 1), LightInfluence = 0.8,
	})
end

-- Soggy: only his place. The client draws the rest.
local soggy = ghost("Soggy", workspace, Vector3.one, CFrame.new(-16, -2, 0) * CFrame.Angles(0, math.rad(90), 0))
soggy:SetAttribute("State", "Statue")
soggy:SetAttribute("Target", 0)

-- Chomps: the same. And the swim ring on the island.
local chomps = ghost("Chomps", workspace, Vector3.one, CFrame.new(20, layout.wave.water, -165))
chomps:SetAttribute("State", "Sleep")
chomps:SetAttribute("Target", 0)
local ring = ghost("RingSpot", workspace, Vector3.one, CFrame.new(vector(layout.wave.ring) + Vector3.new(0, 2.6, 1)))
add("ProximityPrompt", "RingPrompt", ring, { ActionText = "Take", ObjectText = "", HoldDuration = 0.25, MaxActivationDistance = 8, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.E })

-- The penguins
local penguins = add("Folder", "Penguins", workspace)
for i, home in layout.river.homes do
	ghost("Penguin" .. i, penguins, Vector3.one, CFrame.new(home[1], 0, home[2]) * CFrame.Angles(0, math.rad(home[3]), 0))
end

-- The Lifeguard in his chair, the key, the staff exit and the dumpster
local cellar = layout.cellar
local guard = ghost("Guard", workspace, Vector3.one, CFrame.new(cellar.chair[1], cellar.floor, cellar.chair[2]) * CFrame.Angles(0, math.rad(cellar.chair[3]), 0))
guard:SetAttribute("State", "Sleep")
guard:SetAttribute("Target", 0)
local function prompt(name, label, at, words, seconds, far)
	add("ProximityPrompt", label, ghost(name, workspace, Vector3.one, CFrame.new(at)), { ActionText = words, ObjectText = "", HoldDuration = seconds, MaxActivationDistance = far, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.E })
end
prompt("KeySpot", "KeyPrompt", vector(cellar.key) - Vector3.new(0, 0, 0.8), "Take", 0.4, 8)
prompt("ExitSpot", "ExitPrompt", Vector3.new(cellar.exit[1], cellar.floor + 4.5, cellar.exit[2] + 0.8), "Open", 3.5, 8)
prompt("DumpSpot", "DumpPrompt", Vector3.new(cellar.dumpster[1] - 3.4, 4, cellar.dumpster[2]), "Climb in", 0.8, 9)
workspace.DumpSpot.DumpPrompt.Enabled = false
local gifts = layout.lobby.shop
prompt("ShopSpot", "ShopPrompt", Vector3.new(gifts.counter[1], 3.6, gifts.counter[2]), "Look", 0.2, 11)
workspace.ShopSpot.Parent = lobby

-- cabins to hide in
local hides = add("Folder", "Hides", workspace)
for i, c in layout.cabins do
	local at = CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, math.rad(c[3]), 0)
	local spot = ghost("Hide" .. i, hides, Vector3.one, at * CFrame.new(0, 4, -3.2))
	spot:SetAttribute("Cabin", i)
	add("ProximityPrompt", "HidePrompt", spot, { ActionText = "Hide", ObjectText = "", HoldDuration = 0.25, MaxActivationDistance = 8, RequiresLineOfSight = false, KeyboardKeyCode = Enum.KeyCode.E })
end

-- lights
local lights = add("Folder", "Lights", workspace)
local function lamp(i, l, parent, hour)
	local at = CFrame.new(l[1], 0, l[2]) * CFrame.Angles(0, math.rad(l[3]), 0) * CFrame.new(0, 15, -3.2)
	local post = ghost("Lamp" .. i, parent, Vector3.new(0.5, 0.5, 0.5), CFrame.new(at.Position))
	post:SetAttribute("Lamp", i)
	post:SetAttribute("Hour", hour)
	add("SpotLight", "Light", post, { Face = Enum.NormalId.Bottom, Angle = 118, Range = 38, Brightness = 5, Color = Color3.fromRGB(255, 190, 112), Shadows = true })
	local a = add("Attachment", "A", post, { CFrame = CFrame.new(0, -0.1, 0) })
	local b = add("Attachment", "B", post, { CFrame = CFrame.new(0, -14, 0) })
	add("Beam", "Cone", post, { Attachment0 = a, Attachment1 = b, Width0 = 1.8, Width1 = 17, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(Color3.fromRGB(255, 196, 120)), Transparency = NumberSequence.new(0.84, 1) })
end
for i, l in layout.lamps do
	lamp(i, l, lights, if l[2] < layout.gate[3] then 1 else 0) -- the lamps by the wave pool turn on at one o'clock
end
local outside = add("Folder", "Lights", lobby)
for i, l in layout.lobby.lamps do
	lamp(i, l, outside, 0)
end
for name, l in { -- where, how far, how bright, color
	Sign = { Vector3.new(-102, 18, 0), 34, 2.2, { 150, 240, 225 } }, Head = { Vector3.new(-106, 25, 0), 26, 1.6, { 255, 120, 90 } }, Bus = { Vector3.new(-174, 7, -5), 24, 1.4, { 255, 200, 120 } },
	Drinks = { Vector3.new(layout.lobby.drinks[1] - 4, 5, layout.lobby.drinks[2]), 16, 1.3, { 190, 220, 240 } }, Board = { Vector3.new(-154, 11, -27), 18, 1.5, { 255, 214, 150 } },
} do
	local spot = ghost(name, outside, Vector3.one, CFrame.new(l[1]))
	add("PointLight", "Light", spot, { Range = l[2], Brightness = l[3], Color = Color3.fromRGB(l[4][1], l[4][2], l[4][3]) })
end
local here = CFrame.new(gifts.at[1], 0, gifts.at[2]) * CFrame.Angles(0, math.rad(gifts.at[3]), 0)
for name, l in { -- the gift shop: where, how far, how bright, color
	ShopLeft = { Vector3.new(-4, 7.3, -0.8), 15, 1.5, { 255, 206, 130 } }, ShopRight = { Vector3.new(4, 7.3, -0.8), 15, 1.5, { 255, 206, 130 } }, ShopFront = { Vector3.new(0, 7, -6), 17, 1.2, { 255, 206, 130 } },
	ShopNeon = { Vector3.new(0, 12.4, -5.5), 20, 1.3, { 255, 120, 196 } }, ShopStage = { Vector3.new(-15, 8.6, -4.5), 17, 1.6, { 255, 206, 150 } },
} do
	local spot = ghost(name, outside, Vector3.one, here * CFrame.new(l[1]))
	add("PointLight", "Light", spot, { Range = l[2], Brightness = l[3], Color = Color3.fromRGB(l[4][1], l[4][2], l[4][3]) })
end
for name, s in { SignTop = { 31, { 80, 255, 225 }, 3.2 }, SignBottom = { 22, { 255, 80, 125 }, 2 } } do
	local sign = ghost(name, lights, Vector3.one, CFrame.new(72, s[1], 31))
	add("PointLight", "Light", sign, { Range = 56, Brightness = s[3], Color = Color3.fromRGB(s[2][1], s[2][2], s[2][3]) })
end
for name, l in {
	ClockSouth = { Vector3.new(2, 20.8, gate[3] + 5), 15, 1.5, 0 }, ClockNorth = { Vector3.new(2, 20.8, gate[3] - 5), 15, 1.5, 0 },
	RingLight = { vector(layout.wave.ring) + Vector3.new(0, 8.5, 1.5), 20, 1.6, 1 },
} do
	local spot = ghost(name, lights, Vector3.one, CFrame.new(l[1]))
	spot:SetAttribute("Hour", l[4])
	add("PointLight", "Light", spot, { Range = l[2], Brightness = l[3], Color = Color3.fromRGB(255, 214, 150) })
end

for i, l in layout.glows do -- the old show lights in the tunnel
	local spot = ghost("Glow" .. i, lights, Vector3.one, CFrame.new(vector(l.at) - Vector3.new(0, 0.6, 0)))
	spot:SetAttribute("Hour", 2)
	spot:SetAttribute("Tunnel", true)
	add("PointLight", "Light", spot, { Range = l.range, Brightness = l.bright, Color = Color3.fromRGB(l.color[1], l.color[2], l.color[3]) })
end

for i, l in cellar.lights do
	local spot = ghost("Cellar" .. i, lights, Vector3.one, CFrame.new(vector(l.at) - Vector3.new(0, 0.6, 0)))
	spot:SetAttribute("Hour", 3)
	spot:SetAttribute("Under", true)
	add("PointLight", "Light", spot, { Range = l.range, Brightness = l.bright, Color = Color3.fromRGB(l.color[1], l.color[2], l.color[3]), Shadows = true, Enabled = false })
end
for name, l in {
	HutLamp = { Vector3.new(cellar.door[1] - 1.6, 11, cellar.door[2]), 18, 1.6, { 255, 84, 60 }, 3 },
	ExitGlow = { Vector3.new(cellar.exit[1], cellar.floor + 9.6, cellar.exit[2] + 1.6), 13, 1.2, { 110, 255, 150 }, 3 },
} do
	local spot = ghost(name, lights, Vector3.one, CFrame.new(l[1]))
	spot:SetAttribute("Hour", l[5])
	spot:SetAttribute("Under", name == "ExitGlow" or nil)
	add("PointLight", "Light", spot, { Range = l[2], Brightness = l[3], Color = Color3.fromRGB(l[4][1], l[4][2], l[4][3]) })
end
local beacon = ghost("TruckSpot", workspace, Vector3.one, CFrame.new(82, 19, cellar.dumpster[2]))
add("PointLight", "Light", beacon, { Range = 50, Brightness = 3, Color = Color3.fromRGB(255, 150, 40), Enabled = false })

-- low mist in the pool and drifting fog on the deck
local function mist(name, size, at, rate, big, clear)
	local part = ghost(name, workspace, size, CFrame.new(at))
	add("ParticleEmitter", "Mist", part, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = rate, Lifetime = NumberRange.new(9, 15), Speed = NumberRange.new(0.3, 1.1),
		SpreadAngle = roblox.Vector2.new(180, 20), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6), Size = NumberSequence.new(big),
		Color = ColorSequence.new(Color3.fromRGB(122, 148, 140)), LightInfluence = 0.9, LightEmission = 0,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, clear), NumberSequenceKeypoint.new(0.7, clear), NumberSequenceKeypoint.new(1, 1) }),
	})
end
mist("PoolMist", Vector3.new(74, 1, 46), Vector3.new(-4, -6.5, 0), 9, 13, 0.9)
mist("DeckMist", Vector3.new(160, 1, 120), Vector3.new(-4, 1.5, -6), 9, 18, 0.94)
mist("RiverMist", Vector3.new(86, 1, 60), Vector3.new(-26, 0.5, 98), 8, 11, 0.93)
mist("LotMist", Vector3.new(80, 1, 100), Vector3.new(-140, 1.5, 0), 8, 16, 0.94)
workspace.LotMist.Parent = lobby
mist("BayMist", Vector3.new(80, 1, 76), Vector3.new(2, layout.wave.water + 1, -144), 9, 14, 0.91)
local bubbles = ghost("Bubbles", workspace, Vector3.new(4, 0.2, 4), CFrame.new(0, -50, 0))
add("ParticleEmitter", "Foam", bubbles, {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Rate = 45, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(0.5, 2.5), SpreadAngle = roblox.Vector2.new(60, 60),
	Size = NumberSequence.new(0.5, 1.2), Color = ColorSequence.new(Color3.fromRGB(200, 220, 200)), Transparency = NumberSequence.new(0.3, 1), LightInfluence = 1,
})
local drops = ghost("Splash", workspace, Vector3.new(5, 0.2, 5), CFrame.new(0, -50, 0))
add("ParticleEmitter", "Drops", drops, {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(12, 26), SpreadAngle = roblox.Vector2.new(38, 38),
	Acceleration = Vector3.new(0, -60, 0), Size = NumberSequence.new(0.9, 0.2), Color = ColorSequence.new(Color3.fromRGB(150, 190, 150)), Transparency = NumberSequence.new(0.35, 1), LightInfluence = 1,
})

-- shared things
local storage = game:GetService("ReplicatedStorage")
local map = {}
for _, key in { "path", "patrol", "cabins", "lamps", "joints", "places", "walk", "water", "pool", "tube", "top", "patrolWave", "gate", "wave", "river", "glows", "lobby", "cellar" } do
	map[key] = layout[key]
end
local packed = serde.encode("json", map)
assert(#packed < 199000, "the map text is too long for one StringValue")
add("StringValue", "Map", storage, { Value = packed })
env.scripts("src/shared", add("Folder", "Shared", storage))
local remotes = add("Folder", "Remotes", storage)
for _, name in { "Torch", "Leave", "Look", "Caught", "Escaped", "Pad", "Home", "Shop" } do
	add("RemoteEvent", name, remotes)
end
local folder = add("Folder", "Models", storage)
for name, m in models do
	local data = add("Folder", name, folder)
	data:SetAttribute("Center", vector(m.center))
	data:SetAttribute("Size", vector(m.size))
	data:SetAttribute("Points", m.points)
	data:SetAttribute("Triangles", m.triangles)
	data:SetAttribute("Material", m.material)
	for key, name in { joint = "Joint", who = "Who", copies = "Copies", held = "Held", moves = "Moves", floats = "Floats", ending = "Ending", clear = "Clear", lobby = "Lobby" } do
		if m[key] then
			data:SetAttribute(name, m[key])
		end
	end
	pages(m.data, data)
end
local album = add("Folder", "Pictures", storage)
for name, p in pictures do
	local data = add("Folder", name, album)
	data:SetAttribute("Width", p.width)
	data:SetAttribute("Height", p.height)
	data:SetAttribute("Colors", p.colors)
	pages(p.data, data)
end
local tool = add("Tool", "Flashlight", storage, { CanBeDropped = false, ToolTip = "" })
local handle = add("Part", "Handle", tool, { Size = Vector3.new(0.4, 0.4, 1.6), Transparency = 1, CanCollide = false, CanQuery = false, Massless = true, CastShadow = false })
add("SpotLight", "Light", handle, { Face = Enum.NormalId.Front, Angle = 46, Range = 50, Brightness = 5, Color = Color3.fromRGB(255, 244, 222), Shadows = false })

env.scripts("src/server", game:GetService("ServerScriptService"))
local starter = game:GetService("StarterPlayer")
env.scripts("src/client", add("StarterPlayerScripts", "StarterPlayerScripts", starter))
starter.CharacterWalkSpeed = 12
starter.CameraMinZoomDistance = 0.5
starter.CameraMaxZoomDistance = 9
starter.EnableMouseLockOption = false

-- night
local lighting = game:GetService("Lighting")
lighting.ClockTime = 0.4
lighting.GeographicLatitude = 30
lighting.Brightness = 1.1
lighting.Ambient = Color3.fromRGB(20, 25, 34)
lighting.OutdoorAmbient = Color3.fromRGB(34, 42, 58)
lighting.ExposureCompensation = 0.35
lighting.EnvironmentDiffuseScale = 0.35
lighting.EnvironmentSpecularScale = 0.6
lighting.GlobalShadows = true
-- the newest name for "make light and shadow look real", and the older one
local real = pcall(function()
	lighting.LightingStyle = Enum.LightingStyle.Realistic
	lighting.PrioritizeLightingQuality = true
end)
local older = pcall(function()
	lighting.Technology = Enum.Technology.Future
end)
assert(real or older, "could not turn on real lighting")
add("Sky", "Sky", lighting, { StarCount = 900, MoonAngularSize = 9, CelestialBodiesShown = true })
add("Atmosphere", "Atmosphere", lighting, { Density = 0.4, Offset = 0, Color = Color3.fromRGB(64, 84, 96), Decay = Color3.fromRGB(20, 30, 38), Glare = 0, Haze = 2.2 })
add("BloomEffect", "Bloom", lighting, { Intensity = 0.7, Size = 30, Threshold = 1.3 })
add("ColorCorrectionEffect", "Color", lighting, { Saturation = -0.12, Contrast = 0.08 })

fs.writeFile("SoggysSplashPark.rbxl", roblox.serializePlace(game))
print("Built SoggysSplashPark.rbxl", "lighting: " .. (if real then "new" else "-") .. " " .. (if older then "older" else "-"))
