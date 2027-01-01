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
local Icons = ReplicatedStorage:WaitForChild("Icons")
local ui = HUD.build(gui, Config, Icons)
gui.Parent = player:WaitForChild("PlayerGui")

local function resize()
	local v = camera.ViewportSize
	for _, s in ui.scales do
		s.Scale = math.clamp(math.min(v.Y / 1080, v.X / 1920), 0.34, 2)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

local function myDir()
	return if player:GetAttribute("Team") == 2 then -1 else 1
end
local function playing()
	return player:GetAttribute("InMatch") == true
end
local function myRoot()
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- ---------------------------------------------------------------- sounds and effects
local function sound(id, volume, pitch)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = if id:find("://") then id else "rbxasset://sounds/" .. id, volume, pitch or 1
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 6)
end
-- plays your own sound from Config.SOUNDS; returns false if there is none yet
local function own(name, volume, pitch)
	local id = Config.SOUNDS[name]
	if not id or id == 0 then
		return false
	end
	sound("rbxassetid://" .. id, volume, pitch)
	return true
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

-- the crowd jumps when somebody scores
local fans = {}
task.spawn(function()
	for _, fan in workspace:WaitForChild("Crowd"):GetChildren() do
		table.insert(fans, { model = fan, at = fan:GetPivot(), speed = 7 + math.random() * 5 })
	end
end)
local cheering = 0
local function cheer()
	cheering = os.clock() + 2.8
	while os.clock() < cheering do
		for _, f in fans do
			f.model:PivotTo(f.at + Vector3.new(0, math.abs(math.sin(os.clock() * f.speed)) * 1.1, 0))
		end
		task.wait()
	end
	for _, f in fans do
		f.model:PivotTo(f.at)
	end
end

-- ---------------------------------------------------------------- the commentator
local voiceOn = true
local lineNumber = 0
local speaker = Instance.new("AudioDeviceOutput")
speaker.Name = "CommentatorSpeaker"
speaker.Parent = game:GetService("SoundService")
local talking = nil

local function hush()
	if talking then
		talking:Destroy() -- takes its Wire with it
		talking = nil
	end
end
local function speak(words, big)
	lineNumber += 1
	local mine = lineNumber
	ui.caption.Text = words
	task.delay(math.max(3.5, #words * 0.075), function()
		if lineNumber == mine then
			ui.caption.Text = ""
		end
	end)
	if not voiceOn then
		return
	end
	local asked = os.clock()
	local t = Instance.new("AudioTextToSpeech") -- a new one each time: using one again can stop working
	t.Text, t.VoiceId = words, Config.VOICE
	t.AutoLocalize = false
	t.Pitch = Config.VOICE_PITCH + (if big then Config.VOICE_SHOUT else 0)
	t.Speed = if big then 1.2 else 1.12
	t.Volume = if big then 1.6 else 1.1
	t.Parent = speaker.Parent
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = t, speaker
	wire.Parent = t
	Debris:AddItem(t, 40)
	local ok, status = pcall(t.LoadAsync, t) -- Roblox makes the voice now
	if not ok or status ~= Enum.AssetFetchStatus.Success then
		t:Destroy()
		return -- the words are still on the screen
	end
	-- too late: something newer was said, or the play is over
	if lineNumber ~= mine or not voiceOn or not playing() or os.clock() - asked > (if big then 6 else 3) then
		t:Destroy()
		return
	end
	hush()
	talking = t
	t:Play()
end
ui.voice.Activated:Connect(function()
	voiceOn = not voiceOn
	ui.voice.Text = if voiceOn then "VOICE: ON" else "VOICE: OFF"
	if not voiceOn then
		hush()
	end
end)
player:GetAttributeChangedSignal("InMatch"):Connect(function()
	if not playing() then
		lineNumber += 1
		ui.caption.Text = ""
		hush()
	end
end)

local notice = 0
local checkReady, dribbleReady = 0, 0
local shake = 0
Remotes.Fx.OnClientEvent:Connect(function(name, at, extra, team, model)
	if name == "Impulse" then
		task.spawn(push, at)
	elseif name == "Say" then
		task.spawn(speak, at, extra)
	elseif name == "Notice" then
		ui.playInfo.Text = at
		notice = os.clock() + 3
	elseif not playing() then
		if name == "Goal" and os.clock() > cheering then
			cheer()
		end
	elseif name == "Shot" or name == "OneTimer" then
		if not own("shot", 0.7, if name == "OneTimer" then 1.15 else 1) then
			sound("swordslash.wav", 0.6, if name == "OneTimer" then 1.3 else 0.9)
		end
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
		if model == player.Character then
			checkReady = os.clock() + Config.CHECK_WAIT
		end
	elseif name == "Dribble" then
		sound("swordslash.wav", 0.35, 2)
		ball(at + Vector3.yAxis, Color3.fromRGB(215, 240, 255), 2, 8, 0.3)
		if model == player.Character then
			dribbleReady = os.clock() + Config.DRIBBLE_WAIT
		end
	elseif name == "Fooled" then
		ball(at + Vector3.yAxis * 3, HUD.GOLD, 3, 13, 0.45)
	elseif name == "Hit" then
		own("check", 0.7)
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
		if os.clock() > cheering then
			task.spawn(cheer)
		end
		local color = if team == 1 then HUD.RED else HUD.BLUE
		local clapping = own("goal", 0.6)
		for i = 1, 8 do
			task.delay(i * 0.15, function()
				ball(at + Vector3.new(math.random(-12, 12), math.random(6, 22), math.random(-18, 18)), color, 1, 14, 0.7)
				if not clapping and i <= 3 then -- three quiet notes
					sound("electronicpingshort.wav", 0.15, 0.6 + i * 0.15)
				end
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
	if playing() and not charging and not ui.menu.Visible and not ui.nameMenu.Visible then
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
		if playing() and not ui.menu.Visible and not ui.nameMenu.Visible then
			Remotes.Action:FireServer(what)
		end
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
		if not playing() then
			glide = Vector3.zero
			return
		end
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
	ring.Transparency = if playing() then 0.5 else 1
	if not playing() then
		if camera.CameraType == Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
		end
		return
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
	-- the F button changes when you get the puck, and fades while you wait
	local mine = carrier ~= nil and carrier == player.Character
	ui.check.Text = if mine then "DRIBBLE" else "CHECK"
	ui.check.TextSize = if mine then 29 else 33
	ui.checkRing.Color = if mine then HUD.GOLD else HUD.RED
	local resting = os.clock() < (if mine then dribbleReady else checkReady)
	ui.check.BackgroundTransparency = if resting then 0.5 else 0
	ui.check.TextTransparency = if resting then 0.5 else 0
	local wait = (player:GetAttribute("PowerReadyAt") or 0) - workspace:GetServerTimeNow()
	ui.cool.Text = if wait > 0 then `{math.ceil(wait)}s` else "READY"
	ui.cool.TextColor3 = if wait > 0 then HUD.RED else Color3.fromRGB(36, 140, 84)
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
				local wide = 0.13 * k -- push out to the sides like a real skater
				r.Transform, l.Transform = CFrame.Angles(s, 0, wide), CFrame.Angles(-s, 0, -wide)
				local hips = root:FindFirstChild("RootJoint")
				if hips then
					hips.Transform = CFrame.Angles(-0.12 - 0.2 * k, 0, 0.05 * k * math.sin(now * 9))
				end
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
	local on = playing()
	ui.message.Text = if on then State:GetAttribute("Message") or "" else ""
	ui.sub.Text = if on then State:GetAttribute("Sub") or "" else ""
	for _, g in ui.match do
		g.Visible = on
	end
	ui.lobby.Visible, ui.nameGroup.Visible = not on, not on
	if os.clock() > notice then
		local phase, waiting = State:GetAttribute("Phase"), State:GetAttribute("Waiting") or 0
		ui.playInfo.Text = if waiting > 0 then `Match starts in {waiting}. Jump in!`
			elseif phase == "Playing" then `Match going on: {ui.red.Text} - {ui.blue.Text}. Jump in!`
			else "3 vs 3. Bots fill the empty places."
	end
end
State.AttributeChanged:Connect(refresh)
player:GetAttributeChangedSignal("InMatch"):Connect(refresh)
refresh()
ui.play.Activated:Connect(function()
	Remotes.Action:FireServer("Play")
end)
ui.leave.Activated:Connect(function()
	Remotes.Action:FireServer("Leave")
end)

-- buttons sink when you press them
for _, b in ui.buttons do
	local rest = b.Position
	local down = rest + UDim2.fromOffset(0, 9)
	b.InputBegan:Connect(function(input)
		if isPress(input) then
			b.Position = down
		end
	end)
	b.InputEnded:Connect(function()
		b.Position = rest
	end)
end

local function showStyle()
	local id = player:GetAttribute("Style") or "Flash"
	local s = Config.STYLES[id]
	ui.style.Text, ui.info.Text = string.upper(s.name), s.info
	ui.powerArt.BackgroundColor3 = POWER_COLORS[id]
	ui.powerIcon:ClearAllChildren()
	HUD.icon(ui.powerIcon, Icons, id, 2, 2, 80)
end

-- ---------------------------------------------------------------- style draft
local PITCH = HUD.PITCH
local profile = nil
local spinning = false
local sure = false

local function stripAt(index, nudge)
	return UDim2.fromOffset(960 - index * PITCH + (nudge or 0), 460)
end
local function deal(ids) -- lay cards out on the strip
	ui.strip:ClearAllChildren()
	local cards = {}
	for i, id in ids do
		cards[i] = HUD.card(ui.strip, Config, Icons, id, i * PITCH, 0)
	end
	return cards
end
local function grow(card, size)
	TweenService:Create(card:FindFirstChildOfClass("UIScale"), TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = size }):Play()
	card.ZIndex = 5
end
local function randomStyle() -- the cards flying past use the real chances
	local left = math.random() * 100
	for i, r in Config.RARITIES do
		left -= r.chance
		if left < 0 or i == #Config.RARITIES then
			local pool = {}
			for _, id in Config.STYLE_ORDER do
				if Config.STYLES[id].rarity == i then
					table.insert(pool, id)
				end
			end
			return pool[math.random(#pool)]
		end
	end
	return "Flash"
end

local function showProfile()
	if not profile then
		return
	end
	ui.badge.Text, ui.spins.Text = tostring(profile.spins), tostring(profile.spins)
	ui.spin.Text = if sure then "REPLACE IT?" elseif profile.spins < 1 then "NO SPINS" else "SPIN"
	ui.spin.TextSize = if sure then 76 else 104
	ui.pity.Text = `Legendary or better within {Config.PITY - profile.pity} spins`
	ui.pityBar.Size = UDim2.fromScale(math.clamp(profile.pity / (Config.PITY - 1), 0.045, 1), 1)
	ui.lockerIcon:ClearAllChildren()
	if profile.stored then
		ui.stored.Text = string.upper(Config.STYLES[profile.stored].name)
		ui.lockerArt.BackgroundColor3 = POWER_COLORS[profile.stored]
		HUD.icon(ui.lockerIcon, Icons, profile.stored, 3, 3, 160)
	else
		ui.stored.Text = "EMPTY"
		ui.lockerArt.BackgroundColor3 = Color3.fromRGB(222, 212, 190)
	end
end
local function showCurrent() -- your style in the middle, the others around it
	local order, mine = {}, 1
	for i, id in Config.STYLE_ORDER do
		if id == profile.style then
			mine = i
		end
	end
	for i = -4, 4 do
		table.insert(order, Config.STYLE_ORDER[(mine + i - 1) % #Config.STYLE_ORDER + 1])
	end
	local cards = deal(order)
	ui.strip.Position = stripAt(5)
	grow(cards[5], 1.18)
end

-- ---------------------------------------------------------------- pick a name
local NAME_TIP = "Keep your real full name secret. Pick a cool player name!"
local nameAsked, nameBusy = false, false
local function openName()
	nameAsked = true
	ui.nameInfo.Text, ui.nameInfo.TextColor3 = NAME_TIP, HUD.INK
	ui.nameBox.Text = profile and profile.name or ""
	ui.nameMenu.Visible = true
end
ui.openName.Activated:Connect(openName)
ui.nameSkip.Activated:Connect(function()
	ui.nameMenu.Visible = false
end)
ui.nameOk.Activated:Connect(function()
	if nameBusy then
		return
	end
	nameBusy = true
	ui.nameInfo.Text, ui.nameInfo.TextColor3 = "Checking...", HUD.INK
	local ok, answer = pcall(Remotes.Menu.InvokeServer, Remotes.Menu, "Name", ui.nameBox.Text)
	nameBusy = false
	if ok and answer and answer.name then
		if profile then
			profile.name = answer.name
		end
		ui.nameMenu.Visible = false
	else
		ui.nameInfo.Text = ok and answer and answer.problem or "Something went wrong. Try again!"
		ui.nameInfo.TextColor3 = HUD.RED
	end
end)

Remotes.Profile.OnClientEvent:Connect(function(data)
	profile = data
	if not data.name and not nameAsked then
		openName()
	end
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

local function openMenu()
	if profile and not ui.menu.Visible then
		ui.menu.Visible = true
		charging = nil
		if not spinning then
			sure = false
			ui.headline.Text = ""
			showProfile()
			showCurrent()
		end
	end
end
ui.open.Activated:Connect(openMenu)
ui.close.Activated:Connect(function()
	ui.menu.Visible = false
end)
task.spawn(function()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("StyleMachine"):WaitForChild("PromptSpot")
	spot:WaitForChild("SpinPrompt").Triggered:Connect(openMenu)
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
	ui.headline.Text = ""
	local result = Remotes.Menu:InvokeServer("Spin")
	if result then
		result.name = profile.name
		profile = result
		ui.spin.Text, ui.spin.TextSize = "...", 104
		ui.badge.Text, ui.spins.Text = tostring(result.spins), tostring(result.spins)
		local ids = {}
		for i = 1, 36 do
			ids[i] = randomStyle()
		end
		ids[32] = result.style
		local cards = deal(ids)
		ui.strip.Position = stripAt(4)
		local stop = math.random(-70, 70)
		TweenService:Create(ui.strip, TweenInfo.new(4.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = stripAt(32, stop) }):Play()
		local started, seen = os.clock(), 4
		while os.clock() - started < 4.75 do
			local now = math.floor((960 - ui.strip.Position.X.Offset) / PITCH + 0.5)
			if now ~= seen then
				seen = now
				sound("electronicpingshort.wav", 0.12, 1.5)
			end
			task.wait()
		end
		TweenService:Create(ui.strip, TweenInfo.new(0.25), { Position = stripAt(32) }):Play()
		task.wait(0.3)
		ui.strip.Position = stripAt(32)
		grow(cards[32], 1.3)
		local s = Config.STYLES[result.style]
		ui.headline.Text = string.upper(Config.RARITIES[s.rarity].name) .. "!"
		ui.headline.TextColor3 = if s.rarity == 1 then HUD.CREAM else POWER_COLORS[result.style]
		if not own("reveal", 0.8) then
			sound("unsheath.wav", 0.6, 1)
		end
		if s.rarity >= 4 then
			for i = 1, 5 do
				sound("electronicpingshort.wav", 0.4, 0.8 + i * 0.2)
				task.wait(0.1)
			end
		end
	end
	spinning = false
	showProfile()
	showStyle()
end)
ui.swap.Activated:Connect(function()
	if not spinning and profile then
		sure = false
		local result = Remotes.Menu:InvokeServer("Swap")
		if result then
			result.name = profile.name
			profile = result
			ui.headline.Text = ""
			showProfile()
			showCurrent()
		end
	end
end)
Remotes.Action:FireServer("Ready")
