--!nocheck
-- Exporta un .rbxm a JSON para el visor 3D. Uso: lune run tools/export <entrada> <salida>
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local out = {}
local function walk(inst, list)
	for _, c in inst:GetChildren() do
		if c:IsA("BasePart") and c.Transparency < 1 then
			local shape = "Block"
			if c.ClassName == "WedgePart" then
				shape = "Wedge"
			elseif c.ClassName == "Part" and c.Shape == roblox.Enum.PartType.Cylinder then
				shape = "Cylinder"
			elseif c:FindFirstChildOfClass("SpecialMesh") or (c.ClassName == "Part" and c.Shape == roblox.Enum.PartType.Ball) then
				shape = "Sphere"
			end
			table.insert(list, {
				shape = shape, size = { c.Size.X, c.Size.Y, c.Size.Z }, cf = { c.CFrame:GetComponents() },
				color = { c.Color.R, c.Color.G, c.Color.B }, tr = c.Transparency,
				neon = c.Material == roblox.Enum.Material.Neon,
			})
		end
		walk(c, list)
	end
end
for _, r in roblox.deserializeModel(fs.readFile(process.args[1])) do
	for _, m in r:GetChildren() do
		local list = {}
		walk(m, list)
		table.insert(out, { name = m.Name, parts = list })
	end
end
fs.writeFile(process.args[2], serde.encode("json", out))
