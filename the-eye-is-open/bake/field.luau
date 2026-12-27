--!nocheck
-- Lo que hay tirado por el campo. Todo es bajo y sin choque: se corre por encima, no tapa la cámara y nadie se atasca.
-- Lo más grande solo se entiende desde arriba: en la tierra hay arado un ojo. Quien sale volando, lo ve.
local roblox = require("@lune/roblox")
local Random = require("../tests/Random")
local Vector3, CFrame, UDim2, Color3 = roblox.Vector3, roblox.CFrame, roblox.UDim2, roblox.Color3
local rng = Random.new(77)
local FURROW, SOIL, CHALK = "9C7840", "B9945A", "F2E6C9"

return function(Kit, Layout, map, fields, scenery, place, surface, textLabel)
	local total = 0
	local function put(k, cf, parent)
		total += #k.model:GetChildren()
		return place(k, cf, parent or fields)
	end

	---------------------------------------------------------------- El ojo arado
	local eye = Kit.new("Furrows")
	local function furrow(x1, z1, x2, z2, wide, detail)
		local dx, dz = x2 - x1, z2 - z1
		eye.box(
			{ math.sqrt(dx * dx + dz * dz) + wide * 0.5, 0.12, wide },
			{ (x1 + x2) / 2, 0.31, (z1 + z2) / 2 },
			FURROW,
			{ name = detail and "Detail" or "Furrow", rot = { 0, -math.deg(math.atan2(dz, dx)), 0 } }
		)
	end
	-- Los dos párpados: arcos de circunferencia que se cruzan en las comisuras.
	local LONG, TALL = 124, 66
	local radius = (LONG * LONG + TALL * TALL) / (2 * TALL)
	local half = math.asin(LONG / radius)
	for lid = -1, 1, 2 do
		local last
		for i = 0, 18 do
			local a = -half + i / 18 * half * 2
			local x, z = math.sin(a) * radius, lid * (math.cos(a) * radius - (radius - TALL))
			if last then
				furrow(last[1], last[2], x, z, 3.2)
			end
			last = { x, z }
			-- Pestañas, solo en el de arriba
			if lid == -1 and i > 1 and i < 17 and i % 2 == 0 then
				local out = 15 + (i % 4) * 2
				furrow(x + math.sin(a) * 4, z - math.cos(a) * 4, x + math.sin(a) * out, z - math.cos(a) * out, 1.8)
			end
		end
	end
	for i = 0, 21 do
		local a, b = i / 22 * math.pi * 2, (i + 1) / 22 * math.pi * 2
		furrow(math.cos(a) * 50, math.sin(a) * 50, math.cos(b) * 50, math.sin(b) * 50, 2.6)
		if i % 2 == 0 then
			furrow(math.cos(a) * 28, math.sin(a) * 28, math.cos(a) * 44, math.sin(a) * 44, 1.2, true)
		end
	end
	put(eye, CFrame.new())

	---------------------------------------------------------------- Roderas de carro, de cada parcela al campo
	local ruts = Kit.new("Ruts")
	for index = 1, 8 do
		local yard = Layout.yardCFrame(index)
		local bend = rng:NextNumber(-7, 7)
		for side = -1, 1, 2 do
			local from = Vector3.new(side * 2.3, 0, -62)
			for step = 1, 3 do
				local to = Vector3.new(side * 2.3 + math.sin(step / 3 * 2.4) * bend, 0, -62 - step * 15)
				local middle, along = yard * ((from + to) / 2), yard:VectorToWorldSpace(to - from)
				ruts.box(
					{ along.Magnitude + 0.6, 0.1, 0.9 },
					{ middle.X, 0.26 + step * 0.02, middle.Z },
					FURROW,
					{ name = "Furrow", rot = { 0, -math.deg(math.atan2(along.Z, along.X)), 0 } }
				)
				from = to
			end
		end
	end
	put(ruts, CFrame.new())

	---------------------------------------------------------------- Charcos
	-- De noche son trozos de cielo en el suelo.
	local pools = Kit.new("Pools")
	for i, p in { { 24, 118, 1.2 }, { 101, 96, 1 }, { 178, 124, 1.4 }, { 214, 104, 0.9 }, { 251, 134, 1.3 }, { 303, 112, 1.1 }, { 338, 90, 0.8 } } do
		local a = math.rad(p[1])
		local x, z, s = math.sin(a) * p[2], math.cos(a) * p[2], p[3]
		pools.ball({ 13 * s, 0.5, 9 * s }, { x, 0.18, z }, SOIL, { name = "Furrow", rot = { 0, i * 40, 0 } })
		pools.ball({ 11 * s, 0.56, 7 * s }, { x, 0.19, z }, "BFD9D6", { name = "Puddle", rot = { 0, i * 40, 0 } })
		pools.ball(
			{ 4.6 * s, 0.56, 3.4 * s },
			{ x + math.cos(i) * 6.4 * s, 0.17, z + math.sin(i) * 5 * s },
			"BFD9D6",
			{ name = "Puddle", rot = { 0, i * 70, 0 } }
		)
	end
	put(pools, CFrame.new())

	---------------------------------------------------------------- Bancales: calabazas y coles
	for n, spot in { { 2, 132 }, { 4, 136 }, { 7, 130 } } do
		local k = Kit.new("Patch")
		for row = -2, 2 do
			-- Un lomo de tierra: un cilindro tumbado, casi todo enterrado
			local long = 27 - math.abs(row) * 3
			k.cyl(3.4, long, { row * 0.8, -0.95, row * 4.6 }, "8C6C3E", { name = "Furrow", axis = "x" })
			for s = -1, 1, 2 do
				k.ball({ 3.4, 3.4, 3.4 }, { row * 0.8 + s * long / 2, -0.95, row * 4.6 }, "8C6C3E", { name = "Furrow" })
			end
			for i = -2, 2 do
				if rng:NextNumber() < 0.62 then
					local x = i * 5 + rng:NextNumber(-1, 1) + row * 0.8
					local size = rng:NextNumber(0.75, 1.25)
					if n == 3 or (row + i) % 3 ~= 0 then
						k.ball({ 1.9 * size, 1.4 * size, 1.9 * size }, { x, 0.9, row * 4.6 }, "D9803A")
						k.ball({ 0.35, 0.6, 0.35 }, { x, 0.9 + 0.85 * size, row * 4.6 }, "6B4426", { d = true })
					else
						k.ball({ 2 * size, 1.3 * size, 2 * size }, { x, 0.85, row * 4.6 }, "8FA04A")
						k.ball({ 1.2 * size, 1.3 * size, 1.2 * size }, { x, 1.15, row * 4.6 }, "B7C46A", { d = true })
					end
				end
			end
		end
		put(k, Layout.between(spot[1], spot[2]) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0))
	end

	---------------------------------------------------------------- Restos de otras noches
	local junk = Kit.new("Remains")
	local function at(angle, r, yaw, build)
		local a = math.rad(angle)
		junk.at({ math.sin(a) * r, 0, math.cos(a) * r }, { 0, yaw, 0 }, build)
	end
	at(40, 138, 30, function() -- una rueda de carro medio enterrada
		junk.cyl(6, 0.5, { 0, 0.55, 0 }, "6B4A2E", { rot = { 9, 0, 0 } })
		junk.cyl(4.7, 0.56, { 0, 0.56, 0 }, SOIL, { name = "Furrow", rot = { 9, 0, 0 } })
		for i = 0, 3 do
			junk.box({ 5, 0.3, 0.45 }, { 0, 0.85, 0 }, "6B4A2E", { rot = { 9, i * 45, 0 } })
		end
		junk.ball({ 1.2, 0.7, 1.2 }, { 0, 0.95, 0 }, "4B3828")
	end)
	at(118, 144, -20, function() -- una valla que no aguantó
		for i = 0, 3 do
			junk.plank({ -7 + i * 4.4, 0.35, math.sin(i * 2) * 1.2 }, { -5 + i * 4.4, 0.7, 4.6 }, 0.9, 0.3, "8A7C62")
		end
		junk.plank({ -8, 0.6, 1.6 }, { 8.4, 0.75, 2.6 }, 0.8, 0.35, "7D6B4C")
	end)
	at(193, 141, 75, function() -- un carrito de juguete, boca abajo
		junk.rbox({ 3.6, 1, 2.2 }, { 0, 0.75, 0 }, "8A4B24", { r = 0.4 })
		junk.pair("cyl", 1.1, 0.3, { 1.2, 1.35, 1.25 }, "2A2A35", { axis = "z" })
		junk.pair("cyl", 1.1, 0.3, { 1.2, 1.35, -1.25 }, "2A2A35", { axis = "z" })
		junk.rod({ -1.8, 0.5, 0 }, { -4.4, 0.35, 0.8 }, 0.22, "444B5C")
	end)
	at(275, 139, 10, function() -- tejas y una veleta
		for i = 0, 6 do
			junk.box(
				{ 1.8, 0.22, 1.3 },
				{ math.sin(i * 2.3) * 4.4, 0.4, math.cos(i * 1.7) * 3 },
				i % 2 == 0 and "4A4650" or "57525E",
				{ rot = { math.sin(i) * 8, i * 50, math.cos(i) * 8 }, d = i > 4 }
			)
		end
		junk.rod({ -2, 0.4, -1 }, { 2.4, 0.9, 1.4 }, 0.25, "2A2A35")
	end)
	-- Zapatos sueltos. De tallas distintas.
	for i, p in { { 12, 104 }, { 77, 126 }, { 140, 110 }, { 232, 122 }, { 287, 98 }, { 351, 131 } } do
		at(p[1], p[2], i * 77, function()
			local s = 0.75 + i % 3 * 0.25
			junk.ball({ 1 * s, 0.8 * s, 2.1 * s }, { 0, 0.5, 0 }, i % 2 == 0 and "5A2E2A" or "3A3A5C")
			junk.cyl(0.95 * s, 0.8 * s, { 0, 0.85 * s, 0.45 * s }, i % 2 == 0 and "5A2E2A" or "3A3A5C")
			junk.cyl(0.66 * s, 0.1, { 0, 1.27 * s, 0.45 * s }, "17121A", { d = true })
		end)
	end
	-- Piedras y matas en el borde
	for i = 1, 26 do
		local a, r = rng:NextNumber(0, 360), rng:NextNumber(112, 158)
		at(a, r, rng:NextNumber(0, 360), function()
			if i % 3 == 0 then
				local s = rng:NextNumber(0.8, 1.6)
				junk.ball({ 2 * s, 0.9 * s, 1.5 * s }, { 0, 0.4, 0 }, "8F8B7E")
				junk.ball({ 1 * s, 0.6 * s, 0.9 * s }, { 1.3 * s, 0.35, 0.5 * s }, "7D7A6E", { d = true })
			else
				for blade = -1, 1 do
					junk.horn(
						{ blade * 0.35, 0.1, 0 },
						{ blade * 1.1, 1.5 + (blade == 0 and 0.6 or 0), rng:NextNumber(-0.5, 0.5) },
						0.42,
						0.16,
						blade == 0 and "8E9A3C" or "A9AC52",
						{ n = 1, d = blade == 1 }
					)
				end
			end
		end)
	end
	put(junk, CFrame.new())

	---------------------------------------------------------------- El recreo: un columpio y una rayuela
	-- El columpio de la derecha se mueve solo (Night.luau). La rayuela tiene ocho casillas, y la octava está tachada.
	local play = Layout.Playground
	local k = Kit.new("SwingSet")
	k.mirror(function(s)
		k.rod({ s * 8, 0, -3 }, { s * 7, 13, 0 }, 0.7, "6B4A2E")
		k.rod({ s * 8, 0, 3 }, { s * 7, 13, 0 }, 0.7, "6B4A2E")
		k.rod({ s * 7.7, 4, -2 }, { s * 7.7, 4, 2 }, 0.5, "4B3828")
	end)
	k.rod({ -7.8, 13, 0 }, { 7.8, 13, 0 }, 0.8, "4B3828")
	put(k, play, scenery)
	for s = -1, 1, 2 do
		local seat = Kit.new("Swing")
		-- El origen del modelo es la barra: gira alrededor de ella.
		seat.ball(0.5, { 0, 0, 0 }, "2A2A35", { name = "Hub" })
		seat.pair("cyl", 0.16, 9.4, { 1.3, -4.7, 0 }, "C2A878")
		seat.box({ 3.4, 0.35, 1.5 }, { 0, -9.4, 0 }, "8A5733")
		seat.model:SetAttribute("Sways", s > 0)
		put(seat, play * CFrame.new(s * 3.5, 12.7, 0), scenery)
	end
	local chalk = Kit.new("Hopscotch")
	local cells = Layout.Hopscotch
	for i, cell in cells do
		local at = play:PointToObjectSpace(cell.Position)
		chalk.box({ 3.6, 0.1, 3.6 }, { at.X, 0.3, at.Z }, CHALK, { name = "Chalk" .. i })
	end
	chalk.plank({ -2, 0.4, -27.6 }, { 2, 0.4, -30.6 }, 0.5, 0.12, "4B3828")
	chalk.plank({ -1.8, 0.42, -30.8 }, { 1.9, 0.42, -27.4 }, 0.5, 0.12, "4B3828")
	local model = put(chalk, play)
	for i in cells do
		local label = textLabel(
			surface(model:FindFirstChild("Chalk" .. i), roblox.Enum.NormalId.Top),
			"Number",
			tostring(i),
			UDim2.fromScale(0.9, 0.9),
			UDim2.fromScale(0.05, 0.05),
			Color3.fromHex("4B3828")
		)
		label:FindFirstChildOfClass("UIStroke"):Destroy()
	end

	---------------------------------------------------------------- Los encargos
	-- La campana del granero: un marco, una cuerda a la que solo se llega saltando y la campana, que mueve el cliente.
	do
		local frame = Kit.new("BellFrame")
		local at = CFrame.lookAt(Layout.Places.Barn[1], Vector3.zero)
		frame.mirror(function(s)
			frame.rod({ s * 4.6, 0, 0 }, { s * 4, 14, 0 }, 0.9, "6B4A2E")
			frame.rod({ s * 4.4, 0, 2.6 }, { s * 4.2, 7, 0.1 }, 0.5, "4B3828")
			frame.box({ 1.8, 0.8, 1.8 }, { s * 4.6, 0.4, 0 }, "7F888D")
		end)
		frame.rod({ -5, 14, 0 }, { 5, 13.8, 0 }, 0.9, "4B3828")
		frame.plank({ -5.4, 15, 0 }, { 5.4, 14.8, 0 }, 2.6, 0.4, "4A4650")
		put(frame, at, scenery)
		local bell = Kit.new("BarnBell")
		bell.ball(0.6, { 0, 0, 0 }, "2A2A35", { name = "Hub" })
		bell.cyl(1.6, 0.8, { 0, -0.7, 0 }, "A87D2C")
		bell.cyl(2.3, 1.3, { 0, -1.6, 0 }, "C79A3C")
		bell.cyl(3.1, 0.6, { 0, -2.4, 0 }, "A87D2C")
		bell.ball(0.9, { 0, -2.8, 0 }, "2A2A35")
		bell.limb({ { 0, -2.8, 0 }, { 0.15, -4.6, 0 }, { 0, -6.4, 0 } }, 0.22, 0.22, "C2A878")
		bell.ball({ 0.6, 0.8, 0.6 }, { 0, -6.6, 0 }, "C2A878")
		put(bell, at * CFrame.new(0, 13.4, 0), scenery)
	end
	-- El gallinero de June. La puerta, abierta.
	do
		local coop = Kit.new("Coop")
		coop.pair("box", { 0.6, 2.4, 0.6 }, { 2.6, 1.2, 1.8 }, "4B3828")
		coop.pair("box", { 0.6, 2.4, 0.6 }, { 2.6, 1.2, -1.8 }, "4B3828")
		coop.box({ 6.4, 4, 4.6 }, { 0, 4.3, 0 }, "B23A30")
		coop.plank({ -3.7, 6, 0 }, { 0, 8.3, 0 }, 5.6, 0.4, "4A4650")
		coop.plank({ 3.7, 6, 0 }, { 0, 8.3, 0 }, 5.6, 0.4, "57525E")
		coop.box({ 1.8, 2.3, 0.2 }, { 0.8, 3.7, -2.3 }, "17121A")
		coop.at({ 1.7, 3.7, -2.4 }, { 0, -115, 0 }, function()
			coop.box({ 1.8, 2.3, 0.2 }, { -0.9, 0, 0 }, "8E2B24")
		end)
		coop.plank({ 0.8, 2.6, -2.3 }, { 0.8, 0.2, -6 }, 1.5, 0.2, "8A7C62")
		for i = 0, 3 do
			coop.box({ 1.4, 0.16, 0.16 }, { 0.8, 2.2 - i * 0.6, -3 - i * 0.92 }, "4B3828", { d = true })
		end
		coop.box({ 1.8, 1, 0.2 }, { -1.7, 4.9, -2.35 }, "E9E2D0")
		for i = 0, 6 do
			coop.ball({ 0.5, 0.12, 0.9 }, { -2 + i * 0.9, 0.3, -5 - i % 3 * 1.3 }, "F6EFDC", { rot = { 0, i * 50, 0 }, d = i > 3 })
		end
		put(coop, CFrame.lookAt(Layout.Places.Coop[1], Vector3.zero), scenery)
	end
	-- El teléfono de la casa, en una silla, en el porche de nadie. El cable no va a ninguna parte.
	do
		local phone = Kit.new("Telephone")
		phone.box({ 2.6, 0.4, 2.6 }, { 0, 2.5, 0 }, "6B4A2E")
		phone.pair("box", { 0.35, 2.4, 0.35 }, { 1.1, 1.2, 1.1 }, "4B3828")
		phone.pair("box", { 0.35, 2.4, 0.35 }, { 1.1, 1.2, -1.1 }, "4B3828")
		phone.pair("box", { 0.35, 3.4, 0.35 }, { 1.1, 4.2, 1.2 }, "4B3828")
		phone.box({ 2.5, 1, 0.25 }, { 0, 5.2, 1.2 }, "6B4A2E")
		phone.box({ 1.6, 0.6, 1.3 }, { 0, 3, -0.1 }, "17121A")
		phone.wedge({ 1.6, 0.6, 1.1 }, { 0, 3.5, 0 }, "17121A")
		phone.cyl(0.9, 0.14, { 0, 3.45, -0.55 }, "F2E6C9", { axis = "z", rot = { -30, 0, 0 } })
		phone.rod({ -0.95, 3.95, 0.1 }, { 0.95, 3.95, 0.1 }, 0.3, "17121A")
		phone.pair("ball", { 0.6, 0.5, 0.6 }, { 0.95, 3.8, 0.1 }, "17121A")
		phone.limb({ { 0.8, 3, 0.2 }, { 1.9, 1.6, 0.4 }, { 1.6, 0.3, 1.6 }, { 3.4, 0.3, 3 } }, 0.14, 0.14, "2A2A35")
		put(phone, CFrame.lookAt(Layout.Places.House[1], Vector3.zero), scenery)
	end
	return total
end
