-- Everything that happens on the player's own computer: models, camera, flashlight, running, hiding and the slide.

local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Ride = require(Shared.Ride)
local Shop = require(Shared.Shop)
local Screen = require(script.Parent.Screen)
local Meshes = require(script.Parent.Meshes)
local Mood = require(script.Parent.Mood)
local Duck = require(script.Parent.Duck)
local Croc = require(script.Parent.Croc)
local Bay = require(script.Parent.Bay)
local River = require(script.Parent.River)
local Flock = require(script.Parent.Flock)
local Guard = require(script.Parent.Guard)
local Cellar = require(script.Parent.Cellar)
local Ending = require(script.Parent.Ending)
local Lobby = require(script.Parent.Lobby)
local Pictures = require(script.Parent.Pictures)
local Wear = require(script.Parent.Wear)

local me = Players.LocalPlayer
local solids = workspace:WaitForChild("Solids")
local models = ReplicatedStorage:WaitForChild("Models")
pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)

-- ---------- build the park ----------
Screen.loading(0)
local began = os.clock()
local shown, why = pcall(function()
	Screen.art(Pictures.load("Title"))
end)
if not shown then -- without the picture the game still works
	warn("Soggy's Splash Park: no title picture: " .. tostring(why))
end
while not workspace:GetAttribute("Place") do
	task.wait()
end
if workspace:GetAttribute("Place") == "Lobby" then
	Lobby.run()
	began = os.clock()
end
local meshes, problem = Meshes.load(models, Screen.loading, function(data)
	return not data:GetAttribute("Lobby")
end)
local park = Instance.new("Folder")
park.Name = "ParkLooks"
for _, data in models:GetChildren() do
	local mesh = meshes[data.Name]
	if mesh and data:GetAttribute("Clear") then -- water
		mesh.Transparency, mesh.Reflectance = data:GetAttribute("Clear"), 0.12
	end
	local special = false -- these are put in their places by other code
	for _, name in { "Who", "Copies", "Held", "Moves", "Ending" } do
		special = special or data:GetAttribute(name) ~= nil
	end
	if mesh and not special then
		mesh.CFrame = CFrame.new(data:GetAttribute("Center"))
		mesh.Parent = park
	end
end
local bulbs, words = {}, { SignTop = meshes.SignTop, SignBottom = meshes.SignBottom, HutLamp = meshes.HutLamp, ExitGlow = meshes.ExitWords }
local glows, tubes = 0, 0
for _, place in Layout.places do
	local mesh = meshes[place.name]
	if mesh then
		local copy = mesh:Clone()
		copy.CFrame = CFrame.new(place.at[1], place.at[2], place.at[3]) * CFrame.Angles(0, math.rad(place.turn), 0) * CFrame.new(models[place.name]:GetAttribute("Center"))
		copy.Parent = park
		if place.name == "LampBulb" then
			table.insert(bulbs, copy)
		elseif place.name == "IceLamp" then
			glows += 1
			local c = Layout.glows[glows].color
			copy.Color = Color3.fromRGB(c[1], c[2], c[3])
			words["Glow" .. glows] = copy
		elseif place.name == "CellarTube" then
			tubes += 1
			local c = Layout.cellar.lights[tubes].color
			copy.Color = Color3.fromRGB(c[1], c[2], c[3])
			words["Cellar" .. tubes] = copy
		elseif models[place.name]:GetAttribute("Floats") then
			table.insert(Bay.floats, { part = copy, at = Vector3.new(place.at[1], place.at[2], place.at[3]), turn = math.rad(place.turn), center = CFrame.new(models[place.name]:GetAttribute("Center")) })
		end
	end
end
local hung, trouble = pcall(Pictures.hang, park)
if not hung then
	warn("Soggy's Splash Park: no posters: " .. tostring(trouble))
end
park.Parent = workspace
Duck.start(meshes)
Croc.start(meshes)
Bay.start(meshes, park)
Ending.start(meshes, park)
River.start(meshes, park)
Flock.start(meshes)
Guard.start(meshes)
Cellar.start(meshes, park)
Mood.start(bulbs, words)
Wear.start(meshes, park)

-- ---------- me ----------
local function body()
	local character = me.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid, character
	end
	return nil
end

-- ---------- flashlight ----------
-- Everyone's flashlight gets its 3D model. Mine also shines exactly where I look.
local torchOn = true
local beam = Instance.new("Part")
beam.Name, beam.Size, beam.Transparency, beam.Anchored = "MyBeam", Vector3.one * 0.2, 1, true
beam.CanCollide, beam.CanQuery, beam.CanTouch = false, false, false
local function spot(angle, range, bright, shadows)
	local light = Instance.new("SpotLight")
	light.Face, light.Angle, light.Range, light.Brightness = Enum.NormalId.Front, angle, range, bright
	light.Color, light.Shadows = Color3.fromRGB(255, 244, 222), shadows
	light.Parent = beam
	return light
end
local strong, wide = spot(42, 60, 7, true), spot(95, 26, 1.1, false)
-- Which flashlight did I buy? (Roblox lights reach 60 studs at most, so a stronger one is brighter and wider.)
local shine = 1
local function pickLight()
	local kind = Shop.worn(me, "Light")
	shine = kind.bright
	strong.Color, wide.Color = kind.color, kind.color
	strong.Range, strong.Angle = math.min(60, 60 * kind.range), if kind.range > 1 then 54 else 42
	wide.Range = 26 * kind.range
end
pickLight()
me:GetAttributeChangedSignal("Light"):Connect(pickLight)
local glow = Instance.new("PointLight") -- so you can see the walls of the slide
glow.Color, glow.Range, glow.Brightness, glow.Enabled = Color3.fromRGB(190, 225, 215), 22, 1.1, false
glow.Parent = beam
beam.Parent = workspace

local dressed = {}
local function dress(tool)
	if dressed[tool] then
		return
	end
	dressed[tool] = true
	local handle = tool:WaitForChild("Handle")
	for _, name in { "Torch", "TorchLens" } do
		if meshes[name] then
			local copy = meshes[name]:Clone()
			copy.Anchored, copy.Massless, copy.CastShadow = false, true, false
			copy.CFrame = handle.CFrame * CFrame.new(models[name]:GetAttribute("Center"))
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = handle, copy
			weld.Parent = copy
			copy.Parent = tool
		end
	end
	tool.Destroying:Connect(function()
		dressed[tool] = nil
	end)
end

local function toggle(_, input)
	if input == Enum.UserInputState.Begin then
		torchOn = not torchOn
		Mood.play("Click", if torchOn then 1 else 0.8)
		Remotes.Torch:FireServer(torchOn)
	end
	return Enum.ContextActionResult.Sink
end

-- ---------- running ----------
local wantsRun, breath, tired = false, 1, false
local function run(_, input)
	wantsRun = input == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Pass
end
ContextActionService:BindAction("Run", run, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:BindAction("Light", toggle, true, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
ContextActionService:SetTitle("Run", "Run")
ContextActionService:SetTitle("Light", "Light")
ContextActionService:SetPosition("Run", UDim2.new(1, -170, 1, -90))
ContextActionService:SetPosition("Light", UDim2.new(1, -90, 1, -170))

local function breathe(dt, humanoid)
	local running = wantsRun and not tired and humanoid.MoveDirection.Magnitude > 0.1
	breath = math.clamp(breath + (if running then -dt / Config.Player.RunSeconds else dt / Config.Player.RestSeconds), 0, 1)
	if breath <= 0 then
		tired = true
	elseif breath > 0.3 then
		tired = false
	end
	local speeds = Config.Player
	if Bay.wet then
		humanoid.WalkSpeed = if running then speeds.SwimFast else speeds.Swim
	else
		humanoid.WalkSpeed = (if running then speeds.Run else speeds.Walk) * (if River.wade then speeds.Wade else 1)
	end
	Screen.breath(breath)
end

-- ---------- the slide ----------
local ride -- { s = how far down, v = speed, since }
local splash = false
local SIT = Layout.tube - 0.22 - 1.7

local function rails(on)
	for _, part in solids.Tube:GetChildren() do
		part.CanCollide = on
	end
end

local function startRide(humanoid)
	ride = { s = 1, v = 9, since = os.clock() }
	rails(false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid.Sit = true
	Mood.play("Splash", 1.3)
end

local function endRide(root, humanoid)
	local _, out = Ride.at(Ride.length)
	local speed = if ride then ride.v else 0
	ride = nil
	if root then
		root.AssemblyLinearVelocity = out * speed * 0.85 + Vector3.new(0, 12, 0)
		humanoid.Sit = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		splash = true
	end
	task.delay(0.6, rails, true)
end

RunService.PreSimulation:Connect(function(dt)
	local root, humanoid = body()
	if not root then
		if ride then
			endRide()
		end
		return
	end
	local at = root.Position
	if not ride then
		local top = Ride.top
		if at.Z > top.Z + 1.5 and at.Z < top.Z + 12 and math.abs(at.X - top.X) < 4.4 and math.abs(at.Y - top.Y) < 7 and not root.Anchored then
			startRide(humanoid)
		end
		if splash and at.Y < Layout.water + 2.4 then
			splash = false
			Mood.play("Splash", 0.8)
			local drops = workspace.Splash
			drops.CFrame = CFrame.new(at.X, Layout.water + 0.3, at.Z)
			drops.Drops:Emit(60)
		end
		return
	end
	ride.v = math.clamp(ride.v + (Ride.slope(ride.s) * 170 - 0.02 * ride.v * ride.v - 6) * dt, 10, 48)
	ride.s += ride.v * dt
	if ride.s >= Ride.length or root.Anchored then
		endRide(root, humanoid)
		return
	end
	humanoid.Sit = true
	local frame = Ride.frame(ride.s, ride.v, SIT)
	root.CFrame = frame * CFrame.Angles(math.rad(20), 0, 0)
	root.AssemblyLinearVelocity = frame.LookVector * ride.v
	root.AssemblyAngularVelocity = Vector3.zero
end)

-- ---------- hiding ----------
local function leave(_, input)
	if input == Enum.UserInputState.Begin then
		Remotes.Leave:FireServer()
	end
	return Enum.ContextActionResult.Sink
end
local hidden, peek = nil, Vector2.zero
me:GetAttributeChangedSignal("Hidden"):Connect(function()
	hidden = me:GetAttribute("Hidden")
	peek = Vector2.zero
	for _, hide in workspace.Hides:GetChildren() do
		hide.HidePrompt.Enabled = hidden == nil
	end
	if hidden then
		if torchOn then
			toggle(nil, Enum.UserInputState.Begin)
		end
		task.delay(0.3, function()
			if hidden then
				ContextActionService:BindActionAtPriority("Leave", leave, true, 3000, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.ButtonX)
				ContextActionService:SetTitle("Leave", "Out")
				Screen.hint(if UserInputService.KeyboardEnabled then "E  come out" else "", 4)
			end
		end)
	else
		ContextActionService:UnbindAction("Leave")
	end
end)

-- ---------- getting caught, getting out, coming back ----------
local scare
local shown = false -- has the title gone away yet?

-- After the black screen: if you have to wait for a while, you watch a friend.
local function comeBack()
	while me:GetAttribute("Away") and not me:GetAttribute("Back") do
		task.wait(0.1)
	end
	Screen.open(1.2)
end

-- For the jump scare there must be room for him. If a wall is in the way, you turn to where there is more room.
local ROOM = { Soggy = 9, Guard = 12, Penguins = 6 }
local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Include
walls.FilterDescendantsInstances = { workspace:WaitForChild("Solids"):WaitForChild("Wall") }
local function roomy(eye, need)
	local best, most = eye, -1
	for _, turn in { 0, 25, -25, 50, -50, 75, -75, 100, -100, 130, -130, 180 } do
		local try = eye * CFrame.Angles(0, math.rad(turn), 0)
		local free = need
		for _, side in { -2, 0, 2 } do
			local hit = workspace:Raycast(try.Position, (try * CFrame.new(side, -0.5, -need)).Position - try.Position, walls)
			free = math.min(free, if hit then hit.Distance else need)
		end
		if free > most + 0.5 then
			best, most = try, free
		end
		if free >= need then
			break
		end
	end
	return best
end

Remotes.Caught.OnClientEvent:Connect(function(who, time, best)
	local root = body()
	local from = if hidden then Layout.cabins[hidden] * CFrame.new(0, 5, 1.6) elseif root then CFrame.new(root.Position + Vector3.new(0, 1.8, 0)) else workspace.CurrentCamera.CFrame
	local at = if who == "Soggy" then Duck.at elseif who == "Chomps" then Croc.at elseif who == "Penguins" then Flock.closest(from.Position) elseif who == "Guard" then Guard.at else Layout.ending
	local to = Vector3.new(at.X - from.X, 0, at.Z - from.Z)
	local eye = if who == "Drain" then workspace.CurrentCamera.CFrame.Rotation + from.Position else CFrame.lookAlong(from.Position, if to.Magnitude > 0.1 then to.Unit else Vector3.zAxis)
	if ROOM[who] then
		eye = roomy(eye, ROOM[who])
	end
	scare = { who = who, since = os.clock(), eye = eye }
	Mood.play(if who == "Drain" then "Splash" else "Scream", if who == "Chomps" then 0.72 elseif who == "Drain" then 0.5 elseif who == "Penguins" then 1.45 elseif who == "Guard" then 0.6 else 1)
	task.wait(Config.CatchSeconds - 0.55)
	Screen.caught(who, Bay.words(time), if best > 0 then Bay.words(best) else nil)
	task.wait(0.9)
	Mood.stop("Scream")
	scare = nil
	hidden = nil
	task.wait(1.9)
	comeBack()
end)

Remotes.Escaped.OnClientEvent:Connect(function(way, found, all, new)
	Ending.play(way, found, all, new, workspace.CurrentCamera)
	comeBack()
end)

-- Tickets! For every hour you are still here, and for a way out.
local tickets = me:GetAttribute("Tickets")
me:GetAttributeChangedSignal("Tickets"):Connect(function()
	local now = me:GetAttribute("Tickets")
	local more = if tickets and now then now - tickets else 0
	tickets = now
	if more > 0 then
		task.wait(1.2)
		while Ending.on and not Ending.told do -- first the film, then the tickets
			task.wait(0.2)
		end
		Mood.play("Coin", 1.1)
		Screen.earned(more)
	end
end)

-- While you wait to come back, you look over the shoulder of somebody who is still in there.
local watching
local function watch()
	local back = me:GetAttribute("Back")
	local friend
	if back and not scare and not Ending.on then
		for _, player in Players:GetPlayers() do
			if player ~= me and not player:GetAttribute("Away") and player.Character then
				friend = friend or player.Character:FindFirstChildOfClass("Humanoid")
			end
		end
	end
	local _, mine = body()
	if friend ~= watching then
		watching = friend
		workspace.CurrentCamera.CameraSubject = friend or mine
	end
	if back then
		Screen.note(`you come back in {math.max(0, math.ceil(back - workspace:GetServerTimeNow()))}`)
	elseif not workspace:GetAttribute("Night") then
		Screen.note("waiting for the others...")
	else
		Screen.note("")
	end
	return friend
end

-- ---------- camera ----------
local eyes = RaycastParams.new()
eyes.FilterType = Enum.RaycastFilterType.Include
eyes.FilterDescendantsInstances = { solids.Wall }

local field, free, shake = 70, true, 0
local postersEmpty = false
local look = CFrame.identity

local lastHour, lastNight = -1, nil
-- A big bell tells the time, one stroke for each hour.
local function strike()
	local midnight = workspace:GetAttribute("Night")
	if midnight ~= lastNight then
		lastNight, lastHour = midnight, -1
	end
	if shown and midnight and Bay.hour ~= lastHour and Bay.hour < 6 and not me:GetAttribute("Away") then
		lastHour = Bay.hour
		Screen.hour(if Bay.hour == 0 then "12 AM" else Bay.hour .. " AM")
		for i = 0, math.max(0, Bay.hour - 1) do
			task.delay(i * 1.3, Mood.play, "Bell", 0.21)
		end
	end
	Screen.clock(if midnight and shown and not Ending.on then Bay.words(Bay.time) else "")
end

-- When the penguins are close, the camera slides into your own eyes. Now you can't see what is behind you.
local own, calmAt, zoom = false, 0, 9
local ghost -- my body, while it is invisible
local function closeUp(dt, t, want)
	if want then
		calmAt = t + 3
	end
	own = want or (own and t < calmAt)
	local goal = if own then 0.5 else 9
	if math.abs(zoom - goal) > 0.01 then
		zoom += (goal - zoom) * (1 - math.exp(-(if own then 5 else 2.5) * dt))
		zoom = if math.abs(zoom - goal) < 0.05 then goal else zoom
		me.CameraMaxZoomDistance = zoom
		me.CameraMinZoomDistance = if own or zoom == goal then 0.5 else zoom -- pulls you back out, and then lets go
	end
end

local function along(s, down)
	if s < 0 then
		local at, ahead = Ride.at(0)
		return at + ahead * s + Vector3.new(0, -down, 0)
	end
	return Ride.frame(s, ride.v, down).Position
end

RunService:BindToRenderStep("Park", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local t = os.clock()
	local camera = workspace.CurrentCamera
	local root, humanoid, character = body()
	local wantField = 70
	local safe = scare ~= nil or me:GetAttribute("Away") == true
	local hunted = workspace.Chomps:GetAttribute("Target") == me.UserId and not safe
	-- who comes for me?
	local hunter = nil
	if root and not safe and not Ending.view then
		hunter = if workspace.Soggy:GetAttribute("Target") == me.UserId then "Soggy"
			elseif workspace.Guard:GetAttribute("Target") == me.UserId and Guard.state ~= "Listen" then "Guard"
			elseif hunted and Croc.danger == true then "Chomps"
			elseif Flock.coming and not hidden and (River.inside or Flock.behind < 30) then "Penguins"
			else nil
	end
	local chased = hunter ~= nil and hunter ~= "Penguins"
	local scareFrame, biteFrame, peckFrame, grabFrame

	local held = scare or hidden or ride or Ending.view
	if held and free then
		free = false
		camera.CameraType = Enum.CameraType.Scriptable
	elseif not held and not free then
		free = true
		camera.CameraType = Enum.CameraType.Custom
	end

	if Ending.view then
		camera.CFrame, wantField = Ending.view(t)
		field = wantField
	elseif scare and scare.who == "Drain" then -- round and round and down
		local s = t - scare.since
		camera.CFrame = scare.eye * CFrame.new(0, -s * 2, -s * 3) * CFrame.Angles(0, 0, s * s * 4)
		wantField = 100
	elseif scare then
		local x = math.min(1, (t - scare.since) / 0.28)
		local jolt = 0.16 * (1 - math.min(1, (t - scare.since) / 1.6))
		camera.CFrame = scare.eye * CFrame.new(math.random() * jolt, math.random() * jolt, 0) * CFrame.Angles(0, 0, math.noise(t * 14, 2, 0.5) * 0.12)
		if scare.who == "Chomps" then -- his mouth closes around you
			local bite = math.clamp((t - scare.since - 0.95) / 0.12, 0, 1)
			biteFrame = scare.eye * CFrame.new(0, 2.2, -34 + 18 * (1 - (1 - x) ^ 3) + 7 * bite) * CFrame.Angles(0, math.pi, 0)
		elseif scare.who == "Penguins" then
			peckFrame = scare.eye * CFrame.new(0, -4.55, -9 + 4.7 * (1 - (1 - x) ^ 3)) * CFrame.Angles(0, math.pi, 0)
		elseif scare.who == "Guard" then
			grabFrame = scare.eye * CFrame.new(0, -7.9, -20 + 10.6 * (1 - (1 - x) ^ 3)) * CFrame.Angles(0, math.pi, 0)
		else
			scareFrame = scare.eye * CFrame.new(0, -7.5, -14 + 7.4 * (1 - (1 - x) ^ 3)) * CFrame.Angles(0, math.pi, 0)
		end
		wantField = 62
	elseif hidden then
		local cabin = Layout.cabins[hidden]
		local mouse = UserInputService:GetMouseLocation() / camera.ViewportSize * 2 - Vector2.one
		if UserInputService.MouseEnabled then
			peek = peek:Lerp(Vector2.new(math.clamp(mouse.X, -1, 1), math.clamp(mouse.Y, -1, 1)), 1 - math.exp(-7 * dt))
		end
		camera.CFrame = cabin * CFrame.new(peek.X * 0.8, 5.5 + math.sin(t * 1.9) * 0.05, -1.75) * CFrame.Angles(0, -peek.X * 0.6, 0) * CFrame.Angles(-peek.Y * 0.25, 0, 0)
	elseif ride then
		local goal = CFrame.lookAt(along(ride.s - 8.5, -1.3), along(ride.s + 7, 0.6))
		look = if t - ride.since < 0.5 then camera.CFrame:Lerp(goal, 1 - math.exp(-9 * dt)) else goal
		camera.CFrame = look
		wantField = 70 + ride.v * 0.55
	elseif root then
		-- look over the shoulder, and keep walls between you and the camera out of the way
		local focus = camera.Focus.Position
		local far = (camera.CFrame.Position - focus).Magnitude
		if far > 1 then
			camera.CFrame *= CFrame.new(math.clamp((far - 1) / 4, 0, 1) * 2.1, 0.5, 0)
			local back = camera.CFrame.Position - focus
			local hit = workspace:Raycast(focus, back, eyes)
			if hit then
				camera.CFrame = camera.CFrame.Rotation + (hit.Position - back.Unit * 0.4)
			end
		end
		breathe(dt, humanoid)
		if chased then
			wantField = 76
		end
	end
	field += (wantField - field) * (1 - math.exp(-6 * dt))
	camera.FieldOfView = field

	Duck.draw(dt, t, scareFrame)
	Croc.draw(dt, t, biteFrame and { frame = biteFrame, since = scare.since })
	Bay.update(dt, t, root)
	strike()
	local friend = watch()
	River.update(t, root, if root and not friend and not Ending.view then root.Position else camera.CFrame.Position)
	Cellar.update(dt, t, root, if root and not friend and not Ending.view then root.Position else camera.CFrame.Position)
	Guard.draw(dt, t, grabFrame, Bay.time >= Config.Guard.WakeHour)
	closeUp(dt, t, Bay.hour >= Config.Penguins.WakeHour and not safe and not hidden and (River.inside or Flock.near < 36))
	-- hiding, caught or in the dark: then your eyes don't count
	Flock.draw(dt, t, Bay.hour >= Config.Penguins.WakeHour, root ~= nil and not safe and not hidden and not Ending.view and not (River.dark and River.inside), peckFrame and { frame = peckFrame, since = scare.since })
	if not postersEmpty and Duck.state ~= "Statue" and Mood.power == 0 then
		postersEmpty = true
		Pictures.soggy(false)
	elseif not postersEmpty and Duck.state == "Patrol" then
		postersEmpty = true -- you joined after he woke up
		Pictures.soggy(false)
	elseif postersEmpty and Duck.state == "Statue" then
		postersEmpty = false -- a new night
		Pictures.soggy(true)
	end
	local here = if Ending.view or friend then camera.CFrame.Position elseif root then root.Position else camera.CFrame.Position
	local threat = 0
	if Croc.up and Bay.wet and not safe then
		threat = math.clamp(1 - (Croc.at - here).Magnitude / 50, 0, 1) * (if hunted then 1 else 0.7)
	end
	if Bay.hour >= Config.Penguins.WakeHour and not safe and not hidden then -- your heart knows when one is right behind you
		threat = math.max(threat, math.clamp(1.1 - Flock.behind / 24, 0, 1))
	end
	if Bay.time >= Config.Guard.WakeHour and Guard.state ~= "Sleep" and not safe then
		threat = math.max(threat, math.clamp(1.05 - (Guard.at - here).Magnitude / 34, 0, 0.9))
	end
	local surf = Bay.waves * math.clamp(1 - (camera.CFrame.Position - Vector3.new(2, 0, -150)).Magnitude / 150, 0, 1)
	Mood.update(dt, t, Duck.at, here, chased, threat, { Rush = if ride then 1 else Ending.rush or 0, Surf = surf, Cave = if River.inside then 1 else 0, Free = if Ending.free then 1 else 0, Pipes = if Cellar.inside then 1 else 0 }, hunter)

	-- the ground trembles when he runs close to you
	if not scare and Duck.state == "Chase" and Duck.pace > 8 then
		shake = math.clamp(1 - (Duck.at - here).Magnitude / 40, 0, 1)
		camera.CFrame *= CFrame.Angles(math.noise(t * 16, 1, 0.5) * 0.02 * shake, math.noise(t * 15, 9, 0.5) * 0.02 * shake, 0)
	elseif not scare and not Ending.view and Cellar.shake > 0.02 then -- the door of the basement
		camera.CFrame *= CFrame.Angles(math.noise(t * 18, 1, 0.5) * 0.05 * Cellar.shake, math.noise(t * 17, 9, 0.5) * 0.04 * Cellar.shake, 0)
	end

	Wear.update(dt, t, scare ~= nil or hidden ~= nil)
	if character and (scare or hidden) then
		Wear.ghost(character, true)
		ghost = character
	elseif ghost then -- there you are again
		if ghost == character and zoom > 2 and not Wear.mine() then
			Wear.ghost(character, false)
		end
		ghost = nil
	end
	for _, player in Players:GetPlayers() do
		local tool = player.Character and player.Character:FindFirstChild("Flashlight")
		if tool and not dressed[tool] then
			task.spawn(dress, tool)
		end
		if tool and player == me and tool:FindFirstChild("Handle") then
			tool.Handle.Light.Brightness = 0 -- mine shines from MyBeam
		end
	end

	-- my flashlight follows the camera, a little late, like a real hand
	local from = if root then root.CFrame * Vector3.new(1.1, 0.9, -2.5) else camera.CFrame.Position
	if ride then
		from = along(ride.s + 4.5, 1)
	end
	glow.Enabled = ride ~= nil
	local aim = CFrame.lookAlong(from, camera.CFrame.LookVector)
	beam.CFrame = beam.CFrame.Rotation:Lerp(aim.Rotation, 1 - math.exp(-14 * dt)) + from
	local close = ((Duck.at - here).Magnitude < 24 and Duck.state ~= "Statue") or ((Guard.at - here).Magnitude < 16 and Guard.state == "Hunt")
	local power = if close and math.noise(t * 17, 5, 0.1) > 0.12 then 0.2 else 1
	strong.Enabled = ((torchOn and not hidden) or scare ~= nil) and not friend and not Ending.on
	wide.Enabled = strong.Enabled
	if River.dark and River.inside then
		power = 0
	end
	strong.Brightness, wide.Brightness = 7 * power * shine, 1.1 * power * shine
	if scare then
		beam.CFrame = scare.eye * CFrame.new(0.6, -0.7, 2.5)
		strong.Brightness, wide.Brightness = 2.5, 1.6
	end
end)

if problem then
	warn("Soggy's Splash Park: " .. tostring(problem))
	Screen.problem()
	task.wait(9)
end
task.wait(math.max(0, 4 - (os.clock() - began))) -- long enough to see the title
Screen.open(2.2)
shown = true
if workspace:GetAttribute("Place") == "Park" then
	Screen.home(function()
		Remotes.Home:FireServer()
	end)
end
task.wait(1.5)
if Screen.keys() then
	Screen.hint(Screen.keys(), 9)
end
