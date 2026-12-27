--!nocheck
-- Genera assets/materials: un MaterialVariant por material propio, con las imágenes que ya hayas subido.
-- Mientras falte alguna, ese material no se crea y Roblox enseña el suyo. Uso: lune run bake/variants
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local load = require("../tests/load")
local Materials, Config = require("./Materials"), load("Config")

local DIR = "assets/materials"
if not fs.isDir(DIR) then
	fs.writeDir(DIR)
end
local ready, missing = 0, {}
for name, m in Materials do
	local image = m[4] or name
	local color, normal = Config.Textures[image], Config.Textures[image .. "_n"]
	local file = DIR .. "/" .. name .. ".rbxm"
	if color ~= 0 and normal ~= 0 then
		local variant = roblox.Instance.new("MaterialVariant")
		variant.Name = name
		variant.BaseMaterial = roblox.Enum.Material[m[1]]
		variant.StudsPerTile = m[2]
		variant.MaterialPattern = if m[3]
			then roblox.Enum.MaterialPattern.Organic
			else roblox.Enum.MaterialPattern.Regular
		variant.ColorMap = "rbxassetid://" .. color
		variant.NormalMap = "rbxassetid://" .. normal
		fs.writeFile(file, roblox.serializeModel({ variant }))
		ready += 1
	else
		if fs.isFile(file) then
			fs.removeFile(file)
		end
		table.insert(missing, name)
	end
end
table.sort(missing)
print(ready .. " materiales listos" .. (if #missing > 0 then "; sin imagen: " .. table.concat(missing, ", ") else ""))
