-- Brings players from the lobby to a park of their own, and back. Every group gets a private copy of this same game.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Travel = {}

-- Is this server one of those private copies? (The private servers that people can pay for have an owner; they get a lobby.)
function Travel.inPark()
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

-- In Studio nobody can travel, so there the night begins in the same place.
function Travel.works()
	return not RunService:IsStudio()
end

-- How many players come here together?
function Travel.party(player)
	local good, data = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	local party = good and type(data) == "table" and data.party
	return if type(party) == "number" then math.clamp(party, 1, 5) else 1
end

local failed = {} -- player -> true when Roblox says it did not work for them
TeleportService.TeleportInitFailed:Connect(function(player)
	failed[player] = true
end)

-- Sends this group away. Returns true when all of them are gone.
function Travel.go(group)
	local options = Instance.new("TeleportOptions")
	local id = HttpService:GenerateGUID(false)
	if not pcall(function()
		options.ReservedServerId = id
	end) then
		options.ShouldReserveServer = true -- the older way
	end
	options:SetTeleportData({ party = #group })
	for try = 1, 3 do
		local left = {}
		for _, player in group do
			if player.Parent then
				failed[player] = nil
				table.insert(left, player)
			end
		end
		if #left == 0 then
			return true
		end
		local good, problem = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, left, options)
		end)
		if good then
			for _ = 1, 50 do -- it takes some seconds until they are gone
				task.wait(0.5)
				local here, broken = 0, 0
				for _, player in left do
					here += if player.Parent then 1 else 0
					broken += if player.Parent and failed[player] then 1 else 0
				end
				if here == 0 then
					return true
				elseif broken == here then
					break -- try again with the ones who are still here
				end
			end
		else
			warn("Soggy's Splash Park: traveling did not work: " .. tostring(problem))
			task.wait(try)
		end
	end
	return false
end

-- Back to the lobby.
function Travel.home(player)
	local options = Instance.new("TeleportOptions")
	pcall(function()
		options.ForcePublicServer = true
	end)
	pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
end

return Travel
