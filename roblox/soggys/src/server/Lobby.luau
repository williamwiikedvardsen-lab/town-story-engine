-- The lobby. Step on a pad and choose how many players your game is for, or only friends. When the time is up, everybody
-- on that pad goes to a park of their own (launch does that, see Main).
-- What a pad is doing is written on it as attributes, so every player's computer can draw it:
--   State = Free, Choosing, Open or Going; Host, HostId = who chose; Most, Friends = what they chose; Count; Start = when it goes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config).Lobby
local Layout = require(Shared.Layout)
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Pad")

local Lobby = {}
local pads = {}
local launch

local function root(player)
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if part and humanoid and humanoid.Health > 0 then part else nil
end

local function show(pad)
	local part = pad.part
	part:SetAttribute("State", if pad.going then "Going" elseif not pad.host then "Free" elseif not pad.most then "Choosing" else "Open")
	part:SetAttribute("Host", if pad.host then pad.host.DisplayName else nil)
	part:SetAttribute("HostId", if pad.host then pad.host.UserId else nil)
	part:SetAttribute("Most", pad.most)
	part:SetAttribute("Friends", pad.friends)
	part:SetAttribute("Count", #pad.group)
	part:SetAttribute("Start", pad.start)
end

local function clear(pad)
	pad.host, pad.most, pad.friends, pad.start, pad.group, pad.going, pad.short = nil, nil, false, nil, {}, false, false
	for _, player in pad.inside do
		player:SetAttribute("Pad", nil)
	end
	pad.inside = {}
	show(pad)
end

-- Puts somebody next to the pad, and tells them why.
local function push(pad, player, why)
	local part = root(player)
	if part then
		local away = Vector3.new(part.Position.X - pad.at.X, 0, part.Position.Z - pad.at.Z)
		away = if away.Magnitude > 0.5 then away.Unit else -Vector3.xAxis
		local to = pad.at + away * (Layout.lobby.size + 3) + Vector3.new(0, 3.2, 0)
		part.AssemblyLinearVelocity = Vector3.zero
		part.Anchored = false
		player.Character:PivotTo(part.CFrame.Rotation + to)
	end
	if why then
		remote:FireClient(player, why, if pad.host then pad.host.DisplayName else "")
	end
end

-- Are these two friends? Roblox needs a moment to find out, so the first answer is nil.
local known = {}
local function friends(a, b)
	local key = `{math.min(a.UserId, b.UserId)} {math.max(a.UserId, b.UserId)}`
	if known[key] == nil then
		known[key] = "asking"
		task.spawn(function()
			local good, yes = pcall(function()
				return b:IsFriendsWithAsync(a.UserId)
			end)
			if not good then -- the older name of the same question
				good, yes = pcall(function()
					return b:IsFriendsWith(a.UserId)
				end)
			end
			known[key] = good and yes == true
			task.delay(30, function() -- maybe they become friends in the meantime
				known[key] = nil
			end)
		end)
	end
	return if known[key] == "asking" then nil else known[key]
end

local function standing(pad)
	local list = {}
	for _, player in Players:GetPlayers() do
		local part = root(player)
		if part and not player:GetAttribute("InPark") then
			local gap = part.Position - pad.at
			if Vector3.new(gap.X, 0, gap.Z).Magnitude < Layout.lobby.size and gap.Y > -1 and gap.Y < 9 then
				list[player] = true
			end
		end
	end
	return list
end

-- Everybody on this pad leaves together.
local function go(pad)
	pad.going = true
	show(pad)
	local group = table.clone(pad.group)
	for _, player in group do
		local part = root(player)
		if part then
			part.Anchored = true
		end
	end
	task.wait(1.1) -- the water shoots up
	local good, left = pcall(launch, group)
	if not good or not left then
		if not good then
			warn("Soggy's Splash Park: the group could not leave: " .. tostring(left))
		end
		for _, player in group do
			if player.Parent and not player:GetAttribute("InPark") then
				push(pad, player, "failed")
			end
		end
	end
	clear(pad)
end

local function look(pad)
	local on, now = standing(pad), workspace:GetServerTimeNow()
	for _, list in { pad.inside, pad.group } do
		for i = #list, 1, -1 do
			if not on[list[i]] then
				if list == pad.inside then
					list[i]:SetAttribute("Pad", nil)
				end
				table.remove(list, i)
			end
		end
	end
	if pad.host and not on[pad.host] then -- whoever chose walked away: start from the beginning
		clear(pad)
	end
	for _, player in Players:GetPlayers() do
		if on[player] and not table.find(pad.inside, player) then
			table.insert(pad.inside, player)
			player:SetAttribute("Pad", pad.number)
		end
	end
	for _, player in table.clone(pad.inside) do -- in the order they came
		if not pad.host then
			pad.host, pad.group = player, { player }
		elseif pad.most and not table.find(pad.group, player) then
			local ok = if pad.friends then friends(pad.host, player) else true
			if #pad.group >= pad.most then
				push(pad, player, "full")
			elseif ok == false then
				push(pad, player, "friends")
			elseif ok then
				table.insert(pad.group, player)
			end
		end
	end
	if pad.most then
		if #pad.group >= pad.most and pad.start > now + Config.Full then
			pad.start, pad.short = now + Config.Full, true
		elseif pad.short and #pad.group < pad.most then -- somebody left again
			pad.start, pad.short = math.max(pad.start, now + 10), false
		end
		if now >= pad.start then
			task.spawn(go, pad)
			return
		end
	end
	show(pad)
end

-- What the one who stepped on the pad first has chosen.
remote.OnServerEvent:Connect(function(player, what, most, onlyFriends)
	for _, pad in pads do
		if pad.going then
			continue
		end
		if what == "leave" and table.find(pad.inside, player) then
			push(pad, player)
		elseif pad.host == player then
			if what == "open" and not pad.most and type(most) == "number" and most % 1 == 0 and most >= 1 and most <= Config.Most then
				pad.most, pad.friends = most, onlyFriends == true and most > 1
				pad.start = workspace:GetServerTimeNow() + (if most == 1 then Config.Alone else Config.Wait)
				show(pad)
			elseif what == "now" and pad.most then
				pad.start = math.min(pad.start, workspace:GetServerTimeNow() + 0.5)
				show(pad)
			end
		end
	end
end)

-- launch(players) brings them to the park and returns true once they are gone.
function Lobby.open(how)
	launch = how
	for i, at in Layout.lobby.pads do
		pads[i] = { number = i, at = at, part = workspace:WaitForChild("Lobby").Pads:WaitForChild("Pad" .. i), inside = {} }
		clear(pads[i])
	end
	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		wait += dt
		if wait > 0.15 then
			wait = 0
			for _, pad in pads do
				if not pad.going then
					look(pad)
				end
			end
		end
	end)
end

return Lobby
