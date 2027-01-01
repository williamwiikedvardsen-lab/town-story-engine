-- Every animation in the game, as math. Each function gets a time in seconds and returns a pose
-- (bone name -> how far it is turned or moved) and a squash (how stretched the whole character is).

local sin, cos, abs, max, min, pi = math.sin, math.cos, math.abs, math.max, math.min, math.pi
local v3 = Vector3.new
local TAU = pi * 2

local Poses = {}

local function turn(x, y, z)
	return CFrame.Angles(x or 0, y or 0, z or 0)
end

local function move(x, y, z, rx, ry, rz)
	return CFrame.new(x or 0, y or 0, z or 0) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
end

-- Squash that keeps the same volume: shorter means wider.
local function squash(y)
	local side = 1 / math.sqrt(y)
	return v3(side, y, side)
end
Poses.squash = squash

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
Poses.smooth = smooth

-- Goes from 0 to 1, shoots a little past, then settles. This is what makes things feel bouncy.
local function springy(x)
	if x <= 0 then
		return 0
	elseif x >= 1 then
		return 1
	end
	return 1 - math.exp(-6 * x) * cos(x * 12) * (1 - x)
end
Poses.springy = springy

-- A quick twitch that happens once in a while.
local function twitch(t, every, length)
	local now = t % every
	return if now < length then sin(now / length * pi * 3) * (1 - now / length) else 0
end

-- ---------- the puppy ----------
Poses.Puppy = {}

local CURLED = {
	legFL = move(0, 0, -0.5, 1.35, 0, 0), legFR = move(0, 0, -0.5, 1.35, 0, 0),
	legBL = move(-0.3, 0, -0.6, 1.3, 0.3, 0), legBR = move(0.3, 0, -0.6, 1.3, -0.3, 0),
}

function Poses.Puppy.Sleep(t)
	local breath = sin(t * 1.9)
	local pose = table.clone(CURLED)
	pose.body = move(0, -1.35, 0)
	pose.head = move(0, -2.15 + breath * 0.1, -0.5, -0.06 + breath * 0.03, 0, 0.09)
	pose.earL = turn(0, 0, twitch(t + 1.3, 4.7, 0.5) * 0.35)
	pose.earR = turn(0, 0, twitch(t, 6.1, 0.5) * 0.35)
	pose.tail = turn(0.5, sin(t * 0.9) * 0.25 + twitch(t, 5.3, 0.9) * 0.5, 0)
	pose.capTip = turn(0, 0, breath * 0.12 - 0.15)
	return pose, squash(1 + breath * 0.035)
end

-- Two seconds: notice, jump up, look around, get ready to run.
function Poses.Puppy.Wake(t)
	local up = springy(t / 0.55)
	local hop = if t > 0.12 and t < 0.62 then sin((t - 0.12) / 0.5 * pi) else 0
	local look = if t > 0.7 and t < 1.35 then sin((t - 0.7) / 0.65 * TAU) else 0
	local ready = smooth((t - 1.35) / 0.3)
	local wiggle = ready * sin(t * 26) * 0.1
	local pose = {
		body = move(0, hop * 2.1 - ready * 0.55, ready * 0.5, -ready * 0.16, wiggle, 0),
		head = move(0, -2.1 * (1 - up), 0, 0.12 * hop + ready * 0.2, look * 0.6, look * 0.1),
		earL = turn(0, 0, -hop * 1.2 - ready * 0.25), earR = turn(0, 0, hop * 1.2 + ready * 0.25),
		capTip = turn(0, 0, hop * 0.9 - look * 0.3),
		tail = turn(-0.3 * up, wiggle * 5, 0),
		jaw = turn(-0.25 * hop, 0, 0),
	}
	for name, curled in CURLED do
		local hind = name == "legBL" or name == "legBR"
		pose[name] = curled:Lerp(turn(hop * (if hind then -0.5 else 0.5) + ready * (if hind then 0.3 else 0.45), 0, 0), up)
	end
	local y = 1
	if t < 0.12 then
		y = 1 - 0.2 * sin(t / 0.12 * pi / 2)
	elseif t < 0.62 then
		y = 0.8 + 0.34 * smooth((t - 0.12) / 0.15)
	elseif t < 0.95 then
		y = 1 - 0.18 * sin((t - 0.62) / 0.33 * pi)
	end
	return pose, squash(y)
end

-- Gallop. phase goes up by 1 for every stride, so the legs always match the ground.
function Poses.Puppy.Run(phase, lean)
	local a = phase * TAU
	local air = max(0, sin(a))
	local pose = {
		body = move(0, air * 1.25, 0, sin(a + 1.1) * 0.2, 0, lean or 0),
		head = move(0, sin(a - 0.6) * 0.14, 0, -sin(a + 0.8) * 0.16, 0, 0),
		legFL = turn(sin(a + 0.5) * 1.05, 0, 0), legFR = turn(sin(a + 0.15) * 1.05, 0, 0),
		legBL = turn(-sin(a + 0.25) * 1.05, 0, 0), legBR = turn(-sin(a - 0.1) * 1.05, 0, 0),
		earL = turn(0, 0, -0.55 - cos(a) * 0.5), earR = turn(0, 0, 0.55 + cos(a) * 0.5),
		tail = turn(0.25, sin(a * 2) * 0.5, 0),
		jaw = turn(-0.28 - air * 0.15, 0, 0),
		cap = turn(-0.1, 0, 0), capTip = turn(-0.5, 0, sin(a - 1) * 0.35),
	}
	return pose, squash(1 + (air - 0.35) * 0.13)
end

-- Skids to a stop at the safe line, sits down and looks sad.
function Poses.Puppy.GiveUp(t)
	local stop = 1 - smooth(t / 0.45)
	local sit = smooth((t - 0.35) / 0.4)
	local tilt = springy((t - 0.7) / 0.5)
	local sigh = if t > 1.1 then sin((t - 1.1) * 3) * 0.05 else 0
	return {
		body = move(0, -0.55 * sit, 0, stop * 0.35 + sit * 0.42, 0, 0),
		head = move(0, sigh, 0, -stop * 0.3 - sit * 0.5, 0, tilt * 0.3),
		legFL = turn(stop * 0.9 - sit * 0.4, 0, 0), legFR = turn(stop * 0.9 - sit * 0.4, 0, 0),
		legBL = move(0, 0.25 * sit, 0, stop * 0.9 + sit * 0.95, 0, 0), legBR = move(0, 0.25 * sit, 0, stop * 0.9 + sit * 0.95, 0, 0),
		earL = turn(0, 0, tilt * 0.22), earR = turn(0, 0, -tilt * 0.22),
		tail = turn(-0.4 * sit, 0, 0),
	}, squash(1 - 0.12 * stop * smooth(t / 0.1))
end

-- A happy bonk when it catches someone.
function Poses.Puppy.Caught(t)
	local leap = if t < 0.45 then sin(t / 0.45 * pi) else 0
	local land = if t > 0.45 and t < 0.8 then sin((t - 0.45) / 0.35 * pi) else 0
	local happy = smooth((t - 0.6) / 0.3)
	return {
		body = move(0, leap * 1.9, -leap * 1.2, leap * 0.3, happy * sin(t * 16) * 0.12, 0),
		head = move(0, 0, 0, -leap * 0.35, 0, happy * sin(t * 8) * 0.2),
		legFL = turn(leap * 1.2, 0, 0), legFR = turn(leap * 1.2, 0, 0),
		legBL = turn(-leap * 0.9, 0, 0), legBR = turn(-leap * 0.9, 0, 0),
		earL = turn(0, 0, -leap), earR = turn(0, 0, leap),
		tail = turn(0, happy * sin(t * 22) * 0.8, 0),
		jaw = turn(-0.3, 0, 0),
	}, squash(1 - land * 0.2 + leap * 0.1)
end

-- A calm trot back to bed.
function Poses.Puppy.Return(phase)
	local a = phase * TAU
	return {
		body = move(0, abs(sin(a)) * 0.3, 0, 0, 0, sin(a) * 0.05),
		head = turn(-0.14, sin(a * 0.5) * 0.1, 0),
		legFL = turn(sin(a) * 0.6, 0, 0), legBR = turn(sin(a) * 0.6, 0, 0),
		legFR = turn(-sin(a) * 0.6, 0, 0), legBL = turn(-sin(a) * 0.6, 0, 0),
		tail = turn(0, sin(a) * 0.4, 0),
		capTip = turn(0, 0, sin(a) * 0.25),
	}, squash(1 + abs(sin(a)) * 0.03)
end

-- ---------- the dreams ----------
-- Each dream has its own little personality. They all loop forever.
Poses.Dream = {}
local Dream = Poses.Dream

function Dream.FlyingSheep(t)
	local flap = sin(t * 11)
	return {
		body = move(0, 0.75 + sin(t * 2.2) * 0.35, 0, sin(t * 2.2 + 1) * 0.1, 0, sin(t * 1.3) * 0.08),
		wingL = turn(0, 0, -flap * 0.65 - 0.2), wingR = turn(0, 0, flap * 0.65 + 0.2),
		head = turn(sin(t * 2.2 + 2) * 0.1, twitch(t, 4, 0.8) * 0.3, 0),
		legs = turn(sin(t * 2.2 - 0.8) * 0.3, 0, 0),
	}, squash(1 - flap * 0.02)
end

function Dream.TalkingToothbrush(t)
	local talking = if t % 3.2 < 1.9 then abs(sin(t * 9)) else 0
	local beat = sin(t * 4.5)
	return {
		body = move(0, 0, 0, 0, sin(t * 1.4) * 0.3, beat * 0.09),
		head = turn(talking * 0.12, 0, sin(t * 4.5 - 0.7) * 0.13),
		jaw = move(0, -talking * 0.14, 0, -talking * 0.3, 0, 0),
		armL = turn(0, 0, -0.5 - talking * 0.7 * abs(sin(t * 4.5))), armR = turn(0, 0, 0.5 + talking * 0.7 * abs(cos(t * 4.5))),
	}, squash(1 + sin(t * 9) * 0.03)
end

function Dream.DancingSock(t)
	local a = t * 5.2
	local hop = abs(sin(a))
	return {
		foot = move(sin(a) * 0.35, hop * 0.5, 0, 0, sin(a * 0.5) * 0.45, sin(a) * 0.1),
		mid = turn(0, 0, -sin(a - 0.5) * 0.24),
		top = turn(0, sin(a * 0.5 - 0.8) * 0.2, sin(a - 1.1) * 0.36),
	}, squash(0.91 + hop * 0.16)
end

function Dream.PillowPenguin(t)
	local a = t * 4.2
	local cheer = if t % 5 > 4 then sin((t % 5 - 4) * pi) else 0
	return {
		body = move(sin(a) * 0.12, cheer * 0.7, 0, 0, sin(a) * 0.1, sin(a) * 0.15),
		head = turn(0, sin(a * 0.5) * 0.2, -sin(a - 0.6) * 0.13),
		wingL = turn(0, 0, -0.35 - cheer * 1.5 + sin(a) * 0.15), wingR = turn(0, 0, 0.35 + cheer * 1.5 + sin(a) * 0.15),
		footL = move(0, max(0, sin(a)) * 0.35 + cheer * 0.7, 0, max(0, sin(a)) * 0.35, 0, 0),
		footR = move(0, max(0, -sin(a)) * 0.35 + cheer * 0.7, 0, max(0, -sin(a)) * 0.35, 0, 0),
	}, squash(1 + cheer * 0.07)
end

function Dream.GrumpyAlarmClock(t)
	local cycle = t % 3.6
	local ring = if cycle > 2.3 then min(1, (cycle - 2.3) * 5) * min(1, (3.6 - cycle) * 5) else 0
	local shake = sin(t * 52) * ring
	local tap = if ring == 0 then max(0, sin(t * 7)) else 0
	return {
		body = move(shake * 0.1, ring * 0.35 + abs(shake) * 0.1, 0, 0, sin(t * 1.5) * 0.12, shake * 0.1),
		bells = turn(0, 0, -shake * 0.16),
		hammer = turn(0, 0, sin(t * 52 + 1) * ring * 0.6),
		brows = move(0, -ring * 0.12 + sin(t * 2) * 0.04, 0),
		footL = move(0, ring * 0.35, 0, ring * sin(t * 30) * 0.4, 0, 0),
		footR = move(0, ring * 0.35 + tap * 0.2, 0, tap * 0.3 - ring * sin(t * 30) * 0.4, 0, 0),
	}, squash(1 + ring * 0.07)
end

function Dream.PancakeCat(t)
	local a = t * 2.4
	local flip = if t % 6 > 5 then (t % 6 - 5) else 0
	return {
		plate = move(0, 0, 0, 0, sin(t * 0.8) * 0.25, 0),
		cake1 = move(sin(a) * 0.1, 0, 0, 0, 0, sin(a) * 0.04),
		cake2 = move(sin(a - 0.5) * 0.14, sin(flip * pi) * 1.5, 0, 0, smooth(flip) * TAU, sin(a - 0.5) * 0.05),
		head = move(sin(a - 1) * 0.12, abs(sin(a)) * 0.06, 0, sin(t * 1.7) * 0.05, 0, sin(a - 1) * 0.09),
		earL = turn(0, 0, twitch(t, 3.3, 0.4) * 0.35), earR = turn(0, 0, -twitch(t + 0.8, 4.1, 0.4) * 0.35),
		tail = turn(0, sin(t * 2) * 0.5, sin(t * 2 - 0.8) * 0.3),
	}, squash(1 + sin(a * 2) * 0.03)
end

function Dream.HomeworkMonster(t)
	local cycle = t % 1.5
	local open = if cycle < 0.55 then smooth(cycle / 0.55) elseif cycle < 0.7 then 1 - smooth((cycle - 0.55) / 0.12) else 0
	local bite = if cycle > 0.62 and cycle < 0.9 then sin((cycle - 0.62) / 0.28 * pi) else 0
	local a = t * 4.2
	return {
		low = move(0, 0.04, -bite * 0.3, -bite * 0.1, sin(t * 1.2) * 0.2, sin(a) * 0.05),
		top = turn(open * 0.62, 0, 0),
		armL = turn(0, 0.3, 0.3 - open * 0.9 + bite * 0.5), armR = turn(0, -0.3, -0.3 + open * 0.9 - bite * 0.5),
		footL = move(0, max(0, sin(a)) * 0.25, 0), footR = move(0, max(0, -sin(a)) * 0.25, 0),
	}, squash(1 + open * 0.07 - bite * 0.13)
end

function Dream.UnderBedHand(t)
	local pose = {
		palm = move(sin(t * 1.3) * 0.25, 0.2 + sin(t * 3) * 0.1, 0, 0.12 + sin(t * 3 + 1) * 0.05, sin(t * 1.3) * 0.28, 0),
		eye = turn(sin(t * 0.9) * 0.2, sin(t * 2.1) * 0.5, 0),
		wrist = turn(0, -sin(t * 1.3) * 0.25, 0),
	}
	for i = 1, 5 do
		local tap = max(0, sin(t * 7 - i * 0.9))
		pose["f" .. i] = turn(tap * 0.55, 0, 0)
		pose["f" .. i .. "b"] = turn(-tap * 0.3, 0, 0)
	end
	return pose, squash(1 + sin(t * 3) * 0.02)
end

-- ---------- bubbles ----------
-- Returns where the bubble is (added to its normal spot), and its squash.
function Poses.Bubble(t, kind)
	if kind == "Nightmare" then
		local shake = if t % 1.6 < 0.7 then 1 else 0.25
		return v3(sin(t * 43) * 0.14 * shake, sin(t * 2) * 0.3 + sin(t * 37) * 0.1 * shake, cos(t * 39) * 0.12 * shake),
			v3(1 + sin(t * 17) * 0.06 * shake, 1 - sin(t * 17) * 0.06 * shake, 1 + cos(t * 15) * 0.05 * shake)
	end
	return v3(sin(t * 1.1) * 0.25, sin(t * 1.9) * 0.4, 0),
		v3(1 + sin(t * 3.1) * 0.045, 1 + sin(t * 3.1 + 2.1) * 0.045, 1 + sin(t * 3.1 + 4.2) * 0.045)
end

Poses.PopTime = 1.7
Poses.PopMoment = 1.15

-- The bubble lands, shakes three times (harder each time), then pops and the dream jumps out.
-- Returns the bubble size (0 means popped), how much it shakes, and the dream's size and squash.
function Poses.Pop(t)
	if t < Poses.PopMoment then
		local x = t / Poses.PopMoment
		local beat = (x * 3) % 1
		local power = math.ceil(x * 3) / 3
		return 1 + 0.12 * x + sin(beat * pi) * 0.13 * power, sin(beat * TAU * 2) * 0.3 * power * (1 - beat), 0, 1
	end
	local x = (t - Poses.PopMoment) / (Poses.PopTime - Poses.PopMoment)
	local grow = springy(x)
	return 0, 0, grow, 1 + (grow - 1) * 0.5 + sin(min(1, x * 1.4) * pi) * 0.18
end

return Poses
