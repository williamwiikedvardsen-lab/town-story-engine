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
local small = words(cover, "", 18, 0.61)
title.ZIndex, under.ZIndex, small.ZIndex = 6, 6, 6
small.TextTransparency = 1
-- the time
local clock = words(gui, "", 17, 0.045)
clock.TextTransparency = 1
local note = words(gui, "", 18, 0.9)
local strike = words(gui, "", 64, 0.3)
strike.TextTransparency = 1

local ticket = words(gui, "", 24, 0.4, PLAIN)
ticket.TextTransparency, ticket.TextColor3, ticket.ZIndex = 1, Color3.fromRGB(255, 205, 90), 7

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
	fade(small, seconds * 0.6, { TextTransparency = 1 })
end

-- The title picture again, for the next time something loads.
function Screen.close()
	cover.BackgroundTransparency, art.ImageTransparency, under.TextTransparency = 0, 0, 0
	under.Position = UDim2.fromScale(0.5, 0.94)
end

-- A small button in the corner that brings you back to the lobby. You have to press it twice.
function Screen.home(go)
	local button = make("TextButton", gui, {
		Position = UDim2.fromOffset(14, 66), Size = UDim2.fromOffset(92, 34), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0,
		Text = "lobby", TextSize = 15, TextColor3 = PAPER, TextTransparency = 0.35, FontFace = PLAIN,
	})
	make("UICorner", button, { CornerRadius = UDim.new(0, 8) })
	local sure = false
	button.Activated:Connect(function()
		if sure then
			if button.Text ~= "..." then
				button.Text = "..."
				go()
				task.delay(15, function() -- still here? Then it did not work
					sure, button.Text = false, "lobby"
				end)
			end
			return
		end
		sure, button.Text = true, "sure?"
		task.delay(3, function()
			if button.Text == "sure?" then
				sure, button.Text = false, "lobby"
			end
		end)
	end)
end

-- Everything black, and nothing written on it.
function Screen.black(seconds)
	title.TextTransparency, under.TextTransparency, small.TextTransparency, art.ImageTransparency = 1, 1, 1, 1
	fade(cover, seconds, { BackgroundTransparency = 0 })
end

-- Three lines of words in the middle. Everything fades in, one line after the other.
local function tell(a, b, c)
	under.Position = UDim2.fromScale(0.5, 0.54)
	title.Text, under.Text, small.Text = a, b, c
	title.TextTransparency, under.TextTransparency, small.TextTransparency = 1, 1, 1
	fade(title, 0.5, { TextTransparency = 0 })
	fade(under, 0.9, { TextTransparency = 0 })
	fade(small, 1.5, { TextTransparency = 0.2 })
end

-- Cuts to black and says who got you, and what time it was.
function Screen.caught(who, now, best)
	cover.BackgroundTransparency, art.ImageTransparency = 0, 1
	local name = if who == "Guard" then "THE LIFEGUARD" elseif who == "Drain" or who == "Penguins" then "THE " .. string.upper(who) else string.upper(who)
	tell(name .. " GOT YOU", "at " .. now, if best then "your best: " .. best else "")
end

function Screen.escaped(how, found, all, new)
	tell("YOU GOT OUT", how, `{if new then "new way out found!   " else ""}{found} of {all}`)
end

function Screen.note(text)
	note.Text = text
end

function Screen.clock(text)
	clock.Text = text
	clock.TextTransparency = if text == "" then 1 else 0.45
end

-- Big letters when a new hour begins.
function Screen.hour(text)
	strike.Text = text
	strike.TextTransparency = 1
	fade(strike, 0.8, { TextTransparency = 0.1 })
	task.delay(3, function()
		if strike.Text == text then
			fade(strike, 1.6, { TextTransparency = 1 })
		end
	end)
end

-- You got tickets for the gift shop.
function Screen.earned(count)
	local mine = `+{count} tickets`
	ticket.Text, ticket.TextTransparency, ticket.Position = mine, 1, UDim2.fromScale(0.5, 0.43)
	fade(ticket, 0.5, { TextTransparency = 0 })
	fade(ticket, 2.6, { Position = UDim2.fromScale(0.5, 0.39) })
	task.delay(3, function()
		if ticket.Text == mine then
			fade(ticket, 1, { TextTransparency = 1 })
		end
	end)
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
