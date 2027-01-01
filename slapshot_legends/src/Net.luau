-- Packs the whole match into a tiny message (about 140 bytes), so it can be sent 30 times a second.
local Net = {}

-- skaters: list of { slot, x, z, vx, vz, a, seq, stunned, charging, phantom, down, glove, fast, slow, dodge, cheer }
local FLAGS = { "stunned", "charging", "phantom", "down", "glove", "fast", "slow", "cheer" }
Net.FLAGS = FLAGS

local function i16(b, at, n, scale)
	buffer.writei16(b, at, math.clamp(math.round(n * scale), -32767, 32767))
end

-- p: x, y, z, vx, vy, vz; carrier = slot number or 0
function Net.pack(time, p, carrier, list)
	local b = buffer.create(23 + #list * 16)
	buffer.writef64(b, 0, time)
	buffer.writeu8(b, 8, carrier)
	i16(b, 9, p.x, 200)
	i16(b, 11, p.y, 200)
	i16(b, 13, p.z, 200)
	i16(b, 15, p.vx, 100)
	i16(b, 17, p.vy, 100)
	i16(b, 19, p.vz, 100)
	buffer.writeu8(b, 21, #list)
	for i, e in list do
		local at = 22 + (i - 1) * 16
		buffer.writeu8(b, at, e.slot)
		i16(b, at + 1, e.x, 200)
		i16(b, at + 3, e.z, 200)
		i16(b, at + 5, e.vx, 200)
		i16(b, at + 7, e.vz, 200)
		i16(b, at + 9, e.a, 10000)
		buffer.writeu16(b, at + 11, e.seq % 65536)
		local flags = 0
		for k, name in FLAGS do
			if e[name] then
				flags += 2 ^ (k - 1)
			end
		end
		buffer.writeu8(b, at + 13, flags)
	end
	return b
end

function Net.unpack(b)
	local function n(at, scale)
		return buffer.readi16(b, at) / scale
	end
	local out = {
		time = buffer.readf64(b, 0), carrier = buffer.readu8(b, 8), skaters = {},
		puck = Vector3.new(n(9, 200), n(11, 200), n(13, 200)), speed = Vector3.new(n(15, 100), n(17, 100), n(19, 100)),
	}
	for i = 1, buffer.readu8(b, 21) do
		local at = 22 + (i - 1) * 16
		local e = { x = n(at + 1, 200), z = n(at + 3, 200), vx = n(at + 5, 200), vz = n(at + 7, 200), a = n(at + 9, 10000), seq = buffer.readu16(b, at + 11) }
		local flags = buffer.readu8(b, at + 13)
		for k, name in FLAGS do
			e[name] = flags // 2 ^ (k - 1) % 2 == 1
		end
		out.skaters[buffer.readu8(b, at)] = e
	end
	return out
end

return Net
