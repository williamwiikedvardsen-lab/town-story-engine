-- Flickering lights, music and that feeling that he is close.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Mood = { fear = 0, hour = 0, power = 1 }
local lamps, signs, sounds = {}, {}, {}
local HUNTERS = { "Soggy", "Chomps", "Penguins", "Guard" } -- each of them has their own music
local color = Lighting:WaitForChild("Color")

local function sound(name, looped)
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Volume, s.Looped = name, Config.Sounds[name][1], if looped then 0 else Config.Sounds[name][2], looped
	s.Parent = SoundService
	sounds[name] = s
	if looped then
		s:Play()
	end
	return s
end

-- bulbs[i] belongs to lamp i. words: the glowing thing that belongs to another light, by the name of that light.
function Mood.start(bulbs, words)
	for i, post in workspace:WaitForChild("Lights"):GetChildren() do
		local number, hour = post:GetAttribute("Lamp"), post:GetAttribute("Hour") or 0
		if number then
			local bulb = bulbs[number]
			table.insert(lamps, { light = post.Light, cone = post.Cone, at = post.Position, bulb = bulb, warm = bulb and bulb.Color, seed = number * 13.7, tired = number % 3 == 2, power = post.Light.Brightness, hour = hour })
		else
			local mesh = words[post.Name]
			table.insert(signs, { light = post.Light, mesh = mesh, color = mesh and mesh.Color, seed = #signs * 31.3, power = post.Light.Brightness, hour = hour, tunnel = post:GetAttribute("Tunnel") })
		end
	end
	for _, name in { "Night", "Rush", "Surf", "Cave", "Free", "Pipes" } do
		sound(name, true)
	end
	for _, who in HUNTERS do
		sound("Chase" .. who, true).PlaybackSpeed = Config.Sounds["Chase" .. who][3]
	end
	for _, name in { "Scream", "Splash", "Click", "Thud", "Bell", "Wade", "Rattle", "Coin" } do
		sound(name, false)
	end
	sounds.Night.Volume = Config.Sounds.Night[2]
end

function Mood.play(name, speed)
	sounds[name].PlaybackSpeed = speed or 1
	sounds[name].TimePosition = 0
	sounds[name]:Play()
end
function Mood.stop(name)
	sounds[name]:Stop()
end

local function slide(s, goal, rate, dt)
	s.Volume += (goal - s.Volume) * (1 - math.exp(-rate * dt))
end

-- An old light: mostly on, sometimes stuttering.
local function level(t, seed, bad)
	local slow = math.noise(t * 0.5, seed, 0.3) + 0.5
	if slow > (if bad then 0.45 else 0.78) then
		return if math.noise(t * 19, seed, 0.7) > -0.05 then 1 else 0.12
	end
	return 0.94 + 0.06 * math.sin(t * 47 + seed)
end

Mood.level = level

-- Lights that belong to a later hour stay dark, and come on stuttering when it strikes.
local function awake(hour, seed, t)
	local late = Mood.hour - hour
	if hour == 0 or late > 0.05 then
		return 1
	end
	return if late > 0.01 and math.noise(t * 14, seed, 0.9) > 0.05 then 1 else 0
end

local OFF = Color3.fromRGB(34, 32, 30)

-- threat (0 to 1) is how close something else than Soggy is. loud = { Rush = 0, Surf = 0, Cave = 0, Free = 0, Pipes = 0 } (0 to 1).
-- hunter is who comes for you right now ("Soggy", "Chomps", "Penguins", "Guard" or nil): that is whose music you hear.
function Mood.update(dt, t, duckAt, hereAt, chased, threat, loud, hunter)
	local out = workspace:GetAttribute("Blackout")
	local since = out and workspace:GetServerTimeNow() - out
	local power = 1
	if since and since >= 0 and since < 2.6 then
		power = if since < 1.9 then 0 else (if math.noise(t * 22, 3, 0.2) > 0 then 0.8 else 0)
		if Mood.out ~= out then
			Mood.out = out
			Mood.play("Thud", 0.35)
		end
	end
	Mood.power = power
	for _, lamp in lamps do
		local gap = (lamp.at - duckAt).Magnitude
		local x = level(t, lamp.seed, lamp.tired or gap < 34) * power
		if gap < 20 then
			x *= 0.25
		end
		x *= awake(lamp.hour, lamp.seed, t)
		lamp.light.Brightness = lamp.power * x
		lamp.cone.Transparency = NumberSequence.new(1 - 0.16 * x, 1)
		if lamp.bulb then
			lamp.bulb.Color = OFF:Lerp(lamp.warm, x)
		end
	end
	for i, sign in signs do
		local x = level(t, sign.seed, sign.mesh ~= nil and i % 3 == 2) * power * awake(sign.hour, sign.seed, t)
		if sign.tunnel and Mood.tunnelDark then
			x = 0
		end
		sign.light.Brightness = sign.power * x
		if sign.mesh then
			sign.mesh.Color = OFF:Lerp(sign.color, x)
		end
	end

	local near = math.max(threat, math.clamp(1 - (duckAt - hereAt).Magnitude / 55, 0, 1))
	local goal = if chased then 1 else near * 0.6
	Mood.fear += (goal - Mood.fear) * (1 - math.exp(-(if goal > Mood.fear then 3 else 0.8) * dt))
	color.Saturation = -0.12 - 0.4 * Mood.fear
	color.Contrast = 0.08 + 0.14 * Mood.fear
	color.TintColor = Color3.new(1, 1 - 0.12 * Mood.fear, 1 - 0.14 * Mood.fear)

	Mood.hunter = hunter
	for _, who in HUNTERS do
		local music, on = sounds["Chase" .. who], who == hunter
		if on and music.Volume < 0.02 then
			music.TimePosition = 0 -- always from the beginning
		end
		-- the party music of the penguins stops at once, like in musical statues
		slide(music, if on then Config.Sounds["Chase" .. who][2] else 0, if who == "Penguins" then 12 elseif on then 2.5 else 0.7, dt)
	end
	slide(sounds.Night, if loud.Free > 0 then 0 elseif hunter then 0.1 else Config.Sounds.Night[2], 1, dt)
	for name, much in loud do
		slide(sounds[name], Config.Sounds[name][2] * much, if name == "Rush" then 5 else 1.5, dt)
	end
	-- a heartbeat that gets faster the closer he is
	if Mood.fear > 0.15 and t > (Mood.beat or 0) then
		Mood.beat = t + 1.15 - 0.65 * Mood.fear
		sounds.Thud.Volume = 0.25 + 0.6 * Mood.fear
		Mood.play("Thud", 0.42)
	end
end

return Mood
