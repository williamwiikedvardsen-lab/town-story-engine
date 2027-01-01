--!strict
-- Picks a random style. `random` must return a number from 0 up to (not including) 1.
local Spins = {}

function Spins.roll(config: any, data: any, random: () -> number): (string, number)
	local rarity = 1
	if data.pity + 1 >= config.PITY then
		-- guaranteed Legendary or better, keeping the normal Legendary : Mythic balance
		local legendary, mythic = config.RARITIES[4].chance, config.RARITIES[5].chance
		rarity = if random() * (legendary + mythic) < legendary then 4 else 5
	else
		local left = random() * 100
		for i, r in config.RARITIES do
			rarity = i
			left -= r.chance
			if left < 0 then
				break
			end
		end
	end
	local pool = {}
	for _, id in config.STYLE_ORDER do
		if config.STYLES[id].rarity == rarity then
			table.insert(pool, id)
		end
	end
	data.pity = if rarity >= 4 then 0 else data.pity + 1
	return pool[math.floor(random() * #pool) + 1], rarity
end

-- The true chance of every style on your NEXT spin, in %. Roblox wants players to see this before they pay.
function Spins.odds(config: any, data: any): { [string]: number }
	local sure = data.pity + 1 >= config.PITY
	local top = config.RARITIES[4].chance + config.RARITIES[5].chance
	local count, odds = {}, {}
	for _, id in config.STYLE_ORDER do
		local r = config.STYLES[id].rarity
		count[r] = (count[r] or 0) + 1
	end
	for _, id in config.STYLE_ORDER do
		local r = config.STYLES[id].rarity
		local chance = config.RARITIES[r].chance
		if sure then
			chance = if r >= 4 then chance / top * 100 else 0
		end
		odds[id] = chance / count[r]
	end
	return odds
end

return Spins
