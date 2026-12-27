--!nocheck
-- Los dibujos de los niños: la cabra de June, el farol de Etta, el perro de Pearl, la muñeca de Sam, Miss Noon,
-- Rose y la página. Están mal proporcionados a propósito: los dibujó alguien de siete años, y luego fueron de verdad.
local cos, sin, rad = math.cos, math.sin, math.rad
local HOLE = "17121A"
local D = { d = true }

return function(Kit, finish)
	-- Rayajos sueltos alrededor del cuerpo: lo que se sale de la línea.
	local function scribble(k, c, r, n, seed, color)
		for i = 1, n do
			local a, b = seed + i * 2.4, seed * 1.7 + i * 3.1
			local p = { c[1] + cos(a) * r[1], c[2] + sin(b) * r[2], c[3] + sin(a) * r[3] }
			k.plank(p, { p[1] + sin(b * 2) * 0.9, p[2] + cos(a * 3) * 0.9, p[3] + cos(b) * 0.9 }, 0.09, 0.09, color or "2B211C", { d = i % 2 == 0 })
		end
	end

	---------------------------------------------------------------- LA CABRA DE JUNE: tres patas y el cuello de una jirafa
	do
		local k = Kit.new("Goat")
		local wool, dirt, dark = "D9CBAA", "B7A683", "3A2E24"
		k.ball({ 3.4, 3.2, 5.6 }, { 0, 6.3, 0.6 }, wool, { rot = { 6, 0, 0 } })
		k.ball({ 3, 2.6, 2.8 }, { 0, 6.9, -1.4 }, wool)
		k.ball({ 2.6, 2.4, 2.6 }, { 0, 6, 2.6 }, dirt)
		-- Lana que cuelga a jirones
		for i = 0, 8 do
			local a = i / 9 * 6.28
			k.horn({ cos(a) * 1.35, 5.6, 0.6 + sin(a) * 2.2 }, { cos(a) * 1.5, 3.7 - (i % 3) * 0.55, 0.6 + sin(a) * 2.4 }, 1.1, 0.25, i % 2 == 0 and dirt or wool, { n = 3, d = i % 3 == 0 })
		end
		k.horn({ 0, 6.8, 3.5 }, { 0.5, 7.6, 4.6 }, 0.8, 0.2, wool, { n = 3 })
		-- Tres patas, cada una de un largo. June se cansó antes de la cuarta.
		local legs = { { "LegA", -1, -1.4, 0.3 }, { "LegB", 1.1, -1.1, -0.2 }, { "LegC", 0.1, 2.6, 0 } }
		for i, leg in legs do
			k.joint(leg[1], { leg[2], 5.6, leg[3] }, function()
				local x, z = leg[2], leg[3]
				k.limb({ { x, 5.8, z }, { x * 1.25, 3.2, z + (i == 3 and 0.9 or -0.6) }, { x * 1.2, 0.7, z + leg[4] } }, 0.85, 0.5, i == 2 and "C7B890" or dirt)
				k.ball({ 0.5, 0.95, 0.75 }, { x * 1.2 - 0.24, 0.42, z + leg[4] - 0.1 }, dark)
				k.ball({ 0.5, 0.95, 0.75 }, { x * 1.2 + 0.24, 0.42, z + leg[4] - 0.1 }, dark)
			end)
		end
		k.joint("Head", { 0, 7.4, -2.2 }, function()
			-- Cuello larguísimo, y el cencerro al final
			k.limb({ { 0, 7.2, -1.9 }, { 0.25, 9.4, -3 }, { -0.1, 11.4, -3.1 }, { 0, 12.8, -3.7 } }, 1.5, 0.95, wool)
			for i = 0, 4 do
				k.horn({ 0, 8 + i * 1.05, -2.2 - i * 0.2 }, { 0, 8.3 + i * 1.05, -1.3 - i * 0.2 }, 0.6, 0.15, dark, { n = 2, d = i % 2 == 0 })
			end
			k.cyl(1.4, 0.3, { 0, 10.6, -3.05 }, "6B4A2E", { rot = { 8, 0, 0 } })
			k.at({ 0, 9.7, -3.95 }, { 10, 0, 0 }, function()
				k.cyl(1.3, 1.1, { 0, 0, 0 }, "C79A3C")
				k.cyl(1.6, 0.3, { 0, -0.55, 0 }, "A87D2C")
				k.ball(0.5, { 0, -0.75, 0 }, dark)
				k.ball(0.45, { 0, 0.65, 0 }, "A87D2C")
			end)
			k.at({ 0, 13.3, -4.1 }, { 12, 0, -5 }, function()
				-- Cara estrecha con una sonrisa demasiado humana
				k.ball({ 1.9, 2, 2.2 }, { 0, 0.2, 0.2 }, wool)
				k.horn({ 0, 0, -0.5 }, { 0, -0.9, -2.3 }, 1.7, 1.15, wool, { n = 4 })
				k.ball({ 1.2, 0.7, 0.6 }, { 0, -1, -2.6 }, "8C7355")
				k.pair("ball", { 0.2, 0.26, 0.2 }, { 0.25, -0.85, -2.88 }, HOLE)
				-- Ojos a los lados, con pupila de rendija tumbada
				k.pair("ball", { 0.55, 0.85, 0.95 }, { 0.92, 0.35, -0.5 }, "FFF4DA", { name = "Eye", rot = { 0, 14, 0 } })
				k.pair("box", { 0.3, 0.16, 0.62 }, { 1.12, 0.35, -0.55 }, HOLE, { rot = { 0, 14, 0 } })
				k.ball({ 1.5, 0.75, 0.5 }, { 0, -1.55, -2.1 }, HOLE)
				for i = -2, 2 do
					k.box({ 0.22, 0.34, 0.14 }, { i * 0.25, -1.4 - math.abs(i) * -0.05, -2.36 + math.abs(i) * 0.05 }, "F3EAD2")
					k.box({ 0.22, 0.26, 0.14 }, { i * 0.25, -1.74 - math.abs(i) * -0.07, -2.32 + math.abs(i) * 0.05 }, "E4D9C2")
				end
				k.horn({ 0, -1.9, -1.7 }, { 0.15, -3.9, -1.9 }, 0.75, 0.14, dirt, { n = 5, bend = { 0.2, 0, -0.3 } })
				for s = -1, 1, 2 do
					k.horn({ s * 0.55, 1, 0.3 }, { s * (s > 0 and 1.5 or 1.1), s > 0 and 4.4 or 3.6, 1.6 }, 0.8, 0.18, dark, { n = 6, bend = { s * 0.6, 0.2, -0.6 } })
					k.ball({ 1.7, 0.6, 0.35 }, { s * 1.6, 0.5, 0.4 }, dirt, { rot = { 0, s * 18, s * -26 } })
				end
			end)
		end)
		scribble(k, { 0, 6.3, 0.8 }, { 1.9, 1.7, 3 }, 14, 1)
		finish(k, 13, 5.4)
	end

	---------------------------------------------------------------- EL FAROL DE ETTA: un brazo que sale de la tierra
	do
		local k = Kit.new("Lantern")
		local skin, nail = "4A3D33", "D8CBB0"
		k.ball({ 4.2, 1, 4 }, { 0, 0.1, 0.8 }, "3A2E24")
		for i = 0, 6 do
			local a = i / 7 * 6.28
			k.ball({ 1.1, 0.6, 0.9 }, { cos(a) * 2, 0.2, 0.8 + sin(a) * 1.9 }, i % 2 == 0 and "4B3828" or "5A4632", D)
		end
		-- El brazo: demasiados codos
		k.limb({ { 0, 0, 1 }, { 0.7, 3, 1.5 }, { 0, 5.7, 1.2 }, { 0.3, 8.4, 0.4 }, { 0, 9.6, -1 } }, 0.95, 0.55, skin)
		k.pair("ball", { 0.4, 0.46, 0.4 }, { 0.26, 5.7, 0.72 }, HOLE, { name = "Eye" })
		for i = -1, 1 do
			local x = i * 0.42
			k.limb({ { x * 0.6, 9.6, -1 }, { x, 9.7, -1.9 }, { x * 0.9, 8.9, -2.3 } }, 0.34, 0.24, skin)
			k.ball({ 0.24, 0.42, 0.2 }, { x * 0.9, 8.7, -2.42 }, nail, D)
		end
		k.limb({ { 0.2, 9.4, -1 }, { 0.8, 8.8, -1.6 }, { 0.3, 8.7, -2.1 } }, 0.32, 0.24, skin)
		k.joint("Head", { 0, 8.9, -2.1 }, function()
			k.limb({ { -0.7, 7.6, -2.1 }, { 0, 8.8, -2.1 }, { 0.7, 7.6, -2.1 } }, 0.14, 0.14, "2A2420")
			k.cyl(1, 0.5, { 0, 7.7, -2.1 }, "3B3028")
			k.cyl(2.1, 0.25, { 0, 7.4, -2.1 }, "2A2420")
			k.cyl(1.55, 1.9, { 0, 6.35, -2.1 }, "F2B632", { name = "Lamp" })
			for i = 0, 5 do
				local a = i / 6 * 6.28
				k.cyl(0.14, 2, { cos(a) * 0.86, 6.35, -2.1 + sin(a) * 0.86 }, "2A2420")
			end
			k.cyl(2, 0.35, { 0, 5.25, -2.1 }, "2A2420")
			k.ball({ 0.4, 0.5, 0.4 }, { 0, 4.95, -2.1 }, "2A2420", D)
		end)
		scribble(k, { 0, 4.5, 1.2 }, { 0.9, 3.4, 0.7 }, 10, 4)
		finish(k, 6.4, 4.4)
	end

	---------------------------------------------------------------- EL PERRO DE PEARL: enorme, tinta casi entera y un solo ojo
	do
		local k = Kit.new("Dog")
		local ink, ink2, ink3 = "1D1815", "2A221D", "3B3028"
		k.ball({ 3.6, 3.7, 4.2 }, { 0, 5, -1.6 }, ink)
		k.ball({ 2.6, 2.8, 5 }, { 0, 4.9, 1 }, ink2, { rot = { -4, 0, 0 } })
		k.ball({ 3, 3, 3 }, { 0, 4.7, 3 }, ink)
		-- Costillas
		for i = 0, 3 do
			k.pair("ball", { 0.22, 2, 0.3 }, { 1.24 - i * 0.03, 4.9, -0.1 + i * 0.75 }, ink3, { rot = { 8, 0, 6 }, d = i == 3 })
		end
		-- Lomo erizado
		for i = 0, 10 do
			local z = -3.2 + i * 0.68
			k.horn({ sin(i * 2) * 0.3, 6.5 - math.abs(i - 3) * 0.06, z }, { sin(i * 3) * 0.6, 7.9 - i * 0.12, z + 0.9 }, 0.8, 0.12, i % 2 == 0 and ink or ink2, { n = 3, d = i % 3 == 2 })
		end
		for i, leg in { { "LegA", -1.2, -2.4 }, { "LegB", 1.2, -2.2 }, { "LegC", -1.1, 3.1 }, { "LegD", 1.1, 3.3 } } do
			k.joint(leg[1], { leg[2], 4.6, leg[3] }, function()
				local x, z, back = leg[2], leg[3], i > 2
				k.limb({ { x, 4.7, z }, { x * 1.15, 2.6, z + (back and 0.9 or -0.35) }, { x * 1.1, 0.6, z + (back and 0.1 or 0) } }, back and 1.5 or 1.2, 0.6, ink)
				k.ball({ 1.1, 0.7, 1.6 }, { x * 1.1, 0.36, z - 0.35 }, ink2)
				for t = -1, 1 do
					k.horn({ x * 1.1 + t * 0.32, 0.36, z - 1 }, { x * 1.1 + t * 0.36, 0.1, z - 1.6 }, 0.24, 0.08, "B9A988", { n = 2, d = t == 0 })
				end
			end)
		end
		k.joint("Tail", { 0, 5.6, 4.2 }, function()
			k.horn({ 0, 5.6, 4.2 }, { 0.4, 6.6, 7.6 }, 1, 0.16, ink, { n = 7, bend = { 0, -0.9, 0 } })
		end)
		k.joint("Head", { 0, 6.2, -3 }, function()
			k.limb({ { 0, 5.8, -2.6 }, { 0, 6.9, -4 } }, 2.2, 1.9, ink)
			k.at({ 0, 7.3, -4.9 }, { 6, 0, 0 }, function()
				k.ball({ 2.7, 2.4, 2.8 }, { 0, 0.1, 0 }, ink)
				k.horn({ 0, -0.2, -0.9 }, { 0, -0.75, -3.3 }, 1.6, 1.1, ink2, { n = 4 })
				k.ball({ 0.8, 0.6, 0.6 }, { 0, -0.45, -3.75 }, HOLE)
				-- Mandíbula entreabierta con dientes desiguales
				k.horn({ 0, -1.1, -0.6 }, { 0, -1.75, -2.9 }, 1.1, 0.7, ink, { n = 3 })
				for i = 0, 4 do
					for s = -1, 1, 2 do
						local z = -1.5 - i * 0.44
						k.horn({ s * (0.62 - i * 0.05), -0.75 - i * 0.05, z }, { s * (0.62 - i * 0.05), -1.25 - (i % 2) * 0.28, z - 0.05 }, 0.24, 0.06, "EDE4CF", { n = 2, d = i == 1 })
					end
				end
				-- Un solo ojo, grande, en mitad de la frente
				k.ball({ 1.35, 1.25, 0.7 }, { 0, 0.62, -1.18 }, "FFF4DA", { name = "Eye", rot = { -14, 0, 0 } })
				k.ball({ 0.3, 0.95, 0.3 }, { 0, 0.62, -1.5 }, HOLE, { name = "Pupil", rot = { -14, 0, 0 } })
				k.ball({ 1.7, 0.7, 0.9 }, { 0, 1.22, -0.95 }, ink, { rot = { -10, 0, 0 } })
				-- Una oreja tiesa y otra caída
				k.horn({ -0.85, 0.9, 0.4 }, { -1.3, 3.1, 0.7 }, 1, 0.2, ink, { n = 4 })
				k.horn({ 0.95, 0.9, 0.4 }, { 2.2, 0.3, 0.2 }, 0.9, 0.35, ink2, { n = 4, bend = { 0.2, 0.7, 0 } })
			end)
			k.cyl(2.3, 0.4, { 0, 6.1, -3.1 }, "8C7355", { rot = { 48, 0, 0 } })
			k.ball({ 0.6, 0.7, 0.24 }, { 0, 5.1, -4 }, "C79A3C")
		end)
		scribble(k, { 0, 5.2, 0.8 }, { 2, 2, 4 }, 18, 2, "17120F")
		finish(k, 7.6, 6.4)
	end

	---------------------------------------------------------------- LA MUÑECA DE SAM
	do
		local k = Kit.new("Doll")
		local cloth, dress = "E4D3AE", "6E7F8C"
		k.ball({ 1.1, 1.3, 0.8 }, { 0, 1.7, 0 }, dress)
		k.cyl(1.1, 0.5, { 0, 1.2, 0 }, dress)
		k.ball({ 1.7, 0.7, 1.3 }, { 0, 0.95, 0 }, "5F6F7C")
		k.ball({ 0.8, 0.3, 0.6 }, { 0, 2.25, -0.1 }, "F2E6C9")
		for s = -1, 1, 2 do
			k.joint(s > 0 and "ArmR" or "ArmL", { s * 0.45, 2.1, 0 }, function()
				k.limb({ { s * 0.45, 2.1, 0 }, { s * 1.1, 1.8, -0.2 }, { s * 1.5, 2.3, -0.5 } }, 0.36, 0.3, cloth)
				k.ball(0.42, { s * 1.55, 2.35, -0.55 }, cloth)
			end)
			k.limb({ { s * 0.3, 0.9, 0 }, { s * 0.36, 0.2, -0.3 } }, 0.38, 0.34, cloth)
			k.ball({ 0.44, 0.36, 0.7 }, { s * 0.36, 0.12, -0.45 }, "3B3028")
		end
		k.joint("Head", { 0, 2.4, 0 }, function()
			k.at({ 0, 3.3, 0 }, { 0, 0, 12 }, function()
				k.ball({ 1.9, 1.8, 1.7 }, { 0, 0, 0 }, cloth)
				-- Un botón y un hueco
				k.cyl(0.55, 0.14, { -0.42, 0.12, -0.82 }, "FFF4DA", { axis = "z", name = "Eye" })
				k.ball({ 0.12, 0.12, 0.1 }, { -0.5, 0.12, -0.92 }, HOLE, D)
				k.ball({ 0.12, 0.12, 0.1 }, { -0.34, 0.12, -0.92 }, HOLE, D)
				k.plank({ 0.25, 0.32, -0.82 }, { 0.62, -0.06, -0.76 }, 0.1, 0.08, HOLE)
				k.plank({ 0.62, 0.32, -0.76 }, { 0.25, -0.06, -0.82 }, 0.1, 0.08, HOLE)
				for i = -3, 3 do
					k.box({ 0.08, 0.26, 0.08 }, { i * 0.17, -0.42 + i * i * 0.022, -0.8 + i * i * 0.018 }, HOLE, { d = i % 2 ~= 0 })
				end
				k.plank({ -0.6, -0.26, -0.72 }, { 0, -0.45, -0.84 }, 0.07, 0.07, HOLE)
				k.plank({ 0, -0.45, -0.84 }, { 0.6, -0.26, -0.72 }, 0.07, 0.07, HOLE)
				-- Pelo de lana
				k.ball({ 2.1, 1.2, 1.9 }, { 0, 0.55, 0.2 }, "8A5A2C")
				for i = 0, 8 do
					local a = rad(-10 + i * 25)
					k.horn({ cos(a) * 0.9, 0.4, 0.2 + sin(a) * 0.6 }, { cos(a) * 1.25, -1 - (i % 3) * 0.3, 0.3 + sin(a) * 0.9 }, 0.4, 0.16, i % 2 == 0 and "8A5A2C" or "9C6A36", { n = 3, d = i % 3 == 1 })
				end
				k.ball({ 0.9, 0.55, 0.3 }, { 0.75, 1, -0.4 }, "F2B632", { rot = { 0, 0, 30 } })
				k.ball({ 0.3, 0.34, 0.34 }, { 0.75, 1, -0.5 }, "C79A3C", D)
			end)
		end)
		finish(k, 3.3, 1.9)
	end

	---------------------------------------------------------------- MISS NOON: la cara es un reloj sin agujas
	do
		local k = Kit.new("Noon")
		local dress, shade, skin = "E9DFC6", "CDBC94", "B7A683"
		-- Falda larguísima, talle de avispa
		for i = 0, 5 do
			k.ball({ 4.3 - i * 0.56, 3.4, 4.1 - i * 0.54 }, { 0, 1.5 + i * 1.05, 0 }, i % 2 == 0 and dress or "DDD1B4")
		end
		-- Pliegues que caen hasta el suelo, cada uno de un largo
		for i = 0, 9 do
			local a = i / 10 * 6.28
			k.plank({ cos(a) * 0.75, 7, sin(a) * 0.7 }, { cos(a) * 2.25, 0.25 + (i % 3) * 0.35, sin(a) * 2.15 }, 0.34, 0.2, i % 2 == 0 and shade or "BBA67C", { d = i % 5 == 2 })
		end
		k.limb({ { 0, 7, 0 }, { 0, 9.4, 0.1 } }, 1.15, 1.5, dress)
		k.ball({ 2.2, 1.5, 1.3 }, { 0, 9.7, 0.1 }, dress)
		for i = 0, 4 do
			k.ball(0.22, { 0, 7.4 + i * 0.55, -0.68 }, "3B3028", { d = i % 2 == 1 })
		end
		k.cyl(1, 1, { 0, 10.6, 0.1 }, dress)
		k.ball({ 0.9, 0.55, 0.4 }, { 0, 10.4, -0.5 }, "3B3028")
		for s = -1, 1, 2 do
			k.joint(s > 0 and "ArmR" or "ArmL", { s * 1, 9.9, 0 }, function()
				local elbow, wrist = { s * 1.9, 7.4, 0.5 }, { s * 1.6, 5.2 + (s > 0 and 1 or 0), -1.1 }
				k.ball({ 1.2, 1.4, 1.1 }, { s * 1.15, 9.7, 0 }, dress)
				k.limb({ { s * 1.1, 9.8, 0 }, elbow, wrist }, 0.7, 0.45, shade)
				k.cyl(0.8, 0.4, { wrist[1], wrist[2] + 0.2, wrist[3] + 0.1 }, dress, { rot = { 30, 0, 0 } })
				for i = -1, 1 do
					k.horn(wrist, { wrist[1] + i * 0.3, wrist[2] - 1.5 + math.abs(i) * 0.2, wrist[3] - 0.5 }, 0.3, 0.1, skin, { n = 4 })
				end
				if s > 0 then
					-- La regla de madera, larga como una guadaña
					k.plank({ 1.6, 5.6, -1.3 }, { 1.9, 10.4, -3.6 }, 0.55, 0.12, "C79A3C")
					for i = 0, 7 do
						local t = i / 7.5
						k.box({ i % 2 == 0 and 0.34 or 0.2, 0.06, 0.16 }, { 1.64 + t * 0.3, 5.9 + t * 4.4, -1.52 - t * 2.1 }, "3B3028", { rot = { 25, 0, 0 }, d = i % 2 == 1 })
					end
				end
			end)
		end
		k.joint("Head", { 0, 11, 0.1 }, function()
			k.at({ 0, 12.5, -0.1 }, { 4, 0, -8 }, function()
				-- Esfera de reloj
				k.cyl(3.3, 0.7, { 0, 0, 0 }, "3B3028", { axis = "z" })
				k.cyl(2.9, 0.8, { 0, 0, -0.03 }, "F3EAD2", { axis = "z" })
				for i = 0, 11 do
					local a = rad(i * 30)
					local long = i % 3 == 0 and 0.46 or 0.24
					k.box({ 0.13, long, 0.1 }, { sin(a) * 1.18, cos(a) * 1.18, -0.42 }, "2B211C", { rot = { 0, 0, -i * 30 }, d = i % 3 ~= 0 })
				end
				-- Los ojos, muy juntos, donde irían las agujas
				k.pair("ball", { 0.5, 0.62, 0.24 }, { 0.42, 0.2, -0.42 }, "FFF4DA", { name = "Eye" })
				k.pair("ball", { 0.16, 0.4, 0.14 }, { 0.42, 0.2, -0.53 }, HOLE)
				k.ball({ 0.9, 0.09, 0.1 }, { 0, -0.62, -0.42 }, "2B211C")
				-- Moño y sombrero de paja
				k.ball({ 2.6, 1.5, 1.8 }, { 0, 1.3, 0.5 }, "5A4632")
				k.ball(1.3, { 0, 2.1, 0.9 }, "5A4632")
				k.at({ 0, 1.9, 0.2 }, { -8, 0, 0 }, function()
					k.ball({ 5.4, 0.3, 4.8 }, { 0, 0, 0 }, "D9B44A")
					k.ball({ 2.4, 1.6, 2.2 }, { 0, 0.4, 0.1 }, "C79A3C")
					k.cyl(2.46, 0.4, { 0, 0.28, 0.1 }, "3B3028")
				end)
				for i = 0, 5 do
					local a = i / 6 * 6.28
					k.plank({ cos(a) * 2.4, 1.95, 0.2 + sin(a) * 2.1 }, { cos(a) * 3.1, 1.6, 0.2 + sin(a) * 2.7 }, 0.12, 0.08, "D9B44A", D)
				end
			end)
		end)
		scribble(k, { 0, 4, 0 }, { 2, 3.4, 2 }, 12, 6)
		finish(k, 12.4, 4.6)
	end

	---------------------------------------------------------------- ELLA: no es un dibujo. Es la única que está bien proporcionada, y es peor
	do
		local k = Kit.new("Mother")
		local dress, fold, apron, skin, shawl = "3E3A40", "2E2A30", "E4D9C2", "D8CBB0", "6E655C"
		-- Falda larga hasta el suelo, un poco echada hacia delante
		for i = 0, 6 do
			k.ball({ 4.4 - i * 0.42, 3.2, 3.9 - i * 0.36 }, { 0, 1.3 + i * 0.98, 0.25 - i * 0.05 }, i % 2 == 0 and dress or fold)
		end
		for i = 0, 11 do
			local a = i / 12 * 6.28
			k.plank({ cos(a) * 0.9, 7, sin(a) * 0.8 }, { cos(a) * 2.3, 0.15 + (i % 3) * 0.2, 0.2 + sin(a) * 2.05 }, 0.42, 0.24, i % 2 == 0 and fold or "4A4650", { d = i % 4 == 1 })
		end
		-- Delantal, con el bolsillo lleno de botones que no son suyos
		k.plank({ 0, 7.4, -0.98 }, { 0, 1.1, -2.2 }, 0.16, 2.3, apron)
		k.box({ 1.3, 1, 0.2 }, { 0.3, 4.2, -1.72 }, "CDBC94", { rot = { 10, 0, 0 } })
		for i = 0, 2 do
			k.ball(0.26, { -0.05 + i * 0.32, 4.8, -1.72 + (i % 2) * 0.05 }, i == 1 and "yellow" or "82B8C6")
		end
		k.cyl(2.05, 0.35, { 0, 7.3, 0 }, apron)
		k.plank({ 0.4, 7.2, 1 }, { 1.2, 3.8, 1.9 }, 0.12, 0.5, apron)
		k.plank({ -0.4, 7.2, 1 }, { -1, 4.4, 1.9 }, 0.12, 0.5, apron)
		-- Talle y toquilla de lana
		k.limb({ { 0, 7.2, 0 }, { 0, 9.2, -0.1 }, { 0, 10.6, -0.7 } }, 1.7, 2, dress)
		k.ball({ 4.3, 2.2, 2.6 }, { 0, 10.4, -0.5 }, shawl)
		for i = 0, 8 do
			local a = (i / 8 - 0.5) * 4.6
			k.horn({ sin(a) * 1.9, 10, -0.5 - cos(a) * 1.05 }, { sin(a) * 2.1, 8.3 + (i % 2) * 0.3, -0.5 - cos(a) * 1.35 }, 0.5, 0.14, i % 2 == 0 and shawl or "7D6C54", { n = 3 })
		end
		for s = -1, 1, 2 do
			k.joint(s > 0 and "ArmR" or "ArmL", { s * 1.9, 10.4, -0.6 }, function()
				local elbow = { s * 2.7, 7.7, -0.3 }
				local wrist = s > 0 and { 2.3, 8.1, -3.1 } or { -2.2, 6.6, -2.7 }
				k.ball({ 1.5, 1.7, 1.5 }, { s * 1.95, 10.1, -0.6 }, dress)
				k.limb({ { s * 1.95, 10.1, -0.6 }, elbow, wrist }, 1, 0.75, dress)
				k.ball({ 0.9, 0.7, 0.9 }, wrist, apron)
				if s > 0 then
					-- La palmatoria: con esa luz os ve las caras
					k.ball({ 0.8, 0.7, 1 }, { 2.3, 8.1, -3.6 }, skin)
					k.cyl(1.7, 0.2, { 2.3, 8.5, -3.8 }, "C79A3C")
					k.cyl(0.6, 1.5, { 2.3, 9.3, -3.8 }, "F2E6C9")
					k.horn({ 2.3, 10, -3.8 }, { 2.36, 11, -3.8 }, 0.55, 0.12, "FFC46B", { n = 3, name = "Lamp" })
				else
					-- La mano de contar: dedos larguísimos, el índice por delante
					k.ball({ 0.9, 0.7, 1 }, { -2.2, 6.5, -3.1 }, skin)
					for i = 0, 3 do
						local long = ({ 3, 1.9, 1.7, 1.4 })[i + 1]
						local x = -1.9 - i * 0.24
						k.horn({ x, 6.5, -3.4 }, { x - 0.05 * i, 6.5 - (i == 0 and -0.1 or 0.9 + i * 0.1), -3.4 - long * (i == 0 and 1 or 0.55) }, 0.3, 0.1, skin, { n = 5, bend = { 0, 0.25, 0 } })
					end
					k.horn({ -1.8, 6.4, -3 }, { -1.3, 6, -3.8 }, 0.3, 0.12, skin, { n = 3 })
				end
			end)
		end
		k.joint("Head", { 0, 11, -1 }, function()
			k.limb({ { 0, 10.8, -0.8 }, { 0, 12, -1.5 } }, 0.85, 0.75, skin)
			k.at({ 0, 12.9, -1.9 }, { 14, 0, 9 }, function()
				k.ball({ 2, 2.6, 2.1 }, { 0, 0, 0 }, skin)
				k.ball({ 1.5, 1.2, 1.2 }, { 0, -0.9, -0.3 }, skin)
				-- Sesenta años sin dormir
				k.pair("ball", { 0.74, 0.8, 0.4 }, { 0.46, 0.12, -0.84 }, "8C7D68")
				k.pair("ball", { 0.44, 0.5, 0.3 }, { 0.46, 0.14, -0.98 }, "FFF4DA", { name = "Eye" })
				k.pair("ball", { 0.12, 0.14, 0.1 }, { 0.44, 0.1, -1.13 }, HOLE)
				k.pair("ball", { 0.8, 0.3, 0.34 }, { 0.46, 0.42, -0.94 }, skin, { rot = { 0, 0, -14 } })
				k.horn({ 0, 0.1, -1 }, { 0, -0.35, -1.3 }, 0.3, 0.36, skin, { n = 3 })
				-- La boca, a medio decir un número
				k.ball({ 0.5, 0.66, 0.3 }, { 0, -0.95, -0.82 }, HOLE)
				k.plank({ 0.42, -0.5, -0.92 }, { 0.62, -1.1, -0.66 }, 0.06, 0.06, "8C7D68", D)
				k.plank({ -0.42, -0.5, -0.92 }, { -0.62, -1.1, -0.66 }, 0.06, 0.06, "8C7D68", D)
				-- Pelo recogido, con mechones sueltos
				k.ball({ 2.4, 2.2, 2.1 }, { 0, 0.6, 0.45 }, "A79F8E")
				k.ball({ 2.1, 0.8, 1.1 }, { 0, 1.15, -0.4 }, "B5AD9C")
				k.ball({ 1.5, 1.4, 1.4 }, { 0, 1.5, 1 }, "A79F8E")
				k.rod({ -1, 1.9, 1.1 }, { 1.1, 1.3, 1.2 }, 0.12, "C79A3C")
				for s = -1, 1, 2 do
					k.horn({ s * 0.95, 0.9, -0.3 }, { s * 1.15, -1.5 - s * 0.3, -0.5 }, 0.34, 0.08, "A79F8E", { n = 5, bend = { s * 0.3, 0, 0 } })
				end
			end)
		end)
		finish(k, 12.9, 4.4)
	end

	---------------------------------------------------------------- EL DE MÁS: un niño recortado por otro niño, con prisa
	do
		local k = Kit.new("Extra")
		local paper, back, crayon = "F6EFDC", "E9DFC6", "35466B"
		-- Cuerpo plano: camiseta de rayas, y FREND escrito al revés
		k.box({ 2.1, 2.3, 0.22 }, { 0, 2.75, 0 }, paper)
		k.box({ 1.7, 0.5, 0.24 }, { 0.06, 1.5, 0 }, paper, { rot = { 0, 0, 3 } })
		for i = 0, 2 do
			k.box({ 2.02, 0.2, 0.06 }, { 0, 3.55 - i * 0.72, -0.13 }, crayon, { rot = { 0, 0, (i - 1) * 3 } })
		end
		for s = -1, 1, 2 do
			k.box({ 0.62, 1.5, 0.2 }, { s * 0.5, 0.75, 0 }, paper, { rot = { 0, 0, s * 4 } })
			k.box({ 0.9, 0.3, 0.26 }, { s * 0.66, 0.16, -0.04 }, HOLE)
			k.joint(s > 0 and "ArmR" or "ArmL", { s * 1, 3.6, 0 }, function()
				-- Un brazo le salió más largo, y con seis dedos
				local long = s > 0 and 2.9 or 2.1
				k.plank({ s * 0.95, 3.65, 0 }, { s * (0.95 + long * 0.62), 3.65 - long * 0.72, -0.1 }, 0.46, 0.2, paper)
				local hand = { s * (0.95 + long * 0.62), 3.65 - long * 0.72, -0.1 }
				k.ball({ 0.6, 0.6, 0.24 }, hand, paper)
				for i = 0, s > 0 and 5 or 3 do
					local a = -1.2 + i * 0.42
					k.rod(hand, { hand[1] + s * cos(a - 0.7) * 0.62, hand[2] + sin(a - 0.7) * 0.62, hand[3] }, 0.12, paper)
				end
			end)
		end
		k.joint("Head", { 0, 4, 0 }, function()
			k.cyl(2.7, 0.24, { 0, 5.05, 0 }, paper, { axis = "z" })
			k.cyl(2.86, 0.12, { 0.04, 5.02, 0.12 }, back, { axis = "z" })
			-- Los ojos, uno más grande que otro, pintados con demasiada fuerza
			k.cyl(0.62, 0.14, { -0.48, 5.3, -0.14 }, HOLE, { axis = "z" })
			k.cyl(0.46, 0.14, { 0.5, 5.36, -0.14 }, HOLE, { axis = "z" })
			k.cyl(0.3, 0.16, { -0.46, 5.3, -0.2 }, "FFF4DA", { axis = "z", name = "Eye" })
			k.cyl(0.22, 0.16, { 0.5, 5.36, -0.2 }, "FFF4DA", { axis = "z", name = "Eye" })
			-- La sonrisa se le sale de la cara
			for i = 0, 7 do
				local a, b = -2.75 + i * 0.3, -2.75 + (i + 1) * 0.3
				k.plank({ cos(a) * 1.25, 5.2 + sin(a) * 0.98, -0.16 }, { cos(b) * 1.25, 5.2 + sin(b) * 0.98, -0.16 }, 0.13, 0.08, HOLE)
				if i > 0 then
					k.plank({ cos(a) * 1.14, 5.2 + sin(a) * 0.88, -0.16 }, { cos(a) * 1.36, 5.2 + sin(a) * 1.1, -0.16 }, 0.07, 0.06, HOLE, D)
				end
			end
			for i = 0, 6 do
				local a = 0.55 + i * 0.34
				k.plank({ cos(a) * 1.2, 5.05 + sin(a) * 1.2, -0.05 }, { cos(a) * 1.65, 5.05 + sin(a) * (1.7 + (i % 2) * 0.3), -0.05 }, 0.12, 0.1, crayon)
			end
		end)
		finish(k, 5.3, 2.4)
	end

	---------------------------------------------------------------- ROSE: papel blanco y una cera roja
	do
		local k = Kit.new("Rose")
		local paper, hair = "F6EFDC", "3B3028"
		k.cyl(2, 0.5, { 0, 1.3, 0 }, "E9DFC6")
		k.cyl(1.6, 0.8, { 0, 1.8, 0 }, "E9DFC6")
		k.cyl(1.2, 0.9, { 0, 2.5, 0 }, "E9DFC6")
		k.pair("cyl", 0.42, 1.2, { 0.36, 0.7, 0 }, paper)
		k.pair("ball", { 0.5, 0.36, 0.8 }, { 0.36, 0.16, -0.14 }, hair)
		k.joint("ArmL", { -0.6, 2.8, 0 }, function()
			k.limb({ { -0.55, 2.8, 0 }, { -1, 2.1, -0.1 }, { -1, 1.5, -0.3 } }, 0.38, 0.32, paper)
			k.rod({ -1, 1.6, -0.5 }, { -1, 1.2, -1 }, 0.26, "E5322D")
			k.horn({ -1, 1.2, -1 }, { -1, 1.08, -1.2 }, 0.24, 0.08, "E5322D", { n = 2 })
		end)
		k.joint("ArmR", { 0.6, 2.8, 0 }, function()
			k.limb({ { 0.55, 2.8, 0 }, { 1.2, 3.1, -0.1 }, { 1.5, 4, -0.2 } }, 0.38, 0.32, paper)
			k.ball(0.42, { 1.52, 4.1, -0.2 }, paper)
		end)
		k.joint("Head", { 0, 3, 0 }, function()
			k.ball({ 1.8, 1.8, 1.7 }, { 0, 3.8, 0 }, paper)
			k.ball({ 2, 1.4, 1.9 }, { 0, 4.3, 0.18 }, hair)
			k.pair("ball", { 0.55, 1.7, 0.7 }, { 0.92, 3.5, 0.3 }, hair, { rot = { 0, 0, 6 } })
			k.ball({ 1.65, 0.62, 0.7 }, { 0, 4.36, -0.52 }, hair, { rot = { -14, 0, 0 } })
			k.pair("ball", { 0.22, 0.3, 0.12 }, { 0.34, 3.78, -0.82 }, hair)
			k.ball({ 0.5, 0.12, 0.1 }, { 0, 3.32, -0.79 }, hair)
			k.pair("ball", { 0.34, 0.2, 0.1 }, { 0.55, 3.45, -0.7 }, "F0B7C0", D)
		end)
		finish(k, 3.8, 2.4)
	end

	---------------------------------------------------------------- LA PUERTA: pequeña y un poco torcida
	-- En el marco, ocho rayas: lo que medía cada uno el día que bajó.
	do
		local k = Kit.new("LittleDoor")
		local crayon, wood = "E5322D", "8A5733"
		k.pair("box", { 0.55, 6.2, 0.7 }, { 1.75, 3.1, 0 }, crayon, { rot = { 0, 0, 2 } })
		k.box({ 4.5, 0.6, 0.8 }, { 0.1, 6.35, 0 }, crayon, { rot = { 0, 0, -4 } })
		k.box({ 4.6, 0.3, 1.8 }, { 0, 0.15, 0 }, "6B4A2E")
		k.box({ 3, 5.9, 0.1 }, { 0, 3.2, 0.2 }, "FFE3A0", { name = "Glow" })
		k.at({ -1.5, 0, -0.1 }, { 0, 62, 0 }, function()
			k.box({ 2.9, 5.7, 0.25 }, { 1.45, 3.15, 0 }, wood)
			for i = 0, 2 do
				k.box({ 0.09, 5.5, 0.06 }, { 0.6 + i * 0.75, 3.15, -0.14 }, "4B3828", { d = true })
			end
			k.box({ 2.5, 0.35, 0.12 }, { 1.45, 4.9, -0.16 }, "6B4A2E")
			k.box({ 2.5, 0.35, 0.12 }, { 1.45, 1.3, -0.16 }, "6B4A2E")
			k.ball(0.55, { 2.55, 3, -0.3 }, crayon)
		end)
		for i, tall in { 1.7, 2.3, 2.6, 3.1, 3.4, 3.9, 4.3, 4.9 } do
			k.box({ 0.42, 0.08, 0.08 }, { 1.78, tall, -0.37 }, i == 8 and "F6EFDC" or "2B211C", { rot = { 0, 0, (i % 3 - 1) * 5 } })
		end
		scribble(k, { 0, 6.3, 0 }, { 2, 0.4, 0.2 }, 5, 2, crayon)
		finish(k, 5, 2.4)
	end

	---------------------------------------------------------------- LA PÁGINA
	do
		local k = Kit.new("Page")
		k.at({ 0, 1.6, 0 }, { 6, 0, -7 }, function()
			k.box({ 2.2, 3, 0.09 }, { 0, 0, 0 }, "FBF3DC")
			k.box({ 1, 0.7, 0.08 }, { 0.75, -1.35, -0.12 }, "E4D3AE", { rot = { 24, 0, 22 } })
			k.box({ 1.5, 0.22, 0.04 }, { 0, 1.1, -0.06 }, "2B211C")
			for i = 0, 5 do
				k.box({ 1.6 - (i % 3) * 0.28, 0.09, 0.04 }, { -0.1 + (i % 3) * -0.1, 0.65 - i * 0.24, -0.06 }, "6E5B42")
			end
			-- El ojo, a cera
			for i = 0, 9 do
				local a = i / 10 * 6.28
				local b = (i + 1) / 10 * 6.28
				k.plank({ cos(a) * 0.55, -1.02 + sin(a) * 0.26, -0.07 }, { cos(b) * 0.55, -1.02 + sin(b) * 0.26, -0.07 }, 0.07, 0.05, "E5322D")
			end
			k.ball({ 0.24, 0.3, 0.06 }, { 0, -1.02, -0.08 }, "E5322D")
		end)
		finish(k, 1.6, 1.8)
	end
end
