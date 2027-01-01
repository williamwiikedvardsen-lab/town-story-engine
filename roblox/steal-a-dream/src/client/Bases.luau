-- The dreams living in every base, the moment a bubble pops, and the treadmills.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Poses = require(Shared.Poses)
local Rules = require(Shared.Rules)
local Visual = require(script.Parent.Visual)
local Bubbles = require(script.Parent.Bubbles)
local Fx = require(script.Parent.Fx)

local Bases = {}
local slots, belts = {}, {}
local me = Players.LocalPlayer
Bases.revealed = function() end -- the screen code fills this in

local FLY = 0.45 -- seconds for the bubble to fly from the player to the pillow

function Bases.start(plots)
	for _, plot in plots:GetChildren() do
		for _, pad in plot:WaitForChild("Slots"):GetChildren() do
			table.insert(slots, { pad = pad, plot = plot, id = "", mutation = "", offset = math.random() * 20, coin = math.random() * 3 })
		end
		local belt = plot:WaitForChild("Treadmill"):WaitForChild("Belt")
		local stripes = {}
		for i = 1, 5 do
			local stripe = Instance.new("Part")
			stripe.Size = Vector3.new(belt.Size.X * 0.8, 0.06, 0.5)
			stripe.Anchored = true
			stripe.CanCollide = false
			stripe.CanQuery = false
			stripe.CanTouch = false
			stripe.Material = Enum.Material.SmoothPlastic
			stripe.Parent = Visual.folder
			stripes[i] = stripe
		end
		table.insert(belts, { belt = belt, plot = plot, stripes = stripes, move = 0, speed = 0 })
	end
end

-- The pad is a cylinder standing on its end, so its height is Size.X.
local function top(slot)
	return slot.pad.Position + Vector3.new(0, slot.pad.Size.X / 2, 0)
end

local function change(slot, id, now)
	if slot.dream then
		Fx.dust(top(slot) + Vector3.new(0, 1.5, 0), 2, Color3.fromRGB(235, 230, 255))
		slot.dream:destroy()
		slot.dream = nil
	end
	slot.id = id
	slot.mutation = slot.pad:GetAttribute("Mutation") or ""
	if id == "" then
		return
	end
	slot.dream = Visual.new(id, 1, slot.mutation)
	slot.popping = nil
	local owner = slot.plot:GetAttribute("Owner")
	if now - (slot.pad:GetAttribute("Born") or 0) < 3 then
		local kind = if Config.Dreams[id].Rarity == "Nightmare" then "Nightmare" else "Dream"
		local bubble = Bubbles.take(owner) or Bubbles.new(kind, slot.mutation, top(slot) + Vector3.new(0, 8, 0))
		slot.popping = { bubble = bubble, from = bubble.at, time = 0, mine = owner == me.UserId }
	end
end

local function pop(slot, dt, now)
	local popping = slot.popping
	popping.time += dt
	local middle = top(slot) + Vector3.new(0, 2.3, 0)
	if popping.time < FLY then
		local x = Poses.smooth(popping.time / FLY)
		popping.bubble.at = popping.from:Lerp(middle, x) + Vector3.new(0, math.sin(x * math.pi) * 3, 0)
		popping.bubble:draw(popping.bubble.at, now, dt, nil, 0.9)
		return 0.02, nil
	end
	local size, shake, grow, tall = Poses.Pop(popping.time - FLY)
	if size > 0 then
		popping.bubble:draw(middle + Vector3.new(shake, 0, 0), now, dt, Poses.squash(1 + shake * 0.3), size, shake * 0.5)
		return 0.02, nil
	end
	if popping.bubble then
		local rarity = Config.Dreams[slot.id].Rarity
		local color = Config.RarityColors[rarity]
		popping.bubble.at = middle
		popping.bubble:burst()
		popping.bubble = nil
		Fx.burst(middle, color, if rarity == "SuperRare" or slot.mutation ~= "" then 26 else 12, 15)
		Fx.ring(top(slot) + Vector3.new(0, 0.1, 0), color, 14)
		if popping.mine then
			Bases.revealed(slot.id, slot.mutation)
		end
	end
	if popping.time > FLY + Poses.PopTime then
		slot.popping = nil
	end
	return math.max(0.02, grow), Poses.squash(math.clamp(tall, 0.6, 1.5))
end

local function stepSlot(slot, dt, now, eye)
	local id = slot.pad:GetAttribute("Dream") or ""
	if id ~= slot.id or (slot.pad:GetAttribute("Born") or 0) ~= slot.born then
		slot.born = slot.pad:GetAttribute("Born") or 0
		change(slot, id, now)
	end
	if not slot.dream then
		return
	end
	local scale, popSquash = 1, nil
	if slot.popping then
		scale, popSquash = pop(slot, dt, now)
	elseif (slot.pad.Position - eye).Magnitude > 260 then
		return
	end
	if slot.mutation == "Rainbow" then
		slot.dream:paint("Rainbow", now)
	end
	local pose, squash = Poses.Dream[slot.id](now + slot.offset)
	if popSquash then
		squash *= popSquash
	end
	slot.dream:draw(CFrame.new(top(slot)), pose, squash, scale)

	-- Your own dreams show how much they earn.
	if slot.plot:GetAttribute("Owner") == me.UserId and not slot.popping then
		slot.coin -= dt
		if slot.coin <= 0 then
			slot.coin = 3
			Fx.word("+" .. Rules.short(Rules.pay(slot.id, slot.mutation) * 3), top(slot) + Vector3.new(0, 5, 0), Color3.fromRGB(190, 255, 170), 1.5, 1.2)
		end
	end
end

local COLORS = {
	Color3.fromRGB(150, 150, 175), Color3.fromRGB(255, 130, 190), Color3.fromRGB(235, 80, 75),
	Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 130, 50), Color3.fromRGB(190, 200, 225),
}

local function stepBelt(belt, dt)
	local owner = Players:GetPlayerByUserId(belt.plot:GetAttribute("Owner") or 0)
	local running = owner ~= nil and owner:GetAttribute("OnTreadmill") == true
	local tier = owner and owner:GetAttribute("Treadmill") or 1
	belt.speed += ((if running then 14 + tier * 2 else 0) - belt.speed) * (1 - math.exp(-5 * dt))
	if belt.speed < 0.05 and belt.drawn == tier then
		return
	end
	belt.drawn = tier
	local length = belt.belt.Size.Z - 0.8
	belt.move = (belt.move + belt.speed * dt) % length
	for i, stripe in belt.stripes do
		local z = length / 2 - (belt.move + i / #belt.stripes * length) % length
		stripe.Color = COLORS[tier]
		stripe.CFrame = belt.belt.CFrame * CFrame.new(0, belt.belt.Size.Y / 2 + 0.02, z)
	end
end

function Bases.step(dt, now, eye)
	for _, slot in slots do
		stepSlot(slot, dt, now, eye)
	end
	for _, belt in belts do
		stepBelt(belt, dt)
	end
end

return Bases
