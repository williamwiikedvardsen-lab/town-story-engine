-- Everything that moves by the wave pool: the gate, the clock, the grate, the waves, rings on the water and the swim rings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Mood = require(script.Parent.Mood)
local Croc = require(script.Parent.Croc)

local me = Players.LocalPlayer
local models = ReplicatedStorage:WaitForChild("Models")
local pool, gate = Layout.wave, Layout.gate
local mid = (gate.x0 + gate.x1) / 2
local Bay = { time = 0, hour = 0, waves = 0, floats = {} }

local doors, hands, grate, hanging, eyes, eyeLights, crests = {}, {}, nil, nil, nil, {}, {}
local worn = {} -- player -> their swim ring
local rings, nextRing = {}, 1
local meshes, folder
local BRIGHT, DULL = Color3.fromRGB(255, 196, 54), Color3.fromRGB(46, 38, 20)

local function copy(name)
	local part = meshes[name] and meshes[name]:Clone()
	if part then
		part.Parent = folder
		return { part = part, center = CFrame.new(models[name]:GetAttribute("Center")), size = models[name]:GetAttribute("Size") }
	end
	return nil
end
local function put(thing, at)
	if thing then
		thing.part.CFrame = at * thing.center
	end
end

function Bay.start(all, parent)
	meshes, folder = all, parent
	doors = { copy("WaveDoor"), copy("WaveDoor") }
	for _, side in { -1, 1 } do
		table.insert(hands, { side = side, hour = copy("ClockHour"), minute = copy("ClockMinute") })
	end
	grate, hanging, eyes = copy("CrocGrate"), copy("SwimRing"), meshes.CrocEyes
	put(hanging, CFrame.new(pool.ring.X, 1.55, pool.ring.Z + 0.9) * CFrame.Angles(math.rad(82), 0, 0))
	for i = 1, 12 do
		rings[i] = copy("Ripple")
		if rings[i] then
			rings[i].part.Transparency, rings[i].part.CastShadow = 1, false
		end
	end
	for i = 1, 3 do
		crests[i] = copy("Wave")
		if crests[i] then
			crests[i].part.Transparency, crests[i].part.CastShadow = 1, false
		end
	end
	for _, side in { -1, 1 } do
		local spot = Instance.new("Part")
		spot.Size, spot.Transparency, spot.Anchored = Vector3.one, 1, true
		spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
		spot.CFrame = CFrame.new(mid + side * 8.4, 22, pool.north + 12)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = BRIGHT, 46, 0
		light.Parent = spot
		spot.Parent = folder
		table.insert(eyeLights, light)
	end
end

local function ripple(at, size, height)
	local r = rings[nextRing]
	if r then
		r.born, r.at, r.big = os.clock(), Vector3.new(at.X, (height or pool.water) + 0.08, at.Z), size
	end
	nextRing = nextRing % #rings + 1
end
Bay.ripple = ripple

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- The clock on the wall: 1.5 means half past one.
local function readClock()
	local midnight = workspace:GetAttribute("Night")
	return if midnight then math.clamp((workspace:GetServerTimeNow() - midnight) / Config.Night.HourSeconds, 0, 6) else 0
end

function Bay.words(time)
	local minutes = math.floor(time * 60)
	local hour = minutes // 60
	return string.format("%d:%02d AM", if hour == 0 then 12 else hour, minutes % 60)
end

local nextMine, nextHis, lift, warned = {}, 0, 0, false

-- root is my own body, or nil.
function Bay.update(dt, t, root)
	local time = readClock()
	Bay.time, Bay.hour = time, math.floor(time)
	Mood.hour = time
	local water = pool.water

	-- the gate opens by itself at one o'clock
	local open = smooth((time - 1) * Config.Night.HourSeconds / 4)
	put(doors[1], CFrame.new(gate.x0, 0, gate.z) * CFrame.Angles(0, math.rad(104 * open), 0))
	put(doors[2], CFrame.new(gate.x1, 0, gate.z) * CFrame.Angles(0, math.pi - math.rad(97 * open), 0))
	for _, h in hands do
		local base = CFrame.new(mid, 20.8, gate.z + h.side * 1.62) * CFrame.Angles(0, if h.side > 0 then 0 else math.pi, 0)
		put(h.hour, base * CFrame.Angles(0, 0, -math.rad(time * 30)))
		put(h.minute, base * CFrame.Angles(0, 0, -math.rad(time % 1 * 360)))
	end

	-- the wave machine: first the big eyes light up, then the grate opens and the waves come
	local started = workspace:GetAttribute("Waves")
	local since = started and workspace:GetServerTimeNow() - started
	local left = (Config.Waves.At - time % 1) * Config.Night.HourSeconds
	local soon = Bay.hour >= 1 and Bay.hour < 6 and left > 0 and left < Config.Waves.Warning
	if soon and not warned then
		Mood.play("Bell", 0.11)
		Mood.play("Thud", 0.2)
	end
	warned = soon
	Bay.waves += ((if since then 1 else 0) - Bay.waves) * (1 - math.exp(-1.2 * dt))
	lift += ((if since then 1 else 0) - lift) * (1 - math.exp(-1.6 * dt))
	put(grate, CFrame.new(0, lift * 14, pool.north + 0.5))
	local shine = if Bay.hour < 1 then 0 elseif since then 1 elseif soon then 0.5 + 0.5 * math.sin(t * 16) else (if math.noise(t * 1.7, 4.2, 0.3) > 0.12 then 0.1 else 0.34)
	if eyes then
		eyes.Color = DULL:Lerp(BRIGHT, shine)
	end
	for _, light in eyeLights do
		light.Brightness = 2.6 * shine
	end
	workspace.Terrain.WaterWaveSize = 0.03 + 0.5 * Bay.waves
	workspace.Terrain.WaterWaveSpeed = 3 + 20 * Bay.waves

	local tops = {}
	for i, crest in crests do
		local tall = 0
		if since then
			local number = math.floor(since / Config.Waves.Every) - i + 1
			local age = since - number * Config.Waves.Every
			local z = pool.mouth.z + 6 + age * Config.Waves.Speed
			if number >= 0 and number * Config.Waves.Every < Config.Waves.Seconds - 4 and z < -103 then
				tall = smooth(age / 1.3) * (1 - smooth((z + 120) / 17))
				tops[i] = { z = z, tall = tall }
				crest.part.Size = crest.size * Vector3.new(1, math.max(0.05, tall * 1.45), 1)
				crest.part.CFrame = CFrame.new(crest.center.X, water - 0.1 + crest.center.Y * tall * 1.45, z + crest.center.Z)
			end
		end
		crest.part.Transparency = if tall > 0.02 then 0.12 else 1
	end
	local function swell(z)
		local high = 0
		for _, top in tops do
			high += 3 * top.tall * math.exp(-((z - top.z) / 3.6) ^ 2)
		end
		return high
	end

	-- things that float
	for i, f in Bay.floats do
		local at = f.at
		local bob = math.sin(t * 1.1 + i * 2) * 0.1 + swell(at.Z)
		f.part.CFrame = CFrame.new(at.X + math.sin(t * 0.13 + i) * 1.6, at.Y + bob, at.Z + math.cos(t * 0.11 + i * 3) * 1.6)
			* CFrame.Angles(math.sin(t * 0.9 + i) * 0.06 + bob * 0.06, f.turn + t * 0.05, math.cos(t * 0.8 + i * 2) * 0.06) * f.center
	end

	-- the waves carry you back to the beach
	Bay.wet = root ~= nil and Layout.wet(root.Position)
	if Bay.wet and not root.Anchored then
		for _, top in tops do
			if math.abs(root.Position.Z - top.z) < 4.5 then
				root.CFrame += Vector3.new(0, 0, Config.Waves.Push * top.tall * dt)
			end
		end
	end

	-- rings on the water: everyone who moves makes them. So does he.
	for _, player in Players:GetPlayers() do
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if body and Layout.wet(body.Position) then
			local v = body.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			if speed > 2.5 and t > (nextMine[player] or 0) then
				nextMine[player] = t + 5 / (speed + 2)
				ripple(body.Position, 2 + speed * 0.25)
			end
		end
		-- the swim ring you wear
		local has = player:GetAttribute("Ring") == true and body ~= nil
		if has and not worn[player] then
			worn[player] = copy("SwimRing")
			Mood.play("Click", 0.6)
		end
		if worn[player] then
			worn[player].part.Transparency = if has and not (player == me and Bay.hideMe) then 0 else 1
			if has then
				put(worn[player], body.CFrame * CFrame.new(0, -0.5, 0) * CFrame.Angles(0.06, 0, 0.05))
			end
		end
	end
	if hanging then
		hanging.part.Transparency = if me:GetAttribute("Ring") then 1 else 0
	end
	workspace.RingSpot.RingPrompt.Enabled = not me:GetAttribute("Ring")
	if Croc.up and t > nextHis then
		nextHis = t + (if Croc.state == "Stalk" then 0.5 else 1.1)
		ripple(Croc.eyes or Croc.at, if Croc.state == "Stalk" then 4.5 else 3)
	end
	for _, r in rings do
		local age = if r.born then (t - r.born) / 2.2 else 1
		if age < 1 then
			local wide = 0.9 + r.big * (1 - (1 - age) ^ 2)
			r.part.Size = Vector3.new(wide * 2, 0.06, wide * 2)
			r.part.CFrame = CFrame.new(r.at)
			r.part.Transparency = 0.66 + 0.34 * age
		elseif r.born then
			r.born, r.part.Transparency = nil, 1
		end
	end
end

-- Somebody left: put their ring away.
Players.PlayerRemoving:Connect(function(player)
	if worn[player] then
		worn[player].part:Destroy()
		worn[player] = nil
	end
	nextMine[player] = nil
end)

return Bay
