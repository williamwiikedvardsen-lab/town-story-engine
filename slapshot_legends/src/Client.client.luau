-- Runs on each player's own device: camera, controls, the puck you see, effects and menus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HUD = require(Shared:WaitForChild("HUD"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(Shared:WaitForChild("Rig"))
local Net = require(Shared:WaitForChild("Net"))
local Look = require(Shared:WaitForChild("Look"))
local Menus = require(Shared:WaitForChild("Menus"))
local Arcade = require(Shared:WaitForChild("Arcade"))
local Rinks = require(Shared:WaitForChild("Rinks"))
local Progress = require(Shared:WaitForChild("Progress"))
local Spins = require(Shared:WaitForChild("Spins"))
local Logos = require(Shared:WaitForChild("Logos"))
local Podium = require(Shared:WaitForChild("Podium"))
local Training = require(Shared:WaitForChild("Training"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local State = ReplicatedStorage:WaitForChild("State")
local camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "SlapshotHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local Icons = ReplicatedStorage:WaitForChild("Icons")
local ui = HUD.build(gui, Config, Icons)
gui.Parent = player:WaitForChild("PlayerGui")

local function resize()
	local v = camera.ViewportSize
	for _, s in ui.scales do
		s.Scale = math.clamp(math.min(v.Y / 1080, v.X / 1920), 0.34, 2)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

local function myDir()
	return if player:GetAttribute("Team") == 2 then -1 else 1
end
local training = { on = false } -- the training hall, filled in further down
local function inMatch()
	return player:GetAttribute("InMatch") == true
end
local function playing() -- on the ice, in a match or in the training hall
	return inMatch() or training.on
end
local function live()
	return training.on or State:GetAttribute("Live") == true
end
-- the training hall is a smaller rink in another place: every picture is moved by base
local rules = Config
local base = Vector3.zero
-- ---------------------------------------------------------------- sounds and effects
local function sound(id, volume, pitch)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = if id:find("://") then id else "rbxasset://sounds/" .. id, volume, pitch or 1
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 6)
end
-- plays your own sound from Config.SOUNDS; returns false if there is none yet
local function own(name, volume, pitch)
	local id = Config.SOUNDS[name]
	if not id or id == 0 then
		return false
	end
	sound("rbxassetid://" .. id, volume, pitch)
	return true
end

local function ball(at, color, from, to, seconds, material, clear)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Material = material or Enum.Material.Neon
	p.Color, p.Transparency = color, clear or 0.35
	p.Size = Vector3.one * from
	p.Position = at
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Size = Vector3.one * to, Transparency = 1 }):Play()
	Debris:AddItem(p, seconds)
end

-- ---------------------------------------------------------------- the gear shop, quests and mini games
local profile = nil -- what the server has saved about you
local showProfile -- filled in further down
local controls_ = nil
local pressAt = Vector2.zero
local arcade
local menus = Menus.new(gui, ui, {
	remotes = Remotes, sound = sound, playing = playing,
	get = function()
		return profile
	end,
	set = function(data)
		profile = data
		showProfile()
	end,
	busy = function()
		return arcade.mode ~= nil or ui.menu.Visible or ui.nameMenu.Visible
	end,
})
arcade = Arcade.new(ui, {
	player = player, remotes = Remotes, camera = camera, sound = sound, ball = ball,
	controls = function()
		return controls_
	end,
	mouse = function()
		return pressAt.X, pressAt.Y
	end,
})
resize()

local POWER_COLORS = {}
for id, s in Config.STYLES do
	POWER_COLORS[id] = HUD.rgb(Config.RARITIES[s.rarity].color)
end

-- the crowd jumps when somebody scores
local fans = {}
task.spawn(function()
	for _, place in { workspace:WaitForChild("Crowd"), workspace:WaitForChild("RedEnd"), workspace:WaitForChild("BlueEnd") } do
		for _, fan in place:GetChildren() do
			if fan.Name == "Fan" and math.random() < 0.55 then -- about half of them jump, that is kinder to phones
				table.insert(fans, { model = fan, at = fan:GetPivot(), speed = 7 + math.random() * 5 })
			end
		end
	end
end)
-- the stand behind you is hidden while the camera is inside it
local stands = { [-1] = workspace:WaitForChild("RedEnd"), [1] = workspace:WaitForChild("BlueEnd") }
local function hideStands(x)
	for side, stand in stands do
		local deep = x * side
		if stand.Parent and deep > 97 then
			stand.Parent = nil
		elseif not stand.Parent and deep < 92 then
			stand.Parent = workspace
		end
	end
end
-- every match is played in a new place
Rinks.ends = { stands[-1], stands[1] }
local function showRink()
	hideStands(0)
	Rinks.show(if inMatch() then State:GetAttribute("Rink") else "Stadium")
end
player:GetAttributeChangedSignal("InMatch"):Connect(showRink)
State:GetAttributeChangedSignal("Rink"):Connect(showRink)
showRink()
local cheering = 0
local function cheer()
	cheering = os.clock() + 2.8
	while os.clock() < cheering do
		for _, f in fans do
			f.model:PivotTo(f.at + Vector3.new(0, math.abs(math.sin(os.clock() * f.speed)) * 1.1, 0))
		end
		task.wait()
	end
	for _, f in fans do
		f.model:PivotTo(f.at)
	end
end

-- ---------------------------------------------------------------- the commentator
local voiceOn = true
local lineNumber = 0
local speaker = Instance.new("AudioDeviceOutput")
speaker.Name = "CommentatorSpeaker"
speaker.Parent = game:GetService("SoundService")
local talking = nil

local function hush()
	if talking then
		talking:Destroy() -- takes its Wire with it
		talking = nil
	end
end
local function speak(words, big, test)
	lineNumber += 1
	local mine = lineNumber
	ui.caption.Text = words
	ui.captionBack.Visible = true
	task.delay(math.max(3.5, #words * 0.075), function()
		if lineNumber == mine then
			ui.caption.Text = ""
			ui.captionBack.Visible = false
		end
	end)
	if not voiceOn then
		return
	end
	local asked = os.clock()
	local t = Instance.new("AudioTextToSpeech") -- a new one each time: using one again can stop working
	t.Text, t.VoiceId = words, Config.VOICE
	t.AutoLocalize = false
	t.Pitch = Config.VOICE_PITCH + (if big then Config.VOICE_SHOUT else 0)
	t.Speed = if big then 1.2 else 1.12
	t.Volume = if big then 2.4 else 1.9
	t.Parent = speaker.Parent
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = t, speaker
	wire.Parent = t
	Debris:AddItem(t, 40)
	local ok, status = pcall(t.LoadAsync, t) -- Roblox makes the voice now
	if not ok or status ~= Enum.AssetFetchStatus.Success then
		t:Destroy()
		ui.voiceInfo.Text = "No voice? Publish the game to Roblox first (File > Publish)."
		warn("The commentator's voice did not work:", status) -- the words are still on the screen
		return
	end
	ui.voiceInfo.Text = ""
	-- too late: something newer was said, or the play is over
	if lineNumber ~= mine or not voiceOn or (not test and not inMatch()) or os.clock() - asked > (if big then 9 else 5) then
		t:Destroy()
		return
	end
	hush()
	talking = t
	t:Play()
end
ui.voice.Activated:Connect(function()
	voiceOn = not voiceOn
	ui.voice.Text = if voiceOn then "VOICE: ON" else "VOICE: OFF"
	if voiceOn then -- say something at once, so you know that it works
		task.spawn(speak, "Commentator here! Can you hear me?", false, true)
	else
		hush()
	end
end)
player:GetAttributeChangedSignal("InMatch"):Connect(function()
	if not inMatch() then
		lineNumber += 1
		ui.caption.Text = ""
		ui.captionBack.Visible = false
		hush()
	end
end)

local notice = 0
local star = nil -- the one who scored: the camera goes there
local machine, lastTrail = nil, nil
local skaters = {} -- slot number -> skater
local mySlot = 0
local full, fullText = 0, "" -- the team you picked has no room
local refresh
local checkReady, flickReady = 0, 0
local myFlick = nil -- your own flick starts on your screen at once: { at = when, dashed, heard }
local shake = 0
local lamps = {}
local onGoal -- filled in further down
local animate
local MOVES = { Shot = "Shot", OneTimer = "Shot", Pass = "Pass", Check = "Check", Flick = "Flick" }
local WHITE, ICE = Color3.new(1, 1, 1), Color3.fromRGB(215, 240, 255)
local function effect(name, at, extra, team, slot, here) -- here = it comes from the training hall
	if name == "Say" then
		task.spawn(speak, at, extra)
		return
	elseif name == "Notice" then
		ui.playInfo.Text = at
		notice = os.clock() + 3
		return
	elseif name == "Full" then -- the team you picked has no room
		full, fullText = os.clock() + 2.8, at
		refresh()
		task.delay(2.9, refresh)
		sound("electronicpingshort.wav", 0.4, 0.7)
		return
	elseif name == "Toast" then
		menus.toast(at, extra)
		return
	elseif name == "Invite" then
		menus.invite(at)
		return
	end
	if training.on and not here then
		return -- a match somewhere else
	end
	if MOVES[name] and animate then
		animate(slot, if extra == "Lift" then "Lift" else MOVES[name], true)
	end
	if name == "Goal" and onGoal then
		task.spawn(onGoal, team, slot, extra)
	end
	if not playing() then
		return
	end
	local mine = slot ~= nil and slot > 0 and slot == mySlot
	if name == "Shot" or name == "OneTimer" then
		if extra == "Lift" then
			sound("swordslash.wav", 0.4, 1.35)
		elseif not own("shot", 0.7, if name == "OneTimer" then 1.15 else 1) then
			sound("swordslash.wav", 0.6, if name == "OneTimer" then 1.3 else 0.9)
		end
		if extra == true then
			ball(at + Vector3.yAxis * 2, Color3.fromRGB(255, 140, 30), 2, 11, 0.4)
		end
		if mine then
			shake = if extra == "Lift" then 0.15 else 0.4
		end
	elseif name == "Pass" then
		sound("swordslash.wav", 0.3, 1.5)
	elseif name == "Check" then
		sound("swordlunge.wav", 0.4, 1)
		if mine then
			checkReady = os.clock() + Config.CHECK_WAIT
		end
	elseif name == "Flick" then
		if mine and myFlick then
			myFlick.heard = true
		end
	elseif name == "Fooled" then
		ball(at + Vector3.yAxis * 4, HUD.GOLD, 1, 6, 0.4)
	elseif name == "Hit" then
		own("check", 0.7)
		for i = 1, 5 do -- a few ice chips, not a big cloud
			ball(at + Vector3.new(math.random(-15, 15) / 10, 1 + math.random() * 3, math.random(-15, 15) / 10), if i == 1 then WHITE else ICE, 0.4, if i == 1 then 5 else 1.6, 0.3)
		end
		if mine then
			shake = 1
		end
	elseif name == "Save" then
		sound("swordlunge.wav", 0.5, 0.7)
		ball(at + Vector3.yAxis * 3, Color3.fromRGB(120, 255, 160), 1, 6, 0.35)
	elseif name == "Block" then
		sound("electronicpingshort.wav", 0.12, 0.5)
	elseif name == "Bounce" or name == "Post" then
		sound("electronicpingshort.wav", if name == "Post" then 0.35 else 0.2, if name == "Post" then 1.6 else 0.6)
		if name == "Post" then
			ball(at, HUD.GOLD, 0.5, 4, 0.3)
		end
	elseif name == "Goal" then
		shake = 1
		local color = if team == 1 then HUD.RED else HUD.BLUE
		local clapping = own("goal", 0.6)
		for i = 1, 30 do -- confetti around the net
			task.delay(i * 0.05, function()
				ball(at + Vector3.new(math.random(-60, 60) / 10, math.random(70, 160) / 10, math.random(-100, 100) / 10), if i % 3 == 0 then HUD.GOLD elseif i % 3 == 1 then color else HUD.CREAM, 0.7, 0.3, 0.9)
				if not clapping and i <= 30 and i % 10 == 0 then -- three quiet notes
					sound("electronicpingshort.wav", 0.15, 0.6 + i * 0.015)
				end
			end)
		end
	elseif name == "Power" then
		sound("unsheath.wav", 0.5, 1)
		local card = skaters[slot] and skaters[slot].card
		local level = card and card:GetAttribute("Level") or 1
		local k = Sim.strength(Config, level)
		local size = (if extra == "TimeKeeper" then 40 elseif extra == "Cyclone" then 24 else 9) * k
		if extra == "BlackHole" then
			size = 26 * k
			ball(at + Vector3.yAxis * 2, Color3.new(0, 0, 0), 9 * k, 5, 2.6 * k, Enum.Material.SmoothPlastic)
			ball(at + Vector3.yAxis * 2, POWER_COLORS.BlackHole, size, 5, 2.6 * k, nil, 0.8) -- you must still see the puck
		else
			ball(at + Vector3.yAxis * 2, POWER_COLORS[extra], 2, size, 0.5)
		end
		-- the higher the level, the bigger the show
		if level >= 4 then
			ball(at + Vector3.yAxis * 2, WHITE, 1, math.min(size, 20) * 0.6, 0.3)
		end
		if level >= 7 then
			local color = if level >= #Config.STYLE_LEVELS then HUD.GOLD else POWER_COLORS[extra]
			for i = 1, 8 do -- a ring of sparks
				local turn = i / 8 * 2 * math.pi
				ball(at + Vector3.new(math.cos(turn) * 5, 1.5 + i % 2 * 2, math.sin(turn) * 5), color, 1.4, 0.2, 0.7)
			end
		end
	end
end
Remotes.Fx.OnClientEvent:Connect(effect)

-- ---------------------------------------------------------------- the skaters you see
-- Every skater on the ice is built and moved here, from the messages the server sends.
local DELAY = 0.08 -- other skaters are shown this much later, so they move smoothly
local snaps = {} -- the last messages from the server
local viewTime, heardAt = nil, 0
local newest = nil -- the very last message
local tape, tapeMoves = {}, {} -- the last seconds, for the replay
local replay = nil -- what we show while a goal is played again
local folder = Instance.new("Folder")
folder.Name = "SkaterModels"
folder.Parent = workspace

-- a glowing ring under skaters with a high style level
local function showAura(s)
	local level = s.card:GetAttribute("Level") or 1
	local top = level >= #Config.STYLE_LEVELS
	if level < 4 or s.goalie then
		if s.aura then
			s.aura:Destroy()
			s.aura = nil
		end
		return
	end
	if not s.aura then
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size = "Aura", Enum.PartType.Cylinder, Vector3.new(0.05, 7, 7)
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Rate, e.Lifetime, e.Speed = "Sparkle", 9, NumberRange.new(0.5, 0.9), NumberRange.new(3, 6)
		e.EmissionDirection, e.LightEmission, e.Size = Enum.NormalId.Right, 0.8, NumberSequence.new(0.28)
		e.Parent = p
		p.Parent = s.model
		s.aura = p
	end
	local color = if top then HUD.GOLD else POWER_COLORS[s.card:GetAttribute("Style")] or HUD.GOLD
	s.aura.Color, s.aura.Transparency = color, if level >= 7 then 0.5 else 0.68
	s.aura.Sparkle.Color, s.aura.Sparkle.Enabled = ColorSequence.new(color), level >= 7
end

local function buildSkater(card)
	local slot, team = tonumber(card.Name), card:GetAttribute("Team")
	local goalie = card:GetAttribute("Goalie")
	local model = Instance.new("Model")
	model.Name = "Skater" .. slot
	local gear = {}
	for _, g in Config.GEAR do
		gear[g.id] = card:GetAttribute(g.id)
	end
	local parts, offsets, limbs, clear = {}, {}, {}, {}
	for i, d in Look.parts(team, card:GetAttribute("Number"), goalie, card:GetAttribute("Skin"), gear, if card:GetAttribute("Training") then nil else Logos.read(State:GetAttribute("Crew" .. team))) do
		local p = Look.part(d)
		p.Parent = model
		parts[i], offsets[i], limbs[i], clear[i] = p, d.cf, Look.LIMB[d.limb], p.Transparency
		if d.name == "Head" then
			local b = Instance.new("BillboardGui") -- the name over the helmet
			b.Name, b.Size, b.StudsOffsetWorldSpace, b.AlwaysOnTop, b.MaxDistance = "NameTag", UDim2.fromOffset(170, 46), Vector3.new(0, if gear.Helmet and gear.Helmet ~= "Classic" and not goalie then 4 else 2.9, 0), false, 110
			local t = Instance.new("TextLabel")
			t.Position, t.Size, t.BackgroundTransparency, t.TextSize, t.FontFace = UDim2.fromOffset(0, 20), UDim2.fromOffset(170, 26), 1, 20, HUD.FONT
			t.Text, t.TextColor3, t.TextStrokeTransparency = string.upper(card:GetAttribute("Name") or ""), HUD.CREAM, 0.2
			t.TextStrokeColor3 = HUD.INK
			t.Parent = b
			b.Parent = p
			local level = Config.RANKS[card:GetAttribute("Rank") or 0]
			if level then -- bots have no rank
				local k = t:Clone()
				k.Name, k.Position, k.Size, k.TextSize = "Rank", UDim2.fromOffset(0, 0), UDim2.fromOffset(170, 22), 16
				k.Text, k.TextColor3 = string.upper(level.name), HUD.rgb(level.color)
				k.Parent = b
			end
			card:GetAttributeChangedSignal("Name"):Connect(function()
				t.Text = string.upper(card:GetAttribute("Name") or "")
			end)
		end
		if d.name == "Steel" then
			local spray = Instance.new("ParticleEmitter") -- ice from a hard stop
			spray.Name, spray.Enabled, spray.Lifetime, spray.Speed = "Spray", false, NumberRange.new(0.25, 0.5), NumberRange.new(6, 14)
			spray.SpreadAngle, spray.Acceleration, spray.Size = Vector2.new(50, 50), Vector3.new(0, -40, 0), NumberSequence.new(0.35)
			spray.Color, spray.LightEmission = ColorSequence.new(Color3.fromRGB(240, 250, 255)), 0.3
			spray.Parent = p
		end
	end
	model.Parent = folder
	skaters[slot] = {
		card = card, team = team, goalie = goalie, model = model, parts = parts, offsets = offsets, limbs = limbs, clear = clear,
		state = Rig.state(goalie), frames = table.create(#parts), ghost = false, played = 0,
		at = { x = 0, z = 0, vx = 0, vz = 0, a = 0 }, flags = {}, dance = gear.Dance,
	}
	showAura(skaters[slot])
	if card:GetAttribute("UserId") == player.UserId then
		mySlot = slot
	end
end
local function removeSkater(card)
	for slot, s in skaters do
		if s.card == card then
			s.model:Destroy()
			skaters[slot] = nil
			if mySlot == slot then
				mySlot = 0
			end
			return
		end
	end
end
local Roster = workspace:WaitForChild("Roster")
Roster.ChildAdded:Connect(buildSkater)
Roster.ChildRemoved:Connect(removeSkater)
for _, card in Roster:GetChildren() do
	buildSkater(card)
end
for side = 1, 2 do -- the team on this side changed: everybody gets new shirts
	State:GetAttributeChangedSignal("Crew" .. side):Connect(function()
		for slot, s in table.clone(skaters) do
			if s.team == side and not s.card:GetAttribute("Training") then
				local card = s.card
				s.model:Destroy()
				skaters[slot] = nil
				buildSkater(card)
			end
		end
	end)
end
local podium = Podium.new({ ball = ball, sound = sound, skaters = skaters, colors = { HUD.GOLD, HUD.RED, HUD.BLUE, HUD.CREAM } })

-- starts a shot, lift, pass or tackle animation
function animate(slot, move, real)
	local s = skaters[slot]
	if real and newest then
		table.insert(tapeMoves, { time = newest.time, slot = slot, move = move })
		if #tapeMoves > 40 then
			table.remove(tapeMoves, 1)
		end
	end
	if s and real and move == "Flick" then
		if slot ~= mySlot then -- the others are shown a moment late, so this waits for the puck
			task.delay(DELAY, Rig.play, s.state, move)
		end
	elseif s and os.clock() - s.played > 0.3 then -- your own moves have already started
		s.played = os.clock()
		Rig.play(s.state, move)
	end
end

-- ---------------------------------------------------------------- your own skater
-- It moves at once when you press a key; the server's answer only corrects it softly.
local me = { x = 0, z = 0, vx = 0, vz = 0, a = 0 }
local shown = { x = 0, z = 0, vx = 0, vz = 0, a = 0 } -- what you see: corrections are blended in softly
local offX, offZ, lastX, lastZ = 0, 0, 0, 0
local history, seq = {}, 0
local moveX, moveZ, faceTo = 0, 0, nil
local charging = nil

local function listen(message)
	local s = Net.unpack(message)
	if newest and s.time <= newest.time then
		return -- an old message that took a detour
	end
	newest = s
	heardAt = os.clock()
	table.insert(snaps, s)
	if #snaps > 20 then
		table.remove(snaps, 1)
	end
	table.insert(tape, s)
	while s.time - tape[1].time > Config.CHEER_TIME + Config.REPLAY_BACK + 1.5 or s.time < tape[1].time do
		table.remove(tape, 1)
	end
	if not viewTime or math.abs(s.time - DELAY - viewTime) > 0.5 then
		viewTime = s.time - DELAY
	end
	local real = s.skaters[mySlot]
	if not real then
		return
	end
	local then_ = history[real.seq]
	if not then_ or (real.x - then_.x) ^ 2 + (real.z - then_.z) ^ 2 > 36 then
		me.x, me.z, me.vx, me.vz, me.a = real.x, real.z, real.vx, real.vz, real.a
		table.clear(history)
		return
	end
	local hard = (real.vx - then_.vx) ^ 2 + (real.vz - then_.vz) ^ 2 > 100 -- a tackle
	local k, kv = 0.2, if hard then 1 else 0.2
	if myFlick and not real.stunned then
		kv = 0 -- the dash has started here already, and the server is a moment behind
	end
	local dx, dz = (real.x - then_.x) * k, (real.z - then_.z) * k
	local dvx, dvz = (real.vx - then_.vx) * kv, (real.vz - then_.vz) * kv
	me.x, me.z, me.vx, me.vz = me.x + dx, me.z + dz, me.vx + dvx, me.vz + dvz
	if real.stunned then
		me.a = real.a
	end
	for i, h in history do
		if (real.seq - i) % 65536 < 32768 and i ~= real.seq then
			history[i] = nil
		else
			h.x, h.z, h.vx, h.vz = h.x + dx, h.z + dz, h.vx + dvx, h.vz + dvz
		end
	end
end
Remotes.Snap.OnClientEvent:Connect(function(message)
	if not training.on then
		listen(message)
	end
end)
-- what you do on the ice goes to the server, or to your own training hall
local function send(what, x, z)
	if training.on then
		training.act(what, x, z)
	else
		Remotes.Action:FireServer(what, x, z)
	end
end

local function iHaveIt()
	return newest ~= nil and mySlot > 0 and newest.carrier == mySlot
end

-- your own flick: the animation, the dash and the puck on your screen
local function flickNow()
	local now = os.clock()
	if myFlick then
		return
	elseif iHaveIt() and now >= flickReady then
		charging = nil
		myFlick = { at = now }
		flickReady = now + Config.FLICK_WAIT
		skaters[mySlot].played = now
		Rig.play(skaters[mySlot].state, "Flick")
	end
	send("Check")
end
local function stepFlick(flags)
	local f = myFlick
	if not f then
		return
	end
	local t = os.clock() - f.at
	local over = Config.FLICK_SNAP + Config.FLICK_AIR
	local lost = newest.carrier ~= 0 and newest.carrier ~= mySlot
	if flags.stunned or lost or (t > 0.4 and not f.heard) or t > over + 0.35 or (t > over and iHaveIt()) or not live() then
		myFlick = nil
	elseif t >= Config.FLICK_SNAP and not f.dashed then
		f.dashed = true
		Sim.flickDash(Config, me)
	end
end

local late, sendLate = 0, 0
local function skateMe(dt)
	local flags = newest and newest.skaters[mySlot]
	if not flags then
		return
	end
	stepFlick(flags)
	local moving = live()
	local top = if moving then Sim.topSpeed(Config, {
		stunned = flags.stunned, charging = charging ~= nil and iHaveIt(), carrying = iHaveIt(), fast = flags.fast, phantom = flags.phantom, slow = flags.slow,
	}) else 0
	late = math.min(late + dt, 0.1)
	while late >= 1 / 60 - 1e-4 do
		late -= 1 / 60
		if moving then
			Sim.skate(Config, me, moveX, moveZ, top, faceTo, 1 / 60)
		else
			me.vx, me.vz = 0, 0
		end
		if not flags.phantom then
			for slot, o in skaters do
				if slot ~= mySlot and not o.flags.phantom and o.at.x then
					local other = { x = o.at.x, z = o.at.z, vx = o.at.vx, vz = o.at.vz }
					Sim.bump(me, other, 2 * Config.BODY_R, if o.goalie then 1 else 0.5)
				end
			end
		end
		Sim.solid(rules, me)
	end
	local k = math.exp(-7 * dt)
	-- anything that moved you more than your own speed is spread out over a moment
	local jumpX, jumpZ = me.x - lastX - me.vx * dt, me.z - lastZ - me.vz * dt
	lastX, lastZ = me.x, me.z
	if not moving or jumpX * jumpX + jumpZ * jumpZ > 400 then
		offX, offZ = 0, 0 -- a new face-off: just go there
	else
		offX, offZ = offX - jumpX, offZ - jumpZ
		local long = math.sqrt(offX * offX + offZ * offZ)
		k = math.max(k, 1 - 26 * dt / math.max(long, 0.01)) -- a big correction glides, it never pulls you away
		offX, offZ = offX * k, offZ * k
	end
	shown.x, shown.z, shown.vx, shown.vz = me.x + offX, me.z + offZ, me.vx, me.vz
	shown.a += ((me.a - shown.a + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-30 * dt))
	sendLate += dt
	if sendLate > 1 / 31 then
		sendLate = 0
		seq = (seq + 1) % 65536
		history[seq] = { x = me.x, z = me.z, vx = me.vx, vz = me.vz }
		if training.on then
			training.steer(moveX, moveZ, faceTo, seq)
		else
			Remotes.Input:FireServer(moveX, moveZ, faceTo, seq)
		end
	end
end

-- ---------------------------------------------------------------- the puck and the rings on the ice
local puck = workspace:WaitForChild("Puck")
local trail = puck:WaitForChild("Trail")
local fire = puck:WaitForChild("Fire")
local puckAt = Vector3.new(0, 0.25, 0)
local puckSpeed = 0

local function disc(name, size, color, clear)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size = name, Enum.PartType.Cylinder, Vector3.new(0.06, size, size)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, clear
	p.Parent = workspace
	return p
end
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local ring = disc("MyRing", 5, Color3.fromRGB(255, 205, 40), 0.45) -- under your own player
local mark = disc("PuckMark", 2.1, Color3.fromRGB(255, 120, 40), 0.55) -- under the puck: easy to find, and shows where it lands
local aimLine = Instance.new("Part")
aimLine.Name = "AimLine"
aimLine.Anchored, aimLine.CanCollide, aimLine.CanTouch, aimLine.CanQuery, aimLine.CastShadow = true, false, false, false, false
aimLine.Material, aimLine.Color, aimLine.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 205, 40), 1
aimLine.Size = Vector3.one
aimLine.Parent = workspace

-- ---------------------------------------------------------------- the training hall
-- Walk onto the ice beside the town square and you have your hockey gear on. It all happens on your own device.
local hall = workspace:WaitForChild("Training")
local front = hall:WaitForChild("Front")
local trainFolder = Instance.new("Folder") -- the cards of the skaters in there
local HALL = Vector3.new(Config.TRAINING.x, 0, Config.TRAINING.z)
local before, pushing, outAt = nil, 0, 0

local function forget() -- the messages of the last place are no use here
	table.clear(snaps)
	table.clear(tape)
	table.clear(tapeMoves)
	table.clear(history)
	newest, viewTime, myFlick, charging, star, replay = nil, nil, nil, nil, nil, nil
	flickReady, checkReady, lastTrail = 0, 0, nil
end
training = Training.new({
	config = Config, rules = Training.rules(Config), Sim = Sim, Net = Net, listen = listen,
	event = function(name, d, sim)
		local e = d.ent
		local at = base + (if e and name ~= "Post" then Vector3.new(e.x, 0, e.z) else Vector3.new(sim.puck.x, sim.puck.y, sim.puck.z))
		if name == "Power" and d.style == "Wall" then
			local k = Sim.strength(Config, e.level)
			local way = Vector3.new(math.cos(e.a), 0, math.sin(e.a))
			local wall = Instance.new("Part")
			wall.Name, wall.Anchored, wall.CanCollide, wall.Material = "IceWall", true, false, Enum.Material.Ice
			wall.Color, wall.Transparency, wall.Size = Color3.fromRGB(150, 225, 255), 0.25, Vector3.new(16 * k, 8, 1)
			wall.CFrame = CFrame.lookAt(at + way * 8 + Vector3.yAxis * 4, at + way * 20 + Vector3.yAxis * 4)
			wall.Parent = workspace
			task.delay(3 * k, wall.Destroy, wall)
		elseif name == "Power" and d.style == "BlackHole" then
			local h = sim.holes[#sim.holes]
			at = base + Vector3.new(h.x, 0, h.z)
		end
		if name ~= "Take" and name ~= "Miss" then
			effect(name, at, d.style or d.cannon or d.lift and "Lift", e and e.team, e and e.slot or 0, true)
		end
	end,
	goal = function(n, at)
		ui.trainGoals.Text = "GOALS " .. n
		training.cheer = os.clock() + 1.2
		refresh()
		task.delay(1.25, refresh)
		shake = 0.6
		if not own("goal", 0.4) then
			sound("electronicpingshort.wav", 0.25, 1.1)
		end
		for i = 1, 12 do
			ball(base + at + Vector3.new(math.random(-40, 10) / 10, math.random(20, 90) / 10, math.random(-60, 60) / 10), if i % 3 == 0 then HUD.GOLD elseif i % 3 == 1 then HUD.RED else HUD.CREAM, 0.7, 0.3, 0.8)
		end
	end,
})
training.cheer = 0

local function trainingCard(slot, info)
	local card = Instance.new("Configuration")
	card.Name = tostring(slot)
	card:SetAttribute("Training", true)
	for k, v in info do
		card:SetAttribute(k, v)
	end
	card.Parent = trainFolder
	buildSkater(card)
end
local function standIn(character, humanoid, root)
	local data = profile
	before = { character = character, humanoid = humanoid, root = root, speed = humanoid.WalkSpeed, height = humanoid.JumpHeight, power = humanoid.JumpPower }
	humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower = 0, 0, 0
	local style = player:GetAttribute("Style") or "Flash"
	local level = if data then Progress.styleLevel(Config, data, style) else 1
	forget()
	rules, base = Training.rules(Config), HALL
	local head = character:FindFirstChild("Head")
	local info = { Name = data and data.name or player.DisplayName, Team = 1, Number = player.UserId % 98 + 2, Goalie = false, UserId = player.UserId, Style = style, Level = level, Rank = 0, Skin = if head and head:IsA("BasePart") then head.Color else nil }
	for kind, id in data and data.gear or {} do
		info[kind] = id
	end
	trainingCard(Training.ME, info)
	for i = 1, 2 do
		trainingCard(101 + i, { Name = Config.GOALIE_NAMES[i], Team = 2, Number = i, Goalie = true, UserId = 0, Level = 1, Rank = 0 })
		trainingCard(103 + i, { Name = "Dummy", Team = 2, Number = 0, Goalie = false, UserId = 0, Level = 1, Rank = 0 })
	end
	me.x, me.z, me.vx, me.vz, me.a = -30, 0, 0, 0, 0
	shown.a, offX, offZ, lastX, lastZ, pushing = 0, 0, 0, me.x, me.z, 0
	puckAt = Vector3.new(-27, 0.25, 0.75)
	front.Parent = nil
	ui.trainGoals.Text = "GOALS 0"
	ui.trainTip.Text = "Test your power! Lost the puck? Press E or PUCK."
	training.start({ name = info.Name, style = style, level = level })
	refresh()
end
function training.leave(quiet)
	if not training.on then
		return
	end
	training.stop()
	outAt = os.clock()
	for _, card in trainFolder:GetChildren() do
		removeSkater(card)
		card:Destroy()
	end
	mySlot = 0
	for slot, s in skaters do -- a match may have started for you
		if s.card:GetAttribute("UserId") == player.UserId then
			mySlot = slot
		end
	end
	forget()
	rules, base = Config, Vector3.zero
	front.Parent = hall
	for _, p in before.character:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			p.LocalTransparencyModifier = 0
		end
	end
	if before.humanoid.Parent and not quiet then
		before.humanoid.WalkSpeed, before.humanoid.JumpHeight, before.humanoid.JumpPower = before.speed, before.height, before.power
		before.root.AssemblyLinearVelocity = Vector3.zero
		before.character:PivotTo(CFrame.lookAt(HALL + Vector3.new(-Config.TRAINING.rules.RINK_X - 12, 3, 0), Vector3.new(0, 3, HALL.Z)))
	end
	before = nil
	refresh()
end
function training.frame(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not training.on then
		if root and humanoid and humanoid.Health > 0 and not inMatch() and not arcade.mode and not player:GetAttribute("Game") and os.clock() - outAt > 1 then
			local at = root.CFrame.Position - HALL
			local r = Config.TRAINING.rules
			if math.abs(at.X) < r.RINK_X - 1 and math.abs(at.Z) < r.RINK_Z and at.Y > -5 and at.Y < 30 then
				ui.menu.Visible = false
				standIn(character, humanoid, root)
			end
		end
		return
	end
	if inMatch() or character ~= before.character or not root or humanoid.Health <= 0 then
		training.leave(true)
		return
	end
	training.step(dt)
	-- your own character glides along, so friends can see where you skate. You see the hockey player instead.
	root.CFrame = CFrame.new(HALL + Vector3.new(shown.x, 3, shown.z)) * CFrame.Angles(0, -shown.a - math.pi / 2, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			p.LocalTransparencyModifier = 1
		end
	end
	-- skate out through the door to leave
	local r = Config.TRAINING.rules
	local out = me.x < -r.RINK_X + Config.BODY_R + 0.4 and math.abs(me.z) < Config.TRAINING.door and moveX < -0.3
	pushing = if out then pushing + dt else 0
	if pushing > 0.15 then
		training.leave()
	end
end
player:GetAttributeChangedSignal("Style"):Connect(function()
	local style = player:GetAttribute("Style") or "Flash"
	training.style(style, if profile then Progress.styleLevel(Config, profile, style) else 1)
end)

-- ---------------------------------------------------------------- controls
local usingMouse = true
UserInputService.LastInputTypeChanged:Connect(function(t)
	usingMouse = t ~= Enum.UserInputType.Touch and not t.Name:find("Gamepad")
end)

-- which way a shot or a pass goes
local function aim()
	local d = myDir()
	if usingMouse then
		local m = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(m.X, m.Y)
		local from, way = ray.Origin - base, ray.Direction
		-- pointing at the goal itself?
		if way.X * d > 0.01 then
			local hit = from + way * ((d * rules.GOAL_X - from.X) / way.X)
			if hit.Y > -0.5 and hit.Y < Config.GOAL_H + 2 and math.abs(hit.Z - Sim.mid(rules, hit.Z)) < Config.GOAL_HALF + 3 then
				return hit.X - puckAt.X, hit.Z - puckAt.Z
			end
		end
		if way.Y < -0.01 then
			local hit = from + way * (-from.Y / way.Y)
			return hit.X - puckAt.X, hit.Z - puckAt.Z
		end
	end
	-- touch and gamepad: shoot where you face, and help toward the goal
	local fx, fz = math.cos(me.a), math.sin(me.a)
	local front = d * rules.GOAL_X - me.x
	local middle = Sim.mid(rules, me.z + (if math.abs(fx) < 0.1 then 0 else fz / fx * front)) -- the goal you look at
	local goal = Vector3.new(front, 0, middle - me.z)
	if goal.Magnitude > 1 and Vector3.new(fx, 0, fz):Dot(goal.Unit) > 0.7 then
		local t = goal.X / (if math.abs(fx) < 0.1 then 0.1 * d else fx)
		local z = math.clamp(me.z + fz * t - middle, -5, 5)
		if math.abs(z) < 2 then -- the corners are better than the goalie's tummy
			z = if puckAt.Z > middle then -4.5 else 4.5
		end
		return d * rules.GOAL_X - puckAt.X, middle + z - puckAt.Z
	end
	return fx, fz
end

local function free()
	return playing() and not ui.menu.Visible and not ui.nameMenu.Visible
end
local function chargeStart()
	if free() and not charging then
		charging = os.clock()
		send("Charge")
	end
end
local function chargeEnd()
	if charging then
		charging = nil
		local x, z = aim()
		if iHaveIt() then
			animate(mySlot, "Shot")
		end
		send("Shoot", x, z)
	end
end
local function lift()
	if free() then
		charging = nil
		local x, z = aim()
		if iHaveIt() then
			animate(mySlot, "Lift")
		end
		send("Lift", x, z)
	end
end
local function pass()
	if free() then
		local x, z = aim()
		if iHaveIt() then
			animate(mySlot, "Pass")
		end
		send("Pass", x, z)
	end
end
local function act(what)
	return function()
		if free() then
			send(what)
		end
	end
end

local function check()
	if free() then
		flickNow()
	end
end
local keys = {
	[Enum.KeyCode.E] = pass, [Enum.KeyCode.R] = lift, [Enum.KeyCode.F] = check, [Enum.KeyCode.Q] = act("Power"),
	[Enum.KeyCode.ButtonX] = pass, [Enum.KeyCode.ButtonL2] = lift, [Enum.KeyCode.ButtonB] = check, [Enum.KeyCode.ButtonY] = act("Power"),
}
UserInputService.InputBegan:Connect(function(input, used)
	if used then
		return
	end
	if arcade.mode == "Target" then
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressAt = UserInputService:GetMouseLocation()
			arcade.shoot()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			pressAt = Vector2.new(input.Position.X, input.Position.Y) + game:GetService("GuiService"):GetGuiInset()
			arcade.shoot()
		end
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		chargeStart()
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		lift()
	elseif keys[input.KeyCode] then
		keys[input.KeyCode]()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		chargeEnd()
	end
end)
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
ui.shoot.InputBegan:Connect(function(input)
	if isPress(input) then
		chargeStart()
	end
end)
ui.shoot.InputEnded:Connect(function(input)
	if isPress(input) then
		chargeEnd()
	end
end)
ui.pass.Activated:Connect(pass)
ui.lift.Activated:Connect(lift)
ui.check.Activated:Connect(check)
ui.power.Activated:Connect(act("Power"))

-- WASD, thumbstick or gamepad -> a direction on the ice
task.spawn(function()
	local ok, controls = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if not ok then
		warn("Could not find the controls:", controls)
		return
	end
	controls_ = controls
	RunService:BindToRenderStep("Skate", Enum.RenderPriority.Input.Value + 1, function()
		if not playing() or ui.nameMenu.Visible then
			moveX, moveZ = 0, 0
			return
		end
		local m = controls:GetMoveVector()
		local d = myDir()
		local want = Vector3.new(-m.Z * d, 0, m.X * d)
		if want.Magnitude > 1 then
			want = want.Unit
		end
		moveX, moveZ = want.X, want.Z
		if charging and iHaveIt() then -- turn toward the place you aim at
			local x, z = aim()
			faceTo = math.atan2(z, x)
		elseif newest and newest.skaters[mySlot] and newest.skaters[mySlot].cheer then
			faceTo = math.atan2(-me.z, -me.x) -- we scored: show your face to the crowd
		else
			faceTo = nil
		end
	end)
end)

-- ---------------------------------------------------------------- goals
for i, name in { "BlueGoal", "RedGoal" } do -- red scores in the blue goal
	lamps[i] = workspace:WaitForChild("Arena"):WaitForChild(name):WaitForChild("Lamp")
end
local goalAt, goalSide = nil, 1
function onGoal(team, slot, time)
	goalAt, goalSide = time, if team == 1 then 1 else -1
	if slot and slot > 0 and not training.on then
		star = { slot = slot, at = os.clock() }
	end
	if os.clock() > cheering then
		task.spawn(cheer)
	end
	local lamp = lamps[team]
	for _ = 1, 4 do -- the red light behind the goal blinks slowly
		lamp.Material, lamp.Color = Enum.Material.Neon, Color3.fromRGB(255, 50, 40)
		lamp.Glow.Enabled = true
		task.wait(0.5)
		lamp.Material, lamp.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(120, 24, 24)
		lamp.Glow.Enabled = false
		task.wait(0.4)
	end
end

-- the goal once more, in slow motion
local replayLook = Vector3.zero
local function setReplay()
	local on = State:GetAttribute("Replay") == true and inMatch() and goalAt ~= nil and #tape > 10
	if on then
		local t = math.max(goalAt - Config.REPLAY_BACK, tape[1].time)
		local side = 1
		for _, s in tape do
			if s.time <= goalAt - 0.5 then
				side = if s.puck.Z < 0 then -1 else 1
			end
		end
		replay = { list = table.clone(tape), t = t, side = side, moves = table.clone(tapeMoves) }
		replayLook = Vector3.zero
	elseif replay then
		replay = nil
		viewTime = if newest then newest.time - DELAY else nil
	end
	ui.replay.Visible = replay ~= nil
	for _, b in ui.bars do
		b.Visible = replay ~= nil
	end
end
State:GetAttributeChangedSignal("Replay"):Connect(setReplay)
player:GetAttributeChangedSignal("InMatch"):Connect(setReplay)

-- ---------------------------------------------------------------- every frame
local function turnTo(a, b, k)
	return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * k
end

local look = Vector3.zero
local camSoft = 0
local allParts, allFrames = {}, {}

local FLICK_BLUE = Color3.fromRGB(111, 208, 255)
-- the moment of a flick: a sound and a thin ring on the ice
local function snap(at)
	sound("swordslash.wav", 0.4, 2)
	local d = disc("FlickRing", 1.4, Color3.fromRGB(159, 224, 255), 0.35)
	d.CFrame = CFrame.new(base + Vector3.new(at.x + math.cos(at.a) * 2, 0.1, at.z + math.sin(at.a) * 2)) * FLAT
	TweenService:Create(d, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.06, 6.5, 6.5), Transparency = 1 }):Play()
	task.delay(0.35, d.Destroy, d)
end

local function drawSkaters(dt)
	-- the two messages around the moment we show
	local a, b
	if newest then
		viewTime += dt
		viewTime += (newest.time + math.min(os.clock() - heardAt, 0.2) - DELAY - viewTime) * math.min(dt * 5, 1)
		local list, t = snaps, viewTime
		if replay then
			dt *= Config.REPLAY_SPEED
			replay.t += dt
			list, t = replay.list, replay.t
			for _, m in replay.moves do
				if m.time > t - dt and m.time <= t and skaters[m.slot] then
					Rig.play(skaters[m.slot].state, m.move)
				end
			end
		end
		for i = #list, 1, -1 do
			if list[i].time <= t or i == 1 then
				a, b = list[i], list[i + 1]
				break
			end
		end
	end
	if not a then
		return
	end
	local viewTime = if replay then replay.t else viewTime
	local haveIt = not replay and iHaveIt()
	local k = if b then math.clamp((viewTime - a.time) / (b.time - a.time), 0, 1) else 0
	local ahead = if b then 0 else math.clamp(viewTime - a.time, 0, 0.12)

	-- the puck
	local target
	local flick = if replay then nil else myFlick
	if flick then
		target = Vector3.new(Sim.flickSpot(rules, shown, os.clock() - flick.at))
		puckSpeed = 0
	elseif haveIt then
		local x, z = Sim.blade(shown, math.sin(newest.time * 7) * 0.3)
		x, z = Sim.goalBox(rules, x, z, Config.PUCK_R)
		x, z = Sim.boards(rules, x, z, Config.PUCK_R)
		target = Vector3.new(x, 0.25, z)
		puckSpeed = 0
	else
		target = if b and (b.puck - a.puck).Magnitude < 15 then a.puck:Lerp(b.puck, k) else (if b and k > 0.5 then b.puck else a.puck + a.speed * ahead)
		puckSpeed = if (b or a).carrier > 0 then 0 else a.speed.Magnitude
	end
	local far = (target - puckAt).Magnitude > 20
	puckAt = if far then target else puckAt:Lerp(target, 1 - math.exp(-45 * dt))
	puckAt = Vector3.new(puckAt.X, math.max(puckAt.Y, 0.25), puckAt.Z)
	local flying = puckAt.Y > 0.6
	puck.CFrame = CFrame.new(base + puckAt) * (if flying then CFrame.Angles(0.35, os.clock() * 14, 0.2) else CFrame.identity) * FLAT
	trail.Enabled = (puckSpeed > 45 or flying) and not far
	fire.Enabled = puckSpeed > Config.BURN_SPEED
	mark.CFrame = CFrame.new(base + Vector3.new(puckAt.X, 0.09, puckAt.Z)) * FLAT
	mark.Transparency = if (b or a).carrier > 0 then 0.8 else 0.5

	-- everybody
	table.clear(allParts)
	table.clear(allFrames)
	local holder = (b or a).carrier
	local airborne = flick ~= nil and os.clock() - flick.at > Config.FLICK_SNAP
	local color = skaters[holder] and skaters[holder].card:GetAttribute("Trail") or (if holder > 0 then "Frost" else lastTrail)
	if color ~= lastTrail then -- the trail of the one who touched the puck last
		lastTrail = color
		trail.Color = Look.trail(color)
	end
	local riding = false
	local hero = if podium.slot > 0 then podium.slot else nil -- stands on the podium now
	for slot, s in skaters do
		local at, flags
		if slot == mySlot and not replay and newest.skaters[slot] then
			at, flags = shown, newest.skaters[slot]
		else
			local p, q = a.skaters[slot], b and b.skaters[slot]
			if not p then
				p, q = q, nil
			end
			if not p then
				continue
			end
			if q and (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < 100 then
				at = { x = p.x + (q.x - p.x) * k, z = p.z + (q.z - p.z) * k, vx = p.vx + (q.vx - p.vx) * k, vz = p.vz + (q.vz - p.vz) * k, a = turnTo(p.a, q.a, k) }
			else
				p = if q and k > 0.5 then q else p
				at = { x = p.x + p.vx * ahead, z = p.z + p.vz * ahead, vx = p.vx, vz = p.vz, a = p.a }
			end
			flags = if k > 0.5 and q then q else p
		end
		s.at, s.flags = at, flags
		local mine = slot == mySlot and not replay
		local carrying = if mine then (haveIt or flick ~= nil) and not airborne else holder == slot
		local dance = s.dance
		if hero then -- everybody cheers, one dances
			dance = if slot ~= hero then "ArmsUp" elseif dance == "IceMachine" then "Flex" else dance
		elseif dance == "IceMachine" then
			if flags.cheer and star and star.slot == slot and not s.goalie then
				riding = true
				if not machine then
					local m = Instance.new("Model")
					m.Name = "IceMachine"
					m.Parent = workspace
					machine = { model = m, parts = Look.machine(m, s.team) }
				end
				local under = CFrame.new(at.x, 0, at.z) * CFrame.Angles(0, -at.a - math.pi / 2, 0)
				for _, q in machine.parts do
					table.insert(allParts, q.p)
					table.insert(allFrames, under * q.cf)
				end
			else
				dance = nil
			end
		end
		local pose = Rig.pose(s.state, {
			x = at.x, z = at.z, a = at.a, vx = at.vx, vz = at.vz, puck = puckAt, carrying = carrying,
			charging = if mine then charging ~= nil and carrying else flags.charging, stunned = flags.stunned, cheer = flags.cheer, down = flags.down, glove = flags.glove, dance = dance,
		}, dt)
		local m = s.state.move
		if m and m.name == "Flick" and m.t >= Config.FLICK_SNAP then
			if not m.snapped then
				m.snapped = true
				snap(at)
			end
			if m.t < Config.FLICK_SNAP + 0.14 then
				s.chips = true -- ice flies from the skate that pushes
			end
		end
		if slot == hero then
			for i, cf in pose do
				pose[i] = cf + Vector3.yAxis * podium.height
			end
		end
		if s.aura then
			table.insert(allParts, s.aura)
			table.insert(allFrames, CFrame.new(at.x, if slot == hero then podium.height + 0.06 else 0.05, at.z) * FLAT)
		end
		for i, p in s.parts do
			table.insert(allParts, p)
			table.insert(allFrames, pose[s.limbs[i]] * s.offsets[i])
			if (s.state.brake > 0.5 or s.chips) and p.Name == "Steel" then
				p.Spray:Emit(if s.chips then 4 else 2)
			end
		end
		s.chips = nil
		if flags.phantom ~= s.ghost then
			s.ghost = flags.phantom
			for i, p in s.parts do
				p.Transparency = if s.ghost then math.max(s.clear[i], 0.65) else s.clear[i]
			end
		end
	end
	if machine and not riding then
		machine.model:Destroy()
		machine = nil
	end
	local cam = hero and podium.step(dt, allParts, allFrames)
	if training.on then
		for i, cf in allFrames do
			allFrames[i] = cf + base
		end
	end
	workspace:BulkMoveTo(allParts, allFrames, Enum.BulkMoveMode.FireCFrameChanged)
	return cam
end

RunService:BindToRenderStep("SlapshotCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	training.frame(dt)
	local on = playing() and mySlot > 0
	if on then
		skateMe(dt)
	end
	local stageCam = drawSkaters(dt)
	menus.step(dt)
	arcade.step(dt)
	ring.Transparency = if on and not replay and not stageCam then 0.45 else 1
	ring.CFrame = CFrame.new(base + Vector3.new(shown.x, 0.07, shown.z)) * FLAT
	local aiming = on and not replay and charging ~= nil and iHaveIt()
	aimLine.Transparency = if aiming then 0.45 else 1
	if aiming then
		local x, z = aim()
		local way = Vector3.new(x, 0, z)
		local from, long = Vector3.new(puckAt.X, 0.12, puckAt.Z), math.min(way.Magnitude, 75)
		if long > 2 then
			aimLine.Size = Vector3.new(0.3, 0.05, long)
			from += base
			aimLine.CFrame = CFrame.lookAt(from + way.Unit * (long / 2 + 1), from + way.Unit * (long + 2))
		end
	end

	if not on then
		look = Vector3.zero
		if camera.CameraType == Enum.CameraType.Scriptable and not arcade.mode then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
			hideStands(0)
		end
		return
	end
	-- the camera follows you, and looks a little toward the puck
	local d = myDir()
	local to = Vector3.new(math.clamp(puckAt.X - me.x, -35, 35), 0, math.clamp(puckAt.Z - me.z, -35, 35)) * 0.2
	local want = Vector3.new(me.x, 0, me.z) + to
	look = if look == Vector3.zero or (look - want).Magnitude > 60 then want else look:Lerp(want, 1 - math.exp(-7 * dt))
	shake *= math.exp(-6 * dt)
	local wobble = Vector3.new(0, math.random() - 0.5, math.random() - 0.5) * shake
	local lean = Vector3.new(0, 0, -look.Z * 0.12)
	local cf = CFrame.lookAt(look + Vector3.new(-d * 23, 17, 0) + lean + wobble, look + Vector3.new(d * 11, 0, 0) + lean)
	-- after a goal: fly to the one who scored
	local hero = star and skaters[star.slot]
	local since = if star then os.clock() - star.at else 0
	local close = hero ~= nil and since > 0.9 and since < 4.5 and live()
	camSoft += ((if close then 1 else 0) - camSoft) * (1 - math.exp(-5 * dt))
	if not live() then
		star, camSoft = nil, 0
	elseif hero and camSoft > 0.01 then
		local h = hero.at
		local out = math.max(math.sqrt(h.x * h.x + h.z * h.z), 1) -- from the middle of the rink, so the net is never in the way
		local up = if machine then 4 else 0 -- the ice machine is tall
		local turn = math.atan2(-h.z / out, -h.x / out) + 0.35 - since * 0.1
		cf = cf:Lerp(CFrame.lookAt(Vector3.new(h.x + math.cos(turn) * (15 + up), 8 + up, h.z + math.sin(turn) * (15 + up)), Vector3.new(h.x, 5.6 + up * 0.7, h.z)), camSoft)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = if replay or stageCam then 46 else 62
	cf = stageCam or cf
	if replay then -- a camera by the boards, close to the goal
		local at = Vector3.new(math.clamp(puckAt.X * 0.8 + goalSide * Config.GOAL_X * 0.2, -Config.GOAL_X, Config.GOAL_X), 2.5, puckAt.Z * 0.8)
		replayLook = if replayLook == Vector3.zero then at else replayLook:Lerp(at, 1 - math.exp(-6 * dt))
		cf = CFrame.lookAt(Vector3.new(goalSide * (Config.GOAL_X - 20), 13, replay.side * -33), replayLook)
	end
	camera.CFrame = cf + base
	hideStands(if training.on then 0 else cf.Position.X)

	local c = if aiming then math.clamp((os.clock() - charging) / Config.CHARGE_TIME, 0, 1) else 0
	ui.charge.Size = UDim2.fromScale(c, 1)
	ui.chargeBar.Visible = c > 0
	-- two buttons change when you get the puck, and fade while you wait
	local mine = iHaveIt() or myFlick ~= nil
	ui.check.Text = if mine then "FLICK" else "TACKLE"
	ui.checkRing.Color = if mine then FLICK_BLUE else HUD.RED
	local resting = os.clock() < (if mine then flickReady else checkReady)
	ui.check.BackgroundTransparency = if resting then 0.5 else 0
	ui.check.TextTransparency = if resting then 0.5 else 0
	ui.pass.Text = if mine or newest == nil then "PASS" elseif training.on then "PUCK" else "ASK"
	ui.lift.BackgroundTransparency = if mine then 0 else 0.5
	ui.lift.TextTransparency = if mine then 0 else 0.5
	local wait = if training.on then training.wait() else (player:GetAttribute("PowerReadyAt") or 0) - workspace:GetServerTimeNow()
	ui.cool.Text = if wait > 0 then `{math.ceil(wait)}s` else "READY"
	ui.cool.TextColor3 = if wait > 0 then HUD.RED else Color3.fromRGB(36, 140, 84)
end)

-- ---------------------------------------------------------------- score and messages
function refresh()
	local t = State:GetAttribute("Time") or 0
	ui.red.Text, ui.blue.Text = tostring(State:GetAttribute("Red") or 0), tostring(State:GetAttribute("Blue") or 0)
	ui.time.Text = string.format("%d:%02d", t // 60, t % 60)
	local on = inMatch()
	local refused = not on and os.clock() < full
	ui.message.Text = if on then State:GetAttribute("Message") or "" elseif training.on and os.clock() < training.cheer then "GOAL!" elseif refused then "TEAM FULL!" else ""
	ui.sub.Text = if on then State:GetAttribute("Sub") or "" elseif refused then fullText else ""
	local again = State:GetAttribute("Replay") == true or State:GetAttribute("Podium") ~= 0
	for i, g in ui.match do
		g.Visible = on and not (again and i < 4) or training.on and i > 1 and i < 5 -- no scoreboard in the training hall
	end
	ui.training.Visible = training.on
	local town = not on and not training.on and not arcade.mode
	ui.lobby.Visible, ui.nameGroup.Visible, ui.spinGroup.Visible = town, town, town
	menus.visible(town)
	if os.clock() > notice then
		local phase, waiting = State:GetAttribute("Phase"), State:GetAttribute("Waiting") or 0
		ui.playInfo.Text = if waiting > 0 then `Match starts in {waiting}. Jump in!`
			elseif phase == "Playing" then `Match going on: {ui.red.Text} - {ui.blue.Text}. Jump in!`
			else "3 vs 3. Bots fill the empty places."
	end
end
State.AttributeChanged:Connect(refresh)
-- the logos and names of the teams that play now
local function showSides()
	for i, side in ui.sides do
		local crew = Logos.read(State:GetAttribute("Crew" .. i))
		side.logo:ClearAllChildren()
		side.word.Visible, side.plate.Visible = crew == nil, crew ~= nil
		if crew then
			Logos.draw(side.logo, crew, 0, 0, 72, 12)
			side.name.Text = string.upper(crew.name)
		end
	end
end
State:GetAttributeChangedSignal("Crew1"):Connect(showSides)
State:GetAttributeChangedSignal("Crew2"):Connect(showSides)
showSides()
-- the player of the match
local function showPodium()
	local slot = State:GetAttribute("Podium") or 0
	local on = slot > 0 and inMatch() and skaters[slot] ~= nil
	ui.podium.Visible = on
	if on then
		ui.podiumName.Text, ui.podiumInfo.Text = State:GetAttribute("PodiumName"), State:GetAttribute("PodiumInfo")
		podium.start(slot)
		if os.clock() > cheering then
			task.spawn(cheer)
		end
	else
		podium.stop()
	end
end
State:GetAttributeChangedSignal("Podium"):Connect(showPodium)
player:GetAttributeChangedSignal("InMatch"):Connect(showPodium)
player:GetAttributeChangedSignal("InMatch"):Connect(refresh)
player:GetAttributeChangedSignal("Game"):Connect(refresh)
refresh()
ui.play.Activated:Connect(function()
	Remotes.Action:FireServer("Play")
end)
ui.leave.Activated:Connect(function()
	if training.on then
		training.leave()
		return
	end
	Remotes.Action:FireServer("Leave")
end)

-- buttons sink when you press them
for _, b in ui.buttons do
	local rest = b.Position
	local down = rest + UDim2.fromOffset(0, 9)
	b.InputBegan:Connect(function(input)
		if isPress(input) then
			b.Position = down
		end
	end)
	b.InputEnded:Connect(function()
		b.Position = rest
	end)
end

local function showStyle()
	local id = player:GetAttribute("Style") or "Flash"
	local s = Config.STYLES[id]
	ui.style.Text, ui.info.Text = string.upper(s.name), s.info
	ui.powerArt.BackgroundColor3 = POWER_COLORS[id]
	ui.powerIcon:ClearAllChildren()
	HUD.icon(ui.powerIcon, Icons, id, 2, 2, 80)
end
-- the level of your style: on the power card and under the cards in the spin menu
local function showXp()
	if not profile then
		return
	end
	local level, have, need = Progress.level(Config, profile.styleXp[profile.style])
	local full = if need then math.clamp(have / need, 0.02, 1) else 1
	ui.level.Text = "LV " .. level
	ui.xp.Size, ui.styleXp.Size = UDim2.fromScale(full, 1), UDim2.fromScale(full, 1)
	local more = math.round((Sim.strength(Config, level) - 1) * 100)
	ui.styleLevel.Text = `{string.upper(Config.STYLES[profile.style].name)} LEVEL {level}` .. (if more > 0 then `  ·  +{more}% power` else "") .. (if need then `  ·  {need - have} XP to the next level` else "  ·  The top level!")
end

-- ---------------------------------------------------------------- style draft
local PITCH = HUD.PITCH
local spinning = false
local sure = false

local function stripAt(index, nudge)
	return UDim2.fromOffset(960 - index * PITCH + (nudge or 0), 460)
end
local function deal(ids) -- lay cards out on the strip
	ui.strip:ClearAllChildren()
	local cards = {}
	for i, id in ids do
		cards[i] = HUD.card(ui.strip, Config, Icons, id, i * PITCH, 0, profile and Progress.styleLevel(Config, profile, id))
	end
	return cards
end
local function grow(card, size)
	TweenService:Create(card:FindFirstChildOfClass("UIScale"), TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = size }):Play()
	card.ZIndex = 5
end
local function randomStyle() -- the cards flying past use the real chances
	local left = math.random() * 100
	for i, r in Config.RARITIES do
		left -= r.chance
		if left < 0 or i == #Config.RARITIES then
			local pool = {}
			for _, id in Config.STYLE_ORDER do
				if Config.STYLES[id].rarity == i then
					table.insert(pool, id)
				end
			end
			return pool[math.random(#pool)]
		end
	end
	return "Flash"
end

local function showCoins()
	local text = tostring(profile.coins)
	ui.spins.Text, ui.spins.TextSize = text, if #text <= 3 then 72 elseif #text == 4 then 54 else 40
	local can = profile.free + profile.coins // Config.SPIN_PRICE
	ui.badge.Text, ui.badge.Visible = if can > 99 then "99+" else tostring(can), can > 0
end
local function percent(n)
	local text = string.format("%.4f", n):gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end
local function showOdds() -- the true chances of your next spin
	for id, chance in Spins.odds(Config, profile) do
		ui.odds[id].Text = percent(chance)
	end
	local names = {}
	for _, id in Progress.freeDances(Config, profile) do
		table.insert(names, Progress.item(Config, "Dance", id).name)
	end
	ui.bonus.Text = if #names == 0 then "You have every celebration. Chances are rounded." else `Bonus, {percent(Config.DANCE_CHANCE / #names)} each: {table.concat(names, ", ")}. No bonus: {100 - Config.DANCE_CHANCE}%. Chances are rounded.`
end

function showProfile()
	if not profile then
		return
	end
	menus.refresh()
	showXp()
	ui.styleLevel.Visible, ui.styleTrack.Visible = not spinning, not spinning
	showCoins()
	ui.spin.Text = if sure then "REPLACE IT?" elseif profile.free > 0 then `FREE SPIN  ·  {profile.free} LEFT` elseif profile.coins < Config.SPIN_PRICE then `NEED {Config.SPIN_PRICE} COINS` else `SPIN  ·  {Config.SPIN_PRICE} COINS`
	ui.spin.TextSize = if sure then 76 else 66
	showOdds()
	ui.pity.Text = `Legendary or better within {Config.PITY - profile.pity} spins`
	ui.pityBar.Size = UDim2.fromScale(math.clamp(profile.pity / (Config.PITY - 1), 0.045, 1), 1)
	ui.lockerIcon:ClearAllChildren()
	if profile.stored then
		ui.stored.Text = string.upper(Config.STYLES[profile.stored].name)
		ui.lockerArt.BackgroundColor3 = POWER_COLORS[profile.stored]
		HUD.icon(ui.lockerIcon, Icons, profile.stored, 3, 3, 160)
	else
		ui.stored.Text = "EMPTY"
		ui.lockerArt.BackgroundColor3 = Color3.fromRGB(222, 212, 190)
	end
end
local function showCurrent() -- your style in the middle, the others around it
	local order, mine = {}, 1
	for i, id in Config.STYLE_ORDER do
		if id == profile.style then
			mine = i
		end
	end
	for i = -4, 4 do
		table.insert(order, Config.STYLE_ORDER[(mine + i - 1) % #Config.STYLE_ORDER + 1])
	end
	local cards = deal(order)
	ui.strip.Position = stripAt(5)
	grow(cards[5], 1.18)
end

-- ---------------------------------------------------------------- pick a name
local NAME_TIP = "Keep your real full name secret. Pick a cool player name!"
local nameAsked, nameBusy = false, false
local function openName()
	nameAsked = true
	ui.nameInfo.Text, ui.nameInfo.TextColor3 = NAME_TIP, HUD.INK
	ui.nameBox.Text = profile and profile.name or ""
	ui.nameMenu.Visible = true
end
ui.openName.Activated:Connect(openName)
ui.nameSkip.Activated:Connect(function()
	ui.nameMenu.Visible = false
end)
ui.nameOk.Activated:Connect(function()
	if nameBusy then
		return
	end
	nameBusy = true
	ui.nameInfo.Text, ui.nameInfo.TextColor3 = "Checking...", HUD.INK
	local ok, answer = pcall(Remotes.Menu.InvokeServer, Remotes.Menu, "Name", ui.nameBox.Text)
	nameBusy = false
	if ok and answer and answer.name then
		if profile then
			profile.name = answer.name
		end
		ui.nameMenu.Visible = false
	else
		ui.nameInfo.Text = ok and answer and answer.problem or "Something went wrong. Try again!"
		ui.nameInfo.TextColor3 = HUD.RED
	end
end)

Remotes.Profile.OnClientEvent:Connect(function(data)
	profile = data
	if not data.name and not nameAsked then
		openName()
	end
	if not spinning then
		showProfile()
	end
end)
player:GetAttributeChangedSignal("Style"):Connect(function()
	if not spinning then
		showStyle()
	end
end)
showStyle()

local function openMenu()
	if profile and not ui.menu.Visible and not menus.isOpen() and not arcade.mode then
		ui.menu.Visible = true
		charging = nil
		if not spinning then
			sure = false
			ui.headline.Text = ""
			showProfile()
			showCurrent()
		end
	end
end
ui.open.Activated:Connect(openMenu)
ui.moreCoins.Activated:Connect(function()
	if not spinning then
		menus.bank()
	end
end)
ui.close.Activated:Connect(function()
	ui.menu.Visible = false
end)
task.spawn(function()
	local spot = workspace:WaitForChild("Lobby"):WaitForChild("StyleMachine"):WaitForChild("PromptSpot")
	spot:WaitForChild("SpinPrompt").Triggered:Connect(openMenu)
	for name, what in { TargetSpot = "TargetStart", RaceSpot = "Race" } do -- the two booths
		workspace.Lobby:WaitForChild(name):WaitForChild("PlayPrompt").Triggered:Connect(function()
			if not playing() and not arcade.mode then
				ui.menu.Visible = false
				Remotes.Action:FireServer(what)
			end
		end)
	end
end)

ui.spin.Activated:Connect(function()
	if spinning or not profile then
		return
	elseif profile.free < 1 and profile.coins < Config.SPIN_PRICE then
		menus.toast("Play a match or finish a quest to get coins!", "Bad")
		return
	end
	if Config.STYLES[profile.style].rarity >= 3 and not sure then
		sure = true -- do not throw away a good style by accident
		showProfile()
		return
	end
	sure = false
	spinning = true
	ui.headline.Text = ""
	local result = Remotes.Menu:InvokeServer("Spin")
	if result then
		profile = result
		menus.refresh()
		ui.styleLevel.Visible, ui.styleTrack.Visible = false, false
		ui.spin.Text, ui.spin.TextSize = "...", 104
		showCoins()
		local ids = {}
		for i = 1, 36 do
			ids[i] = randomStyle()
		end
		ids[32] = result.style
		local cards = deal(ids)
		ui.strip.Position = stripAt(4)
		local stop = math.random(-70, 70)
		TweenService:Create(ui.strip, TweenInfo.new(4.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = stripAt(32, stop) }):Play()
		local started, seen = os.clock(), 4
		while os.clock() - started < 4.75 do
			local now = math.floor((960 - ui.strip.Position.X.Offset) / PITCH + 0.5)
			if now ~= seen then
				seen = now
				sound("electronicpingshort.wav", 0.12, 1.5)
			end
			task.wait()
		end
		TweenService:Create(ui.strip, TweenInfo.new(0.25), { Position = stripAt(32) }):Play()
		task.wait(0.3)
		ui.strip.Position = stripAt(32)
		grow(cards[32], 1.3)
		local s = Config.STYLES[result.style]
		ui.headline.Text = string.upper(Config.RARITIES[s.rarity].name) .. "!"
		ui.headline.TextColor3 = if s.rarity == 1 then HUD.CREAM else POWER_COLORS[result.style]
		if not own("reveal", 0.8) then
			sound("unsheath.wav", 0.6, 1)
		end
		if s.rarity >= 4 then
			for i = 1, 5 do
				sound("electronicpingshort.wav", 0.4, 0.8 + i * 0.2)
				task.wait(0.1)
			end
		end
	end
	spinning = false
	showProfile()
	showStyle()
	if result and result.back then
		menus.toast(`You already have it! +{result.back} coins back`, "Coins")
	end
	if result and result.dance then -- lucky!
		menus.toast(`NEW CELEBRATION: {string.upper(Progress.item(Config, "Dance", result.dance).name)}!`, "Rank")
	end
end)
ui.swap.Activated:Connect(function()
	if not spinning and profile then
		sure = false
		local result = Remotes.Menu:InvokeServer("Swap")
		if result then
			profile = result
			ui.headline.Text = ""
			showProfile()
			showCurrent()
		end
	end
end)
Remotes.Action:FireServer("Ready")
