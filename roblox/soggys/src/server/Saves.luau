-- Remembers which ways out a player has found, and how long they made it. Works without saving too (like in Studio).

local DataStoreService = game:GetService("DataStoreService")

local Saves = {}
local works, store = pcall(function()
	return DataStoreService:GetDataStore("Nights")
end)

-- Returns { ways = { Drain = true }, best = 2.5 }, and whether it is safe to save later.
function Saves.load(player)
	if works then
		local good, data = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if good then
			data = data or {}
			return { ways = data.ways or {}, best = data.best or 0 }, true
		end
	end
	return { ways = {}, best = 0 }, false
end

function Saves.save(player, data)
	if works then
		pcall(function()
			store:UpdateAsync("player_" .. player.UserId, function(old)
				old = old or {}
				old.ways = old.ways or {}
				for way in data.ways do
					old.ways[way] = true
				end
				old.best = math.max(old.best or 0, data.best)
				return old
			end)
		end)
	end
end

return Saves
