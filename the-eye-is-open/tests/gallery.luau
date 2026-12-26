--!nocheck
-- Exporta los modelos ya transformados (pesadilla, brasas, posturas). Uso: lune run tests/gallery <salida.json> [objetos…]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot = require("./engine"), require("./snapshot")
local CF, C3 = roblox.CFrame, roblox.Color3
E.boot()
local shared = E.service("ReplicatedStorage"):FindFirstChild("Shared")
local ItemVisual = E.require(E.server, shared:FindFirstChild("ItemVisual"))
local EyeShape = E.require(E.server, shared:FindFirstChild("EyeShape"))
local list = {}
local function push(name, model)
	local parts = {}
	Snapshot.model(model, parts, CF.new())
	table.insert(list, { name = name, parts = parts })
end
local kinds = { table.unpack(process.args, 2) }
if #kinds == 0 then kinds = { "Duck", "Toilet", "Cow", "Fridge", "HotDog", "Bus", "Rex", "TornadoJr" } end
for _, kind in kinds do
	local m = ItemVisual.create(kind, nil, 1, 1)
	ItemVisual.hollow(m, C3.fromHex("FF2B2B"), C3.fromHex("0B0A10"))
	ItemVisual.jaws(m, C3.fromHex("FF5A1C"))
	push(kind .. "*", m)
end
for _, template in E.service("ReplicatedStorage"):FindFirstChild("Monsters"):GetChildren() do
	for near = 0, 1 do
		local m = template:Clone()
		ItemVisual.glow(m, C3.fromHex("FF9A2E"))
		for name, side in { ArmL = -1, ArmR = 1 } do
			local weld = m:FindFirstChild(name):FindFirstChild("RootWeld")
			weld.C0 = weld.C0 * CF.Angles(math.rad(near * (54 + side * 8)), math.rad(near * side * 42), 0)
		end
		push(template.Name .. (if near == 1 then " cerca" else ""), m)
	end
end
for _, open in { 0.3, 1 } do
	local parts = {}
	EyeShape.draw(function(name, size, cf)
		local look = EyeShape.Look[name:match("^%a+")]
		local c = C3.fromHex(look[1])
		table.insert(parts, { shape = "Sphere", size = { size.X, size.Y, size.Z }, cf = { cf:GetComponents() }, color = { c.R, c.G, c.B }, tr = 0, neon = look[2] })
	end, CF.new(), 62, open, 0.02, 0, 1)
	table.insert(list, { name = "Eye " .. open, parts = parts })
end
fs.writeFile(process.args[1], serde.encode("json", list))
