-- Saves real moments from the game (where the camera, Soggy and you are), so art/night.py can draw them.
-- Run: lune run tests/pictures <folder>

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local fake = require("./fake")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local folder = require("@lune/process").args[1]
local workspace = fake.game:GetService("Workspace")
local soggy = workspace.Soggy
local me = fake.join("Tester", 1)
local root, humanoid = me.Character.HumanoidRootPart, me.Character:FindFirstChildOfClass("Humanoid")
local Layout, Ride = fake.module("Layout"), fake.module("Ride")
local shots = {}

local function numbers(frame)
	return { frame:GetComponents() }
end
local models = fake.game:GetService("ReplicatedStorage").Models
local function save(name, hideMe)
	local parts = {}
	local function add(part)
		local data = models:FindFirstChild(part.Name)
		if data and part.Transparency < 0.97 and (data:GetAttribute("Who") or data:GetAttribute("Moves") or data:GetAttribute("Floats")) then
			local size = part.Size
			table.insert(parts, { name = part.Name, at = numbers(part.CFrame), size = { size.X, size.Y, size.Z }, clear = part.Transparency })
		end
	end
	for _, folder in { "SoggyLooks", "ChompsLooks", "ParkLooks", "EndingScene" } do
		if workspace:FindFirstChild(folder) then
			for _, part in workspace[folder]:GetChildren() do
				if part:IsA("BasePart") then
					add(part)
				end
			end
		end
	end
	local scene = workspace:FindFirstChild("EndingScene")
	shots[name] = {
		parts = parts, camera = numbers(fake.camera.CFrame), fov = fake.camera.FieldOfView, me = numbers(if scene then scene.You.HumanoidRootPart.CFrame else root.CFrame), sit = humanoid.Sit, show = not hideMe,
		beam = numbers(workspace.MyBeam.CFrame), torch = workspace.MyBeam:GetChildren()[1].Enabled, glow = workspace.MyBeam:GetChildren()[3].Enabled,
		eyes = workspace.ParkLooks.CrocEyes.Color.R, creek = scene ~= nil,
	}
end

-- Only the player's side runs; here we move Soggy's invisible part by hand.
local speed = 0
local function act(state, at, facing, seconds, pace, target)
	soggy:SetAttribute("State", state)
	soggy:SetAttribute("Target", if target then 1 else 0)
	local flat = Vector3.new(facing.X, 0, facing.Z).Unit
	for i = 1, math.ceil(seconds * 30) do
		local left = seconds - i / 30
		soggy.CFrame = CFrame.lookAlong(at - flat * left * (pace or 0), flat)
		fake.run(1 / 30)
	end
end
fake.fps = 30
local function stand(at, facing)
	fake.place(me, at, facing)
	fake.run(0.5)
end

fake.client()
fake.run(9)
save("start")
stand(Vector3.new(-26, -1, 9), Vector3.new(10, 0, -9))
fake.run(6)
save("statue")
stand(Vector3.new(-50, 3, 40), Vector3.new(-1, 0, -0.9))
act("Patrol", Vector3.new(-64, 0, 29), Vector3.new(0.5, 0, 1), 2, 7.5)
save("walk")
stand(Vector3.new(-22, 3, -34), Vector3.new(1, 0, 0.05))
act("Chase", Vector3.new(-6, 0, -32.5), Vector3.new(-1, 0, 0), 2.03, 18, true)
save("chase")
soggy.CFrame = CFrame.new(-60, 0, -40)
soggy:SetAttribute("State", "Patrol")
fake.place(me, Vector3.new(60, 47, -19.5), Vector3.zAxis)
fake.run(1.5)
save("ride1")
fake.run(1.9)
save("ride2")
fake.run(6)
me:SetAttribute("Hidden", 2)
fake.place(me, (Layout.cabins[2] * CFrame.new(0, 3.3, 0.9)).Position)
root.Anchored = true
fake.run(1)
local front = Layout.cabins[2] * CFrame.new(0.8, 0, -7.5)
act("Search", front.Position, -front.LookVector, 2.6, 0)
save("hide", true)
me:SetAttribute("Hidden", nil)
root.Anchored = false
stand(Vector3.new(-40, 3, -40), Vector3.zAxis)
act("Chase", Vector3.new(-40, 0, -33), Vector3.new(0, 0, -1), 1, 15, true)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Soggy", 0.8, 1.4)
soggy:SetAttribute("State", "Catch")
fake.run(0.55)
save("scare", true)

-- the wave pool: here we move the time and Chomps by hand
fake.run(8)
soggy:SetAttribute("Target", 0)
soggy:SetAttribute("State", "Patrol")
soggy.CFrame = CFrame.new(-60, 0, 30)
if not workspace.MyBeam:GetChildren()[1].Enabled then
	fake.press("Light", true)
end
local chomps = workspace.Chomps
local HOUR = fake.module("Config").Night.HourSeconds
local function setTime(time)
	workspace:SetAttribute("Night", workspace:GetServerTimeNow() - time * HOUR)
end
local function float(at, facing, seconds, moving)
	for i = 1, math.ceil(seconds * 30) do
		fake.walking = true
		fake.place(me, at - facing * (seconds - i / 30) * (moving or 0), facing)
		root.AssemblyLinearVelocity = facing * (moving or 0)
		fake.run(1 / 30)
	end
end
local function croc(state, at, toward)
	chomps:SetAttribute("State", state)
	chomps.CFrame = CFrame.lookAlong(at, Vector3.new(toward.X, 0, toward.Z).Unit)
end
setTime(1 + 1.3 / HOUR)
croc("Drift", Vector3.new(10, -4, -130), Vector3.zAxis)
stand(Vector3.new(-3, 3, -56), Vector3.new(0.24, 0, -1))
save("gate")
setTime(1.1)
stand(Vector3.new(4, 3, -93), Vector3.new(-0.1, 0, -1))
fake.run(1)
save("bay")
local north = -Vector3.zAxis
croc("Stalk", Vector3.new(9, -4, -130), Vector3.new(-0.25, 0, 1))
float(Vector3.new(4, -3.6, -113), Vector3.new(0.21, 0, -1).Unit, 1.5, 7)
save("eyes")
croc("Dive", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.9, 5)
croc("Lunge", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.24, 0)
save("lunge")
me:SetAttribute("Ring", true)
setTime(1.5)
workspace:SetAttribute("Waves", workspace:GetServerTimeNow())
croc("Drift", Vector3.new(-30, -4, -120), Vector3.zAxis)
float(Vector3.new(6, -3.6, -139), north, 5.2, 4)
save("waves")
me:SetAttribute("Ring", nil)
workspace:SetAttribute("Waves", nil)
croc("Catch", Vector3.new(4, -4, -128), Vector3.zAxis)
float(Vector3.new(4, -3.6, -115), north, 0.2, 0)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", "Chomps", 1.2, 1.4)
fake.run(0.6)
save("bite", true)
fake.run(8)
me:SetAttribute("Ring", true)
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Escaped, "OnClientEvent", "Drain", 1, 2, true)
fake.run(7.4)
save("creek")

fs.writeFile(folder .. "/shots.json", serde.encode("json", shots))
print("saved, errors: " .. #fake.errors)
