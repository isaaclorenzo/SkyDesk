--!nocheck
-- Genera assets/Monsters.rbxm: el espantapájaros. Uso: lune run bake/monsters
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local folder = roblox.Instance.new("Folder")
folder.Name = "Monsters"

-- De día da ternura; de noche, con los ojos encendidos, bastante menos.
local k = Kit.new("Scarecrow")
k.cyl(0.9, 10.5, { 0, 5.2, 0.5 }, "6B4A2E")
k.cyl(0.7, 10, { 0, 7.3, 0.45 }, "6B4A2E", { axis = "x" })
-- Pantalón hecho jirones
k.pair("box", { 1.3, 3.2, 1.2 }, { 0.75, 2.6, 0 }, "33436B", { rot = { 4, 0, 5 } })
k.pair("box", { 0.5, 1.1, 1 }, { 1.1, 0.7, 0 }, "33436B", { rot = { 0, 0, 14 } })
k.pair("box", { 0.45, 0.8, 0.9 }, { 0.5, 0.9, 0.05 }, "2A3759", { rot = { 0, 0, -10 } })
-- Camisa a cuadros
k.box({ 3.1, 3.6, 1.8 }, { 0, 5.7, 0 }, "A33A32")
k.box({ 0.35, 3.62, 1.84 }, { 0.8, 5.7, 0 }, "7E2824")
k.box({ 0.35, 3.62, 1.84 }, { -0.8, 5.7, 0 }, "7E2824")
k.box({ 3.14, 0.35, 1.84 }, { 0, 6.3, 0 }, "7E2824")
k.box({ 3.14, 0.35, 1.84 }, { 0, 5, 0 }, "7E2824")
k.box({ 1.1, 1.1, 0.2 }, { -0.6, 5, -0.95 }, "D8A85C", { rot = { 0, 0, 8 } })
k.pair("box", { 3.6, 1.3, 1.3 }, { 3, 7.1, 0 }, "A33A32", { rot = { 0, 0, -6 } })
k.pair("box", { 0.4, 1.34, 1.34 }, { 3.6, 7.04, 0 }, "7E2824", { rot = { 0, 0, -6 } })
-- Manos de paja, con dedos demasiado largos
for finger = -1, 1 do
	k.pair(
		"box",
		{ 1.9, 0.18, 0.18 },
		{ 5.5, 6.85 + finger * 0.3, finger * 0.2 },
		"E3BE5A",
		{ rot = { 0, 0, finger * 16 - 14 } }
	)
end
for i = -2, 2 do
	k.box({ 0.25, 1.2, 0.25 }, { i * 0.55, 3.8, -0.8 }, "E3BE5A", { rot = { 14, 0, i * 9 } })
end
-- Cabeza de saco
k.ball({ 3.4, 3.3, 3.1 }, { 0, 9.1, -0.2 }, "D9B27C")
k.cyl(1.7, 0.45, { 0, 7.6, -0.05 }, "8A6236")
k.ball({ 0.95, 0.95, 0.4 }, { -0.75, 9.45, -1.62 }, "1E1E28", { name = "Eye" })
k.ball({ 1.2, 1.2, 0.4 }, { 0.75, 9.45, -1.6 }, "1E1E28", { name = "Eye" })
k.box({ 0.55, 0.4, 0.4 }, { 0, 9, -1.8 }, "B5803F", { rot = { 0, 0, 45 } })
-- Sonrisa cosida
for i = -3, 3 do
	local x = i * 0.36
	k.box({ 0.42, 0.13, 0.2 }, { x, 8.05 + i * i * 0.05, -1.52 + i * i * 0.03 }, "2A1C16", { rot = { 0, 0, i * 9 } })
	k.box({ 0.11, 0.5, 0.2 }, { x, 8.05 + i * i * 0.05, -1.56 + i * i * 0.03 }, "2A1C16")
end
-- Sombrero caído
k.cyl(5, 0.3, { 0, 10.2, -0.1 }, "C99A4A", { rot = { 7, 0, 6 } })
k.cyl(2.9, 1.5, { -0.1, 11, 0 }, "C99A4A", { rot = { 7, 0, 6 } })
k.cyl(2.98, 0.4, { -0.06, 10.55, 0 }, "7E2824", { rot = { 7, 0, 6 } })
k.ball({ 2.6, 1.3, 2.6 }, { -0.25, 11.7, 0.1 }, "C99A4A", { rot = { 7, 0, 14 } })
-- El cuervo, porque siempre hay uno
k.ball({ 0.9, 0.9, 1.5 }, { 3.2, 8.3, 0 }, "16161E")
k.ball({ 0.75, 0.75, 0.75 }, { 3.2, 8.9, -0.55 }, "16161E")
k.box({ 0.2, 0.18, 0.5 }, { 3.2, 8.85, -1.05 }, "E0A030")
k.ball({ 0.18, 0.18, 0.12 }, { 3.42, 9, -0.85 }, "1E1E28", { name = "Eye" })
k.ball({ 0.18, 0.18, 0.12 }, { 2.98, 9, -0.85 }, "1E1E28", { name = "Eye" })
local parts = Kit.assemble(k.model)
k.model.Parent = folder
fs.writeFile("assets/Monsters.rbxm", roblox.serializeModel({ folder }))
print("espantapájaros, " .. parts .. " piezas")
