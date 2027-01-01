-- Turns the src folder into Roblox objects and runs their code outside Roblox (for building and testing).

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local env = {}

env.globals = { task = require("@lune/task") }
for name, value in roblox do
	if type(value) == "table" and not string.match(name, "^%l") then
		env.globals[name] = value
	end
end
env.globals.Enum = roblox.Enum

-- "Main.server.luau" -> Script, "Main.client.luau" -> LocalScript, "Config.luau" -> ModuleScript
function env.scripts(folder, parent)
	for _, file in fs.readDir(folder) do
		local name, kind = string.match(file, "^(%w+)%.?(%w*)%.luau$")
		local class = if kind == "server" then "Script" elseif kind == "client" then "LocalScript" else "ModuleScript"
		local object = roblox.Instance.new(class)
		object.Name = name
		object.Source = fs.readFile(folder .. "/" .. file)
		object.Parent = parent
	end
end

function env.runner(globals)
	local loaded = {}
	local function run(object)
		local environment = table.clone(globals)
		environment.script = object
		environment.require = function(other)
			if loaded[other] == nil then
				loaded[other] = run(other)
			end
			return loaded[other]
		end
		return luau.load(object.Source, { debugName = object.Name, environment = environment })()
	end
	return run
end

function env.shared()
	local folder = roblox.Instance.new("Folder")
	folder.Name = "Shared"
	env.scripts("src/shared", folder)
	local run = env.runner(env.globals)
	local cache = {}
	local modules = setmetatable({}, { __index = function(_, name)
		cache[name] = cache[name] or run(folder:FindFirstChild(name))
		return cache[name]
	end })
	return modules, folder
end

return env
