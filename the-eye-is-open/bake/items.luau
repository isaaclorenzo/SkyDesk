--!nocheck
-- Genera assets/Items.rbxm con los 36 modelos. Uso: lune run bake/items
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")
local ItemModels = require("./ItemModels")

local folder = roblox.Instance.new("Folder")
folder.Name = "Items"
local names = {}
for name in ItemModels do
	table.insert(names, name)
end
table.sort(names)

local parts = 0
for _, name in names do
	local k = Kit.new(name)
	ItemModels[name](k)
	local model = k.model

	parts += Kit.assemble(model, k)
	model.Parent = folder
end

fs.writeFile("assets/Items.rbxm", roblox.serializeModel({ folder }))
print(#names .. " modelos, " .. parts .. " piezas")
