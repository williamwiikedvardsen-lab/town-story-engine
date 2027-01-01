-- The few things on the screen: the black cover, words, the running bar and the key hints.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Screen = {}
local FONT = Font.new("rbxasset://fonts/families/SpecialElite.json")
local PLAIN = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local PAPER = Color3.fromRGB(226, 220, 200)

local function make(class, parent, props)
	local object = Instance.new(class)
	for name, value in props do
		object[name] = value
	end
	object.Parent = parent
	return object
end

local gui = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Screen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10 })

local function words(parent, text, size, y, font)
	return make("TextLabel", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(0.9, 0, 0, size * 1.4),
		BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = PAPER, FontFace = font or FONT, TextTransparency = 0, TextWrapped = true,
	})
end

-- the running bar
local bar = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0, 220, 0, 4), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 })
local fill = make("Frame", bar, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAPER, BackgroundTransparency = 1, BorderSizePixel = 0 })
local hint = words(gui, "", 18, 0.86, PLAIN)
hint.TextTransparency = 1

local cover = make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 5 })
local art = make("ImageLabel", cover, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.06, 1.06), BackgroundTransparency = 1, ImageTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 5 })
local title = words(cover, "SOGGY'S SPLASH PARK", 46, 0.44)
local under = words(cover, "", 20, 0.54)
title.ZIndex, under.ZIndex = 6, 6

local function fade(object, seconds, goal)
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end

-- The title picture, slowly coming closer while the park loads.
function Screen.art(picture)
	art.ImageContent = picture
	title.Text = ""
	under.Position = UDim2.fromScale(0.5, 0.94)
	fade(art, 1, { ImageTransparency = 0 })
	TweenService:Create(art, TweenInfo.new(14, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.16, 1.16) }):Play()
end

function Screen.loading(share)
	under.Text = `closed since 1998   {math.floor(share * 100)}%`
end

function Screen.open(seconds)
	fade(cover, seconds, { BackgroundTransparency = 1 })
	fade(art, seconds * 0.8, { ImageTransparency = 1 })
	fade(title, seconds * 0.6, { TextTransparency = 1 })
	fade(under, seconds * 0.6, { TextTransparency = 1 })
end

local function clock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Cuts to black and says how long you lasted.
function Screen.caught(lasted, best)
	cover.BackgroundTransparency, art.ImageTransparency = 0, 1
	under.Position = UDim2.fromScale(0.5, 0.54)
	title.Text, under.Text = "SOGGY GOT YOU", `you lasted {clock(lasted)}     best {clock(best)}`
	title.TextTransparency, under.TextTransparency = 1, 1
	fade(title, 0.5, { TextTransparency = 0 })
	fade(under, 0.9, { TextTransparency = 0 })
end

function Screen.hint(text, seconds)
	hint.Text = text
	fade(hint, 0.6, { TextTransparency = 0.15 })
	local mine = text
	task.delay(seconds, function()
		if hint.Text == mine then
			fade(hint, 1, { TextTransparency = 1 })
		end
	end)
end

function Screen.keys()
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then nil else "F  flashlight        SHIFT  run"
end

function Screen.breath(share)
	local see = if share < 0.999 then 0.25 else 1
	local now = fill.BackgroundTransparency
	fill.BackgroundTransparency = now + (see - now) * 0.12
	bar.BackgroundTransparency = 1 - (1 - fill.BackgroundTransparency) * 0.6
	fill.Size = UDim2.fromScale(share, 1)
end

function Screen.problem()
	art.ImageTransparency, under.Position = 1, UDim2.fromScale(0.5, 0.54)
	title.Text = "The 3D models could not load"
	under.Text = "In Studio, open Game Settings, then Security, and turn on \"Allow Mesh / Image APIs\"."
end

return Screen
