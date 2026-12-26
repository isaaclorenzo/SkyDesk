--!nocheck
-- Los 36 objetos que vuelan dentro del tornado. Cada función recibe un Kit y añade piezas.
-- Regla de estilo: tres tonos por color (base, sombra abajo, luz arriba), un rasgo exagerado y una cara con carácter.
local M = {}
local D = { d = true } -- adorno: desaparece en los objetos lejanos de los móviles
local cos, sin, rad = math.cos, math.sin, math.rad

---------------------------------------------------------------- Banda 1
function M.Duck(k)
	k.ball({ 4.3, 3, 5 }, { 0, 1.5, 0.3 }, "F5BC1E")
	k.ball({ 4.1, 2.7, 4.7 }, { 0, 1.8, 0.2 }, "yellow")
	k.horn({ 0, 2, 2 }, { 0, 3.5, 3.4 }, 2, 0.8, "yellow", { n = 3, bend = { 0, -0.3, 0.2 } })
	k.mirror(function(s)
		k.ball({ 0.8, 1.7, 2.9 }, { s * 1.95, 2, 0.5 }, "gold", { rot = { -14, 0, s * 12 } })
		k.ball({ 0.7, 1, 1.9 }, { s * 2.1, 1.7, 1.6 }, "F09E10", { rot = { -28, 0, s * 12 }, d = true })
	end)
	k.ball(3.1, { 0, 3.9, -1.2 }, "yellow")
	k.horn({ 0, 5.2, -1 }, { 0.2, 6, -0.4 }, 0.7, 0.25, "gold", { n = 3, d = true })
	-- Pico: labio de arriba respingón
	k.ball({ 2, 0.65, 1.7 }, { 0, 3.55, -2.75 }, "orange", { rot = { 8, 0, 0 } })
	k.ball({ 1.5, 0.5, 1.2 }, { 0, 3.2, -2.6 }, "D9641A")
	k.pair("ball", { 0.16, 0.12, 0.2 }, { 0.28, 3.85, -3.1 }, "A8480E", D)
	k.eyes({ 0, 4.5, -2.35 }, 1.05, 1.3, { odd = 1.12 })
	k.cheeks({ 0, 3.8, -2.45 }, 0.7, 2.3, "FFA24D")
end

function M.Cone(k)
	k.rbox({ 4.2, 0.55, 4.2 }, { 0, 0.28, 0 }, "E06E18", { r = 0.6 })
	k.rbox({ 3.6, 0.3, 3.6 }, { 0, 0.65, 0 }, "orange", { r = 0.5, d = true })
	local bands = { 1, 1, 1, 0, 0, 0, 1, 1, 0, 0, 1, 1 }
	for i, c in bands do
		k.cyl(3.05 - i * 0.185, 0.42, { 0, 0.8 + i * 0.38, 0 }, c == 1 and "orange" or "white")
	end
	k.ball({ 0.8, 0.7, 0.8 }, { 0, 5.6, 0 }, "E06E18")
	-- Abollado: la punta se vence hacia un lado
	k.box({ 0.5, 0.9, 0.08 }, { -0.9, 1.9, -1.05 }, "D9D4C6", { rot = { 14, 18, 24 }, d = true })
	k.eyes({ 0, 3.55, -1.05 }, 1.15, 1.15, { lid = "orange", drop = 0.28, tilt = -8 })
	k.mouth({ 0, 2.35, -1.28 }, 0.95, { open = 0.55, tongue = true })
end

function M.Gnome(k)
	k.pair("ball", { 1.4, 0.9, 2 }, { 0.8, 0.45, -0.4 }, "6E4326")
	k.pair("cyl", 1.1, 0.4, { 0.8, 0.95, 0 }, "8A5733")
	k.ball({ 3.4, 3.2, 3 }, { 0, 2.1, 0 }, "blue")
	k.cyl(3.25, 0.42, { 0, 1.85, 0 }, "3A2A22")
	k.box({ 0.8, 0.6, 0.25 }, { 0, 1.85, -1.6 }, "gold")
	k.mirror(function(s)
		k.horn({ s * 1.4, 2.9, -0.2 }, { s * 1.7, 1.8, -1 }, 1, 0.8, "2465D6", { n = 2 })
		k.ball(0.75, { s * 1.6, 1.6, -1.15 }, "skin", D)
	end)
	k.ball({ 2.4, 2.2, 2.2 }, { 0, 4.1, 0 }, "skin")
	k.pair("ball", { 0.5, 0.7, 0.5 }, { 1.2, 4.1, 0 }, "F2AC80", D)
	-- Barba en mechones
	k.ball({ 2.5, 2.1, 1.3 }, { 0, 3.35, -0.85 }, "white")
	k.horn({ 0, 3, -1.15 }, { 0.15, 1.5, -1.6 }, 1.5, 0.5, "F2F0EA", { n = 3 })
	k.pair("ball", { 1.2, 0.5, 0.5 }, { 0.5, 3.75, -1.45 }, "white", { rot = { 0, 0, -16 } })
	k.ball({ 0.85, 0.75, 0.8 }, { 0, 4.05, -1.45 }, "FF8E70")
	-- Gorro puntiagudo y vencido
	k.cyl(2.7, 0.45, { 0, 4.95, 0 }, "C62A2A")
	k.horn({ 0, 5, 0 }, { 0.5, 8.1, 1 }, 2.5, 0.5, "red", { n = 7, bend = { -0.2, 0.2, -0.3 }, over = 2.6 })
	k.ball(0.55, { 0.55, 8.2, 1.15 }, "white", D)
	k.eyes({ 0, 4.55, -1.05 }, 0.85, 0.98, { lid = "skin", drop = 0.35, tilt = 14 })
end

function M.Toilet(k)
	k.cyl(2.7, 0.4, { 0, 0.2, 0.1 }, "D5DAE0")
	k.cyl(2, 1.6, { 0, 1, 0.2 }, "E9EDF0")
	k.ball({ 3.7, 2.7, 4.3 }, { 0, 2.1, -0.3 }, "white")
	k.ball({ 4, 0.6, 4.6 }, { 0, 3.05, -0.3 }, "C9D2DB")
	k.ball({ 3, 0.5, 3.4 }, { 0, 3.22, -0.4 }, "4AA9E0")
	k.ball({ 2, 0.4, 2.2 }, { 0.2, 3.32, -0.5 }, "8FDBFF", D)
	k.rbox({ 4, 3, 1.5 }, { 0, 4.5, 2.1 }, "white", { r = 0.35 })
	k.rbox({ 4.4, 0.5, 1.9 }, { 0, 6.2, 2.1 }, "C9D2DB", { r = 0.35 })
	k.ball({ 0.8, 0.3, 0.8 }, { 0, 6.5, 2.1 }, "gold", D)
	k.rod({ -1.3, 5.5, 1.2 }, { -2, 5.3, 1.05 }, 0.24, "gold")
	k.ball(0.36, { -2, 5.3, 1.05 }, "gold", D)
	-- La tapa, levantada detrás
	k.ball({ 3.5, 3.6, 0.45 }, { 0, 4.9, 1.2 }, "DDE4EA", { rot = { -6, 0, 0 } })
	-- Rollo de papel que se escapa
	k.cyl(0.9, 0.8, { 2.3, 5.1, 1.9 }, "F7F3E8", { axis = "x", d = true })
	k.box({ 0.06, 1.7, 0.7 }, { 2.72, 4.3, 1.55 }, "F7F3E8", { rot = { 8, 0, 6 }, d = true })
	k.eyes({ 0, 5, 0.92 }, 1.35, 1.5, { lid = "C9D2DB", drop = 0.3, tilt = -10 })
	k.mouth({ 0, 2.15, -2.35 }, 1.7, { open = 0.5, tongue = true, teeth = true })
end

function M.Mailbox(k)
	k.box({ 0.85, 4, 0.85 }, { 0, 2, 0.3 }, "wood", { rot = { 0, 0, 3 } })
	k.box({ 1.1, 0.35, 1.1 }, { 0.1, 0.18, 0.3 }, "8A5733", D)
	k.plank({ 0, 2.9, 0.5 }, { 0, 3.9, 1.7 }, 0.45, 0.35, "8A5733", D)
	k.box({ 2.8, 0.3, 4.3 }, { 0, 3.85, 0 }, "8A5733")
	k.box({ 2.7, 1.5, 4 }, { 0, 4.7, 0 }, "D92F2C")
	k.cyl(2.7, 4, { 0, 5.4, 0 }, "red", { axis = "z" })
	k.cyl(2.95, 0.3, { 0, 5.4, 1.85 }, "B92222", { axis = "z", d = true })
	k.cyl(2.95, 0.3, { 0, 5.4, -1.85 }, "B92222", { axis = "z" })
	k.cyl(2.3, 0.2, { 0, 5.4, -2 }, "FF6A60", { axis = "z" })
	-- Banderita levantada
	k.rod({ 1.45, 5.2, 0.6 }, { 1.45, 7.2, 0.6 }, 0.2, "steel")
	k.box({ 0.16, 0.8, 1.3 }, { 1.47, 6.9, 0.05 }, "yellow")
	-- Cartas asomando como una lengua
	k.box({ 1.8, 0.1, 1.5 }, { 0.1, 4.35, -2.5 }, "cream", { rot = { 14, 8, 0 } })
	k.box({ 1.6, 0.1, 1.3 }, { -0.2, 4.5, -2.4 }, "FFD9DE", { rot = { 5, -14, 0 }, d = true })
	k.ball({ 0.4, 0.16, 0.4 }, { 0.1, 4.42, -2.85 }, "red", { rot = { 14, 0, 0 }, d = true })
	k.ball({ 1.3, 0.35, 0.9 }, { -0.1, 6.95, 0.6 }, "forest", D)
	k.eyes({ 0, 5.75, -2.15 }, 1.1, 1.15, { odd = 0.9 })
end

function M.Cart(k)
	k.mirror(function(s)
		for _, z in { 1.7, -1.6 } do
			k.rod({ s * 1.2, 0.5, z }, { s * 1.2, 1.3, z }, 0.22, "dark", D)
			k.wheel({ s * 1.2, 0.5, z }, 0.95, 0.45, "steel", {})
		end
	end)
	k.rod({ 1.3, 1.3, 2.2 }, { 1.3, 1.3, -2.1 }, 0.28, "grey")
	k.rod({ -1.3, 1.3, 2.2 }, { -1.3, 1.3, -2.1 }, 0.28, "grey")
	k.box({ 2.6, 0.16, 3.6 }, { 0, 1.4, 0 }, "7B8494")
	-- Cesta: borde grueso y varillas
	k.box({ 3, 0.2, 4.4 }, { 0, 2.5, 0 }, "AEB8C6")
	k.mirror(function(s)
		k.plank({ s * 1.95, 4.5, -2.7 }, { s * 1.95, 4.8, 2.6 }, 0.3, 0.3, "E3E9F0")
		k.plank({ s * 1.75, 3.55, -2.5 }, { s * 1.75, 3.6, 2.5 }, 0.14, 0.14, "steel", D)
		for i = 0, 4 do
			k.plank({ s * 1.5, 2.5, -2.1 + i * 1.05 }, { s * 1.93, 4.6, -2.4 + i * 1.2 }, 0.16, 0.16, "steel")
		end
	end)
	k.box({ 4, 0.3, 0.3 }, { 0, 4.5, -2.7 }, "E3E9F0")
	k.box({ 3.2, 1.7, 0.2 }, { 0, 3.5, -2.5 }, "AEB8C6", { rot = { 7, 0, 0 } })
	k.box({ 3.5, 2.2, 0.2 }, { 0, 3.6, 2.5 }, "AEB8C6")
	k.rod({ 2, 5.3, 3.1 }, { -2, 5.3, 3.1 }, 0.42, "red")
	-- La compra
	k.ball({ 2, 1.9, 2.3 }, { -0.7, 3.5, -0.9 }, "2F8F45")
	k.ball({ 2.05, 0.5, 2.35 }, { -0.7, 3.6, -0.9 }, "7CCB4F", D)
	k.box({ 1.2, 2.6, 0.8 }, { 0.8, 4.1, 0.2 }, "orange", { rot = { 0, 20, 8 } })
	k.horn({ -0.6, 3.6, 1.2 }, { -0.4, 5.9, 1.6 }, 0.8, 0.6, "D9A05B", { n = 3 })
	k.eyes({ 0, 3.8, -2.75 }, 1.3, 1.45, { odd = 1.15 })
end

---------------------------------------------------------------- Banda 2
function M.Chicken(k)
	k.mirror(function(s)
		k.rod({ s * 0.8, 1.8, 0.35 }, { s * 0.8, 0.1, 0.1 }, 0.34, "orange")
		for toe = -1, 1 do
			k.rod({ s * 0.8, 0.12, 0.1 }, { s * 0.8 + toe * 0.45, 0.1, -0.75 }, 0.22, "E06E18", { d = toe ~= 0 })
		end
		k.ball({ 0.7, 2.1, 3 }, { s * 1.95, 3, 0.5 }, "EDE4D0", { rot = { -16, 0, s * 10 } })
		k.ball({ 0.6, 1.2, 1.9 }, { s * 2.1, 2.5, 1.6 }, "D9CBB0", { rot = { -30, 0, s * 10 }, d = true })
	end)
	k.ball({ 3.9, 3.7, 4.7 }, { 0, 2.9, 0.3 }, "white")
	k.ball({ 3.2, 2.6, 2.6 }, { 0, 3.3, -1.1 }, "FBF6EA")
	k.ball({ 2.3, 3.2, 2.3 }, { 0, 4.9, -1.4 }, "white")
	-- Cola en abanico
	for i = -1, 1 do
		k.horn({ 0, 3.6, 2 }, { i * 0.9, 6 - math.abs(i) * 0.6, 3.6 }, 1.3, 0.6, i == 0 and "EDE4D0" or "D9CBB0", { n = 3, flat = 0.5 })
	end
	-- Cresta de tres picos
	for i = 0, 2 do
		k.ball({ 0.45, 1.3 - i * 0.2, 0.9 }, { 0, 6.55 - i * 0.12, -2 + i * 0.7 }, "red")
	end
	k.horn({ 0, 5, -2.4 }, { 0, 4.7, -3.6 }, 0.95, 0.3, "gold", { n = 3 })
	k.ball({ 0.6, 0.3, 0.7 }, { 0, 4.55, -2.75 }, "E06E18", D)
	k.pair("ball", { 0.45, 0.95, 0.45 }, { 0.25, 4, -2.45 }, "D92F2C", { rot = { 0, 0, 8 } })
	k.eyes({ 0, 5.55, -2.35 }, 1, 1.2, { cross = true, odd = 1.15 })
end

function M.Cow(k)
	k.mirror(function(s)
		for _, z in { 1.9, -1.6 } do
			k.cyl(1.15, 2.2, { s * 1.15, 1.6, z }, "white")
			k.cyl(1.3, 0.7, { s * 1.15, 0.35, z }, "4A3A3A")
		end
		k.horn({ s * 1.2, 6.1, -3 }, { s * 2.8, 6, -2.8 }, 1, 0.6, "black", { n = 3, flat = 0.6 })
		k.ball({ 0.7, 0.4, 0.3 }, { s * 1.95, 6, -3.12 }, "pink", D)
		k.horn({ s * 0.7, 6.6, -3 }, { s * 1.4, 8, -3.2 }, 0.65, 0.22, "E8D7B0", { n = 4, bend = { s * 0.35, 0, 0 } })
		k.ball({ 0.34, 0.45, 0.3 }, { s * 0.5, 4.95, -5.25 }, "C94C86", D)
	end)
	k.ball({ 4.5, 4.1, 6.7 }, { 0, 4, 0.2 }, "white")
	-- Manchas repartidas sin simetría
	k.ball({ 1.7, 2.6, 2.6 }, { 1.55, 4.6, 1 }, "black")
	k.ball({ 2.1, 1.3, 2.5 }, { -1, 5.45, -0.3 }, "black")
	k.ball({ 1, 1.8, 1.6 }, { -1.95, 3.6, 1.9 }, "black")
	k.ball({ 1.7, 1, 1.7 }, { 0, 2.2, 1.6 }, "pink")
	k.pair("ball", { 0.3, 0.5, 0.3 }, { 0.4, 1.75, 1.6 }, "E8659E", D)
	k.ball({ 3, 3, 2.8 }, { 0, 5.5, -3.4 }, "white")
	k.ball({ 1.3, 1.6, 1.2 }, { 0.95, 6.1, -3.95 }, "black")
	k.ball({ 2.7, 1.7, 1.5 }, { 0, 4.75, -4.55 }, "pink")
	k.ball({ 1.2, 0.4, 0.4 }, { 0, 4.3, -5.2 }, "8A2F52", { name = "Mouth" })
	-- Cencerro
	k.cyl(2.3, 0.35, { 0, 4.3, -2.7 }, "C62A2A", { axis = "z", rot = { 20, 0, 0 } })
	k.ball({ 0.9, 1, 0.8 }, { 0, 3.1, -3.2 }, "gold")
	k.limb({ { 0, 5, 3.3 }, { 0.2, 4.3, 4 }, { 0.3, 2.9, 4.1 } }, 0.3, 0.24, "white")
	k.ball({ 0.6, 1, 0.6 }, { 0.3, 2.5, 4.1 }, "black", D)
	k.eyes({ 0, 6.15, -4.5 }, 1.2, 1.4, { lid = "F2EDE4", drop = 0.34, tilt = -10 })
end

function M.Fridge(k)
	k.rbox({ 4.2, 7.6, 3.4 }, { 0, 4.1, 0 }, "8FE0BE", { r = 0.45 })
	k.box({ 3.8, 0.4, 3 }, { 0, 0.2, 0 }, "dark")
	k.rbox({ 4, 2.3, 0.5 }, { 0, 6.45, -1.8 }, "A8F0D0", { r = 0.35, axis = "z" })
	k.rbox({ 4, 4.6, 0.5 }, { 0, 2.85, -1.8 }, "A8F0D0", { r = 0.35, axis = "z" })
	k.mirror(function(s)
		if s == 1 then
			k.rod({ 1.5, 5.8, -2.4 }, { 1.5, 7, -2.4 }, 0.28, "E9EDF0")
			k.rod({ 1.5, 2.9, -2.4 }, { 1.5, 4.7, -2.4 }, 0.28, "E9EDF0")
		end
	end)
	k.rod({ 1.5, 5.9, -2.4 }, { 1.5, 5.9, -2 }, 0.2, "C3CCD9", D)
	k.rod({ 1.5, 3, -2.4 }, { 1.5, 3, -2 }, 0.2, "C3CCD9", D)
	-- Imanes y notas
	k.box({ 0.85, 0.95, 0.08 }, { -1.2, 1.7, -2.1 }, "yellow", { rot = { 0, 0, 12 } })
	k.ball({ 0.25, 0.25, 0.2 }, { -1.15, 2.1, -2.15 }, "red", D)
	k.box({ 0.7, 0.8, 0.08 }, { 0.6, 1.4, -2.1 }, "pink", { rot = { 0, 0, -9 }, d = true })
	k.ball({ 0.25, 0.25, 0.2 }, { 0.6, 1.75, -2.15 }, "blue", D)
	k.box({ 1.2, 0.35, 0.1 }, { 0, 7.35, -2.05 }, "D9E2E8", D)
	-- Hielo que rebosa
	k.horn({ -1.6, 5.25, -2 }, { -1.65, 4.3, -2.15 }, 0.45, 0.14, "ice", { n = 3, d = true })
	k.horn({ -0.9, 5.25, -2 }, { -0.9, 4.75, -2.15 }, 0.35, 0.14, "ice", { n = 2, d = true })
	k.eyes({ -0.3, 6.5, -2.15 }, 1.3, 1.45, { lid = "A8F0D0", drop = 0.4, tilt = 0 })
	k.mouth({ -0.3, 3.7, -2.05 }, 1.7, { open = 0.5, tongue = true })
end

function M.Trampoline(k)
	for i = 0, 5 do
		local a = rad(i * 60 + 30)
		k.limb({ { cos(a) * 3.3, 2.4, sin(a) * 3.3 }, { cos(a) * 3.7, 0.2, sin(a) * 3.7 } }, 0.38, 0.38, "steel")
		k.ball({ 0.75, 0.35, 0.75 }, { cos(a) * 3.7, 0.18, sin(a) * 3.7 }, "dark", D)
	end
	k.cyl(8, 0.45, { 0, 2.45, 0 }, "1F5FC9")
	k.cyl(8.3, 0.4, { 0, 2.75, 0 }, "blue")
	k.cyl(6.6, 0.2, { 0, 2.9, 0 }, "8FC0FF")
	k.cyl(6.1, 0.24, { 0, 2.95, 0 }, "23233A")
	k.cyl(2.2, 0.26, { 0, 2.98, 0 }, "3A3A5C", D)
	for i = 0, 7 do
		local a = rad(i * 45)
		k.box({ 0.7, 0.18, 0.25 }, { cos(a) * 3.25, 3, sin(a) * 3.25 }, "yellow", { rot = { 0, -i * 45, 0 }, d = true })
	end
	k.pair("ball", { 1.4, 1.2, 1.2 }, { 1, 3.1, -3.3 }, "blue")
	k.eyes({ 0, 4, -3.6 }, 1.55, 1.95, { look = { 0, 0.16 }, odd = 1.15 })
	k.mouth({ 0, 2.6, -4.1 }, 2, { open = 0.38, tongue = true, teeth = true })
end

function M.Vending(k)
	k.rbox({ 4.8, 8, 3.6 }, { 0, 4.2, 0 }, "D92F2C", { r = 0.45 })
	k.box({ 4.4, 0.4, 3.2 }, { 0, 0.2, 0 }, "dark")
	k.rbox({ 5.1, 0.8, 3.9 }, { 0, 8.4, 0 }, "white", { r = 0.45 })
	k.box({ 3.3, 3.9, 0.2 }, { -0.5, 4.4, -1.8 }, "F7F3E8")
	k.box({ 2.9, 3.5, 0.2 }, { -0.5, 4.4, -1.88 }, "1D2B57")
	local colors = { "yellow", "lime", "sky", "orange", "pink", "white" }
	for row = 0, 1 do
		k.box({ 2.8, 0.12, 0.5 }, { -0.5, 2.95 + row * 1.6, -2.05 }, "steel")
		for col = 0, 2 do
			local x, y = -1.4 + col * 0.9, 3.55 + row * 1.6
			k.cyl(0.62, 1, { x, y, -2.05 }, colors[row * 3 + col + 1])
			k.cyl(0.5, 0.12, { x, y + 0.55, -2.05 }, "E3E9F0", D)
		end
	end
	k.box({ 0.85, 1.5, 0.2 }, { 1.75, 5, -1.85 }, "lime", { mat = "Neon" })
	k.box({ 0.6, 0.14, 0.2 }, { 1.75, 3.8, -1.88 }, "black", D)
	k.cyl(0.3, 0.2, { 1.75, 3.3, -1.88 }, "gold", { axis = "z", d = true })
	k.box({ 3.4, 1.1, 0.3 }, { -0.3, 1.4, -1.8 }, "8E1B1B")
	k.box({ 2.8, 0.7, 0.3 }, { -0.3, 1.4, -1.88 }, "black", { name = "Mouth" })
	k.cyl(0.6, 1.1, { 0.2, 1.3, -2 }, "sky", { axis = "x", rot = { 0, 12, 0 }, d = true })
	k.eyes({ -0.3, 7.1, -1.95 }, 1.4, 1.65, { lid = "D92F2C", drop = 0.3, tilt = 12 })
end

function M.Bathtub(k)
	k.mirror(function(s)
		for _, z in { 2.1, -2.1 } do
			k.horn({ s * 1.3, 1.3, z }, { s * 1.7, 0.35, z * 1.1 }, 0.8, 0.7, "gold", { n = 2 })
			k.ball({ 1, 0.5, 1.1 }, { s * 1.7, 0.25, z * 1.1 }, "E09A10", D)
		end
	end)
	k.ball({ 4.7, 3.7, 7.2 }, { 0, 2.3, 0 }, "white")
	k.ball({ 4.2, 1.6, 6.4 }, { 0, 1.4, 0 }, "E1E6EC")
	k.ball({ 5.2, 0.9, 7.8 }, { 0, 3.6, 0 }, "FF8FC4")
	k.ball({ 4.3, 0.8, 6.8 }, { 0, 3.85, 0 }, "5CC6FF")
	for i, b in { { 0.9, 1, 1.9 }, { -0.8, 1.7, 1.6 }, { -1, -0.6, 1.4 }, { 0.5, 2.4, 1.3 }, { 1.2, -0.4, 1.1 }, { 0.1, 0.4, 1.3 } } do
		k.ball(b[3], { b[1], 4.25, b[2] }, i % 2 == 0 and "ice" or "white", { d = i > 3 })
	end
	-- Un patito, por supuesto
	k.ball({ 1, 0.8, 1.2 }, { -0.6, 4.6, 0.5 }, "yellow", D)
	k.ball(0.7, { -0.6, 5.2, 0.2 }, "yellow", D)
	k.ball({ 0.4, 0.18, 0.35 }, { -0.6, 5.1, -0.2 }, "orange", D)
	k.limb({ { 0, 3.7, 3.7 }, { 0, 5.4, 3.7 }, { 0, 5.7, 3 }, { 0, 5.2, 2.6 } }, 0.55, 0.5, "gold")
	k.pair("ball", { 0.7, 0.35, 0.7 }, { 0.8, 4.3, 3.7 }, "gold", D)
	k.eyes({ 0, 3.6, -3.85 }, 1.45, 1.6, { odd = 1.1 })
	k.mouth({ 0, 2, -3.5 }, 1.7, { open = 0.4, tongue = true })
end

---------------------------------------------------------------- Banda 3
function M.Piano(k)
	k.box({ 7, 5.2, 2.2 }, { 0, 3.4, 0.7 }, "7A4A28")
	k.pair("box", { 0.5, 5.4, 2.5 }, { 3.5, 3.4, 0.7 }, "5F371C")
	k.rbox({ 7.7, 0.5, 2.9 }, { 0, 6.3, 0.6 }, "9A6238", { r = 0.35 })
	k.rbox({ 7.4, 0.7, 2.2 }, { 0, 2.8, -1.4 }, "9A6238", { r = 0.35 })
	k.box({ 6.5, 0.4, 1.4 }, { 0, 3.25, -1.6 }, "FBF6EA")
	for i = 0, 6 do
		k.box({ 0.05, 0.42, 1.42 }, { -2.8 + i * 0.93, 3.26, -1.6 }, "B8AE98", D)
	end
	for _, x in { -2.35, -1.4, 0, 0.95, 1.9 } do
		k.box({ 0.42, 0.35, 0.85 }, { x, 3.5, -1.3 }, "black")
	end
	k.pair("box", { 0.5, 0.8, 1.8 }, { 3.35, 3.4, -1.5 }, "7A4A28")
	k.mirror(function(s)
		k.horn({ s * 3, 2.5, -2 }, { s * 3.1, 0.2, -2.1 }, 0.95, 0.5, "7A4A28", { n = 4, bend = { 0, 0, -0.25 } })
		-- Candelabros
		k.rod({ s * 2.9, 5, -0.5 }, { s * 2.9, 5, -1.2 }, 0.2, "gold", D)
		k.cyl(0.35, 0.9, { s * 2.9, 5.5, -1.2 }, "cream", D)
		k.ball({ 0.3, 0.5, 0.3 }, { s * 2.9, 6.2, -1.2 }, "FFB347", { mat = "Neon", d = true })
	end)
	k.box({ 1.6, 1.2, 0.1 }, { 0, 6.9, -0.5 }, "cream", { rot = { -14, 0, 4 }, d = true })
	k.pair("ball", { 0.35, 0.2, 0.9 }, { 0.35, 0.3, -0.8 }, "gold", D)
	k.eyes({ 0, 5.1, -0.5 }, 1.6, 1.95, { lid = "7A4A28", drop = 0.35, tilt = -12 })
	k.mouth({ 0, 1.6, -0.45 }, 2.6, { open = 0.4 })
end

function M.Outhouse(k)
	k.box({ 5, 0.45, 4.8 }, { 0, 0.22, 0 }, "6B4426")
	k.box({ 4.4, 7.4, 4.2 }, { 0, 4, 0 }, "A06A38", { mat = "WoodPlanks" })
	k.pair("box", { 0.45, 7.6, 0.45 }, { 2.15, 4, -2.05 }, "7A4C28")
	k.pair("box", { 0.45, 7.6, 0.45 }, { 2.15, 4, 2.05 }, "7A4C28", D)
	-- Tablones del portón, uno torcido
	for i = -1, 1 do
		k.box({ 1, 6, 0.3 }, { i * 1.05, 3.6, -2.2 }, i == 0 and "D9A668" or "C9965A", { rot = { 0, 0, i == 1 and 2 or 0 } })
	end
	k.box({ 3.3, 0.45, 0.2 }, { 0, 1.6, -2.42 }, "7A4C28")
	k.box({ 3.3, 0.45, 0.2 }, { 0, 6.3, -2.42 }, "7A4C28")
	-- La media luna de siempre
	k.cyl(0.9, 0.1, { 0, 7.25, -2.18 }, "2B1A10", { axis = "z", d = true })
	k.cyl(0.8, 0.12, { 0.22, 7.35, -2.19 }, "A06A38", { axis = "z", d = true })
	-- Tejado a dos aguas, con una esquina levantada
	k.box({ 3.7, 0.45, 5.8 }, { 1.55, 8.6, 0 }, "2C6B3E", { rot = { 0, 0, -28 } })
	k.box({ 3.7, 0.45, 5.8 }, { -1.55, 8.6, 0 }, "2F7D47", { rot = { 3, 0, 28 } })
	k.wedge({ 4.1, 1.05, 2.1 }, { 0, 8.15, -1.05 }, "A06A38", { rot = { 0, 0, 0 }, d = true })
	k.rod({ 0, 9.45, -2.9 }, { 0, 9.45, 2.9 }, 0.45, "235734", D)
	k.ball(0.55, { 1.15, 3.2, -2.55 }, "gold")
	for i, p in { { 1.4, 10.2, 0.6, 1 }, { 2.1, 11.1, 0.3, 0.75 }, { 1.3, 11.8, 0.8, 0.5 } } do
		k.ball(p[4], { p[1], p[2], p[3] }, "lime", { tr = 0.2 + i * 0.08, d = i > 1 })
	end
	k.eyes({ 0, 5.3, -2.5 }, 1.4, 1.5, { lid = "C9965A", drop = 0.45, tilt = -14 })
	k.mouth({ 0, 3.6, -2.45 }, 1.3, { open = 0.75 })
end

function M.HotDog(k)
	k.ball({ 3.8, 2.4, 8.8 }, { 0, 1.4, 0 }, "C98744")
	k.mirror(function(s)
		k.ball({ 1.9, 3, 8.8 }, { s * 1.55, 2.2, 0 }, "DDA05A", { rot = { 0, 0, -s * 8 } })
		k.ball({ 0.8, 2, 7.6 }, { s * 1.05, 2.9, 0 }, "F7D9A0")
		-- Bracitos de salchicha
		k.limb({ { s * 1.9, 2.7, -2.6 }, { s * 3, 2.2, -3 }, { s * 3.2, 3.1, -3.5 } }, 0.42, 0.36, "B93A20")
		k.ball(0.75, { s * 3.2, 3.3, -3.6 }, "white", D)
	end)
	k.horn({ 0, 3, -4.6 }, { 0, 3, 4.6 }, 2.2, 2.2, "D9482B", { n = 5, bend = { 0, 0.25, 0 } })
	-- Mostaza en zigzag, de una pieza
	for i = 0, 7 do
		local s = i % 2 == 0 and 1 or -1
		k.rod({ s * 0.65, 4.2, -2.9 + i * 0.75 }, { -s * 0.65, 4.2, -2.15 + i * 0.75 }, 0.36, "yellow", { d = i % 2 == 1 and i > 4 })
	end
	k.ball({ 0.9, 0.5, 0.8 }, { -1, 3.6, 3 }, "7CCB4F", D)
	k.ball({ 0.8, 0.5, 0.9 }, { 1, 3.6, 1.2 }, "7CCB4F", D)
	k.eyes({ 0, 3.75, -4.6 }, 1.25, 1.3, { odd = 1.12 })
	k.mouth({ 0, 2.6, -4.95 }, 1.3, { open = 0.55, tongue = true, teeth = true })
end

function M.Tractor(k)
	k.mirror(function(s)
		k.wheel({ s * 2.4, 2.5, 2 }, 5, 1.5, "yellow", { hub = "gold" })
		k.wheel({ s * 2.1, 1.4, -2.9 }, 2.8, 1.1, "yellow", { hub = "gold" })
		-- Tacos de la rueda grande
		for i = 0, 3 do
			local a = rad(i * 60)
			k.box({ 1.55, 0.35, 0.7 }, { s * 2.4, 2.5 + sin(a) * 2.45, 2 + cos(a) * 2.45 }, "1E1E28", { rot = { 90 - i * 60, 0, 0 }, d = true })
		end
		-- Guardabarros
		k.box({ 1.7, 0.35, 2.6 }, { s * 2.3, 5.3, 1.9 }, "2C8A47")
		k.box({ 1.7, 0.35, 1.5 }, { s * 2.3, 4.85, 0.1 }, "2C8A47", { rot = { -42, 0, 0 } })
		k.rod({ s * 1.4, 4, 3 }, { s * 1.4, 7.4, 3 }, 0.28, "dark")
		k.rod({ s * 1.4, 4, 0.4 }, { s * 1.4, 7.4, 0.6 }, 0.28, "dark")
		k.ball({ 0.7, 0.7, 0.4 }, { s * 1.2, 2.7, -4.3 }, "FFE9A8", D)
	end)
	k.rbox({ 2.9, 2.2, 5 }, { 0, 3.4, -1.7 }, "green", { r = 0.6, axis = "z" })
	k.box({ 3, 0.35, 5.1 }, { 0, 2.6, -1.7 }, "yellow")
	k.box({ 3.2, 1.6, 2.8 }, { 0, 3, 2 }, "2C8A47")
	k.box({ 1.7, 1.7, 0.5 }, { 0, 4.7, 2.7 }, "3A2A22")
	k.cyl(1.3, 0.2, { 0, 4.9, 0.4 }, "black", { axis = "z", rot = { 40, 0, 0 }, d = true })
	k.rbox({ 3.6, 0.45, 3.6 }, { 0, 7.6, 1.8 }, "yellow", { r = 0.5 })
	k.rod({ 0.8, 4.2, -1.3 }, { 0.8, 6.4, -1.3 }, 0.5, "dark")
	k.ball({ 0.7, 0.35, 0.7 }, { 0.8, 6.5, -1.3 }, "444B5C", D)
	k.ball(0.9, { 0.9, 7.2, -1.1 }, "B9BEC8", { tr = 0.35, d = true })
	for i = 0, 2 do
		k.box({ 2, 0.16, 0.1 }, { 0, 1.95 + i * 0.3, -4.25 }, "dark", D)
	end
	k.eyes({ 0, 4.1, -4.25 }, 1.35, 1.5, { lid = "green", drop = 0.35, tilt = 14 })
	k.mouth({ 0, 2.75, -4.25 }, 1.6, { open = 0.35, teeth = true })
end

function M.PhoneBooth(k)
	k.rbox({ 4.8, 0.7, 4.8 }, { 0, 0.35, 0 }, "9E1D1D", { r = 0.4 })
	k.box({ 3.7, 7.6, 3.7 }, { 0, 4.6, 0 }, "ice", { tr = 0.5 })
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			k.box({ 0.6, 8, 0.6 }, { sx * 1.95, 4.6, sz * 1.95 }, "red")
		end
	end
	for _, y in { 3, 5.6 } do
		k.box({ 3.6, 0.25, 0.25 }, { 0, y, -2 }, "red")
		k.pair("box", { 0.25, 0.25, 3.6 }, { 2, y, 0 }, "red", D)
	end
	k.rbox({ 4.8, 1.1, 4.8 }, { 0, 8.8, 0 }, "D92F2C", { r = 0.4 })
	k.box({ 3.4, 0.7, 0.15 }, { 0, 8.8, -2.45 }, "cream")
	k.box({ 4.5, 0.4, 4.5 }, { 0, 9.5, 0 }, "9E1D1D")
	k.ball({ 4.4, 2, 4.4 }, { 0, 9.7, 0 }, "red")
	k.ball({ 0.7, 0.5, 0.7 }, { 0, 10.75, 0 }, "gold", D)
	-- El teléfono, descolgado
	k.box({ 1.5, 2, 0.8 }, { 0, 5, 1.2 }, "black")
	k.limb({ { 0.7, 4.6, 1 }, { 1.1, 3.2, 0.6 }, { 0.8, 2.4, 0 } }, 0.14, 0.14, "dark", D)
	k.horn({ 0.4, 2.2, -0.1 }, { 1.2, 2.2, -0.1 }, 0.45, 0.45, "black", { n = 2, d = true })
	k.eyes({ 0, 7.1, -2.1 }, 1.5, 1.75, { lid = "red", drop = 0.25, tilt = -10, odd = 0.88 })
	k.mouth({ 0, 4.3, -2.05 }, 1.6, { open = 0.65, tongue = true })
end

function M.Sofa(k)
	k.rbox({ 8, 1.6, 3.8 }, { 0, 1.5, 0 }, "6A38C9", { r = 0.35, axis = "x" })
	k.rbox({ 8, 4.2, 1.6 }, { 0, 4, 1.6 }, "purple", { r = 0.75, axis = "x" })
	k.mirror(function(s)
		k.cyl(2, 4.2, { s * 4, 3.2, -0.1 }, "8245E6", { axis = "z" })
		k.box({ 1.5, 2.6, 4 }, { s * 4, 1.8, 0 }, "7A3FDB")
		k.cyl(1.2, 0.1, { s * 4, 3.2, -2.2 }, "A87BFF", { axis = "z", d = true })
		k.ball({ 3.8, 1.4, 3.4 }, { s * 1.8, 2.6, -0.3 }, "A87BFF")
		k.ball({ 3.2, 0.6, 2.8 }, { s * 1.8, 3.05, -0.4 }, "BC97FF", D)
		k.horn({ s * 3.7, 0.7, -1.6 }, { s * 3.8, 0.1, -1.7 }, 0.7, 0.45, "8A5733", { n = 2, d = true })
		for _, x in { 1.2, 2.6 } do
			k.ball(0.28, { s * x, 5.2, 0.8 }, "gold", D)
		end
	end)
	k.ball({ 2, 2, 1 }, { 2.7, 3.9, 0.3 }, "yellow", { rot = { -15, 0, 20 } })
	k.ball({ 0.35, 0.35, 0.3 }, { 2.7, 3.9, -0.2 }, "orange", D)
	k.ball({ 1.5, 0.3, 0.9 }, { -2.6, 3.4, -0.9 }, "FF8FC4", { rot = { 0, 24, 8 }, d = true })
	k.eyes({ 0, 4.6, 0.75 }, 1.6, 1.95, { lid = "purple", drop = 0.5, tilt = -4 })
	k.mouth({ 0, 1.55, -1.95 }, 3, { open = 0.32, tongue = true, teeth = true })
end

---------------------------------------------------------------- Banda 4
local function wheels(k, x, z, d, w, rim)
	k.mirror(function(s)
		for _, at in { z, -z } do
			k.wheel({ s * x, d / 2, at }, d, w, rim or "steel")
		end
	end)
end

function M.IceCreamTruck(k)
	wheels(k, 2.3, 3.2, 2.2, 0.9, "pink")
	k.rbox({ 5, 5.4, 7.6 }, { 0, 4.1, 1.2 }, "FFF3DC", { r = 0.6, axis = "z" })
	k.rbox({ 5, 2.6, 3 }, { 0, 2.7, -3.8 }, "FF79B8", { r = 0.6, axis = "x" })
	k.box({ 4.5, 1.9, 0.3 }, { 0, 5.2, -2.65 }, "8FDBFF")
	k.box({ 5.1, 0.8, 7.7 }, { 0, 2.2, 1.2 }, "FF79B8")
	k.box({ 5.12, 0.25, 7.7 }, { 0, 2.8, 1.2 }, "white", D)
	-- Ventanilla con toldo a rayas
	k.mirror(function(s)
		k.box({ 0.2, 2, 3.4 }, { s * 2.5, 4.8, 1.4 }, "5A2A44")
		k.box({ 0.7, 0.2, 3.8 }, { s * 2.8, 3.8, 1.4 }, "white", D)
		for i = 0, 4 do
			k.box({ 1.5, 0.25, 0.8 }, { s * 3.1, 6.2, -0.2 + i * 0.8 }, i % 2 == 0 and "E83E9C" or "white", { rot = { 0, 0, -s * 20 }, d = i % 2 == 1 })
		end
		k.ball({ 0.7, 0.7, 0.3 }, { s * 1.9, 2.4, -5.35 }, "FFF0B0", D)
	end)
	k.horn({ 0, 6.6, 0.8 }, { 0, 9.2, 0.8 }, 0.9, 2.7, "D9A668", { n = 4, over = 1.6 })
	k.ball({ 3, 2.6, 3 }, { 0, 9.8, 0.8 }, "FF8FC4")
	k.ball({ 3.3, 0.8, 3.3 }, { 0, 9.1, 0.8 }, "FF79B8")
	k.horn({ 1.2, 9.2, -0.1 }, { 1.3, 8, -0.3 }, 0.8, 0.5, "FF8FC4", { n = 2, d = true })
	k.ball({ 2.1, 1.9, 2.1 }, { 0, 11.3, 0.8 }, "white")
	k.ball(0.85, { 0, 12.5, 0.8 }, "red")
	k.rod({ 0, 12.8, 0.8 }, { 0.3, 13.4, 0.9 }, 0.1, "forest", D)
	k.eyes({ 0, 3.4, -5.3 }, 1.5, 2.2, { lid = "FF79B8", drop = 0.25, tilt = -8 })
	k.mouth({ 0, 1.95, -5.3 }, 2, { open = 0.4, tongue = true })
end

function M.Bus(k)
	wheels(k, 2.6, 4.2, 2.6, 1, "E3E9F0")
	k.rbox({ 5.6, 4.6, 12.8 }, { 0, 4.3, 0.8 }, "FFC21F", { r = 0.7, axis = "z" })
	k.box({ 4.2, 0.5, 11.8 }, { 0, 6.8, 0.8 }, "FFE07A")
	k.rbox({ 5.2, 2.4, 2.6 }, { 0, 2.9, -6.6 }, "FFB000", { r = 0.7, axis = "x" })
	k.box({ 4.7, 1.8, 0.3 }, { 0, 5.4, -5.55 }, "26407F")
	k.box({ 0.2, 1.8, 0.35 }, { 0, 5.4, -5.58 }, "FFC21F", D)
	k.box({ 5.7, 0.35, 12.9 }, { 0, 3.6, 0.8 }, "black")
	k.box({ 5.7, 0.2, 12.9 }, { 0, 2.6, 0.8 }, "black", D)
	k.mirror(function(s)
		for i = 0, 4 do
			k.box({ 0.2, 1.5, 1.5 }, { s * 2.78, 5.2, -3.4 + i * 2.05 }, "3C5CA8")
		end
		k.cyl(0.8, 0.4, { s * 1.8, 6.6, -5.55 }, "red", { axis = "z", mat = "Neon" })
		k.limb({ { s * 2.6, 4.4, -6.2 }, { s * 3.4, 4.9, -6.8 } }, 0.16, 0.16, "dark", D)
		k.ball({ 0.5, 0.9, 0.2 }, { s * 3.4, 5, -6.9 }, "dark", D)
	end)
	-- La señal de STOP
	k.cyl(1.4, 0.15, { -3.1, 4.2, -2.6 }, "red", { axis = "z", d = true })
	k.cyl(0.75, 5.8, { 0, 1.6, -7.9 }, "2A2A35", { axis = "x" })
	k.eyes({ 0, 3.7, -7.7 }, 1.75, 2.6, { lid = "FFB000", drop = 0.35, tilt = -10 })
	k.mouth({ 0, 2.3, -7.9 }, 1.9, { open = 0.35 })
end

function M.Shark(k)
	k.ball({ 5, 5, 12 }, { 0, 4, 0 }, "3F78BD")
	k.ball({ 4.5, 3.7, 10.6 }, { 0, 3.2, -0.3 }, "F4F8FB")
	k.ball({ 3, 1.6, 7 }, { 0, 5.8, 0.6 }, "5B95D9", D)
	k.horn({ 0, 5.8, 0 }, { 0, 9.6, 2.6 }, 2.9, 0.9, "3F78BD", { n = 4, flat = 0.3, bend = { 0, 0, -0.5 } })
	k.mirror(function(s)
		k.horn({ s * 1.9, 3, -1.2 }, { s * 5.4, 1.4, 1.2 }, 1.9, 0.8, "3466A6", { n = 4, flat = 1, bend = { 0, 0.5, -0.3 } })
		for i = 0, 2 do
			k.box({ 0.12, 1.3, 0.2 }, { s * 2.35, 4.1, -2 + i * 0.6 }, "2B568F", { rot = { -14, 0, s * 8 }, d = true })
		end
	end)
	k.horn({ 0, 4.2, 4.6 }, { 0, 4.8, 7.6 }, 2.6, 1.3, "3F78BD", { n = 3 })
	k.horn({ 0, 4.8, 7.2 }, { 0, 8.6, 9.4 }, 1.6, 0.6, "3F78BD", { n = 4, flat = 0.35 })
	k.horn({ 0, 4.6, 7.2 }, { 0, 2.2, 8.8 }, 1.4, 0.5, "3466A6", { n = 3, flat = 0.35 })
	-- Boca abierta con dientes desiguales
	k.ball({ 3.6, 2, 2.4 }, { 0, 2.9, -4.8 }, "7A1830", { name = "Mouth" })
	k.ball({ 2, 0.8, 1.6 }, { 0, 2.45, -5.1 }, "FF6B7F", { name = "Tongue" })
	for i = -2, 2 do
		local z = -5.75 + i * i * 0.16
		k.ball({ 0.42, 0.95 - math.abs(i) * 0.08, 0.32 }, { i * 0.62, 3.6, z }, "white", { name = "Tooth" })
		if i ~= 0 then
			k.ball({ 0.36, 0.7, 0.3 }, { i * 0.5, 2.15, z + 0.12 }, "white", { name = "Tooth" })
		end
	end
	k.eyes({ 0, 5.1, -4.75 }, 1.5, 2.5, { lid = "3F78BD", drop = 0.38, tilt = 18 })
end

function M.PoliceCar(k)
	wheels(k, 2.5, 3.1, 2.3, 0.95)
	k.rbox({ 5.4, 1.9, 10.2 }, { 0, 2.3, 0 }, "20202C", { r = 0.7, axis = "x" })
	k.box({ 5.5, 1.5, 3.8 }, { 0, 2.35, 0.2 }, "F4F6F8")
	k.rbox({ 4.6, 2, 5 }, { 0, 4, 0.5 }, "6FCBFF", { r = 0.9, axis = "x" })
	k.box({ 4.7, 0.35, 3.2 }, { 0, 5, 0.5 }, "F4F6F8")
	k.mirror(function(s)
		k.box({ 0.25, 1.8, 0.35 }, { s * 2.25, 4, 0.4 }, "F4F6F8")
		k.ball({ 0.2, 1.2, 1.2 }, { s * 2.78, 2.5, 0.2 }, "gold")
		k.ball({ 0.22, 0.6, 0.6 }, { s * 2.82, 2.5, 0.2 }, "FFE07A", D)
		k.ball({ 0.8, 0.55, 0.3 }, { s * 2, 2, 5.05 }, "red", { mat = "Neon", d = true })
	end)
	k.box({ 3.4, 0.3, 1.1 }, { 0, 5.35, 0.4 }, "steel", D)
	k.cyl(0.95, 1.5, { 0.9, 5.85, 0.4 }, "red", { mat = "Neon", axis = "x" })
	k.cyl(0.95, 1.5, { -0.9, 5.85, 0.4 }, "blue", { mat = "Neon", axis = "x" })
	k.cyl(0.75, 5.7, { 0, 1.5, -5.1 }, "steel", { axis = "x" })
	k.pair("box", { 0.3, 1.5, 0.3 }, { 1.2, 1.8, -5.45 }, "dark", D)
	k.eyes({ 0, 3.15, -4.7 }, 1.55, 2.4, { lid = "20202C", drop = 0.42, tilt = 16 })
	k.mouth({ 0, 2.1, -5.15 }, 1.7, { open = 0.3, teeth = true })
end

function M.Balloon(k)
	-- Gajos de color: elipsoides estrechos girados
	k.ball({ 8, 9, 8 }, { 0, 9.6, 0 }, "D92F2C")
	for i = 0, 3 do
		k.ball({ 8.3, 9.1, 3 }, { 0, 9.6, 0 }, i % 2 == 0 and "yellow" or "red", { rot = { 0, i * 45 + 22, 0 } })
	end
	k.cyl(4.1, 0.6, { 0, 5.7, 0 }, "orange")
	k.cyl(3.4, 0.8, { 0, 5.2, 0 }, "E06E18")
	k.ball({ 1, 1.5, 1 }, { 0, 4.2, 0 }, "FF7A1F", { mat = "Neon", d = true })
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			k.rod({ sx * 1.2, 2.3, sz * 1.2 }, { sx * 1.5, 5.2, sz * 1.5 }, 0.16, "8A5733")
			k.ball({ 0.8, 1, 0.8 }, { sx * 1.6, 1.4, sz * 1.6 }, "B08A5A", D)
		end
	end
	k.rbox({ 2.9, 2, 2.9 }, { 0, 1.2, 0 }, "D9A668", { r = 0.5 })
	k.box({ 2.95, 0.2, 2.95 }, { 0, 0.9, 0 }, "B9783F", D)
	k.rbox({ 3.3, 0.4, 3.3 }, { 0, 2.3, 0 }, "8A5733", { r = 0.55 })
	k.eyes({ 0, 10.6, -3.95 }, 2.1, 2.5, { lid = "red", drop = 0.25, tilt = -12 })
	k.mouth({ 0, 8.2, -4 }, 2.5, { open = 0.55, tongue = true, teeth = true })
end

function M.Helicopter(k)
	k.ball({ 5, 5, 7 }, { 0, 4.2, -0.6 }, "8CD92E")
	k.ball({ 4.6, 2.6, 6.4 }, { 0, 3, -0.6 }, "5FAF22")
	k.ball({ 4.4, 3.8, 3.8 }, { 0, 4.9, -2.7 }, "ice", { tr = 0.25 })
	k.horn({ 0, 4.8, 2 }, { 0, 5.6, 8.4 }, 2.6, 0.9, "8CD92E", { n = 5 })
	k.horn({ 0, 5.4, 7.4 }, { 0, 8, 9 }, 1.4, 0.7, "2C8A47", { n = 3, flat = 0.35 })
	k.cyl(0.4, 0.5, { 0.55, 6, 8.2 }, "dark", { axis = "x" })
	for i = 0, 1 do
		k.ball({ 0.12, 3, 0.45 }, { 0.75, 6, 8.2 }, "steel", { rot = { 35 + i * 90, 0, 0 }, d = i == 1 })
	end
	k.cyl(1.8, 0.7, { 0, 6.9, -0.4 }, "5FAF22")
	k.cyl(0.5, 1.5, { 0, 7.4, -0.4 }, "dark")
	for i = 0, 2 do
		k.at({ 0, 8.1, -0.4 }, { 0, i * 120 + 20, 0 }, function()
			k.ball({ 1.1, 0.18, 7.2 }, { 0, 0, 3.5 }, "3A4152", { rot = { 2, 0, 6 } })
			k.ball({ 0.8, 0.2, 1 }, { 0, 0, 6.6 }, "yellow", { d = true })
		end)
	end
	k.ball({ 1, 0.5, 1 }, { 0, 8.2, -0.4 }, "red")
	k.mirror(function(s)
		k.limb({ { s * 2, 0.6, -4.2 }, { s * 2, 0.35, -3.2 }, { s * 2, 0.35, 2.6 } }, 0.38, 0.38, "dark")
		k.rod({ s * 1.5, 2.3, -1.6 }, { s * 2, 0.4, -1.8 }, 0.26, "dark")
		k.rod({ s * 1.5, 2.3, 1 }, { s * 2, 0.4, 1.2 }, 0.26, "dark")
		k.cyl(1.4, 0.1, { s * 2.45, 4.4, 0.6 }, "white", { axis = "x", d = true })
		k.box({ 0.12, 0.9, 0.28 }, { s * 2.5, 4.4, 0.6 }, "red", { d = true })
		k.box({ 0.12, 0.28, 0.9 }, { s * 2.5, 4.4, 0.6 }, "red", { d = true })
	end)
	k.eyes({ 0, 5.3, -4.4 }, 1.6, 1.8, { odd = 1.12, lid = "8CD92E", drop = 0.15 })
	k.mouth({ 0, 3.2, -3.95 }, 2, { open = 0.42, tongue = true, teeth = true })
end

---------------------------------------------------------------- Banda 5
function M.Rex(k)
	k.mirror(function(s)
		k.ball({ 2.5, 4.2, 3.4 }, { s * 1.9, 3.4, 1.2 }, "2F9E4A")
		k.horn({ s * 2, 2.6, 1.8 }, { s * 2, 0.5, 0.6 }, 1.7, 1.7, "2F9E4A", { n = 1, over = 1.4 })
		k.ball({ 2, 1.1, 3 }, { s * 2, 0.55, 0 }, "2C8A47")
		for t = -1, 1 do
			k.horn({ s * 2 + t * 0.6, 0.45, -1.2 }, { s * 2 + t * 0.7, 0.15, -1.9 }, 0.5, 0.2, "cream", { n = 2, d = t ~= 0 })
		end
		-- Bracitos ridículos
		k.limb({ { s * 1.7, 7, -2.2 }, { s * 2.4, 6.1, -3 }, { s * 1.9, 6, -3.9 } }, 0.75, 0.6, "2F9E4A")
		k.ball({ 0.3, 0.2, 0.5 }, { s * 1.85, 6, -4.3 }, "cream", D)
	end)
	k.ball({ 5.6, 6.4, 7 }, { 0, 5.6, 0.6 }, "3FBF5A")
	k.ball({ 4.3, 5.2, 5 }, { 0, 5.2, -0.9 }, "C8EE8A")
	for i = 0, 2 do
		k.ball({ 3.2 - i * 0.2, 0.3, 1 }, { 0, 6.6 - i * 1.1, -3.15 + math.abs(i - 1) * 0.1 }, "A9D96A", D)
	end
	k.horn({ 0, 5, 3 }, { 0, 3.4, 11.5 }, 4, 0.8, "3FBF5A", { n = 6, bend = { 0, -1, 0 } })
	k.horn({ 0, 7, -0.6 }, { 0, 9.8, -1.8 }, 3.6, 3.4, "3FBF5A", { n = 2 })
	k.ball({ 4.4, 3.4, 4.6 }, { 0, 10.8, -2.2 }, "3FBF5A")
	k.ball({ 3.7, 2.3, 4.4 }, { 0, 10.4, -4.4 }, "4FD06C")
	k.ball({ 3.5, 1.4, 4.8 }, { 0, 8.7, -3.7 }, "2C8A47", { rot = { 8, 0, 0 } })
	k.ball({ 3, 1, 4 }, { 0, 9.25, -4 }, "7A1830", { name = "Mouth" })
	k.pair("ball", { 0.35, 0.3, 0.3 }, { 0.6, 11.1, -6.3 }, "2C8A47", D)
	for i = -2, 2 do
		local z = -6.1 + i * i * 0.24
		k.ball({ 0.4, 0.85, 0.35 }, { i * 0.62, 9.5, z }, "white", { name = "Tooth" })
	end
	k.pair("ball", { 0.35, 0.75, 0.4 }, { 1.65, 9.5, -4.2 }, "white", { name = "Tooth" })
	-- Púas de la nuca a la cola
	for i = 0, 5 do
		local t = i / 5
		local y, z = 12.6 - t * 7 - sin(t * 3.1) * 0.2, -0.9 + t * 8
		k.horn({ 0, y - 0.7, z - 0.4 }, { 0, y + 0.9 - t * 0.5, z + 0.5 }, 1.3 - t * 0.5, 0.4, "orange", { n = 2, flat = 0.45, d = i == 5 })
	end
	k.eyes({ 0, 12.1, -4.1 }, 1.7, 2.3, { lid = "3FBF5A", drop = 0.35, tilt = 15 })
end

function M.PirateShip(k)
	k.ball({ 6, 6.4, 15 }, { 0, 3.2, 0 }, "9A6238")
	k.ball({ 5.6, 4, 14 }, { 0, 2, 0 }, "7A4A28")
	k.box({ 5.5, 1.2, 11.5 }, { 0, 5.3, 0 }, "6B4426")
	k.mirror(function(s)
		k.plank({ s * 2.9, 6.1, -5.6 }, { s * 2.9, 6.1, 3.4 }, 0.35, 0.5, "D9A668")
		k.plank({ s * 2.95, 4.6, -5 }, { s * 2.95, 4.6, 5 }, 0.2, 0.3, "gold", D)
		for i = 0, 2 do
			k.cyl(1.2, 0.3, { s * 2.95, 3.7, -2.6 + i * 2.6 }, "gold", { axis = "x", d = true })
			k.cyl(0.8, 1, { s * 3.1, 3.7, -2.6 + i * 2.6 }, "black", { axis = "x" })
		end
		k.box({ 0.2, 0.9, 1 }, { s * 1.6, 7.3, 7 }, "FFD98A", { mat = "Neon", d = true })
	end)
	-- Castillo de popa
	k.rbox({ 5.8, 2.8, 3.6 }, { 0, 7, 5 }, "9A6238", { r = 0.4 })
	k.box({ 6.2, 0.4, 4 }, { 0, 8.6, 5 }, "gold")
	k.rod({ 0, 5.4, -0.6 }, { 0, 17, -0.6 }, 0.75, "7A4A28")
	k.rod({ -4.2, 14.8, -0.7 }, { 4.2, 14.8, -0.7 }, 0.4, "7A4A28")
	k.rod({ -3.8, 9.2, -0.9 }, { 3.8, 9.2, -0.9 }, 0.35, "7A4A28", D)
	-- Vela hinchada: tres paños
	for i, y in { 14.1, 13, 11.9, 10.8, 9.7 } do
		local out = ({ 1.2, 1.85, 2.1, 1.85, 1.2 })[i]
		k.box({ 8.4 - i * 0.12, 1.25, 0.35 }, { 0, y, -out }, i % 2 == 0 and "D93A34" or "F7ECD0", { rot = { (3 - i) * 17, 0, 0 } })
	end
	k.cyl(2, 0.9, { 0, 16.2, -0.6 }, "8A5733")
	k.box({ 2.6, 1.7, 0.15 }, { 1.6, 18, -0.6 }, "black", { rot = { 0, 10, 4 } })
	k.rod({ 0, 17, -0.6 }, { 0, 18.9, -0.6 }, 0.25, "7A4A28")
	k.ball({ 0.8, 0.8, 0.2 }, { 1.6, 18.1, -0.72 }, "white", D)
	k.rod({ 0, 5.6, -6 }, { 0, 7.8, -10 }, 0.55, "gold")
	k.rod({ 0, 16.6, -0.6 }, { 0, 7.7, -9.6 }, 0.1, "cream", D)
	k.eyes({ 0, 4.9, -6.9 }, 2, 2.4, { lid = "9A6238", drop = 0.38, tilt = 16, odd = 1.1 })
	k.mouth({ 0, 2.7, -7.25 }, 2.3, { open = 0.45, tongue = true, teeth = true })
end

function M.Rocket(k)
	k.cyl(4.6, 7, { 0, 6.8, 0 }, "F4F6F8")
	k.ball({ 4.6, 4, 4.6 }, { 0, 3.6, 0 }, "D5DAE0")
	k.ball({ 4.62, 3, 4.62 }, { 0, 10.2, 0 }, "F4F6F8")
	k.cyl(4.72, 0.7, { 0, 10, 0 }, "D92F2C")
	k.horn({ 0, 10.6, 0 }, { 0, 15.6, 0 }, 4.3, 1, "red", { n = 6, over = 2.7 })
	k.ball(0.8, { 0, 16, 0 }, "yellow", D)
	k.cyl(4.75, 0.7, { 0, 4.2, 0 }, "red")
	k.cyl(2.8, 1.2, { 0, 2, 0 }, "444B5C")
	k.cyl(3.3, 0.4, { 0, 1.4, 0 }, "2A2A35")
	k.horn({ 0, 1.3, 0 }, { 0.1, -1.6, 0 }, 2.7, 0.6, "orange", { n = 3, mat = "Neon" })
	k.horn({ 0, 1.3, 0 }, { 0, -0.6, 0 }, 1.7, 0.6, "yellow", { n = 2, mat = "Neon", d = true })
	for i = 0, 3 do
		k.at({ 0, 0, 0 }, { 0, i * 90 + 45, 0 }, function()
			k.horn({ 0, 4.6, 2 }, { 0, 0.6, 4.3 }, 2.2, 1.1, "red", { n = 4, flat = 0.28, bend = { 0, 0.6, 0.6 } })
			k.ball({ 0.5, 0.7, 0.7 }, { 0, 0.5, 4.3 }, "yellow", D)
		end)
	end
	-- Ojo de buey con remaches
	k.cyl(3.2, 0.5, { 0, 8.2, -2.05 }, "steel", { axis = "z" })
	k.cyl(2.6, 0.6, { 0, 8.2, -2.1 }, "2B4C8C", { axis = "z" })
	for i = 0, 5 do
		local a = rad(i * 60)
		k.ball(0.26, { cos(a) * 1.45, 8.2 + sin(a) * 1.45, -2.32 }, "8E97A6", D)
	end
	k.eyes({ 0, 8.3, -2.45 }, 1.2, 1.2, { odd = 1.12 })
	k.mouth({ 0, 5.7, -2.3 }, 1.7, { open = 0.5, tongue = true })
end

function M.Moai(k)
	local S = { mat = "Slate" }
	k.rbox({ 6.6, 2.6, 5.6 }, { 0, 1.3, 0.3 }, "7F888D", { r = 0.9, mat = "Slate" })
	k.rbox({ 5.6, 9.4, 4.8 }, { 0, 7, 0.2 }, "9AA3A8", { r = 1, mat = "Slate" })
	k.ball({ 5.7, 2.6, 5 }, { 0, 11.7, 0.2 }, "9AA3A8", S)
	-- Ceja como una visera
	k.rbox({ 6.1, 1.7, 2 }, { 0, 10.3, -1.9 }, "A9B2B7", { r = 0.7, axis = "x", mat = "Slate" })
	k.wedge({ 1.7, 4.4, 1.7 }, { 0, 7.7, -3 }, "B4BDC2", S)
	k.ball({ 2.3, 1.3, 1.6 }, { 0, 5.9, -3 }, "B4BDC2", S)
	k.pair("ball", { 0.5, 0.35, 0.4 }, { 0.5, 5.4, -3.45 }, "4F565A", D)
	k.ball({ 3.8, 0.9, 1.2 }, { 0, 4.4, -2.4 }, "A9B2B7", S)
	k.ball({ 3.4, 0.8, 1.2 }, { 0, 3.5, -2.35 }, "8A9398", S)
	k.box({ 3.2, 0.16, 0.5 }, { 0, 3.95, -2.8 }, "3A4044", { name = "Mouth" })
	k.ball({ 4.4, 1.3, 1.4 }, { 0, 2.6, -2.1 }, "9AA3A8", { mat = "Slate" })
	k.pair("ball", { 0.9, 4.8, 1.9 }, { 2.95, 7.4, 0.4 }, "8A9398", S)
	-- Musgo, grietas y un pájaro que ha hecho casa
	k.ball({ 3.8, 1.1, 3.4 }, { 1, 12.6, 0.4 }, "4E9A3A")
	k.ball({ 1.6, 1.8, 0.8 }, { 2.3, 11.4, -1.9 }, "5FB548", D)
	k.ball({ 1.4, 0.6, 1.2 }, { -2.6, 2.8, -1.8 }, "4E9A3A", D)
	k.plank({ -1.6, 12, -2.15 }, { -2.1, 9.2, -2.35 }, 0.14, 0.12, "4F565A", D)
	k.plank({ -2.1, 9.2, -2.35 }, { -1.5, 8, -2.3 }, 0.12, 0.12, "4F565A", D)
	k.ball({ 1.7, 0.7, 1.7 }, { -1, 13, 0.4 }, "8A5733", D)
	k.ball(0.8, { -1, 13.5, 0.4 }, "yellow", D)
	k.ball({ 0.2, 0.2, 0.4 }, { -1, 13.5, -0.05 }, "orange", D)
	k.eyes({ 0, 8.7, -2.35 }, 1.6, 3.1, { look = { 0, -0.05 }, lid = "8A9398", drop = 0.55 })
end

function M.Submarine(k)
	k.ball({ 6, 6, 13.5 }, { 0, 4, 0 }, "FF9A2A")
	k.ball({ 5.6, 3.6, 12.6 }, { 0, 2.7, 0 }, "E0701A")
	k.cyl(6.15, 0.7, { 0, 4, 1.6 }, "yellow", { axis = "z" })
	k.cyl(5.7, 0.5, { 0, 4, -2.7 }, "yellow", { axis = "z", d = true })
	for i = 0, 5 do
		local a = rad(i * 60 + 30)
		k.ball(0.35, { cos(a) * 3.05, 4 + sin(a) * 3.05, 1.6 }, "E09A10", D)
	end
	k.rbox({ 2.8, 2.6, 4 }, { 0, 7.5, 0 }, "yellow", { r = 1.2 })
	k.box({ 2.4, 0.3, 3.6 }, { 0, 8.85, 0 }, "E09A10", D)
	k.limb({ { 0.4, 8.6, 0 }, { 0.4, 11.4, 0 }, { 0.4, 11.4, -1.2 } }, 0.55, 0.55, "steel")
	k.cyl(0.8, 0.2, { 0.4, 11.4, -1.25 }, "8FDBFF", { axis = "z" })
	k.mirror(function(s)
		for _, z in { -1.8, 3.6 } do
			local x = z < 0 and 2.75 or 2.4
			k.cyl(1.9, 0.5, { s * x, 4.6, z }, "steel", { axis = "x" })
			k.cyl(1.4, 0.6, { s * x, 4.6, z }, "8FDBFF", { axis = "x" })
		end
		k.horn({ s * 0.8, 4, 5.4 }, { s * 3.4, 4, 7 }, 1.8, 1, "yellow", { n = 3, flat = 0.3 })
	end)
	k.horn({ 0, 4.6, 5.4 }, { 0, 7.4, 7 }, 1.8, 1, "yellow", { n = 3, flat = 0.3 })
	k.horn({ 0, 3.4, 5.4 }, { 0, 1, 6.8 }, 1.6, 0.9, "E09A10", { n = 2, flat = 0.3, d = true })
	k.cyl(0.8, 1, { 0, 4, 7 }, "dark", { axis = "z" })
	for i = 0, 2 do
		k.ball({ 0.8, 2.2, 0.25 }, { sin(rad(i * 120)) * 1.1, 4 + cos(rad(i * 120)) * 1.1, 7.5 }, "gold", { rot = { 0, 24, -i * 120 } })
	end
	k.eyes({ 0, 5.3, -6 }, 2.2, 2.6, { odd = 1.1 })
	k.mouth({ 0, 2.9, -6.45 }, 2.4, { open = 0.42, tongue = true, teeth = true })
end

function M.FerrisWheel(k)
	k.rbox({ 9.4, 0.7, 4 }, { 0, 0.35, 0.6 }, "26407F", { r = 0.5 })
	for i = -3, 3 do
		k.ball(0.45, { i * 1.3, 0.75, -1.25 }, i % 2 == 0 and "FFE07A" or "pink", { mat = "Neon", d = true })
	end
	k.mirror(function(s)
		k.rod({ s * 4, 0.5, 1.4 }, { 0, 8.8, 1.2 }, 0.75, "F4F6F8")
		k.rod({ s * 2.4, 3.8, 1.35 }, { 0, 3.8, 1.35 }, 0.4, "D5DAE0", D)
	end)
	k.cyl(3.4, 1.1, { 0, 8.6, 0 }, "C22A7E", { axis = "z" })
	k.cyl(2.9, 1.5, { 0, 8.6, 0 }, "magenta", { axis = "z" })
	for i = 0, 3 do
		k.box({ 11.6, 0.4, 0.4 }, { 0, 8.6, 0.2 }, "yellow", { rot = { 0, 0, i * 45 } })
	end
	local colors = { "red", "sky", "lime", "orange", "purple", "pink", "teal", "yellow" }
	for i = 0, 7 do
		local a, b = rad(i * 45), rad(i * 45 + 45)
		local p = { cos(a) * 5.8, 8.6 + sin(a) * 5.8, 0.2 }
		k.rod(p, { cos(b) * 5.8, 8.6 + sin(b) * 5.8, 0.2 }, 0.42, "F4F6F8")
		-- Cabina: cestillo colgando y techo redondo
		k.ball({ 2, 1.5, 1.8 }, { p[1], p[2] - 1.3, 0 }, colors[i + 1])
		k.ball({ 2.1, 0.7, 1.9 }, { p[1], p[2] - 0.15, 0 }, "F7ECD0", { d = i % 2 == 1 })
	end
	k.eyes({ 0, 9.1, -0.95 }, 1.45, 1.45, { lid = "magenta", drop = 0.25, tilt = -8 })
	k.mouth({ 0, 7.75, -0.85 }, 1.3, { open = 0.5, tongue = true })
end

---------------------------------------------------------------- Banda 6
function M.UFO(k)
	k.ball({ 13.4, 2.8, 13.4 }, { 0, 3.4, 0 }, "AEB8C6")
	k.ball({ 13.9, 0.9, 13.9 }, { 0, 3.4, 0 }, "8F56F0")
	k.ball({ 9.6, 2.6, 9.6 }, { 0, 4.1, 0 }, "D9E0EA")
	k.cyl(6, 0.6, { 0, 1.95, 0 }, "5A3AA8")
	k.cyl(4.6, 0.8, { 0, 1.7, 0 }, "lime", { mat = "Neon" })
	for i = 0, 2 do
		local a = rad(i * 120 + 30)
		k.limb({ { cos(a) * 3.8, 2.2, sin(a) * 3.8 }, { cos(a) * 4.6, 0.3, sin(a) * 4.6 } }, 0.4, 0.4, "8E97A6")
		k.ball({ 1.2, 0.5, 1.2 }, { cos(a) * 4.6, 0.25, sin(a) * 4.6 }, "5E6675", D)
	end
	k.cyl(7.3, 0.5, { 0, 5, 0 }, "8F56F0")
	k.ball({ 7, 6.8, 7 }, { 0, 5.2, 0 }, "ice", { tr = 0.55 })
	-- El piloto
	k.ball({ 2.6, 2.4, 2.2 }, { 0, 5, 0 }, "5FAF22")
	k.ball({ 3.7, 3, 3.2 }, { 0, 6.6, 0 }, "lime")
	k.mirror(function(s)
		k.limb({ { s * 0.7, 7.7, 0 }, { s * 1, 8.6, 0.1 }, { s * 1.5, 9.1, 0 } }, 0.2, 0.18, "8CD92E")
		k.ball(0.6, { s * 1.5, 9.2, 0 }, "yellow", { mat = "Neon" })
	end)
	for i = 0, 9 do
		local a = rad(i * 36)
		k.ball({ 1, 0.8, 1 }, { cos(a) * 5.7, 3.95, sin(a) * 5.7 }, i % 2 == 0 and "yellow" or "pink", { mat = "Neon", d = i % 2 == 1 })
	end
	k.eyes({ 0, 6.9, -1.5 }, 1.6, 1.7, { odd = 1.1 })
	k.mouth({ 0, 5.55, -1.45 }, 1.2, { open = 0.5, tongue = true })
end

function M.Moon(k)
	k.ball(12, { 0, 6, 0 }, "F4EBC8")
	-- Cráteres: borde claro y fondo hundido
	for i, c in { { 24, 40, 3.4 }, { -20, -46, 2.6 }, { 10, 88, 3.6 }, { 26, -92, 3 }, { -34, 60, 2.2 }, { -8, 150, 4 }, { 38, 190, 3 } } do
		k.at({ 0, 6, 0 }, { c[1], c[2], 0 }, function()
			k.ball({ c[3], c[3], 0.7 }, { 0, 0, -5.85 }, "FFF8E0", { d = i > 4 })
			k.ball({ c[3] * 0.74, c[3] * 0.74, 0.75 }, { 0, 0, -5.9 }, "D3C595", { d = i > 5 })
		end)
	end
	-- Gorro de dormir con borlón
	k.at({ 1.2, 11.4, 0.4 }, { 0, 0, -14 }, function()
		k.cyl(6.2, 1.2, { 0, 0.2, 0 }, "F4F6F8")
		k.horn({ 0, 0.6, 0 }, { 4.6, 3.6, 0.4 }, 5.2, 1.1, "2F7DF6", { n = 7, bend = { -1.2, 2, 0 }, over = 2.6 })
		k.ball({ 5.3, 0.6, 5.3 }, { 0, 1.5, 0 }, "8FC0FF", D)
		k.ball(1.6, { 5, 3, 0.4 }, "F4F6F8")
	end)
	k.cheeks({ 0, 5, -5.2 }, 1.8, 6, "FFB3A7")
	k.eyes({ 0, 7.2, -5.75 }, 2.2, 2.7, { lid = "F4EBC8", drop = 0.62, tilt = -6 })
	k.mouth({ 0, 4.4, -5.75 }, 2, { open = 0.6, tongue = true })
end

function M.Castle(k)
	k.box({ 9, 6, 7 }, { 0, 3, 0.5 }, "B9A7E8", { mat = "Brick" })
	k.box({ 9.3, 0.5, 7.3 }, { 0, 6, 0.5 }, "9C88D6")
	for i = 0, 3 do
		k.box({ 1.3, 1.1, 1 }, { -3 + i * 2, 6.7, -2.6 }, "CBBDF2", { d = i % 3 == 0 })
	end
	-- Torre con tejado de aguja
	local function tower(x, y, z, d, h, roof)
		k.cyl(d, h, { x, y + h / 2, z }, "CBBDF2")
		k.cyl(d * 1.18, 0.8, { x, y + h, z }, "9C88D6")
		k.cyl(d * 1.35, 0.35, { x, y + h + 0.5, z }, "C22A7E")
		k.horn({ x, y + h + 0.5, z }, { x, y + h + d * 1.6, z }, d * 1.2, 0.35, roof, { n = 5, over = 2.7 })
		k.ball(0.5, { x, y + h + d * 1.65, z }, "gold", D)
		k.ball({ d * 0.28, d * 0.45, 0.3 }, { x, y + h * 0.72, z - d * 0.47 }, "FFD98A", { mat = "Neon" })
	end
	tower(4.6, 0, -2.6, 3.6, 8.6, "magenta")
	tower(-4.6, 0, -2.6, 3.6, 7.6, "8F56F0")
	tower(0.4, 5, 1.6, 4.4, 8, "magenta")
	k.rod({ 0.4, 19.6, 1.6 }, { 0.4, 21.6, 1.6 }, 0.2, "gold", D)
	k.box({ 2, 1.1, 0.12 }, { 1.4, 21, 1.6 }, "yellow", { rot = { 0, 0, -6 }, d = true })
	-- Puente levadizo: la lengua
	k.box({ 3.6, 2.4, 0.4 }, { 0, 1.2, -3.05 }, "9C88D6")
	k.cyl(3.6, 0.4, { 0, 2.3, -3.05 }, "9C88D6", { axis = "z" })
	k.box({ 2.8, 2.2, 0.6 }, { 0, 1.1, -3.08 }, "2B1A3A", { name = "Mouth" })
	k.cyl(2.8, 0.6, { 0, 2.2, -3.08 }, "2B1A3A", { axis = "z", name = "Mouth" })
	for i = -1, 1 do
		k.box({ 0.18, 2.9, 0.2 }, { i * 0.8, 2, -3.4 }, "dark", D)
	end
	k.box({ 2.6, 0.3, 3 }, { 0, 0.25, -4.8 }, "8A5733", { mat = "WoodPlanks" })
	k.ball({ 1.4, 2.4, 0.7 }, { 3.2, 1.2, -3.2 }, "3FAE55", D)
	k.ball({ 1.2, 1.5, 0.7 }, { -2.9, 0.8, -3.2 }, "54C467", D)
	k.eyes({ 0, 4.9, -3.15 }, 1.8, 2.7, { lid = "9C88D6", drop = 0.3, tilt = -10 })
end

function M.Throne(k)
	local G = { refl = 0.15 }
	k.cyl(9, 1, { 0, 0.5, 0 }, "7A3FDB")
	k.cyl(9.2, 0.25, { 0, 0.95, 0 }, "gold")
	k.cyl(7.6, 1, { 0, 1.5, 0 }, "C22A7E")
	k.cyl(7.8, 0.25, { 0, 1.95, 0 }, "gold", D)
	k.cyl(4.4, 0.5, { 0, 2.3, 0.4 }, "E09A10", G)
	k.cyl(3.4, 1.8, { 0, 3.2, 0.4 }, "gold", G)
	k.ball({ 5.7, 4, 6.8 }, { 0, 5, -0.4 }, "gold", G)
	k.ball({ 6.3, 0.9, 7.4 }, { 0, 6.4, -0.4 }, "FFE07A", G)
	k.ball({ 4.6, 0.8, 5.4 }, { 0, 6.65, -0.5 }, "4AA9E0")
	k.ball({ 3, 0.6, 3.6 }, { 0.3, 6.85, -0.6 }, "8FDBFF", D)
	k.rbox({ 6.2, 5.2, 2 }, { 0, 9, 3.2 }, "gold", { r = 0.7, axis = "z", refl = 0.15 })
	k.rbox({ 4.8, 3.8, 0.3 }, { 0, 9, 2.15 }, "C62A2A", { r = 0.6, axis = "z" })
	k.box({ 6.8, 0.7, 2.6 }, { 0, 11.7, 3.2 }, "FFE07A", G)
	-- Corona
	k.cyl(4.6, 1, { 0, 12.6, 3.2 }, "gold", G)
	k.cyl(4.7, 0.3, { 0, 12.3, 3.2 }, "C62A2A", D)
	for i = 0, 5 do
		local a = rad(i * 60 + 30)
		local x, z = cos(a) * 2, 3.2 + sin(a) * 2
		k.horn({ x, 12.8, z }, { x * 1.12, 14.6, z }, 1.1, 0.35, "gold", { n = 2, refl = 0.15 })
		k.ball(0.5, { x * 1.12, 14.8, z }, i % 2 == 0 and "red" or "sky", { mat = "Neon", d = i > 2 })
	end
	k.mirror(function(s)
		k.horn({ s * 3.2, 6.6, 3 }, { s * 3.5, 7.6, -0.4 }, 1.1, 0.9, "gold", { n = 3, bend = { s * 0.4, 0.8, 0 } })
		k.ball(1.1, { s * 3.5, 7.7, -0.5 }, "FFE07A", D)
	end)
	k.eyes({ 0, 9.6, 1.85 }, 2.1, 2.45, { lid = "gold", drop = 0.45, tilt = 0 })
	k.mouth({ 0, 4.9, -3.7 }, 2.6, { open = 0.48, tongue = true, teeth = true })
end

function M.Volcano(k)
	-- Ladera continua: muchos anillos finos con borde irregular
	for i = 0, 8 do
		local w = 13.4 - i * 1.05 - math.min(i, 3) * 0.4
		k.cyl(w, 1.25, { sin(i * 2.1) * 0.12, 0.6 + i * 1.02, cos(i * 1.7) * 0.12 }, i % 3 == 0 and "5E4039" or (i % 3 == 1 and "6B4A44" or "7A564E"), { mat = "Slate" })
	end
	for i = 0, 4 do
		local a = rad(i * 72 + 50)
		k.ball({ 2.6, 1.8, 2.2 }, { cos(a) * 5.8, 0.8, sin(a) * 5.8 }, "4F3530", { rot = { 0, i * 40, 0 }, mat = "Slate", d = i > 2 })
	end
	k.cyl(4.9, 0.7, { 0, 9.6, 0 }, "4F3530", { mat = "Slate" })
	k.cyl(4.1, 0.8, { 0, 9.7, 0 }, "FF7A1F", { mat = "Neon" })
	k.ball({ 3.2, 1.6, 3.2 }, { 0, 10.1, 0 }, "FFC23A", { mat = "Neon" })
	-- Coladas que bajan
	k.horn({ 1.5, 9.8, -1.6 }, { 3.6, 3.6, -5 }, 1.5, 1.2, "FF5A1F", { n = 5, mat = "Neon", bend = { 0.2, 0.3, 0 } })
	k.horn({ -1.8, 9.8, -1 }, { -4.6, 5.4, -3 }, 1.3, 1, "FF7A1F", { n = 4, mat = "Neon", bend = { 0, 0.3, 0 } })
	k.horn({ 0.5, 9.8, 1.8 }, { 1.4, 3.6, 5.6 }, 1.4, 1.1, "FF5A1F", { n = 4, mat = "Neon", d = true })
	for i, p in { { 1.4, 12.2, 0.4, 1.5 }, { -1.5, 13.2, -0.3, 1.1 }, { 0.3, 14.3, 0.6, 0.8 }, { -0.4, 11.8, -0.8, 1 } } do
		k.ball(p[4], { p[1], p[2], p[3] }, i % 2 == 0 and "FF7A1F" or "yellow", { mat = "Neon", d = i > 2 })
	end
	k.ball({ 2.6, 2, 2.4 }, { 1.4, 15.6, 0.5 }, "8E97A6", { tr = 0.35, d = true })
	k.ball({ 1.9, 1.5, 1.8 }, { 0, 16.6, 0.2 }, "B9BEC8", { tr = 0.45, d = true })
	k.eyes({ 0, 6.4, -4 }, 2.2, 2.5, { lid = "5E4039", drop = 0.42, tilt = 20 })
	k.mouth({ 0, 3.6, -5.2 }, 3, { open = 0.45, color = "FF5A1F" })
	k.pair("ball", { 0.45, 0.8, 0.4 }, { 0.6, 4, -5.6 }, "FFF3DC", { name = "Tooth" })
end

-- El secreto: un bebé tornado con pajarita. Es la mascota del juego.
function M.TornadoJr(k)
	local tones = { "8FB9D9", "A9CFEA", "9CC6E4", "BFE0F5", "A9CFEA", "D2ECFB", "9CC6E4", "BFE0F5", "A9CFEA" }
	for i = 1, 9 do
		local t = (i - 1) / 8
		local w = 1.5 + t ^ 1.15 * 9
		k.ball({ w, 1.65, w }, { sin(i * 0.8) * 0.5, 0.6 + t * 8, cos(i * 0.8) * 0.35 }, tones[i], { rot = { sin(i) * 5, 0, cos(i) * 5 } })
	end
	k.ball({ 8.6, 1.1, 8.6 }, { 0.3, 9.3, 0 }, "E6F5FF")
	k.ball({ 5.4, 0.8, 5.4 }, { 0.3, 9.6, 0 }, "7FAECF")
	-- Remolino en la frente
	k.horn({ 0.3, 9.6, -2.6 }, { 1.8, 11.8, -2.2 }, 1.7, 0.5, "D2ECFB", { n = 5, bend = { -1, 0.6, 0 } })
	-- Bracitos de viento
	k.mirror(function(s)
		k.horn({ s * 2.9, 5, -0.8 }, { s * 5.6, 6.6 + s * 0.8, -1.8 }, 1.4, 0.6, "BFE0F5", { n = 4, bend = { 0, -0.9, 0 } })
		-- Pajarita
		k.ball({ 2, 1.4, 0.8 }, { s * 1.05, 3.3, -2.2 }, "red", { rot = { 0, 0, s * 14 } })
		k.ball({ 1.2, 0.5, 0.5 }, { s * 1.1, 3.3, -2.5 }, "C62A2A", { rot = { 0, 0, s * 14 }, d = true })
	end)
	k.ball(0.85, { 0, 3.3, -2.5 }, "FF7A70")
	-- Lo que ha ido robando
	k.box({ 1, 1, 1 }, { 3.6, 3.9, 2.4 }, "B9783F", { rot = { 20, 30, 10 }, d = true })
	k.ball(0.9, { -4.8, 6.2, 1.6 }, "lime", D)
	k.ball({ 1, 0.8, 1.2 }, { 4.9, 8.3, 1 }, "yellow", D)
	k.ball(0.7, { 4.9, 8.9, 0.6 }, "yellow", D)
	k.cheeks({ 0, 5.7, -3.4 }, 1.4, 4.8, "FFA7B8")
	k.eyes({ 0, 7.1, -4.3 }, 2.35, 2.7, { odd = 1.08,  })
	k.mouth({ 0, 5.1, -3.7 }, 2, { open = 0.65, tongue = true, teeth = true })
end

return M
