-- Colors for mutations. Returns the color, shininess and see-through-ness of one shape.

local Paint = {}

local CLOUD = Color3.fromRGB(240, 247, 255)
local GOLD_DARK, GOLD, GOLD_LIGHT = Color3.fromRGB(150, 92, 15), Color3.fromRGB(255, 190, 40), Color3.fromRGB(255, 244, 175)

-- height is how far up the shape sits, so rainbow colors climb up the character.
function Paint.color(mutation, color, alpha, t, height)
	if mutation == "Golden" then
		local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
		if light < 0.5 then
			return GOLD_DARK:Lerp(GOLD, light * 2), 0.25, alpha
		end
		return GOLD:Lerp(GOLD_LIGHT, light * 2 - 1), 0.25, alpha
	elseif mutation == "Cloudy" then
		local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
		return color:Lerp(CLOUD, if light < 0.25 then 0.35 else 0.78), 0, alpha + (1 - alpha) * 0.12
	elseif mutation == "Rainbow" then
		local _, _, bright = color:ToHSV()
		return Color3.fromHSV((t * 0.25 + height * 0.13) % 1, 0.62, math.max(0.35, bright)), 0.05, alpha
	elseif mutation == "Nightmare" then -- the monster's fur while it chases someone holding a nightmare
		return color:Lerp(Color3.fromRGB(120, 50, 150), 0.42), 0, alpha
	end
	return color, 0, alpha
end

return Paint
