-- Shows the right rink on your own device: the stadium, the frozen lake, the city rooftop or the pirate ship.
-- The ice itself is the same everywhere, so the game plays the same. Only the world around it changes.
local Rinks = {}
local rgb = Color3.fromRGB

-- paint: new colours for parts with these names. hide: big models that are put away.
Rinks.LOOKS = {
	Stadium = { paint = {}, light = {}, air = {} },
	Lake = {
		paint = {
			Ice = rgb(176, 220, 246), IceCorner = rgb(176, 220, 246), Stripe = rgb(160, 210, 242), Ground = rgb(60, 108, 156), Board = rgb(214, 234, 248), Kick = rgb(120, 190, 236),
			Step = rgb(206, 226, 242), Riser = rgb(148, 186, 220), EndWall = rgb(132, 172, 210), BoardFrame = rgb(36, 54, 92), Apron = rgb(150, 190, 220),
		},
		light = { Ambient = rgb(112, 126, 176), OutdoorAmbient = rgb(122, 138, 190), ColorShift_Top = rgb(150, 180, 255), Brightness = 1.4, ClockTime = 0.2 },
		air = { Color = rgb(70, 92, 150), Decay = rgb(40, 54, 110), Haze = 1, Density = 0.22 },
	},
	Rooftop = {
		paint = {
			Ice = rgb(226, 236, 252), IceCorner = rgb(226, 236, 252), Stripe = rgb(212, 226, 248), Board = rgb(52, 58, 84), Kick = rgb(255, 72, 170), Apron = rgb(74, 78, 98),
			Step = rgb(96, 102, 124), Riser = rgb(44, 48, 68), EndWall = rgb(44, 48, 68), BoardFrame = rgb(24, 26, 44),
		},
		light = { Ambient = rgb(130, 118, 168), OutdoorAmbient = rgb(140, 128, 182), ColorShift_Top = rgb(255, 150, 190), Brightness = 1.6, ClockTime = 18.1 },
		air = { Color = rgb(196, 130, 190), Decay = rgb(84, 64, 140), Haze = 1.6, Density = 0.26 },
		clear = { Ground = 1 },
	},
	Pirate = {
		paint = {
			Ice = rgb(214, 244, 246), IceCorner = rgb(214, 244, 246), Stripe = rgb(198, 236, 240), Ground = rgb(112, 190, 206), Board = rgb(150, 98, 58), Kick = rgb(246, 184, 28), Apron = rgb(128, 84, 52),
			Step = rgb(172, 116, 70), Riser = rgb(104, 66, 40), EndWall = rgb(104, 66, 40), BoardFrame = rgb(70, 44, 30),
		},
		light = { Ambient = rgb(146, 150, 150), OutdoorAmbient = rgb(168, 174, 176), ColorShift_Top = rgb(255, 232, 190), Brightness = 2.6, ClockTime = 14 },
		air = { Color = rgb(190, 232, 236), Decay = rgb(110, 176, 190), Haze = 1, Density = 0.22 },
	},
}

local now = "Stadium"
local painted, lightBefore, airBefore = {}, {}, {}

function Rinks.show(name)
	if not Rinks.LOOKS[name] then
		name = "Stadium"
	end
	if name == now then
		return
	end
	local look = Rinks.LOOKS[name]
	local lighting = game:GetService("Lighting")
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	local store = game:GetService("ReplicatedStorage"):WaitForChild("Rinks")
	-- first everything back to how the stadium looks
	for part, old in painted do
		part.Color, part.Transparency = old.color, old.clear
	end
	table.clear(painted)
	for k, v in lightBefore do
		lighting[k] = v
	end
	for k, v in airBefore do
		air[k] = v
	end
	table.clear(lightBefore)
	table.clear(airBefore)
	local old = workspace:FindFirstChild("Rink" .. now)
	if old then
		old.Parent = store
	end
	local home = name == "Stadium"
	for _, n in { "StadiumTop", "Nature", "Lobby" } do
		local model = (if home then store else workspace):FindFirstChild(n)
		if model then
			model.Parent = if home then workspace else store
		end
	end
	now = name
	if home then
		return
	end
	-- then the new place
	local model = store:FindFirstChild("Rink" .. name)
	if model then
		model.Parent = workspace
	end
	local places = { workspace.Arena, workspace:FindFirstChild("World"), Rinks.ends[1], Rinks.ends[2] }
	for _, place in places do
		for _, p in place:GetDescendants() do
			if p:IsA("BasePart") then
				local color, clear = look.paint[p.Name], look.clear and look.clear[p.Name]
				if color or clear then
					painted[p] = { color = p.Color, clear = p.Transparency }
					p.Color, p.Transparency = color or p.Color, clear or p.Transparency
				end
			end
		end
	end
	for k, v in look.light do
		lightBefore[k] = lighting[k]
		lighting[k] = v
	end
	for k, v in look.air do
		airBefore[k] = air[k]
		air[k] = v
	end
end

return Rinks
