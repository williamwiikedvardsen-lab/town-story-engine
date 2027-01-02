-- Everything you can buy in the gift shop (the list itself is in Config). What a player has is written on them as attributes:
--   Tickets = how many; Owned = ",Ice,Donut,"; Light, Swim, Costume = what they use now.

local Config = require(script.Parent.Config)
local Shop = { kinds = { "Light", "Swim", "Costume" } }

local items = {}
for _, kind in Shop.kinds do
	for _, item in Config.Shop[kind] do
		items[item.id] = { item = item, kind = kind }
	end
end

-- Returns the thing and what kind it is.
function Shop.find(id)
	local found = type(id) == "string" and items[id]
	if found then
		return found.item, found.kind
	end
	return nil
end

-- What this player uses now. The first one of every kind is free, and everybody has it.
function Shop.worn(player, kind)
	local item, real = Shop.find(player:GetAttribute(kind))
	return if real == kind then item else Config.Shop[kind][1]
end

function Shop.owns(player, item)
	return item.price == 0 or string.find(player:GetAttribute("Owned") or "", "," .. item.id .. ",", 1, true) ~= nil
end

return Shop
