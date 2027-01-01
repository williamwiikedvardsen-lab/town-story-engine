-- Saves the blocks and some test poses, for a picture of the animations. Run: lune run tools/rig_sheet out.json
local R, fs, serde, luau, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/process")
local env = { Vector3 = R.Vector3, CFrame = R.CFrame, Color3 = R.Color3, math = math, table = table, tostring = tostring }
local Rig = luau.load(fs.readFile("src/Rig.luau"), { environment = env })()
local V = R.Vector3.new
local out = { kinds = {}, poses = {} }
for t = 1, 2 do for _, g in { false, true } do
	local list = {}
	for _, p in Rig.parts(t, if g then 1 else 17 - t * 4, g) do
		table.insert(list, { l = table.find(Rig.LIMBS, p.limb) - 1, s = { p.size.X, p.size.Y, p.size.Z }, c = { p.cf:GetComponents() }, k = { p.color.R, p.color.G, p.color.B }, t = p.transparency or 0, shape = p.shape, text = p.text, face = p.face, tk = p.ink and { p.ink.R, p.ink.G, p.ink.B }, n = p.name, m = p.material })
	end
	out.kinds[(if g then "G" else "P") .. t] = list
end end
local function shot(kind, x, z, before, move, after, more)
	local s = Rig.state(string.sub(kind, 1, 1) == "G")
	local o = { x = x, z = z, a = 0, vx = 0, vz = 0, puck = V(x + 2.9, 0.25, z + 0.75) }
	for k, v in before do o[k] = v end
	for _ = 1, 90 do Rig.pose(s, o, 1 / 60) end
	for k, v in more or {} do o[k] = v end
	if move then Rig.play(s, move) end
	local cf
	for _ = 0, math.floor(after * 60) do cf = Rig.pose(s, o, 1 / 60) end
	local list = {}
	for i, c in cf do
		for _, n in { c:GetComponents() } do assert(n == n and math.abs(n) < 1e4, "bad pose") end
		list[i] = { c:GetComponents() }
	end
	table.insert(out.poses, { kind = kind, limbs = list, puck = { o.puck.X, o.puck.Y, o.puck.Z } })
end
local fast = { vx = 25, carrying = true }
for i = 0, 5 do shot("P1", i * 9, 0, fast, nil, i * 0.14) end
shot("P2", 0, 9, {}, nil, 0); shot("P2", 9, 9, { carrying = true, charging = true }, nil, 0)
for i, t in { 0.06, 0.17, 0.33 } do shot("P2", 9 + i * 9, 9, { carrying = true, charging = true }, "Shot", t, { charging = false, carrying = false }) end
shot("P2", 45, 9, { vx = 25 }, nil, 0.14, { vx = 20, vz = 14, a = 0.7 })
for i, t in { 0.05, 0.18, 0.36 } do shot("P1", (i - 1) * 9, 18, { carrying = true }, "Lift", t, { carrying = false }) end
shot("P1", 27, 18, { vx = 20 }, "Check", 0.15); shot("P1", 36, 18, {}, nil, 0.3, { stunned = true }); shot("P1", 45, 18, {}, nil, 0.8, { cheer = true })
shot("G2", 0, 27, {}, nil, 0); shot("G2", 9, 27, {}, nil, 0.25, { down = true }); shot("G2", 18, 27, {}, nil, 0.25, { glove = true, puck = V(20, 5, 25.8) })
shot("P2", 27, 27, { vx = 24 }, nil, 0.13, { vx = 8 }); shot("P2", 36, 27, { carrying = true }, "Pass", 0.16, { carrying = false }); shot("G1", 45, 27, { vz = 8 }, nil, 0.1)
if process.args[1] then fs.writeFile(process.args[1], serde.encode("json", out)) end
print("poses ok", #out.poses, "blocks", #out.kinds.P1, #out.kinds.G1)
