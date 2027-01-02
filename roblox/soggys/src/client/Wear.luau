-- Draws what players bought in the gift shop: a costume over their own body, and their swim ring.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Shop = require(Shared.Shop)
local Duck = require(script.Parent.Duck)
local Flock = require(script.Parent.Flock)
local Guard = require(script.Parent.Guard)
local Puppet = require(script.Parent.Puppet)

local me = Players.LocalPlayer
local models = ReplicatedStorage:WaitForChild("Models")
local Wear = {}
local sin, abs = math.sin, math.abs

local MOST = 8 -- so many costumes at the same time, the closest ones. The others just look like themselves.
local FAR = 170
local WITHOUT = { GuardHook = true }

local meshes, folder, lobby, number = nil, nil, false, 0
local outfits = {} -- a player (or a name) -> { costume, puppet, swim, ring, phase, pace, parts }

-- ---------- how a costume moves ----------
-- Walking and running look just like the real ones. That is the scary part.
local Moves = {
	Soggy = { stand = Duck.Pose.Stand, walk = Duck.Pose.Walk, run = Duck.Pose.Chase },
	Guard = {
		stand = function(t)
			return {
				Body = { -3 + sin(t * 1.2) * 1.5, 0, 0, 0, sin(t * 1.2) * 0.05, 0 }, Head = { 3, math.noise(t * 0.3, 7, 0.5) * 90, sin(t * 0.5) * 9 }, Jaw = { -5 - abs(sin(t * 1.2)) * 4, 0, 0 },
				ArmL = { 8 + sin(t) * 3, 0, -9 }, HandL = { 18, 0, 0 }, ArmR = { 6 - sin(t) * 3, 0, 9 }, HandR = { 16, 0, 0 },
			}
		end,
		walk = Guard.Pose.Walk,
		run = Guard.Pose.Hunt,
	},
	Penguin = {
		stand = function(t)
			return { Body = { 0, 0, sin(t * 1.4) * 3 }, Head = { -2, math.noise(t * 0.35, 3, 0.5) * 80, sin(t * 0.8) * 7 }, FlipL = { 0, 0, -8 - abs(sin(t * 1.4)) * 8 }, FlipR = { 0, 0, 8 + abs(sin(t * 1.4)) * 8 } }
		end,
		walk = function(_, p)
			return Flock.waddle(p)
		end,
		run = function(_, p)
			local pose = Flock.waddle(p)
			pose.Body[1], pose.Head[1], pose.FlipL[3], pose.FlipR[3] = -16, 16, -62 + sin(p * 2) * 12, 62 - sin(p * 2) * 12
			return pose
		end,
	},
}
-- (every costume only has some of these joints, and ignores the others)
local Both = {
	air = function(t)
		return {
			Body = { -7, 0, 0 }, Head = { 8, 0, 0 }, Jaw = { -26, 0, 0 }, ArmL = { 24, 0, -84 + sin(t * 19) * 9 }, ArmR = { 24, 0, 84 - sin(t * 19) * 9 }, LegL = { -22, 0, -4 }, LegR = { 30, 0, 4 }, FootL = { -14, 0, 0 }, FootR = { 8, 0, 0 },
			FlipL = { 0, 0, -84 + sin(t * 30) * 22 }, FlipR = { 0, 0, 84 - sin(t * 30) * 22 },
		}
	end,
	sit = function(t, who)
		local low = if who == "Penguin" then -0.2 else -1.7
		return {
			Body = { 9, 0, sin(t * 3) * 2, 0, low, 0 }, Head = { -4, 0, sin(t * 4) * 7 }, Jaw = { -24 - abs(sin(t * 7)) * 8, 0, 0 }, ArmL = { 130, 0, -30 + sin(t * 9) * 8 }, ArmR = { 130, 0, 30 - sin(t * 8) * 8 },
			LegL = { 82, 0, -8 }, LegR = { 82, 0, 8 }, FootL = { if who == "Penguin" then 60 else 6, 0, 0 }, FootR = { if who == "Penguin" then 60 else 6, 0, 0 }, FlipL = { 0, 0, -100 }, FlipR = { 0, 0, 100 },
		}
	end,
	swim = function(t)
		return {
			Body = { -16, 0, sin(t * 2.4) * 4 }, Head = { 14, 0, sin(t * 2) * 6 }, Jaw = { -12, 0, 0 }, ArmL = { 74 + sin(t * 4) * 26, 0, -24 }, ArmR = { 74 - sin(t * 4) * 26, 0, 24 },
			LegL = { sin(t * 7) * 28 - 8, 0, 0 }, LegR = { -sin(t * 7) * 28 - 8, 0, 0 }, FootL = { -24, 0, 0 }, FootR = { -24, 0, 0 }, FlipL = { sin(t * 5) * 40, 0, -60 }, FlipR = { sin(t * 5) * 40, 0, 60 },
		}
	end,
}

-- ---------- putting things on ----------
-- Makes the body of somebody invisible, but not what they hold in their hand.
local function bodyParts(character)
	local parts = {}
	for _, part in character:GetDescendants() do
		if (part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" or part:IsA("Decal")) and not part:FindFirstAncestorOfClass("Tool") then
			table.insert(parts, part)
		end
	end
	return parts
end
function Wear.ghost(character, gone)
	for _, part in bodyParts(character) do
		part.LocalTransparencyModifier = if gone then 1 else 0
	end
end

-- How far the ground is below the middle of somebody.
local function legs(character)
	local humanoid, root = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
	return if not humanoid or humanoid.RigType == Enum.HumanoidRigType.R6 then 3 else humanoid.HipHeight + root.Size.Y / 2
end

local function outfit(key)
	local o = outfits[key]
	if not o then
		o = { phase = 0, pace = 0 }
		outfits[key] = o
	end
	return o
end

local function change(o, costume, swim, parent)
	if o.costume ~= costume then
		if o.puppet then
			o.puppet.folder:Destroy()
		end
		o.costume, o.puppet = costume, nil
		if costume then
			number += 1
			o.puppet = Puppet.new(costume.who, meshes, {}, "Costume" .. number, WITHOUT, costume.size)
			o.puppet.folder.Parent = parent or workspace
			o.fresh = true
		end
	end
	if o.swim ~= swim then
		if o.ring then
			o.ring:Destroy()
		end
		o.swim, o.ring = swim, nil
		if swim and meshes[swim.model] then
			o.ring = meshes[swim.model]:Clone()
			o.ring.Transparency = 0
			o.ring.Parent = parent or folder
		end
	end
end

local function see(o, on, parent)
	if o.puppet and (o.puppet.folder.Parent ~= nil) ~= on then
		o.puppet.folder.Parent = if on then parent or workspace else nil
	end
	if o.ring then
		o.ring.Transparency = if on then 0 else 1
	end
end

-- Dresses somebody who stands at `frame` (the middle of their body).
-- how: "stand", "walk", "run", "air", "sit" or "swim". holds: do they hold a flashlight?
function Wear.dress(key, frame, low, costume, swim, how, t, dt, holds, parent)
	if not meshes then
		return
	end
	local o = outfit(key)
	change(o, costume, swim, parent)
	see(o, true, parent)
	if o.puppet then
		local pose = if Both[how] then Both[how](t, costume.who) else Moves[costume.who][how](t, o.phase)
		if holds and how ~= "sit" then
			pose.ArmR, pose.HandR, pose.FlipR = { 86, 0, 12 }, { 8, 0, 0 }, { 82, 0, 14 }
		end
		o.puppet:ease(pose, if o.fresh then 1 else 1 - math.exp(-20 * dt))
		o.fresh = false
		o.puppet:show(frame * CFrame.new(0, -low, 0))
	end
	if o.ring then
		local big = if costume then costume.ring else 1
		o.ring.Size = models[swim.model]:GetAttribute("Size") * big
		o.ring.CFrame = frame * CFrame.new(0, if costume then -1.2 else -0.5, 0) * CFrame.Angles(0.06, 0, 0.05) * CFrame.new(models[swim.model]:GetAttribute("Center") * big)
	end
end

function Wear.undress(key)
	local o = outfits[key]
	if o then
		change(o, nil, nil)
		outfits[key] = nil
	end
end

-- A copy of you that only you can see. The costume is not part of it: call Wear.dress for that.
function Wear.double()
	local character = me.Character
	if not character then
		return nil
	end
	character.Archivable = true
	local twin = character:Clone()
	for _, thing in twin:GetChildren() do
		if thing:IsA("LuaSourceContainer") or thing:IsA("Tool") then
			thing:Destroy()
		elseif thing.Name == "HumanoidRootPart" then
			thing.Anchored = true
		end
	end
	twin.Name = "You"
	Wear.ghost(twin, false)
	return twin, legs(character)
end

-- What I wear now: my costume (or nil) and my swim ring.
function Wear.mine()
	local costume = Shop.worn(me, "Costume")
	return if costume.who then costume else nil, Shop.worn(me, "Swim")
end

-- ---------- every frame ----------
local function ringOf(player)
	local swim = Shop.worn(player, "Swim")
	return if player:GetAttribute("Ring") == true or (lobby and swim.price > 0) then swim else nil -- in the lobby you can show it off
end

-- hideMe: I hide, somebody has me, or I watch a film.
function Wear.update(dt, t, hideMe)
	if not meshes then
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local near = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local costume = Shop.worn(player, "Costume")
		if not costume.who then
			costume = nil
		end
		if root and (costume or ringOf(player) or outfits[player]) then
			table.insert(near, { player = player, character = character, root = root, costume = costume, far = (root.Position - eye).Magnitude })
		elseif outfits[player] then
			see(outfits[player], false)
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)
	local count = 0
	for _, n in near do
		local player, root = n.player, n.root
		local humanoid = n.character:FindFirstChildOfClass("Humanoid")
		local o = outfit(player)
		local costume = n.costume
		if costume then
			count += 1
			if count > MOST or n.far > FAR then
				costume = nil
			end
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		o.pace += (speed - o.pace) * (1 - math.exp(-9 * dt))
		o.phase += math.min(speed, 20) * 0.95 * dt
		local how = if humanoid and humanoid.Sit then "sit" elseif Layout.wet(root.Position) then "swim" elseif abs(v.Y) > 10 then "air" elseif o.pace > (if lobby then 30 else Config.Player.Walk + 3) then "run" elseif o.pace > 1 then "walk" else "stand"
		local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local frame = if how == "sit" or flat.Magnitude < 0.05 then root.CFrame else CFrame.lookAlong(root.Position, flat.Unit)
		local swim = ringOf(player)
		local holds = n.character:FindFirstChild("Flashlight") ~= nil
		if swim and not o.swim and not lobby and player == me then
			require(script.Parent.Mood).play("Click", 0.6)
		end
		Wear.dress(player, frame, legs(n.character), costume, swim, how, t, dt, holds)
		-- in a cabin nobody sees you, and you don't see the inside of your own costume
		local away = player:GetAttribute("Hidden") ~= nil or (player == me and (hideMe or (eye - root.Position - Vector3.new(0, 1.6, 0)).Magnitude < 2.4))
		see(o, not away)
		if costume then
			if not o.parts or o.body ~= n.character or t > o.checkAt then
				o.parts, o.body, o.checkAt = bodyParts(n.character), n.character, t + 1
			end
			for _, part in o.parts do
				part.LocalTransparencyModifier = 1
			end
		elseif o.parts then
			for _, part in o.parts do
				part.LocalTransparencyModifier = 0
			end
			o.parts = nil
		end
	end
end

-- all: the 3D models. parent: where the swim rings go. inLobby: there everybody shows off the ring they bought.
function Wear.start(all, parent, inLobby)
	meshes, folder, lobby = all, parent, inLobby == true
end

function Wear.stop()
	for key in table.clone(outfits) do
		Wear.undress(key)
	end
	meshes, folder = nil, nil
end

Players.PlayerRemoving:Connect(Wear.undress)

return Wear
