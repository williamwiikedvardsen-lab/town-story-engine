-- Builds everything you see on the screen. Returns the pieces the Client script updates.
-- Look: a painted ice rink, black rubber pucks and paper hockey cards.
local HUD = {}
local rgb = Color3.fromRGB
local INK, CREAM, GOLD, RED, BLUE = rgb(22, 32, 44), rgb(255, 246, 227), rgb(246, 184, 28), rgb(216, 38, 47), rgb(31, 95, 191)
HUD.INK, HUD.CREAM, HUD.GOLD, HUD.RED, HUD.BLUE = INK, CREAM, GOLD, RED, BLUE
HUD.PITCH = 268 -- distance between two cards
local DISPLAY = Font.new("rbxasset://fonts/families/Bangers.json")
local BODY = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
HUD.FONT, HUD.BODY = DISPLAY, BODY

function HUD.rgb(c)
	return rgb(c[1], c[2], c[3])
end
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o, r)
	make("UICorner", o, { CornerRadius = UDim.new(0, r) })
	return o
end
local function outline(o, color, t)
	make("UIStroke", o, { Color = color, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	return o
end
local function inkText(o, t, color) -- outline around letters
	make("UIStroke", o, { Color = color or INK, Thickness = t })
	return o
end
local function text(parent, str, x, y, w, h, size, color, font, align, class)
	return make(class or "TextLabel", parent, {
		Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextSize = size,
		TextColor3 = color or INK, FontFace = font or DISPLAY, BackgroundTransparency = 1, BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment[align or "Center"],
	})
end
local function box(parent, x, y, w, h, color, alpha)
	return make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
		BackgroundTransparency = alpha or 0, BorderSizePixel = 0,
	})
end

-- a button that looks like a thick piece you can push down
local function chunky(parent, name, str, x, y, w, h, color, textColor, size)
	local base = outline(round(box(parent, x, y, w, h, color:Lerp(INK, 0.45)), 16), INK, 6)
	base.Name = name .. "Base"
	local face = round(text(base, str, 0, -12, w, h, size, textColor, nil, nil, "TextButton"), 16)
	face.Name, face.BackgroundColor3, face.BackgroundTransparency, face.AutoButtonColor = name, color, 0, true
	outline(face, INK, 6)
	return face
end

HUD.kit = { make = make, round = round, outline = outline, inkText = inkText, text = text, box = box, chunky = chunky }

-- a real 3D model inside the menu
function HUD.icon(parent, icons, id, x, y, size)
	local v = make("ViewportFrame", parent, {
		Name = "Icon" .. id, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
		Ambient = rgb(170, 176, 190), LightColor = rgb(255, 250, 238), LightDirection = Vector3.new(-0.6, -1, 1.1),
	})
	local model = icons:FindFirstChild(id)
	if model then
		model:Clone().Parent = v
	end
	local cam = make("Camera", v, { FieldOfView = 34, CFrame = CFrame.lookAt(Vector3.new(2.6, 1.9, -8.8), Vector3.zero) })
	v.CurrentCamera = cam
	return v
end

function HUD.card(parent, config, icons, id, x, y, level)
	local style = config.STYLES[id]
	local rarity = config.RARITIES[style.rarity]
	local color = HUD.rgb(rarity.color)
	local W, H = 236, 336
	local c = outline(round(make("Frame", parent, {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = CREAM, BorderSizePixel = 0,
	}), 16), INK, 6)
	make("UIScale", c, { Scale = 1 })
	local art = outline(round(box(c, 13, 13, W - 26, 200, Color3.new(1, 1, 1)), 10), INK, 4)
	local light, keys = color:Lerp(Color3.new(1, 1, 1), 0.28), {}
	for i = 0, 5 do -- diagonal jersey stripes
		local shade = if i % 2 == 0 then color else light
		table.insert(keys, ColorSequenceKeypoint.new(i / 6 + (if i == 0 then 0 else 0.002), shade))
		table.insert(keys, ColorSequenceKeypoint.new((i + 1) / 6, shade))
	end
	make("UIGradient", art, { Color = ColorSequence.new(keys), Rotation = 32 })
	HUD.icon(c, icons, id, 18, 6, 200)
	if level and level > 1 then
		local pill = outline(round(box(c, W - 92, 20, 72, 34, INK), 10), GOLD, 3)
		pill.Name = "LevelPill"
		text(pill, "LV " .. level, 0, 0, 72, 33, 25, GOLD)
	end
	local bar = outline(round(box(c, -10, 200, W + 20, 54, INK), 8), CREAM, 3)
	bar.Rotation = -3
	text(bar, string.upper(style.name), 0, 1, W + 20, 52, 40, CREAM)
	text(c, string.upper(rarity.name), 0, 258, W, 26, 24, color:Lerp(INK, 0.15))
	local info = text(c, style.info, 16, 282, W - 32, 46, 17, INK, BODY)
	info.TextWrapped = true
	return c
end

function HUD.build(gui, config, icons)
	local ui = { scales = {}, match = {}, buttons = {} }
	local function group(name, ax, ay, ox, oy, w, h, parent)
		local g = make("Frame", parent or gui, {
			Name = name, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, ox, ay, oy),
			Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0,
		})
		table.insert(ui.scales, make("UIScale", g, { Scale = 1 }))
		return g
	end
	local function push(b)
		table.insert(ui.buttons, b)
		return b
	end

	ui.group, ui.push = group, push -- the other menus use these too

	-- ------------------------------------------------ during a match
	local top = group("Score", 0.5, 0, 0, 16, 640, 140)
	local red = outline(round(box(top, 0, 20, 290, 92, RED), 14), INK, 6)
	local blue = outline(round(box(top, 350, 20, 290, 92, BLUE), 14), INK, 6)
	ui.sides = {} -- the word RED or BLUE, or a team's logo with the name under the score
	for i, side in { red, blue } do
		local word = text(side, if i == 1 then "RED" else "BLUE", if i == 1 then 22 else 158, 0, 110, 92, 46, CREAM, nil, if i == 1 then "Left" else "Right")
		local plate = outline(round(box(top, if i == 1 then 0 else 350, 116, 290, 32, INK), 8), if i == 1 then RED else BLUE, 3)
		plate.Visible, plate.Name = false, "TeamPlate"
		ui.sides[i] = { word = word, logo = box(side, if i == 1 then 10 else 208, 10, 72, 72, CREAM, 1), plate = plate, name = text(plate, "", if i == 1 then 8 else 40, 0, 242, 31, 27, CREAM, nil, if i == 1 then "Left" else "Right") }
	end
	ui.red, ui.blue = text(red, "0", 120, 0, 100, 92, 82, CREAM), text(blue, "0", 70, 0, 100, 92, 82, CREAM)
	local clock = outline(round(box(top, 250, -4, 140, 140, INK), 70), CREAM, 5)
	outline(round(box(clock, 14, 14, 112, 112, rgb(36, 48, 62)), 56), rgb(66, 80, 98), 3)
	ui.time = text(clock, "3:00", 0, 2, 140, 136, 54, CREAM)

	local pow = group("PowerCard", 0.5, 1, 0, -26, 470, 150)
	ui.chargeBar = outline(round(box(pow, 35, 0, 400, 24, INK), 12), INK, 5)
	ui.charge = round(box(ui.chargeBar, 0, 0, 400, 24, GOLD), 12)
	local card = outline(round(box(pow, 0, 44, 470, 104, CREAM), 16), INK, 6)
	ui.powerArt = outline(round(box(card, 10, 10, 84, 84, GOLD), 10), INK, 4)
	ui.powerIcon = box(ui.powerArt, 0, 0, 84, 84, GOLD, 1)
	ui.style = text(card, "FLASH", 112, 10, 250, 46, 44, INK, nil, "Left")
	ui.info = text(card, "", 112, 56, 340, 34, 21, rgb(74, 88, 104), BODY, "Left")
	ui.level = text(round(box(ui.powerArt, 6, 60, 72, 24, INK), 7), "LV 1", 0, 0, 72, 23, 20, GOLD)
	ui.level.Parent.ZIndex = 3
	local xp = round(box(card, 112, 91, 340, 7, rgb(214, 204, 184)), 4)
	ui.xp = round(box(xp, 0, 0, 340, 7, GOLD), 4)
	ui.cool = text(card, "READY", 340, 10, 112, 46, 36, rgb(36, 140, 84), nil, "Right")

	local act = group("Actions", 1, 1, -28, -28, 510, 350)
	local function puck(name, label, key, x, y, d, ring)
		local b = round(text(act, label, x, y, d, d, d * 0.27, CREAM, nil, nil, "TextButton"), d)
		b.Name, b.BackgroundColor3, b.BackgroundTransparency, b.AutoButtonColor = name, INK, 0, true
		outline(b, ring, 8)
		local pill = round(box(b, d / 2 - (#key * 6 + 12), d * 0.68, #key * 12 + 24, 28, CREAM), 8)
		text(pill, key, 0, 0, #key * 12 + 24, 27, 19, INK, BODY)
		return b
	end
	ui.shoot = puck("Shoot", "SHOOT", "HOLD CLICK", 328, 168, 172, GOLD)
	ui.lift = puck("Lift", "LIFT", "R", 178, 216, 124, rgb(238, 120, 44))
	ui.pass = puck("Pass", "PASS", "E", 32, 216, 124, rgb(60, 160, 104))
	ui.check = puck("Check", "TACKLE", "F", 218, 72, 124, RED)
	ui.checkRing = ui.check:FindFirstChildOfClass("UIStroke")
	ui.power = puck("Power", "POWER", "Q", 366, 14, 130, BLUE)
	local out = group("LeaveGroup", 0, 1, 30, -34, 170, 62)
	ui.leave = push(chunky(out, "Leave", "LEAVE", 0, 8, 160, 54, CREAM, INK, 32))

	local cap = group("Caption", 0.5, 0, 0, 168, 1180, 96) -- what the commentator says
	ui.captionBack = outline(round(box(cap, 0, 0, 1180, 96, INK), 16), GOLD, 4)
	ui.captionBack.BackgroundTransparency, ui.captionBack.Visible = 0.12, false
	text(ui.captionBack, "LIVE", 18, 28, 90, 40, 34, GOLD)
	ui.caption = text(cap, "", 116, 4, 1046, 88, 38, CREAM, BODY, "Left")
	ui.caption.TextWrapped = true
	local vox = group("VoiceGroup", 0, 1, 30, -124, 250, 62)
	ui.voice = push(chunky(vox, "Voice", "VOICE: ON", 0, 8, 210, 54, CREAM, INK, 30))
	ui.voiceInfo = inkText(text(vox, "", 0, -46, 700, 40, 26, GOLD, BODY, "Left"), 4)

	ui.match = { top, pow, act, out, cap }

	-- the training hall: how many goals you have, and a tip
	local tr = group("TrainingCard", 0.5, 0, 0, 30, 620, 150)
	tr.Visible = false
	ui.training = tr
	local sheet0 = outline(round(box(tr, 110, 0, 400, 84, INK), 16), GOLD, 5)
	text(sheet0, "TRAINING", 20, 0, 220, 84, 46, GOLD, nil, "Left")
	ui.trainGoals = text(sheet0, "GOALS 0", 200, 0, 182, 84, 40, CREAM, nil, "Right")
	ui.trainTip = inkText(text(tr, "", 0, 96, 620, 40, 28, CREAM, BODY), 4)

	-- the replay after a goal
	ui.bars = {}
	for i = 0, 1 do
		ui.bars[i + 1] = make("Frame", gui, { Name = "ReplayBar", AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.1), BackgroundColor3 = INK, BorderSizePixel = 0, Visible = false, ZIndex = 5 })
	end
	local rep = group("ReplayTag", 0, 0, 40, 130, 330, 90)
	rep.ZIndex = 6
	local sticker = outline(round(box(rep, 0, 0, 300, 80, RED), 14), CREAM, 5)
	round(box(sticker, 22, 26, 28, 28, CREAM), 14)
	text(sticker, "REPLAY", 64, 0, 230, 78, 56, CREAM, nil, "Left")
	rep.Visible = false
	ui.replay = rep

	-- the player of the match
	local pod = group("PodiumCard", 0.5, 1, 0, -40, 980, 250)
	pod.Visible, pod.ZIndex = false, 6
	ui.podium = pod
	local sheet_ = outline(round(box(pod, 0, 44, 980, 200, INK), 22), CREAM, 6)
	local ribbon = outline(round(box(pod, 240, 4, 500, 68, RED), 12), INK, 5)
	ribbon.Rotation = -2
	text(ribbon, "PLAYER OF THE MATCH", 0, 0, 500, 67, 48, CREAM)
	ui.podiumName = text(sheet_, "", 20, 30, 940, 108, 104, GOLD)
	ui.podiumInfo = text(sheet_, "", 20, 140, 940, 44, 33, CREAM, BODY)

	local msg = group("Message", 0.5, 0.29, 0, 0, 1200, 190)
	ui.message = inkText(text(msg, "", 0, 0, 1200, 130, 124, CREAM), 9)
	ui.message.TextScaled = true -- long team names get a little smaller
	make("UITextSizeConstraint", ui.message, { MaxTextSize = 124 })
	ui.sub = inkText(text(msg, "", 0, 128, 1200, 50, 38, GOLD), 5)

	-- ------------------------------------------------ in the lobby
	local lob = group("LobbyBar", 0.5, 1, 0, -44, 560, 190)
	ui.lobby = lob
	ui.play = push(chunky(lob, "Play", "PLAY", 80, 20, 400, 112, RED, CREAM, 88))
	ui.playInfo = inkText(text(lob, "3 VS 3", 0, 144, 560, 40, 30, CREAM), 4)

	local left = group("SpinButton", 0, 0.45, 30, 0, 190, 200)
	ui.spinGroup = left
	ui.open = push(chunky(left, "OpenSpin", "", 0, 20, 170, 158, GOLD, INK, 50))
	box(ui.open, 52, 24, 62, 84, INK).Rotation = -14 -- a little hand of cards
	local mini = outline(round(box(ui.open, 58, 18, 62, 84, CREAM), 8), INK, 4)
	mini.Rotation = 8
	box(mini, 8, 8, 46, 42, RED)
	box(mini, 8, 58, 46, 8, INK)
	text(ui.open, "SPIN", 0, 102, 170, 54, 48)
	ui.badge = outline(round(text(left, "10", 138, -6, 58, 58, 34, CREAM), 29), CREAM, 4)
	ui.badge.BackgroundColor3, ui.badge.BackgroundTransparency = RED, 0

	local nam = group("NameButton", 0, 0.45, 30, 150, 190, 74)
	ui.openName = push(chunky(nam, "OpenName", "NAME", 0, 14, 170, 56, BLUE, CREAM, 40))
	ui.nameGroup = nam

	-- ------------------------------------------------ pick a name
	local shade = make("Frame", gui, { Name = "NameMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 20, Active = true })
	ui.nameMenu = shade
	local sheet = group("Sheet", 0.5, 0.5, 0, 0, 820, 520, shade)
	local paper = outline(round(box(sheet, 0, 0, 820, 520, CREAM), 20), INK, 7)
	box(paper, 60, 108, 380, 16, RED).Rotation = -2
	text(paper, "PICK A NAME", 56, 24, 700, 90, 84, INK, nil, "Left")
	text(paper, "The commentator will shout it when you score!", 60, 132, 700, 36, 27, rgb(74, 88, 104), BODY, "Left")
	ui.nameBox = outline(round(text(paper, "", 56, 186, 708, 92, 60, INK, nil, nil, "TextBox"), 14), INK, 5)
	ui.nameBox.Name, ui.nameBox.BackgroundColor3, ui.nameBox.BackgroundTransparency = "NameBox", Color3.new(1, 1, 1), 0
	ui.nameBox.PlaceholderText, ui.nameBox.PlaceholderColor3, ui.nameBox.ClearTextOnFocus = "TYPE HERE", rgb(160, 168, 176), false
	ui.nameInfo = text(paper, "", 56, 290, 708, 34, 25, INK, BODY)
	ui.nameOk = push(chunky(paper, "NameOk", "LET'S GO", 290, 372, 474, 100, GOLD, INK, 70))
	ui.nameSkip = push(chunky(paper, "NameSkip", "SKIP", 56, 372, 200, 100, CREAM, INK, 50))

	-- ------------------------------------------------ style draft (spin menu)
	local menu = make("Frame", gui, { Name = "SpinMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(222, 237, 245), BorderSizePixel = 0, Visible = false, ZIndex = 10, Active = true })
	ui.menu = menu
	local stage = group("Stage", 0.5, 0.5, 0, 0, 1920, 1080, menu)
	-- rink paint
	local pale, paleBlue = rgb(236, 158, 162), rgb(146, 180, 224)
	box(stage, 300, -1000, 40, 3000, paleBlue)
	box(stage, 1580, -1000, 40, 3000, paleBlue)
	outline(round(box(stage, 560, 50, 800, 800, CREAM, 1), 400), pale, 16)
	box(stage, 952, -1000, 16, 3000, pale)
	for _, p in { { 120, 220, 9 }, { 1650, 660, -14 }, { 420, 690, 24 }, { 1380, 180, 18 }, { 1180, 900, -8 } } do
		box(stage, p[1], p[2], 220, 4, Color3.new(1, 1, 1)).Rotation = p[3] -- skate marks
	end
	-- title
	box(stage, 64, 128, 430, 18, RED).Rotation = -2
	text(stage, "STYLE DRAFT", 70, 34, 700, 110, 112, INK, nil, "Left")
	text(stage, "A new card replaces the style you use now.", 72, 152, 700, 34, 27, rgb(74, 88, 104), BODY, "Left")
	text(stage, `Get one you already have: {config.SAME_STYLE} coins back!`, 72, 186, 700, 34, 27, rgb(74, 88, 104), BODY, "Left")
	local left_ = outline(round(box(stage, 1530, 34, 136, 136, INK), 68), rgb(66, 80, 98), 6)
	ui.spins = text(left_, "10", 0, 4, 136, 92, 76, CREAM)
	text(left_, "COINS", 0, 84, 136, 32, 27, GOLD)
	ui.moreCoins = push(chunky(stage, "SpinMoreCoins", "+", 1640, 128, 54, 52, rgb(60, 160, 104), CREAM, 50))
	ui.close = push(chunky(stage, "Close", "X", 1740, 62, 96, 88, RED, CREAM, 60))

	-- the cards slide along this strip
	ui.strip = box(stage, 0, 460, 0, 0, CREAM, 1)
	ui.strip.Name = "Strip"
	for _, y in { 232, 656 } do -- pointers
		local d = outline(round(box(stage, 939, y, 42, 42, GOLD), 6), INK, 6)
		d.Rotation = 45
	end
	ui.headline = inkText(text(stage, "", 360, 84, 1200, 120, 112, GOLD), 9)

	-- the level of the style you use
	ui.styleLevel = text(stage, "", 510, 704, 900, 34, 29, INK, BODY)
	local track = outline(round(box(stage, 760, 742, 400, 16, INK), 8), INK, 4)
	ui.styleXp = round(box(track, 0, 0, 400, 16, GOLD), 8)
	ui.styleTrack = track

	-- locker
	local lock = outline(round(box(stage, 70, 770, 470, 240, CREAM), 18), INK, 6)
	local tag = outline(round(box(lock, 24, -26, 170, 52, BLUE), 10), INK, 5)
	text(tag, "LOCKER", 0, 0, 170, 52, 36, CREAM)
	ui.lockerArt = outline(round(box(lock, 24, 48, 166, 166, rgb(222, 212, 190)), 12), INK, 4)
	ui.lockerIcon = box(ui.lockerArt, 0, 0, 166, 166, CREAM, 1)
	ui.stored = text(lock, "EMPTY", 210, 40, 246, 50, 42, INK, nil, "Left")
	local hint = text(lock, "Keep one style safe here", 210, 86, 246, 32, 20, rgb(74, 88, 104), BODY, "Left")
	hint.Name = "Hint"
	ui.swap = push(chunky(lock, "Swap", "SWAP", 210, 146, 232, 68, BLUE, CREAM, 44))

	-- spin button and guarantee
	ui.spin = push(chunky(stage, "SpinNow", "SPIN", 660, 782, 600, 136, GOLD, INK, 104))
	local bar = outline(round(box(stage, 660, 944, 600, 26, INK), 13), INK, 5)
	ui.pityBar = round(box(bar, 0, 0, 600, 26, GOLD), 13)
	ui.pity = text(stage, "", 610, 976, 700, 40, 25, INK, BODY)

	-- chances
	local odds = outline(round(box(stage, 1380, 770, 470, 240, CREAM), 18), INK, 6)
	local tag2 = outline(round(box(odds, 24, -26, 190, 52, RED), 10), INK, 5)
	text(tag2, "CHANCES", 0, 0, 190, 52, 36, CREAM)
	ui.odds = {} -- every style has its own line: Roblox wants the true chance of every single thing
	for i, id in config.STYLE_ORDER do
		local s = config.STYLES[id]
		local x, y = if i <= 5 then 18 else 244, 36 + (i - 1) % 5 * 39
		outline(round(box(odds, x, y + 8, 18, 18, HUD.rgb(config.RARITIES[s.rarity].color)), 4), INK, 3)
		text(odds, string.upper(s.name), x + 28, y, 120, 36, 24, INK, nil, "Left")
		ui.odds[id] = text(odds, "", x + 110, y, 98, 36, 21, INK, BODY, "Right")
	end
	ui.bonus = text(stage, "", 1380, 1014, 470, 60, 18, INK, BODY)
	ui.bonus.TextWrapped = true
	return ui
end

return HUD
