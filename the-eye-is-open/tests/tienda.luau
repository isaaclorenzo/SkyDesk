--!nocheck
-- Exporta lo que sale en los iconos de la tienda. Uso: lune run tests/tienda <salida.json>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot, Kit = require("./engine"), require("./snapshot"), require("../bake/Kit")
local CF, V = roblox.CFrame, roblox.Vector3.new
E.boot()
local ItemVisual = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("ItemVisual"))
local list = {}
local function icon(name, paper, view, fill)
	local parts, k = {}, Kit.new("Icon")
	fill(k, function(kind, cf, size, variant)
		Snapshot.model(ItemVisual.create(kind, variant, 1, 1000, size), parts, cf)
	end)
	for _, p in k.model:GetDescendants() do
		if p:IsA("BasePart") then
			local mesh = p:FindFirstChildOfClass("SpecialMesh")
			local shape = if mesh and mesh.MeshType.Name == "Sphere" then "Sphere" elseif p.ClassName == "WedgePart" then "Wedge" elseif p.Shape.Name == "Ball" then "Sphere" else p.Shape.Name
			table.insert(parts, { shape = shape, size = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() },
				color = { p.Color.R, p.Color.G, p.Color.B }, tr = p.Transparency, neon = p.Material.Name == "Neon" })
		end
	end
	table.insert(list, { name = name, paper = paper, view = view, parts = parts })
end
local function bill(k, x, y, z, yaw, tilt, s)
	s = s or 1
	k.at({ x, y, z }, { tilt or 0, yaw or 0, (tilt or 0) * 0.6 }, function()
		k.box({ 4.4 * s, 0.35 * s, 2.2 * s }, { 0, 0, 0 }, "7FA05A")
		k.box({ 3.7 * s, 0.4 * s, 1.6 * s }, { 0, 0, 0 }, "C9D79A")
		k.cyl(1.1 * s, 0.46 * s, { 0, 0, 0 }, "5E7F42")
	end)
end
local function bundle(k, x, y, z, yaw)
	k.at({ x, y, z }, { 0, yaw, 0 }, function()
		k.box({ 4.6, 1.3, 2.4 }, { 0, 0.65, 0 }, "7FA05A")
		k.box({ 1, 1.4, 2.5 }, { 0, 0.65, 0 }, "F2E6C9")
		k.box({ 4.2, 0.1, 2 }, { 0, 1.36, 0 }, "C9D79A")
	end)
end
local function candle(k, x, z, h)
	k.cyl(2.6, 0.5, { x, 0.25, z }, "gold")
	k.cyl(1.7, h, { x, h / 2 + 0.4, z }, "F7EFDC")
	k.ball({ 1.9, 0.9, 1.9 }, { x, h + 0.3, z }, "F7EFDC")
	k.ball({ 0.6, 1.5, 0.5 }, { x + 0.6, h - 0.4, z - 0.6 }, "F7EFDC")
	k.cyl(0.2, 0.8, { x, h + 1, z }, "2B211C")
	k.ball({ 1.5, 2.7, 1.3 }, { x, h + 2.3, z }, "F2B632", { mat = "Neon" })
	k.ball({ 0.75, 1.4, 1.4 }, { x, h + 1.9, z }, "FFF4DA", { mat = "Neon" })
end
icon("ExtraCandle", "Butter", { -0.15, 0.22, -1 }, function(k)
	candle(k, -2.9, 0.6, 4.2) candle(k, 2.9, 0.6, 3.4) candle(k, 0, -0.9, 6)
	k.eyes({ 0, 4.6, -1.7 }, 0.9, 1.05, { odd = 1.15 })
end)
icon("DoubleCash", "Green", { -0.25, 0.35, -1 }, function(k)
	for i = 0, 2 do bundle(k, -2.6, i * 1.4, 0, i * 9 - 8) end
	for i = 0, 2 do bundle(k, 2.7, i * 1.4, 0.4, 8 - i * 10) end
	bundle(k, 0, 4.2, 0.2, -4)
end)
icon("SteadyHands", "Paper", { 0.1, 0.12, -1 }, function(k)
	-- Un guante de cuero que aprieta la soga
	k.cyl(1.5, 13, { 0, 0, 0 }, "CDA06A", { axis = "x" })
	for i = -6, 6 do k.cyl(1.62, 0.22, { i, 0, 0 }, "8A5733", { axis = "x", rot = { 0, 0, 24 } }) end
	k.rbox({ 5.4, 4.4, 2.2 }, { 0, -1.2, 1.1 }, "D47A35", { r = 0.9, axis = "z" })
	for i = 0, 3 do
		k.ball({ 1.35, 2.7, 2.2 }, { -2 + i * 1.33, 0.4, -0.7 }, "E08A42")
		k.ball({ 1, 0.7, 0.5 }, { -2 + i * 1.33, 0.2, -1.7 }, "F0B27A")
	end
	k.ball({ 3.4, 1.5, 1.8 }, { 1.3, -1.7, -0.9 }, "E08A42", { rot = { 0, 0, 24 } })
	k.rbox({ 5.8, 2, 2.8 }, { 0, -4.2, 1.1 }, "F2E6C9", { r = 0.7, axis = "z" })
	k.box({ 5.9, 0.4, 2.9 }, { 0, -3.4, 1.1 }, "7C5F92")
end)
icon("BigBackpack", "Blue", { -0.35, 0.25, -1 }, function(k, item)
	k.rbox({ 7, 7.4, 4 }, { 0, 3.7, 0 }, "557F9E", { r = 1.4, axis = "z" })
	k.rbox({ 5.4, 3.2, 1.6 }, { 0, 2.2, -2.3 }, "6F9A4E", { r = 0.7, axis = "z" })
	k.box({ 5.5, 0.5, 1.8 }, { 0, 3.6, -2.35 }, "2B211C")
	k.ball({ 7.4, 2, 4.6 }, { 0, 7.2, 0 }, "466C88")
	for s = -1, 1, 2 do
		k.box({ 0.8, 3.6, 0.5 }, { s * 2, 5.4, -2.1 }, "8A5733")
		k.box({ 1.1, 0.9, 0.7 }, { s * 2, 4.6, -2.2 }, "D9A02E")
	end
	item("Duck", CF.new(-1.7, 10.2, 0) * CF.Angles(0, 0.3, 0.15), 5)
	item("Cone", CF.new(2.2, 9.6, 0.4) * CF.Angles(0, 0, -0.3), 5)
end)
icon("StormRadar", "Paper", { -0.1, 0.3, -1 }, function(k)
	k.cyl(9, 1.4, { 0, 5, 0 }, "8A5733", { axis = "z" })
	k.cyl(7.8, 1.5, { 0, 5, -0.06 }, "2B211C", { axis = "z" })
	for i, d in { 6.6, 4.4, 2.2 } do k.cyl(d, 1.5 + i * 0.06, { 0, 5, -0.05 - i * 0.05 }, i == 2 and "3E5230" or "2F4026", { axis = "z" }) end
	k.plank({ 0, 5, -1 }, { 2.4, 7.6, -1 }, 0.5, 0.2, "A9C95E")
	k.ball({ 1.3, 1.3, 0.6 }, { 1.9, 7, -1.1 }, "F2B632", { mat = "Neon" })
	k.ball({ 0.8, 0.8, 0.5 }, { -1.9, 4, -1.1 }, "F2E6C9", { mat = "Neon" })
	k.cyl(0.4, 3.4, { 3, 10.4, 0 }, "4A4640") k.ball(1.3, { 3, 12.2, 0 }, "F2B632")
	k.cyl(2, 4, { 0, -0.7, 0.2 }, "8A5733")
end)
icon("VIP", "Purple", { -0.25, 0.16, -1 }, function(k, item)
	item("Duck", CF.new(0, 4, 0) * CF.Angles(0, 0.25, 0), 9)
	k.at({ 0.2, 7.3, -0.6 }, { 0, 14, -8 }, function()
		k.cyl(3.4, 1.1, { 0, 0, 0 }, "D9A02E")
		for i = 0, 5 do
			local a = i * math.pi / 3 + 0.5
			k.horn({ math.cos(a) * 1.45, 0.4, math.sin(a) * 1.45 }, { math.cos(a) * 1.9, 2.6, math.sin(a) * 1.9 }, 1.1, 0.3, "D9A02E", { n = 3 })
			k.ball(0.65, { math.cos(a) * 1.9, 2.8, math.sin(a) * 1.9 }, "F7EFDC")
			k.ball(0.55, { math.cos(a + 0.5) * 1.7, 0, math.sin(a + 0.5) * 1.7 }, "7C5F92")
		end
	end)
end)
icon("CashSmall", "Green", { -0.3, 0.5, -1 }, function(k)
	bundle(k, 0, 0, 0, 12) bundle(k, 0.2, 1.4, 0, -10)
	bill(k, -0.6, 3.6, -0.4, 24, 16)
end)
icon("CashMedium", "Blue", { -0.8, 0.45, -1 }, function(k)
	k.rbox({ 5, 4.4, 4 }, { 0, 3.2, -5 }, "D47A35", { r = 0.8 })
	k.box({ 4.4, 1.7, 0.3 }, { 0, 4.2, -7 }, "D8E6E2")
	k.box({ 5.2, 0.7, 0.8 }, { 0, 1.4, -7 }, "C2BCA8")
	k.pair("ball", { 1, 1, 0.5 }, { 1.7, 2.4, -7.1 }, "F2B632")
	k.box({ 5.4, 0.8, 9 }, { 0, 1.6, 1 }, "8A5733")
	for s = -1, 1, 2 do
		k.box({ 0.4, 1.7, 9 }, { s * 2.6, 2.7, 1 }, "AD7A46")
		for _, z in { -4.6, 3.4 } do k.cyl(2.6, 1, { s * 2.6, 1.2, z }, "2B211C", { axis = "x" }) k.cyl(1.2, 1.1, { s * 2.65, 1.2, z }, "C2BCA8", { axis = "x" }) end
	end
	for i = 0, 7 do bundle(k, i % 2 * 0.6 - 0.3, 2 + math.floor(i / 3) * 1.35, -1.4 + i % 3 * 2.5, i * 13 - 30) end
	bill(k, -1, 7.4, 1, 30, 22) bill(k, 2, 8.4, 3, -20, -24)
end)
icon("CashLarge", "Night", { -0.2, 0.12, -1 }, function(k, item)
	item("TornadoJr", CF.new(0, 6, 0), 13)
	for i = 0, 9 do
		local a, y = i * 2.4, 1.5 + i * 1.05
		local r = 3 + y * 0.42
		bill(k, math.cos(a) * r, y, math.sin(a) * r, i * 50, 28 - i * 7, 0.62)
	end
end)
local function summon(name, paper, extra)
	icon(name, paper, { -0.2, 0.1, -1 }, function(k, item)
		item("TornadoJr", CF.new(0, 6, 0), 12)
		for i = 0, 7 do
			local a, y = i * 2.4 + 0.4, 1 + i * 1.35
			local r = 2.8 + y * 0.42
			extra(k, math.cos(a) * r, y, math.sin(a) * r, i)
		end
	end)
end
summon("SummonFire", "Fire", function(k, x, y, z, i)
	k.horn({ x, y - 0.9, z }, { x + 0.5, y + 1.5, z }, 1.5, 0.15, i % 2 == 0 and "D9622A" or "F2B632", { n = 4, mat = "Neon" })
end)
summon("SummonIce", "Ice", function(k, x, y, z, i)
	k.horn({ x, y, z }, { x + 0.3, y + 1.7, z }, 1.1, 0.1, "D8E6E2", { n = 2 })
	k.horn({ x, y, z }, { x - 0.3, y - 1.5, z }, 1.1, 0.1, i % 2 == 0 and "8FBAC2" or "D8E6E2", { n = 2 })
end)
summon("SummonCandy", "Candy", function(k, x, y, z, i)
	local c = ({ "DE8FA0", "E9C04C", "7E6299" })[i % 3 + 1]
	k.ball({ 1.9, 2.2, 1.9 }, { x, y, z }, c)
	k.cyl(0.14, 1.8, { x, y - 1.9, z }, "F7EFDC")
	k.ball({ 0.5, 0.6, 0.3 }, { x - 0.4, y + 0.4, z - 0.85 }, "F7EFDC")
end)
summon("SummonGalaxy", "Galaxy", function(k, x, y, z, i)
	if i % 2 == 0 then
		k.ball(1.7, { x, y, z }, i % 4 == 0 and "B48FD0" or "7DB7D6")
		k.cyl(2.9, 0.16, { x, y, z }, "F2E6C9", { rot = { 20, 0, 22 } })
	else
		k.box({ 0.5, 1.9, 0.5 }, { x, y, z }, "FFF4DA", { mat = "Neon" })
		k.box({ 1.9, 0.5, 0.5 }, { x, y, z }, "FFF4DA", { mat = "Neon" })
	end
end)
fs.writeFile(process.args[1], serde.encode("json", list))
print(#list, "iconos")
