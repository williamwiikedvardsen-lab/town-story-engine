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
local function save(name, hideMe)
	local parts = {}
	for _, part in workspace.SoggyLooks:GetChildren() do
		if string.find(part.Name, "Soggy") then
			parts[part.Name] = numbers(part.CFrame)
		end
	end
	shots[name] = {
		parts = parts, camera = numbers(fake.camera.CFrame), fov = fake.camera.FieldOfView, me = numbers(root.CFrame), sit = humanoid.Sit, show = not hideMe,
		beam = numbers(workspace.MyBeam.CFrame), torch = workspace.MyBeam:GetChildren()[1].Enabled, glow = workspace.MyBeam:GetChildren()[3].Enabled,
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
fake.run(6)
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
fake.fire(fake.game:GetService("ReplicatedStorage").Remotes.Caught, "OnClientEvent", 75, 120)
soggy:SetAttribute("State", "Catch")
fake.run(0.55)
save("scare", true)

fs.writeFile(folder .. "/shots.json", serde.encode("json", shots))
print("saved, errors: " .. #fake.errors)
