-- Loads and saves each player's progress.

local DataStoreService = game:GetService("DataStoreService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Data = {}

local store
local opened, problem = pcall(function()
	store = DataStoreService:GetDataStore("StealADream1")
end)
if not opened then
	warn("Progress is NOT being saved yet. Publish the game and turn on Studio Access to API Services. (" .. tostring(problem) .. ")")
end

local function fresh()
	return { Zs = 0, Training = 0, Gear = table.clone(Config.StartGear), Dreams = {} }
end

-- Returns the progress and whether it is safe to save over it later.
function Data.load(player)
	local data = fresh()
	if not store then
		return data, false
	end
	for try = 1, 3 do
		local worked, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if worked then
			if saved then
				data.Zs = saved.Zs or 0
				data.Training = saved.Training or 0
				for kind in data.Gear do
					data.Gear[kind] = saved.Gear and saved.Gear[kind] or data.Gear[kind]
				end
				for _, dream in saved.Dreams or {} do
					if Config.Dreams[dream.Id] and dream.Slot <= Config.Slots then
						table.insert(data.Dreams, dream)
					end
				end
			end
			return data, true
		end
		warn("Could not load progress, try " .. try .. ": " .. tostring(saved))
		if try == 3 or string.find(tostring(saved), "Studio") then
			break -- Studio is not allowed to use saves yet, so trying again won't help
		end
		task.wait(try)
	end
	-- Loading failed, so never save: that would wipe the player's real progress.
	return data, false
end

function Data.save(player, data)
	local worked, why = pcall(function()
		store:SetAsync("player_" .. player.UserId, data)
	end)
	if not worked then
		warn("Could not save " .. player.Name .. ": " .. tostring(why))
	end
end

return Data
