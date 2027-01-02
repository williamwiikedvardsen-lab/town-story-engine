-- Remembers what a player has: the ways out they found, how long they made it, their tickets and what they bought.
-- Works without saving too (like in Studio).

local DataStoreService = game:GetService("DataStoreService")

local Saves = {}
local works, store = pcall(function()
	return DataStoreService:GetDataStore("Nights")
end)

local function copy(list)
	return if type(list) == "table" then table.clone(list) else {}
end

-- { ways = { Drain = true }, best = 2.5, tickets = 120, owned = { Ice = true }, wearing = { Light = "Ice" } }
local function tidy(data)
	data = copy(data)
	data.ways, data.owned, data.wearing = copy(data.ways), copy(data.owned), copy(data.wearing)
	data.best, data.tickets = data.best or 0, data.tickets or 0
	return data
end

function Saves.load(player)
	if works then
		local good, data = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if good then
			return tidy(data)
		end
	end
	return tidy(nil)
end

-- change(data) changes what is saved. It can return false to leave everything as it was. Returns the new data, or nil if nothing was saved.
-- It always starts from what is really saved, so two servers can never overwrite each other's tickets.
function Saves.change(player, change)
	if not works then
		return nil
	end
	local done
	local good = pcall(function()
		store:UpdateAsync("player_" .. player.UserId, function(old)
			local data = tidy(old)
			done = nil
			if change(data) == false then
				return nil
			end
			done = data
			return data
		end)
	end)
	return if good then done else nil
end

return Saves
