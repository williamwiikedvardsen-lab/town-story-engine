-- The rules of the game as plain math: luck, pay, training and prices.

local Config = require(script.Parent.Config)

local Rules = {}

local dreamsByLevel = {}
for id, dream in Config.Dreams do
	local level = dreamsByLevel[dream.Level] or {}
	dreamsByLevel[dream.Level] = level
	level[dream.Rarity] = level[dream.Rarity] or {}
	table.insert(level[dream.Rarity], id)
end
for _, level in dreamsByLevel do
	for _, ids in level do
		table.sort(ids)
	end
end

local mutationPay = {}
for _, mutation in Config.Mutations do
	mutationPay[mutation.Id] = mutation.Pay
end

function Rules.rollMutation(random)
	local roll = random()
	for _, mutation in Config.Mutations do
		if roll < mutation.Chance then
			return mutation.Id
		end
		roll -= mutation.Chance
	end
	return ""
end

function Rules.rollBubble(random)
	return if random() < Config.NightmareChance then "Nightmare" else "Dream"
end

function Rules.superRareChance(hatTier)
	local hat = Config.Shop.Hat[hatTier]
	return if hat then hat.Value else Config.SuperRareChance
end

-- What is inside the bubble when it pops.
function Rules.rollDream(level, kind, hatTier, random)
	local rarity = "Common"
	if kind == "Nightmare" then
		rarity = "Nightmare"
	else
		local roll = random()
		local superRare = Rules.superRareChance(hatTier)
		if roll < superRare then
			rarity = "SuperRare"
		elseif roll < superRare + Config.RareChance then
			rarity = "Rare"
		end
	end
	local ids = dreamsByLevel[level][rarity]
	return ids[math.min(#ids, math.floor(random() * #ids) + 1)]
end

function Rules.pay(dreamId, mutation)
	local dream = Config.Dreams[dreamId]
	return Config.RarityPay[dream.Rarity]
		* Config.LevelPayMultiplier ^ (dream.Level - 1)
		* (mutationPay[mutation] or 1)
end

-- Turns total training into whole points of speed, plus how far along the next point is (0 to 1).
function Rules.trainedSpeed(training)
	local points, cost = 0, Config.TrainFirst
	while training >= cost do
		training -= cost
		points += 1
		cost *= Config.TrainGrowth
	end
	return points, training / cost
end

function Rules.speed(training, shoesTier)
	local shoes = Config.Shop.Shoes[shoesTier]
	return Config.BaseSpeed + Rules.trainedSpeed(training) + (if shoes then shoes.Value else 0)
end

function Rules.nextItem(kind, ownedTier)
	local tier = ownedTier + 1
	if tier > Config.ShopTiersOpen then
		return nil
	end
	return Config.Shop[kind][tier], tier
end

function Rules.short(amount)
	for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		if amount >= unit[1] then
			local value = math.floor(amount / unit[1] * 10) / 10
			return (if value % 1 == 0 then string.format("%d", value) else string.format("%.1f", value)) .. unit[2]
		end
	end
	return string.format("%d", math.floor(amount))
end

return Rules
