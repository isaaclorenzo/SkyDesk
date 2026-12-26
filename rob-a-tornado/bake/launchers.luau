--!nocheck
-- Genera assets/Launchers.rbxm: los 10 lanzadores que se llevan al hombro.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local L = {}
function L.Plunger(k)
	k.cyl(0.35, 4, { 0, 1, 0 }, "wood", { axis = "z" })
	k.cyl(1.5, 0.6, { 0, 1, -2.2 }, "red", { axis = "z" })
	k.ball({ 1.4, 1.4, 1 }, { 0, 1, -1.9 }, "red")
	k.box({ 0.3, 0.9, 0.4 }, { 0, 0.5, 0.6 }, "brown")
end
function L.Slingshot(k)
	k.cyl(0.4, 2.4, { 0, 1, 0.6 }, "brown", { axis = "z" })
	k.pair("box", { 0.35, 0.35, 1.6 }, { 0.6, 1, -1.1 }, "wood", { rot = { 0, -22, 0 } })
	k.pair("ball", { 0.5, 0.5, 0.5 }, { 0.95, 1, -1.9 }, "red")
	k.box({ 1.7, 0.15, 0.2 }, { 0, 1, -1.5 }, "yellow")
	k.cyl(0.3, 1.4, { 0, 1, -1.9 }, "steel", { axis = "z" })
end
function L.Rod(k)
	k.cyl(0.35, 5.4, { 0, 1.2, -0.8 }, "sky", { axis = "z", rot = { 8, 0, 0 } })
	k.cyl(0.55, 1.4, { 0, 0.85, 1.5 }, "navy", { axis = "z" })
	k.cyl(1.1, 0.5, { 0.35, 0.6, 0.6 }, "steel", { axis = "x" })
	k.cyl(0.6, 0.6, { 0.7, 0.6, 0.6 }, "yellow", { axis = "x" })
	k.ball(0.6, { 0, 1.6, -3.5 }, "red")
end
function L.Harpoon(k)
	k.box({ 0.7, 0.8, 3 }, { 0, 1, 0.3 }, "dark")
	k.cyl(0.6, 2.4, { 0, 1.1, -1.8 }, "steel", { axis = "z" })
	k.cyl(0.25, 1.6, { 0, 1.1, -3.4 }, "wood", { axis = "z" })
	k.wedge({ 0.9, 0.3, 0.9 }, { 0, 1.1, -4.3 }, "steel")
	k.box({ 0.4, 0.9, 0.4 }, { 0, 0.4, 0.6 }, "brown")
	k.cyl(1, 0.5, { 0.5, 0.9, 0.6 }, "yellow", { axis = "x" })
end
function L.Winch(k)
	k.box({ 1.1, 1.2, 2.6 }, { 0, 1, 0.4 }, "orange")
	k.cyl(1.5, 1.4, { 0, 1.5, 0.6 }, "steel", { axis = "x" })
	k.cyl(1.1, 1.5, { 0, 1.5, 0.6 }, "black", { axis = "x" })
	k.cyl(0.8, 2.2, { 0, 1, -1.8 }, "dark", { axis = "z" })
	k.box({ 0.3, 0.9, 0.3 }, { 0, 0.8, -3.1 }, "steel", { rot = { 30, 0, 0 } })
	k.box({ 1.2, 0.2, 2.7 }, { 0, 0.4, 0.4 }, "yellow")
end
function L.Claw(k)
	k.cyl(1.2, 3, { 0, 1, 0.3 }, "yellow", { axis = "z" })
	k.cyl(1.3, 0.5, { 0, 1, -0.5 }, "black", { axis = "z" })
	k.ball(1.3, { 0, 1, -1.6 }, "dark")
	for i = 0, 2 do
		local a = math.rad(i * 120 + 90)
		k.box({ 0.3, 0.3, 1.6 }, { math.cos(a) * 0.75, 1 + math.sin(a) * 0.75, -2.5 }, "steel")
	end
	k.box({ 0.5, 0.9, 0.5 }, { 0, 0.3, 0.8 }, "black")
end
function L.Magnet(k)
	k.cyl(1.4, 2.8, { 0, 1.1, 0.5 }, "steel", { axis = "z" })
	k.box({ 2.4, 0.8, 0.8 }, { 0, 1.1, -1.2 }, "red")
	k.pair("box", { 0.8, 0.8, 1.6 }, { 0.8, 1.1, -2 }, "red")
	k.pair("box", { 0.85, 0.85, 0.6 }, { 0.8, 1.1, -3 }, "white")
	k.cyl(1.5, 0.3, { 0, 1.1, 0.6 }, "sky", { axis = "z", mat = "Neon" })
end
function L.Plasma(k)
	k.ball({ 1.6, 1.6, 3.4 }, { 0, 1.1, 0.4 }, "navy")
	k.cyl(0.9, 2, { 0, 1.1, -1.8 }, "dark", { axis = "z" })
	k.cyl(1.3, 0.25, { 0, 1.1, -1.4 }, "lime", { axis = "z", mat = "Neon" })
	k.cyl(1.2, 0.25, { 0, 1.1, -2.1 }, "lime", { axis = "z", mat = "Neon" })
	k.ball(0.9, { 0, 1.1, -3 }, "lime", { mat = "Neon" })
	k.ball(0.8, { 0, 1.9, 0.6 }, "lime", { mat = "Neon" })
end
function L.Gravity(k)
	k.box({ 1.2, 1.2, 2.8 }, { 0, 1.1, 0.6 }, "white")
	k.pair("box", { 0.4, 0.5, 2.6 }, { 0.9, 1.1, -1.6 }, "purple", { rot = { 0, 12, 0 } })
	k.box({ 0.5, 0.4, 2.6 }, { 0, 1.9, -1.6 }, "purple", { rot = { 12, 0, 0 } })
	k.ball(1.2, { 0, 1.1, -2.2 }, "magenta", { mat = "Neon" })
	k.box({ 1.3, 0.25, 2.2 }, { 0, 1.1, 0.6 }, "purple", { mat = "Neon" })
end
function L.BlackHole(k)
	k.ball({ 1.8, 1.8, 3.2 }, { 0, 1.2, 0.6 }, "black")
	k.cyl(1.5, 1.2, { 0, 1.2, -1.2 }, "dark", { axis = "z" })
	k.ball(1.7, { 0, 1.2, -2.6 }, "black")
	k.cyl(3, 0.15, { 0, 1.2, -2.6 }, "orange", { axis = "z", mat = "Neon", rot = { 60, 20, 0 } })
	k.cyl(2.5, 0.2, { 0, 1.2, -2.6 }, "yellow", { axis = "z", mat = "Neon", rot = { 60, 20, 0 } })
	k.cyl(1.9, 0.2, { 0, 1.2, 0.2 }, "pink", { axis = "z", mat = "Neon" })
end

local folder = roblox.Instance.new("Folder")
folder.Name = "Launchers"
for name, build in L do
	local k = Kit.new(name)
	build(k)
	Kit.assemble(k.model)
	k.model.Parent = folder
end
fs.writeFile("assets/Launchers.rbxm", roblox.serializeModel({ folder }))
print("lanzadores listos")
