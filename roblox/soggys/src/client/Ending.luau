-- The little film you see when you find a way out.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Mood = require(script.Parent.Mood)
local Screen = require(script.Parent.Screen)

local me = Players.LocalPlayer
local Ending = { on = false, free = false }
local models = ReplicatedStorage:WaitForChild("Models")
local meshes, scene

function Ending.start(all, parent)
	meshes = all
	for _, data in models:GetChildren() do
		local mesh = meshes[data.Name]
		if mesh and data:GetAttribute("Ending") then
			mesh.CFrame = CFrame.new(Layout.ending + data:GetAttribute("Center"))
			mesh.Parent = parent
		end
	end
end

-- ---------- light ----------
local air = Lighting:WaitForChild("Atmosphere")
local night = {}
local function paint(object, goal, seconds)
	night[object] = night[object] or {}
	for name in goal do
		if night[object][name] == nil then
			night[object][name] = object[name]
		end
	end
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end
local function sunrise(seconds)
	paint(Lighting, { ClockTime = 6.55, Brightness = 2.6, Ambient = Color3.fromRGB(92, 84, 88), OutdoorAmbient = Color3.fromRGB(138, 122, 116), ExposureCompensation = 0.15 }, seconds)
	paint(air, { Density = 0.3, Color = Color3.fromRGB(255, 206, 166), Decay = Color3.fromRGB(150, 106, 92), Haze = 1.4, Glare = 0.4 }, seconds)
end
local function dark()
	for object, props in night do
		for name, value in props do
			TweenService:Create(object, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), { [name] = value }):Play()
		end
	end
	table.clear(night)
end

-- A copy of you that only you can see.
local function double()
	local character = me.Character
	if not character then
		return nil
	end
	character.Archivable = true
	local twin = character:Clone()
	for _, thing in twin:GetChildren() do
		if thing:IsA("LuaSourceContainer") or thing:IsA("Tool") then
			thing:Destroy()
		elseif thing.Name == "HumanoidRootPart" then
			thing.Anchored = true
		end
	end
	twin.Name = "You"
	return twin
end

local films = {}

-- Down the drain: everything spins, then you pop out of a pipe and float away on a small creek.
function films.Drain(camera, tell)
	local from, began = camera.CFrame, os.clock()
	Mood.play("Splash", 0.6)
	Ending.rush = 1
	Ending.view = function(t)
		local s = t - began
		return from * CFrame.new(0, -s * s * 1.5, -s * 5) * CFrame.Angles(0, 0, s * s * 3.2), 70 + s * 26
	end
	task.wait(1)
	Screen.black(0.4)
	task.wait(2)
	sunrise(0.05)
	Ending.rush, Ending.free = 0, true
	scene = Instance.new("Folder")
	scene.Name = "EndingScene"
	local twin = double()
	if twin then
		twin.Parent = scene
	end
	local ring = meshes.SwimRing and meshes.SwimRing:Clone()
	local center = meshes.SwimRing and CFrame.new(models.SwimRing:GetAttribute("Center"))
	if ring then
		ring.Transparency = 0
		ring.Parent = scene
	end
	scene.Parent = workspace
	local start = os.clock()
	Ending.view = function(t)
		local s = t - start
		local z = 3 - 3.1 * s - 2.2 * (1 - math.exp(-s * 1.5))
		local you = CFrame.new(Layout.ending + Vector3.new(math.sin(s * 0.5) * 1.4, -1.0 + math.sin(s * 2.1) * 0.12, z)) * CFrame.Angles(math.sin(s * 1.7) * 0.05, s * 0.3, math.cos(s * 1.4) * 0.05)
		if twin then
			twin:PivotTo(you * CFrame.new(0, 0.9, 0))
		end
		if ring then
			ring.CFrame = you * CFrame.new(0, 0.1, 0) * center
		end
		local eye = Layout.ending + Vector3.new(7.5, 3.4 + s * 0.16, -33)
		return CFrame.lookAt(eye, Layout.ending + Vector3.new(0, 1.4, z * 0.8)), 46
	end
	Mood.play("Splash", 1)
	Screen.open(1)
	task.wait(1.6)
	tell()
end

-- Six o'clock: the sun comes up over the park, and he is only a statue again.
function films.Dawn(_, tell)
	Screen.black(0.5)
	task.wait(0.7)
	local sun = Lighting:GetSunDirection()
	Ending.free = true
	sunrise(8)
	local start = os.clock()
	Ending.view = function(t)
		local s = t - start
		sun = sun:Lerp(Lighting:GetSunDirection(), 0.05)
		local way = Vector3.new(sun.X, 0, sun.Z)
		way = if way.Magnitude > 0.05 then way.Unit else Vector3.xAxis
		local at = Vector3.new(-16, 4, 0)
		return CFrame.lookAt(at - way * (46 - s * 0.9) + Vector3.new(0, 7 + s * 0.7, 0), at + way * 20 + Vector3.new(0, 7 + s * 0.3, 0)), 62
	end
	Screen.open(1.6)
	task.wait(2.4)
	tell()
end

-- Shows the film. Comes back when it is over and the screen is black.
function Ending.play(way, found, all, new, camera)
	local began = os.clock()
	Ending.on = true
	local function tell()
		Screen.escaped(Config.Ways[way], found, all, new)
	end
	local good, problem = pcall(films[way], camera, tell)
	if not good then -- never leave anybody in the dark
		warn("Soggy's Splash Park: the ending did not work: " .. tostring(problem))
		Screen.open(1)
		tell()
	end
	task.wait(math.max(0, Config.Night.EndingSeconds - 0.7 - (os.clock() - began)))
	Screen.black(0.6)
	task.wait(1)
	Ending.on, Ending.free, Ending.view, Ending.rush = false, false, nil, 0
	dark()
	if scene then
		scene:Destroy()
		scene = nil
	end
end

return Ending
