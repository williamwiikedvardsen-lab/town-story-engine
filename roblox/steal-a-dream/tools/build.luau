-- Packs the map and all the code into StealADream.rbxl. Run from this game's folder: lune run tools/build

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local env = require("./env")
local world = require("./world")

local Color3, Enum = roblox.Color3, roblox.Enum
local game = roblox.Instance.new("DataModel")

local function add(class, name, parent)
	local object = roblox.Instance.new(class)
	object.Name = name
	object.Parent = parent
	return object
end

local workspace = game:GetService("Workspace")
workspace.StreamingEnabled = false -- the map is small, so every player can have all of it
world(workspace)

local storage = game:GetService("ReplicatedStorage")
env.scripts("src/shared", add("Folder", "Shared", storage))
local remotes = add("Folder", "Remotes", storage)
add("RemoteEvent", "Tell", remotes)
add("RemoteEvent", "Buy", remotes)

env.scripts("src/server", game:GetService("ServerScriptService"))
env.scripts("src/client", add("StarterPlayerScripts", "StarterPlayerScripts", game:GetService("StarterPlayer")))

local lighting = game:GetService("Lighting")
lighting.ClockTime = 0
lighting.Brightness = 2.2
lighting.Ambient = Color3.fromRGB(140, 125, 185)
lighting.OutdoorAmbient = Color3.fromRGB(165, 150, 215)
lighting.EnvironmentDiffuseScale = 0.4
lighting.EnvironmentSpecularScale = 0.4
local sky = add("Sky", "Sky", lighting)
sky.StarCount = 5000
sky.MoonAngularSize = 20
local air = add("Atmosphere", "Atmosphere", lighting)
air.Density = 0.22
air.Color = Color3.fromRGB(165, 140, 230)
air.Decay = Color3.fromRGB(90, 70, 160)
local bloom = add("BloomEffect", "Bloom", lighting)
bloom.Intensity = 0.45
bloom.Size = 22
bloom.Threshold = 1.6
local color = add("ColorCorrectionEffect", "Color", lighting)
color.Saturation = 0.14
color.Contrast = 0.06

fs.writeFile("StealADream.rbxl", roblox.serializePlace(game))
print("Built StealADream.rbxl")
