--!nocheck
-- Los 36 objetos que vuelan dentro del tornado. Cada función recibe un Kit y añade piezas.
local M = {}

---------------------------------------------------------------- Banda 1
function M.Duck(k)
	k.ball({ 4.2, 3, 5 }, { 0, 1.5, 0.2 }, "yellow")
	k.ball({ 3, 3, 3 }, { 0, 3.8, -1.2 }, "yellow")
	k.ball({ 1.7, 0.7, 1.5 }, { 0, 3.4, -2.8 }, "orange")
	k.pair("ball", { 0.8, 1.6, 2.8 }, { 2, 1.8, 0.5 }, "gold", { rot = { -10, 0, 12 } })
	k.wedge({ 1.6, 1.3, 1.4 }, { 0, 2.4, 2.5 }, "yellow", { rot = { 0, 0, 0 } })
	k.eyes({ 0, 4.3, -2.35 }, 1, 1.25)
end

function M.Cone(k)
	k.box({ 4, 0.6, 4 }, { 0, 0.3, 0 }, "orange")
	k.cyl(3, 1.3, { 0, 1.2, 0 }, "orange")
	k.cyl(2.4, 1.2, { 0, 2.4, 0 }, "white")
	k.cyl(1.8, 1.2, { 0, 3.6, 0 }, "orange")
	k.cyl(1.2, 1.1, { 0, 4.7, 0 }, "white")
	k.ball({ 0.9, 0.9, 0.9 }, { 0, 5.3, 0 }, "orange")
	k.eyes({ 0, 3.4, -1.05 }, 1.1, 1.15)
	k.mouth({ 0, 2.3, -1.2 }, 0.9, { open = 0.5, tongue = true })
end

function M.Gnome(k)
	k.pair("ball", { 1.3, 0.8, 1.9 }, { 0.75, 0.4, -0.3 }, "brown")
	k.ball({ 3.2, 3.2, 2.8 }, { 0, 2, 0 }, "blue")
	k.cyl(3.1, 0.4, { 0, 1.8, 0 }, "dark")
	k.ball({ 2.3, 2.1, 2.1 }, { 0, 4, 0 }, "skin")
	k.ball({ 2.3, 2.6, 1.2 }, { 0, 3.1, -0.9 }, "white")
	k.ball({ 0.7, 0.7, 0.7 }, { 0, 3.9, -1.3 }, "FF9A7A")
	k.cyl(2.5, 0.7, { 0, 4.9, 0 }, "red")
	k.cyl(1.9, 0.9, { 0, 5.6, 0.05 }, "red")
	k.cyl(1.2, 0.9, { 0, 6.4, 0.15 }, "red")
	k.ball({ 0.9, 1.2, 0.9 }, { 0, 7, 0.25 }, "red")
	k.eyes({ 0, 4.45, -1 }, 0.8, 0.95)
end

function M.Toilet(k)
	k.cyl(2.2, 1.6, { 0, 0.8, 0.2 }, "white")
	k.ball({ 3.6, 2.4, 4.2 }, { 0, 2.1, -0.3 }, "white")
	k.ball({ 3.8, 0.6, 4.4 }, { 0, 3, -0.3 }, "steel")
	k.ball({ 2.6, 0.5, 3 }, { 0, 3.2, -0.4 }, "sky")
	k.box({ 3.8, 3.2, 1.4 }, { 0, 4.2, 2.1 }, "white")
	k.box({ 4.1, 0.5, 1.7 }, { 0, 6, 2.1 }, "steel")
	k.box({ 0.9, 0.3, 0.3 }, { -1.1, 5.2, 1.3 }, "gold")
	k.eyes({ 0, 4.7, 1.25 }, 1.3, 1.5)
	k.mouth({ 0, 2.1, -2.3 }, 1.4, { open = 0.45, tongue = true })
end

function M.Mailbox(k)
	k.box({ 0.9, 4, 0.9 }, { 0, 2, 0.2 }, "wood")
	k.box({ 2.6, 1.6, 4 }, { 0, 4.5, 0 }, "red")
	k.cyl(2.6, 4, { 0, 5.3, 0 }, "red", { axis = "z" })
	k.cyl(2.2, 0.2, { 0, 5.2, -2.05 }, "FF6A60", { axis = "z" })
	k.box({ 0.25, 1.8, 0.4 }, { 1.45, 6, 0.8 }, "yellow")
	k.box({ 0.25, 0.7, 1 }, { 1.45, 6.7, 0.5 }, "yellow")
	k.box({ 1.7, 0.12, 1.4 }, { 0.1, 4.2, -2.5 }, "cream", { rot = { 12, 8, 0 } })
	k.eyes({ 0, 5.6, -2.15 }, 1, 1.1)
end

function M.Cart(k)
	k.pair("cyl", 0.9, 0.4, { 1.3, 0.45, 1.6 }, "black", { axis = "x" })
	k.pair("cyl", 0.9, 0.4, { 1.1, 0.45, -1.6 }, "black", { axis = "x" })
	k.box({ 2.6, 0.3, 4 }, { 0, 1.2, 0 }, "grey")
	k.box({ 3.2, 0.3, 4.6 }, { 0, 2.4, 0 }, "steel")
	k.pair("box", { 0.25, 2, 4.8 }, { 1.7, 3.4, 0 }, "steel", { rot = { 0, 0, -6 } })
	k.box({ 3.2, 2, 0.25 }, { 0, 3.4, -2.4 }, "steel", { rot = { 6, 0, 0 } })
	k.box({ 3.6, 2.2, 0.25 }, { 0, 3.5, 2.4 }, "steel")
	k.cyl(0.5, 3.8, { 0, 4.9, 2.9 }, "red", { axis = "x" })
	k.ball({ 1.9, 1.9, 1.9 }, { -0.6, 3.7, -0.8 }, "forest")
	k.box({ 1.2, 2.4, 1.2 }, { 0.7, 4, 0.6 }, "orange", { rot = { 0, 20, 8 } })
	k.eyes({ 0, 3.7, -2.65 }, 1.2, 1.4)
end

---------------------------------------------------------------- Banda 2
function M.Chicken(k)
	k.pair("cyl", 0.3, 1.4, { 0.8, 0.8, 0 }, "orange")
	k.pair("box", { 0.9, 0.2, 1.2 }, { 0.8, 0.1, -0.2 }, "orange")
	k.ball({ 3.8, 3.6, 4.6 }, { 0, 2.8, 0.3 }, "white")
	k.ball({ 2.4, 3, 2.4 }, { 0, 4.8, -1.4 }, "white")
	k.ball({ 0.6, 1.2, 1.8 }, { 0, 6.5, -1.4 }, "red")
	k.wedge({ 0.9, 0.8, 1.2 }, { 0, 4.8, -2.9 }, "orange", { rot = { 0, 0, 180 } })
	k.ball({ 0.6, 1, 0.5 }, { 0, 4, -2.5 }, "red")
	k.pair("ball", { 0.7, 2, 3 }, { 1.95, 2.9, 0.5 }, "cream", { rot = { -14, 0, 10 } })
	k.ball({ 1, 2.6, 1.8 }, { 0, 4.2, 2.4 }, "cream", { rot = { -25, 0, 0 } })
	k.eyes({ 0, 5.4, -2.4 }, 0.95, 1.2, { cross = true })
end

function M.Cow(k)
	k.pair("box", { 1.1, 2.4, 1.1 }, { 1.2, 1.2, 1.9 }, "white")
	k.pair("box", { 1.1, 2.4, 1.1 }, { 1.2, 1.2, -1.6 }, "white")
	k.ball({ 4.4, 4, 6.6 }, { 0, 3.9, 0.2 }, "white")
	k.ball({ 1.8, 2.6, 2.6 }, { 1.5, 4.5, 1 }, "black")
	k.ball({ 2, 1.4, 2.4 }, { -1, 5.3, -0.4 }, "black")
	k.ball({ 1.4, 1, 1.4 }, { 0, 2.1, 1.6 }, "pink")
	k.ball({ 2.9, 2.9, 2.7 }, { 0, 5.4, -3.4 }, "white")
	k.ball({ 2.5, 1.5, 1.4 }, { 0, 4.7, -4.6 }, "pink")
	k.pair("ball", { 0.35, 0.45, 0.3 }, { 0.5, 4.8, -5.25 }, "magenta")
	k.pair("ball", { 1.6, 0.8, 0.5 }, { 1.8, 6, -3 }, "black", { rot = { 0, 0, 18 } })
	k.pair("ball", { 0.5, 1.3, 0.5 }, { 0.8, 7, -3 }, "cream", { rot = { 0, 0, -18 } })
	k.cyl(0.25, 2.4, { 0, 3.8, 3.6 }, "white", { rot = { -20, 0, 0 } })
	k.eyes({ 0, 6, -4.55 }, 1.15, 1.35)
end

function M.Fridge(k)
	k.box({ 4, 7.4, 3.4 }, { 0, 4, 0 }, "mint")
	k.box({ 3.8, 0.4, 3.2 }, { 0, 0.2, 0 }, "dark")
	k.box({ 3.8, 2.3, 0.4 }, { 0, 6.3, -1.8 }, "teal")
	k.box({ 3.8, 4.4, 0.4 }, { 0, 2.8, -1.8 }, "teal")
	k.box({ 0.3, 1.2, 0.4 }, { 1.4, 6.1, -2.15 }, "white")
	k.box({ 0.3, 2, 0.4 }, { 1.4, 3.7, -2.15 }, "white")
	k.box({ 0.8, 0.8, 0.12 }, { -1.1, 2.6, -2.05 }, "yellow", { rot = { 0, 0, 12 } })
	k.eyes({ -0.2, 6.5, -2.1 }, 1.2, 1.4)
	k.mouth({ -0.2, 4.3, -2.1 }, 1.5, { open = 0.45, tongue = true })
end

function M.Trampoline(k)
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		k.cyl(0.4, 2.4, { math.cos(a) * 3.3, 1.2, math.sin(a) * 3.3 }, "steel")
	end
	k.cyl(8, 0.7, { 0, 2.5, 0 }, "blue")
	k.cyl(6.4, 0.3, { 0, 2.85, 0 }, "black")
	k.pair("ball", { 0.9, 1.1, 0.9 }, { 1, 3.4, -3.2 }, "blue")
	k.eyes({ 0, 4, -3.5 }, 1.4, 1.9, { look = { 0, 0.2 } })
	k.mouth({ 0, 2.5, -4 }, 1.7, { open = 0.35, tongue = true })
end

function M.Vending(k)
	k.box({ 4.6, 8, 3.6 }, { 0, 4, 0 }, "red")
	k.box({ 3, 4.4, 0.2 }, { -0.5, 5, -1.85 }, "navy")
	local colors = { "yellow", "lime", "sky", "orange", "pink", "white" }
	for row = 0, 1 do
		for col = 0, 2 do
			k.cyl(0.65, 1.1, { -1.4 + col * 0.9, 3.9 + row * 1.5, -2 }, colors[row * 3 + col + 1])
		end
	end
	k.box({ 0.8, 1.4, 0.2 }, { 1.6, 4.6, -1.9 }, "lime", { mat = "Neon" })
	k.box({ 3, 0.9, 0.25 }, { -0.4, 1.4, -1.85 }, "black")
	k.box({ 4.8, 0.6, 3.8 }, { 0, 8.2, 0 }, "white")
	k.eyes({ -0.3, 7, -2 }, 1.3, 1.6)
end

function M.Bathtub(k)
	k.pair("ball", { 0.9, 1, 0.9 }, { 1.4, 0.5, 2 }, "gold")
	k.pair("ball", { 0.9, 1, 0.9 }, { 1.4, 0.5, -2 }, "gold")
	k.ball({ 4.6, 3.6, 7.2 }, { 0, 2.2, 0 }, "white")
	k.ball({ 5, 0.8, 7.6 }, { 0, 3.5, 0 }, "pink")
	k.ball({ 4, 0.8, 6.4 }, { 0, 3.8, 0 }, "sky")
	k.ball({ 1.6, 1.5, 1.6 }, { 0.8, 4.3, 1 }, "white")
	k.ball({ 1.3, 1.2, 1.3 }, { -0.7, 4.3, 1.6 }, "ice")
	k.ball({ 1.2, 1, 1.2 }, { -0.9, 4.2, -0.6 }, "white")
	k.cyl(0.5, 1.8, { 0, 4.4, 3.5 }, "gold")
	k.cyl(0.5, 1.2, { 0, 5.2, 3.1 }, "gold", { axis = "z" })
	k.eyes({ 0, 3.4, -3.75 }, 1.3, 1.5)
	k.mouth({ 0, 2, -3.45 }, 1.4, { open = 0.4 })
end

---------------------------------------------------------------- Banda 3
function M.Piano(k)
	k.box({ 7, 5.2, 2.4 }, { 0, 3.4, 0.6 }, "brown")
	k.box({ 7.3, 0.5, 2.8 }, { 0, 6.2, 0.6 }, "wood")
	k.box({ 7, 0.8, 2 }, { 0, 2.9, -1.4 }, "wood")
	k.box({ 6.2, 0.3, 1.3 }, { 0, 3.4, -1.6 }, "white")
	for i = 0, 4 do
		k.box({ 0.35, 0.25, 0.8 }, { -2.4 + i * 1.2, 3.6, -1.4 }, "black")
	end
	k.pair("box", { 0.6, 2.6, 0.6 }, { 3, 1.3, -1.9 }, "brown")
	k.eyes({ 0, 5, -0.75 }, 1.5, 1.9)
	k.mouth({ 0, 1.8, -0.65 }, 2.2, { open = 0.35 })
end

function M.Outhouse(k)
	k.box({ 4.6, 7.6, 4.4 }, { 0, 3.9, 0 }, "wood", { mat = "WoodPlanks" })
	k.box({ 5, 0.4, 4.8 }, { 0, 0.2, 0 }, "brown")
	k.box({ 3.2, 6, 0.3 }, { 0, 3.4, -2.3 }, "tan", { mat = "WoodPlanks" })
	k.box({ 5.6, 0.5, 5.6 }, { 0, 8, 0 }, "forest", { rot = { 10, 0, 0 } })
	k.ball({ 0.5, 0.5, 0.5 }, { 1.2, 3.2, -2.6 }, "gold")
	k.ball({ 1.2, 1.2, 1.2 }, { 1.2, 9, 1.6 }, "lime", { tr = 0.25 })
	k.ball({ 0.8, 0.8, 0.8 }, { 2, 9.8, 1.4 }, "lime", { tr = 0.35 })
	k.eyes({ 0, 5.4, -2.5 }, 1.3, 1.5)
	k.mouth({ 0, 3.9, -2.5 }, 1.2, { open = 0.7 })
end

function M.HotDog(k)
	k.ball({ 3.6, 2.6, 8.6 }, { 0, 1.5, 0 }, "tan")
	k.pair("ball", { 1.8, 2.8, 8.4 }, { 1.5, 2.2, 0 }, "D08C46")
	k.cyl(2.1, 7.6, { 0, 3, 0 }, "D9482B", { axis = "z" })
	k.ball({ 2.1, 2.1, 2.1 }, { 0, 3, -3.8 }, "D9482B")
	k.ball({ 2.1, 2.1, 2.1 }, { 0, 3, 3.8 }, "D9482B")
	for i = 0, 5 do
		k.box({ 1.5, 0.35, 0.45 }, { 0, 4.05, -2.8 + i * 1.1 }, "yellow", { rot = { 0, i % 2 == 0 and 38 or -38, 0 } })
	end
	k.eyes({ 0, 3.6, -4.55 }, 1.1, 1.2)
	k.mouth({ 0, 2.6, -4.7 }, 1, { open = 0.5, tongue = true })
end

function M.Tractor(k)
	k.pair("cyl", 5, 1.4, { 2.4, 2.5, 2 }, "black", { axis = "x" })
	k.pair("cyl", 2.6, 1.5, { 2.4, 2.5, 2 }, "yellow", { axis = "x" })
	k.pair("cyl", 2.8, 1.1, { 2, 1.4, -2.8 }, "black", { axis = "x" })
	k.pair("cyl", 1.4, 1.2, { 2, 1.4, -2.8 }, "yellow", { axis = "x" })
	k.box({ 2.8, 2.4, 5 }, { 0, 3.2, -1.7 }, "green")
	k.box({ 3.2, 1.6, 2.8 }, { 0, 3, 2 }, "green")
	k.box({ 3.2, 0.4, 3.2 }, { 0, 7.4, 1.8 }, "yellow")
	k.pair("box", { 0.3, 3.4, 0.3 }, { 1.4, 5.6, 3 }, "dark")
	k.pair("box", { 0.3, 3.4, 0.3 }, { 1.4, 5.6, 0.6 }, "dark")
	k.cyl(0.5, 2.2, { 0.8, 5.4, -2.6 }, "dark")
	k.eyes({ 0, 3.9, -4.3 }, 1.2, 1.4)
	k.mouth({ 0, 2.6, -4.25 }, 1.7, { open = 0.35 })
end

function M.PhoneBooth(k)
	k.box({ 4.4, 0.7, 4.4 }, { 0, 0.35, 0 }, "red")
	k.box({ 4.6, 1.2, 4.6 }, { 0, 9, 0 }, "red")
	k.ball({ 4, 1.4, 4 }, { 0, 9.7, 0 }, "red")
	k.pair("box", { 0.6, 8, 0.6 }, { 1.9, 4.6, -1.9 }, "red")
	k.pair("box", { 0.6, 8, 0.6 }, { 1.9, 4.6, 1.9 }, "red")
	k.box({ 3.6, 7.6, 3.6 }, { 0, 4.6, 0 }, "ice", { tr = 0.45 })
	k.box({ 1.4, 2, 0.8 }, { 0, 4.8, 1.2 }, "black")
	k.pair("box", { 0.2, 0.3, 3.4 }, { 2, 5.6, 0 }, "red")
	k.box({ 3.4, 0.3, 0.2 }, { 0, 5.4, -2 }, "red")
	k.eyes({ 0, 7.2, -2 }, 1.4, 1.7)
	k.mouth({ 0, 3.6, -1.95 }, 1.4, { open = 0.6, tongue = true })
end

function M.Sofa(k)
	k.box({ 8, 1.8, 3.8 }, { 0, 1.5, 0 }, "purple")
	k.box({ 8, 3.4, 1.4 }, { 0, 3.8, 1.6 }, "purple")
	k.cyl(1.6, 8, { 0, 5.4, 1.6 }, "purple", { axis = "x" })
	k.pair("cyl", 1.8, 4, { 4, 3, 0 }, "8245E6", { axis = "z" })
	k.pair("box", { 1.4, 2.4, 3.8 }, { 4, 1.6, 0 }, "8245E6")
	k.pair("ball", { 3.6, 1.2, 3.2 }, { 1.75, 2.6, -0.3 }, "A87BFF")
	k.ball({ 1.8, 1.8, 0.9 }, { 2.6, 3.7, 0.5 }, "yellow", { rot = { -15, 0, 20 } })
	k.eyes({ 0, 4.6, 0.75 }, 1.5, 1.9)
	k.mouth({ 0, 1.6, -2 }, 2.4, { open = 0.3, tongue = true })
end

---------------------------------------------------------------- Banda 4
local function wheels(k, x, z, d, w)
	k.pair("cyl", d, w, { x, d / 2, z }, "black", { axis = "x" })
	k.pair("cyl", d, w, { x, d / 2, -z }, "black", { axis = "x" })
	k.pair("cyl", d * 0.5, w + 0.15, { x, d / 2, z }, "steel", { axis = "x" })
	k.pair("cyl", d * 0.5, w + 0.15, { x, d / 2, -z }, "steel", { axis = "x" })
end

function M.IceCreamTruck(k)
	wheels(k, 2.3, 3.2, 2.2, 0.9)
	k.box({ 5, 5.4, 7.6 }, { 0, 4.1, 1.2 }, "cream")
	k.box({ 5, 3, 3 }, { 0, 2.8, -3.8 }, "pink")
	k.box({ 4.6, 1.7, 0.3 }, { 0, 5.2, -2.75 }, "sky")
	k.box({ 5.2, 0.8, 7.8 }, { 0, 2.4, 1.2 }, "pink")
	k.box({ 0.3, 2, 3.4 }, { 2.55, 4.9, 1.4 }, "navy")
	k.box({ 1.6, 0.3, 4 }, { 3.2, 6.3, 1.4 }, "magenta", { rot = { 0, 0, -16 } })
	k.cyl(1.5, 1, { 0, 7.2, 0.8 }, "tan")
	k.cyl(2, 0.9, { 0, 8, 0.8 }, "tan")
	k.ball({ 2.8, 2.6, 2.8 }, { 0, 9.3, 0.8 }, "pink")
	k.ball({ 2, 1.9, 2 }, { 0, 10.8, 0.8 }, "white")
	k.ball({ 0.8, 0.8, 0.8 }, { 0, 12, 0.8 }, "red")
	k.eyes({ 0, 3.5, -5.35 }, 1.4, 2.2)
	k.mouth({ 0, 2.2, -5.35 }, 2, { open = 0.35, tongue = true })
end

function M.Bus(k)
	wheels(k, 2.6, 4.2, 2.5, 1)
	k.box({ 5.6, 5, 13 }, { 0, 4.3, 0.8 }, "yellow")
	k.box({ 5.2, 0.7, 12.4 }, { 0, 7.1, 0.8 }, "FFE07A")
	k.box({ 5.4, 2.4, 2.2 }, { 0, 3, -6.6 }, "yellow")
	k.box({ 4.8, 2, 0.3 }, { 0, 5.4, -5.8 }, "navy")
	k.box({ 5.8, 1.6, 10 }, { 0, 5.4, 1.4 }, "navy")
	for i = 0, 3 do
		k.box({ 5.9, 1.8, 0.4 }, { 0, 5.4, -1.8 + i * 2.2 }, "yellow")
	end
	k.box({ 5.8, 0.35, 13 }, { 0, 3.4, 0.8 }, "black")
	k.pair("cyl", 0.8, 0.4, { 1.8, 7, -5.8 }, "red", { axis = "z", mat = "Neon" })
	k.box({ 5.8, 0.6, 0.6 }, { 0, 1.7, -7.8 }, "dark")
	k.eyes({ 0, 3.6, -7.8 }, 1.6, 2.6)
end

function M.Shark(k)
	k.ball({ 5, 5, 12 }, { 0, 4, 0 }, "4F86C9")
	k.ball({ 4.4, 3.6, 10.4 }, { 0, 3.2, -0.3 }, "white")
	k.wedge({ 0.7, 3.6, 3.4 }, { 0, 7.4, 0.8 }, "4F86C9")
	k.pair("ball", { 4, 0.6, 2 }, { 3.2, 3, -0.8 }, "4F86C9", { rot = { 0, 28, -22 } })
	k.ball({ 1.6, 1.8, 4 }, { 0, 4.3, 6 }, "4F86C9")
	k.ball({ 0.6, 4.4, 1.8 }, { 0, 6, 7.6 }, "4F86C9", { rot = { 28, 0, 0 } })
	k.ball({ 0.6, 3, 1.5 }, { 0, 3, 7.4 }, "4F86C9", { rot = { -32, 0, 0 } })
	k.ball({ 3.2, 1.7, 2 }, { 0, 2.9, -5 }, "8A1F33")
	k.box({ 2.2, 0.45, 0.3 }, { 0, 3.5, -5.8 }, "white")
	k.box({ 1.8, 0.4, 0.3 }, { 0, 2.4, -5.7 }, "white")
	k.eyes({ 0, 5.2, -4.8 }, 1.4, 2.4)
end

function M.PoliceCar(k)
	wheels(k, 2.6, 3.1, 2.2, 0.9)
	k.box({ 5.4, 1.8, 10 }, { 0, 2.3, 0 }, "black")
	k.box({ 5.5, 1.7, 4 }, { 0, 2.35, 0.2 }, "white")
	k.box({ 4.6, 1.8, 4.6 }, { 0, 4, 0.4 }, "sky")
	k.box({ 4.8, 0.4, 4 }, { 0, 5, 0.4 }, "white")
	k.box({ 1.4, 0.8, 0.9 }, { 0.9, 5.6, 0.4 }, "red", { mat = "Neon" })
	k.box({ 1.4, 0.8, 0.9 }, { -0.9, 5.6, 0.4 }, "blue", { mat = "Neon" })
	k.box({ 5.6, 0.7, 0.5 }, { 0, 1.5, -5.1 }, "steel")
	k.ball({ 0.2, 1.1, 1.1 }, { 2.8, 2.5, 0.2 }, "gold")
	k.eyes({ 0, 3, -5 }, 1.4, 2.4)
	k.mouth({ 0, 1.9, -5.35 }, 1.7, { open = 0.3 })
end

function M.Balloon(k)
	local stripes = { "red", "yellow", "red", "yellow" }
	k.ball({ 8, 9, 8 }, { 0, 9.5, 0 }, "red")
	k.ball({ 8.2, 9.05, 3 }, { 0, 9.5, 0 }, stripes[2])
	k.ball({ 3, 9.05, 8.2 }, { 0, 9.5, 0 }, stripes[2])
	k.cyl(3.4, 0.8, { 0, 5.2, 0 }, "orange")
	k.pair("cyl", 0.2, 3, { 1.1, 3.8, 1.1 }, "wood")
	k.pair("cyl", 0.2, 3, { 1.1, 3.8, -1.1 }, "wood")
	k.box({ 2.8, 2, 2.8 }, { 0, 1.2, 0 }, "tan")
	k.box({ 3.1, 0.4, 3.1 }, { 0, 2.3, 0 }, "brown")
	k.eyes({ 0, 10.6, -3.95 }, 1.9, 2.4)
	k.mouth({ 0, 8.4, -3.85 }, 2.2, { open = 0.5, tongue = true })
end

function M.Helicopter(k)
	k.ball({ 5, 5, 7 }, { 0, 4.2, -0.6 }, "lime")
	k.ball({ 4.3, 3.6, 3.6 }, { 0, 4.8, -2.7 }, "ice", { tr = 0.25 })
	k.cyl(1.3, 6.5, { 0, 4.8, 5 }, "lime", { axis = "z" })
	k.box({ 0.4, 2.8, 1.5 }, { 0, 6, 7.8 }, "forest")
	k.box({ 0.2, 0.5, 3 }, { 0.5, 6.2, 7.8 }, "dark", { rot = { 35, 0, 0 } })
	k.cyl(0.6, 1.5, { 0, 7.2, -0.4 }, "dark")
	k.box({ 14, 0.2, 0.9 }, { 0, 8, -0.4 }, "dark", { rot = { 0, 25, 0 } })
	k.box({ 14, 0.2, 0.9 }, { 0, 8, -0.4 }, "dark", { rot = { 0, 115, 0 } })
	k.pair("cyl", 0.4, 6.4, { 2, 0.4, -0.6 }, "dark", { axis = "z" })
	k.pair("box", { 0.3, 1.8, 0.3 }, { 1.7, 1.3, 0.8 }, "dark")
	k.eyes({ 0, 5.1, -4.4 }, 1.4, 1.7)
	k.mouth({ 0, 3.3, -3.8 }, 1.8, { open = 0.4 })
end

---------------------------------------------------------------- Banda 5
function M.Rex(k)
	k.pair("ball", { 2.4, 4, 3 }, { 1.9, 2.8, 1 }, "forest")
	k.pair("box", { 1.9, 0.9, 3 }, { 1.9, 0.45, 0.2 }, "green")
	k.ball({ 5.6, 6.4, 7.4 }, { 0, 5.6, 0.6 }, "green")
	k.ball({ 4.2, 5, 5 }, { 0, 5.2, -0.9 }, "lime")
	k.ball({ 3.2, 3, 6 }, { 0, 4.8, 5 }, "green", { rot = { 14, 0, 0 } })
	k.ball({ 1.6, 1.5, 4.4 }, { 0, 3.6, 8.4 }, "green", { rot = { 18, 0, 0 } })
	k.ball({ 4.4, 3.4, 6 }, { 0, 10.4, -3 }, "green")
	k.ball({ 3.6, 1.5, 5 }, { 0, 8.7, -2.8 }, "forest")
	k.box({ 2.8, 0.5, 3 }, { 0, 9.3, -4 }, "white")
	k.ball({ 3, 5, 3.4 }, { 0, 8.4, -0.8 }, "green")
	k.pair("ball", { 0.8, 0.8, 2 }, { 2, 6.6, -3 }, "forest", { rot = { -20, 12, 0 } })
	for i = 0, 3 do
		k.wedge({ 0.6, 1.2, 1.4 }, { 0, 12 - i * 1.5, -0.8 + i * 1.6 }, "orange")
	end
	k.eyes({ 0, 11.6, -4.6 }, 1.5, 2.2)
end

function M.PirateShip(k)
	k.ball({ 6, 6, 15 }, { 0, 3, 0 }, "wood")
	k.box({ 5.4, 1.4, 11.5 }, { 0, 5.2, 0 }, "brown")
	k.box({ 5.8, 2.6, 3.2 }, { 0, 6.8, 5 }, "wood")
	k.box({ 6.2, 0.4, 3.6 }, { 0, 8.3, 5 }, "gold")
	k.cyl(0.8, 11, { 0, 11, -0.6 }, "brown")
	k.box({ 8, 5.6, 0.4 }, { 0, 12, -1.1 }, "cream", { rot = { -5, 0, 0 } })
	k.box({ 8, 1.3, 0.5 }, { 0, 12, -1.15 }, "red", { rot = { -5, 0, 0 } })
	k.box({ 2.6, 1.6, 0.2 }, { 1.4, 16.5, -0.6 }, "black")
	k.ball({ 0.9, 0.9, 0.3 }, { 1.4, 16.5, -0.7 }, "white")
	k.cyl(0.6, 5, { 0, 6.6, -8 }, "gold", { axis = "z", rot = { 20, 0, 0 } })
	for i = 0, 2 do
		k.pair("cyl", 1, 0.8, { 2.9, 4, -2.4 + i * 2.6 }, "black", { axis = "x" })
	end
	k.eyes({ 0, 4.7, -6.9 }, 1.8, 2.3)
	k.mouth({ 0, 2.7, -7.3 }, 2, { open = 0.45, tongue = true })
end

function M.Rocket(k)
	k.cyl(4.6, 9, { 0, 7, 0 }, "white")
	k.ball({ 4.6, 7, 4.6 }, { 0, 11.8, 0 }, "red")
	k.cyl(4.7, 0.9, { 0, 3.2, 0 }, "red")
	k.cyl(3.4, 1.4, { 0, 2, 0 }, "dark")
	k.ball({ 3, 3.4, 3 }, { 0, 0.8, 0 }, "orange", { mat = "Neon" })
	k.ball({ 1.8, 2, 1.8 }, { 0, 0.2, 0 }, "yellow", { mat = "Neon" })
	for i = 0, 3 do
		local a = i * 90 + 45
		local r = math.rad(a)
		k.box({ 0.5, 4, 2.6 }, { math.sin(r) * 3, 3.2, math.cos(r) * 3 }, "red", { rot = { 0, a, 0 } })
	end
	k.cyl(2.8, 0.4, { 0, 8.8, -2.2 }, "steel", { axis = "z" })
	k.cyl(2.2, 0.5, { 0, 8.8, -2.25 }, "sky", { axis = "z" })
	k.eyes({ 0, 9, -2.55 }, 1.1, 1.15)
	k.mouth({ 0, 6.2, -2.25 }, 1.5, { open = 0.5, tongue = true })
end

function M.Moai(k)
	k.box({ 6.4, 2.6, 5.4 }, { 0, 1.3, 0.3 }, "stone", { mat = "Slate" })
	k.box({ 5.6, 10, 4.8 }, { 0, 7, 0.2 }, "stone", { mat = "Slate" })
	k.box({ 6, 1.8, 5.8 }, { 0, 10.2, -0.1 }, "A9B2B7", { mat = "Slate" })
	k.wedge({ 1.8, 4.4, 1.8 }, { 0, 7.4, -3 }, "A9B2B7", { mat = "Slate" })
	k.box({ 3.6, 0.7, 0.9 }, { 0, 4.2, -2.6 }, "A9B2B7", { mat = "Slate" })
	k.box({ 3.2, 0.6, 0.9 }, { 0, 3.4, -2.5 }, "7F888D", { mat = "Slate" })
	k.pair("box", { 0.8, 4.4, 1.6 }, { 3, 7.4, 0.4 }, "8A9398", { mat = "Slate" })
	k.ball({ 3.4, 1.2, 3 }, { 1, 12.1, 0.4 }, "green")
	k.eyes({ 0, 8.7, -2.6 }, 1.5, 3, { look = { 0, -0.05 } })
end

function M.Submarine(k)
	k.ball({ 6, 6, 13.5 }, { 0, 4, 0 }, "orange")
	k.cyl(6.1, 1, { 0, 4, 1.6 }, "yellow", { axis = "z" })
	k.cyl(3, 2.8, { 0, 7.6, 0 }, "yellow")
	k.cyl(0.6, 2.8, { 0, 10, 0 }, "steel")
	k.box({ 0.6, 0.6, 1.6 }, { 0, 11.2, -0.6 }, "steel")
	k.pair("cyl", 1.7, 0.6, { 2.75, 4.6, -1.8 }, "ice", { axis = "x" })
	k.pair("cyl", 1.7, 0.6, { 2.55, 4.6, 3.6 }, "ice", { axis = "x" })
	k.box({ 6, 0.5, 1.8 }, { 0, 4, 6.2 }, "yellow")
	k.box({ 0.5, 6, 1.8 }, { 0, 4, 6.2 }, "yellow")
	k.box({ 4, 0.7, 0.3 }, { 0, 4, 7.6 }, "steel", { rot = { 0, 0, 35 } })
	k.eyes({ 0, 5.2, -6.1 }, 2, 2.5)
	k.mouth({ 0, 3, -6.4 }, 2.2, { open = 0.4, tongue = true })
end

function M.FerrisWheel(k)
	k.pair("box", { 0.7, 10, 0.9 }, { 2.5, 4.4, 1.2 }, "white", { rot = { 0, 0, 26 } })
	k.box({ 9, 0.7, 3.4 }, { 0, 0.35, 1 }, "navy")
	k.cyl(3, 1.4, { 0, 8.6, 0 }, "magenta", { axis = "z" })
	for i = 0, 3 do
		k.box({ 11.6, 0.45, 0.5 }, { 0, 8.6, 0.2 }, "yellow", { rot = { 0, 0, i * 45 } })
	end
	local colors = { "red", "sky", "lime", "orange", "purple", "pink", "teal", "yellow" }
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local x, y = math.cos(a) * 6, 8.6 + math.sin(a) * 6
		k.ball({ 2.3, 2.1, 2.3 }, { x, y, 0 }, colors[i + 1])
		local a2 = math.rad(i * 45 + 22.5)
		k.box(
			{ 0.45, 4.7, 0.45 },
			{ math.cos(a2) * 5.5, 8.6 + math.sin(a2) * 5.5, 0 },
			"white",
			{ rot = { 0, 0, i * 45 + 22.5 } }
		)
	end
	k.eyes({ 0, 9.1, -0.8 }, 1.3, 1.4)
	k.mouth({ 0, 7.9, -0.75 }, 1.1, { open = 0.45 })
end

---------------------------------------------------------------- Banda 6
function M.UFO(k)
	k.ball({ 13, 3, 13 }, { 0, 3.4, 0 }, "steel")
	k.ball({ 13.6, 1, 13.6 }, { 0, 3.4, 0 }, "purple")
	k.cyl(5, 0.8, { 0, 1.8, 0 }, "lime", { mat = "Neon" })
	k.ball({ 7, 6.6, 7 }, { 0, 5, 0 }, "ice", { tr = 0.55 })
	k.ball({ 3.4, 4, 3.2 }, { 0, 6, 0 }, "lime")
	k.pair("cyl", 0.2, 1.6, { 0.8, 8.2, 0 }, "lime", { rot = { 0, 0, -16 } })
	k.pair("ball", { 0.6, 0.6, 0.6 }, { 1.05, 9, 0 }, "yellow", { mat = "Neon" })
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k.ball(
			{ 1.1, 0.9, 1.1 },
			{ math.cos(a) * 5.4, 4.1, math.sin(a) * 5.4 },
			i % 2 == 0 and "yellow" or "pink",
			{ mat = "Neon" }
		)
	end
	k.eyes({ 0, 6.7, -1.5 }, 1.5, 1.6)
	k.mouth({ 0, 5.4, -1.6 }, 1.1, { open = 0.5, tongue = true })
end

function M.Moon(k)
	k.ball({ 12, 12, 12 }, { 0, 6, 0 }, "F4EBC8")
	k.ball({ 3, 3, 1.2 }, { 3.2, 9, -4.2 }, "D9CDA2", { rot = { 25, -32, 0 } })
	k.ball({ 2, 2, 1 }, { -3.8, 3.4, -4.1 }, "D9CDA2", { rot = { -20, 40, 0 } })
	k.ball({ 2.6, 1, 2.6 }, { -1.6, 11.6, 0.6 }, "D9CDA2")
	k.ball({ 1, 3.4, 3.4 }, { 5.7, 5, 1.5 }, "D9CDA2")
	k.ball({ 1, 2.6, 2.6 }, { -5.8, 6.6, 0.6 }, "D9CDA2")
	k.ball({ 5, 2.4, 5 }, { 1.4, 12.4, 0.6 }, "blue", { rot = { 0, 0, -14 } })
	k.ball({ 3, 4, 3 }, { 2.4, 14.2, 0.6 }, "blue", { rot = { 0, 0, -38 } })
	k.ball({ 1.5, 1.5, 1.5 }, { 4, 15.6, 0.6 }, "white")
	k.pair("ball", { 1.5, 1, 0.6 }, { 3, 5.2, -5 }, "FFB3A7", { rot = { 0, -32, 0 } })
	k.eyes({ 0, 7.2, -5.7 }, 2, 2.6)
	k.mouth({ 0, 4.6, -5.7 }, 2, { open = 0.5, tongue = true })
end

function M.Castle(k)
	k.box({ 9, 6, 7 }, { 0, 3, 0.5 }, "B9A7E8", { mat = "Brick" })
	for i = 0, 3 do
		k.box({ 1.4, 1.2, 1 }, { -3.6 + i * 2.4, 6.6, -2.5 }, "B9A7E8")
	end
	k.pair("cyl", 3.6, 9, { 4.6, 4.5, -2.6 }, "CBBDF2")
	k.pair("cyl", 4.2, 0.8, { 4.6, 9.2, -2.6 }, "purple")
	k.pair("cyl", 3.2, 1.2, { 4.6, 10, -2.6 }, "magenta")
	k.pair("cyl", 2.1, 1.2, { 4.6, 11.1, -2.6 }, "magenta")
	k.pair("cyl", 1, 1.4, { 4.6, 12.2, -2.6 }, "magenta")
	k.cyl(4.4, 7, { 0, 9, 1.5 }, "CBBDF2")
	k.cyl(5, 0.8, { 0, 12.8, 1.5 }, "purple")
	k.cyl(3.8, 1.5, { 0, 13.8, 1.5 }, "magenta")
	k.cyl(2.4, 1.5, { 0, 15.2, 1.5 }, "magenta")
	k.cyl(1.1, 1.6, { 0, 16.6, 1.5 }, "magenta")
	k.box({ 2.4, 1.3, 0.2 }, { 1.2, 18.3, 1.5 }, "yellow")
	k.box({ 3, 3.4, 0.4 }, { 0, 1.7, -3.1 }, "brown", { mat = "WoodPlanks" })
	k.eyes({ 0, 4.9, -3.1 }, 1.7, 2.6)
end

function M.Throne(k)
	k.cyl(9, 1, { 0, 0.5, 0 }, "purple")
	k.cyl(7.6, 1, { 0, 1.5, 0 }, "magenta")
	k.cyl(3.6, 2, { 0, 3, 0.4 }, "gold", { refl = 0.15 })
	k.ball({ 5.6, 3.8, 6.6 }, { 0, 5, -0.4 }, "gold", { refl = 0.15 })
	k.ball({ 6, 0.9, 7 }, { 0, 6.4, -0.4 }, "FFE07A", { refl = 0.15 })
	k.ball({ 4.2, 0.8, 4.8 }, { 0, 6.7, -0.5 }, "sky")
	k.box({ 6, 5.4, 2 }, { 0, 8.6, 3.2 }, "gold", { refl = 0.15 })
	k.box({ 6.6, 0.8, 2.6 }, { 0, 11.6, 3.2 }, "FFE07A", { refl = 0.15 })
	k.cyl(4, 1, { 0, 12.5, 3.2 }, "gold")
	for i = 0, 4 do
		local a = math.rad(i * 72)
		k.ball({ 1, 2.4, 1 }, { math.cos(a) * 1.7, 13.4, 3.2 + math.sin(a) * 1.7 }, "gold")
	end
	k.ball({ 1.2, 1.2, 1 }, { 0, 12.6, 1.2 }, "red", { mat = "Neon" })
	k.eyes({ 0, 9.4, 2 }, 2, 2.4)
	k.mouth({ 0, 4.9, -3.6 }, 2.2, { open = 0.45, tongue = true })
end

function M.Volcano(k)
	local widths = { 13, 11, 9, 7.2, 5.6 }
	for i, w in widths do
		k.cyl(w, 2, { 0, i * 1.9 - 0.9, 0 }, i % 2 == 0 and "6B4A44" or "7A564E", { mat = "Slate" })
	end
	k.cyl(4.6, 0.6, { 0, 9.6, 0 }, "orange", { mat = "Neon" })
	k.ball({ 3.4, 3, 3.4 }, { 0, 10.2, 0 }, "FF5A1F", { mat = "Neon" })
	k.ball({ 1.6, 1.6, 1.6 }, { 1.4, 12.4, 0.4 }, "yellow", { mat = "Neon" })
	k.ball({ 1.1, 1.1, 1.1 }, { -1.6, 13.2, -0.3 }, "orange", { mat = "Neon" })
	k.box({ 1.5, 5, 0.6 }, { 2.4, 6.6, -3.4 }, "orange", { mat = "Neon", rot = { -26, -20, 0 } })
	k.box({ 1.2, 3.6, 0.6 }, { -2.8, 7, -3 }, "FF5A1F", { mat = "Neon", rot = { -26, 24, 0 } })
	k.eyes({ 0, 6.2, -4.3 }, 2, 2.4)
	k.mouth({ 0, 3.6, -5.3 }, 2.6, { open = 0.45, color = "FF5A1F" })
end

-- El secreto: un bebé tornado con pajarita. Es la mascota del juego.
function M.TornadoJr(k)
	local rings = {
		{ 1.6, 0.6, "8FB9D9" },
		{ 2.6, 1.7, "A9CFEA" },
		{ 3.9, 2.9, "8FB9D9" },
		{ 5.4, 4.2, "BFE0F5" },
		{ 7, 5.6, "9CC6E4" },
		{ 8.8, 7.1, "D2ECFB" },
		{ 10.4, 8.6, "A9CFEA" },
	}
	for i, r in rings do
		k.ball({ r[1], 1.7, r[1] }, { math.sin(i * 0.9) * 0.45, r[2], math.cos(i * 0.9) * 0.3 }, r[3])
	end
	k.ball({ 7.6, 1, 7.6 }, { 0.3, 9.4, 0 }, "white")
	k.pair("ball", { 1.8, 1.2, 0.7 }, { 0.95, 3.4, -2.3 }, "red", { rot = { 0, 0, 14 } })
	k.ball({ 0.8, 0.8, 0.8 }, { 0, 3.4, -2.5 }, "red")
	k.ball({ 1.1, 1.1, 1.1 }, { 3.4, 4, 2.4 }, "wood")
	k.ball({ 0.9, 0.9, 0.9 }, { -4.6, 6.4, 1.6 }, "lime")
	k.pair("ball", { 1.3, 0.8, 0.5 }, { 2.4, 5.7, -3.2 }, "FFA7B8", { rot = { 0, -30, 0 } })
	k.eyes({ 0, 7.2, -4.4 }, 2.2, 2.7)
	k.mouth({ 0, 5.3, -3.7 }, 1.9, { open = 0.6, tongue = true })
end

return M
