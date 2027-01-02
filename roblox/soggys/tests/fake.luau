-- A tiny pretend Roblox: enough to run the real game code without Roblox Studio.
-- Parts are real Roblox objects, so a misspelled property name still gives an error.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local env = require("../tools/env")
local Vector3, Vector2, CFrame, Enum = roblox.Vector3, roblox.Vector2, roblox.CFrame, roblox.Enum

local fake = { now = 0, ahead = 0, fps = 60, errors = {}, played = {}, mouse = Vector2.new(640, 360) }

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
	assert(f, "task.delay needs a function")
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
	signals[owner] = signals[owner] or {}
	local s = signals[owner][name]
	if not s then
		s = { listeners = {} }
		function s:Connect(f)
			table.insert(s.listeners, f)
			return { Disconnect = function() table.remove(s.listeners, table.find(s.listeners, f)) end }
		end
		signals[owner][name] = s
	end
	return s
end
function fake.fire(owner, name, ...)
	for _, f in table.clone(signal(owner, name).listeners) do
		spawn(f, ...)
	end
end

-- ---------- Roblox things the game uses ----------
local game = roblox.deserializePlace(fs.readFile("SoggysSplashPark.rbxl"))
fake.game = game
local workspace = game:GetService("Workspace")
local players = game:GetService("Players")
local terrain = workspace:FindFirstChildOfClass("Terrain") or roblox.Instance.new("Terrain")
terrain.Parent = workspace
pcall(function() workspace.Terrain = terrain end)
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
fake.camera = camera
workspace.CurrentCamera = camera
camera.ViewportSize = Vector2.new(1280, 720)
camera.CFrame, camera.Focus = CFrame.new(0, 20, 40), CFrame.new()

for class, names in {
	RunService = { "Heartbeat", "RenderStepped", "PreSimulation" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	Player = { "CharacterAdded" },
	ProximityPrompt = { "Triggered", "PromptButtonHoldBegan" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	TextButton = { "Activated" },
	TeleportService = { "TeleportInitFailed" },
	Instance = { "Destroying" },
} do
	for _, name in names do
		roblox.implementProperty(class, name, function(object)
			return signal(object, name)
		end)
	end
end

local watched = {}
local function method(class, name, f)
	roblox.implementMethod(class, name, f)
end
method("Instance", "WaitForChild", function(object, name)
	return (assert(object:FindFirstChild(name), name .. " is missing from " .. object:GetFullName()))
end)
method("Instance", "GetAttributeChangedSignal", function(object, name)
	watched[object] = watched[object] or {}
	watched[object][name] = { value = object:GetAttribute(name) }
	return signal(object, "attribute " .. name)
end)
method("Workspace", "GetServerTimeNow", function() return 1000 + fake.now + fake.ahead end)
method("Workspace", "BulkMoveTo", function(_, parts, frames, mode)
	assert(#parts == #frames and mode, "BulkMoveTo needs one place for each part")
	for i, part in parts do
		part.CFrame = frames[i]
	end
end)
method("Terrain", "FillBlock", function(_, at, size, material) fake.water = { at = at, size = size, material = material } end)
method("Model", "PivotTo", function(model, at) model:FindFirstChild("HumanoidRootPart").CFrame = at end)
local input = game:GetService("UserInputService")
input.TouchEnabled, input.MouseEnabled, input.KeyboardEnabled, input.GamepadEnabled = false, true, true, false
method("HttpService", "JSONDecode", function(_, text) return serde.decode("json", text) end)
method("Lighting", "GetSunDirection", function(lighting) return Vector3.new(1, (lighting.ClockTime - 6) * 0.26, 0.2).Unit end)
fake.saved = {} -- what the game saves for its players
method("DataStoreService", "GetDataStore", function()
	local store = {}
	function store:GetAsync(key)
		return fake.saved[key]
	end
	function store:UpdateAsync(key, change)
		if fake.brokenSaves then
			error("the pretend Roblox can't save right now")
		end
		local new = change(fake.saved[key])
		if new ~= nil then -- nil means: leave it as it was
			fake.saved[key] = new
		end
		return new
	end
	return store
end)
method("DataModel", "BindToClose", function(_, f) fake.closing = f end)
method("StarterGui", "SetCoreGuiEnabled", function() end)
method("Humanoid", "ChangeState", function() end)
method("Humanoid", "SetStateEnabled", function() end)
method("ParticleEmitter", "Emit", function(_, n) fake.emitted = (fake.emitted or 0) + n end)
method("Sound", "Play", function(s) fake.played[s.SoundId] = (fake.played[s.SoundId] or 0) + 1 end)
method("Sound", "Stop", function() end)

-- a ray against the tilted boxes players bump into
local boxes = {}
local function box(part)
	local b = boxes[part]
	if not b then
		b = { at = part.CFrame, half = part.Size / 2, far = part.Size.Magnitude / 2 }
		b.x, b.y, b.z = b.at.X, b.at.Y, b.at.Z
		boxes[part] = b
	end
	return b
end
local lists = {}
method("Workspace", "Raycast", function(_, from, move, params)
	assert(params.FilterType == Enum.RaycastFilterType.Include, "only Include is pretended")
	local best, found = 1, nil
	local length = move.Magnitude
	local unit = if length > 0 then move / length else Vector3.yAxis
	local to = from + move
	local x0, x1, y0, y1, z0, z1 = math.min(from.X, to.X), math.max(from.X, to.X), math.min(from.Y, to.Y), math.max(from.Y, to.Y), math.min(from.Z, to.Z), math.max(from.Z, to.Z)
	for _, folder in params.FilterDescendantsInstances do
		lists[folder] = lists[folder] or folder:GetChildren()
		for _, part in lists[folder] do
			local b = box(part)
			local r = b.far
			if b.x + r < x0 or b.x - r > x1 or b.z + r < z0 or b.z - r > z1 or b.y + r < y0 or b.y - r > y1 then
				continue -- nowhere near the ray
			end
			local center = b.at.Position
			local t = math.clamp((center - from):Dot(unit), 0, length)
			if (from + unit * t - center).Magnitude <= b.far then
				local o, d = b.at:PointToObjectSpace(from), b.at:VectorToObjectSpace(move)
				local near, out, inside = -math.huge, math.huge, true
				for _, k in { "X", "Y", "Z" } do
					local oo, dd, h = o[k], d[k], b.half[k]
					if math.abs(oo) > h then
						inside = false
					end
					if math.abs(dd) < 1e-9 then
						if math.abs(oo) > h then
							near = math.huge
						end
					else
						local t1, t2 = (-h - oo) / dd, (h - oo) / dd
						near, out = math.max(near, math.min(t1, t2)), math.min(out, math.max(t1, t2))
					end
				end
				-- like Roblox, a ray that starts inside a box does not hit that box
				if not inside and near <= out and near >= 0 and near < best and part.CanQuery then
					best, found = near, part
				end
			end
		end
	end
	return found and { Position = from + move * best, Instance = found, Distance = length * best }
end)

-- 3D models: checks that the numbers are good enough for the real thing
fake.meshes = {}
local LIMIT = { points = 60000, triangles = 20000 }
method("AssetService", "CreateEditableMesh", function()
	local mesh, ids, kinds = { faces = {} }, 0, {}
	function mesh:BatchAdd(kind, list, alphas)
		local what = tostring(kind)
		local out = table.create(#list)
		for i, value in list do
			ids += 1
			out[i], kinds[ids] = ids, what
			if string.find(what, "Face") then
				assert(#value == 3 and value[1] ~= value[2] and value[2] ~= value[3] and value[1] ~= value[3], "bad triangle")
				for _, id in value do
					assert(string.find(kinds[id], "Vertex"), "a triangle needs points")
				end
			elseif string.find(what, "Color") then
				assert(typeof(value) == "Color3" and alphas[i] == 1, "bad color")
			else
				assert(typeof(value) == "Vector3" and value == value, "bad point")
			end
		end
		if string.find(what, "Vertex") then
			assert(#list <= LIMIT.points, "too many points")
			mesh.points = list
		elseif string.find(what, "Face") then
			assert(#list <= LIMIT.triangles, "too many triangles")
		end
		return out
	end
	function mesh:BatchSetFaceAttributes(faces, corners)
		assert(#faces == #corners, "one set of corners for each triangle")
		local kind = kinds[corners[1][1]]
		for i, face in faces do
			assert(string.find(kinds[face], "Face") and kinds[corners[i][1]] == kind and kinds[corners[i][3]] == kind, "mixed up numbers")
		end
	end
	if fake.older then -- no batches: one at a time
		local batch = mesh.BatchAdd
		mesh.BatchAdd, mesh.points = nil, {}
		local function one(kind)
			return function(_, value, alpha)
				if kind == "Vertex" then
					local all = mesh.points
					local id = batch(mesh, "Vertex", { value })[1]
					table.insert(all, value)
					mesh.points = all
					return id
				end
				return batch(mesh, kind, { value }, { alpha })[1]
			end
		end
		mesh.AddVertex, mesh.AddNormal, mesh.AddColor = one("Vertex"), one("Normal"), one("Color")
		function mesh:AddTriangle(a, b, c) return batch(mesh, "Face", { { a, b, c } })[1] end
		function mesh:SetFaceNormals(face, n) assert(string.find(kinds[face], "Face") and kinds[n[3]] == "Normal") end
		function mesh:SetFaceColors(face, c) assert(string.find(kinds[face], "Face") and kinds[c[3]] == "Color") end
	end
	function mesh:Destroy() mesh.gone = true end
	return mesh
end)
method("AssetService", "CreateDataModelContentAsync", function(_, content) return Enum.CreateContentResult.Success, content end)
method("AssetService", "CreateMeshPartAsync", function(_, content, options)
	assert(content.Object and options.CollisionFidelity and options.RenderFidelity, "needs a model")
	table.insert(fake.meshes, content.Object)
	return roblox.Instance.new("MeshPart")
end)

fake.pictures = {}
method("AssetService", "CreateEditableImage", function(_, options)
	local size = options.Size
	assert(size.X <= 1024 and size.Y <= 1024, "a picture can be at most 1024 x 1024")
	return { WritePixelsBuffer = function(_, at, area, pixels)
		assert(at == Vector2.zero and area == size and buffer.len(pixels) == size.X * size.Y * 4, "wrong amount of pixels")
		table.insert(fake.pictures, { size = size, pixels = pixels })
	end }
end)
-- Normally the tests play in the park's own server. fake.where = "lobby" or "studio" changes that (before fake.server()).
fake.where = "park"
method("RunService", "IsStudio", function() return fake.where == "studio" end)
method("RunService", "UnbindFromRenderStep", function(_, name) fake.bound[name] = nil end)
method("HttpService", "GenerateGUID", function() return "guid" .. fake.now end)
fake.friends = {} -- "1 2" = true
local function areFriends(player, id)
	fakeTask.wait(0.3)
	return fake.friends[player.UserId .. " " .. id] == true or fake.friends[id .. " " .. player.UserId] == true
end
method("Player", "IsFriendsWithAsync", areFriends)
method("Player", "IsFriendsWith", areFriends)
fake.join_ = {} -- what a player brings along from the lobby
method("Player", "GetJoinData", function(player) return fake.join_[player] or {} end)
local travel = {}
method("TeleportOptions", "SetTeleportData", function(o, data) travel[o] = data end)
fake.trips = {} -- everybody who traveled: { players, id, data }
method("TeleportService", "TeleportAsync", function(_, place, group, options)
	fakeTask.wait(0.5)
	assert(#group > 0, "nobody to send")
	table.insert(fake.trips, { players = group, id = options and options.ReservedServerId, data = options and travel[options], place = place })
	if fake.broken == "error" then
		error("no server")
	end
	delay(1, function()
		for _, player in group do
			if fake.broken == "later" then
				fake.fire(game:GetService("TeleportService"), "TeleportInitFailed", player)
			else
				fake.leave(player)
				player.Parent = nil
			end
		end
	end)
end)

local bound, actions = {}, {}
fake.bound = bound
fake.actions = actions
method("RunService", "BindToRenderStep", function(_, name, _, f) bound[name] = f end)
method("ContextActionService", "BindAction", function(_, name, f) actions[name] = f end)
method("ContextActionService", "BindActionAtPriority", function(_, name, f) actions[name] = f end)
method("ContextActionService", "UnbindAction", function(_, name) actions[name] = nil end)
method("ContextActionService", "SetTitle", function() end)
method("ContextActionService", "SetPosition", function() end)
method("UserInputService", "GetMouseLocation", function() return fake.mouse end)
function fake.press(name, down)
	actions[name](name, if down == false then Enum.UserInputState.End else Enum.UserInputState.Begin)
end

local list = {}
fake.players = list
method("Players", "GetPlayers", function() return table.clone(list) end)
fake.told = {}
fake.looked = {} -- which penguins the player's computer said it sees
method("RemoteEvent", "FireServer", function(remote, ...)
	if remote.Name == "Look" then
		table.insert(fake.looked, (...))
	end
	fake.fire(remote, "OnServerEvent", list[1], ...)
end)
method("RemoteEvent", "FireClient", function(remote, player, ...)
	table.insert(fake.told, { player, remote.Name, ... })
	if player == list[1] then
		fake.fire(remote, "OnClientEvent", ...)
	end
end)

-- ---------- fades ----------
local active = {}
method("TweenService", "Create", function(_, object, info, goal)
	return { Play = function()
		local from = {}
		for name in goal do
			from[name] = object[name]
		end
		table.insert(active, { object = object, from = from, goal = goal, start = fake.now, time = info.Time })
	end }
end)
local function stepTweens()
	for i = #active, 1, -1 do
		local t = active[i]
		local x = math.clamp((fake.now - t.start) / t.time, 0, 1)
		for name, goal in t.goal do
			t.object[name] = if type(goal) == "number" then t.from[name] + (goal - t.from[name]) * x else t.from[name]:Lerp(goal, x)
		end
		if x >= 1 then
			table.remove(active, i)
		end
	end
end

-- ---------- running the game's code ----------
local state = 11
function fake.seed(n) state = n * 7919 + 11 end
local function roll()
	state = (state * 16807) % 2147483647
	return state / 2147483647
end
local function enums(real)
	-- newer names that this tool does not know yet
	local extra = {
		MeshAttribute = { Vertex = "MeshAttribute.Vertex", Normal = "MeshAttribute.Normal", Color = "MeshAttribute.Color", Face = "MeshAttribute.Face", UV = "MeshAttribute.UV" },
		CreateContentResult = { Success = "Success" },
	}
	return setmetatable({}, { __index = function(_, name)
		local ok, value = pcall(function() return real[name] end)
		return if ok and value then value else extra[name]
	end })
end

local globals = table.clone(env.globals)
globals.game, globals.workspace, globals.task = game, workspace, fakeTask
globals.Enum = enums(Enum)
Enum = globals.Enum
globals.Content = { fromObject = function(object) return { Object = object } end }
globals.TweenInfo = { new = function(time, style, direction) return { Time = time, Style = style, Direction = direction } end }
globals.Random = { new = function() return { NextNumber = function() return roll() end } end }
globals.RaycastParams = { new = function() return {} end }
globals.warn = function(...) print("warn:", ...) end
globals.os = { clock = function() return fake.now end }
globals.math = table.clone(math)
globals.math.random = function(a, b)
	if a then
		return math.floor(a + roll() * (b - a + 1))
	end
	return roll()
end

-- The pretend parts keep a CFrame but don't work out Position from it, so the game's code is changed
-- a little as it loads: thing.Position becomes __position(thing).
function globals.__position(thing)
	return if typeof(thing) == "Instance" then thing.CFrame.Position else thing.Position
end
function globals.__me()
	return list[1]
end
-- It can't keep a picture in a label either, so that is remembered here.
fake.images = {}
function globals.__image(label, content)
	assert(label:IsA("ImageLabel") and content.Object, "needs a label and a picture")
	fake.images[label] = content
end
local changed = {}
for _, place in { "ServerScriptService", "ReplicatedStorage", "StarterPlayer" } do
	for _, object in game:GetService(place):GetDescendants() do
		if object:IsA("LuaSourceContainer") and not changed[object] then
			changed[object] = true
			local source = object.Source
			local code = source
			source = string.gsub(source, "([%a_][%w_%.]*)%.Position()", function(thing, after)
				return if string.sub(code, after, after + 2) == " = " then nil else "__position(" .. thing .. ")"
			end)
			source = string.gsub(source, "Players%.LocalPlayer", "__me()")
			source = string.gsub(source, "([%w_]+)%.ImageContent = ([%w_]+)", "__image(%1, %2)")
			object.Source = source
		end
	end
end
local serverRun, clientRun = env.runner(globals), env.runner(globals)
function fake.server()
	game.PrivateServerId, game.PrivateServerOwnerId, game.PlaceId = if fake.where == "park" then "abc" else "", 0, 7
	spawn(function() serverRun(game:GetService("ServerScriptService"):FindFirstChild("Main")) end)
end
function fake.client()
	if not workspace:GetAttribute("Place") then -- without a server: the park
		workspace:SetAttribute("Place", "Park")
	end
	spawn(function() clientRun(game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Main")) end)
end
function fake.module(name) -- the same copy the server uses
	local script = game:GetService("ReplicatedStorage").Shared:FindFirstChild(name) or game:GetService("ServerScriptService"):FindFirstChild(name, true)
	return serverRun(script, true)
end

-- ---------- players ----------
function fake.at(player)
	return player.Character:FindFirstChild("HumanoidRootPart").CFrame.Position
end
function fake.place(player, at, facing)
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	root.CFrame = if facing and facing.Magnitude > 0.01 then CFrame.lookAlong(at, facing.Unit) else CFrame.new(at) * root.CFrame.Rotation
end
function fake.join(name, id, quiet) -- quiet: you tell the game yourself that they are here
	local player = roblox.Instance.new("Player")
	player.Name, player.DisplayName, player.UserId = name, name, id
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = 0.5, 9
	roblox.Instance.new("PlayerGui").Parent = player
	player.Parent = players
	table.insert(list, player)
	local model = roblox.Instance.new("Model")
	model.Name = name
	for _, limb in { "HumanoidRootPart", "Head", "UpperTorso" } do
		local part = roblox.Instance.new("Part")
		part.Name, part.CFrame = limb, CFrame.new(if fake.where == "park" then -77 else -164, 3.2, (id - 1) * 3) * CFrame.Angles(0, math.rad(-90), 0)
		part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		part.Parent = model
	end
	local humanoid = roblox.Instance.new("Humanoid")
	humanoid.Health, humanoid.MoveDirection, humanoid.WalkSpeed, humanoid.Sit = 100, Vector3.zero, 12, false
	humanoid.Parent = model
	model.Parent = workspace
	player.Character = model
	if not quiet then
		fake.fire(players, "PlayerAdded", player)
	end
	return player
end

local ground = { FilterType = Enum.RaycastFilterType.Include, FilterDescendantsInstances = { workspace.Solids.Wall } }
local lot = { FilterType = Enum.RaycastFilterType.Include, FilterDescendantsInstances = { workspace.Lobby.Solids } }
local function fall(player, dt)
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if root.Anchored or humanoid.Sit then
		return
	end
	if fake.walking then -- the walker already moved this player
		fake.walking = false
		return
	end
	local v = root.AssemblyLinearVelocity - Vector3.new(0, 196.2 * dt, 0)
	local at = root.CFrame.Position
	local ground = if at.X < -96 and fake.where ~= "park" then lot else ground
	local floor = workspace:Raycast(at, Vector3.new(0, math.min(-3.3, -3 + v.Y * dt), 0), ground)
	if floor and v.Y <= 0 then
		at = Vector3.new(at.X, floor.Position.Y + 3, at.Z)
		v = Vector3.zero
	else
		local flat = Vector3.new(v.X, 0, v.Z) * dt
		if flat.Magnitude > 0 and workspace:Raycast(at, flat * 2, ground) then
			v, flat = Vector3.new(0, v.Y, 0), Vector3.zero
		end
		at += flat + Vector3.new(0, v.Y * dt, 0)
	end
	root.AssemblyLinearVelocity = v
	fake.place(player, at)
end

function fake.leave(player)
	table.remove(list, table.find(list, player))
	fake.fire(players, "PlayerRemoving", player)
end

-- Swims a player through the wave pool, around the island, at their real speed. careful: they lie still when he comes close.
function fake.swimmer(player, goal, careful, fast)
	local pool = fake.module("Layout").wave
	local chomps = workspace.Chomps
	local trip = { done = false, still = 0 }
	function trip.step(dt)
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if trip.done or root.Anchored then
			return
		end
		local at = root.CFrame.Position
		local gap = Vector3.new(goal.X - at.X, 0, goal.Z - at.Z)
		local his = chomps.CFrame.Position - at
		local state = chomps:GetAttribute("State")
		local near = Vector3.new(his.X, 0, his.Z).Magnitude
		if careful and state ~= "Dive" and state ~= "Lunge" and state ~= "Sink" and near < (if state == "Drift" then 22 else 42) and at.Z < -107 and at.Z > -178 then
			trip.still = 1.2
		end
		trip.still -= dt
		local speed = if trip.still > 0 then 0 elseif at.Z < -106 then fake.module("Config").Player[if fast then "SwimFast" else "Swim"] else humanoid.WalkSpeed
		local move = if gap.Magnitude > 0.1 then gap.Unit * math.min(speed * dt, gap.Magnitude) else Vector3.zero
		local depth = math.clamp((-92 - at.Z) / 50, 0, 1) * -14
		local hill = math.max(depth, -1 - math.max(0, Vector3.new(at.X - pool.island.X, 0, at.Z - pool.island.Z).Magnitude - 6) * 0.8)
		local y = math.max(hill + 3, pool.water + 0.2)
		fake.walking = true
		fake.place(player, Vector3.new(at.X + move.X, y, at.Z + move.Z), move)
		root.AssemblyLinearVelocity = move / dt
		trip.done = gap.Magnitude < 1
		if trip.done then
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	return trip
end

-- Moves the pretend clock. each(dt) runs every frame, before the game does.
function fake.run(seconds, each, stop)
	local dt = 1 / fake.fps
	local run = game:GetService("RunService")
	local finish = fake.now + seconds
	while fake.now < finish - 1e-6 do
		fake.now += dt
		if each then
			each(dt)
		end
		for i = #waiting, 1, -1 do
			local w = waiting[i]
			if w and w.at <= fake.now then
				table.remove(waiting, i)
				resume(w.thread, table.unpack(w.args))
			end
		end
		for object, names in watched do
			for name, w in names do
				local value = object:GetAttribute(name)
				if value ~= w.value then
					w.value = value
					fake.fire(object, "attribute " .. name)
				end
			end
		end
		stepTweens()
		for _, player in list do
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			player.Character:FindFirstChild("Head").CFrame = root.CFrame * CFrame.new(0, 1.6, 0)
		end
		if next(bound) then
			local root = list[1].Character:FindFirstChild("HumanoidRootPart")
			if camera.CameraType ~= Enum.CameraType.Scriptable then -- the normal Roblox camera: behind you
				camera.Focus = CFrame.new(root.CFrame.Position + Vector3.new(0, 1.5, 0))
				camera.CFrame = CFrame.lookAlong(camera.Focus.Position, root.CFrame.LookVector) * CFrame.Angles(-0.12, 0, 0) * CFrame.new(0, 0, math.clamp(8, list[1].CameraMinZoomDistance, list[1].CameraMaxZoomDistance))
			end
			for _, f in bound do
				spawn(f, dt)
			end
		end
		for _, player in list do
			fall(player, dt)
		end
		fake.fire(run, "PreSimulation", dt)
		fake.fire(run, "Heartbeat", dt)
		if stop and stop() then
			return true
		end
	end
	return false
end

-- Walks a player along the floor, at their real speed. Returns a function for fake.run's `each`, and whether they arrived.
-- over = a place they visit on the way
function fake.walker(player, to, speed, over)
	local Nav = fake.module("Nav")
	local from, i = fake.at(player) - Vector3.new(0, 3, 0), 1
	local way = Nav.path(from, over or to, "player")
	if over then
		for _, point in Nav.path(over, to, "player") do
			table.insert(way, point)
		end
	end
	local trip = { done = #way == 0, way = way }
	function trip.step(dt)
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if trip.done or root.Anchored or humanoid.Sit then
			return
		end
		local left = (speed or humanoid.WalkSpeed) * dt
		local at, before = root.CFrame.Position - Vector3.new(0, 3, 0), root.CFrame.Position
		while left > 0 and way[i] do
			local gap = way[i] - at
			if gap.Magnitude <= left then
				at, left = way[i], left - gap.Magnitude
				i += 1
			else
				at, left = at + gap.Unit * left, 0
			end
		end
		at += Vector3.new(0, 3, 0)
		fake.walking = true
		local move = at - before
		fake.place(player, at, Vector3.new(move.X, 0, move.Z))
		root.AssemblyLinearVelocity = move / dt
		humanoid.MoveDirection = if move.Magnitude > 0.001 then move.Unit else Vector3.zero
		if not way[i] then
			trip.done = true
			humanoid.MoveDirection = Vector3.zero
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	return trip
end

return fake
