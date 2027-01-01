-- A sound board: press a line to hear the commentator say it. Used by VoiceTest.rbxl only.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local player = game:GetService("Players").LocalPlayer
local VOICES = {
	{ "3", "American man 1" }, { "5", "American man 2" }, { "1", "British man" }, { "7", "Australian man" },
	{ "11", "Show host (woman)" }, { "4", "American woman 1" }, { "6", "American woman 2" }, { "2", "British woman" }, { "8", "Australian woman" },
	{ "9", "Retro 1" }, { "10", "Retro 2" },
}
local LINES = {
	{ "Goal", "Here comes Kim with the puck... Kim passes to Tim, and Tim SCOOOORES! Right in the left corner! 2 to 1 for red!", true },
	{ "Start", "Welcome to Slapshot Legends! Red against blue. Here we go!", true },
	{ "Skating", "Here comes Kim with the puck..." },
	{ "Pass", "Lovely pass! Kim finds Tim!" },
	{ "Steal", "Tim steals it from Waffles!" },
	{ "Tackle", "Boom! Kim flattens Turbo!" },
	{ "Dribble", "Kim dribbles right past Moose! Oh, that is nasty!" },
	{ "Save", "What a save by Big Walter!" },
	{ "Post", "Off the post! So close!" },
	{ "Power", "Kim uses Black Hole! Here we go!" },
	{ "End", "It's all over! Red wins it, 3 to 1! What a game!", true },
}
local INK, CREAM, GOLD, RED = Color3.fromRGB(22, 32, 44), Color3.fromRGB(255, 246, 227), Color3.fromRGB(246, 184, 28), Color3.fromRGB(216, 38, 47)
local FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "VoiceTest", false, true
local back = Instance.new("Frame")
back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromScale(1, 1), INK, 0
back.Parent = gui
local function piece(class, text, x, y, w, h, color)
	local o = Instance.new(class)
	o.Position, o.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	o.BackgroundColor3, o.BorderSizePixel, o.BackgroundTransparency = color or INK, 0, if color then 0 else 1
	o.Text, o.FontFace, o.TextScaled, o.TextColor3 = text, FONT, true, if color then INK else CREAM
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0.16, 0), UDim.new(0.16, 0), UDim.new(0.02, 0), UDim.new(0.02, 0)
	pad.Parent = o
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = o
	o.Parent = back
	return o
end
piece("TextLabel", "PRESS A LINE TO HEAR IT", 0.34, 0.03, 0.62, 0.08)
piece("TextLabel", "1. PICK A VOICE", 0.04, 0.03, 0.26, 0.08)
local status = piece("TextLabel", "Roblox allows about 7 lines each minute.", 0.34, 0.9, 0.62, 0.07)
local voice, depth = "3", -2
local voiceButtons = {}
local function mark()
	for id, b in voiceButtons do
		b.BackgroundColor3 = if id == voice then GOLD else CREAM
	end
end
for i, v in VOICES do
	local b = piece("TextButton", v[2], 0.04, 0.12 + (i - 1) * 0.063, 0.26, 0.055, CREAM)
	voiceButtons[v[1]] = b
	b.Activated:Connect(function()
		voice = v[1]
		mark()
	end)
end
mark()
local depthLabel = piece("TextLabel", "Deep: -2", 0.12, 0.84, 0.1, 0.06)
for _, s in { { "DEEPER", 0.04, -1 }, { "HIGHER", 0.23, 1 } } do
	piece("TextButton", s[1], s[2], 0.84, 0.07, 0.06, CREAM).Activated:Connect(function()
		depth = math.clamp(depth + s[3], -12, 12)
		depthLabel.Text = `Deep: {depth}`
	end)
end

local speaker = Instance.new("AudioDeviceOutput")
speaker.Parent = SoundService
local talking, asked = nil, {}
local number = 0
local function speak(words, big)
	while asked[1] and os.clock() - asked[1] > 60 do
		table.remove(asked, 1)
	end
	if #asked >= 7 then
		status.Text = `Roblox needs a break. Try again in {math.ceil(60 - (os.clock() - asked[1]))} seconds.`
		return
	end
	table.insert(asked, os.clock())
	number += 1
	local mine = number
	status.Text = "Making the voice..."
	local t = Instance.new("AudioTextToSpeech")
	t.Text, t.VoiceId, t.AutoLocalize = words, voice, false
	t.Pitch, t.Speed, t.Volume = math.clamp(depth + (if big then 2 else 0), -12, 12), if big then 1.2 else 1.12, 1.5
	t.Parent = SoundService
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = t, speaker, t
	Debris:AddItem(t, 40)
	local ok, result = pcall(t.LoadAsync, t)
	if number ~= mine then
		t:Destroy()
		return
	end
	if not ok or result ~= Enum.AssetFetchStatus.Success then
		t:Destroy()
		status.Text = "No voice. Publish the game (private is fine) and turn on Team Create, then try again."
		return
	end
	if talking then
		talking:Destroy()
	end
	talking = t
	t:Play()
	status.Text = words
end
for i, l in LINES do
	local b = piece("TextButton", `{l[1]}:  {l[2]}`, 0.34, 0.12 + (i - 1) * 0.07, 0.62, 0.06, if l[3] then RED else CREAM)
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.TextColor3 = if l[3] then CREAM else INK
	b.Activated:Connect(function()
		speak(l[2], l[3])
	end)
end
gui.Parent = player:WaitForChild("PlayerGui")
