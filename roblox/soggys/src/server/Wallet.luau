-- Tickets, and what players bought with them in the gift shop. The player's computer may only ask; everything is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config).Tickets
local Shop = require(Shared.Shop)
local Saves = require(script.Parent.Saves)
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")

local Wallet = {}
local STUDIO = RunService:IsStudio() -- there you get lots of tickets to try everything, and they are not saved
-- player -> { tickets, owned, wearing, earned = not saved yet, dirty = put on something else, busy = buying right now }
local purses = {}
local saving = 0

local function purseOf(player)
	local purse = purses[player]
	if not purse then
		purse = { tickets = 0, earned = 0, owned = {}, wearing = {} }
		purses[player] = purse
	end
	return purse
end

local function show(player, purse)
	local list = ","
	for id in purse.owned do
		list ..= id .. ","
	end
	player:SetAttribute("Owned", list)
	for _, kind in Shop.kinds do
		local item, real = Shop.find(purse.wearing[kind])
		player:SetAttribute(kind, if real == kind and (item.price == 0 or purse.owned[item.id]) then item.id else nil)
	end
	player:SetAttribute("Tickets", purse.tickets)
end

local function change(player, f)
	saving += 1
	local data = Saves.change(player, f)
	saving -= 1
	return data
end

-- What was saved for this player has arrived. (In Studio the lobby and the park are one server, so it can come twice.)
function Wallet.open(player, save)
	local purse = purseOf(player)
	if purse.open then
		return
	end
	purse.open = true
	purse.tickets += if STUDIO then math.max(save.tickets, Config.Studio) else save.tickets
	purse.owned, purse.wearing = save.owned, save.wearing
	show(player, purse)
end

function Wallet.earn(player, count)
	local purse = purseOf(player)
	purse.tickets += count
	purse.earned += count
	if purse.open then
		show(player, purse)
	end
end

-- Saves everything that is new. ways = { ways, best } of this player in the park, if they are there.
function Wallet.flush(player, ways)
	local purse = purseOf(player)
	local earned, wearing = purse.earned, if purse.dirty then table.clone(purse.wearing) else nil
	if STUDIO then
		earned, wearing = 0, nil
	end
	if not ways and not wearing and earned == 0 then
		return
	end
	purse.earned, purse.dirty = 0, false
	local done = change(player, function(data)
		data.tickets += earned
		data.wearing = wearing or data.wearing
		if ways then
			for way in ways.ways do
				data.ways[way] = true
			end
			data.best = math.max(data.best, ways.best)
		end
	end)
	if not done then -- try again the next time
		purse.earned += earned
		purse.dirty = purse.dirty or wearing ~= nil
	end
end

-- The player left.
function Wallet.close(player, ways)
	if purses[player] or ways then
		Wallet.flush(player, ways)
		purses[player] = nil
	end
end

-- The server stops: wait until everything is saved.
function Wallet.finish()
	local since = os.clock()
	task.wait(0.5)
	while saving > 0 and os.clock() - since < 20 do
		task.wait(0.1)
	end
end

local function buy(player, purse, item, kind)
	if purse.busy or purse.owned[item.id] then
		return
	end
	if purse.tickets < item.price then
		remote:FireClient(player, "poor")
		return
	end
	if STUDIO then
		purse.tickets -= item.price
		purse.owned[item.id], purse.wearing[kind] = true, item.id
	else
		purse.busy = true
		local earned, short = purse.earned, false
		purse.earned = 0
		local data = change(player, function(data)
			data.tickets += earned
			short = not data.owned[item.id] and data.tickets < item.price
			if short then
				return false
			elseif not data.owned[item.id] then
				data.tickets -= item.price
				data.owned[item.id] = true
			end
			data.wearing[kind] = item.id
			return true
		end)
		purse.busy = false
		if not data then
			purse.earned += earned
			remote:FireClient(player, if short then "poor" else "failed")
			return
		end
		purse.tickets, purse.owned = data.tickets + purse.earned, data.owned
		purse.wearing[kind] = item.id
	end
	if player.Parent then
		show(player, purse)
		remote:FireClient(player, "bought", item.id)
	end
end

remote.OnServerEvent:Connect(function(player, what, id)
	local item, kind = Shop.find(id)
	local purse = purses[player]
	if not item or not purse or not purse.open then
		return
	end
	if what == "buy" and item.price > 0 then
		buy(player, purse, item, kind)
	elseif what == "wear" and (item.price == 0 or purse.owned[id]) and purse.wearing[kind] ~= id then
		purse.wearing[kind], purse.dirty = id, true
		show(player, purse)
		if not purse.soon then -- save it in a moment, maybe they try on some more
			purse.soon = true
			task.delay(4, function()
				purse.soon = false
				if purses[player] == purse and purse.dirty then
					Wallet.flush(player)
				end
			end)
		end
	end
end)

return Wallet
