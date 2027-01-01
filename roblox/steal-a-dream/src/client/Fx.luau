-- Little effects: dust puffs, pop bursts, rings, floating words and sounds.

local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Visual = require(script.Parent.Visual)

local Fx = {}
local bits = {}

local function makeBit(at, color, size, life, neon)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.one * size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Position = at
	part.Parent = Visual.folder
	local bit = { part = part, at = at, size = size, life = life, age = 0, speed = Vector3.zero, drop = 0, grow = 0 }
	table.insert(bits, bit)
	return bit
end

-- Soft dust that grows and fades.
function Fx.dust(at, size, color)
	for _ = 1, 3 do
		local bit = makeBit(at + Vector3.new(math.random() - 0.5, 0.2, math.random() - 0.5) * size, color, size * (0.6 + math.random() * 0.5), 0.45 + math.random() * 0.2)
		bit.speed = Vector3.new(math.random() - 0.5, 0.5 + math.random() * 0.5, math.random() - 0.5) * size * 2.2
		bit.grow = 1.1
	end
end

-- Drops fly out in every direction and fall.
function Fx.burst(at, color, count, power)
	for i = 1, count do
		local angle = i / count * math.pi * 2 + math.random() * 0.4
		local up = math.random()
		local bit = makeBit(at, color:Lerp(Color3.new(1, 1, 1), math.random() * 0.5), 0.35 + math.random() * 0.45, 0.55 + math.random() * 0.35, true)
		bit.speed = Vector3.new(math.cos(angle) * (1.2 - up * 0.5), up * 1.5, math.sin(angle) * (1.2 - up * 0.5)) * power
		bit.drop = power * 3
		bit.grow = -0.9
	end
end

-- A flat ring that spreads over the floor.
function Fx.ring(at, color, size)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 0.35
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = Vector3.new(0.08, 0.5, 0.5)
	part.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	part.Parent = Visual.folder
	local tween = TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.08, size, size), Transparency = 1 })
	tween.Completed:Connect(function()
		part:Destroy()
	end)
	tween:Play()
end

-- A word that pops up, floats and fades.
function Fx.word(text, at, color, size, life)
	local holder = Instance.new("Attachment")
	holder.Position = at
	holder.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size * 3, size)
	gui.LightInfluence = 0
	gui.MaxDistance = 220
	gui.Adornee = holder
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.2, 0.2)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2.5
	outline.Color = Color3.fromRGB(45, 30, 80)
	outline.Parent = label
	label.Parent = gui
	gui.Parent = holder
	TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(gui, TweenInfo.new(life, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, size * 1.6, 0) }):Play()
	local fade = TweenInfo.new(life * 0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, life * 0.6)
	TweenService:Create(outline, fade, { Transparency = 1 }):Play()
	local last = TweenService:Create(label, fade, { TextTransparency = 1 })
	last.Completed:Connect(function()
		holder:Destroy()
	end)
	last:Play()
end

-- These sounds come with Roblox. Swap the ids for your own sounds any time.
local SOUNDS = {
	grab = { "rbxasset://sounds/electronicpingshort.wav", 0.5, 1.5 },
	pop = { "rbxasset://sounds/snap.mp3", 0.7, 1.2 },
	reveal = { "rbxasset://sounds/electronicpingshort.wav", 0.6, 1 },
	buy = { "rbxasset://sounds/electronicpingshort.wav", 0.5, 2 },
	bonk = { "rbxasset://sounds/splat.wav", 0.6, 1 },
	click = { "rbxasset://sounds/clickfast.wav", 0.4, 1.2 },
}

function Fx.sound(name, pitch)
	local info = SOUNDS[name]
	local sound = Instance.new("Sound")
	sound.SoundId = info[1]
	sound.Volume = info[2]
	sound.PlaybackSpeed = info[3] * (pitch or 1)
	sound.PlayOnRemove = true
	sound.Parent = SoundService
	sound:Destroy()
end

function Fx.step(dt)
	for i = #bits, 1, -1 do
		local bit = bits[i]
		bit.age += dt
		local x = bit.age / bit.life
		if x >= 1 then
			bit.part:Destroy()
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			bit.speed += Vector3.new(0, -bit.drop * dt, 0)
			bit.at += bit.speed * dt
			bit.part.Size = Vector3.one * math.max(0.05, bit.size * (1 + bit.grow * x))
			bit.part.Position = bit.at
			bit.part.Transparency = if bit.grow > 0 then 0.35 + x * 0.65 else 0
		end
	end
end

return Fx
