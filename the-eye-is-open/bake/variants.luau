--!nocheck
-- Convierte las imágenes de assets/textures en materiales de Roblox (MaterialVariant). Uso: lune run bake/variants
--   · Con los números puestos en Config.Textures: crea assets/materials, que entra en el juego al montarlo.
--   · Sin números: tools/texturas_studio.luau, para pegar en Studio tras importar la carpeta en el Asset Manager.
-- Mientras falte una imagen, ese material no se crea y Roblox enseña el suyo.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local load = require("../tests/load")
local Materials, Config = require("./Materials"), load("Config")

local DIR = "assets/materials"
if not fs.isDir(DIR) then
	fs.writeDir(DIR)
end
local ready, missing, rows = 0, {}, {}
for name, m in Materials do
	local image = m[3] or name
	local color, normal = Config.Textures[image], Config.Textures[image .. "_n"]
	local file = DIR .. "/" .. name .. ".rbxm"
	if color ~= 0 and normal ~= 0 then
		local variant = roblox.Instance.new("MaterialVariant")
		variant.Name = name
		variant.BaseMaterial = roblox.Enum.Material[m[1]]
		variant.StudsPerTile = m[2]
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
	table.insert(rows, string.format("%s={%q,%s,%q}", name, m[1], tostring(m[2]), image))
end
table.sort(missing)
table.sort(rows)

-- Una sola línea, para la barra de comandos de Studio. Las imágenes importadas se llaman por su nombre.
fs.writeFile(
	"tools/texturas_studio.luau",
	table.concat({
		"local S=game:GetService('MaterialService')",
		"local n=0",
		"for name,m in {" .. table.concat(rows, ",") .. "} do",
		"local v=S:FindFirstChild(name) or Instance.new('MaterialVariant')",
		"v.Name=name v.BaseMaterial=Enum.Material[m[1]] v.StudsPerTile=m[2]",
		"v.ColorMap='rbxgameasset://Images/'..m[3] v.NormalMap='rbxgameasset://Images/'..m[3]..'_n'",
		"v.Parent=S n+=1 end",
		"game:GetService('ReplicatedStorage'):SetAttribute('Textures',true)",
		"print(n..' materiales puestos. Guarda y publica.')",
	}, " ") .. "\n"
)
print(ready .. " materiales listos" .. (if #missing > 0 then "; sin imagen: " .. table.concat(missing, ", ") else ""))
