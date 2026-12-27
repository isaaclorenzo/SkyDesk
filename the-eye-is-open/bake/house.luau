--!nocheck
-- El desván de la casa abandonada, por dentro: ocho camas, ocho muebles que registrar, la ventana redonda y la escalera.
-- Está bajo tierra, justo debajo de la casa que se ve en el campo (Layout.House).
-- Nombres que usa el cliente: LidN (lo que se abre), SheetN (dibujo de la pared), Quilt, Lamp, Window, Pupil, Crack.
local roblox = require("@lune/roblox")
local Instance, Enum, UDim2 = roblox.Instance, roblox.Enum, roblox.UDim2
local cos, sin = math.cos, math.sin
local HOLE = "17121A"
local INK = "2B211C"

-- Lo que dibujó cada niño, a trazos: { x1, y1, x2, y2, grosor } o { "o", x, y, ancho, alto, color }.
local ART = {
	-- El espantapájaros de Tom
	{ { 0, -1.7, 0, 0.6, 0.16 }, { -1.5, 0.3, 1.5, 0.2, 0.16 }, { "o", 0, 1, 0.95, 0.95 }, { -0.8, 1.45, 0.8, 1.5, 0.16 }, { -0.35, 1.5, 0, 1.95, 0.14 }, { 0.35, 1.5, 0, 1.95, 0.14 }, { -1.5, 0.3, -1.8, -0.2, 0.1 }, { -1.5, 0.3, -1.3, -0.3, 0.1 }, { 1.5, 0.2, 1.8, -0.3, 0.1 }, { 1.5, 0.2, 1.3, -0.4, 0.1 } },
	-- La cabra de June, con tres patas
	{ { "o", -0.5, -0.5, 2, 1.1 }, { 0.4, -0.2, 0.9, 1.3, 0.2 }, { "o", 1.2, 1.4, 0.95, 0.6 }, { 0.9, 1.6, 0.6, 2, 0.1 }, { 1.2, 1.7, 1.2, 2, 0.1 }, { -1.1, -0.9, -1.2, -1.7, 0.14 }, { -0.4, -1, -0.4, -1.7, 0.14 }, { 0.3, -0.9, 0.5, -1.7, 0.14 }, { "o", 0.85, 0.5, 0.35, 0.35, "yellow" } },
	-- El perro de Pearl
	{ { "o", -0.2, -0.6, 2.2, 1 }, { "o", 1.1, 0.2, 1, 0.9 }, { 0.8, 0.5, 0.6, 1.2, 0.18 }, { 1.4, 0.5, 1.7, 1.1, 0.18 }, { -1.2, -0.4, -1.8, 0.6, 0.14 }, { -0.9, -1, -0.9, -1.7, 0.14 }, { -0.4, -1, -0.3, -1.7, 0.14 }, { 0.3, -1, 0.3, -1.7, 0.14 }, { 0.7, -1, 0.8, -1.7, 0.14 } },
	-- La muñeca de Sam
	{ { "o", 0, 1.1, 1.1, 1.1 }, { 0, 0.5, -0.9, -1, 0.14 }, { 0, 0.5, 0.9, -1, 0.14 }, { -0.9, -1, 0.9, -1, 0.14 }, { -0.4, 0.1, -1.4, 0.6, 0.12 }, { 0.4, 0.1, 1.4, 0.6, 0.12 }, { -0.4, -1, -0.4, -1.7, 0.12 }, { 0.4, -1, 0.4, -1.7, 0.12 }, { -0.5, 1.5, -0.9, 1.9, 0.12 }, { 0.5, 1.5, 0.9, 1.9, 0.12 } },
	-- Los juguetes de Walt: un pato, un tren y algo con dientes
	{ { "o", -1.2, -0.7, 1.1, 0.7, "yellow" }, { "o", -0.8, -0.1, 0.6, 0.6, "yellow" }, { -0.5, -0.1, -0.2, -0.15, 0.12 }, { 0.3, -1, 1.8, -1, 0.14 }, { 0.3, -1, 0.3, -0.2, 0.14 }, { 1.8, -1, 1.8, -0.2, 0.14 }, { 0.3, -0.2, 1.8, -0.2, 0.14 }, { 0.5, -0.2, 0.7, 0.2, 0.1 }, { 0.9, -0.2, 0.7, 0.2, 0.1 }, { 0.9, -0.2, 1.1, 0.2, 0.1 }, { 1.3, -0.2, 1.1, 0.2, 0.1 }, { 1.3, -0.2, 1.5, 0.2, 0.1 }, { -1.5, 1.4, 1.4, 1.3, 0.1 } },
	-- La luz de Etta
	{ { "o", 0, 0.5, 1.5, 1.7, "yellow" }, { 0, 1.4, 0, 1.9, 0.12 }, { -0.7, 1.4, 0.7, 1.4, 0.14 }, { -0.7, -0.4, 0.7, -0.4, 0.14 }, { 1.1, 0.9, 1.8, 1.3, 0.1 }, { 1.1, 0.3, 1.8, 0.2, 0.1 }, { -1.1, 0.9, -1.8, 1.3, 0.1 }, { -1.1, 0.3, -1.8, 0.2, 0.1 }, { -0.3, -0.5, -0.5, -1.7, 0.12 }, { 0.3, -0.5, 0.5, -1.7, 0.12 } },
	-- El sitio de Ada: una casa enorme, ocho puntitos y ninguna puerta
	{ { -1.6, -1.6, -1.6, 0.5, 0.14 }, { 1.6, -1.6, 1.6, 0.5, 0.14 }, { -1.6, -1.6, 1.6, -1.6, 0.14 }, { -1.8, 0.4, 0, 1.8, 0.14 }, { 1.8, 0.4, 0, 1.8, 0.14 }, { "o", -1.1, -0.2, 0.3, 0.3 }, { "o", -0.4, -0.2, 0.3, 0.3 }, { "o", 0.4, -0.2, 0.3, 0.3 }, { "o", 1.1, -0.2, 0.3, 0.3 }, { "o", -1.1, -0.9, 0.3, 0.3 }, { "o", -0.4, -0.9, 0.3, 0.3 }, { "o", 0.4, -0.9, 0.3, 0.3 }, { "o", 1.1, -0.9, 0.3, 0.3 } },
	-- La maestra de Rose
	{ { "o", 0, 1.1, 1.2, 1.2 }, { 0, 1.1, 0, 1.6, 0.1 }, { 0, 1.1, 0.35, 1.1, 0.1 }, { 0, 0.5, 0, -0.2, 0.2 }, { 0, -0.2, -1, -1.7, 0.14 }, { 0, -0.2, 1, -1.7, 0.14 }, { -1, -1.7, 1, -1.7, 0.14 }, { 0, 0.2, 1, 0.5, 0.12 }, { 1, 0.5, 1.7, 1.7, 0.12 }, { 0, 0.2, -0.9, -0.3, 0.12 } },
}

return function(Kit, Layout, map, solid, surface, textLabel)
	local inside = Kit.new("Room")
	local things = Kit.new("Nursery")
	local W, H, L = 50, 22, 100

	---------------------------------------------------------------- La habitación
	do
		local k = inside
		local wall, roof, beam = "8C8577", "7E776A", "4B3828"
		k.box({ W, 1, L }, { 0, -0.5, 0 }, "6B5A3E", solid({ name = "Floor" }))
		for x = -20, 20, 4 do
			k.box({ 0.14, 0.06, L - 2 }, { x + (x % 8 == 0 and 0.4 or 0), 0.02, 0 }, HOLE)
		end
		for i = 0, 11 do
			k.box({ 4, 0.06, 0.14 }, { -20 + (i * 12) % 40 + 2, 0.02, -44 + i * 8 }, HOLE)
		end
		for s = -1, 1, 2 do
			k.box({ 1, 11, L }, { s * 23.6, 5.5, 0 }, wall, solid({ shadow = true }))
			k.box({ 0.5, 1.4, L }, { s * 23, 0.7, 0 }, "57525E")
			k.box({ 0.5, 0.5, L }, { s * 23, 10.4, 0 }, beam)
			-- Faldón del tejado
			k.box({ 21, 1, L }, { s * 15.2, 16.4, 0 }, roof, solid({ rot = { 0, 0, s * -36 }, shadow = true }))
		end
		k.box({ 16, 1, L }, { 0, H + 0.5, 0 }, roof, solid({ shadow = true }))
		-- Cerchas
		for z = -40, 40, 20 do
			k.box({ 34, 0.9, 1 }, { 0, 15.2, z }, beam)
			for s = -1, 1, 2 do
				k.plank({ s * 22.8, 10.6, z }, { s * 7, 21.6, z }, 1, 0.9, beam)
				k.plank({ s * 9, 15.2, z }, { s * 3, 21.6, z }, 0.6, 0.6, beam)
			end
			k.rod({ 0, 15.2, z }, { 0, 21.8, z }, 0.7, beam)
		end
		-- Los dos extremos
		for s = -1, 1, 2 do
			k.box({ W, H + 3, 1 }, { 0, H / 2, s * 49.5 }, wall, solid({ shadow = true }))
			for i = -4, 4 do
				k.box({ 0.14, H, 0.1 }, { i * 5, H / 2, s * 48.95 }, "57525E")
			end
		end
		-- La ventana redonda: la que se ve encendida desde el campo
		k.cyl(12.6, 0.6, { 0, 12, -48.8 }, beam, { axis = "z" })
		k.cyl(11, 0.7, { 0, 12, -48.7 }, "FFC46B", { axis = "z", mat = "Neon", name = "Window" })
		k.ball({ 3.4, 9.6, 0.5 }, { 0, 12, -48.35 }, HOLE, { name = "Pupil" })
		k.box({ 0.5, 11, 0.5 }, { 0, 12, -48.1 }, beam)
		k.box({ 11, 0.5, 0.5 }, { 0, 12, -48.1 }, beam)
		for s = -1, 1, 2 do
			-- Cortinas que nadie ha vuelto a cerrar
			for i = 0, 2 do
				k.box({ 1.5, 15 - i, 0.5 }, { s * (7.2 + i * 1.3), 11.5 + i * 0.5, -48.3 + (i % 2) * 0.35 }, i % 2 == 0 and "9C8E72" or "8A7C62", { rot = { 0, 0, s * (2 + i) } })
			end
		end
		k.rod({ -12, 19.4, -48 }, { 12, 19.4, -48 }, 0.4, "2A2A35")
		-- La escalera: el hueco, el marco, la puerta abierta y la luz que se cuela por debajo
		k.box({ 9.4, 15.6, 0.6 }, { 0, 7.8, 49 }, beam)
		k.box({ 8, 14.4, 0.7 }, { 0, 7.2, 48.9 }, HOLE)
		k.box({ 7.6, 0.4, 0.8 }, { 0, 0.3, 48.7 }, "FFC46B", { mat = "Neon", name = "Crack" })
		k.at({ -4, 7.2, 48.2 }, { 0, 166, 0 }, function()
			k.box({ 7.8, 14.2, 0.5 }, { 3.9, 0, 0 }, "5A2E2A")
			for i = 0, 1 do
				k.box({ 5.6, 5.2, 0.2 }, { 3.9, -3.4 + i * 6.8, -0.35 }, "6E3B34")
			end
			k.ball(0.7, { 7, -0.4, -0.6 }, "gold")
		end)
		-- Lo que ha ido contando en la pared: siete, y siete, y siete
		for i = 0, 11 do
			local s = i % 2 == 0 and -1 or 1
			local x, y = s * (8.6 + (i // 2 % 3) * 4.1), 11.4 - i // 6 * 4.4
			for n = 0, 6 do
				k.box({ 0.16, 1.7 - (n % 3) * 0.12, 0.1 }, { x + n * 0.42 - 1.2, y, 48.85 }, "E9DFC6", { rot = { 0, 0, (n * 7 + i * 5) % 9 - 4 } })
			end
		end
		-- Alfombra del pasillo
		k.box({ 7.4, 0.12, 84 }, { 0, 0.08, 1 }, "4A4650")
		for i = 0, 13 do
			k.box({ 5.6, 0.14, 1.2 }, { 0, 0.1, -38 + i * 6 }, "6E655C", { rot = { 0, 0, 0 } })
		end
		-- La lámpara del techo
		k.rod({ 0, 21.8, 0 }, { 0, 17.6, 0 }, 0.2, "2A2A35")
		k.cyl(3.4, 0.4, { 0, 17.6, 0 }, "2A2A35")
		k.ball({ 2, 2.2, 2 }, { 0, 16.4, 0 }, "FFC46B", { name = "Lamp" })
		for i = 0, 3 do
			local a = i * 1.57
			k.rod({ cos(a) * 1.5, 17.5, sin(a) * 1.5 }, { cos(a) * 0.8, 15, sin(a) * 0.8 }, 0.16, "2A2A35")
		end
	end

	---------------------------------------------------------------- Las camas
	local k = things
	local NAMES = { "TOM", "JUNE", "PEARL", "SAM", "WALT", "ETTA", "ADA", "ROSE" }
	local signs = {}
	for i = 1, 8 do
		local spot = Layout.bed(i)
		local s = spot.X > 0 and 1 or -1
		-- En su marco: los pies hacia el pasillo (-Z local) y la cabecera contra la pared (+Z).
		k.at({ spot.X, 0, spot.Z }, { 0, s * 90, 0 }, function()
			local iron = "4A4640"
			k.box({ 7.4, 0.8, 12.6 }, { 0, 1.5, 0 }, "4B3828", solid())
			k.box({ 7, 1.3, 12.2 }, { 0, 2.4, 0 }, "E4D9C2", solid())
			-- La colcha: retales de amarillo. Lo amarillo es refugio.
			k.box({ 7.7, 1.1, 8 }, { 0, 2.62, -2 }, "yellow", { name = "Quilt" })
			for a = -1, 1 do
				for b = 0, 3 do
					if (a + b + i) % 2 == 0 then
						k.box({ 2.4, 0.1, 1.9 }, { a * 2.5, 3.2, -5 + b * 2 }, "D9A02E", { name = "Quilt" })
					end
				end
			end
			k.box({ 7.8, 0.3, 1.5 }, { 0, 3.15, 2.4 }, "F2E6C9")
			k.ball({ 4.8, 1.2, 2.6 }, { 0, 3.4, 4.6 }, "F2E6C9", { rot = { 6, 0, i % 3 - 1 } })
			-- Cabecera y pies de hierro
			for _, z in { 6.4, -6.4 } do
				local top = z > 0 and 6 or 4.2
				for side = -1, 1, 2 do
					k.cyl(0.6, top, { side * 3.8, top / 2, z }, iron)
					k.ball(0.95, { side * 3.8, top + 0.2, z }, "gold")
				end
				k.rod({ -3.8, top - 0.4, z }, { 3.8, top - 0.4, z }, 0.4, iron)
				for bar = -2, 2 do
					k.rod({ bar * 1.25, 2, z }, { bar * 1.25, top - 0.4, z }, 0.22, iron)
				end
			end
			k.box({ 4.4, 1.4, 0.3 }, { 0, 3.2, -6.75 }, "8A5733", { name = "Name" .. i })
			signs[i] = "Name" .. i
		end)
		-- El dibujo de cada uno, en la pared. De entrada solo está la marca de donde estuvo colgado.
		k.at({ s * 23, 7.7, spot.Z }, { 0, s * 90, 0 }, function()
			k.box({ 5.2, 4.4, 0.1 }, { 0, 0, -0.02 }, "A79F8E", { rot = { 0, 0, i % 2 == 0 and 2 or -2 } })
			k.ball(0.3, { 0, 2.3, -0.2 }, "2A2A35")
			k.at({ 0, 0, -0.25 }, { 0, 0, i % 2 == 0 and 2 or -2 }, function()
				local id = { name = "Sheet" .. i }
				k.box({ 5, 4.2, 0.08 }, { 0, 0, 0 }, "F6EFDC", id)
				for _, stroke in ART[i] do
					if stroke[1] == "o" then
						-- Un garabato redondo: el borde y, encima, el relleno.
						local color = stroke[6] or "7D6C54"
						k.ball({ stroke[4], stroke[5], 0.1 }, { stroke[2], stroke[3], -0.08 }, INK, id)
						k.ball({ stroke[4] - 0.22, stroke[5] - 0.22, 0.1 }, { stroke[2], stroke[3], -0.12 }, color, id)
					else
						k.plank({ stroke[1], stroke[2], -0.12 }, { stroke[3], stroke[4], -0.12 }, stroke[5], stroke[5] * 0.5, INK, id)
					end
				end
			end)
		end)
	end

	---------------------------------------------------------------- Los muebles
	local MAKE = {
		-- Cómoda: el cajón de arriba
		function(lid)
			k.box({ 7, 5.4, 3.6 }, { 0, 3.1, 0 }, "7A4A28", solid())
			k.box({ 7.6, 0.4, 4 }, { 0, 6, 0 }, "5F371C")
			for i = 0, 1 do
				k.box({ 6.2, 1.4, 0.2 }, { 0, 1.3 + i * 1.7, -1.85 }, "8A5733")
				k.pair("ball", 0.4, { 1.8, 1.3 + i * 1.7, -2.05 }, "gold")
			end
			k.box({ 6.2, 1.4, 1.2 }, { 0, 4.7, -1.35 }, "9A6238", lid)
			k.pair("ball", 0.4, { 1.8, 4.7, -2.05 }, "gold", lid)
			k.cyl(1.4, 0.3, { 2, 6.3, 0 }, "gold")
			k.cyl(0.6, 1.8, { 2, 7.2, 0 }, "F2E6C9")
		end,
		-- Baúl de juguetes
		function(lid)
			k.box({ 7.4, 3.2, 4 }, { 0, 1.7, 0 }, "4C7CA8", solid())
			for _, x in { -3, 0, 3 } do
				k.box({ 0.6, 3.3, 4.2 }, { x, 1.7, 0 }, "35466B")
			end
			k.box({ 7.6, 0.9, 4.2 }, { 0, 3.8, 0 }, "5B8DB8", lid)
			k.box({ 1.2, 1, 0.3 }, { 0, 3.3, -2.15 }, "gold", lid)
			k.ball(2, { -2.4, 5.2, 0.6 }, "E9C04C")
			k.box({ 1.5, 1.5, 1.5 }, { 2.2, 5, 0.6 }, "B4D3B4", { rot = { 0, 24, 0 } })
		end,
		-- Librería: un libro que sobresale
		function(lid)
			k.box({ 7, 9.4, 0.4 }, { 0, 4.7, 1.6 }, "5F371C", solid())
			k.pair("box", { 0.5, 9.4, 3.4 }, { 3.4, 4.7, 0 }, "7A4A28", solid())
			for i = 0, 4 do
				k.box({ 6.8, 0.4, 3.2 }, { 0, 0.4 + i * 2.2, 0 }, "7A4A28")
			end
			local colors = { "4A4650", "7E6299", "4C7A4A", "8A5733", "35466B", "A79F8E" }
			for shelf = 0, 3 do
				for b = 0, 7 do
					if not (shelf == 1 and b == 4) then
						local h = 1.3 + (b * 7 + shelf * 3) % 5 * 0.1
						k.box({ 0.62, h, 1.8 }, { -2.7 + b * 0.76, 0.6 + shelf * 2.2 + h / 2, 0.2 }, colors[(b * 5 + shelf) % 6 + 1], { rot = { 0, 0, b == 7 and 12 or 0 } })
					end
				end
			end
			k.box({ 0.66, 1.6, 2 }, { 0.34, 3.6, -0.5 }, "F2E6C9", lid)
		end,
		-- Armario: una puerta
		function(lid)
			k.box({ 7, 10, 3.8 }, { 0, 5.3, 0 }, "6B4426", solid())
			k.box({ 7.8, 0.7, 4.4 }, { 0, 10.6, 0 }, "4B3828")
			k.box({ 6.2, 9, 0.1 }, { 0, 5.2, -1.95 }, HOLE)
			k.box({ 3, 8.8, 0.35 }, { -1.6, 5.2, -2.1 }, "8A5733")
			k.box({ 3, 8.8, 0.35 }, { 1.6, 5.2, -2.1 }, "8A5733", lid)
			k.ball(0.45, { -0.4, 5, -2.4 }, "gold")
			k.ball(0.45, { 0.4, 5, -2.4 }, "gold", lid)
		end,
		-- Casa de muñecas: esta misma casa, con la luz del desván encendida
		function(lid)
			k.box({ 6.4, 1.8, 3.6 }, { 0, 0.9, 0 }, "5F371C", solid())
			k.box({ 5.4, 3.6, 3 }, { 0, 3.6, 0.1 }, "A79F8E", solid())
			for s = -1, 1, 2 do
				k.plank({ s * 3.2, 5, 0.1 }, { 0, 7.6, 0.1 }, 3.4, 0.35, "4A4650")
				k.box({ 1, 1.1, 0.1 }, { s * 1.6, 3.9, -1.45 }, HOLE)
			end
			k.box({ 2.6, 1.6, 2.8 }, { 0, 5.9, 0.1 }, "A79F8E")
			k.cyl(0.8, 0.2, { 0, 6, -1.4 }, "FFC46B", { axis = "z", mat = "Neon", name = "Lamp" })
			k.box({ 1, 1.9, 0.25 }, { 0, 2.8, -1.5 }, "5A2E2A", lid)
		end,
		-- Baúl de viaje
		function(lid)
			k.box({ 7.2, 3, 3.8 }, { 0, 1.6, 0 }, "8A5733", solid())
			for _, x in { -2.4, 2.4 } do
				k.box({ 0.7, 3.1, 4 }, { x, 1.6, 0 }, "4B3828")
			end
			k.cyl(3.8, 7.2, { 0, 3.1, 0 }, "9A6238", { axis = "x", name = lid.name })
			for _, x in { -2.4, 2.4 } do
				k.cyl(4, 0.7, { x, 3.1, 0 }, "4B3828", { axis = "x", name = lid.name })
			end
			k.box({ 1, 1.2, 0.4 }, { 0, 2.9, -2 }, "gold")
		end,
		-- Pupitre de Ada: el almanaque a medio escribir
		function(lid)
			k.box({ 7.6, 0.5, 4 }, { 0, 4.4, 0 }, "7A4A28", solid())
			for _, x in { -3.3, 3.3 } do
				for _, z in { -1.5, 1.5 } do
					k.box({ 0.6, 4.2, 0.6 }, { x, 2.1, z }, "5F371C")
				end
			end
			k.box({ 5, 1.3, 1 }, { 0, 3.6, -1.6 }, "9A6238", lid)
			k.ball(0.45, { 0, 3.6, -2.2 }, "gold", lid)
			for s = -1, 1, 2 do
				k.box({ 1.7, 0.2, 2.3 }, { s * 0.9, 4.8, 0 }, "F6EFDC", { rot = { 0, 0, s * 5 } })
				for i = 0, 3 do
					k.box({ 1.2, 0.05, 0.08 }, { s * 0.9, 4.95 + 0.02, -0.6 + i * 0.4 }, INK, { rot = { 0, 0, s * 5 } })
				end
			end
			k.cyl(0.9, 1, { 3, 5.1, 0.8 }, "35466B")
			k.rod({ 3, 5.4, 0.8 }, { 3.6, 7.2, 1.2 }, 0.14, "F2E6C9")
		end,
		-- Cesto de la ropa
		function(lid)
			for i = 0, 3 do
				k.cyl(4.2 + i * 0.35, 1, { 0, 0.5 + i, 0 }, i % 2 == 0 and "C79A3C" or "A87D2C", i == 1 and solid() or nil)
			end
			k.cyl(5, 0.6, { 0, 4.2, 0 }, "8A5733")
			k.ball({ 4.4, 1.6, 4.4 }, { 0, 4.5, 0 }, "F2E6C9", lid)
			k.box({ 2.6, 0.3, 1.8 }, { 1.4, 5, -1.2 }, "82B8C6", { rot = { 20, 20, -30 }, name = lid.name })
			k.limb({ { -1.6, 4.6, -1.8 }, { -2.3, 3.6, -2.6 }, { -2.2, 2.4, -2.7 } }, 0.7, 0.6, "B4D3B4")
		end,
	}
	for i, make in MAKE do
		local spot = Layout.drawer(i)
		local yaw = i > 6 and 180 or (spot.X > 0 and 90 or -90)
		k.at({ spot.X, 0, spot.Z }, { 0, yaw, 0 }, function()
			make({ name = "Lid" .. i })
		end)
	end
	-- Cosas de niños por el suelo
	local toys = { "E9C04C", "82B8C6", "B4D3B4", "8A5733" }
	for i = 0, 7 do
		local s = i % 2 == 0 and -1 or 1
		k.box({ 1, 1, 1 }, { s * (5.4 + i % 3), 0.55, -34 + i * 9.4 }, toys[i % 4 + 1], { rot = { 0, i * 37, 0 } })
	end
	k.at({ -5.8, 0, -41 }, { 0, 150, 0 }, function()
		-- Caballito balancín, mirando a la ventana
		k.ball({ 1.8, 1.9, 3.8 }, { 0, 3, 0 }, "8A5733")
		k.limb({ { 0, 3.4, -1.4 }, { 0, 5, -2.2 } }, 1.2, 1, "8A5733")
		k.ball({ 1, 1.1, 2 }, { 0, 5.3, -2.8 }, "8A5733")
		k.pair("ball", 0.3, { 0.5, 5.6, -2.8 }, HOLE)
		for i = 0, 3 do
			k.ball(0.8, { 0, 5.9 - i * 0.6, -1.9 + i * 0.35 }, "F2E6C9")
		end
		for s = -1, 1, 2 do
			k.rod({ s * 0.7, 2.6, -1.2 }, { s * 1.1, 0.7, -1.7 }, 0.45, "7A4A28")
			k.rod({ s * 0.7, 2.6, 1.2 }, { s * 1.1, 0.7, 1.7 }, 0.45, "7A4A28")
			k.limb({ { s * 1.1, 1.1, -3 }, { s * 1.1, 0.35, -1.2 }, { s * 1.1, 0.35, 1.2 }, { s * 1.1, 1.1, 3 } }, 0.4, 0.4, "5F371C")
		end
	end)

	---------------------------------------------------------------- Colocarlo bajo la casa
	local folder = Instance.new("Folder")
	folder.Name = "Inside"
	local count = 0
	for _, kit in { inside, things } do
		for _, part in kit.model:GetChildren() do
			part.CFrame = Layout.House.Inside * part.CFrame
			count += 1
		end
		kit.model.Parent = folder
	end
	for i, name in signs do
		local sign = things.model:FindFirstChild(name)
		local label = textLabel(surface(sign, Enum.NormalId.Front), "Text", NAMES[i], UDim2.fromScale(1, 1))
		if label then
			label.TextColor3 = roblox.Color3.fromHex("A79F8E") -- pintura gastada, no un letrero
		end
	end
	folder.Parent = map
	return count
end
