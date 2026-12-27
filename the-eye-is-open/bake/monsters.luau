--!nocheck
-- Genera assets/Monsters.rbxm: los tres espantapájaros. Uso: lune run bake/monsters
-- Cada uno se reconoce por la silueta: el saco (sombrero roto), la calabaza (ramas) y el cráneo (cuernos).
-- Las piezas llamadas "Eye" son huecos oscuros de día y brasas de noche.
-- Head, ArmL y ArmR son articulaciones: el cliente les cambia la postura cuando nadie mira.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local folder = roblox.Instance.new("Folder")
folder.Name = "Monsters"
local D = { d = true }
local HOLE = "17121A"
local cos, sin, rad = math.cos, math.sin, math.rad

local function post(k, top)
	k.limb({ { 0.15, 0, 0.6 }, { -0.1, top * 0.5, 0.75 }, { 0.1, top, 0.7 } }, 0.85, 0.6, "4B3828")
	k.horn({ 0.1, top - 0.1, 0.7 }, { 0.2, top + 0.9, 0.75 }, 0.5, 0.18, "4B3828", { n = 2, d = true })
	k.ball({ 2.6, 0.7, 2.4 }, { 0, 0.15, 0.6 }, "3A2E24")
end

-- Jirones de tela que cuelgan, cada uno de un largo
local function rags(k, y, radius, lengths, colors, flat)
	for i, length in lengths do
		local a = rad(i / #lengths * 360)
		local x, z = cos(a) * radius, sin(a) * radius * (flat or 0.6)
		k.wedge(
			{ 0.22, length, radius * 0.95 },
			{ x * 1.05, y - length / 2 + 0.25, z * 1.05 },
			colors[i % #colors + 1],
			{ rot = { 180 + sin(i * 3) * 7, 90 - i / #lengths * 360, cos(i * 5) * 7 } }
		)
	end
end

local function straw(k, p, dir, n, len, seed)
	for i = 1, n do
		local s = seed + i * 1.7
		k.plank(p, {
			p[1] + dir[1] * len + sin(s * 3) * len * 0.5,
			p[2] + dir[2] * len + cos(s * 2) * len * 0.35,
			p[3] + dir[3] * len + sin(s * 5) * len * 0.5,
		}, 0.13, 0.13, i % 2 == 0 and "D9B44A" or "B98F35", { d = i > 3 })
	end
end

-- Brazo que cuelga de un hombro: codo hacia fuera, antebrazo caído y garras de rama
local function claw(k, s, hand, size, color, fingers)
	for i = 1, fingers do
		local t = (i - (fingers + 1) / 2) / fingers
		local knuckle = { hand[1] + s * (0.25 + t * 1.5) * size, hand[2] - 0.95 * size, hand[3] - (0.75 - math.abs(t)) * size }
		k.rod(hand, knuckle, 0.24 * size, color)
		k.horn(knuckle, { knuckle[1] + s * t * 0.5, knuckle[2] - (1.7 - math.abs(t) * 0.8) * size, knuckle[3] - 0.45 * size }, 0.23 * size, 0.07, color, { n = 3 })
	end
end

local function finish(k, face, reach)
	local parts = Kit.assemble(k.model, k)
	k.model:SetAttribute("Face", face - k.model:GetAttribute("BaseOffset"))
	k.model:SetAttribute("Reach", reach)
	k.model.Parent = folder
	print(k.model.Name, parts .. " piezas")
end

---------------------------------------------------------------- 1 · BURLAP: cabeza de saco y soga
do
	local k = Kit.new("Scarecrow")
	post(k, 10.6)
	-- Cuerpo flaco y encorvado bajo un abrigo
	k.ball({ 2.9, 3.6, 2.1 }, { 0, 8.3, 0.1 }, "5A2E2A", { rot = { 12, 0, 0 } })
	k.ball({ 2.3, 3.8, 1.8 }, { 0, 6.2, 0.25 }, "4A2422")
	k.ball({ 1.3, 2.4, 0.7 }, { 0.1, 7.3, -0.75 }, "241A1C")
	-- Costillas de palo que asoman
	for i = 0, 3 do
		k.plank({ -0.6, 8.1 - i * 0.5, -1 + i * 0.05 }, { 0.65, 8 - i * 0.52, -1.02 + i * 0.05 }, 0.15, 0.15, "8C7350", { d = i == 3 })
	end
	k.cyl(2.5, 0.35, { 0, 5.3, 0.25 }, "2A1E1A", { rot = { 4, 0, 6 } })
	rags(k, 5.4, 1.15, { 3.6, 2.1, 4.2, 2.6, 3.9, 1.8, 3.2, 4.4, 2.4 }, { "5A2E2A", "4A2422", "6B3A33" }, 0.75)
	straw(k, { 0.2, 5.2, -0.6 }, { 0, -1, -0.3 }, 6, 1.5, 1)
	k.at({ 0.9, 6.3, -0.75 }, { 0, 14, 9 }, function()
		k.box({ 1, 1, 0.15 }, { 0, 0, 0 }, "7D7352")
		k.pair("box", { 0.09, 0.4, 0.2 }, { 0.5, 0.2, 0 }, "D9C9A0", D)
	end)
	for s = -1, 1, 2 do
		k.joint(s > 0 and "ArmR" or "ArmL", { s * 1.2, 9.3, 0.2 }, function()
			local elbow, wrist = { s * 4.3, 9.7 - s * 0.35, 0.3 }, { s * 4.9, 6.2 - s * 0.6, -0.5 }
			k.ball({ 1.5, 1.4, 1.4 }, { s * 1.4, 9.3, 0.2 }, "5A2E2A")
			k.limb({ { s * 1.3, 9.4, 0.2 }, elbow, wrist }, 1.05, 0.75, "5A2E2A")
			k.wedge({ 0.2, 2.2, 1.3 }, { s * 3, 8.6, 0.25 }, "4A2422", { rot = { 180, 90, 0 } })
			k.wedge({ 0.2, 1.5, 1 }, { s * 4.2, 8.8, 0.25 }, "6B3A33", { rot = { 180, 90, 4 }, d = true })
			k.cyl(0.95, 0.3, { s * 4.9, 6.3 - s * 0.6, -0.45 }, "8A6236", { rot = { 12, 0, 0 } })
			straw(k, wrist, { 0, -1, -0.2 }, 4, 0.9, s + 4)
			claw(k, s, wrist, 1 + s * 0.12, "3E2F22", 4)
		end)
	end
	k.joint("Head", { 0, 10.1, 0 }, function()
		k.at({ 0, 10.1, -0.1 }, { 8, 0, 11 }, function()
			-- Saco con bultos, fruncido en el cuello
			k.ball({ 3, 3.3, 2.9 }, { 0, 1.7, -0.3 }, "9C7A4F")
			k.ball({ 2.6, 2, 2.5 }, { 0.15, 0.8, -0.45 }, "8F6E46")
			k.ball({ 1.8, 1.5, 1.6 }, { -0.7, 2.7, -0.1 }, "A98659", D)
			k.cyl(1.5, 0.5, { 0, -0.2, 0 }, "6E5234")
			k.cyl(1.75, 0.22, { 0, 0.05, 0 }, "C2A878", { rot = { 6, 0, 0 } })
			k.cyl(1.75, 0.22, { 0, -0.2, 0 }, "B39764", { rot = { -5, 0, 5 } })
			rags(k, -0.2, 0.95, { 1.3, 0.8, 1.6, 0.9, 1.2, 0.7 }, { "8F6E46", "6E5234" }, 0.9)
			-- La soga, con el cabo colgando
			k.limb({ { 0.6, -0.1, -0.7 }, { 0.9, -1.4, -1.15 }, { 0.7, -3, -1.25 } }, 0.24, 0.22, "C2A878")
			k.ball({ 0.42, 0.5, 0.42 }, { 0.7, -3.1, -1.25 }, "B39764", D)
			-- Ojos: dos agujeros que no son iguales
			k.ball({ 1.2, 1.25, 0.7 }, { -0.65, 2, -1.42 }, HOLE)
			k.ball({ 0.85, 0.75, 0.6 }, { 0.72, 2.1, -1.4 }, HOLE)
			k.ball({ 0.62, 0.66, 0.4 }, { -0.62, 1.95, -1.62 }, HOLE, { name = "Eye" })
			k.ball({ 0.32, 0.34, 0.3 }, { 0.72, 2.08, -1.6 }, HOLE, { name = "Eye" })
			for i = 0, 3 do
				k.rod({ 0.72 + cos(i * 1.6) * 0.36, 2.1 + sin(i * 1.6) * 0.32, -1.62 }, { 0.72 + cos(i * 1.6) * 0.62, 2.1 + sin(i * 1.6) * 0.55, -1.42 }, 0.09, "2A1C16", D)
			end
			-- Boca rasgada de lado a lado, sujeta con puntadas
			for i = -3, 3 do
				local x = i * 0.36
				local y = 0.62 + i * i * 0.075 + (i > 0 and i * 0.07 or 0)
				local z = -1.72 + i * i * 0.075
				k.ball({ 0.52, 0.42 + (i == 2 and 0.3 or 0), 0.3 }, { x, y, z + 0.05 }, HOLE)
				k.ball({ 0.4, 0.15, 0.26 }, { x, y, z - 0.06 }, HOLE, { name = "Eye" })
				k.rod({ x - 0.08, y + 0.42, z - 0.02 }, { x + 0.1, y - 0.42, z - 0.02 }, 0.1, "2A1C16")
			end
			-- Sombrero roto
			k.at({ -0.1, 2.9, -0.1 }, { -9, 0, -7 }, function()
				k.ball({ 5.2, 0.4, 4.9 }, { 0, 0, 0 }, "3B2C22")
				k.wedge({ 0.25, 1.4, 1.6 }, { 2.3, -0.35, -1 }, "33261D", { rot = { 200, 60, 0 } })
				k.cyl(2.7, 0.5, { 0, 0.3, 0 }, "6B1F1A")
				k.horn({ 0, 0.3, 0 }, { -1, 3.6, 1.3 }, 2.6, 0.7, "3B2C22", { n = 5, bend = { 0.5, 0.5, -0.2 }, over = 2.6 })
			end)
			straw(k, { 0, 0.1, -0.7 }, { 0, -0.5, -1 }, 5, 1, 9)
			straw(k, { -1.2, 2.6, -0.4 }, { -1, -0.5, -0.4 }, 4, 1.1, 3)
		end)
	end)
	-- El cuervo, picoteando
	k.at({ -3.1, 10.8, 0.3 }, { 0, -40, 0 }, function()
		k.ball({ 0.9, 1, 1.7 }, { 0, 0.3, 0 }, "14141C", { rot = { 22, 0, 0 } })
		k.ball(0.75, { 0, 1, -0.65 }, "14141C")
		k.horn({ 0, 1, -0.9 }, { 0, 0.8, -1.6 }, 0.32, 0.12, "4A4438", { n = 2 })
		k.horn({ 0, 0.1, 0.6 }, { 0, -0.5, 1.6 }, 0.7, 0.35, "0E0E14", { n = 2, d = true })
		k.pair("ball", { 0.16, 0.2, 0.2 }, { 0.32, 1.1, -0.85 }, HOLE, { name = "Eye" })
	end)
	finish(k, 11.4, 5.6)
end

---------------------------------------------------------------- 2 · JACK: calabaza y cuerpo de ramas
do
	local k = Kit.new("Scarecrow2")
	post(k, 10)
	-- Tronco de ramas retorcidas
	local bark = "3A2C22"
	k.limb({ { 0.3, 3.6, 0.3 }, { -0.5, 5.8, 0 }, { 0.35, 7.9, 0.1 }, { 0, 9.8, 0 } }, 1.2, 0.8, bark)
	k.limb({ { -0.5, 3.2, 0.2 }, { 0.6, 5.4, -0.2 }, { -0.4, 7.4, -0.1 }, { 0.1, 9.4, 0.1 } }, 0.8, 0.7, "4A382B")
	for i = 0, 3 do
		for s = -1, 1, 2 do
			k.horn({ 0, 8.7 - i * 0.75, 0.4 }, { s * 0.35, 8.3 - i * 0.75, -1.05 }, 0.34, 0.16, "54402F", { n = 4, bend = { s * (1.5 - i * 0.18), 0.1, 0 }, d = i == 3 })
		end
	end
	-- Una brasa donde iría el corazón
	k.ball({ 0.8, 1, 0.7 }, { 0.1, 7.6, -0.35 }, HOLE, { name = "Eye" })
	-- Cuello alto y roto
	for i, a in { -70, -38, 38, 70, 125, -125, 180 } do
		k.wedge({ 0.2, 2.6 - i % 3 * 0.5, 1.7 }, { sin(rad(a)) * 1.7, 10, cos(rad(a)) * -1.2 + 0.2 }, i % 2 == 0 and "221C2C" or "2C2439", { rot = { 14, 180 - a, 0 } })
	end
	rags(k, 9.4, 1.8, { 5.4, 3.4, 6.2, 4.1, 5.8, 6.6, 3.8 }, { "221C2C", "2C2439", "1A1522" }, 0.6)
	for s = -1, 1, 2 do
		k.joint(s > 0 and "ArmR" or "ArmL", { s * 1, 9.2, 0.1 }, function()
			local elbow, wrist = { s * 4.2, 10.8, 0.6 }, { s * 5.6, 7.2, -0.6 }
			k.limb({ { s * 0.6, 9.1, 0.1 }, { s * 2.4, 9.3, 0.5 }, elbow, wrist }, 0.85, 0.5, bark)
			k.horn(elbow, { s * 5.4, 12.6, 1 }, 0.5, 0.14, bark, { n = 3 })
			k.horn({ s * 3, 9.9, 0.5 }, { s * 3, 11.8, 1.1 }, 0.4, 0.12, "4A382B", { n = 3, d = true })
			k.horn({ s * 5, 8.9, 0 }, { s * 6.6, 9.4, 0.5 }, 0.35, 0.12, "4A382B", { n = 2, d = true })
			claw(k, s, wrist, 1.35, "2C2119", 5)
		end)
	end
	k.joint("Head", { 0, 10.2, 0 }, function()
		k.at({ 0, 11.9, -0.4 }, { 10, 0, -9 }, function()
			-- Gajos
			for i = 0, 4 do
				k.ball({ 1.75, 3.5, 4.3 }, { 0, 0, 0 }, i % 2 == 0 and "C4611A" or "D9701F", { rot = { 0, i * 36, 0 } })
			end
			k.ball({ 3.7, 3.1, 3.7 }, { 0, 0, 0 }, "A84F14")
			k.horn({ 0, 1.4, 0 }, { 0.8, 3, 0.7 }, 0.95, 0.45, "4E5A2A", { n = 4, bend = { -0.4, 0.2, 0 } })
			k.limb({ { 0.3, 1.7, 0.2 }, { 1.7, 1.7, -0.3 }, { 2.2, 0.5, -0.4 }, { 1.9, -0.9, -0.5 } }, 0.16, 0.12, "5E6B33", D)
			k.ball({ 1, 0.15, 0.8 }, { 1.9, 1.7, -0.3 }, "5E6B33", { rot = { 0, 0, -24 }, d = true })
			-- Ojos triangulares, de rabia: hueco y brasa
			for s = -1, 1, 2 do
				k.at({ s * 0.82, 0.5, -1.86 }, { 6, s * -25, s * 12 }, function()
					k.wedge({ 0.3, 1.05, 1.25 }, { 0, 0, 0 }, HOLE, { rot = { 0, s * 90, 0 } })
					k.wedge({ 0.34, 0.68, 0.8 }, { s * 0.1, -0.1, -0.04 }, HOLE, { rot = { 0, s * 90, 0 }, name = "Eye" })
				end)
			end
			-- Sonrisa con dientes tallados
			for i = -3, 3 do
				local a = rad(i * 15)
				local p = { sin(a) * 2.12, -0.85 + i * i * 0.085, -cos(a) * 2.12 }
				k.at(p, { 0, -i * 15, 0 }, function()
					k.box({ 0.62, 0.85, 0.3 }, { 0, 0, 0 }, HOLE, { rot = { 0, 0, i * 6 } })
					k.box({ 0.6, 0.5, 0.34 }, { 0, 0, -0.02 }, HOLE, { rot = { 0, 0, i * 6 }, name = "Eye" })
					local up = i % 2 == 0
					k.wedge({ 0.36, 0.55, 0.42 }, { 0, up and 0.2 or -0.2, -0.05 }, "C4611A", { rot = { up and 180 or 0, 90, 0 } })
				end)
			end
			k.plank({ -1.3, 1.1, -1.5 }, { -0.9, 0.2, -2.12 }, 0.1, 0.1, "5E2A0C", D)
		end)
	end)
	straw(k, { 0, 9.9, -0.6 }, { 0, -0.6, -0.8 }, 6, 1.3, 2)
	finish(k, 11.9, 6.2)
end

---------------------------------------------------------------- 3 · BOVINE: cráneo de vaca y capa de saco
do
	local k = Kit.new("Scarecrow3")
	post(k, 10.4)
	-- Capa pesada, de hombros anchos
	k.ball({ 4.6, 2.6, 2.7 }, { 0, 9, 0.3 }, "4A4136")
	k.ball({ 3.6, 4.6, 2.4 }, { 0, 7, 0.35 }, "3E372E")
	k.ball({ 1.5, 3.6, 0.8 }, { 0, 6.9, -0.7 }, "1C1816")
	rags(k, 7.2, 1.75, { 5.2, 6.4, 4.1, 5.9, 3.6, 6.1, 4.7, 5.4 }, { "4A4136", "3E372E", "564B3D" }, 0.7)
	-- Pelaje sucio en los hombros
	for i = -3, 3 do
		k.horn({ i * 0.7, 9.9 - math.abs(i) * 0.25, -0.4 }, { i * 0.85, 8.5 - math.abs(i) * 0.2, -1.25 }, 0.9, 0.35, i % 2 == 0 and "2A2420" or "352D27", { n = 2 })
	end
	for s = -1, 1, 2 do
		k.joint(s > 0 and "ArmR" or "ArmL", { s * 1.7, 9.1, 0.2 }, function()
			local elbow, wrist = { s * 3.9, 7.9, 0.8 }, { s * 4.6, 4.9, -0.7 }
			k.limb({ { s * 1.8, 9.2, 0.2 }, elbow, wrist }, 1.1, 0.6, "2E2722")
			k.wedge({ 0.22, 3, 1.6 }, { s * 3.4, 7.2, 0.7 }, "4A4136", { rot = { 180, 90, s * 14 } })
			for i = 0, 2 do
				k.cyl(0.82, 0.16, { s * (4.2 + i * 0.12), 6.6 - i * 0.55, 0.15 - i * 0.27 }, "7D6B4C", { rot = { 26, 0, s * 12 }, d = i > 0 })
			end
			if s > 0 then
				-- Hoz oxidada
				k.rod({ s * 4.6, 5.6, -0.4 }, { s * 4.8, 2.9, -1.5 }, 0.32, "4B3828")
				local prev
				for i = 0, 5 do
					local a = rad(-20 + i * 34)
					local p = { s * 4.8 + sin(a) * 0.2, 2.9 - 1.5 + cos(a) * 1.5, -1.5 - sin(a) * 1.7 }
					if prev then
						k.plank(prev, p, 0.12, 0.62 - i * 0.08, i % 2 == 0 and "8A4B24" or "7D7F82")
					end
					prev = p
				end
			end
			claw(k, s, wrist, 0.85, "1E1916", 4)
		end)
	end
	k.joint("Head", { 0, 10, 0 }, function()
		k.at({ 0, 10.9, -0.5 }, { 4, 0, 7 }, function()
			local bone, old = "D8CBB0", "B9A988"
			k.ball({ 2.9, 2.4, 2.6 }, { 0, 0.5, 0 }, bone)
			k.ball({ 2.5, 1.2, 1.4 }, { 0, 1, -0.75 }, "E4D9C2")
			k.horn({ 0, 0.3, -0.9 }, { 0, -2, -2.5 }, 2.1, 1.35, bone, { n = 4 })
			k.ball({ 1.35, 0.7, 0.8 }, { 0, -2.25, -2.6 }, old)
			-- Grieta y placas
			k.plank({ 0.1, 1.5, -1.2 }, { 0.35, 0.3, -1.75 }, 0.09, 0.09, "4A4034")
			k.plank({ 0.35, 0.3, -1.75 }, { 0.05, -0.5, -2.1 }, 0.08, 0.08, "4A4034", D)
			for s = -1, 1, 2 do
				k.ball({ 1.15, 1.3, 0.9 }, { s * 1.02, 0.15, -1 }, HOLE, { rot = { 0, 0, s * 22 } })
				k.ball({ 0.42, 0.46, 0.4 }, { s * 1.04, 0.1, -1.36 }, HOLE, { name = "Eye" })
				k.horn({ s * 0.5, 0.95, -1.35 }, { s * 1.7, 0.75, -0.9 }, 0.5, 0.35, bone, { n = 3 })
				k.ball({ 0.32, 0.75, 0.4 }, { s * 0.3, -1.75, -2.95 }, HOLE, { rot = { -40, 0, s * 14 } })
				-- Cuernos: la silueta entera
				k.horn({ s * 1.2, 1.1, 0 }, { s * 3.9, 4.4, -0.5 }, 1.05, 0.2, "3A322A", { n = 8, bend = { s * 1.4, -0.7, 0 }, over = 2.4 })
				k.cyl(1.05, 0.3, { s * 1.55, 1.15, 0 }, "7D6B4C", { axis = "x", d = true })
				-- Mandíbula suelta y dientes
				k.rod({ s * 0.95, -0.6, -0.6 }, { s * 0.45, -2.9, -2 }, 0.42, old)
				for i = 0, 3 do
					k.box({ 0.24, 0.42, 0.26 }, { s * (0.72 - i * 0.07), -1.35 - i * 0.36, -1.62 - i * 0.27 }, "EDE4CF", { rot = { 36, 0, i * 5 }, d = i == 0 })
				end
			end
			k.ball({ 1, 0.4, 0.6 }, { 0, -2.95, -2.05 }, old)
			k.ball({ 0.7, 1.7, 0.7 }, { 0, -1.6, -1.55 }, HOLE)
			k.ball({ 0.34, 1, 0.5 }, { 0, -1.7, -1.75 }, HOLE, { name = "Eye" })
			-- Capucha
			k.ball({ 3.5, 3.2, 2.5 }, { 0, 0.4, 0.9 }, "3E372E")
			k.horn({ 0, 1.5, 1 }, { 0, 1.8, 3 }, 2, 0.7, "3E372E", { n = 3 })
			-- Cencerro al cuello
			k.limb({ { -1, -0.9, -0.2 }, { 0, -1.8, -0.8 }, { 1, -0.9, -0.2 } }, 0.2, 0.2, "7D6B4C")
			k.ball({ 0.8, 0.9, 0.7 }, { 0, -2.2, -0.85 }, "8A6A2E")
		end)
	end)
	finish(k, 10.6, 6.8)
end

require("./creatures")(Kit, finish)

fs.writeFile("assets/Monsters.rbxm", roblox.serializeModel({ folder }))
