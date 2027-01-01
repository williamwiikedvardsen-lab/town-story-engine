--!native
-- Builds the pictures (title screen and posters) from the numbers in ReplicatedStorage.Pictures, so nothing has to be uploaded.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local decode = require(ReplicatedStorage:WaitForChild("Shared").Base64)

local Pictures = {}

function Pictures.load(name)
	local data = ReplicatedStorage:WaitForChild("Pictures"):WaitForChild(name)
	local parts = {}
	for i = 1, #data:GetChildren() do
		parts[i] = data:FindFirstChild(tostring(i)).Value
	end
	local dots, colors = decode(table.concat(parts)), decode(data:GetAttribute("Colors"))
	local size = Vector2.new(data:GetAttribute("Width"), data:GetAttribute("Height"))
	local count = size.X * size.Y
	local pixels = buffer.create(count * 4)
	local shades = {}
	for i = 0, 255 do
		local o = i * 3
		shades[i] = buffer.readu8(colors, o) + buffer.readu8(colors, o + 1) * 256 + buffer.readu8(colors, o + 2) * 65536 + (if i == 255 then 0 else 4278190080)
	end
	for i = 0, count - 1 do
		buffer.writeu32(pixels, i * 4, shades[buffer.readu8(dots, i)])
	end
	local image = AssetService:CreateEditableImage({ Size = size })
	assert(image, "This device has no room left for another picture")
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return Content.fromObject(image)
end

-- The posters on the walls. They all change at once when Soggy steps out of them.
local WALLS = { -- where, and which way it looks (degrees)
	{ -91.1, 6.2, -14, -90 }, { -91.1, 6, 17, -90 }, { -4, 6.2, 61.1, 0 }, { 20, 5.9, 61.1, 0 }, { 66, 6.1, 61.1, 0 },
	{ 20, 6, -75.1, 180 }, { -48, 6.2, -75.1, 180 }, { 83.1, 6, -44, 90 },
}
local labels, full, gone = {}, nil, nil

function Pictures.hang(parent)
	full, gone = Pictures.load("Poster"), Pictures.load("PosterGone")
	for i, w in WALLS do
		local board = Instance.new("Part")
		board.Name, board.Size, board.Transparency, board.Anchored = "Poster", Vector3.new(6, 8, 0.1), 1, true
		board.CanCollide, board.CanQuery, board.CanTouch, board.CastShadow = false, false, false, false
		board.CFrame = CFrame.new(w[1], w[2], w[3]) * CFrame.Angles(0, math.rad(w[4]), 0) * CFrame.Angles(0, 0, math.rad(i * 37 % 9 - 4))
		local surface = Instance.new("SurfaceGui")
		surface.Face, surface.SizingMode, surface.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 72
		surface.LightInfluence, surface.Parent = 1, board
		local label = Instance.new("ImageLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.ImageContent = full
		label.Parent = surface
		board.Parent = parent
		table.insert(labels, label)
	end
end

-- Is he on the posters, or has he stepped out of them?
function Pictures.soggy(there)
	local picture = if there then full else gone
	for _, label in labels do
		label.ImageContent = picture
	end
end

return Pictures
