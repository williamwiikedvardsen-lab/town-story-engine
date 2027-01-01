-- A tiny pretend Roblox: enough to run the real game code without Roblox Studio.
-- Parts are real Roblox objects, so a misspelled property name still gives an error.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local env = require("../tools/env")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local fake = { now = 0, fps = 60, errors = {}, stores = {}, tweens = 0 }

-- ---------- time ----------
local waiting = {}
local function resume(thread, ...)
	local ok, problem = coroutine.resume(thread, ...)
	if not ok then
		if not table.find(fake.errors, tostring(problem)) then
			print("ERROR: " .. tostring(problem) .. "\n" .. debug.traceback(thread))
		end
		table.insert(fake.errors, tostring(problem))
	end
end
local function spawn(f, ...)
	local thread = if type(f) == "thread" then f else coroutine.create(f)
	resume(thread, ...)
	return thread
end
local function delay(seconds, f, ...)
	table.insert(waiting, { at = fake.now + (seconds or 0), thread = if type(f) == "thread" then f else coroutine.create(f), args = { ... } })
end
local fakeTask = {
	spawn = spawn,
	delay = delay,
	defer = function(f, ...) delay(0, f, ...) end,
	wait = function(seconds)
		local from = fake.now
		delay(seconds, coroutine.running())
		coroutine.yield()
		return fake.now - from
	end,
}

-- ---------- events ----------
local signals = {}
local function signal(owner, name)
	local key = owner
	signals[key] = signals[key] or {}
	local s = signals[key][name]
	if not s then
		s = { listeners = {} }
		function s:Connect(f)
			table.insert(s.listeners, f)
			return { Disconnect = function() table.remove(s.listeners, table.find(s.listeners, f)) end }
		end
		signals[key][name] = s
	end
	return s
end
function fake.fire(owner, name, ...)
	for _, f in table.clone(signal(owner, name).listeners) do
		spawn(f, ...)
	end
end
local function event(class, name)
	roblox.implementProperty(class, name, function(object)
		return signal(object, name)
	end)
end

-- ---------- Roblox things the game uses ----------
local game = roblox.deserializePlace(fs.readFile("StealADream.rbxl"))
fake.game = game
local workspace = game:GetService("Workspace")
local players = game:GetService("Players")
local terrain = workspace:FindFirstChildOfClass("Terrain") or roblox.Instance.new("Terrain")
terrain.Parent = workspace
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
fake.camera = camera

workspace.CurrentCamera = camera
camera.ViewportSize = roblox.Vector2.new(1280, 720)
camera.CFrame = CFrame.new(0, 20, 40)
roblox.implementMethod("Workspace", "GetServerTimeNow", function() return 1000 + fake.now end)
roblox.implementMethod("Workspace", "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames, "BulkMoveTo needs one place for each part")
	for i, part in parts do
		part.CFrame = frames[i]
	end
end)
roblox.implementMethod("Instance", "WaitForChild", function(object, name)
	return assert(object:FindFirstChild(name), name .. " is missing from " .. object:GetFullName())
end)
roblox.implementMethod("Model", "PivotTo", function(model, at)
	model:FindFirstChild("HumanoidRootPart").CFrame = at
end)
for class, names in {
	RunService = { "Heartbeat", "RenderStepped" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	Player = { "CharacterAdded", "CharacterAppearanceLoaded" },
	ProximityPrompt = { "Triggered" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	GuiObject = { "MouseEnter", "MouseLeave" },
	GuiButton = { "MouseButton1Down", "MouseButton1Up", "Activated" },
} do
	for _, name in names do
		event(class, name)
	end
end
roblox.implementMethod("Player", "Kick", function(player) player.Parent = nil end)
roblox.implementMethod("Humanoid", "ChangeState", function() end)

local list = {}
fake.players = list
roblox.implementMethod("Players", "GetPlayers", function() return table.clone(list) end)
roblox.implementMethod("Players", "GetPlayerByUserId", function(_, id)
	for _, player in list do
		if player.UserId == id then
			return player
		end
	end
	return nil
end)

roblox.implementMethod("RemoteEvent", "FireServer", function(remote, ...)
	fake.fire(remote, "OnServerEvent", list[1], ...)
end)
fake.told = {}
roblox.implementMethod("RemoteEvent", "FireClient", function(remote, player, ...)
	table.insert(fake.told, { player, ... })
	if player == list[1] then
		fake.fire(remote, "OnClientEvent", ...)
	end
end)
roblox.implementMethod("DataModel", "BindToClose", function(_, f) fake.close = f end)
roblox.implementMethod("DataStoreService", "GetDataStore", function(_, name)
	fake.stores[name] = fake.stores[name] or {}
	local store = fake.stores[name]
	return {
		GetAsync = function(_, key)
			if fake.storeBroken then error("store is down") end
			return store[key] and require("@lune/serde").decode("json", store[key])
		end,
		SetAsync = function(_, key, value) store[key] = require("@lune/serde").encode("json", value) end,
	}
end)

-- Tweens move properties over pretend time, so the preview shows them too.
local active = {}
local function easing(info, x)
	if info.style == roblox.Enum.EasingStyle.Back then
		local y = if info.direction == roblox.Enum.EasingDirection.In then x else 1 - x
		local z = y * y * (2.7 * y - 1.7)
		return if info.direction == roblox.Enum.EasingDirection.In then z else 1 - z
	end
	return 1 - (1 - x) ^ 3
end
roblox.implementMethod("TweenService", "Create", function(_, object, info, goal)
	for name in goal do
		local _ = object[name] -- errors if the property does not exist
	end
	local tween = { Completed = { listeners = {} } }
	function tween.Completed:Connect(f) table.insert(self.listeners, f) end
	function tween:Play()
		fake.tweens += 1
		local from = {}
		for name in goal do
			from[name] = object[name]
		end
		table.insert(active, { object = object, from = from, goal = goal, start = fake.now + info.wait, info = info, done = tween.Completed.listeners })
	end
	return tween
end)
local function mix(a, b, x)
	if type(a) == "number" then
		return a + (b - a) * x
	end
	return a:Lerp(b, x)
end
local function stepTweens()
	for i = #active, 1, -1 do
		local t = active[i]
		local x = math.clamp((fake.now - t.start) / t.info.time, 0, 1)
		if fake.now >= t.start then
			for name, goal in t.goal do
				local ok, problem = pcall(function()
					t.object[name] = mix(t.from[name], goal, if x >= 1 then 1 else easing(t.info, x))
				end)
				-- Roblox lets a tween keep going after its object is gone, so that is fine here too.
				if not ok and not string.find(tostring(problem), "destroyed") then
					error(problem)
				end
			end
		end
		if x >= 1 then
			table.remove(active, i)
			for _, f in t.done do
				spawn(f)
			end
		end
	end
end

local function numbers(seed)
	local state = seed or 7
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end
fake.roll = numbers(11)

local globals = table.clone(env.globals)
globals.game, globals.workspace, globals.task = game, workspace, fakeTask
globals.TweenInfo = { new = function(time, style, direction, _, _, wait) return { time = time or 1, style = style, direction = direction, wait = wait or 0 } end }
globals.Random = { new = function() return { NextNumber = function() return fake.roll() end } end }
globals.warn = function(...) print("warn:", ...) end
fake.globals = globals

-- The pretend parts keep a CFrame but don't work out Position from it, so the game's code is changed
-- a little as it loads: thing.Position becomes __position(thing).
function globals.__position(thing)
	return if typeof(thing) == "Instance" then thing.CFrame.Position else thing.Position
end
function globals.__place(part, at)
	return if part:IsA("BasePart") then CFrame.new(at) * part.CFrame.Rotation else CFrame.new(at)
end
function globals.__me()
	return list[1]
end
local changed = {}
local function adapt(object)
	if not changed[object] then
		changed[object] = true
		local source = object.Source
		source = string.gsub(source, "([%w_%.]+)%.Position = ([^\n]+)", function(thing, at)
			if string.find(at, "^UDim2") then
				return nil -- a place on the screen, which already works
			end
			return thing .. ".CFrame = __place(" .. thing .. ", " .. at .. ")"
		end)
		local code = source
		source = string.gsub(source, "([%a_][%w_%.]*)%.Position()", function(thing, after)
			return if string.sub(code, after, after + 2) == " = " then nil else "__position(" .. thing .. ")"
		end)
		source = string.gsub(source, "Players%.LocalPlayer", "__me()")
		object.Source = source
	end
end
for _, place in { "ServerScriptService", "ReplicatedStorage", "StarterPlayer" } do
	for _, object in game:GetService(place):GetDescendants() do
		if object:IsA("LuaSourceContainer") then
			adapt(object)
		end
	end
end

function fake.server()
	spawn(function() env.runner(globals)(game:GetService("ServerScriptService"):FindFirstChild("Main")) end)
end
function fake.client()
	spawn(function() env.runner(globals)(game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Main")) end)
end
function fake.module(name)
	return env.runner(globals)(game:GetService("ReplicatedStorage").Shared:FindFirstChild(name))
end

local SKIN = { Head = { 1.2, 1.2, 1.2, 4.5 }, UpperTorso = { 2, 1.6, 1, 3.1 }, LeftFoot = { 1, 0.4, 1, 0.2, -0.5 }, RightFoot = { 1, 0.4, 1, 0.2, 0.5 } }
function fake.character(player)
	local model = roblox.Instance.new("Model")
	model.Name = player.Name
	local root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Parent = model
	roblox.Instance.new("Attachment").Parent = root
	for name, s in SKIN do
		local limb = roblox.Instance.new("Part")
		limb.Name = name
		limb.Size = Vector3.new(s[1], s[2], s[3])
		limb.Parent = model
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyMass = 12
	local humanoid = roblox.Instance.new("Humanoid")
	humanoid.Health = 100
	humanoid.MoveDirection = Vector3.zero
	humanoid.Parent = model
	local animator = roblox.Instance.new("Animator")
	animator.Parent = humanoid
	model.Parent = workspace
	player.Character = model
	fake.place(player, Vector3.new(0, 3, 27))
	fake.fire(player, "CharacterAdded", model)
	fake.fire(player, "CharacterAppearanceLoaded", model)
	return model
end

function fake.at(player)
	return player.Character:FindFirstChild("HumanoidRootPart").CFrame.Position
end
function fake.place(player, at)
	player.Character:FindFirstChild("HumanoidRootPart").CFrame = CFrame.new(at)
	for name, s in SKIN do
		player.Character:FindFirstChild(name).CFrame = CFrame.new(at.X + (s[5] or 0), at.Y - 3 + s[4], at.Z)
	end
end

function fake.join(name, id)
	local player = roblox.Instance.new("Player")
	player.Name, player.DisplayName, player.UserId = name, name, id
	roblox.Instance.new("PlayerGui").Parent = player
	player.Parent = players
	table.insert(list, player)
	fake.fire(players, "PlayerAdded", player)
	fake.character(player)
	return player
end
function fake.leave(player)
	fake.fire(players, "PlayerRemoving", player)
	table.remove(list, table.find(list, player))
	player.Parent = nil
end

-- Moves the pretend clock. each(dt) runs every frame, before the game does.
function fake.run(seconds, each, fps, stop)
	local dt = 1 / (fps or fake.fps)
	local run = game:GetService("RunService")
	local finish = fake.now + seconds
	while fake.now < finish - 1e-6 do
		fake.now += dt
		if each then
			each(dt)
		end
		for i = #waiting, 1, -1 do
			local w = waiting[i]
			if w.at <= fake.now then
				table.remove(waiting, i)
				resume(w.thread, table.unpack(w.args))
			end
		end
		stepTweens()
		fake.fire(run, "RenderStepped", dt)
		fake.fire(run, "Heartbeat", dt)
		if stop and stop() then
			return true
		end
	end
	return false
end

-- Walks in a straight line at the player's real speed. Returns true if they arrive.
function fake.walk(player, goal, seconds, each, fps)
	return fake.run(seconds or 60, function(dt)
		local at = fake.at(player)
		local gap = Vector3.new(goal.X - at.X, 0, goal.Z - at.Z)
		local move = player.Character:FindFirstChildOfClass("Humanoid").WalkSpeed * dt
		fake.place(player, at + (if gap.Magnitude <= move then gap else gap.Unit * move))
		if each then
			each(dt)
		end
	end, fps, function()
		local at = fake.at(player)
		return (Vector3.new(goal.X, at.Y, goal.Z) - at).Magnitude < 0.01
	end)
end

return fake
