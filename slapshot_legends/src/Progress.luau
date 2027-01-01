-- Coins, ranks, daily quests and the gear shop. Only the server changes these numbers.
local Progress = {}

function Progress.today(time)
	return time // 86400
end
function Progress.item(config, kind, id)
	for _, k in config.GEAR do
		if k.id == kind then
			for _, item in k.items do
				if item.id == id then
					return item
				end
			end
		end
	end
	return nil
end
local function owns(d, kind, id)
	return d.owned[kind .. ":" .. id] == true
end
function Progress.owns(config, d, kind, id)
	local item = Progress.item(config, kind, id)
	return item ~= nil and (item.price == 0 or owns(d, kind, id))
end

-- returns the number of the rank, the rank, and the next rank (or nil)
function Progress.rank(config, points)
	local n = 1
	for i, r in config.RANKS do
		if points >= r.from then
			n = i
		end
	end
	return n, config.RANKS[n], config.RANKS[n + 1]
end
-- You can lose points, but never the rank you have reached
function Progress.points(config, d, change)
	local before, rank = Progress.rank(config, d.points)
	d.points = math.max(d.points + change, rank.from)
	local after = Progress.rank(config, d.points)
	return after > before
end

-- Returns the level of a style, the XP inside this level, and how much this level needs (nil = the top)
function Progress.level(config, xp)
	local n, list = 1, config.STYLE_LEVELS
	for i, need in list do
		if (xp or 0) >= need then
			n = i
		end
	end
	return n, (xp or 0) - list[n], if list[n + 1] then list[n + 1] - list[n] else nil
end
function Progress.styleLevel(config, d, style)
	return (Progress.level(config, d.styleXp and d.styleXp[style or d.style]))
end
-- XP for the style you use now. Returns the new level if it went up.
function Progress.addXp(config, d, amount)
	local before = Progress.styleLevel(config, d)
	local most = config.STYLE_LEVELS[#config.STYLE_LEVELS]
	d.styleXp[d.style] = math.min((d.styleXp[d.style] or 0) + amount, most)
	local after = Progress.styleLevel(config, d)
	return if after > before then after else nil
end

function Progress.daily(config, d, today, random)
	if d.questDay == today and #d.quests == 3 then
		return false
	end
	local pool = table.clone(config.QUEST_ORDER)
	d.questDay, d.quests, d.arcade = today, {}, 0
	for i = 1, 3 do
		local id = table.remove(pool, math.floor(random() * #pool) + 1)
		d.quests[i] = { id = id, have = 0, got = false }
	end
	return true
end

-- makes a saved player complete, also when the save is old or broken
function Progress.fix(config, d, today, random)
	local function number(k)
		local n = tonumber(d[k]) or 0
		d[k] = if n == n and n > 0 then math.floor(n) else 0
	end
	for _, k in { "coins", "points", "arcade", "bestTarget" } do
		number(k)
	end
	if tonumber(d.spins) and d.spins > 0 then -- old saves had free spins: you get coins for them
		d.coins += math.floor(d.spins) * config.SPIN_PRICE
	end
	d.spins = nil
	local xp = {}
	for id in config.STYLES do
		local n = type(d.styleXp) == "table" and tonumber(d.styleXp[id]) or 0
		xp[id] = if n > 0 then math.floor(n) else nil -- also throws away broken numbers
	end
	d.styleXp = xp
	local receipts = {}
	for _, r in if type(d.receipts) == "table" then d.receipts else {} do
		if type(r) == "string" then
			table.insert(receipts, r)
		end
	end
	d.receipts = receipts
	d.crew = if type(d.crew) == "string" then d.crew else nil
	d.bestRace = tonumber(d.bestRace) -- nil = never raced
	d.owned = if type(d.owned) == "table" then d.owned else {}
	d.gear = if type(d.gear) == "table" then d.gear else {}
	for _, kind in config.GEAR do
		if not Progress.owns(config, d, kind.id, tostring(d.gear[kind.id])) then
			d.gear[kind.id] = kind.items[1].id
		end
	end
	local ok = type(d.quests) == "table"
	for _, q in if ok then d.quests else {} do
		ok = ok and type(q) == "table" and config.QUESTS[q.id] ~= nil and type(q.have) == "number"
	end
	if not ok then
		d.quests, d.questDay = {}, 0
	end
	Progress.daily(config, d, today, random)
end

-- something happened that may count for a quest. Returns the text of a quest that is finished now.
function Progress.count(config, d, what, n)
	for _, q in d.quests do
		local rule = config.QUESTS[q.id]
		if q.id == what and q.have < rule.need then
			q.have = math.min(q.have + (n or 1), rule.need)
			if q.have >= rule.need then
				return string.format(rule.text, rule.need)
			end
		end
	end
	return nil
end
function Progress.claim(config, d, i)
	local q = d.quests[i]
	local rule = q and config.QUESTS[q.id]
	if not rule or q.got or q.have < rule.need then
		return false
	end
	q.got = true
	d.coins += rule.coins
	return true
end

-- Somebody paid Robux. Gives the coins once for every receipt, also when Roblox sends the same receipt again.
-- Returns the coins that were given now (0 = had them already), or nil if we do not know this product.
function Progress.receipt(config, d, productId, receiptId)
	for _, pack in config.COIN_PACKS do
		if pack.id ~= 0 and pack.id == productId then
			if table.find(d.receipts, receiptId) then
				return 0
			end
			table.insert(d.receipts, receiptId)
			if #d.receipts > 60 then
				table.remove(d.receipts, 1)
			end
			d.coins += pack.coins
			return pack.coins
		end
	end
	return nil
end

function Progress.buy(config, d, kind, id)
	local item = Progress.item(config, kind, id)
	if not item or Progress.owns(config, d, kind, id) or d.coins < item.price then
		return false
	end
	d.coins -= item.price
	d.owned[kind .. ":" .. id] = true
	d.gear[kind] = id -- you want to wear it at once
	return true
end
function Progress.wear(config, d, kind, id)
	if not Progress.owns(config, d, kind, id) then
		return false
	end
	d.gear[kind] = id
	return true
end
-- the celebrations you do not have yet
function Progress.freeDances(config, d)
	local free = {}
	for _, kind in config.GEAR do
		for _, item in if kind.id == "Dance" then kind.items else {} do
			if not Progress.owns(config, d, "Dance", item.id) then
				table.insert(free, item.id)
			end
		end
	end
	return free
end
-- a celebration you do not have yet, or nil
function Progress.luckyDance(config, d, random)
	if random() * 100 >= config.DANCE_CHANCE then
		return nil
	end
	local free = Progress.freeDances(config, d)
	local id = free[math.floor(random() * #free) + 1]
	if id then
		d.owned["Dance:" .. id] = true
	end
	return id
end
-- coins from mini games stop at a limit every day
function Progress.arcade(config, d, coins)
	coins = math.clamp(math.floor(coins), 0, config.ARCADE_MAX - d.arcade)
	d.arcade += coins
	d.coins += coins
	return coins
end

function Progress.randomGear(config, random)
	local gear = {}
	for _, kind in config.GEAR do
		gear[kind.id] = kind.items[if random() < 0.55 then 1 else math.floor(random() * #kind.items) + 1].id
	end
	return gear
end

return Progress
