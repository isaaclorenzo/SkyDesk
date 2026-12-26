--!nocheck
-- Exporta un ejemplar de cada edificio y adorno del mapa, puesto de frente. Uso: lune run tools/export_map <salida>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local CF, V = roblox.CFrame, roblox.Vector3
local map = roblox.deserializeModel(fs.readFile("assets/Map.rbxm"))[1]
local out, seen = {}, {}
local function export(name, model, face)
	local list = {}
	for _, c in model:GetDescendants() do
		if c:IsA("BasePart") and c.Transparency < 1 then
			local shape = "Block"
			if c.ClassName == "WedgePart" then shape = "Wedge"
			elseif c.Shape == roblox.Enum.PartType.Cylinder then shape = "Cylinder"
			elseif c:FindFirstChildOfClass("SpecialMesh") or c.Shape == roblox.Enum.PartType.Ball then shape = "Sphere" end
			table.insert(list, { shape = shape, size = { c.Size.X, c.Size.Y, c.Size.Z }, cf = { (face:Inverse() * c.CFrame):GetComponents() }, color = { c.Color.R, c.Color.G, c.Color.B }, tr = c.Transparency, neon = c.Material == roblox.Enum.Material.Neon })
		end
	end
	table.insert(out, { name = name, parts = list })
end
for _, m in map:FindFirstChild("Scenery"):GetChildren() do
	if m.Name ~= "Hills" and (seen[m.Name] or 0) < 1 then
		seen[m.Name] = 1
		local p = m:FindFirstChildWhichIsA("BasePart").CFrame.Position
		export(m.Name, m, CF.lookAt(V.new(p.X, 0, p.Z), V.zero))
	end
end
local yard = map:FindFirstChild("Yards"):FindFirstChild("Yard1")
export("Yard", yard, CF.lookAt(yard:FindFirstChildWhichIsA("BasePart", true).CFrame.Position * V.new(1, 0, 1), V.zero))
fs.writeFile(process.args[1], serde.encode("json", out))
