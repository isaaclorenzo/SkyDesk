--!nocheck
-- Los objetos tal como los ve un móvil (sin adornos). Uso: lune run tests/lite <salida.json>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot = require("./engine"), require("./snapshot")
E.boot()
local ItemVisual = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("ItemVisual"))
local list, before, after = {}, 0, 0
for _, template in E.service("ReplicatedStorage"):FindFirstChild("Items"):GetChildren() do
	local m = ItemVisual.create(template.Name, nil, 1, 1)
	before += #m:GetChildren()
	ItemVisual.strip(m)
	after += #m:GetChildren()
	local parts = {}
	Snapshot.model(m, parts, roblox.CFrame.new())
	table.insert(list, { name = template.Name, parts = parts })
end
fs.writeFile(process.args[1], serde.encode("json", list))
print("piezas", before, "en móvil", after)
