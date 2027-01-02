-- The parking lot in front of the park: draws it, the pads with their signs, and the menu you get when you step on one.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Bay = require(script.Parent.Bay)
local Gifts = require(script.Parent.Gifts)
local Meshes = require(script.Parent.Meshes)
local Mood = require(script.Parent.Mood)
local Screen = require(script.Parent.Screen)
local Wear = require(script.Parent.Wear)

local me = Players.LocalPlayer
local models = ReplicatedStorage:WaitForChild("Models")
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Pad")
local Lobby = {}

local FONT = Font.new("rbxasset://fonts/families/SpecialElite.json")
local PLAIN = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local PAPER, INK = Color3.fromRGB(226, 220, 200), Color3.fromRGB(18, 22, 28)
local BLUE, YELLOW, GREEN = Color3.fromRGB(110, 215, 255), Color3.fromRGB(255, 205, 90), Color3.fromRGB(110, 255, 160)
local PINK, RED, GRAY = Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 84, 70), Color3.fromRGB(58, 66, 76)
-- These belong to the park, but you also see them here.
local ALSO = { SignTop = true, SignBottom = true, SoggyHead = true, SoggyFace = true, SoggyJaw = true, SoggySpark = true, Lamp = true, LampBulb = true }

local function make(class, parent, props)
	local object = Instance.new(class)
	for name, value in props do
		object[name] = value
	end
	object.Parent = parent
	return object
end

-- ---------- the lot ----------
local looks, pads, bulbs = nil, {}, {}
local giant = {}

local function board(parent, name, at, size, pixels)
	local part = make("Part", parent, { Name = name, Size = size, CFrame = at, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local surface = make("SurfaceGui", part, { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = pixels, LightInfluence = 0.15 })
	return function(text, y, big, font, color)
		return make("TextLabel", surface, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(0.94, 0, 0, big * 1.25), BackgroundTransparency = 1,
			Text = text, TextSize = big, TextScaled = false, TextColor3 = color or PAPER, FontFace = font or FONT, TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
end

local function build(meshes)
	looks = Instance.new("Folder")
	looks.Name = "LobbyLooks"
	for _, data in models:GetChildren() do
		local mesh = meshes[data.Name]
		if mesh and data:GetAttribute("Lobby") and not data:GetAttribute("Copies") then
			mesh.CFrame = CFrame.new(data:GetAttribute("Center"))
			mesh.Parent = looks
		end
	end
	local rings = {}
	for _, place in Layout.lobby.places do
		local mesh = meshes[place.name]
		if mesh then
			local copy = mesh:Clone()
			copy.CFrame = CFrame.new(place.at[1], place.at[2], place.at[3]) * CFrame.Angles(0, math.rad(place.turn), 0) * CFrame.new(models[place.name]:GetAttribute("Center"))
			copy.Parent = looks
			if place.name == "PadRing" then
				table.insert(rings, copy)
			elseif place.name == "LampBulb" then
				table.insert(bulbs, { part = copy, warm = copy.Color })
			end
		end
	end
	for _, sign in Layout.lobby.sign do
		if meshes[sign.name] then
			local copy = meshes[sign.name]:Clone()
			copy.Size = models[sign.name]:GetAttribute("Size") * sign.scale
			copy.CFrame = CFrame.new(sign.at[1], sign.at[2], sign.at[3])
			copy.Parent = looks
		end
	end
	-- the giant head above the entrance
	local neck = Layout.joints.Soggy.Head.at
	for _, name in { "SoggyHead", "SoggyFace", "SoggyJaw", "SoggySpark" } do
		if meshes[name] then
			local copy = meshes[name]:Clone()
			copy.Size = models[name]:GetAttribute("Size") * Layout.lobby.head.scale
			copy.Parent = looks
			table.insert(giant, { part = copy, offset = CFrame.new((models[name]:GetAttribute("Center") - neck) * Layout.lobby.head.scale) })
		end
	end
	for i, at in Layout.lobby.pads do
		local part = workspace:WaitForChild("Lobby").Pads:WaitForChild("Pad" .. i)
		local write = board(looks, "PadText" .. i, CFrame.new(at + Vector3.new(Layout.lobby.size + 2.7, 8, 0)) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(9.4, 4.7, 0.1), 40)
		pads[i] = { part = part, ring = rings[i], light = part.Light, water = part.Jets.Water, color = BLUE, top = write("", 0.36, 74), under = write("", 0.76, 40, PLAIN) }
	end
	local write = board(looks, "RulesText", Layout.lobby.board * CFrame.new(0, 7, -0.28), Vector3.new(9.6, 7.6, 0.1), 40)
	write("PARK RULES", 0.12, 52, nil, YELLOW)
	for i, rule in { "No running.", "Do not feed the duck.", "Look behind you.", "Be quiet.", "We open again at 6 AM." } do
		write(i .. ".  " .. rule, 0.14 + i * 0.125, 32)
	end
	Lobby.record = write("", 0.92, 23, PLAIN, GREEN)
	looks.Parent = workspace
end

-- ---------- the menu ----------
local gui, panel, scale, menu = nil, nil, nil, {}

local function button(parent, text, x, y, wide, tall, color, press)
	local b = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = color, BorderSizePixel = 0, AutoButtonColor = true,
		Text = text, TextSize = 20, TextColor3 = PAPER, FontFace = PLAIN,
	})
	make("UICorner", b, { CornerRadius = UDim.new(0, 10) })
	b.Activated:Connect(press)
	return b
end

local most, onlyFriends = 1, false
local function paint()
	for i, b in menu.numbers do
		b.BackgroundColor3, b.TextColor3 = if i == most then GREEN else GRAY, if i == most then INK else PAPER
	end
	local alone = most == 1
	for b, on in { [menu.all] = not onlyFriends, [menu.friends] = onlyFriends } do
		b.BackgroundColor3, b.TextColor3 = if on and not alone then (if b == menu.friends then PINK else GREEN) else GRAY, if on and not alone then INK else PAPER
		b.TextTransparency, b.BackgroundTransparency = if alone then 0.6 else 0, if alone then 0.6 else 0
		b.Active = not alone
	end
	menu.go.Text = if alone then "PLAY ALONE" else "MAKE THE GAME"
end

local function buildMenu()
	gui = make("ScreenGui", me:WaitForChild("PlayerGui"), { Name = "LobbyMenu", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 5 })
	panel = make("Frame", gui, { Name = "Panel", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(372, 262), BackgroundColor3 = INK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false })
	make("UICorner", panel, { CornerRadius = UDim.new(0, 16) })
	scale = make("UIScale", panel, { Scale = 1 })
	menu.title = make("TextLabel", panel, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 34), BackgroundTransparency = 1, Text = "", TextSize = 24, TextColor3 = PAPER, FontFace = FONT, TextTruncate = Enum.TextTruncate.AtEnd })
	menu.choose = make("Frame", panel, { Name = "Choose", Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 1, -50), BackgroundTransparency = 1 })
	menu.numbers = {}
	for i = 1, Config.Lobby.Most do
		menu.numbers[i] = button(menu.choose, tostring(i), (i - 1) * 69, 0, 64, 58, GRAY, function()
			most = i
			paint()
		end)
		menu.numbers[i].TextSize = 30
	end
	menu.all = button(menu.choose, "EVERYONE", 0, 70, 166, 48, GRAY, function()
		onlyFriends = false
		paint()
	end)
	menu.friends = button(menu.choose, "FRIENDS ONLY", 174, 70, 166, 48, GRAY, function()
		onlyFriends = true
		paint()
	end)
	menu.friends.TextSize = 18
	menu.go = button(menu.choose, "", 84, 132, 256, 60, YELLOW, function()
		remote:FireServer("open", most, onlyFriends and most > 1)
	end)
	menu.go.TextColor3, menu.go.TextSize = INK, 23
	button(menu.choose, "LEAVE", 0, 132, 76, 60, GRAY, function()
		remote:FireServer("leave")
	end).TextSize = 17
	menu.wait = make("Frame", panel, { Name = "Wait", Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 1, -50), BackgroundTransparency = 1 })
	menu.now = button(menu.wait, "START NOW", 84, 0, 256, 56, YELLOW, function()
		remote:FireServer("now")
	end)
	menu.now.TextColor3 = INK
	menu.leave = button(menu.wait, "LEAVE", 0, 0, 76, 56, GRAY, function()
		remote:FireServer("leave")
	end)
	menu.leave.TextSize = 17
	paint()
end

-- What is written on a pad, and its color.
local function words(part, left)
	local state, host, count, size = part:GetAttribute("State"), part:GetAttribute("Host") or "", part:GetAttribute("Count") or 0, part:GetAttribute("Most") or 0
	if state == "Choosing" then
		return host, "is choosing...", YELLOW
	elseif state == "Open" then
		local friends = part:GetAttribute("Friends")
		return `{count} / {size}`, `{if size == 1 then host elseif friends then "friends of " .. host else "everyone"}   {left} s`, if count >= size then RED elseif friends then PINK else GREEN
	elseif state == "Going" then
		return "HOLD ON", "the water is rising", RED
	end
	return "STEP ON", "to make a game", BLUE
end

local shown
local function menuFor(number, left)
	local part = number and pads[number] and pads[number].part
	local state = part and part:GetAttribute("State")
	local mine = part and part:GetAttribute("HostId") == me.UserId
	local kind = if not part or state == "Free" or state == "Going" then nil elseif state == "Choosing" and mine then "choose" elseif state == "Open" and mine then "host" else "guest"
	if kind ~= shown then
		shown = kind
		panel.Visible = kind ~= nil
		menu.choose.Visible, menu.wait.Visible = kind == "choose", kind == "host" or kind == "guest"
		menu.now.Visible = kind == "host"
		panel.Size = UDim2.fromOffset(372, if kind == "choose" then 262 else 122)
		if kind == "choose" then
			paint()
		end
		if UserInputService.GamepadEnabled and not UserInputService.TouchEnabled then
			GuiService.SelectedObject = if kind == "choose" then menu.numbers[1] elseif kind == "host" then menu.now elseif kind then menu.leave else nil
		end
	end
	if kind == "choose" then
		menu.title.Text = "How many players?"
	elseif kind and state == "Choosing" then
		menu.title.Text = `{part:GetAttribute("Host")} is choosing...`
	elseif kind then
		menu.title.Text = `{part:GetAttribute("Count")} of {part:GetAttribute("Most")} players   starting in {left} s`
	end
end

-- ---------- every frame ----------
local sounds = {}
local function step(dt)
	local t = os.clock()
	local camera = workspace.CurrentCamera
	local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if Gifts.open then 0 else Config.Lobby.Walk
	end
	for i, pad in pads do
		local start = pad.part:GetAttribute("Start")
		local left = if start then math.max(0, math.ceil(start - workspace:GetServerTimeNow())) else 0
		local top, under, color = words(pad.part, left)
		pad.top.Text, pad.under.Text = top, under
		pad.color = pad.color:Lerp(color, 1 - math.exp(-6 * dt))
		if pad.ring then
			pad.ring.Color = pad.color
		end
		pad.top.TextColor3, pad.light.Color = pad.color:Lerp(PAPER, 0.45), pad.color
		local state = pad.part:GetAttribute("State")
		local going = state == "Going" or (state == "Open" and left <= 2)
		if going ~= pad.going then
			pad.going, pad.water.Enabled = going, going
			if going and (pad.part.Position - camera.CFrame.Position).Magnitude < 60 then
				sounds.Splash:Play()
			end
		end
		if me:GetAttribute("Pad") == i then
			Lobby.left = left
			if state == "Going" and not Lobby.covered then
				Lobby.covered = true
				Screen.black(1)
			end
		end
	end
	menuFor(me:GetAttribute("Pad"), Lobby.left or 0)
	Wear.update(dt, t, false)
	Gifts.update(dt, t)
	scale.Scale = math.clamp(camera.ViewportSize.Y / 460, 0.72, 1.25)

	for i, bulb in bulbs do
		local x = Mood.level(t, i * 17.3, i % 3 == 1)
		local post = workspace.Lobby.Lights:FindFirstChild("Lamp" .. i)
		post.Light.Brightness = 5 * x
		post.Cone.Transparency = NumberSequence.new(1 - 0.16 * x, 1)
		bulb.part.Color = Color3.fromRGB(34, 32, 30):Lerp(bulb.warm, x)
	end

	-- the giant head turns to you, very slowly
	local base = CFrame.new(Layout.lobby.head.at) * CFrame.Angles(0, math.rad(90), 0)
	local to = base:PointToObjectSpace(camera.CFrame.Position)
	local yaw, pitch = math.clamp(math.atan2(-to.X, -to.Z), -1.1, 1.1), math.clamp(math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z)), -0.5, 0.1)
	Lobby.yaw = (Lobby.yaw or 0) + (yaw - (Lobby.yaw or 0)) * (1 - math.exp(-0.5 * dt))
	Lobby.pitch = (Lobby.pitch or 0) + (pitch - (Lobby.pitch or 0)) * (1 - math.exp(-0.5 * dt))
	local head = base * CFrame.Angles(0, Lobby.yaw, 0) * CFrame.Angles(Lobby.pitch, 0, math.noise(t * 0.12, 4, 0.5) * 0.3)
	for _, piece in giant do
		piece.part.CFrame = head * piece.offset
	end

	-- the music gets quiet when you leave
	sounds.Lobby.Volume += ((if Lobby.covered then 0 else Config.Sounds.Lobby[2]) - sounds.Lobby.Volume) * (1 - math.exp(-2 * dt))

	local best, found = me:GetAttribute("Best"), me:GetAttribute("Found")
	Lobby.record.Text = if best and best > 0 then `you:  best {Bay.words(best)}   ways out {found} of {me:GetAttribute("Ways")}` else "nobody has seen you here before"
end

remote.OnClientEvent:Connect(function(why, host)
	local text = if why == "full" then "This pad is full." elseif why == "friends" then `Only friends of {host} can join here.` else "That did not work. Please try again."
	Screen.hint(text, 4)
	if why == "failed" then
		Lobby.covered = false
		Screen.open(0.6)
	end
end)

-- These are for the shop. They come a little later, so you don't have to wait for them.
local function forShop(data)
	local found = data.Name == "Torch" or data.Name == "TorchLens"
	for _, item in Config.Shop.Costume do
		found = found or (item.who ~= nil and data:GetAttribute("Who") == item.who)
	end
	for _, item in Config.Shop.Swim do
		found = found or data.Name == item.model
	end
	return found
end

-- Shows the lobby until the night begins right here. That only happens in Studio; in the real game you travel to another server.
function Lobby.run()
	local meshes, problem = Meshes.load(models, Screen.loading, function(data)
		return data:GetAttribute("Lobby") or ALSO[data.Name]
	end)
	if problem then
		warn("Soggy's Splash Park: " .. tostring(problem))
		Screen.problem()
		task.wait(9)
	end
	build(meshes)
	buildMenu()
	for name, loud in { Night = 0.5, Splash = 0.8, Lobby = 1 } do
		sounds[name] = make("Sound", SoundService, { Name = "Lobby" .. name, SoundId = Config.Sounds[name][1], Volume = Config.Sounds[name][2] * loud, Looped = name ~= "Splash" })
	end
	sounds.Night:Play()
	sounds.Lobby:Play() -- the music
	me.CameraMaxZoomDistance = 15
	Gifts.start(looks)
	RunService:BindToRenderStep("Lobby", Enum.RenderPriority.Camera.Value + 1, step)
	Screen.open(1.8)
	Screen.hint("Step on a pad to make a game", 9)
	local function over()
		return me:GetAttribute("InPark") == true
	end
	task.spawn(function()
		local more = Meshes.load(models, function() end, function(data)
			return forShop(data) and not meshes[data.Name]
		end, over)
		if not over() then
			for name, mesh in more do
				meshes[name] = mesh
			end
			Wear.start(meshes, looks, true)
			Gifts.fill(meshes)
		end
	end)
	while not me:GetAttribute("InPark") do
		task.wait(0.1)
	end
	RunService:UnbindFromRenderStep("Lobby")
	Gifts.stop()
	Wear.stop()
	gui:Destroy()
	looks:Destroy()
	for _, sound in sounds do
		sound:Destroy()
	end
	me.CameraMaxZoomDistance = 9
	Screen.close()
end

return Lobby
