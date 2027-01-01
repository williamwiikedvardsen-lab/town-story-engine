-- Makes VoiceTest.rbxl, a sound board for the commentator. Run: lune run tools/build_voice_test
-- It also presses every button once in a small pretend Roblox.
local R, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local source = fs.readFile("tools/voice_test.client.luau")
local game = R.Instance.new("DataModel")
local floor = R.Instance.new("SpawnLocation")
floor.Anchored, floor.Size = true, R.Vector3.new(60, 1, 60)
floor.Parent = game:GetService("Workspace")
local folder = R.Instance.new("StarterPlayerScripts")
folder.Name, folder.Parent = "StarterPlayerScripts", game:GetService("StarterPlayer")
local s = R.Instance.new("LocalScript")
s.Name, s.Source, s.Parent = "VoiceTest", source, folder
fs.writeFile("VoiceTest.rbxl", R.serializePlace(game))

local presses, said, clock, me = {}, {}, 0, R.Instance.new("Player")
local pg = R.Instance.new("Folder"); pg.Name = "PlayerGui"; pg.Parent = me
R.implementProperty("GuiButton", "Activated", function(o) return { Connect = function(_, f) table.insert(presses, { o = o, f = f }) end } end)
game:GetService("Players").LocalPlayer = me
R.implementMethod("Instance", "WaitForChild", function(o, n) return assert(o:FindFirstChild(n)) end)
R.implementMethod("Debris", "AddItem", function() end)
R.implementMethod("AudioTextToSpeech", "LoadAsync", function(t) assert(#t.Text <= 300); return R.Enum.AssetFetchStatus.Success end)
R.implementMethod("AudioTextToSpeech", "Play", function(t) table.insert(said, t.VoiceId .. " " .. t.Pitch) end)
local env = setmetatable({ game = game, os = { clock = function() return clock end } }, { __index = getfenv() })
for _, n in { "Instance", "Color3", "Font", "Enum", "UDim2", "UDim" } do env[n] = R[n] end
luau.load(source, { debugName = "VoiceTest", environment = env })()
for _, p in presses do clock += 10; p.f() end
assert(#presses == 24 and #said == 11, #presses .. " " .. #said)
clock += 100
for i = 1, 9 do presses[24].f() end
assert(#said == 18, "the limit should stop it after 7")
print("VoiceTest ok", said[1], said[3])
