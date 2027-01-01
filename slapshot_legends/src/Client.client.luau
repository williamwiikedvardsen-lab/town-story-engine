-- Runs on each player's own device: camera, controls, the puck you see, effects and menus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HUD = require(Shared:WaitForChild("HUD"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local State = ReplicatedStorage:WaitForChild("State")
local PuckState = workspace:WaitForChild("PuckState")
local Carrier = PuckState:WaitForChild("Carrier")
local Bots = workspace:WaitForChild("Bots")
local camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "SlapshotHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ui = HUD.build(gui, Config)
gui.Parent = player:WaitForChild("PlayerGui")

local function resize()
	local v = camera.ViewportSize
	for _, s in ui.scales do
		s.Scale = math.clamp(math.min(v.Y / 1080, v.X / 1500), 0.4, 1.6)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

local function myDir()
	return if player:GetAttribute("Team") == 2 then -1 else 1
end
local function myRoot()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- ---------------------------------------------------------------- sounds and effects
local function sound(id, volume, pitch)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = "rbxasset://sounds/" .. id, volume, pitch or 1
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 3)
end

local function ball(at, color, from, to, seconds, material)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material = material or Enum.Material.Neon
	p.Color, p.Transparency = color, 0.35
	p.Size = Vector3.one * from
	p.Position = at
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Size = Vector3.one * to, Transparency = 1 }):Play()
	Debris:AddItem(p, seconds)
end

local POWER_COLORS = {}
for id, s in Config.STYLES do
	POWER_COLORS[id] = HUD.rgb(Config.RARITIES[s.rarity].color)
end

local function push(v)
	local root = myRoot()
	for i = 1, 10 do
		if not root or not root.Parent then
			return
		end
		local k = 1 - i / 11
		root.AssemblyLinearVelocity = Vector3.new(v.X * k, root.AssemblyLinearVelocity.Y, v.Z * k)
		RunService.Heartbeat:Wait()
	end
end

local function steady(character)
	local humanoid = character:WaitForChild("Humanoid")
	-- a hard hit should slide you, not make you fall over
	for _, s in { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll } do
		humanoid:SetStateEnabled(s, false)
	end
end
player.CharacterAdded:Connect(steady)
if player.Character then
	task.spawn(steady, player.Character)
end

local shake = 0
Remotes.Fx.OnClientEvent:Connect(function(name, at, extra, team, model)
	if name == "Impulse" then
		push(at)
	elseif name == "Shot" or name == "OneTimer" then
		sound("swordslash.wav", 0.6, if name == "OneTimer" then 1.3 else 0.9)
		if extra then
			ball(at + Vector3.yAxis * 2, Color3.fromRGB(255, 140, 30), 3, 16, 0.4)
		end
		if model == player.Character then
			shake = 0.5
		end
	elseif name == "Pass" then
		sound("swordslash.wav", 0.3, 1.5)
	elseif name == "Check" then
		sound("swordlunge.wav", 0.4, 1)
	elseif name == "Hit" then
		ball(at + Vector3.yAxis * 3, Color3.new(1, 1, 1), 2, 9, 0.35)
		if model == player.Character then
			shake = 1
		end
	elseif name == "Save" then
		ball(at + Vector3.yAxis * 2, Color3.fromRGB(120, 255, 160), 2, 10, 0.4)
	elseif name == "Bounce" or name == "Post" then
		sound("electronicpingshort.wav", 0.2, if name == "Post" then 1.6 else 0.6)
	elseif name == "Goal" then
		shake = 1.5
		local color = if team == 1 then HUD.RED else HUD.BLUE
		for i = 1, 8 do
			task.delay(i * 0.15, function()
				ball(at + Vector3.new(math.random(-12, 12), math.random(6, 22), math.random(-18, 18)), color, 1, 14, 0.7)
				sound("electronicpingshort.wav", 0.5, 0.6 + i * 0.12)
			end)
		end
	elseif name == "Power" then
		sound("unsheath.wav", 0.5, 1)
		if extra == "BlackHole" then
			ball(at + Vector3.yAxis * 3, Color3.new(0, 0, 0), 14, 8, 3, Enum.Material.SmoothPlastic)
			ball(at + Vector3.yAxis * 3, POWER_COLORS.BlackHole, 50, 6, 3)
		else
			ball(at + Vector3.yAxis * 2, POWER_COLORS[extra], 3, if extra == "TimeKeeper" then 70 elseif extra == "Cyclone" then 30 else 14, 0.6)
		end
	end
end)

-- ---------------------------------------------------------------- the puck you see
local puck = workspace:WaitForChild("Puck")
local trail = puck:WaitForChild("Trail")
local fire = puck:WaitForChild("Fire")
local base, velocity, stamp = Vector3.new(0, 0.5, 0), Vector3.zero, os.clock()
PuckState:GetAttributeChangedSignal("P"):Connect(function()
	base, stamp = PuckState:GetAttribute("P"), os.clock()
end)
PuckState:GetAttributeChangedSignal("V"):Connect(function()
	velocity = PuckState:GetAttribute("V")
end)

-- ring under your own player
local ring = Instance.new("Part")
ring.Shape = Enum.PartType.Cylinder
ring.Size = Vector3.new(0.1, 6, 6)
ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CastShadow = true, false, false, false
ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 220, 60), 0.5
ring.Parent = workspace

-- ---------------------------------------------------------------- controls
local charging = nil
local usingMouse = true
UserInputService.LastInputTypeChanged:Connect(function(t)
	usingMouse = t ~= Enum.UserInputType.Touch and not t.Name:find("Gamepad")
end)

local function aim()
	local root = myRoot()
	if not root then
		return 0, 0
	end
	if usingMouse then
		local m = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(m.X, m.Y)
		if ray.Direction.Y < -0.01 then
			local hit = ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y)
			return hit.X - puck.Position.X, hit.Z - puck.Position.Z
		end
	end
	-- touch and gamepad: shoot where you face, and help a little toward the goal
	local look = root.CFrame.LookVector
	local goal = Vector3.new(myDir() * Config.GOAL_X, 0, 0) - Vector3.new(root.Position.X, 0, root.Position.Z)
	if goal.Magnitude > 1 and look:Dot(goal.Unit) > 0.8 then
		local t = goal.X / (if math.abs(look.X) < 0.1 then 0.1 * myDir() else look.X)
		local z = math.clamp(root.Position.Z + look.Z * t, -5.5, 5.5)
		return myDir() * Config.GOAL_X - puck.Position.X, z - puck.Position.Z
	end
	return look.X, look.Z
end

local function chargeStart()
	if not charging and not ui.menu.Visible then
		charging = os.clock()
		Remotes.Action:FireServer("Charge")
	end
end
local function chargeEnd()
	if charging then
		charging = nil
		local x, z = aim()
		Remotes.Action:FireServer("Shoot", x, z)
	end
end
local function act(what)
	return function()
		Remotes.Action:FireServer(what)
	end
end

local keys = {
	[Enum.KeyCode.E] = act("Pass"), [Enum.KeyCode.F] = act("Check"), [Enum.KeyCode.Q] = act("Power"),
	[Enum.KeyCode.ButtonX] = act("Pass"), [Enum.KeyCode.ButtonB] = act("Check"), [Enum.KeyCode.ButtonY] = act("Power"),
}
UserInputService.InputBegan:Connect(function(input, used)
	if used then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		chargeStart()
	elseif keys[input.KeyCode] then
		keys[input.KeyCode]()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		chargeEnd()
	end
end)
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
ui.shoot.InputBegan:Connect(function(input)
	if isPress(input) then
		chargeStart()
	end
end)
ui.shoot.InputEnded:Connect(function(input)
	if isPress(input) then
		chargeEnd()
	end
end)
ui.pass.Activated:Connect(act("Pass"))
ui.check.Activated:Connect(act("Check"))
ui.power.Activated:Connect(act("Power"))

-- gliding on ice: your direction changes softly
local glide = Vector3.zero
task.spawn(function()
	local ok, controls = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if not ok then
		warn("Gliding is off:", controls)
		return
	end
	RunService:BindToRenderStep("Glide", Enum.RenderPriority.Input.Value + 1, function(dt)
		local m = controls:GetMoveVector()
		local d = myDir()
		local want = Vector3.new(-m.Z * d, 0, m.X * d)
		if want.Magnitude > 1 then
			want = want.Unit
		end
		glide = glide:Lerp(want, 1 - math.exp(-5 * dt))
		if glide.Magnitude < 0.03 then
			glide = Vector3.zero
		end
		player:Move(glide, false)
	end)
end)

-- ---------------------------------------------------------------- camera, puck and bars
local look = Vector3.zero
RunService:BindToRenderStep("SlapshotCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local root = myRoot()
	local target
	local carrier = Carrier.Value
	local hand = carrier and carrier:FindFirstChild("HumanoidRootPart")
	if hand then
		target = (hand.CFrame * CFrame.new(2.2, 0, -3.2)).Position
		-- same rule as the server: you cannot carry the puck over the goal line
		if math.abs(target.Z) < Config.GOAL_HALF + 1.5 and math.abs(hand.Position.X) < Config.GOAL_X + 2 then
			target = Vector3.new(math.clamp(target.X, 1 - Config.GOAL_X, Config.GOAL_X - 1), 0, target.Z)
		end
		target = Vector3.new(target.X, 0.5, target.Z)
	else
		target = base + velocity * math.min(os.clock() - stamp, 0.12)
	end
	local far = (target - puck.Position).Magnitude > 40
	puck.Position = if far then target else puck.Position:Lerp(target, 1 - math.exp(-28 * dt))
	local speed = if hand then 0 else velocity.Magnitude
	trail.Enabled = speed > 50 and not far
	fire.Enabled = speed > Config.BURN_SPEED

	if root then
		ring.CFrame = CFrame.new(root.Position.X, 0.08, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
		look = if look == Vector3.zero or (look - root.Position).Magnitude > 60 then root.Position else look:Lerp(root.Position, 1 - math.exp(-9 * dt))
	end
	local d = myDir()
	local focus = Vector3.new(look.X, 0, look.Z)
	shake *= math.exp(-6 * dt)
	local wobble = Vector3.new(0, math.random() - 0.5, math.random() - 0.5) * shake
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 65
	camera.CFrame = CFrame.lookAt(focus + Vector3.new(-d * 25, 20, -focus.Z * 0.12) + wobble, focus + Vector3.new(d * 14, 0, -focus.Z * 0.12))

	local c = if charging then math.clamp((os.clock() - charging) / Config.CHARGE_TIME, 0, 1) else 0
	ui.charge.Size = UDim2.fromScale(c, 1)
	ui.chargeBar.Visible = c > 0
	local wait = (player:GetAttribute("PowerReadyAt") or 0) - workspace:GetServerTimeNow()
	ui.cool.Text = if wait > 0 then `{math.ceil(wait)}s` else "READY"
	ui.cool.TextColor3 = if wait > 0 then Color3.fromRGB(255, 120, 120) else Color3.fromRGB(110, 255, 140)
end)

-- bots swing their legs when they skate
RunService.Stepped:Connect(function(now)
	for _, bot in Bots:GetChildren() do
		local root, torso = bot:FindFirstChild("HumanoidRootPart"), bot:FindFirstChild("Torso")
		if root and torso then
			local v = root.AssemblyLinearVelocity
			local k = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 30, 0, 1)
			local s = math.sin(now * 9) * 0.7 * k
			local r, l = torso:FindFirstChild("Right Hip"), torso:FindFirstChild("Left Hip")
			if r and l then
				r.Transform, l.Transform = CFrame.Angles(s, 0, 0), CFrame.Angles(-s, 0, 0)
			end
		end
	end
end)

-- see-through Phantoms
local function watchGhost(model)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("Ghost"):Connect(function()
		local t = if model:GetAttribute("Ghost") then 0.6 else 0
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = t
			end
		end
	end)
end
for _, m in Bots:GetChildren() do
	watchGhost(m)
end
Bots.ChildAdded:Connect(watchGhost)
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchGhost)
	if p.Character then
		watchGhost(p.Character)
	end
end
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

-- ---------------------------------------------------------------- score and messages
local function refresh()
	local t = State:GetAttribute("Time") or 0
	ui.red.Text, ui.blue.Text = tostring(State:GetAttribute("Red") or 0), tostring(State:GetAttribute("Blue") or 0)
	ui.time.Text = string.format("%d:%02d", t // 60, t % 60)
	ui.message.Text, ui.sub.Text = State:GetAttribute("Message") or "", State:GetAttribute("Sub") or ""
end
State.AttributeChanged:Connect(refresh)
refresh()

local function showStyle()
	local id = player:GetAttribute("Style") or "Flash"
	local s = Config.STYLES[id]
	ui.style.Text, ui.info.Text = string.upper(s.name), s.info
	ui.style.TextColor3, ui.cardStroke.Color = POWER_COLORS[id], POWER_COLORS[id]
end

-- ---------------------------------------------------------------- spin menu
local profile = nil
local spinning = false
local sure = false
local function showReel(id)
	local s = Config.STYLES[id]
	ui.reel.Text, ui.reelInfo.Text = string.upper(s.name), s.info
	ui.reelRarity.Text = string.upper(Config.RARITIES[s.rarity].name)
	ui.reel.TextColor3, ui.reelRarity.TextColor3, ui.reelStroke.Color = POWER_COLORS[id], POWER_COLORS[id], POWER_COLORS[id]
end
local function showProfile()
	if profile then
		ui.badge.Text = tostring(profile.spins)
		ui.spin.Text = if sure then "LOSE IT? CLICK AGAIN" else `SPIN ({profile.spins})`
		ui.pity.Text = `Legendary or better guaranteed in {Config.PITY - profile.pity} spins`
		ui.stored.Text = if profile.stored then string.upper(Config.STYLES[profile.stored].name) else "EMPTY"
		showReel(profile.style)
	end
end
Remotes.Profile.OnClientEvent:Connect(function(data)
	profile = data
	if not spinning then
		showProfile()
	end
end)
player:GetAttributeChangedSignal("Style"):Connect(function()
	if not spinning then
		showStyle()
	end
end)
showStyle()

ui.open.Activated:Connect(function()
	ui.menu.Visible = not ui.menu.Visible
	sure = false
	if not spinning then
		showProfile()
	end
end)
ui.close.Activated:Connect(function()
	ui.menu.Visible = false
end)
ui.spin.Activated:Connect(function()
	if spinning or not profile or profile.spins < 1 then
		return
	end
	if Config.STYLES[profile.style].rarity >= 3 and not sure then
		sure = true -- do not throw away a good style by accident
		showProfile()
		return
	end
	sure = false
	spinning = true
	local result = Remotes.Menu:InvokeServer("Spin")
	if result then
		ui.spin.Text = "SPINNING..."
		for i = 1, 20 do
			showReel(Config.STYLE_ORDER[math.random(#Config.STYLE_ORDER)])
			sound("electronicpingshort.wav", 0.15, 1 + i * 0.04)
			task.wait(0.03 + (i / 20) ^ 3 * 0.25)
		end
		profile = result
		sound("unsheath.wav", 0.6, 1)
	end
	spinning = false
	showProfile()
	showStyle()
end)
ui.swap.Activated:Connect(function()
	if not spinning then
		sure = false
		local result = Remotes.Menu:InvokeServer("Swap")
		if result then
			profile = result
			showProfile()
		end
	end
end)
Remotes.Action:FireServer("Ready")
