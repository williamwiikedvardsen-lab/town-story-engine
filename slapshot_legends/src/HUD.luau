-- Builds everything you see on the screen. Returns the pieces the Client script updates.
local HUD = {}
local DARK, WHITE = Color3.fromRGB(16, 20, 34), Color3.new(1, 1, 1)
HUD.RED, HUD.BLUE = Color3.fromRGB(235, 52, 62), Color3.fromRGB(40, 120, 255)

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
local function text(parent, str, x, y, w, h, size, color, class)
	local o = make(class or "TextLabel", parent, {
		Text = str, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextSize = size,
		TextColor3 = color or WHITE, Font = Enum.Font.GothamBlack, BackgroundTransparency = 1, BorderSizePixel = 0,
	})
	return o
end
local function box(parent, x, y, w, h, color, alpha)
	return make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
		BackgroundTransparency = alpha or 0, BorderSizePixel = 0,
	})
end

function HUD.rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

function HUD.build(gui, config)
	local ui = { scales = {} }
	local function group(name, ax, ay, ox, oy, w, h)
		local g = make("Frame", gui, {
			Name = name, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.new(ax, ox, ay, oy),
			Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0,
		})
		table.insert(ui.scales, make("UIScale", g, { Scale = 1 }))
		return g
	end
	-- score
	local top = group("Score", 0.5, 0, 0, 14, 560, 92)
	local red = round(box(top, 0, 0, 200, 84, HUD.RED), 18)
	local blue = round(box(top, 360, 0, 200, 84, HUD.BLUE), 18)
	text(red, "RED", 14, 0, 90, 84, 30)
	text(blue, "BLUE", 92, 0, 100, 84, 30)
	ui.red, ui.blue = text(red, "0", 110, 0, 80, 84, 58), text(blue, "0", 10, 0, 80, 84, 58)
	local mid = outline(round(box(top, 190, 0, 180, 92, DARK), 18), WHITE, 3)
	ui.time = text(mid, "3:00", 0, 0, 180, 92, 48)

	-- big message
	local msg = group("Message", 0.5, 0.3, 0, 0, 1000, 150)
	ui.message = text(msg, "", 0, 0, 1000, 100, 88)
	make("UIStroke", ui.message, { Color = DARK, Thickness = 6 })
	ui.sub = text(msg, "", 0, 100, 1000, 44, 32)
	make("UIStroke", ui.sub, { Color = DARK, Thickness = 3 })

	-- power card + charge bar
	local pow = group("Power", 0.5, 1, 0, -20, 460, 132)
	local bar = outline(round(box(pow, 30, 0, 400, 20, DARK, 0.2), 10), WHITE, 2)
	ui.charge = round(box(bar, 0, 0, 400, 20, Color3.fromRGB(255, 200, 50)), 10)
	ui.charge.Size = UDim2.fromScale(0, 1)
	ui.chargeBar = bar
	ui.card = outline(round(box(pow, 0, 34, 460, 92, DARK, 0.1), 18), WHITE, 3)
	ui.cardStroke = ui.card:FindFirstChildOfClass("UIStroke")
	ui.style = text(ui.card, "FLASH", 20, 8, 420, 42, 34)
	ui.style.TextXAlignment = Enum.TextXAlignment.Left
	ui.info = text(ui.card, "", 20, 50, 420, 30, 19, Color3.fromRGB(190, 200, 220))
	ui.info.TextXAlignment = Enum.TextXAlignment.Left
	ui.cool = text(ui.card, "READY", 300, 8, 142, 42, 26, Color3.fromRGB(110, 255, 140))
	ui.cool.TextXAlignment = Enum.TextXAlignment.Right

	-- action buttons (mouse, touch and keyboard)
	local act = group("Actions", 1, 1, -24, -24, 360, 320)
	local function round_button(name, key, x, y, d, color)
		local b = outline(round(text(act, name, x, y, d, d, d * 0.17, WHITE, "TextButton"), d), WHITE, 3)
		b.BackgroundColor3, b.BackgroundTransparency, b.AutoButtonColor = color, 0.15, true
		text(b, key, 0, d * 0.62, d, 22, 16, Color3.fromRGB(225, 230, 245))
		return b
	end
	ui.shoot = round_button("SHOOT", "HOLD CLICK", 200, 160, 156, Color3.fromRGB(240, 130, 20))
	ui.pass = round_button("PASS", "E", 70, 200, 112, Color3.fromRGB(30, 160, 90))
	ui.check = round_button("CHECK", "F", 110, 76, 112, Color3.fromRGB(200, 50, 60))
	ui.power = round_button("POWER", "Q", 236, 26, 120, Color3.fromRGB(125, 60, 230))

	-- spin button
	local left = group("SpinButton", 0, 0.42, 20, 0, 190, 84)
	ui.open = outline(round(text(left, "SPIN", 0, 0, 190, 84, 34, WHITE, "TextButton"), 20), WHITE, 3)
	ui.open.BackgroundColor3, ui.open.BackgroundTransparency = Color3.fromRGB(150, 60, 240), 0
	ui.badge = outline(round(text(left, "10", 150, -16, 54, 44, 24), 22), WHITE, 3)
	ui.badge.BackgroundColor3, ui.badge.BackgroundTransparency = HUD.RED, 0

	-- spin menu
	local menu = group("SpinMenu", 0.5, 0.5, 0, 0, 940, 640)
	ui.menu = menu
	menu.Visible = false
	menu.ZIndex = 5
	local m = outline(round(box(menu, 0, 0, 940, 640, DARK, 0.03), 26), Color3.fromRGB(150, 60, 240), 5)
	text(m, "SPIN FOR A STYLE", 0, 18, 940, 54, 44)
	ui.close = round(text(m, "X", 866, 18, 54, 54, 30, WHITE, "TextButton"), 14)
	ui.close.BackgroundColor3, ui.close.BackgroundTransparency = HUD.RED, 0
	local reel = outline(round(box(m, 40, 92, 500, 250, Color3.fromRGB(30, 36, 60)), 20), WHITE, 4)
	ui.reelStroke = reel:FindFirstChildOfClass("UIStroke")
	ui.reel = text(reel, "FLASH", 0, 56, 500, 80, 62)
	ui.reelRarity = text(reel, "COMMON", 0, 20, 500, 36, 24)
	ui.reelInfo = text(reel, "", 20, 146, 460, 70, 22, Color3.fromRGB(200, 210, 230))
	ui.reelInfo.TextWrapped = true
	ui.spin = outline(round(text(m, "SPIN (10)", 40, 366, 500, 92, 42, WHITE, "TextButton"), 20), WHITE, 3)
	ui.spin.BackgroundColor3, ui.spin.BackgroundTransparency = Color3.fromRGB(40, 180, 90), 0
	ui.pity = text(m, "", 40, 466, 500, 30, 19, Color3.fromRGB(255, 196, 46))
	local store = round(box(m, 40, 508, 500, 100, Color3.fromRGB(30, 36, 60)), 16)
	text(store, "STORED STYLE", 20, 14, 260, 26, 17, Color3.fromRGB(170, 180, 205)).TextXAlignment = Enum.TextXAlignment.Left
	ui.stored = text(store, "EMPTY", 20, 44, 270, 40, 30)
	ui.stored.TextXAlignment = Enum.TextXAlignment.Left
	ui.swap = round(text(store, "SWAP", 320, 18, 160, 64, 28, WHITE, "TextButton"), 14)
	ui.swap.BackgroundColor3, ui.swap.BackgroundTransparency = HUD.BLUE, 0
	-- the chances
	local y = 92
	for i, r in config.RARITIES do
		local names = {}
		for _, id in config.STYLE_ORDER do
			if config.STYLES[id].rarity == i then
				table.insert(names, config.STYLES[id].name)
			end
		end
		local row = round(box(m, 570, y, 330, 94, Color3.fromRGB(30, 36, 60)), 14)
		round(box(row, 0, 0, 10, 94, HUD.rgb(r.color)), 5)
		text(row, string.upper(r.name), 26, 10, 200, 34, 24, HUD.rgb(r.color)).TextXAlignment = Enum.TextXAlignment.Left
		text(row, `{r.chance}%`, 210, 10, 104, 34, 24).TextXAlignment = Enum.TextXAlignment.Right
		local n = text(row, table.concat(names, ", "), 26, 46, 290, 36, 17, Color3.fromRGB(190, 200, 220))
		n.TextXAlignment = Enum.TextXAlignment.Left
		y += 104
	end
	return ui
end

return HUD
