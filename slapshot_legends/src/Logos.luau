-- Team logos made of small squares, so nothing has to be uploaded to Roblox.
-- Every row shows the left half; the right half is the same the other way round (a row of 12 is a whole row).
-- # = logo color, k = dark, w = white, . = nothing
local Logos = {}
local rgb = Color3.fromRGB

Logos.LIST = {
	{ name = "Wolf", "k.....", "kkk...", "k##k..", "k###kk", "k#####", "k#kk##", "k##wk#", ".k####", "..kw##", "..kwwk", "...kww", "....kk" },
	{ name = "Bear", ".kkk..", "k###kk", "k#k###", "k#####", ".k####", ".k#kk#", ".k#kk#", ".k###w", ".k##wk", ".k##ww", "..k#wk", "...kkk" },
	{ name = "Shark", ".......kkkk.", ".....kk###k.", "....k####k..", "...k####k...", "..k#####k...", "..k#####k...", ".k######k...", ".k#######k..", ".kkwwk##kwwk", "kwwwwwkkwwww", "wwkkwwwwwwkk", "kk..kkkkkk.." },
	{ name = "Skull", "..kkkk", ".k####", "k#####", "k#####", "k#kk##", "k#kkk#", "k#kk#k", "k####k", ".k####", "..k#k#", "..k#k#", "...kkk" },
	{ name = "Bolt", ".....kkkkkk.", "....k####k..", "...k####k...", "..k####k....", ".k####kkkk..", "k########k..", "kkkkk###k...", "...k###k....", "..k###k.....", "..k##k......", ".k##k.......", ".kkk........" },
	{ name = "Crown", "......", "k....k", "kk..k#", "k#k.k#", "k##kk#", "k#####", "k#####", "k#####", "kkkkkk", "k#w##w", "k#####", "kkkkkk" },
	{ name = "Star", "....kk", "....k#", "...k##", "kkkk##", "k#####", ".k####", "..k###", "..k###", ".k####", ".k##kk", "k##k..", "kkk..." },
	{ name = "Flame", "....kk......", "....k#k.....", "...k##kk.k..", "...k###kk#k.", "..k#######k.", ".k###w####k.", ".k##www###k.", "k###wwww###k", "k##wwwwww##k", "k##wwwwww##k", ".k##wwww##k.", "..kkkkkkkk.." },
}
Logos.COLORS = {
	rgb(246, 184, 28), rgb(255, 246, 227), rgb(238, 120, 44), rgb(216, 38, 47), rgb(255, 120, 190),
	rgb(150, 62, 200), rgb(31, 95, 191), rgb(90, 200, 250), rgb(60, 180, 104), rgb(38, 46, 62),
}
local INK, WHITE = rgb(22, 32, 44), rgb(255, 250, 240)

-- every logo as a short list of boxes { kind, x, y, width, height }, 0..12
local boxes = {}
for i, logo in Logos.LIST do
	local rows, list = {}, {}
	for y = 1, 12 do
		local row = if #logo[y] == 6 then logo[y] .. logo[y]:reverse() else logo[y]
		rows[y] = row:split("")
		assert(#rows[y] == 12, logo.name .. " row " .. y)
	end
	for y = 1, 12 do
		for x = 1, 12 do
			local c = rows[y][x]
			if c ~= "." then
				local w, h = 1, 1
				while rows[y][x + w] == c do
					w += 1
				end
				local more = true
				while more and rows[y + h] do
					for k = x, x + w - 1 do
						more = more and rows[y + h][k] == c
					end
					h += if more then 1 else 0
				end
				for yy = y, y + h - 1 do
					for xx = x, x + w - 1 do
						rows[yy][xx] = "."
					end
				end
				table.insert(list, { c, x - 1, y - 1, w, h })
			end
		end
	end
	boxes[i] = list
end

-- draws a logo on a colored plate. crew = { logo, a, b }: numbers from LIST and COLORS
function Logos.draw(parent, crew, x, y, size, corner)
	local plate = Instance.new("Frame")
	plate.Name, plate.BorderSizePixel, plate.BackgroundColor3 = "Logo", 0, Logos.COLORS[crew.b]
	plate.Position = UDim2.fromOffset(x, y)
	plate.Size = if size then UDim2.fromOffset(size, size) else UDim2.fromScale(1, 1)
	if corner then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, corner)
		c.Parent = plate
	end
	local colors = { ["#"] = Logos.COLORS[crew.a], k = INK, w = WHITE }
	local one = 0.84 / 12
	for _, b in boxes[crew.logo] do
		local f = Instance.new("Frame")
		f.Name, f.BorderSizePixel, f.BackgroundColor3 = "Dot", 0, colors[b[1]]
		f.Position, f.Size = UDim2.fromScale(0.08 + b[2] * one, 0.08 + b[3] * one), UDim2.fromScale(b[4] * one + 0.002, b[5] * one + 0.002)
		f.Parent = plate
	end
	plate.Parent = parent
	return plate
end

-- a team is sent to all devices as one short text: "name|logo|a|b"
function Logos.write(crew)
	return if crew then `{crew.name}|{crew.logo}|{crew.a}|{crew.b}` else ""
end
function Logos.read(text)
	local p = string.split(text or "", "|")
	return if #p == 4 then { name = p[1], logo = tonumber(p[2]), a = tonumber(p[3]), b = tonumber(p[4]) } else nil
end

return Logos
