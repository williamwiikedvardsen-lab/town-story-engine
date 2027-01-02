-- The gift shop in the lobby: the penguin who works there, the costumes on the stage, and the menu.
-- In the menu you see yourself, and you can try everything on before you buy it. Only you can see that.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Shop = require(Shared.Shop)
local Flock = require(script.Parent.Flock)
local Puppet = require(script.Parent.Puppet)
local Screen = require(script.Parent.Screen)
local Wear = require(script.Parent.Wear)

local me = Players.LocalPlayer
local models = ReplicatedStorage:WaitForChild("Models")
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")
local Gifts = { open = false }

local FONT = Font.new("rbxasset://fonts/families/SpecialElite.json")
local PLAIN = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
local PAPER, INK = Color3.fromRGB(226, 220, 200), Color3.fromRGB(18, 22, 28)
local YELLOW, GREEN, PINK, GRAY, DARK = Color3.fromRGB(255, 205, 90), Color3.fromRGB(110, 255, 160), Color3.fromRGB(255, 120, 200), Color3.fromRGB(58, 66, 76), Color3.fromRGB(34, 40, 48)
local TABS = { Light = "LIGHTS", Swim = "RINGS", Costume = "COSTUMES" }
local WIDE, TALL = 336, 424

local function make(class, parent, props)
	local object = Instance.new(class)
	for name, value in props do
		object[name] = value
	end
	object.Parent = parent
	return object
end
local function label(parent, text, x, y, wide, tall, size, color, font, side)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, tall), BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color, FontFace = font or PLAIN,
		TextXAlignment = side or Enum.TextXAlignment.Left, TextWrapped = false,
	})
end
local function button(parent, text, x, y, wide, tall, size, color, press)
	local b = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide, tall), BackgroundColor3 = color, BorderSizePixel = 0, AutoButtonColor = true, Text = text, TextSize = size, TextColor3 = PAPER, FontFace = PLAIN,
	})
	make("UICorner", b, { CornerRadius = UDim.new(0, 10) })
	b.Activated:Connect(press)
	return b
end

-- ---------- the ones who stand there ----------
-- They never move while you look at them.
local figures, meshes, looks = {}, nil, nil
local KEEPER = {
	{ Head = { 2, 0, 0 }, FlipL = { 30, 0, -14 }, FlipR = { 30, 0, 14 } },
	{ Body = { -12, 0, 0 }, Head = { 8, 0, 22 }, Jaw = { -14, 0, 0 }, FlipL = { 64, 0, -10 }, FlipR = { 64, 0, 10 } }, -- leans over the counter
	{ Body = { 0, 0, 5 }, Head = { -6, 0, -18 }, FlipR = { 120, 0, 24 } },
	{ Body = { -4, 0, 0 }, Head = { 5, 0, 34 }, Jaw = { -36, 0, 0 } },
}
local DOLLS = {
	Penguin = { { FlipL = { 0, 0, -20 }, FlipR = { 0, 0, 20 } }, { Head = { 0, 0, 16 }, FlipR = { 60, 0, 20 } }, { Body = { -6, 0, 0 }, Jaw = { -24, 0, 0 } } },
	Soggy = { { ArmL = { 8, 0, -58 }, ArmR = { 8, 0, 58 }, HandL = { 12, 0, -24 }, HandR = { 12, 0, 24 } }, { Head = { 0, 0, 28 }, ArmL = { 4, 0, -6 }, ArmR = { 4, 0, 6 } }, { Jaw = { -34, 0, 0 }, ArmL = { 88, 0, -6 }, ArmR = { 92, 0, 6 } } },
	Guard = { { Head = { -16, 0, 0 }, ArmL = { 6, 0, -8 }, ArmR = { 6, 0, 8 } }, { Head = { 4, 0, 24 }, ArmL = { 118, 0, -26 }, HandL = { 62, 0, 24 }, ArmR = { 4, 0, 10 } }, { Body = { -10, 0, 0 }, Head = { 10, 0, -14 }, ArmL = { 40, 0, 0 }, ArmR = { 40, 0, 0 } } },
}

local function stand(figure, pose, frame)
	local out = table.clone(pose)
	local head = table.clone(out.Head or { 0, 0, 0 })
	local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if mine then
		local to = frame:PointToObjectSpace(mine.Position)
		head[2] = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -72, 72)
	end
	out.Head, figure.frame = head, frame
	figure.puppet:ease(out, 1)
	figure.puppet:show(frame)
end

local function figure(who, size, frame, poses, others)
	local one = { puppet = Puppet.new(who, meshes, {}, "Shop" .. #figures + 1, { GuardHook = true }, size), home = frame, frame = frame, poses = poses, others = others or {}, unseen = 0, turn = 1 }
	one.puppet.folder.Parent = looks
	table.insert(figures, one)
	stand(one, poses[1], frame)
end

-- When you look away, they stand a little differently. And sometimes the shopkeeper is not behind the counter.
local function creep(dt, camera)
	for _, f in figures do
		if Flock.visible(camera, f.frame.Position) then
			f.unseen, f.moved = 0, false
		else
			f.unseen += dt
			if f.unseen > 0.7 and not f.moved then
				f.moved = true
				local frame = f.home
				if #f.others > 0 and not Gifts.open and math.random() < 0.3 then
					frame = f.others[math.random(1, #f.others)]
				end
				if frame == f.frame or not Flock.visible(camera, frame.Position) then
					f.turn = f.turn % #f.poses + 1
					stand(f, f.poses[f.turn], frame)
				end
			end
		end
	end
end

-- ---------- the menu ----------
local gui, panel, scale, prompt, sounds = nil, nil, nil, nil, {}
local menu = { rows = {}, tabs = {} }
local tab, chosen, busy = "Costume", {}, 0
local twin, low, torch, beam, arm = nil, 3, nil, nil, nil
local view, since, painted = nil, 0, nil
local words, wordsUntil = nil, 0 -- a message in the menu
local function say(text, seconds)
	words, wordsUntil, painted = text, os.clock() + seconds, nil
end

local function choose(kind, id)
	tab = kind
	chosen[kind] = id or chosen[kind]
	painted, words = nil, nil
end

local function paint()
	local has = me:GetAttribute("Tickets") or 0
	local item = Shop.find(chosen[tab])
	menu.tickets.Text = `{has} tickets`
	for kind, b in menu.tabs do
		b.BackgroundColor3, b.TextColor3 = if kind == tab then PINK else GRAY, if kind == tab then INK else PAPER
	end
	for i, row in menu.rows do
		local one = Config.Shop[tab][i]
		row.button.Visible = one ~= nil
		if one then
			row.id = one.id
			row.button.BackgroundColor3 = if one == item then GRAY else DARK
			row.name.Text, row.name.TextColor3 = one.name, if one == item then YELLOW else PAPER
			local worn, owned = Shop.worn(me, tab) == one, Shop.owns(me, one)
			row.price.Text = if worn then (if tab == "Light" then "in use" else "on") elseif owned then "yours" else tostring(one.price)
			row.price.TextColor3 = if worn then GREEN elseif owned then PAPER else YELLOW
		end
	end
	menu.about.Text, menu.about.TextColor3 = words or item.about, if words then GREEN else PAPER
	local text, color = nil, GRAY
	if busy > os.clock() then
		text = "..."
	elseif Shop.worn(me, tab) == item then
		text = if tab == "Light" then "YOU USE THIS ONE" else "YOU HAVE THIS ON"
	elseif Shop.owns(me, item) then
		text, color = if tab == "Light" then "USE IT" elseif item.price == 0 and tab == "Costume" then "TAKE IT OFF" else "PUT IT ON", GREEN
	elseif has >= item.price then
		text, color = `BUY   {item.price} tickets`, YELLOW
	else
		text = `{item.price - has} more tickets needed`
	end
	menu.go.Text, menu.go.BackgroundColor3, menu.go.TextColor3 = text, color, if color == GRAY then PAPER else INK
	menu.go.TextTransparency = if color == GRAY then 0.35 else 0
end

local function press()
	local item = Shop.find(chosen[tab])
	if busy > os.clock() or Shop.worn(me, tab) == item then
		return
	end
	sounds.Click:Play()
	if Shop.owns(me, item) then
		remote:FireServer("wear", item.id)
	elseif (me:GetAttribute("Tickets") or 0) >= item.price then
		busy = os.clock() + 8
		painted = nil
		remote:FireServer("buy", item.id)
	else
		say("Every hour you survive gives you tickets!", 5)
	end
end

local function buildMenu()
	gui = make("ScreenGui", me:WaitForChild("PlayerGui"), { Name = "ShopMenu", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 6 })
	menu.enter = button(gui, "", 14, 66, 168, 40, 17, INK, function()
		Gifts.show(true)
	end)
	menu.enter.Name, menu.enter.BackgroundTransparency = "Enter", 0.25
	panel = make("Frame", gui, { Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(WIDE, TALL), BackgroundColor3 = INK, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false })
	make("UICorner", panel, { CornerRadius = UDim.new(0, 16) })
	scale = make("UIScale", panel, { Scale = 1 })
	label(panel, "GIFT SHOP", 18, 10, 150, 32, 24, PINK, FONT)
	menu.tickets = label(panel, "", 150, 10, 128, 32, 17, YELLOW, nil, Enum.TextXAlignment.Right)
	button(panel, "X", WIDE - 46, 10, 34, 32, 18, GRAY, function()
		Gifts.show(false)
	end).Name = "Close"
	local x = 14
	for _, kind in { "Costume", "Light", "Swim" } do
		local wide = if kind == "Costume" then 120 else 88
		menu.tabs[kind] = button(panel, TABS[kind], x, 52, wide, 38, 15, GRAY, function()
			choose(kind)
		end)
		x += wide + 6
	end
	for i = 1, 5 do
		local row = { button = button(panel, "", 14, 50 + i * 48, WIDE - 28, 43, 1, DARK, function()
			choose(tab, menu.rows[i].id)
		end) }
		row.button.Name = "Row" .. i
		row.name = label(row.button, "", 14, 0, 210, 43, 17, PAPER)
		row.price = label(row.button, "", 220, 0, 76, 43, 17, YELLOW, nil, Enum.TextXAlignment.Right)
		menu.rows[i] = row
	end
	menu.about = label(panel, "", 16, 336, WIDE - 32, 26, 15, PAPER, FONT, Enum.TextXAlignment.Center)
	menu.go = button(panel, "", 14, 366, WIDE - 28, 48, 20, GRAY, press)
	menu.go.Name = "Go"
end

-- The flashlight you look at, in the hand of your twin.
local function light(item)
	if item and not torch then
		torch = {}
		for _, name in { "Torch", "TorchLens" } do
			if meshes and meshes[name] then
				torch[name] = meshes[name]:Clone()
				torch[name].Parent = twin
			end
		end
		beam = make("Part", twin, { Name = "TryBeam", Size = Vector3.one * 0.2, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false })
		make("SpotLight", beam, { Name = "Spot", Face = Enum.NormalId.Front, Angle = 52, Shadows = false })
	end
	if torch then
		beam.Spot.Enabled = item ~= nil
		for _, part in torch do
			part.Transparency = if item then 0 else 1
		end
		if item then
			beam.Spot.Color, beam.Spot.Range, beam.Spot.Brightness = item.color, 26 * item.range, 3 * item.bright
		end
	end
	-- the arm goes up
	if arm == nil and twin then
		local joint = twin:FindFirstChild("RightShoulder", true) or twin:FindFirstChild("Right Shoulder", true)
		arm = if joint and joint:IsA("Motor6D") then { joint = joint, rest = joint.C0, up = joint.C0 * (if joint.Name == "RightShoulder" then CFrame.Angles(math.rad(84), 0, 0) else CFrame.Angles(0, 0, math.rad(84))) } else false
	end
	if arm then
		arm.joint.C0 = if item then arm.up else arm.rest
	end
end

local function farewell() -- the twin goes away
	if twin then
		Wear.undress("twin")
		twin:Destroy()
		twin, torch, beam, arm = nil, nil, nil, nil
	end
end

function Gifts.show(on)
	if on == Gifts.open or not gui or (on and me:GetAttribute("Pad")) then
		return
	end
	local camera = workspace.CurrentCamera
	if on then
		twin, low = Wear.double()
		if not twin then
			return
		end
		twin.Parent = looks
		local lamp = make("Part", twin, { Name = "TryLamp", Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = Layout.lobby.shop.side * CFrame.new(-2.5, 6, -6.5) })
		make("PointLight", lamp, { Name = "Light", Range = 15, Brightness = 1.3, Color = Color3.fromRGB(255, 222, 180), Shadows = false })
		Screen.hint("", 0)
		for _, kind in Shop.kinds do
			chosen[kind] = Shop.worn(me, kind).id
		end
		view, since, painted, busy, words = camera.CFrame, os.clock(), nil, 0, nil
		camera.CameraType = Enum.CameraType.Scriptable
		ContextActionService:BindAction("ShopClose", function(_, input)
			if input == Enum.UserInputState.Begin then
				Gifts.show(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.ButtonB)
	else
		farewell()
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		ContextActionService:UnbindAction("ShopClose")
	end
	Gifts.open = on
	panel.Visible = on
	if UserInputService.GamepadEnabled and not UserInputService.TouchEnabled then
		GuiService.SelectedObject = if on then menu.rows[1].button else nil
	end
end

-- ---------- every frame ----------
local FIELD, AWAY = 50, 11.5
function Gifts.update(dt, t)
	local camera = workspace.CurrentCamera
	local onPad = me:GetAttribute("Pad") ~= nil
	if Gifts.open and (onPad or not me.Character) then
		Gifts.show(false)
	end
	menu.enter.Visible = not Gifts.open and not onPad and me:GetAttribute("Tickets") ~= nil
	menu.enter.Text = `SHOP   {me:GetAttribute("Tickets") or 0} tickets`
	prompt.Enabled = not Gifts.open
	creep(dt, camera)
	if not Gifts.open then
		return
	end
	scale.Scale = math.clamp(camera.ViewportSize.Y / 460, 0.72, 1.25)
	if words and os.clock() > wordsUntil then
		words = nil
	end
	local now = { words or "", tab, chosen[tab], me:GetAttribute("Tickets") or 0, me:GetAttribute("Owned") or "", tostring(me:GetAttribute(tab)), tostring(busy > os.clock()) }
	local key = table.concat(now, " ")
	if key ~= painted then
		painted = key
		paint()
	end

	-- you see yourself on the left side of the screen
	local side = Layout.lobby.shop.side
	local half = math.tan(math.rad(FIELD / 2)) * AWAY * camera.ViewportSize.X / camera.ViewportSize.Y
	local goal = CFrame.lookAt((side * CFrame.new(0, 4.3, -AWAY)).Position, (side * CFrame.new(-half * 0.36, 2.7, 0)).Position)
	view = view:Lerp(goal, 1 - math.exp(-7 * dt))
	camera.CFrame = view
	camera.FieldOfView += (FIELD - camera.FieldOfView) * (1 - math.exp(-7 * dt))

	local costume, swim = Shop.find(chosen.Costume), Shop.find(chosen.Swim)
	costume = if costume.who and meshes then costume else nil
	local item = if tab == "Light" then Shop.find(chosen.Light) else nil
	local at = side * CFrame.new(0, low + 0.05, 0) * CFrame.Angles(0, math.sin((t - since) * 0.7) * 0.6, 0)
	local target = (Layout.lobby.shop.at * CFrame.new(5.4 + math.sin((t - since) * 0.9) * 0.9, 1.9, -3.8)).Position
	if item then -- with a flashlight you stand in front of the shop and shine on it
		local stand = (Layout.lobby.shop.at * CFrame.new(8.4, low + 0.05, -7.6)).Position
		at = CFrame.lookAt(stand, Vector3.new(target.X, stand.Y, target.Z))
	end
	twin:PivotTo(at)
	Wear.ghost(twin, costume ~= nil)
	light(item)
	if torch and item then
		local hand = at * (if costume then CFrame.new(1.05, 0.05, -1.75) else CFrame.new(1.45, 0.4, -1.95))
		hand = CFrame.lookAt(hand.Position, target)
		for name, part in torch do
			part.CFrame = hand * CFrame.new(models[name]:GetAttribute("Center"))
			part.LocalTransparencyModifier = 0
		end
		beam.CFrame = hand * CFrame.new(0, 0, -1)
	end
	Wear.dress("twin", at, low, costume, if tab == "Swim" or swim.price > 0 then swim else nil, "stand", t, dt, item ~= nil, twin)
end

local heard
-- Call this as soon as the lobby can be seen.
function Gifts.start(parent)
	looks = parent
	buildMenu()
	for _, name in { "Coin", "Click" } do
		sounds[name] = make("Sound", SoundService, { Name = "Shop" .. name, SoundId = Config.Sounds[name][1], Volume = Config.Sounds[name][2] })
	end
	prompt = workspace:WaitForChild("Lobby"):WaitForChild("ShopSpot"):WaitForChild("ShopPrompt")
	heard = {
		prompt.Triggered:Connect(function()
			Gifts.show(true)
		end),
		remote.OnClientEvent:Connect(function(what)
			busy, painted = 0, nil
			if what == "bought" then
				sounds.Coin:Play()
				say("Thank you! No refunds.", 4)
			elseif what == "poor" then
				say("You don't have enough tickets yet.", 4)
			else
				say("That did not work. You still have your tickets.", 5)
			end
		end),
	}
end

-- The 3D models are here: now the shop is not empty any more.
function Gifts.fill(all)
	meshes = all
	local shop = Layout.lobby.shop
	figure("Penguin", 1.05, shop.keeper, KEEPER, {
		shop.at * CFrame.new(10.4, 0, 1) * CFrame.Angles(0, -0.5, 0), -- next to the shop...
		shop.at * CFrame.new(-22.4, 0, -1) * CFrame.Angles(0, 0.3, 0), -- ...or next to the costumes
	})
	local i = 0
	for _, costume in Config.Shop.Costume do
		if costume.who then
			i += 1
			figure(costume.who, costume.size, shop.dolls[i], DOLLS[costume.who])
		end
	end
end

function Gifts.stop()
	if Gifts.open then
		Gifts.show(false)
	end
	for _, connection in heard do
		connection:Disconnect()
	end
	for _, sound in sounds do
		sound:Destroy()
	end
	gui:Destroy()
	gui, meshes = nil, nil
	table.clear(figures)
end

return Gifts
