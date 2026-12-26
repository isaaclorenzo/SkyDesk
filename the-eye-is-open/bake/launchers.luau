--!nocheck
-- Genera assets/Launchers.rbxm: los 10 lanzadores que se llevan al hombro.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local D = { d = true }
local cos, sin, rad = math.cos, math.sin, math.rad
local L = {}

-- Culata, empuñadura y gatillo comunes: así todos parecen de la misma chapuza familiar.
local function grip(k, z, color, y)
	y = y or 1
	k.rbox({ 0.42, 1.1, 0.5 }, { 0, y - 0.75, z }, color, { r = 0.14, rot = { -16, 0, 0 } })
	k.box({ 0.12, 0.3, 0.12 }, { 0, y - 0.5, z - 0.45 }, "dark", { rot = { 14, 0, 0 }, d = true })
	k.box({ 0.14, 0.08, 0.6 }, { 0, y - 0.72, z - 0.5 }, "dark", D)
end
-- Cinta americana: la firma del taller
local function tape(k, z, d, y)
	k.cyl(d, 0.32, { 0, y or 1, z }, "B9BEC8", { axis = "z", rot = { 0, 6, 0 } })
end

function L.Plunger(k)
	k.horn({ 0, 1, 2.2 }, { 0, 1, 1.6 }, 0.5, 0.62, "8A5733", { n = 2 })
	k.cyl(0.42, 4, { 0, 1, 0.1 }, "wood", { axis = "z" })
	k.cyl(0.5, 0.18, { 0, 1, 1.2 }, "teal", { axis = "z" })
	tape(k, 0.3, 0.6)
	tape(k, -0.9, 0.56)
	k.ball({ 1.5, 1.5, 1.3 }, { 0, 1, -1.85 }, "D47A35")
	k.cyl(1.72, 0.3, { 0, 1, -2.2 }, "teal", { axis = "z" })
	k.cyl(1.9, 0.18, { 0, 1, -2.38 }, "A85A24", { axis = "z" })
	k.cyl(1.4, 0.06, { 0, 1, -2.49 }, "5A1414", { axis = "z" })
	k.ball({ 0.5, 0.35, 0.6 }, { -0.4, 1.45, -1.8 }, "FF8A80", D)
	grip(k, 0.8, "brown")
	k.limb({ { 0.3, 0.8, 1.7 }, { 0.7, 0.4, 1.2 }, { 0.3, 0.7, 0.4 } }, 0.12, 0.12, "cream", D)
	k.eyes({ 0, 1.62, -1.55 }, 0.52, 0.62, { odd = 1.2 })
end
function L.Slingshot(k)
	k.limb({ { 0, 0.4, 1.7 }, { 0, 0.95, 0.4 }, { 0, 1, -0.4 } }, 0.55, 0.5, "8A5733")
	k.cyl(0.62, 0.9, { 0, 0.68, 1.05 }, "teal", { axis = "z", rot = { -23, 0, 0 } })
	k.mirror(function(s)
		k.limb({ { 0, 1, -0.4 }, { s * 0.75, 1.15, -1.2 }, { s * 0.95, 1.25, -2.2 } }, 0.44, 0.34, "wood")
		k.ball({ 0.55, 0.55, 0.5 }, { s * 0.95, 1.25, -2.3 }, "yellow")
		k.cyl(0.42, 0.16, { s * 0.92, 1.22, -1.95 }, "8A5733", { axis = "z", d = true })
		k.rod({ s * 0.95, 1.3, -2.2 }, { s * 0.2, 1.35, -0.4 }, 0.15, "D47A35")
	end)
	k.ball({ 0.75, 0.5, 0.3 }, { 0, 1.35, -0.3 }, "5A3A24")
	k.ball(0.52, { 0, 1.4, -0.55 }, "8E97A6")
	k.horn({ 0, 1.4, -0.8 }, { 0, 1.3, -2.8 }, 0.24, 0.14, "steel", { n = 3 })
	k.ball({ 0.6, 0.12, 0.35 }, { 0.35, 0.95, 0.2 }, "lime", { rot = { 0, 30, 20 }, d = true })
	k.eyes({ 0, 1.42, -1.05 }, 0.4, 0.46, {})
end
function L.Rod(k)
	k.cyl(0.62, 1.7, { 0, 0.8, 1.7 }, "8A5733", { axis = "z", rot = { 6, 0, 0 } })
	k.ball(0.72, { 0, 0.7, 2.6 }, "gold", D)
	k.cyl(0.7, 0.2, { 0, 0.9, 0.85 }, "gold", { axis = "z", d = true })
	k.horn({ 0, 0.95, 0.8 }, { 0, 2, -5 }, 0.46, 0.18, "sky", { n = 6, bend = { 0, 0.35, 0 }, over = 2.3 })
	for i = 0, 2 do
		k.cyl(0.42 - i * 0.05, 0.12, { 0, 1.35 + i * 0.35, -0.6 - i * 1.6 }, "gold", { axis = "z", d = i == 1 })
	end
	-- Carrete
	k.cyl(1.15, 0.2, { 0.18, 0.35, 0.9 }, "steel", { axis = "x" })
	k.cyl(0.8, 0.6, { 0.45, 0.35, 0.9 }, "yellow", { axis = "x" })
	k.cyl(1.15, 0.2, { 0.75, 0.35, 0.9 }, "steel", { axis = "x" })
	k.rod({ 0.9, 0.35, 0.9 }, { 0.95, 0.85, 1.2 }, 0.14, "dark")
	k.ball(0.32, { 1.05, 0.88, 1.2 }, "teal", D)
	k.rod({ 0.45, 0.75, 0.8 }, { 0, 2.05, -5 }, 0.05, "white", D)
	k.ball({ 0.75, 0.9, 0.75 }, { 0, 1.35, -5.15 }, "teal")
	k.ball({ 0.77, 0.5, 0.77 }, { 0, 1.15, -5.15 }, "white")
	k.eyes({ 0, 1.5, -5.4 }, 0.3, 0.34, {})
end
function L.Harpoon(k)
	k.rbox({ 0.85, 0.95, 2.6 }, { 0, 1.05, 0.7 }, "3F6B8C", { r = 0.25, axis = "z" })
	k.horn({ 0, 1, 1.8 }, { 0, 0.7, 2.9 }, 0.9, 0.95, "8A5733", { n = 2 })
	k.cyl(0.78, 2.4, { 0, 1.15, -1.5 }, "8E97A6", { axis = "z" })
	k.cyl(0.98, 0.3, { 0, 1.15, -0.6 }, "gold", { axis = "z" })
	k.cyl(0.98, 0.3, { 0, 1.15, -2.5 }, "gold", { axis = "z" })
	k.cyl(0.26, 2, { 0, 1.15, -3.3 }, "wood", { axis = "z" })
	k.ball({ 0.36, 0.62, 1.5 }, { 0, 1.15, -4.5 }, "E3E9F0")
	k.mirror(function(s)
		k.horn({ s * 0.1, 1.15, -4.4 }, { s * 0.62, 1.15, -3.6 }, 0.28, 0.12, "steel", { n = 3 })
	end)
	-- Bobina de cabo
	k.cyl(1.2, 0.16, { 0.5, 0.95, 0.7 }, "gold", { axis = "x" })
	k.cyl(0.95, 0.5, { 0.75, 0.95, 0.7 }, "D9B27C", { axis = "x" })
	k.cyl(1.2, 0.16, { 1.02, 0.95, 0.7 }, "gold", { axis = "x" })
	k.rod({ 0.75, 1.35, 0.4 }, { 0.12, 1.3, -3 }, 0.1, "D9B27C", D)
	k.cyl(0.5, 0.12, { -0.45, 1.1, 1.2 }, "cream", { axis = "x", d = true })
	k.box({ 0.14, 0.4, 0.14 }, { 0, 1.75, -0.2 }, "dark", D)
	grip(k, 0.9, "8A5733")
	k.eyes({ 0, 1.75, -0.75 }, 0.5, 0.56, { lid = "3F6B8C", drop = 0.4, tilt = 14 })
end
function L.Winch(k)
	k.rbox({ 1.5, 1.3, 2.8 }, { 0, 1, 0.6 }, "orange", { r = 0.3, axis = "z" })
	k.box({ 1.54, 0.28, 2.82 }, { 0, 0.7, 0.6 }, "2A2A35")
	for i = 0, 2 do
		k.box({ 1.56, 0.3, 0.3 }, { 0, 0.7, -0.3 + i * 0.9 }, "yellow", { rot = { 0, 0, 0 }, d = true })
	end
	k.cyl(1.7, 0.2, { 0.6, 1.8, 0.6 }, "steel", { axis = "x" })
	k.cyl(1.7, 0.2, { -0.6, 1.8, 0.6 }, "steel", { axis = "x" })
	for i = -1, 1 do
		k.cyl(1.35, 0.3, { i * 0.33, 1.8, 0.6 }, i == 0 and "5E6675" or "7B8494", { axis = "x" })
	end
	k.limb({ { 0.7, 1.8, 0.6 }, { 1.05, 1.8, 0.6 }, { 1.05, 2.5, 0.9 } }, 0.2, 0.2, "dark")
	k.ball(0.4, { 1.2, 2.55, 0.9 }, "teal", D)
	k.cyl(0.95, 1.8, { 0, 1.05, -1.6 }, "444B5C", { axis = "z" })
	k.cyl(1.15, 0.3, { 0, 1.05, -2.4 }, "orange", { axis = "z" })
	k.rod({ 0, 2.4, 0.3 }, { 0, 1.3, -2.6 }, 0.12, "dark", D)
	-- Gancho de grúa
	k.ball({ 0.5, 0.5, 0.5 }, { 0, 1.1, -2.8 }, "yellow")
	k.limb({ { 0, 1.1, -2.9 }, { 0, 1, -3.7 }, { 0, 0.35, -4 }, { 0, 0.2, -3.4 } }, 0.32, 0.22, "steel")
	k.horn({ 0, 0.2, -3.4 }, { 0, 0.55, -3.2 }, 0.24, 0.1, "steel", { n = 2 })
	grip(k, 1.2, "2A2A35", 0.9)
	k.eyes({ 0, 1.75, -1.55 }, 0.6, 0.68, { lid = "orange", drop = 0.35, tilt = -8 })
end
function L.Claw(k)
	k.cyl(1.35, 2.4, { 0, 1.1, 0.9 }, "yellow", { axis = "z" })
	k.ball({ 1.35, 1.35, 1 }, { 0, 1.1, 2 }, "E09A10")
	for i = 0, 2 do
		k.cyl(1.42, 0.22, { 0, 1.1, 0.2 + i * 0.7 }, "2A2A35", { axis = "z", d = i == 1 })
	end
	k.cyl(0.8, 0.9, { 0, 1.1, -0.6 }, "steel", { axis = "z" })
	k.ball({ 1.6, 1.6, 1.1 }, { 0, 1.1, -1.3 }, "D47A35")
	-- Garra de máquina recreativa
	for i = 0, 2 do
		local a = rad(i * 120 + 90)
		local x, y = cos(a), sin(a)
		local knee = { x * 1.35, 1.1 + y * 1.35, -2.4 }
		k.limb({ { x * 0.6, 1.1 + y * 0.6, -1.5 }, knee, { x * 0.75, 1.1 + y * 0.75, -3.5 } }, 0.34, 0.28, "E3E9F0")
		k.ball(0.45, knee, "gold", D)
		k.horn({ x * 0.75, 1.1 + y * 0.75, -3.5 }, { x * 0.15, 1.1 + y * 0.15, -3.9 }, 0.32, 0.14, "steel", { n = 2 })
	end
	k.cyl(0.55, 0.12, { 0.68, 1.2, 1.1 }, "lime", { axis = "x", mat = "Neon", d = true })
	k.rod({ 0, 1.9, 0.8 }, { 0.1, 2.5, 1 }, 0.12, "dark", D)
	k.ball(0.38, { 0.1, 2.6, 1 }, "teal")
	grip(k, 1.1, "2A2A35")
	k.eyes({ 0, 1.75, -1.5 }, 0.62, 0.72, { odd = 1.15 })
end
function L.Magnet(k)
	k.cyl(1.3, 2.4, { 0, 1.1, 0.9 }, "D5DAE0", { axis = "z" })
	k.ball({ 1.3, 1.3, 0.9 }, { 0, 1.1, 2.1 }, "8E97A6")
	-- Bobina de cobre
	for i = 0, 3 do
		k.cyl(1.5, 0.2, { 0, 1.1, 0.2 + i * 0.36 }, i % 2 == 0 and "B4552D" or "D9783F", { axis = "z" })
	end
	k.cyl(0.8, 0.5, { 0, 1.1, -0.5 }, "444B5C", { axis = "z" })
	-- Herradura curva
	local prev
	for i = 0, 6 do
		local a = rad(i * 30)
		local p = { cos(a) * 1.15, 1.1, -1.9 + sin(a) * 1.15 }
		if prev then
			k.rod(prev, p, 0.8, "teal")
			k.ball(0.8, p, "teal")
		end
		prev = p
	end
	k.mirror(function(s)
		k.cyl(0.8, 0.8, { s * 1.15, 1.1, -2.3 }, "teal", { axis = "z" })
		k.cyl(0.84, 0.7, { s * 1.15, 1.1, -2.95 }, "F4F6F8", { axis = "z" })
	end)
	k.limb({ { 0.7, 1.1, -3.4 }, { 0.25, 1.35, -3.5 }, { -0.2, 0.85, -3.45 }, { -0.7, 1.1, -3.4 } }, 0.12, 0.12, "8FDBFF", { mat = "Neon" })
	k.box({ 0.5, 0.6, 0.12 }, { 0, 1.8, 1.4 }, "yellow", { rot = { -60, 0, 0 }, d = true })
	grip(k, 1.2, "D47A35")
	k.eyes({ 0, 1.62, -1.2 }, 0.6, 0.68, { lid = "teal", drop = 0.35, tilt = 10 })
end
function L.Plasma(k)
	k.horn({ 0, 1.1, 2.4 }, { 0, 1.1, -0.6 }, 1.2, 1.7, "26407F", { n = 3 })
	k.ball({ 1.2, 1.1, 1.8 }, { 0, 1.75, 0.5 }, "9BE33B", { mat = "Neon", tr = 0.15 })
	k.ball({ 1.4, 0.6, 2.1 }, { 0, 1.55, 0.5 }, "steel")
	k.mirror(function(s)
		k.horn({ s * 0.8, 1.2, 1.2 }, { s * 1.35, 1.7, 2.8 }, 0.6, 0.3, "F4F6F8", { n = 3, flat = 0.4 })
		k.ball({ 0.18, 0.5, 0.9 }, { s * 0.82, 1, -0.2 }, "lime", { mat = "Neon", d = true })
	end)
	k.cyl(0.85, 1.9, { 0, 1.1, -1.9 }, "444B5C", { axis = "z" })
	for i = 0, 2 do
		k.cyl(1.4 - i * 0.18, 0.2, { 0, 1.1, -1.3 - i * 0.55 }, "F4F6F8", { axis = "z" })
		k.cyl(1.2 - i * 0.16, 0.16, { 0, 1.1, -1.55 - i * 0.55 }, "lime", { axis = "z", mat = "Neon" })
	end
	k.ball(0.95, { 0, 1.1, -3.1 }, "C8FF7A", { mat = "Neon" })
	k.cyl(1.3, 0.12, { 0, 1.1, -3.1 }, "lime", { axis = "z", rot = { 65, 25, 0 }, mat = "Neon", d = true })
	grip(k, 1.1, "26407F")
	k.eyes({ 0, 1.95, -0.6 }, 0.56, 0.64, { lid = "26407F", drop = 0.3, tilt = 14 })
end
function L.Gravity(k)
	k.rbox({ 1.4, 1.4, 2.6 }, { 0, 1.1, 1 }, "F4F6F8", { r = 0.4, axis = "z" })
	k.box({ 1.46, 0.22, 2.3 }, { 0, 1.1, 1 }, "purple", { mat = "Neon" })
	k.cyl(1.2, 0.7, { 0, 1.1, -0.5 }, "5A3AA8", { axis = "z" })
	-- Tres garras que abrazan el núcleo
	for i = 0, 2 do
		local a = rad(i * 120 + 90)
		local x, y = cos(a), sin(a)
		k.horn({ x * 0.6, 1.1 + y * 0.6, -0.4 }, { x * 0.75, 1.1 + y * 0.75, -3.4 }, 0.62, 0.22, "purple", { n = 5, bend = { x * 0.85, y * 0.85, 0 } })
		k.ball(0.26, { x * 0.75, 1.1 + y * 0.75, -3.5 }, "FFB3F0", { mat = "Neon" })
	end
	k.ball(1.25, { 0, 1.1, -2.1 }, "magenta", { mat = "Neon" })
	k.cyl(2.1, 0.1, { 0, 1.1, -2.1 }, "FFB3F0", { axis = "z", rot = { 70, 20, 0 }, mat = "Neon" })
	k.ball(0.3, { 0.9, 1.6, -2.3 }, "8E97A6", D)
	k.ball(0.22, { -0.8, 0.6, -1.7 }, "8E97A6", D)
	k.cyl(0.7, 0.14, { 0, 1.1, 2.32 }, "magenta", { axis = "z", mat = "Neon", d = true })
	grip(k, 1.3, "5A3AA8")
	k.eyes({ 0, 1.9, -0.25 }, 0.6, 0.7, { lid = "F4F6F8", drop = 0.45, tilt = 0 })
end
function L.BlackHole(k)
	k.horn({ 0, 1.2, 2.6 }, { 0, 1.2, -0.6 }, 1.1, 1.9, "1E1E28", { n = 4 })
	k.mirror(function(s)
		k.horn({ s * 0.7, 1.7, 1.4 }, { s * 1.2, 2.3, 2.8 }, 0.55, 0.15, "3A2A5C", { n = 3 })
		k.horn({ s * 0.9, 1.2, -0.4 }, { s * 1.15, 1.2, -2.9 }, 0.55, 0.2, "3A2A5C", { n = 4, bend = { s * 0.75, 0, 0 } })
		k.limb({ { s * 0.75, 1.4, 1.4 }, { s * 0.95, 1.1, 0.4 }, { s * 0.8, 1.5, -0.4 } }, 0.12, 0.12, "FF8A2A", { mat = "Neon", d = true })
	end)
	k.cyl(1.9, 0.3, { 0, 1.2, -0.7 }, "gold", { axis = "z" })
	k.cyl(1.6, 0.36, { 0, 1.2, -0.75 }, "FF5A1C", { axis = "z", mat = "Neon" })
	-- El agujero y su disco
	k.at({ 0, 1.2, -2.4 }, { 66, 18, 0 }, function()
		k.cyl(3.2, 0.08, { 0, 0, 0 }, "FF5A1C", { axis = "z", mat = "Neon" })
		k.cyl(2.7, 0.12, { 0, 0, 0 }, "FFB347", { axis = "z", mat = "Neon" })
		k.cyl(2.1, 0.16, { 0, 0, 0 }, "FFF0B0", { axis = "z", mat = "Neon" })
	end)
	k.ball(1.6, { 0, 1.2, -2.4 }, "050508")
	for i = 0, 3 do
		k.ball(0.2, { cos(i * 1.9) * 1.9, 1.2 + sin(i * 2.6) * 0.9, -2.4 + sin(i * 1.9) * 1.1 }, "FFF0B0", { mat = "Neon", d = true })
	end
	grip(k, 1.2, "3A2A5C", 1.1)
	k.eyes({ 0, 2.1, -0.45 }, 0.7, 0.8, { lid = "1E1E28", drop = 0.4, tilt = 18 })
end

local folder = roblox.Instance.new("Folder")
folder.Name = "Launchers"
for name, build in L do
	local k = Kit.new(name)
	build(k)
	print(name, Kit.assemble(k.model, k))
	k.model.Parent = folder
end
fs.writeFile("assets/Launchers.rbxm", roblox.serializeModel({ folder }))
print("lanzadores listos")
