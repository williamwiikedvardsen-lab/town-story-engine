-- Runs the real Server, Client and HUD scripts in a small pretend Roblox with a fast clock.
-- It finds crashes and wrong names. It cannot show how the game feels. Run: lune run tools/test_game [hud.json]
local R, fs, luau, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local game = R.deserializePlace(fs.readFile("SlapshotLegends.rbxl"))
local workspace = game:GetService("Workspace")
local V3 = R.Vector3
local now, queue, errors = 0, {}, {}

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
for class, names in { Players = { "PlayerAdded", "PlayerRemoving" }, RunService = { "Heartbeat", "Stepped" }, RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Player = { "CharacterAdded", "CharacterAppearanceLoaded" }, UserInputService = { "InputBegan", "InputEnded", "LastInputTypeChanged" }, GuiObject = { "InputBegan", "InputEnded" },
	GuiButton = { "Activated" }, BasePart = { "Touched" }, ProximityPrompt = { "Triggered" }, Instance = { "AttributeChanged", "ChildAdded" } } do
	for _, n in names do prop(class, n, signal) end
end
prop("RemoteFunction", "OnServerInvoke", false)
local me
local cam = R.Instance.new("Camera"); cam.Parent = workspace; cam.ViewportSize = R.Vector2.new(1920, 1080); workspace.CurrentCamera = cam
for _, o in game:GetService("ServerStorage"):GetDescendants() do
	if o:IsA("BasePart") then o.AssemblyLinearVelocity = V3.zero elseif o:IsA("Humanoid") then o.MoveDirection = V3.zero; o.Health = 100 end
end
local method = R.implementMethod
local newCharacter
local puts, renders = {}, {}
if process.args[3] then puts.p1 = { spins = 0, style = process.args[3], pity = 0, goals = 0, wins = 0, day = 1 } end -- start with this style
method("PhysicsService", "RegisterCollisionGroup", function() end)
method("PhysicsService", "CollisionGroupSetCollidable", function() end)
method("DataStoreService", "GetDataStore", function() return { GetAsync = function(_, k) return puts[k] end, SetAsync = function(_, k, v) serde.encode("json", v); puts[k] = v end } end)
method("DataModel", "BindToClose", function(_, f) bag(game).close = f end)
method("Players", "GetPlayers", function() return me and { me } or {} end)
method("Workspace", "GetServerTimeNow", function() return now end)
method("RunService", "BindToRenderStep", function(_, n, _, f) renders[n] = f end)
method("Player", "Move", function(_, d) local c = me.Character; if c then c:FindFirstChild("Humanoid").MoveDirection = d end end)
method("Humanoid", "Move", function(h, d) h.MoveDirection = d end)
method("BasePart", "SetNetworkOwner", function() end)
method("Humanoid", "SetStateEnabled", function(_, s, v) assert(s and v == false) end)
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
method("Camera", "ViewportPointToRay", function(c) return { Origin = c.CFrame.Position, Direction = (c.CFrame.LookVector) } end)
method("Instance", "WaitForChild", function(o, n) return assert(o:FindFirstChild(n), "WaitForChild " .. n .. " in " .. o.Name) end)
method("Instance", "GetPropertyChangedSignal", function(o, n) local b = bag(o); b["p" .. n] = b["p" .. n] or signal(); return b["p" .. n] end)
method("Instance", "GetAttributeChangedSignal", function(o, n) local b = bag(o); b["a" .. n] = b["a" .. n] or signal(); return b["a" .. n] end)
local function fireAttr(o, n) o:GetAttributeChangedSignal(n):Fire(); o.AttributeChanged:Fire(n) end
method("RemoteEvent", "FireServer", function(o, ...) o.OnServerEvent:Fire(me, ...) end)
method("RemoteEvent", "FireClient", function(o, p, ...) assert(p); o.OnClientEvent:Fire(...) end)
method("RemoteEvent", "FireAllClients", function(o, ...) o.OnClientEvent:Fire(...) end)
method("RemoteFunction", "InvokeServer", function(o, ...) return o.OnServerInvoke(me, ...) end)
method("PVInstance", "GetPivot", function() return R.CFrame.new() end)
local loads = 0
method("Player", "LoadCharacter", function(p) loads += 1; newCharacter() end)
method("Players", "GetPlayerFromCharacter", function(_, c) return if me.Character == c then me else nil end)
method("PVInstance", "PivotTo", function(m, cf)
	if not m:FindFirstChild("HumanoidRootPart") then return end
	local old = m:FindFirstChild("HumanoidRootPart").CFrame
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CFrame = cf * (old:Inverse() * p.CFrame); p.Position = p.CFrame.Position end end
end)

for _, o in game:GetDescendants() do if o:IsA("BasePart") then o.Position = o.CFrame.Position end end
local modules = {}
local env
local function exec(script)
	return luau.load(script.Source, { debugName = script.Name, environment = env })
end
env = { game = game, workspace = workspace, task = faketask, warn = function(...) errors["warn " .. tostring((...)) .. tostring(select(-1, ...))] = true end, print = print, Instance = R.Instance,
	require = function(m)
		if type(m) == "table" then return m end
		if m.Name == "PlayerModule" then return { GetControls = function() return { GetMoveVector = function() return V3.new(math.sin(now), 0, -1) end } end } end
		if modules[m.Name] == nil then modules[m.Name] = exec(m)() end
		return modules[m.Name]
	end,
	os = { clock = function() return now end, time = function() return 1.8e9 // 1 + now // 1 end },
	TweenInfo = { new = function() return {} end },
}
for _, n in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "BrickColor", "Font", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence" } do env[n] = R[n] end
setmetatable(env, { __index = getfenv and getfenv() or _G })
for _, n in { "math", "table", "string", "coroutine", "pcall", "type", "typeof", "tostring", "tonumber", "assert", "error", "setmetatable", "select", "pairs", "ipairs", "next", "debug" } do
	env[n] = ({ math = math, table = table, string = string, coroutine = coroutine, pcall = pcall, type = type, typeof = typeof, tostring = tostring, tonumber = tonumber, assert = assert, error = error, setmetatable = setmetatable, select = select, pairs = pairs, ipairs = ipairs, next = next, debug = debug })[n]
end

env.utf8 = utf8
local players, run_ = game:GetService("Players"), game:GetService("RunService")
local state = game:GetService("ReplicatedStorage").State
local last = {}
local function tick(dt)
	now += dt
	local due = {}
	for i = #queue, 1, -1 do if queue[i].at <= now then table.insert(due, 1, table.remove(queue, i)) end end
	for _, q in due do run(q.co, now - (q.from or now)) end
	run_.Stepped:Fire(now, dt)
	-- pretend physics
	local list = workspace.Bots:GetChildren()
	if me and me.Character then table.insert(list, me.Character) end
	for _, m in list do
		local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
		local d = h.MoveDirection
		local v = d * h.WalkSpeed
		local pos = r.Position + v * dt
		pos = V3.new(math.clamp(pos.X, -93, 93), 3, math.clamp(pos.Z, -43, 43))
		r.Position = pos
		r.CFrame = if d.Magnitude > 0.1 and h.AutoRotate then R.CFrame.lookAt(pos, pos + d) else R.CFrame.new(pos) * r.CFrame.Rotation
	end
	run_.Heartbeat:Fire(dt)
	for _, o in { state, workspace.PuckState, me } do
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
	local char = game:GetService("ServerStorage").Skater:Clone(); char.Parent = workspace
	me.Character = char
	if old then old:Destroy() end
	me.CharacterAdded:Fire(char)
end
newCharacter()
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
tick(1 / 30)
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
	for _, k in o:GetChildren() do if o.ClassName ~= "ViewportFrame" then table.insert(t.kids, dump(k)) end end
	return t
end
local function picture(name) -- saves what the real menus look like right now
	if process.args[1] and process.args[1] ~= "-" then fs.writeFile(process.args[1] .. name .. ".json", serde.encode("json", dump(hud))) end
end
assert(#workspace.Bots:GetChildren() == 8 and not find("Score").Visible and find("LobbyBar").Visible, "should start in the lobby")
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
picture("lobby")
openButton.Activated:Fire(); tick(1 / 30)
assert(find("SpinMenu").Visible)
picture("draft")
spinButton.Activated:Fire()
for _ = 1, 170 do tick(1 / 30) end
picture("result")
find("Close").Activated:Fire()
assert(not find("SpinMenu").Visible)
local messages = {}
local labels, dribblePicture, sayPicture = {}, false, false
local frame = 0
local seconds = tonumber(process.args[2]) or 420
while now < seconds do
	tick(1 / 30); frame += 1
	messages[state:GetAttribute("Message")] = true
	maxBots = math.max(maxBots, #workspace.Bots:GetChildren())
	if frame % 40 == 0 then uis.InputBegan:Fire(click, false) elseif frame % 40 == 15 then uis.InputEnded:Fire(click) end
	if frame % 45 == 20 then uis.InputBegan:Fire(key(R.Enum.KeyCode.Q), false) end
	if frame % 50 == 30 then uis.InputBegan:Fire(key(R.Enum.KeyCode.F), false) end
	if frame % 170 == 100 then uis.InputBegan:Fire(key(R.Enum.KeyCode.E), false) end
	if not me:GetAttribute("InMatch") and frame % 60 == 50 then
		if frame % 120 == 50 then find("Play").Activated:Fire() else workspace.Lobby.Pad3.Touched:Fire(me.Character.Torso) end
	end
	if frame == 4000 then find("Leave").Activated:Fire(); assert(not me:GetAttribute("InMatch")) end
	if frame % 300 == 10 then spinButton.Activated:Fire(); spun[me:GetAttribute("Style")] = true end
	if frame % 300 == 200 then spinButton.Activated:Fire() end
	if frame == 900 then picture("match") end
	if not sayPicture and frame > 900 and string.find(find("Caption"):GetChildren()[2].Text, "Kim") then sayPicture = true; picture("say") end
	if me:GetAttribute("InMatch") then
		local mine = workspace.PuckState.Carrier.Value == me.Character
		labels[find("Check").Text] = true
		if mine and not dribblePicture and frame > 900 then dribblePicture = true; picture("dribble") end
	end
	if frame == 1500 then find("Swap").Activated:Fire() end
end
local stats = me.leaderstats
print("simulated", math.floor(now), "s  score", state:GetAttribute("Red"), state:GetAttribute("Blue"), " my goals", stats.Goals.Value, "wins", stats.Wins.Value, " bots", #workspace.Bots:GetChildren(), "max", maxBots)
for i, at in voiceCalls do -- Roblox's limit for one player alone: 7 in any minute
	assert(not voiceCalls[i + 7] or voiceCalls[i + 7] - at > 60, "too many voice requests")
end
print("voice requests", #voiceCalls); for i, s in spoken do if i <= 30 then print(s) end end
assert(#spoken > 5)
print("F button", labels); print("events", seen); print("messages", messages); print("styles", spun)
for _, o in workspace.Lobby.TopScorers:GetDescendants() do if o.Name == "Row1" and o:IsA("TextLabel") then assert(string.find(o.Text, "Kim")) end end
players.PlayerRemoving:Fire(me)
print("lobby returns", loads, "boards", workspace.Arena:FindFirstChild("ScoreTime", true).Sign.Time.Text); print("saved", puts); print("bots after leaving", #workspace.Bots:GetChildren())
local bad = 0
for e in errors do bad += 1; if bad <= 6 then print("ERROR", e) end end
print("errors", bad)
process.exit(if bad > 0 then 1 else 0)
