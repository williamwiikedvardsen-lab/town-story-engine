-- Runs the real Server, Client and HUD scripts in a small pretend Roblox with a fast clock.
-- It finds crashes, wrong names, and skaters that jerk or jump on the screen. It cannot show how the game feels.
-- Run: lune run tools/test_game [hud.json or -] [seconds] [start style or -] [internet delay in ms]
local R, fs, luau, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local game = R.deserializePlace(fs.readFile("SlapshotLegends.rbxl"))
local workspace = game:GetService("Workspace")
local V3 = R.Vector3
local now, queue, errors = 0, {}, {}
local aimAt = { 0, 0 }
local steer = function() return V3.zero end
local DELAY = (tonumber(process.args[4]) or 0) / 1000 -- one way

local function signal()
	local s = { list = {} }
	function s:Connect(f) table.insert(self.list, f); return { Disconnect = function() end } end
	function s:Fire(...)
		for _, f in table.clone(self.list) do
			local co = coroutine.create(f)
			local ok, e = coroutine.resume(co, ...)
			if not ok then errors[tostring(e) .. "\n" .. debug.traceback(co)] = true end
		end
		for _, co in s.waiting or {} do table.insert(queue, { at = now, co = co }) end
		s.waiting = nil
	end
	function s:Wait() s.waiting = s.waiting or {}; table.insert(s.waiting, coroutine.running()); return coroutine.yield() end
	return s
end
local function run(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if not ok then errors[tostring(e) .. "\n" .. debug.traceback(co)] = true end
end
local faketask = {
	wait = function(t) local a = now; table.insert(queue, { at = now + math.max(t or 0, 1 / 60), co = coroutine.running(), from = a }); return coroutine.yield() end,
	spawn = function(f, ...) local co = coroutine.create(f); run(co, ...); return co end,
	delay = function(t, f, ...) local a = table.pack(...); table.insert(queue, { at = now + t, co = coroutine.create(function() f(table.unpack(a, 1, a.n)) end) }) end,
}
-- signals and run-time-only things the file format does not know about
local store = {}
local function bag(o)
	local k
	for q, v in store do if q == o then k = v end end
	if not k then k = {}; store[o] = k end
	return k
end
local function prop(class, name, default, set)
	R.implementProperty(class, name, function(o)
		local b = bag(o)
		if b[name] == nil then b[name] = if type(default) == "function" then default(o) else default end
		return b[name]
	end, function(o, v) bag(o)[name] = v; if set then set(o, v) end end)
end
for class, names in { Players = { "PlayerAdded", "PlayerRemoving" }, RunService = { "Heartbeat", "Stepped" }, RemoteEvent = { "OnServerEvent", "OnClientEvent" }, UnreliableRemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Player = { "CharacterAdded", "CharacterAppearanceLoaded" }, UserInputService = { "InputBegan", "InputEnded", "LastInputTypeChanged" }, GuiObject = { "InputBegan", "InputEnded" },
	GuiButton = { "Activated" }, BasePart = { "Touched" }, ProximityPrompt = { "Triggered" }, Instance = { "AttributeChanged", "ChildAdded", "ChildRemoved" } } do
	for _, n in names do prop(class, n, signal) end
end
prop("RemoteFunction", "OnServerInvoke", false)
local me
local cam = R.Instance.new("Camera"); cam.Parent = workspace; cam.ViewportSize = R.Vector2.new(1920, 1080); workspace.CurrentCamera = cam
local function lobbyCharacter()
	local m = R.Instance.new("Model"); m.Name = "Tester"
	for _, n in { "HumanoidRootPart", "Torso", "Head" } do local p = R.Instance.new("Part"); p.Name = n; p.Color = R.Color3.fromRGB(224, 172, 130); p.Parent = m; p.CFrame = R.CFrame.new(0, 3, 150); p.Position = p.CFrame.Position; p.AssemblyLinearVelocity = V3.zero end
	local h = R.Instance.new("Humanoid"); h.MoveDirection = V3.zero; h.Health = 100; h.Parent = m
	return m
end
local method = R.implementMethod
local others = {} -- more players on the same server
local newCharacter
local puts, renders = {}, {}
local saveWorks = true
if process.args[3] and process.args[3] ~= "-" then puts.p1 = { coins = 0, free = 0, style = process.args[3], styleXp = { [process.args[3]] = 2400 }, pity = 0, goals = 0, wins = 0, day = 1.8e9 // 86400, name = "Kim" } end -- start with this style
local newPlayer = process.args[5] == "new"
if not puts.p1 and not newPlayer then puts.p1 = { coins = 3000, free = 1, points = 240, quests = { { id = "goal", have = 3, got = false }, { id = "target", have = 0, got = false }, { id = "race", have = 0, got = false } }, questDay = 1.8e9 // 86400 } end -- somebody who has played a little
method("DataStoreService", "GetDataStore", function() return { GetAsync = function(_, k) return puts[k] end, SetAsync = function(_, k, v) assert(saveWorks, "save is down"); serde.encode("json", v); puts[k] = v end, UpdateAsync = function(_, k, f) faketask.wait(0.2); local v = f(puts[k] and serde.decode("json", serde.encode("json", puts[k]))); if v then serde.encode("json", v); puts[k] = v end; return v end } end)
method("DataModel", "BindToClose", function(_, f) bag(game).close = f end)
method("GuiService", "GetGuiInset", function() return R.Vector2.new(0, 36) end)
method("Players", "GetPlayers", function() return me and { me } or {} end)
method("Workspace", "GetServerTimeNow", function() return now end)
method("RunService", "BindToRenderStep", function(_, n, _, f) renders[n] = f end)
method("WorldRoot", "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames)
	for i, p in parts do p.CFrame = frames[i] end
end)
local prompted = {}
prop("MarketplaceService", "ProcessReceipt", false)
method("MarketplaceService", "PromptProductPurchase", function(_, p, id) assert(p == me); table.insert(prompted, id) end)
method("MarketplaceService", "GetProductInfo", function(_, id) return { PriceInRobux = id } end)
local restricted = false
method("PolicyService", "GetPolicyInfoForPlayerAsync", function() assert(restricted ~= "down", "policy is down"); return { ArePaidRandomItemsRestricted = restricted } end)
method("Players", "GetPlayerByUserId", function(_, id) return if me and id == 1 then me else nil end)
method("RunService", "IsStudio", function() return false end)
method("ParticleEmitter", "Emit", function() end)
method("Sound", "Play", function() end)
-- the live voice and the name filter
local spoken, voiceCalls = {}, {}
method("AudioTextToSpeech", "LoadAsync", function(t)
	assert(#t.Text <= 300 and t.AutoLocalize == false)
	table.insert(voiceCalls, now)
	faketask.wait(0.8)
	return R.Enum.AssetFetchStatus.Success
end)
method("AudioTextToSpeech", "Play", function(t) table.insert(spoken, string.format("%5.0f  ", now) .. t.Text) end)
method("TextService", "FilterStringAsync", function(_, str, id)
	assert(id == 1)
	return { GetNonChatStringForBroadcastAsync = function() return (str:gsub("Badword", "#######")) end }
end)
method("Debris", "AddItem", function(_, o) assert(o) end)
method("TweenService", "Create", function(_, o, info, goals) for k in goals do local _ = o[k] end; return { Play = function() end } end)
method("UserInputService", "GetMouseLocation", function() return R.Vector2.new(900, 300) end)
method("Camera", "ViewportPointToRay", function(c) if aimAt[1] == "wall" then local o = c.CFrame.Position; return { Origin = o, Direction = (aimAt[2] - o).Unit } end return { Origin = V3.new(aimAt[1], 30, aimAt[2]), Direction = V3.new(0, -1, 0) } end)
method("Instance", "WaitForChild", function(o, n) return (assert(o:FindFirstChild(n), "WaitForChild " .. n .. " in " .. o.Name)) end)
method("Instance", "GetPropertyChangedSignal", function(o, n) local b = bag(o); b["p" .. n] = b["p" .. n] or signal(); return b["p" .. n] end)
method("Instance", "GetAttributeChangedSignal", function(o, n) local b = bag(o); b["a" .. n] = b["a" .. n] or signal(); return b["a" .. n] end)
local function fireAttr(o, n) o:GetAttributeChangedSignal(n):Fire(); o.AttributeChanged:Fire(n) end
-- the pretend internet: everything arrives late, and small quick messages sometimes never
local function later(signal_, ...)
	if DELAY == 0 then signal_:Fire(...) else local a = table.pack(...); faketask.delay(DELAY, function() signal_:Fire(table.unpack(a, 1, a.n)) end) end
end
for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	local function lost() return DELAY > 0 and class == "UnreliableRemoteEvent" and math.random() < 0.04 end
	method(class, "FireServer", function(o, ...) if not lost() then later(o.OnServerEvent, me, ...) end end)
	method(class, "FireClient", function(o, p, ...) assert(p); if p == me then later(o.OnClientEvent, ...) end end)
	method(class, "FireAllClients", function(o, ...)
		if class == "UnreliableRemoteEvent" then assert(buffer.len((...)) < 900, "too big for a quick message") end
		if not lost() then later(o.OnClientEvent, ...) end
	end)
end
method("RemoteFunction", "InvokeServer", function(o, ...) return o.OnServerInvoke(me, ...) end)
method("PVInstance", "GetPivot", function() return R.CFrame.new() end)
local loads = 0
method("Player", "LoadCharacter", function(p) loads += 1; newCharacter() end)
method("Players", "GetPlayerFromCharacter", function(_, c) if me.Character == c then return me end; for _, p in others do if p.Character == c then return p end end; return nil end)
method("PVInstance", "PivotTo", function(m, cf)
	if not m:FindFirstChild("HumanoidRootPart") then return end
	local old = m:FindFirstChild("HumanoidRootPart").CFrame
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CFrame = cf * (old:Inverse() * p.CFrame); p.Position = p.CFrame.Position end end
end)

for _, o in game:GetDescendants() do if o:IsA("BasePart") then o.Position = o.CFrame.Position end end
local modules = {}
local env
local watched = {}
local function exec(script)
	local mine = table.clone(env)
	mine.script = script
	return luau.load(script.Source, { debugName = script.Name, environment = mine })
end
env = { game = game, workspace = workspace, task = faketask, warn = function(...) errors["warn " .. tostring((...)) .. tostring(select(-1, ...))] = true end, print = print, Instance = R.Instance,
	require = function(m)
		if type(m) == "table" then return m end
		if m.Name == "PlayerModule" then return { GetControls = function() return { GetMoveVector = function() return steer() end, Enable = function() me:SetAttribute("Controls", true) end, Disable = function() me:SetAttribute("Controls", false) end } end } end
		if modules[m.Name] == nil then modules[m.Name] = exec(m)() end
		return modules[m.Name]
	end,
	os = { clock = function() return now end, time = function() return 1.8e9 // 1 + now // 1 end },
	buffer = buffer,
	TweenInfo = { new = function() return {} end },
}
for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "BrickColor", "Font", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberRange" } do env[n] = R[n] end
setmetatable(env, { __index = getfenv and getfenv() or _G })
for _, n in { "math", "table", "string", "coroutine", "pcall", "type", "typeof", "tostring", "tonumber", "assert", "error", "setmetatable", "select", "pairs", "ipairs", "next", "debug" } do
	env[n] = ({ math = math, table = table, string = string, coroutine = coroutine, pcall = pcall, type = type, typeof = typeof, tostring = tostring, tonumber = tonumber, assert = assert, error = error, setmetatable = setmetatable, select = select, pairs = pairs, ipairs = ipairs, next = next, debug = debug })[n]
end

env.utf8 = utf8
local players, run_ = game:GetService("Players"), game:GetService("RunService")
local state = game:GetService("ReplicatedStorage").State
local last = {}
local known = {}
for _, c in workspace.Roster:GetChildren() do known[c.Name] = c end
local function tick(dt)
	now += dt
	local due = {}
	for i = #queue, 1, -1 do if queue[i].at <= now then table.insert(due, 1, table.remove(queue, i)) end end
	for _, q in due do run(q.co, now - (q.from or now)) end
	run_.Stepped:Fire(now, dt)
	run_.Heartbeat:Fire(dt)
	local cards_ = {}
	for _, c in workspace.Roster:GetChildren() do cards_[c.Name] = c; if known[c.Name] ~= c then if known[c.Name] then workspace.Roster.ChildRemoved:Fire(known[c.Name]) end workspace.Roster.ChildAdded:Fire(c) end end
	for n, c in known do if not cards_[n] then workspace.Roster.ChildRemoved:Fire(c) end end
	known = cards_
	for _, o in { state, me } do
		for _, n in { "Game", "RaceTime" } do -- things that can go away
			if o == me and last[o.Name .. n] ~= nil and o:GetAttribute(n) == nil then last[o.Name .. n] = nil; fireAttr(o, n) end
		end
		for n, v in o:GetAttributes() do
			local k = o.Name .. n
			if last[k] ~= v then last[k] = v; fireAttr(o, n) end
		end
	end
	for _, f in renders do f(dt) end
end

faketask.spawn(exec(game:GetService("ServerScriptService").Server))
me = R.Instance.new("Player"); me.Name = "Tester"; me.Parent = players; me.UserId = 1; me.DisplayName = "Tester"; players.LocalPlayer = me
for _, n in { "PlayerGui", "PlayerScripts" } do local f = R.Instance.new("Folder"); f.Name = n; f.Parent = me end
local pm = R.Instance.new("ModuleScript"); pm.Name = "PlayerModule"; pm.Parent = me.PlayerScripts
players.PlayerAdded:Fire(me)
newCharacter = function()
	local old = me.Character
	local char = lobbyCharacter(); char.Parent = workspace
	me.Character = char
	if old then old:Destroy() end
	me.CharacterAdded:Fire(char)
end
newCharacter()
for _, c in workspace.Roster:GetChildren() do known[c.Name] = c end
faketask.spawn(exec(game:GetService("StarterPlayer").StarterPlayerScripts.Client))
for e in errors do print("ERROR", e) end
local hud = me.PlayerGui.SlapshotHUD
local uis = game:GetService("UserInputService")
local function key(k, kind) return { KeyCode = k or R.Enum.KeyCode.A, UserInputType = kind or R.Enum.UserInputType.Keyboard } end
local click = key(nil, R.Enum.UserInputType.MouseButton1)
local powers, seen, spun, maxBots = game:GetService("ReplicatedStorage").Shared, {}, {}, 0
game:GetService("ReplicatedStorage").Remotes.Fx.OnClientEvent:Connect(function(n, _, x) seen[n .. (n == "Power" and ":" .. tostring(x) or "")] = (seen[n .. (n == "Power" and ":" .. tostring(x) or "")] or 0) + 1 end)
local function find(name) return assert(hud:FindFirstChild(name, true), name) end
local spinButton, openButton = find("SpinNow"), find("OpenSpin")
for _ = 1, 20 do tick(1 / 30) end
local function block(list, p) -- one part, and the logo on a shirt as small flat blocks
	local m, g, logo = p:FindFirstChildOfClass("SpecialMesh"), p:FindFirstChild("Number"), p:FindFirstChild("CrewGui")
	table.insert(list, { l = 0, n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, k = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency, m = p.Material.Name, shape = if m then m.MeshType.Name elseif p.Shape == R.Enum.PartType.Cylinder then "Cylinder" elseif p.Shape == R.Enum.PartType.Ball then "Sphere" else nil,
		text = g and g.TextLabel.Text, face = g and g.Face.Name, tk = g and { g.TextLabel.TextColor3.R, g.TextLabel.TextColor3.G, g.TextLabel.TextColor3.B } })
	for i, f in if logo then logo:GetDescendants() else {} do
		local x, y, w, h = if i == 1 then 0 else f.Position.X.Scale, if i == 1 then 0 else f.Position.Y.Scale, f.Size.X.Scale, f.Size.Y.Scale
		local cf = p.CFrame * R.CFrame.new((0.5 - x - w / 2) * p.Size.X, (0.5 - y - h / 2) * p.Size.Y, -p.Size.Z / 2 - (if i == 1 then 0 else 0.015))
		table.insert(list, { l = 0, n = "Dot", s = { w * p.Size.X, h * p.Size.Y, 0.02 }, c = { cf:GetComponents() }, k = { f.BackgroundColor3.R, f.BackgroundColor3.G, f.BackgroundColor3.B }, t = 0, m = "SmoothPlastic" })
	end
end
local function dump(o)
	local t = { class = o.ClassName, name = o.Name, kids = {} }
	if o:IsA("GuiObject") then
		t.pos, t.size, t.anchor = { o.Position.X.Scale, o.Position.X.Offset, o.Position.Y.Scale, o.Position.Y.Offset }, { o.Size.X.Scale, o.Size.X.Offset, o.Size.Y.Scale, o.Size.Y.Offset }, { o.AnchorPoint.X, o.AnchorPoint.Y }
		t.bg, t.alpha, t.visible = o.BackgroundColor3:ToHex(), o.BackgroundTransparency, o.Visible
		t.turn, t.z = o.Rotation, o.ZIndex
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then t.text, t.ts, t.tc, t.ax, t.wrap = o.Text, o.TextSize, o.TextColor3:ToHex(), o.TextXAlignment.Name, o.TextWrapped; t.font = if string.find(o.FontFace.Family, "Oswald") then "Oswald" else "Bangers" end
	elseif o:IsA("UIGradient") then t.rot, t.grad = o.Rotation, {}; for _, k in o.Color.Keypoints do table.insert(t.grad, { k.Time, k.Value:ToHex() }) end
	elseif o:IsA("UIScale") then t.scale = o.Scale
	elseif o:IsA("UICorner") then t.r = o.CornerRadius.Offset
	elseif o:IsA("UIStroke") then t.c, t.w = o.Color:ToHex(), o.Thickness; pcall(function() t.mode = o.ApplyStrokeMode.Name end) end
	if o.ClassName == "ViewportFrame" and o.Name == "Doll" then -- the 3D skaters in the shop
		local c = o:FindFirstChildOfClass("Camera")
		t.doll, t.cam, t.fov = {}, { c.CFrame:GetComponents() }, c.FieldOfView
		for _, p in o:GetChildren() do if p:IsA("BasePart") then
			block(t.doll, p)
		end end
	end
	for _, k in o:GetChildren() do if o.ClassName ~= "ViewportFrame" then table.insert(t.kids, dump(k)) end end
	return t
end
local function picture(name) -- saves what the real menus look like right now
	if not process.args[1] or process.args[1] == "-" then return end
	fs.writeFile(process.args[1] .. name .. ".json", serde.encode("json", dump(hud)))
	local list = {}
	for _, o in workspace:GetChildren() do
		if o.Name == "SkaterModels" or o.Name == "PodiumScene" then for _, p in o:GetDescendants() do if p:IsA("BasePart") then block(list, p) end end
		elseif o:IsA("BasePart") and (o.Shape == R.Enum.PartType.Ball or o.Name == "MyRing" or o.Name == "Puck") then block(list, o) end
	end
	fs.writeFile(process.args[1] .. name .. "_3d.json", serde.encode("json", { parts = list, cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, rink = state:GetAttribute("Rink") }))
end
local roster = workspace.Roster
assert(#roster:GetChildren() == 8 and not find("Score").Visible and find("LobbyBar").Visible, "should start in the lobby")
if not process.args[3] or process.args[3] == "-" then
assert(find("NameMenu").Visible, "a new player should be asked for a name")
picture("name")
local function tryName(n)
	find("NameBox").Text = n
	find("NameOk").Activated:Fire()
	for _ = 1, 20 do tick(1 / 30) end
	return not find("NameMenu").Visible
end
assert(not tryName("x") and not tryName("Badword") and not tryName("abcdefghijklmnop") and not tryName("12345 !!"), "bad names must be refused")
assert(tryName("  Kim_ 7 "), "a good name must work")
find("OpenName").Activated:Fire(); assert(find("NameBox").Text == "Kim")
find("NameSkip").Activated:Fire()
end
picture("lobby")
openButton.Activated:Fire(); tick(1 / 30)
assert(find("SpinMenu").Visible)
picture("draft")
if process.args[5] == "full" then -- three friends are on red: nobody else gets in there
	find("SpinMenu").Visible = false
	local pads = workspace.Lobby
	local function friend(i, pad)
		local p = R.Instance.new("Player"); p.Name = "Friend" .. i; p.UserId = 10 + i; p.DisplayName = p.Name; p.Parent = players; others[i] = p
		players.PlayerAdded:Fire(p); local body = lobbyCharacter(); body.Parent = workspace; p.Character = body; p.CharacterAdded:Fire(p.Character)
		for _ = 1, 30 do tick(1 / 30) end
		pad.Touched:Fire(p.Character.Torso); for _ = 1, 20 do tick(1 / 30) end
		return p:GetAttribute("InMatch") and p:GetAttribute("Team")
	end
	local function try(pad) pad.Touched:Fire(me.Character.Torso); for _ = 1, 20 do tick(1 / 30) end end
	for i = 1, 3 do assert(friend(i, pads.Pad1) == 1, "you get the team you pick") end
	assert(#roster:GetChildren() == 8, "a bot must leave for every player")
	try(pads.Pad1); assert(me:GetAttribute("InMatch") ~= true and find("Message").TextLabel.Text == "TEAM FULL!", "red is full")
	picture("full")
	for _ = 1, 100 do tick(1 / 30) end
	assert(find("Message").TextLabel.Text == "", "the message goes away")
	for i = 4, 5 do assert(friend(i, pads.Pad2) == 2, "play = the team with room") end
	assert(friend(6, pads.Pad3) == 2)
	try(pads.Pad3); assert(me:GetAttribute("InMatch") ~= true and #roster:GetChildren() == 8)
	players.PlayerRemoving:Fire(others[1]); for _ = 1, 80 do tick(1 / 30) end
	try(pads.Pad3); assert(me:GetAttribute("InMatch") ~= true, "blue is still full")
	for _ = 1, 80 do tick(1 / 30) end
	try(pads.Pad1); assert(me:GetAttribute("InMatch") and me:GetAttribute("Team") == 1 and #roster:GetChildren() == 8, "now there is room on red")
	assert(next(errors) == nil); print("full teams ok"); process.exit(0)
end
if process.args[5] == "training" then -- walk in, shoot at all four goals, use every power, walk out
	find("Close").Activated:Fire()
	local cfg = env.require(powers.Config)
	local T = cfg.TRAINING
	local function wait_(t) for _ = 1, t * 30 do tick(1 / 30) end end
	local had = tonumber(find("Coins").Text)
	local function walk() me.Character:PivotTo(R.CFrame.new(T.x - T.rules.RINK_X + 3, 3, T.z)); wait_(0.1) end
	local function skaters_() return workspace.SkaterModels:GetDescendants() end
	local body = #skaters_()
	walk()
	assert(find("TrainingCard").Visible and find("PowerCard").Visible and find("Actions").Visible and not find("LobbyBar").Visible and not find("Score").Visible, "walking in starts the training")
	assert(#skaters_() > body, "you, two goalies and two dummies")
	assert(workspace.Training:FindFirstChild("Front") == nil)
	picture("train0")
	local function key_(k) uis.InputBegan:Fire(key(k), false); uis.InputEnded:Fire(key(k), false) end
	local K = R.Enum.KeyCode
	local function goals() return tonumber(string.match(find("TrainingCard"):GetDescendants() and (function() for _, o in find("TrainingCard"):GetDescendants() do if o:IsA("TextLabel") and string.sub(o.Text, 1, 6) == "GOALS " then return o.Text end end return "GOALS 0" end)(), "%d+")) end
	local made = {}
	for g, z in T.rules.GOALS do
		made[g] = 0
		for try = 1, 8 do
			if find("Pass").Text == "PUCK" then key_(K.E); wait_(0.5) end
			-- skate to the front of this goal
			local there = false
			for _ = 1, 200 do
				local at = me.Character.HumanoidRootPart.CFrame.Position
				local dx, dz = T.x + 8 - at.X, T.z + z - at.Z
				if math.abs(dz) < 2 and math.abs(dx) < 4 then there = true; break end
				local n = math.sqrt(dx * dx + dz * dz)
				steer = function() return V3.new(dz / n, 0, -dx / n) end
				tick(1 / 30)
			end
			steer = function() return V3.zero end
			assert(there, "must get to goal " .. g .. " " .. tostring(me.Character.HumanoidRootPart.CFrame.Position))
			aimAt = { T.x + T.rules.GOAL_X, T.z + z + (if try % 2 == 0 then 4.6 else -4.6) }
			local n0 = goals()
			uis.InputBegan:Fire(click, false); wait_(0.9); uis.InputEnded:Fire(click)
			if g == 2 and try == 1 then wait_(0.2); picture("train1") end
			wait_(1.4)
			if goals() > n0 then made[g] += 1; if g == 4 then picture("train2") end end
			wait_(1.4)
		end
	end
	assert(goals() <= 32, "one puck is one goal")
	print("goals of 8 tries at every goal:", table.concat(made, " "))
	assert(made[1] >= 7 and made[2] >= 7, "an empty goal is easy")
	assert(made[3] + made[4] < made[1] + made[2] and made[3] + made[4] > 0, "a goalie makes it harder, not impossible")
	for _, id in cfg.STYLE_ORDER do
		me:SetAttribute("Style", id)
		for _ = 1, 150 do -- back to open ice, away from the goalies
			local at = me.Character.HumanoidRootPart.CFrame.Position
			local dx, dz = T.x - 12 - at.X, T.z - at.Z
			local n = math.sqrt(dx * dx + dz * dz)
			if n < 4 then break end
			steer = function() return V3.new(dz / n, 0, -dx / n) end
			tick(1 / 30)
		end
		steer = function() return V3.zero end
		wait_(0.5)
		if find("Pass").Text == "PUCK" then key_(K.E); wait_(0.5) end
		assert(find("Pass").Text == "PASS", id .. ": E gives you a new puck. Puck from you: " .. tostring(workspace.Puck.CFrame.Position - me.Character.HumanoidRootPart.CFrame.Position))
		if id == "Grappler" then steer = function() return V3.zero end; aimAt = { T.x - 12, T.z + 30 }; uis.InputBegan:Fire(click, false); wait_(0.1); uis.InputEnded:Fire(click); wait_(0.2) end
		local cool
		for _ = 1, 6 do key_(K.Q); wait_(0.1) end -- Grappler needs a loose puck
		for _, o in find("PowerCard"):GetDescendants() do if o:IsA("TextLabel") and string.match(o.Text, "^%ds$") then cool = o.Text end end
		assert(cool == "3s", id .. " must work and be ready again in 3 seconds: " .. tostring(cool))
		if id == "BlackHole" or id == "Wall" then picture("train" .. id) end
		wait_(3.2)
	end
	if find("Pass").Text == "PUCK" then key_(K.E); wait_(0.5) end
	key_(K.F); wait_(0.3); picture("trainflick"); wait_(3)
	assert(me:GetAttribute("InMatch") ~= true and tonumber(find("Coins").Text) == had, "no coins here")
	-- out through the door
	for _ = 1, 400 do
		if not find("TrainingCard").Visible then break end
		local at = me.Character.HumanoidRootPart.CFrame.Position
		local dx, dz = T.x - T.rules.RINK_X - 6 - at.X, T.z - at.Z
		if math.abs(dz) > 3 and dx < -6 then dx = 0 end
		local n = math.sqrt(dx * dx + dz * dz)
		steer = function() return V3.new(dz / n, 0, -dx / n) end
		tick(1 / 30)
	end
	steer = function() return V3.zero end
	assert(not find("TrainingCard").Visible and find("LobbyBar").Visible and me.Character.HumanoidRootPart.CFrame.Position.X < T.x - T.rules.RINK_X, "skate out of the door")
	assert(workspace.Training.Front and cam.CameraType == R.Enum.CameraType.Custom)
	wait_(1.5); assert(not find("TrainingCard").Visible)
	-- in again, out with the button, in again, and then a real match
	walk(); assert(find("TrainingCard").Visible); wait_(1); find("Leave").Activated:Fire(); wait_(1.5); assert(find("LobbyBar").Visible)
	walk(); assert(find("TrainingCard").Visible)
	game:GetService("ReplicatedStorage").Remotes.Action:FireServer("Play"); wait_(2)
	assert(me:GetAttribute("InMatch") and not find("TrainingCard").Visible and find("Score").Visible, "a match stops the training")
	assert(math.abs(cam.CFrame.Position.X) < 130 and math.abs(cam.CFrame.Position.Z) < 60, "the camera is at the big rink again")
	for e in errors do print("ERROR", e) end
	assert(next(errors) == nil); print("training ok"); process.exit(0)
end
if newPlayer then -- three free spins, and then it costs coins
	local function money() return tonumber(find("Coins").Text) end
	assert(money() == 250)
	for left = 3, 1, -1 do
		assert(spinButton.Text == `FREE SPIN  ·  {left} LEFT`, spinButton.Text)
		spinButton.Activated:Fire(); tick(1 / 30)
		if spinButton.Text == "REPLACE IT?" then spinButton.Activated:Fire() end
		for _ = 1, 210 do tick(1 / 30) end
	end
	local had, style = money(), me:GetAttribute("Style")
	assert(had >= 250 and had <= 325 and spinButton.Text == "NEED 950 COINS", spinButton.Text)
	for _ = 1, 2 do spinButton.Activated:Fire(); for _ = 1, 30 do tick(1 / 30) end end
	assert(money() == had and me:GetAttribute("Style") == style and next(errors) == nil)
	print("new player ok: 3 free spins, then", spinButton.Text); process.exit(0)
end
spinButton.Activated:Fire()
for _ = 1, 170 do tick(1 / 30) end
picture("result")
find("Close").Activated:Fire()
assert(not find("SpinMenu").Visible)
local messages = {}
local function wait_(t) for _ = 1, t * 30 do tick(1 / 30) end end
-- the gear shop: try everything on, and buy it
if process.args[3] == nil or process.args[3] == "-" then
	local cfg = exec(powers.Config)()
	local function coins() return tonumber(find("Coins").Text) end
	local had = coins()
	assert(had == 3000 or had == 3025, "the first spin was free")
	find("OpenGear").Activated:Fire(); tick(1 / 30)
	assert(find("GearMenu").Visible)
	for k, pick in { "Lava", "TopHat", "Bolt", "Fire", "Guitar" } do
		local g = cfg.GEAR[k]
		find("Tab" .. g.id).Activated:Fire()
		for _, item in g.items do find("Item" .. item.id).Activated:Fire(); tick(1 / 30) end
		find("Item" .. pick).Activated:Fire()
		picture("gear" .. k)
		find("GearAction").Activated:Fire()
		tick(1 / 30)
	end
	picture("gearbought")
	assert(coins() < had and find("GearAction").Text == "YOU WEAR IT", "buying must work")
	local before = coins()
	find("GearAction").Activated:Fire(); assert(coins() == before, "never pay twice")
	local menu = game:GetService("ReplicatedStorage").Remotes.Menu
	for _, bad in { { "Buy", "Stick", "Nope" }, { "Buy", 5, {} }, { "Wear", "Jersey", "Royal" }, { "Claim", 9 }, { "Claim", "x" }, { "Claim", 2 } } do
		menu:InvokeServer(table.unpack(bad)); assert(coins() == before)
	end
	assert(me:GetAttribute("InMatch") ~= true)
	find("GearClose").Activated:Fire()
	-- coins for Robux: a bad click, a purchase, the same receipt again, and a save that fails
	local live = env.require(powers.Config)
	find("MoreCoins").Activated:Fire(); assert(find("CoinMenu").Visible and find("Pack1").Text == "COMING SOON"); picture("coins0")
	find("Pack1").Activated:Fire(); assert(#prompted == 0); find("CoinClose").Activated:Fire()
	for i, p in live.COIN_PACKS do p.id = 1000 + i end
	local act = game:GetService("ReplicatedStorage").Remotes.Action
	for _, bad in { 0, 9, 1.5, "x", {} } do act:FireServer("BuyCoins", bad) end; act:FireServer("BuyCoins"); wait_(0.4); assert(#prompted == 0)
	local market, yes, notYet = game:GetService("MarketplaceService"), R.Enum.ProductPurchaseDecision.PurchaseGranted, R.Enum.ProductPurchaseDecision.NotProcessedYet
	restricted = "down"; find("Pack2").Activated:Fire(); wait_(0.4); assert(#prompted == 0, "no answer from Roblox = no sale"); restricted = process.args[5] == "limited"
	find("Pack2").Activated:Fire(); wait_(0.4)
	if restricted then assert(#prompted == 0, "not sold in this country"); table.insert(prompted, 1002) end
	assert(prompted[1] == 1002)
	local had2 = coins()
	local function paid(product, id, who) local r = market.ProcessReceipt({ PlayerId = who or 1, ProductId = product, PurchaseId = id }); wait_(0.4); return r end
	assert(paid(1002, "A") == yes and coins() == had2 + 700 and puts.p1.coins == had2 + 700, "paid coins must be saved at once")
	assert(paid(1002, "A") == yes and coins() == had2 + 700, "never twice")
	assert(paid(5, "B") == notYet and paid(1002, "C", 77) == notYet and coins() == had2 + 700)
	saveWorks = false; assert(paid(1001, "D") == notYet); saveWorks = true
	assert(puts.p1.coins == had2 + 700 and paid(1001, "D") == yes and puts.p1.coins == had2 + 950 and coins() == had2 + 950, "a failed save is tried again")
	for e in errors do if string.find(e, "save is down") or string.find(e, "not in Config") then errors[e] = nil end end
	for i, p in live.COIN_PACKS do p.id = 0 end
	local c0 = coins(); openButton.Activated:Fire(); tick(1 / 30)
	for _ = 1, 2 do spinButton.Activated:Fire(); wait_(7) end -- the second click says yes to REPLACE IT
	assert(if restricted then coins() == c0 else coins() < c0, "bought coins and spins"); find("Close").Activated:Fire()
	-- make a team
	find("OpenTeam").Activated:Fire(); wait_(0.3)
	assert(find("TeamMenu").Visible and find("Maker").Visible and not find("Home").Visible)
	picture("team0")
	find("TeamNameBox").Text = "Badword"; find("TeamSave").Activated:Fire(); wait_(0.5)
	assert(find("Maker").Visible and not me:GetAttribute("Crew"):find("_"), "bad team name")
	find("LogoWolf").Activated:Fire(); find("a8").Activated:Fire(); find("b7").Activated:Fire()
	find("TeamNameBox").Text = "Ice Wolves"; picture("team1"); find("TeamSave").Activated:Fire(); wait_(0.5)
	assert(find("Home").Visible and me:GetAttribute("Crew") ~= "", "the team must be made")
	picture("team2")
	find("TeamEdit").Activated:Fire(); assert(find("Maker").Visible and find("TeamNameBox").Text == "Ice Wolves")
	find("LogoBear").Activated:Fire(); find("TeamCancel").Activated:Fire(); assert(find("Home").Visible)
	find("TeamLeave").Activated:Fire(); assert(me:GetAttribute("Crew") ~= "" and find("TeamLeave").Text == "SURE?")
	find("TeamClose").Activated:Fire(); assert(not find("TeamMenu").Visible)
	game:GetService("ReplicatedStorage").Remotes.Fx.OnClientEvent:Fire("Invite", { id = "x", name = "Fire Foxes", logo = 8, a = 3, b = 10, from = "Tim" }); tick(1 / 30)
	assert(find("InviteCard").Visible); picture("invite")
	find("InviteYes").Activated:Fire(); wait_(0.3); assert(not find("InviteCard").Visible and me:GetAttribute("Crew") ~= "x")
	-- quests
	find("OpenQuests").Activated:Fire(); tick(1 / 30)
	picture("quests")
	before = coins()
	find("Claim1").Activated:Fire(); wait_(0.2)
	assert(coins() > before, "a finished quest must pay")
	before = coins()
	find("Claim1").Activated:Fire(); assert(coins() == before, "only once")
	picture("claimed")
	find("QuestClose").Activated:Fire()
	-- target shoot: hit whatever is on the wall
	local char = me.Character
	workspace.Lobby.TargetSpot.PlayPrompt.Triggered:Fire(me); wait_(0.3)
	assert(me:GetAttribute("Game") == "Target" and me:GetAttribute("Controls") == false and not find("LobbyBar").Visible)
	picture("target0")
	local old = R.implementMethod
	for i = 1, 33 * 30 do
		local t = workspace:FindFirstChild("Target")
		aimAt = { "wall", t and t.CFrame.Position or V3.new(300, 10, 1377) }
		if t and i % 15 == 0 then uis.InputBegan:Fire(click, false) end
		tick(1 / 30)
		if i == 500 then picture("target") end
	end
	assert(me:GetAttribute("Game") == nil and me:GetAttribute("Controls") == true and not workspace:FindFirstChild("Target"), "the target game must end")
	assert(coins() > before, "target shoot must pay")
	aimAt = { 0, 0 }
	before = coins()
	-- race: skate along the track
	workspace.Lobby.RaceSpot.PlayPrompt.Triggered:Fire(me); wait_(0.3)
	assert(me:GetAttribute("Game") == "Race")
	local root = me.Character.HumanoidRootPart
	wait_(cfg.RACE_WAIT + 1)
	for i = 1, 60 * 30 do
		if not me:GetAttribute("Game") then break end
		local to = cfg.TRACK[me:GetAttribute("RaceNext")]
		local way = V3.new(cfg.FIELD[1] + to[1] - root.Position.X, 0, cfg.FIELD[2] + to[2] - root.Position.Z)
		me.Character.Humanoid.MoveDirection = way.Unit
		local speed = me.Character.Humanoid.WalkSpeed
		root.CFrame += way.Unit * speed / 30; root.Position = root.CFrame.Position
		if i == 300 then picture("race"); print("speed in the race", speed) end
		tick(1 / 30)
	end
	assert(me:GetAttribute("Game") == nil and coins() > before and me.Character.Humanoid.WalkSpeed == 16, "the race must end")
	print("race", game:GetService("ReplicatedStorage").Remotes.Menu:InvokeServer("Look").bestRace, "s, target", game:GetService("ReplicatedStorage").Remotes.Menu:InvokeServer("Look").bestTarget)
	assert(find("LobbyBar").Visible and cam.CameraType == R.Enum.CameraType.Custom)
	-- join while a mini game runs, and stop early
	workspace.Lobby.RaceSpot.PlayPrompt.Triggered:Fire(me); wait_(0.3)
	assert(me:GetAttribute("Game") == "Race")
	find("ArcadeLeave").Activated:Fire(); wait_(0.3)
	assert(me:GetAttribute("Game") == nil)
end
-- a simple robot holds the controls of the player
local E, R_, F, Q = R.Enum.KeyCode.E, R.Enum.KeyCode.R, R.Enum.KeyCode.F, R.Enum.KeyCode.Q
local function press(k) uis.InputBegan:Fire(key(k), false) end
local net, snap = exec(powers.Net)(), nil
game:GetService("ReplicatedStorage").Remotes.Snap.OnClientEvent:Connect(function(b) snap = net.unpack(b) end)
local charge, fAt, eAt, lane, laneAt, heldAt = nil, 0, 0, 6, 0, nil
function steer()
	local mine, foes, mates = nil, {}, {}
	local team = me:GetAttribute("Team")
	if not snap or not me:GetAttribute("InMatch") then return V3.zero end
	for _, c in roster:GetChildren() do
		local o = snap.skaters[tonumber(c.Name)]
		if o then
			if c:GetAttribute("UserId") == 1 then mine = o; o.slot = tonumber(c.Name)
			elseif not c:GetAttribute("Goalie") then table.insert(if c:GetAttribute("Team") == team then mates else foes, o) end
			o.team, o.goalie = c:GetAttribute("Team"), c:GetAttribute("Goalie")
		end
	end
	if not mine or mine.stunned or not state:GetAttribute("Live") then return V3.zero end
	local d = if team == 2 then -1 else 1
	local function far(o) return math.sqrt((o.x - mine.x) ^ 2 + (o.z - mine.z) ^ 2) end
	local foe, foeD = nil, 99
	for _, o in foes do if far(o) < foeD then foe, foeD = o, far(o) end end
	local holder, p = snap.skaters[snap.carrier], snap.puck
	local tx, tz
	if snap.carrier == mine.slot then
		heldAt = heldAt or now
		if now > laneAt then lane, laneAt = math.random(-14, 14), now + 1.6 end
		tx, tz = d * 62, lane
		if foe and foeD < 13 and (foe.x - mine.x) * d > 0 then tz = mine.z + (if mine.z > foe.z then 16 else -16) end
		local front = 80 - mine.x * d
		if charge then
			if now - charge > 0.5 then charge = nil; aimAt = { d * 80, (if math.random() < 0.5 then -1 else 1) * (3.5 + math.random() * 3) }; uis.InputEnded:Fire(click) end
		elseif front < 30 and front > 9 and math.random() < 0.05 then aimAt = { d * 80, (if math.random() < 0.5 then -1 else 1) * 4.8 }; press(R_)
		elseif front < 46 and front > 8 and math.abs(mine.z) < 26 and math.random() < 0.06 then charge = now; uis.InputBegan:Fire(click, false)
		elseif foeD < 8 and now > fAt then fAt = now + 2.5; press(F)
		elseif (foeD < 10 or now - heldAt > 2.5) and now > eAt and math.random() < 0.05 then eAt = now + 3; aimAt = { mine.x + d * 30, -mine.z }; press(E) end
	else
		heldAt = nil
		if charge then charge = nil; uis.InputEnded:Fire(click) end
		if holder and holder.team == team then
			tx, tz = math.clamp(p.X + d * 18, -58, 58), if p.Z > 0 then -14 else 14
			if not holder.goalie and foeD > 9 and now > eAt then eAt = now + 4; press(E) end -- "pass to me!"
		elseif holder and holder.goalie then tx, tz = d * 15, 0
		else
			local nearest = true
			for _, o in mates do if (o.x - p.X) ^ 2 + (o.z - p.Z) ^ 2 < (mine.x - p.X) ^ 2 + (mine.z - p.Z) ^ 2 - 30 then nearest = false end end
			if nearest then
				tx, tz = p.X + snap.speed.X * 0.3, p.Z + snap.speed.Z * 0.3
				if holder and far(holder) < 5.5 and now > fAt then fAt = now + 3.5; press(F) end
			else tx, tz = p.X - d * 22, -p.Z * 0.5 end
			if (p - V3.new(mine.x, 0, mine.z)).Magnitude < 24 and math.random() < 0.03 then press(Q) end
		end
	end
	local w = V3.new(tx - mine.x, 0, tz - mine.z)
	if w.Magnitude < 2 then return V3.zero end
	w = w.Unit
	return V3.new(w.Z * d, 0, -w.X * d)
end
local flickAt, nextFlick, flickTop, flickFar, flickNear, flicks, flickKept = nil, 0, 0, 0, 99, 0, 0
local labels, dribblePicture, sayPicture = {}, false, false
local frame, worst, steps, jumps, myJumps = 0, 0, 0, 0, 0
local seconds = now + (tonumber(process.args[2]) or 420)
local replays, replayPicture, rinks = 0, false, {}
local was, lastPlace, placeAt = false, "", 0
local home = { ice = workspace.Arena.Ice.Color, lobby = workspace.Lobby, n = #workspace:GetChildren() }
while now < seconds do
	tick(1 / 30); frame += 1
	messages[state:GetAttribute("Message")] = true
	maxBots = math.max(maxBots, #roster:GetChildren())
	if not me:GetAttribute("InMatch") and frame % 60 == 50 then
		if frame % 120 == 50 then find("Play").Activated:Fire() else workspace.Lobby.Pad3.Touched:Fire(me.Character.Torso) end
	end
	if frame == 1400 and me:GetAttribute("InMatch") then find("Leave").Activated:Fire(); assert(DELAY > 0 or not me:GetAttribute("InMatch")) end
	if frame % 300 == 10 then spinButton.Activated:Fire(); spun[me:GetAttribute("Style")] = true end
	if frame % 300 == 200 then spinButton.Activated:Fire() end
	if frame == 900 then picture("match") end
	if seen["Power:" .. tostring(process.args[3])] and not seen.PowerPicture and process.args[3] then seen.PowerPicture = 0 end
	if seen.PowerPicture then seen.PowerPicture += 1; if seen.PowerPicture == 5 then picture("power") end end
	if not sayPicture and frame > 900 and string.find(find("Caption"):FindFirstChildOfClass("TextLabel").Text, "Kim") then sayPicture = true; picture("say") end
	if me:GetAttribute("InMatch") then
		local mine = find("Check").Text == "FLICK"
		labels[find("Check").Text] = true
		local puckP, body = workspace.Puck.CFrame.Position, nil
		for _, c in roster:GetChildren() do if c:GetAttribute("UserId") == 1 then body = workspace.SkaterModels:FindFirstChild("Skater" .. c.Name) end end
		if flickAt and body then
			local p = body.Pants.CFrame.Position; local gap = ((puckP.X - p.X) ^ 2 + (puckP.Z - p.Z) ^ 2) ^ 0.5
			if now - flickAt < 0.72 and find("Check").Text == "FLICK" then flickTop = math.max(flickTop, puckP.Y); flickFar = math.max(flickFar, gap); flickNear = math.min(flickNear, gap); if puckP.Y > 1.6 and not seen.FlickPicture then seen.FlickPicture = 1; picture("flick") end end
			if now - flickAt > 0.85 + DELAY * 2 then flicks += 1; if snap.carrier == tonumber(string.sub(body.Name, 7)) then flickKept += 1 end; flickAt = nil end
		elseif mine and frame % 20 == 0 and now > nextFlick and state:GetAttribute("Live") and not state:GetAttribute("Replay") then flickAt, nextFlick = now, now + 4; press(R.Enum.KeyCode.F) end
		if mine and not dribblePicture and frame > 900 then dribblePicture = true; picture("dribble") end
	end
	local again = state:GetAttribute("Replay") == true and me:GetAttribute("InMatch")
	if again and not was then
		replays += 1
		local z = snap.puck.X
	end
	if again and hud.ReplayBar.Visible and not replayPicture then replayPicture = true; picture("replay") end
	if was and again and math.abs(workspace.Puck.CFrame.Position.X) > 79 then seen.ReplayGoal = (seen.ReplayGoal or 0) + 1 end
	was = again
	local pod = state:GetAttribute("Podium")
	if pod ~= 0 and me:GetAttribute("InMatch") and DELAY == 0 then
		seen.Podium = (seen.Podium or 0) + 1
		local m = workspace.SkaterModels:FindFirstChild("Skater" .. pod)
		if m and seen.Podium % 200 > 20 then
			assert(find("PodiumCard").Visible and workspace:FindFirstChild("PodiumScene"), "no podium")
			local p = m.Pants.CFrame.Position
			assert(math.abs(p.X) < 1.5 and math.abs(p.Z) < 1.5 and p.Y > 3.8, "the best player must stand on the podium")
			for _, o in workspace.SkaterModels:GetChildren() do if o ~= m then assert((o.Pants.CFrame.Position * V3.new(1, 0, 1)).Magnitude > 5, "somebody is inside the podium") end end
			assert(cam.CFrame.Position.Z > 10)
		end
		if seen.Podium == 110 then picture("podium") end
	elseif DELAY == 0 and not me:GetAttribute("InMatch") then assert(not workspace:FindFirstChild("PodiumScene") and not find("PodiumCard").Visible, "the podium must go away") end
	if workspace:FindFirstChild("IceMachine") then seen.Machine = (seen.Machine or 0) + 1 end
	local place = tostring(me:GetAttribute("InMatch")) .. state:GetAttribute("Rink")
	if place ~= lastPlace then lastPlace, placeAt = place, now end
	if now - placeAt < 0.2 then
	elseif me:GetAttribute("InMatch") then
		local r_ = state:GetAttribute("Rink")
		rinks[r_] = true
		assert((workspace:FindFirstChild("Lobby") ~= nil) == (r_ == "Stadium") and (r_ == "Stadium" or workspace:FindFirstChild("Rink" .. r_)), "wrong rink")
	elseif me:GetAttribute("InMatch") ~= true then
		assert(workspace:FindFirstChild("Lobby") and workspace:FindFirstChild("StadiumTop") and workspace.Arena.Ice.Color == home.ice, "the town must come back")
	end
	-- does anybody jump on the screen?
	for _, m in workspace.SkaterModels:GetChildren() do
		local p = V3.new(m.Pants.CFrame.Position.X, 0, m.Pants.CFrame.Position.Z)
		local w = watched[m.Name]
		local live = state:GetAttribute("Live") and not state:GetAttribute("Replay")
		if w and w.m == m and live and now - w.live > 1 then
			local step = (p - w.p).Magnitude * 30
			worst = math.max(worst, step); steps += 1
			local mine = roster:FindFirstChild(string.sub(m.Name, 7)) and roster[string.sub(m.Name, 7)]:GetAttribute("UserId") == 1
			-- hard hits and the speed power really are this fast
			local real = snap.skaters[tonumber(string.sub(m.Name, 7))]
			if real and (real.stunned or real.fast) then w.wild = now end
			if step > (if now - (w.wild or -9) < 0.8 then 76 else 62) then jumps += 1; if mine then myJumps += 1 end end
		end
		watched[m.Name] = { p = p, m = m, wild = w and w.wild, live = if live then (w and w.m == m and w.live or now) else now }
	end
	if frame == 1500 and not (process.args[3] and process.args[3] ~= "-") then find("Swap").Activated:Fire() end
end
local stats = me.leaderstats
print("simulated", math.floor(now), "s  score", state:GetAttribute("Red"), state:GetAttribute("Blue"), " my goals", stats.Goals.Value, "wins", stats.Wins.Value, " bots", #roster:GetChildren(), "max", maxBots)
for i, at in voiceCalls do -- Roblox's limit for one player alone: 7 in any minute
	assert(not voiceCalls[i + 7] or voiceCalls[i + 7] - at > 60, "too many voice requests")
end
print("voice requests", #voiceCalls); for i, s in spoken do if i <= 30 then print(s) end end
assert(#spoken > 3)
print(string.format("movement: fastest %.0f studs/s, jumps %d of %d (mine %d)", worst, jumps, steps, myJumps))
assert(myJumps == 0 and jumps <= steps / 10000, "skaters jump on the screen")
print(string.format("flicks %d, still have the puck after %d, highest %.1f, farthest %.1f, closest %.1f", flicks, flickKept, flickTop, flickFar, flickNear))
assert(labels.FLICK and labels.TACKLE)
print("replays", replays, "rinks", rinks); assert(replays > 0 and seen.ReplayGoal, "no replay")
if (tonumber(process.args[2]) or 420) >= 360 and DELAY == 0 then assert(seen.Podium, "no player of the match") end
print("style levels", serde.encode("json", puts.p1 and puts.p1.styleXp or {}))
print("F button", labels); print("events", seen); print("messages", messages); print("styles", spun)
for _, o in assert(game:GetDescendants() and (workspace:FindFirstChild("Lobby") or game:GetService("ReplicatedStorage").Rinks.Lobby)).TopScorers:GetDescendants() do if o.Name == "Row1" and o:IsA("TextLabel") then assert(string.find(o.Text, "Kim")) end end
players.PlayerRemoving:Fire(me)
print("lobby returns", loads, "boards", workspace.Arena:FindFirstChild("ScoreTime", true).Sign.Time.Text); print("saved", puts); print("bots after leaving", #roster:GetChildren())
local bad = 0
for e in errors do bad += 1; if bad <= 6 then print("ERROR", e) end end
print("errors", bad)
process.exit(if bad > 0 then 1 else 0)
