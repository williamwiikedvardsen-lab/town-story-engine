-- Everything on the player's screen: Zs, speed, hints, the shop and the big "you got..." banner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.Rules)
local Fx = require(script.Parent.Fx)
local Monsters = require(script.Parent.Monsters)

local me = Players.LocalPlayer
local Remotes = ReplicatedStorage.Remotes
local Screen = {}

local rgb = Color3.fromRGB
local INK, WHITE, LILAC = rgb(48, 34, 92), rgb(255, 255, 255), rgb(150, 125, 240)
local GREEN, RED, GREY, YELLOW = rgb(105, 220, 120), rgb(255, 95, 110), rgb(150, 145, 175), rgb(255, 210, 80)

local function make(class, parent, properties)
	local object = Instance.new(class)
	for name, value in properties do
		object[name] = value
	end
	object.Parent = parent
	return object
end

local function tween(object, seconds, style, goal, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle[style], direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function panel(parent, color, properties)
	properties.BackgroundColor3 = color
	properties.BorderSizePixel = 0
	local frame = make("Frame", parent, properties)
	make("UICorner", frame, { CornerRadius = UDim.new(0, 18) })
	make("UIStroke", frame, { Thickness = 3, Color = INK })
	return frame
end

local function text(parent, words, size, color, properties)
	properties.BackgroundTransparency = 1
	properties.Font = Enum.Font.FredokaOne
	properties.Text = words
	properties.TextSize = size
	properties.TextColor3 = color
	local label = make("TextLabel", parent, properties)
	make("UIStroke", label, { Thickness = 2.5, Color = INK })
	return label
end

-- A button that grows when you point at it and squishes when you press it.
local function button(parent, words, color, properties, onPress)
	properties.BackgroundColor3 = color
	properties.AutoButtonColor = false
	properties.Text = ""
	local b = make("TextButton", parent, properties)
	make("UICorner", b, { CornerRadius = UDim.new(0, 16) })
	make("UIStroke", b, { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local label = text(b, words, 24, WHITE, { Size = UDim2.fromScale(1, 1) })
	local scale = make("UIScale", b, {})
	b.MouseEnter:Connect(function()
		tween(scale, 0.2, "Back", { Scale = 1.07 })
	end)
	b.MouseLeave:Connect(function()
		tween(scale, 0.2, "Quad", { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		tween(scale, 0.08, "Quad", { Scale = 0.9 })
	end)
	b.MouseButton1Up:Connect(function()
		tween(scale, 0.3, "Back", { Scale = 1.07 })
	end)
	b.Activated:Connect(function()
		Fx.sound("click")
		onPress()
	end)
	return b, label
end

local MIDDLE = Vector2.new(0.5, 0.5) -- things with this grow from their middle

local gui = make("ScreenGui", me:WaitForChild("PlayerGui"), {
	Name = "DreamScreen", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local fit = make("UIScale", gui, {}) -- makes everything smaller on phones

local money = panel(gui, LILAC, { Size = UDim2.fromOffset(230, 74), Position = UDim2.new(0, 131, 0.5, -93), AnchorPoint = MIDDLE })
local moneyPop = make("UIScale", money, {})
local moneyText = text(money, "0 Zs", 32, YELLOW, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 4) })
local incomeText = text(money, "+0 every second", 16, WHITE, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 46) })

local speedBox = panel(gui, rgb(95, 175, 250), { Size = UDim2.fromOffset(230, 62), Position = UDim2.new(0, 131, 0.5, -13), AnchorPoint = MIDDLE })
local speedPop = make("UIScale", speedBox, {})
local speedText = text(speedBox, "Speed 16", 24, WHITE, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 3) })
local barBack = make("Frame", speedBox, { Size = UDim2.new(1, -28, 0, 12), Position = UDim2.fromOffset(14, 39), BackgroundColor3 = INK, BorderSizePixel = 0 })
make("UICorner", barBack, { CornerRadius = UDim.new(1, 0) })
local bar = make("Frame", barBack, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0 })
make("UICorner", bar, { CornerRadius = UDim.new(1, 0) })

local hint = text(gui, "", 30, WHITE, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0.5, 0, 0, 92), AnchorPoint = MIDDLE })
local hintPop = make("UIScale", hint, {})

-- ---------- the shop ----------
local shop = panel(gui, rgb(235, 228, 255), {
	Size = UDim2.fromOffset(640, 330), AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Visible = false,
})
local shopPop = make("UIScale", shop, { Scale = 0.6 })
text(shop, "Dream Shop", 36, YELLOW, { Size = UDim2.new(1, 0, 0, 56) })
local shopOpen = false

local function setShop(open)
	shopOpen = open
	if open then
		shop.Visible = true
		shopPop.Scale = 0.6
		tween(shopPop, 0.35, "Back", { Scale = 1 })
	else
		tween(shopPop, 0.15, "Quad", { Scale = 0.6 }, Enum.EasingDirection.In).Completed:Connect(function()
			if not shopOpen then
				shop.Visible = false
			end
		end)
	end
end

button(shop, "X", RED, { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -33, 0, 33), AnchorPoint = MIDDLE }, function()
	setShop(false)
end)
local shopButton = button(gui, "Shop", rgb(255, 150, 90), { Size = UDim2.fromOffset(150, 60), Position = UDim2.new(0, 91, 0.5, 64), AnchorPoint = MIDDLE }, function()
	setShop(not shopOpen)
end)
local badge = text(shopButton, "!", 30, RED, { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -22, 0, -14), Visible = false })

local function describe(kind, item)
	if kind == "Treadmill" then
		return "Train x" .. item.Value
	elseif kind == "Shoes" then
		return "+" .. item.Value .. " speed"
	end
	return string.format("%d%% super rare", math.floor(item.Value * 100 + 0.5))
end

local cards = {}
for i, kind in { "Treadmill", "Shoes", "Hat" } do
	local card = panel(shop, LILAC, { Size = UDim2.fromOffset(190, 246), Position = UDim2.fromOffset(20 + (i - 1) * 205, 64) })
	local entry = { kind = kind }
	text(card, ({ Treadmill = "Treadmill", Shoes = "Shoes", Hat = "Sleeping Hat" })[kind], 22, WHITE, { Size = UDim2.new(1, 0, 0, 36) })
	entry.name = text(card, "", 20, YELLOW, { Size = UDim2.new(1, -12, 0, 52), Position = UDim2.fromOffset(6, 40), TextWrapped = true })
	entry.effect = text(card, "", 20, WHITE, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 96) })
	entry.have = text(card, "", 15, rgb(225, 215, 255), { Size = UDim2.new(1, -12, 0, 40), Position = UDim2.fromOffset(6, 130), TextWrapped = true })
	entry.buy, entry.price = button(card, "", GREEN, { Size = UDim2.new(1, -24, 0, 50), Position = UDim2.new(0.5, 0, 1, -37), AnchorPoint = MIDDLE }, function()
		Remotes.Buy:FireServer(kind)
	end)
	cards[i] = entry
end

local function refreshShop()
	local zs, any = me:GetAttribute("Zs") or 0, false
	for _, card in cards do
		local owned = me:GetAttribute(card.kind) or Config.StartGear[card.kind]
		local item = Rules.nextItem(card.kind, owned)
		local have = Config.Shop[card.kind][owned]
		card.have.Text = if have then "You have: " .. have.Name else "You have: nothing yet"
		if item then
			local enough = zs >= item.Price
			any = any or enough
			card.name.Text = item.Name
			card.effect.Text = describe(card.kind, item)
			card.price.Text = Rules.short(item.Price) .. " Zs"
			card.buy.BackgroundColor3 = if enough then GREEN else GREY
		else
			card.name.Text = "More coming soon!"
			card.effect.Text = ""
			card.price.Text = "Maxed"
			card.buy.BackgroundColor3 = GREY
		end
	end
	badge.Visible = any
	return any
end

-- ---------- the big banner ----------
local banner = make("Frame", gui, { Size = UDim2.fromOffset(620, 150), AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.27), BackgroundTransparency = 1, Visible = false })
local bannerPop = make("UIScale", banner, { Scale = 0 })
local bannerTop = text(banner, "", 26, WHITE, { Size = UDim2.new(1, 0, 0, 34) })
local bannerName = text(banner, "", 50, WHITE, { Size = UDim2.new(1, 0, 0, 62), Position = UDim2.fromOffset(0, 32) })
local bannerPay = text(banner, "", 26, rgb(190, 255, 170), { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 94) })
local bannerNumber = 0

local function showBanner(top, name, pay, color, seconds)
	bannerNumber += 1
	local mine = bannerNumber
	bannerTop.Text, bannerName.Text, bannerPay.Text = top, name, pay
	bannerTop.TextColor3 = color
	banner.Visible = true
	banner.Rotation = -5
	bannerPop.Scale = 0
	tween(bannerPop, 0.45, "Back", { Scale = 1 })
	tween(banner, 0.6, "Elastic", { Rotation = 0 })
	task.delay(seconds, function()
		if mine == bannerNumber then
			tween(bannerPop, 0.2, "Back", { Scale = 0 }, Enum.EasingDirection.In)
		end
	end)
end

local function fullName(id, mutation)
	return (if mutation ~= "" then mutation .. " " else "") .. Config.Dreams[id].Name
end

function Screen.reveal(id, mutation)
	local rarity = Config.Dreams[id].Rarity
	showBanner(Config.RarityNames[rarity] .. "!", fullName(id, mutation),
		"+" .. Rules.short(Rules.pay(id, mutation)) .. " Zs every second", Config.RarityColors[rarity], 2.6)
	Fx.sound("reveal", ({ Common = 1, Rare = 1.25, Nightmare = 0.7, SuperRare = 1.6 })[rarity])
end

function Screen.sold(id, mutation, amount)
	showBanner("Your base is full", "Sold " .. fullName(id, mutation), "+" .. Rules.short(amount) .. " Zs", YELLOW, 2.2)
	Fx.sound("buy")
end

function Screen.bought(kind, tier)
	showBanner("You bought", Config.Shop[kind][tier].Name, describe(kind, Config.Shop[kind][tier]), YELLOW, 1.8)
	Fx.sound("buy")
end

function Screen.caught()
	showBanner("The puppy got you!", "Dream lost", "Get faster on your treadmill", RED, 2.2)
	Fx.sound("bonk")
end

-- ---------- every frame ----------
local shownMoney, lastSpeed, lastHint, clock = 0, nil, "", 1

local function currentHint(canBuy)
	if bannerPop.Scale > 0.05 then
		return "", WHITE -- the banner is talking right now
	end
	if me:GetAttribute("Carrying") ~= "" and me:GetAttribute("Carrying") then
		if Monsters.isChasing(me.UserId) then
			return "RUN HOME!", RED
		end
		return "Bring the dream to your base!", YELLOW
	elseif me:GetAttribute("OnTreadmill") then
		return "Training... you are getting faster!", rgb(150, 220, 255)
	elseif (me:GetAttribute("Income") or 0) == 0 then
		return "Cross the glowing line and take a puppy's dream!", WHITE
	elseif canBuy and not shopOpen then
		return "You can buy something in the shop!", WHITE
	end
	return "", WHITE
end

function Screen.step(dt, now)
	local camera = workspace.CurrentCamera
	local zs = me:GetAttribute("Zs") or 0
	local gap = zs - shownMoney
	shownMoney = if math.abs(gap) < 1 then zs else shownMoney + gap * (1 - math.exp(-9 * dt))
	moneyText.Text = Rules.short(shownMoney) .. " Zs"

	local speed = me:GetAttribute("Speed") or Config.BaseSpeed
	if lastSpeed and speed > lastSpeed then
		speedPop.Scale = 1.22
		tween(speedPop, 0.45, "Back", { Scale = 1 })
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if root then
			Fx.word("+" .. (speed - lastSpeed) .. " Speed", root.Position + Vector3.new(0, 4.5, 0), rgb(150, 220, 255), 1.9, 1.2)
		end
	end
	lastSpeed = speed
	local _, progress = Rules.trainedSpeed(me:GetAttribute("Training") or 0)
	bar.Size = bar.Size:Lerp(UDim2.fromScale(progress, 1), 1 - math.exp(-12 * dt))

	clock += dt
	if clock > 0.15 then
		clock = 0
		fit.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.55, 1.3)
		speedText.Text = "Speed " .. speed
		local income = "+" .. Rules.short(me:GetAttribute("Income") or 0) .. " every second"
		if incomeText.Text ~= income then
			incomeText.Text = income
			moneyPop.Scale = 1.15
			tween(moneyPop, 0.4, "Back", { Scale = 1 })
		end
		local words, color = currentHint(refreshShop())
		if words ~= lastHint then
			lastHint = words
			hint.Text, hint.TextColor3 = words, color
			hintPop.Scale = 0.5
			tween(hintPop, 0.35, "Back", { Scale = 1 })
		end
	end
	hint.Rotation = if lastHint == "RUN HOME!" then math.sin(now * 14) * 1.6 else 0
end

return Screen
