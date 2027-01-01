-- The gear shop, the daily quests, the rank card and the small messages that slide in.
local Shared = script.Parent
local Config = require(Shared.Config)
local Progress = require(Shared.Progress)
local HUD = require(Shared.HUD)
local Look = require(Shared.Look)
local CrewMenu = require(Shared.CrewMenu)
local CoinShop = require(Shared.CoinShop)
local K = HUD.kit
local INK, CREAM, GOLD, RED, BLUE = HUD.INK, HUD.CREAM, HUD.GOLD, HUD.RED, HUD.BLUE
local GREEN, GREY, PAPER = Color3.fromRGB(60, 160, 104), Color3.fromRGB(74, 88, 104), Color3.fromRGB(232, 222, 200)
local KIND_COLORS = { Stick = RED, Helmet = BLUE, Jersey = GREEN, Trail = Color3.fromRGB(150, 62, 200), Dance = Color3.fromRGB(238, 120, 44) }
local Menus = {}

local function view(parent, x, y, w, h, from, at, fov)
	local v = K.make("ViewportFrame", parent, {
		Name = "Doll", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(176, 180, 196), LightColor = Color3.fromRGB(255, 248, 232), LightDirection = Vector3.new(0.5, -1, -1),
	})
	local cam = K.make("Camera", v, { FieldOfView = fov or 30, CFrame = CFrame.lookAt(from, at) })
	v.CurrentCamera = cam
	return v, cam
end

-- ui: from HUD.build. ctx: remotes, get() -> profile, set(profile), sound(id, volume, pitch), playing(), busy()
function Menus.new(gui, ui, ctx)
	local self = { open = nil }
	local kind, chosen = 1, nil
	local dollStep, dollDance = nil, nil
	local function call(...)
		local ok, answer = pcall(ctx.remotes.Menu.InvokeServer, ctx.remotes.Menu, ...)
		if ok and answer then
			ctx.set(answer)
		end
	end

	-- ------------------------------------------------ the rank card
	local rank = ui.group("RankCard", 0, 0, 30, 30, 430, 150)
	local card = K.outline(K.round(K.box(rank, 0, 0, 430, 136, CREAM), 18), INK, 6)
	local medal = K.outline(K.round(K.box(card, 16, 18, 100, 100, GOLD), 50), INK, 5)
	local letter = K.inkText(K.text(medal, "B", 0, 0, 100, 96, 68, CREAM), 4)
	local rankName = K.text(card, "", 134, 10, 200, 48, 44, INK, nil, "Left")
	local rankInfo = K.text(card, "", 134, 54, 284, 28, 20, GREY, HUD.BODY, "Left")
	local bar = K.outline(K.round(K.box(card, 134, 92, 278, 22, INK), 11), INK, 4)
	local fill = K.round(K.box(bar, 0, 0, 278, 22, GOLD), 11)
	local purse = ui.group("Purse", 0, 0, 480, 42, 300, 76)
	local coin = K.outline(K.round(K.box(purse, 0, 0, 214, 68, INK), 34), CREAM, 4)
	K.outline(K.round(K.box(coin, 9, 9, 50, 50, GOLD), 25), Color3.fromRGB(190, 130, 14), 4)
	K.text(coin, "C", 9, 8, 50, 50, 36, Color3.fromRGB(140, 92, 6))
	local coins = K.text(coin, "0", 70, 0, 130, 66, 46, CREAM, nil, "Left")
	coins.Name = "Coins"
	local more = ui.push(K.chunky(purse, "MoreCoins", "+", 226, 12, 58, 54, GREEN, CREAM, 52))

	-- ------------------------------------------------ two buttons in the town
	local side = ui.group("SideButtons", 1, 0.45, -30, 0, 190, 440)
	local openGear = ui.push(K.chunky(side, "OpenGear", "GEAR", 20, 14, 170, 112, RED, CREAM, 62))
	local openQuests = ui.push(K.chunky(side, "OpenQuests", "QUESTS", 20, 160, 170, 112, BLUE, CREAM, 52))
	local openTeam = ui.push(K.chunky(side, "OpenTeam", "TEAM", 20, 306, 170, 112, GREEN, CREAM, 62))
	local ready = K.outline(K.round(K.text(side, "", 2, 126, 54, 54, 36, INK), 27), CREAM, 4)
	ready.BackgroundColor3, ready.BackgroundTransparency, ready.Name = GOLD, 0, "QuestBadge"

	-- ------------------------------------------------ messages that slide in
	local toasts = ui.group("Toasts", 0, 0, 30, 276, 620, 200)
	toasts.ZIndex = 30
	local lines = {}
	local function drawToasts()
		for i, l in lines do
			l.frame.Position = UDim2.fromOffset(0, (i - 1) * 68)
		end
	end
	function self.toast(text, what)
		local color = if what == "Quest" then BLUE elseif what == "Rank" then RED elseif what == "Bad" then GREY else GOLD
		local f = K.outline(K.round(K.box(toasts, 0, 0, 620, 62, INK), 14), color, 4)
		f.Name = "Toast"
		f.BackgroundTransparency = 0.1
		local t = K.text(f, text, 20, 0, 586, 60, 28, if what == "Bad" then CREAM else color:Lerp(Color3.new(1, 1, 1), 0.35), HUD.BODY, "Left")
		t.TextScaled = true
		K.make("UITextSizeConstraint", t, { MaxTextSize = 28 })
		local line = { frame = f }
		table.insert(lines, line)
		if #lines > 3 then
			table.remove(lines, 1).frame:Destroy()
		end
		drawToasts()
		ctx.sound("electronicpingshort.wav", 0.18, if what == "Rank" then 1.8 else 1.3)
		task.delay(4.5, function()
			local i = table.find(lines, line)
			if i then
				table.remove(lines, i)
				f:Destroy()
				drawToasts()
			end
		end)
	end

	local crew = CrewMenu.new(gui, ui, { remotes = ctx.remotes, get = ctx.get, set = ctx.set, toast = self.toast, sound = ctx.sound, playing = ctx.playing })
	self.invite = crew.invite
	local bank = CoinShop.new(gui, ui, { remotes = ctx.remotes })
	self.bank = bank.open

	-- ------------------------------------------------ the gear shop
	local shop = K.make("Frame", gui, { Name = "GearMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(34, 48, 72), BorderSizePixel = 0, Visible = false, ZIndex = 12, Active = true })
	local stage = ui.group("GearStage", 0.5, 0.5, 0, 0, 1920, 1080, shop)
	K.box(stage, -1000, 700, 620 + 1000, 2000, Color3.fromRGB(205, 226, 240)) -- ice under the skater
	K.box(stage, -1000, 694, 620 + 1000, 10, RED)
	local sheet = K.outline(K.round(K.box(stage, 640, 40, 1216, 1000, CREAM), 24), INK, 8)
	K.text(stage, "GEAR", 70, 30, 300, 100, 104, CREAM, nil, "Left")
	local shopPurse = K.outline(K.round(K.box(stage, 304, 48, 230, 68, INK), 34), CREAM, 4)
	K.outline(K.round(K.box(shopPurse, 9, 9, 50, 50, GOLD), 25), Color3.fromRGB(190, 130, 14), 4)
	K.text(shopPurse, "C", 9, 8, 50, 50, 36, Color3.fromRGB(140, 92, 6))
	local shopCoins = K.text(shopPurse, "0", 70, 0, 150, 66, 46, CREAM, nil, "Left")
	local shopMore = ui.push(K.chunky(stage, "ShopMoreCoins", "+", 546, 60, 54, 52, GREEN, CREAM, 50))
	local dollBox = K.box(stage, 30, 140, 590, 760, CREAM, 1)
	local wearName = K.inkText(K.text(stage, "", 30, 900, 590, 60, 54, CREAM), 5)
	K.text(stage, "Goals, wins and quests give you coins!", 30, 968, 590, 36, 27, INK, HUD.BODY)
	local closeShop = ui.push(K.chunky(sheet, "GearClose", "X", 1112, 24, 80, 74, RED, CREAM, 52))
	local tabs = {}
	for i, g in Config.GEAR do
		local b = ui.push(K.chunky(sheet, "Tab" .. g.id, g.name, 28 + (i - 1) * 214, 28, 202, 68, KIND_COLORS[g.id], CREAM, if #g.name > 9 then 29 else 38))
		tabs[i] = b
	end
	local grid = K.box(sheet, 28, 128, 1160, 700, CREAM, 1)
	local action = ui.push(K.chunky(sheet, "GearAction", "WEAR IT", 358, 872, 500, 104, GOLD, INK, 66))

	local function gearNow()
		local p = ctx.get()
		local gear = table.clone(p.gear)
		if chosen then
			gear[Config.GEAR[kind].id] = chosen
		end
		return gear
	end
	local function drawDoll()
		dollBox:ClearAllChildren()
		local id = Config.GEAR[kind].id
		local v, cam = view(dollBox, 0, 0, 590, 760, Vector3.new(4.6, 4.6, -15), Vector3.new(0, 3.9, 0), 34)
		dollStep = Look.doll(v, 1, 7, nil, gearNow())
		dollDance = if id == "Dance" then gearNow().Dance elseif id == "Jersey" then "ArmsUp" else nil
		if dollDance == "IceMachine" then
			cam.CFrame = CFrame.lookAt(Vector3.new(9, 8, -23), Vector3.new(0, 5.4, 0))
			for _, q in Look.machine(v, 1) do
				q.p.CFrame = q.cf
			end
		end
	end
	local function picture(parent, id, item)
		local p = ctx.get()
		if id == "Trail" then
			local t = K.outline(K.round(K.box(parent, 24, 70, 300, 46, Color3.new(1, 1, 1)), 23), INK, 4)
			K.make("UIGradient", t, { Color = Look.trail(item.id) })
			K.outline(K.round(K.box(parent, 282, 56, 72, 72, INK), 36), CREAM, 4)
			return
		end
		local gear = table.clone(p.gear)
		gear[id] = item.id
		local v, cam
		if id == "Stick" then
			v = view(parent, 60, 4, 250, 184, Vector3.new(6.2, 2.6, -5), Vector3.new(0.7, 1.7, -1.9), 32)
			Look.doll(v, 1, 7, nil, gear, { "Stick", "Blade" })
		elseif id == "Helmet" then
			v = view(parent, 60, 4, 250, 184, Vector3.new(3, 7.4, -9), Vector3.new(0, 6.5, -0.6), 21)
			Look.doll(v, 1, 7, nil, gear, { "Head" })
		elseif id == "Jersey" then
			v = view(parent, 60, 4, 250, 184, Vector3.new(3, 5.2, -11), Vector3.new(0, 4.6, 0), 24)
			local step = Look.doll(v, 1, 7, nil, gear, { "Chest", "ArmR", "ArmL", "ForeR", "ForeL" })
			for _ = 1, 26 do -- arms up, so you see the whole shirt
				step(1 / 30, "ArmsUp")
			end
		else
			v, cam = view(parent, 60, 4, 250, 184, Vector3.new(4, 5, -16), Vector3.new(0, 4.2, 0), if item.id == "IceMachine" then 40 else 29)
			local step = Look.doll(v, 1, 7, nil, gear)
			for _ = 1, 26 do
				step(1 / 30, item.id)
			end
			if item.id == "IceMachine" then
				cam.CFrame = CFrame.lookAt(Vector3.new(8, 8, -20), Vector3.new(0, 6.2, 0))
				for _, q in Look.machine(v, 1) do
					q.p.CFrame = q.cf
				end
			end
		end
	end
	local function drawShop(onlyState)
		local p = ctx.get()
		if not p then
			return
		end
		local g = Config.GEAR[kind]
		shopCoins.Text = tostring(p.coins)
		if not onlyState then
			for i, b in tabs do
				b.TextTransparency = if i == kind then 0 else 0.35
				b.BackgroundTransparency = if i == kind then 0 else 0.35
			end
		end
		grid:ClearAllChildren()
		for i, item in g.items do
			local x, y = (i - 1) % 3 * 390, (i - 1) // 3 * 352
			local wearing, mine = p.gear[g.id] == item.id, Progress.owns(Config, p, g.id, item.id)
			local b = K.round(K.text(grid, "", x + 6, y + 8, 368, 330, 10, INK, nil, nil, "TextButton"), 18)
			b.Name, b.BackgroundColor3, b.BackgroundTransparency, b.AutoButtonColor = "Item" .. item.id, if chosen == item.id then Color3.fromRGB(255, 232, 160) else PAPER, 0, true
			K.outline(b, if chosen == item.id then GOLD else INK, if chosen == item.id then 8 else 4)
			picture(b, g.id, item)
			K.text(b, string.upper(item.name), 0, 196, 368, 54, 42, INK)
			local tag = K.round(K.box(b, 74, 258, 220, 52, if wearing then GREEN elseif mine then BLUE else INK), 14)
			K.text(tag, if wearing then "ON" elseif mine then "YOURS" else tostring(item.price) .. " COINS", 0, 0, 220, 52, 34, if wearing or mine then CREAM else GOLD)
			b.Activated:Connect(function()
				if chosen ~= item.id then
					chosen = item.id
					drawShop(true)
					drawDoll()
				end
			end)
		end
		local item = Progress.item(Config, g.id, chosen or p.gear[g.id])
		wearName.Text = string.upper(item.name)
		local wearing, mine = p.gear[g.id] == item.id, Progress.owns(Config, p, g.id, item.id)
		action.Text = if wearing then "YOU WEAR IT" elseif mine then "WEAR IT" elseif p.coins >= item.price then `BUY  {item.price}` else `NEED {item.price - p.coins} MORE`
		action.BackgroundColor3 = if wearing then GREEN elseif mine or p.coins >= item.price then GOLD else Color3.fromRGB(170, 176, 184)
	end
	local function showShop(i)
		kind, chosen = i, ctx.get().gear[Config.GEAR[i].id]
		drawShop()
		drawDoll()
	end
	for i, b in tabs do
		b.Activated:Connect(function()
			showShop(i)
		end)
	end
	action.Activated:Connect(function()
		local p, id = ctx.get(), Config.GEAR[kind].id
		if not p or not chosen or p.gear[id] == chosen then
			return
		end
		local item = Progress.item(Config, id, chosen)
		if Progress.owns(Config, p, id, chosen) then
			call("Wear", id, chosen)
		elseif p.coins >= item.price then
			call("Buy", id, chosen)
			ctx.sound("unsheath.wav", 0.5, 1.3)
		end
		drawShop(true)
	end)

	-- ------------------------------------------------ quests and ranks
	local shade = K.make("Frame", gui, { Name = "QuestMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 12, Active = true })
	local desk = ui.group("QuestSheet", 0.5, 0.5, 0, 0, 1240, 860, shade)
	local paper = K.outline(K.round(K.box(desk, 0, 0, 1240, 860, CREAM), 22), INK, 8)
	K.box(paper, 50, 104, 420, 16, BLUE).Rotation = -2
	K.text(paper, "TODAY'S QUESTS", 48, 20, 800, 90, 84, INK, nil, "Left")
	K.text(paper, "Three new ones every day.", 52, 126, 700, 34, 26, GREY, HUD.BODY, "Left")
	local closeQuests = ui.push(K.chunky(paper, "QuestClose", "X", 1132, 26, 80, 74, RED, CREAM, 52))
	local rows = {}
	for i = 1, 3 do
		local y = 176 + (i - 1) * 142
		local row = K.outline(K.round(K.box(paper, 48, y, 1144, 126, PAPER), 16), INK, 4)
		local r = { title = K.text(row, "", 26, 8, 700, 54, 42, INK, nil, "Left"), count = K.text(row, "", 590, 66, 130, 42, 32, INK, nil, "Left"), prize = K.text(row, "", 730, 8, 190, 110, 26, GREY, HUD.BODY) }
		r.prize.TextWrapped = true
		local b = K.outline(K.round(K.box(row, 26, 74, 540, 28, INK), 14), INK, 4)
		r.fill = K.round(K.box(b, 0, 0, 540, 28, GOLD), 14)
		r.claim = ui.push(K.chunky(row, "Claim" .. i, "CLAIM", 934, 32, 186, 76, GREEN, CREAM, 44))
		r.claim.Activated:Connect(function()
			call("Claim", i)
			ctx.sound("unsheath.wav", 0.5, 1.3)
		end)
		rows[i] = r
	end
	K.text(paper, "RANKS", 48, 606, 300, 60, 54, INK, nil, "Left")
	local steps = {}
	for i, r in Config.RANKS do
		local x = 48 + (i - 1) * 192
		local color = HUD.rgb(r.color)
		local box = K.outline(K.round(K.box(paper, x, 676, 180, 140, color), 16), INK, 4)
		K.inkText(K.text(box, string.upper(r.name), 0, 20, 180, 60, 40, CREAM), 3)
		K.text(box, if r.from == 0 then "START" else `{r.from} points`, 0, 82, 180, 36, 25, INK, HUD.BODY)
		steps[i] = box
	end

	local function drawQuests()
		local p = ctx.get()
		if not p then
			return
		end
		for i, r in rows do
			local q = p.quests[i]
			local rule = q and Config.QUESTS[q.id]
			if rule then
				local done = q.have >= rule.need
				r.title.Text = string.format(rule.text, rule.need)
				r.count.Text = `{q.have} / {rule.need}`
				r.fill.Size = UDim2.fromScale(math.clamp(q.have / rule.need, 0.05, 1), 1)
				r.fill.BackgroundColor3 = if done then GREEN else GOLD
				r.prize.Text = `{rule.coins} coins`
				r.claim.Text = if q.got then "DONE" elseif done then "CLAIM" else "..."
				r.claim.BackgroundColor3 = if q.got then GREY elseif done then GREEN else Color3.fromRGB(196, 190, 176)
			end
		end
	end

	-- ------------------------------------------------ keeping everything up to date
	function self.refresh()
		local p = ctx.get()
		if not p or not p.gear then
			return
		end
		local n, r, after = Progress.rank(Config, p.points)
		local color = HUD.rgb(r.color)
		medal.BackgroundColor3, fill.BackgroundColor3 = color, color
		letter.Text, rankName.Text = string.upper(r.name:sub(1, 1)), string.upper(r.name)
		rankInfo.Text = if after then `{after.from - p.points} points to {after.name}` else `{p.points} points. The top!`
		fill.Size = UDim2.fromScale(if after then math.clamp((p.points - r.from) / (after.from - r.from), 0.06, 1) else 1, 1)
		coins.Text = tostring(p.coins)
		local free = 0
		for _, q in p.quests do
			if not q.got and q.have >= Config.QUESTS[q.id].need then
				free += 1
			end
		end
		ready.Text, ready.Visible = "!", free > 0
		for i, box in steps do
			box.BackgroundTransparency = if i <= n then 0 else 0.6
		end
		if shop.Visible then
			drawShop(true)
		end
		drawQuests()
		crew.refresh()
	end
	function self.visible(on) -- the town's buttons
		rank.Visible, purse.Visible, side.Visible = on, on, on
		crew.showOffer()
		if not on then
			shop.Visible, shade.Visible = false, false
			crew.hide()
			bank.hide()
		end
	end
	function self.isOpen()
		return shop.Visible or shade.Visible or crew.isOpen() or bank.isOpen()
	end
	function self.step(dt)
		if shop.Visible and dollStep then
			dollStep(dt, dollDance)
		end
		crew.step(dt)
	end
	openGear.Activated:Connect(function()
		if ctx.get() and not self.isOpen() and not ctx.busy() then
			showShop(kind)
			shop.Visible = true
		end
	end)
	openQuests.Activated:Connect(function()
		if ctx.get() and not self.isOpen() and not ctx.busy() then
			drawQuests()
			shade.Visible = true
			call("Look")
		end
	end)
	more.Activated:Connect(function()
		if ctx.get() and not self.isOpen() and not ctx.busy() then
			bank.open()
		end
	end)
	shopMore.Activated:Connect(bank.open)
	openTeam.Activated:Connect(function()
		if ctx.get() and not self.isOpen() and not ctx.busy() then
			crew.open()
		end
	end)
	closeShop.Activated:Connect(function()
		shop.Visible = false
		dollBox:ClearAllChildren()
		grid:ClearAllChildren()
		dollStep = nil
	end)
	closeQuests.Activated:Connect(function()
		shade.Visible = false
	end)
	return self
end

return Menus
