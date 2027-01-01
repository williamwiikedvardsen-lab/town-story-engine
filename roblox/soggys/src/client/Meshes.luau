--!native
-- Builds the 3D models from the numbers in ReplicatedStorage.Models, so nothing has to be uploaded.

local AssetService = game:GetService("AssetService")

local Meshes = {}

local LETTERS = {}
for i = 1, 64 do
	LETTERS[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end

function Meshes.decode(text)
	local tail = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local size = #text // 4 * 3
	local out = buffer.create(size)
	local at = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = LETTERS[a] * 262144 + LETTERS[b] * 4096 + (LETTERS[c] or 0) * 64 + (LETTERS[d] or 0)
		buffer.writeu8(out, at, n // 65536)
		buffer.writeu8(out, at + 1, n // 256 % 256)
		buffer.writeu8(out, at + 2, n % 256)
		at += 3
	end
	return out, size - tail
end

-- Turns one model's data into lists of points, colors, triangles and the direction each point faces.
function Meshes.read(data)
	local parts = {}
	for i = 1, #data:GetChildren() do
		parts[i] = data:FindFirstChild(tostring(i)).Value
	end
	local raw = Meshes.decode(table.concat(parts))
	local count, triangles, size = data:GetAttribute("Points"), data:GetAttribute("Triangles"), data:GetAttribute("Size")
	local points, colors, faces = table.create(count), table.create(count), table.create(triangles)
	local sx, sy, sz = size.X / 65535, size.Y / 65535, size.Z / 65535
	for i = 0, count - 1 do
		local o = i * 6
		points[i + 1] = Vector3.new(buffer.readu16(raw, o) * sx - size.X / 2, buffer.readu16(raw, o + 2) * sy - size.Y / 2, buffer.readu16(raw, o + 4) * sz - size.Z / 2)
		o = count * 6 + i * 3
		colors[i + 1] = Color3.fromRGB(buffer.readu8(raw, o), buffer.readu8(raw, o + 1), buffer.readu8(raw, o + 2))
	end
	local normals = table.create(count, Vector3.zero)
	for i = 0, triangles - 1 do
		local o = count * 9 + i * 6
		local a, b, c = buffer.readu16(raw, o) + 1, buffer.readu16(raw, o + 2) + 1, buffer.readu16(raw, o + 4) + 1
		faces[i + 1] = { a, b, c }
		local push = (points[b] - points[a]):Cross(points[c] - points[a])
		normals[a] += push
		normals[b] += push
		normals[c] += push
	end
	for i, n in normals do
		normals[i] = if n.Magnitude > 1e-9 then n.Unit else Vector3.yAxis
	end
	return points, colors, normals, faces
end

local function corners(faces, ids)
	local out = table.create(#faces)
	for i, f in faces do
		out[i] = { ids[f[1]], ids[f[2]], ids[f[3]] }
	end
	return out
end

local function allAtOnce(mesh, points, colors, normals, faces, glows)
	local v = mesh:BatchAdd(Enum.MeshAttribute.Vertex, points)
	local n = mesh:BatchAdd(Enum.MeshAttribute.Normal, normals)
	local f = mesh:BatchAdd(Enum.MeshAttribute.Face, corners(faces, v))
	mesh:BatchSetFaceAttributes(f, corners(faces, n))
	if not glows then
		local c = mesh:BatchAdd(Enum.MeshAttribute.Color, colors, table.create(#colors, 1))
		mesh:BatchSetFaceAttributes(f, corners(faces, c))
	end
end

-- The same, for older versions of Roblox that can only add one thing at a time.
local function oneByOne(mesh, points, colors, normals, faces, glows)
	local v, n, c = {}, {}, {}
	for i, point in points do
		v[i], n[i] = mesh:AddVertex(point), mesh:AddNormal(normals[i])
		if not glows then
			c[i] = mesh:AddColor(colors[i], 1)
		end
	end
	for _, f in faces do
		local face = mesh:AddTriangle(v[f[1]], v[f[2]], v[f[3]])
		mesh:SetFaceNormals(face, { n[f[1]], n[f[2]], n[f[3]] })
		if not glows then
			mesh:SetFaceColors(face, { c[f[1]], c[f[2]], c[f[3]] })
		end
	end
end

function Meshes.build(data)
	local points, colors, normals, faces = Meshes.read(data)
	local material = data:GetAttribute("Material")
	local glows = material == "Neon"

	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "This device has no room left for another model")
	if not pcall(allAtOnce, mesh, points, colors, normals, faces, glows) then
		mesh:Destroy()
		mesh = AssetService:CreateEditableMesh()
		oneByOne(mesh, points, colors, normals, faces, glows)
	end

	-- The finished shape takes less memory than one that can still be edited.
	local content = Content.fromObject(mesh)
	local ok, result, packed = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	local done = ok and result == Enum.CreateContentResult.Success
	local part = AssetService:CreateMeshPartAsync(if done then packed else content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	if done then
		mesh:Destroy()
	end
	part.Name = data.Name
	part.Size = data:GetAttribute("Size")
	part.Material = Enum.Material[material]
	part.Color = if glows then colors[1] else Color3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = not glows
	return part
end

-- Builds every model. Returns name -> MeshPart, and the first problem if there was one.
function Meshes.load(folder, progress)
	local list, out, problem = folder:GetChildren(), {}, nil
	for i, data in list do
		local ok, result = pcall(Meshes.build, data)
		if ok then
			out[data.Name] = result
		else
			problem = problem or result
		end
		progress(i / #list)
		task.wait()
	end
	return out, problem
end

return Meshes
