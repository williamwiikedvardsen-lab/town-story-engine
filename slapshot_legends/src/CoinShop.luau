-- The coin shop: packs of coins for Robux. The server and Roblox do the buying; this only draws the cards.
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = script.Parent
local Config = require(Shared.Config)
local HUD = require(Shared.HUD)
local K = HUD.kit
local INK, CREAM, GOLD, RED = HUD.INK, HUD.CREAM, HUD.GOLD, HUD.RED
local GREEN, GREY, PAPER = Color3.fromRGB(60, 160, 104), Color3.fromRGB(74, 88, 104), Color3.fromRGB(232, 222, 200)
local CoinShop = {}

local function pile(parent, n) -- more coins in the bigger packs
	for i = 1, n do
		local row = if i <= 3 then 0 elseif i <= 5 then 1 else 2
		local x = (if row == 0 then i - 1 elseif row == 1 then i - 3.5 else 1) * 62
		local c = K.outline(K.round(K.box(parent, 50 + x + (if n == 1 then 62 elseif n == 2 then 31 else 0), 104 - row * 46, 66, 66, GOLD), 33), Color3.fromRGB(190, 130, 14), 5)
		K.text(c, "C", 0, 0, 66, 64, 44, Color3.fromRGB(140, 92, 6))
	end
end

-- ctx: remotes
function CoinShop.new(gui, ui, ctx)
	local self = {}
	local shade = K.make("Frame", gui, { Name = "CoinMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 14, Active = true })
	local sheet = ui.group("CoinSheet", 0.5, 0.5, 0, 0, 1320, 690, shade)
	local paper = K.outline(K.round(K.box(sheet, 0, 0, 1320, 690, CREAM), 22), INK, 8)
	K.box(paper, 50, 104, 300, 16, GOLD).Rotation = -2
	K.text(paper, "GET COINS", 48, 20, 700, 90, 84, INK, nil, "Left")
	K.text(paper, "You also earn coins for free: play matches, score goals and finish quests.", 52, 126, 1100, 34, 27, GREY, HUD.BODY, "Left")
	local close = ui.push(K.chunky(paper, "CoinClose", "X", 1212, 26, 80, 74, RED, CREAM, 52))
	local buttons = {}
	for i, pack in Config.COIN_PACKS do
		local card = K.outline(K.round(K.box(paper, 48 + (i - 1) * 312, 186, 288, 400, PAPER), 18), INK, 5)
		pile(card, ({ 1, 2, 3, 6 })[math.min(i, 4)])
		K.text(card, tostring(pack.coins), 0, 188, 288, 74, 76, INK)
		K.text(card, "COINS", 0, 254, 288, 36, 32, GREY)
		local b = ui.push(K.chunky(card, "Pack" .. i, "", 24, 318, 240, 62, GREEN, CREAM, 38))
		buttons[i] = b
		b.Activated:Connect(function()
			if pack.id ~= 0 then
				ctx.remotes.Action:FireServer("BuyCoins", i)
			end
		end)
	end
	K.text(paper, "Robux is real money. Ask a parent first! Coins buy gear and style spins.", 48, 618, 1224, 36, 27, GREY, HUD.BODY)

	local asked = false
	function self.open()
		shade.Visible = true
		for i, pack in Config.COIN_PACKS do
			if pack.id == 0 then
				buttons[i].Text, buttons[i].TextSize = "COMING SOON", 34
				buttons[i].BackgroundColor3 = GREY
			elseif not asked then
				buttons[i].Text = `{pack.robux} ROBUX`
				task.spawn(function() -- the real price comes from Roblox, and can be different in other countries
					local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, pack.id, Enum.InfoType.Product)
					if ok and info and info.PriceInRobux then
						buttons[i].Text = `{info.PriceInRobux} ROBUX`
					end
				end)
			end
		end
		asked = true
	end
	function self.hide()
		shade.Visible = false
	end
	function self.isOpen()
		return shade.Visible
	end
	close.Activated:Connect(self.hide)
	return self
end

return CoinShop
