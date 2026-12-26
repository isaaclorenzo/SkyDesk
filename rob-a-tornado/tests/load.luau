--!nocheck
-- Carga los módulos puros de src/shared fuera de Roblox (para simulaciones rápidas).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local cache = {}
local function load(name)
	if cache[name] then
		return cache[name]
	end
	local parent = setmetatable({}, { __index = function(_, k) return { __module = k } end })
	local env = {
		script = { Parent = parent },
		require = function(ref) return load(ref.__module) end,
		Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
		Random = require("./Random"),
	}
	local fn = luau.load(fs.readFile("src/shared/" .. name .. ".luau"), { debugName = name, environment = env, injectGlobals = true })
	cache[name] = fn()
	return cache[name]
end
return load
