--!nocheck
-- Genera assets/Map.rbxm: el campo, las 8 parcelas y el paisaje.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")
local load = require("../tests/load")
local Layout, Config = load("Layout"), load("Config")
local Instance, Vector3, CFrame, Color3, Enum, UDim2, UDim =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum, roblox.UDim2, roblox.UDim
local Random = require("../tests/Random")
local rng = Random.new(42)

local map = Instance.new("Folder")
map.Name = "Map"
local SOLID = { collide = true, query = true }
local function solid(extra)
	local t = table.clone(SOLID)
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

-- Coloca un modelo de Kit en el mundo y lo deja como piezas sueltas ancladas.
local function place(k, cf, parent)
	for _, p in k.model:GetChildren() do
		p.CFrame = cf * p.CFrame
	end
	k.model.Parent = parent
	return k.model
end

---------------------------------------------------------------- Suelo
local ground = Kit.new("Ground")
ground.box({ 900, 8, 900 }, { 0, -4, 0 }, "6CC551", solid({ mat = "Grass", name = "Grass" }))
ground.cyl(Config.FieldRadius * 2 + 12, 0.16, { 0, 0.06, 0 }, "8FD16A", { name = "FieldEdge" })
ground.cyl(Config.FieldRadius * 2, 0.2, { 0, 0.1, 0 }, "D9BC74", { name = "Field" })
ground.cyl(210, 0.24, { 0, 0.13, 0 }, "CDAA60", { name = "FieldInner" })
ground.cyl(112, 0.28, { 0, 0.16, 0 }, "BF9A53", { name = "FieldCore" })
-- Marcas de remolino en la tierra
for ring = 1, 3 do
	for i = 0, 11 do
		local a = math.rad(i * 30 + ring * 11)
		local r = 34 + ring * 32
		ground.box(
			{ 13, 0.1, 1.6 },
			{ math.cos(a) * r, 0.34, math.sin(a) * r },
			"B08B48",
			{ rot = { 0, -math.deg(a) + 78, 0 } }
		)
	end
end
-- «Land» es un modelo para que un solo contorno de tinta rodee el terreno y las colinas.
local land = Instance.new("Model")
land.Name = "Land"
land.Parent = map
place(ground, CFrame.new(), land)

---------------------------------------------------------------- Parcelas
local COLORS = { "red", "orange", "yellow", "lime", "teal", "sky", "purple", "pink" }
local function textLabel(parent, name, text, size, position, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = roblox.Font.new(roblox.Font.fromEnum(Enum.Font.GrenzeGotisch).Family, Enum.FontWeight.Bold)
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Size = size
	label.Position = position or UDim2.new()
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("2B211C")
	stroke.Thickness = 3
	stroke.Parent = label
	return label
end
local function surface(part, face)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 28
	gui.LightInfluence = 0
	gui.Parent = part
	return gui
end

local yards = Instance.new("Model")
yards.Name = "Yards"
yards.Parent = map
for index = 1, Config.MaxPlayers do
	local color = COLORS[index]
	local yard = Instance.new("Model")
	yard.Name = "Yard" .. index
	yard:SetAttribute("Slots", 0)
	yard:SetAttribute("Owner", 0)
	local cf = Layout.yardCFrame(index)
	local half = Config.YardSize / 2

	local base = Kit.new("Base")
	base.box({ 56, 0.5, 56 }, { 0, 0.25, 0 }, "F0E2C0", solid({ name = "Floor" }))
	base.box({ 14, 0.3, 34 }, { 0, 0.15, -half - 15 }, "E5CF9C", { name = "Path" })
	base.box({ 56, 0.12, 14 }, { 0, 0.55, -20.5 }, color, { name = "Front", tr = 0.35 })
	-- Valla baja: se ve el tornado y no se queda nadie atascado.
	for side = -1, 1, 2 do
		for i = 0, 4 do
			base.box({ 1.2, 4.2, 1.2 }, { side * half, 2.1, -half + i * 14 }, "white", solid())
			base.ball({ 1.7, 1.1, 1.7 }, { side * half, 4.4, -half + i * 14 }, color, { d = true })
		end
		base.box({ 0.6, 0.9, 56 }, { side * half, 3.1, 0 }, color, solid())
		base.box({ 0.6, 0.9, 56 }, { side * half, 1.5, 0 }, color, solid())
		base.box({ 19, 0.9, 0.6 }, { side * 18.5, 3.1, -half }, color, solid())
		base.box({ 19, 0.9, 0.6 }, { side * 18.5, 1.5, -half }, color, solid())
	end
	base.box({ 56, 0.9, 0.6 }, { 0, 3.1, half }, color, solid())
	base.box({ 56, 0.9, 0.6 }, { 0, 1.5, half }, color, solid())
	-- Arco de entrada
	local beam, iron = "6B4A2E", "2A2A35"
	-- Un farol de hierro: jaula, tejadillo y argolla. El cliente enciende la pieza "Lamp" al anochecer.
	local function lantern(x, y, z)
		base.ball({ 2.1, 2.7, 2.1 }, { x, y, z }, "FFF0C2", { name = "Lamp" })
		base.cyl(2.3, 0.4, { x, y - 1.45, z }, iron)
		base.ball({ 2.9, 1.5, 2.9 }, { x, y + 1.5, z }, iron)
		base.ball({ 0.7, 0.9, 0.7 }, { x, y + 2.4, z }, iron, { d = true })
		for bar = 0, 2 do
			local a = math.rad(bar * 120 + 90)
			base.cyl(0.2, 2.8, { x + math.cos(a) * 1.05, y, z + math.sin(a) * 1.05 }, iron, { d = true })
		end
	end
	for side = -1, 1, 2 do
		-- Postes de madera del arco, con riostra y brazo para el farol
		base.cyl(1.9, 16, { side * 9.6, 8, -half }, beam, solid())
		base.cyl(2.5, 1.2, { side * 9.6, 0.9, -half }, "4B3828")
		base.ball({ 2.4, 1.4, 2.4 }, { side * 9.6, 16.2, -half }, "4B3828")
		base.plank({ side * 9.6, 13, -half }, { side * 6.4, 16, -half }, 0.7, 0.7, "4B3828")
		base.limb(
			{ { side * 9.6, 14.6, -half }, { side * 12.6, 15.2, -half }, { side * 13.3, 14.4, -half } },
			0.45,
			0.3,
			iron
		)
		lantern(side * 13.3, 11.6, -half)
		-- Farol del fondo, en su poste
		base.cyl(0.8, 11, { side * (half - 1), 5.5, half - 1 }, iron, solid())
		base.cyl(1.6, 1, { side * (half - 1), 0.9, half - 1 }, iron)
		lantern(side * (half - 1), 12.4, half - 1)
	end
	place(base, cf, yard)

	-- Las normas de la granja: el tutorial es un cartel clavado en la entrada.
	local rules = Kit.new("Rules")
	rules.pair("cyl", 0.7, 9, { 5, 4.5, 0 }, "6B4A2E", solid())
	rules.box({ 12, 7.4, 0.5 }, { 0, 5.6, -0.4 }, "E9D3A0", { name = "Board" })
	rules.box({ 12.6, 0.5, 0.7 }, { 0, 9.4, -0.4 }, "6B4A2E")
	rules.box({ 12.6, 0.5, 0.7 }, { 0, 1.8, -0.4 }, "6B4A2E")
	rules.pair("ball", { 0.4, 0.4, 0.3 }, { 5.6, 8.7, -0.7 }, "7D7F82")
	-- Tejadillo, y algo que lo ha arañado
	rules.box({ 13.6, 0.35, 1.7 }, { 0, 10.2, -0.9 }, "4B3828", { rot = { -24, 0, 0 } })
	for i = 0, 2 do
		rules.plank({ 4.2 + i * 0.6, 4.6, -0.68 }, { 3.4 + i * 0.6, 2.2, -0.68 }, 0.14, 0.1, "2A1C16")
	end
	rules.ball({ 0.9, 1, 1.7 }, { -4.6, 11.2, -0.6 }, "14141C", { rot = { 20, 0, 0 } })
	rules.ball(0.75, { -4.6, 11.9, -1.2 }, "14141C")
	rules.horn({ -4.6, 11.9, -1.5 }, { -4.6, 11.75, -2.1 }, 0.3, 0.12, "4A4438", { n = 2 })
	place(rules, cf * CFrame.new(-19, 0, -half - 7) * CFrame.Angles(0, math.rad(180 - 24), 0), yard)
	local paper = surface(rules.model:FindFirstChild("Board"), Enum.NormalId.Front)
	local ink = Color3.fromHex("4A1F1A")
	for row, line in
		{
			{ "RULES OF THE FARM", 0.02, 0.17 },
			{ "1. When the EYE opens, DON'T MOVE.", 0.22, 0.12 },
			{ "2. Never look away from the scarecrow.", 0.36, 0.12 },
			{ "3. Name spelled wrong? DROP IT.", 0.5, 0.12 },
			{ "4. Stay where the lights are on.", 0.64, 0.12 },
			{ "5. There is no fourth scarecrow.", 0.78, 0.12 },
		}
	do
		local label = textLabel(
			paper,
			"Line" .. row,
			line[1],
			UDim2.fromScale(0.92, line[3]),
			UDim2.fromScale(0.04, line[2]),
			ink
		)
		label:FindFirstChildOfClass("UIStroke"):Destroy()
		if row > 1 then
			label.TextXAlignment = Enum.TextXAlignment.Left
		end
	end

	local sign = Kit.new("SignHolder")
	sign.box({ 21, 5, 0.9 }, { 0, 12.6, -half }, color, { name = "Sign" })
	sign.box({ 22, 0.8, 1.2 }, { 0, 15.3, -half }, "white")
	sign.box({ 22, 0.8, 1.2 }, { 0, 9.9, -half }, "white")
	sign.pair("ball", { 0.8, 0.8, 0.5 }, { 9.7, 14.4, -half - 0.5 }, "gold")
	sign.pair("ball", { 0.8, 0.8, 0.5 }, { 9.7, 10.8, -half - 0.5 }, "gold")
	place(sign, cf, yard)
	-- El texto va en la cara que mira al tornado; el servidor pone el nombre del dueño.
	textLabel(
		surface(sign.model:FindFirstChild("Sign"), Enum.NormalId.Front),
		"Name",
		"Free Yard",
		UDim2.fromScale(0.94, 0.8),
		UDim2.fromScale(0.03, 0.1)
	)

	local pads = Instance.new("Folder")
	pads.Name = "Pads"
	pads.Parent = yard
	for slot = 1, Config.MaxSlots do
		local offset = Layout.slotOffset(slot)
		local pad = Instance.new("Part")
		pad.Shape = Enum.PartType.Cylinder
		pad.Size = Vector3.new(0.4, 7.6, 7.6)
		Kit.finish(pad, { 0, 0, 0 }, "FFE9B8", { name = "Pad" .. slot })
		pad.CFrame = cf * CFrame.new(offset.X, 0.7, offset.Z) * CFrame.Angles(0, 0, math.rad(90))
		pad:SetAttribute("Slot", slot)
		pad.Parent = pads
	end

	local jar = Kit.new("Jar")
	local j = Layout.JarOffset
	jar.cyl(9, 0.4, { j.X, 0.75, j.Z }, "green", { mat = "Neon", tr = 0.2 })
	local jz = j.Z + 6
	jar.cyl(5.4, 4, { j.X, 3.3, jz }, "ice", { tr = 0.55 })
	jar.ball({ 5.4, 1.8, 5.4 }, { j.X, 1.6, jz }, "ice", { tr = 0.4 })
	jar.ball({ 5.4, 2, 5.4 }, { j.X, 5.2, jz }, "ice", { tr = 0.55 })
	jar.cyl(4, 0.5, { j.X, 6.1, jz }, "D9A018")
	jar.cyl(4.3, 0.9, { j.X, 6.7, jz }, "gold")
	jar.cyl(4.36, 0.2, { j.X, 6.7, jz }, "E09A10")
	jar.ball({ 4.6, 2.8, 4.6 }, { j.X, 2.4, jz }, "3FAE55")
	for i = 0, 6 do
		local a = i * 2.4
		local rot = { math.sin(i * 3) * 30, i * 50, math.cos(i * 5) * 28 }
		jar.box(
			{ 1.9, 0.14, 0.95 },
			{ j.X + math.cos(a) * 1.1, 2.9 + i * 0.27, jz + math.sin(a) * 1.1 },
			i % 2 == 0 and "9BE33B" or "54C467",
			{ rot = rot, d = i > 2 }
		)
	end
	for i = 0, 3 do
		jar.cyl(
			1,
			0.2,
			{ j.X + math.cos(i * 1.7) * 2.9, 0.95, jz - 1.8 + math.sin(i * 1.7) * 1.2 },
			"gold",
			{ rot = { 0, 0, i * 8 }, d = true }
		)
	end
	-- Etiqueta con cara de ahorrador
	jar.rbox({ 3, 1.9, 0.2 }, { j.X, 3.7, jz - 2.72 }, "FFF3DC", { r = 0.5, axis = "z" })
	jar.eyes({ j.X, 3.9, jz - 2.95 }, 0.9, 1.05, { odd = 1.12 })
	jar.mouth({ j.X, 3.05, jz - 2.9 }, 0.8, { open = 0.45 })
	place(jar, cf, yard)

	local trainer = Kit.new("Trainer")
	local t = Layout.TrainerOffset
	trainer.cyl(9, 0.4, { t.X, 0.75, t.Z }, "gold", { mat = "Neon", tr = 0.2 })
	local tz = t.Z + 6.4
	trainer.rbox({ 9.6, 0.8, 2.6 }, { t.X, 0.9, tz }, "2A2A35", { r = 0.5 })
	for side = -1, 1, 2 do
		trainer.cyl(1.1, 8, { t.X + side * 3.9, 4.6, tz }, "D92F2C")
		trainer.cyl(1.5, 0.7, { t.X + side * 3.9, 1.5, tz }, "8E97A6")
		trainer.ball({ 1.6, 1.4, 1.6 }, { t.X + side * 3.9, 8.7, tz }, "gold")
		-- Pesas apiladas a los lados
		trainer.cyl(2.2, 0.6, { t.X + side * 5.4, 1.7, tz - 0.4 }, "444B5C", { axis = "x", d = true })
		trainer.cyl(1.5, 0.7, { t.X + side * 5.5, 1.7, tz - 0.4 }, "yellow", { axis = "x", d = true })
	end
	trainer.cyl(0.8, 8, { t.X, 8.6, tz }, "steel", { axis = "x" })
	trainer.rod({ t.X, 8.5, tz }, { t.X, 6.9, tz - 0.2 }, 0.3, "8E97A6")
	-- Saco de boxeo remendado
	trainer.ball({ 3, 1.8, 3 }, { t.X, 6.2, tz - 0.3 }, "C62A2A")
	trainer.cyl(3, 3, { t.X, 4.6, tz - 0.3 }, "D92F2C")
	trainer.ball({ 3, 1.8, 3 }, { t.X, 3.1, tz - 0.3 }, "B92222")
	trainer.cyl(3.08, 0.35, { t.X, 5.9, tz - 0.3 }, "2A2A35")
	trainer.cyl(3.08, 0.35, { t.X, 3.3, tz - 0.3 }, "2A2A35")
	trainer.box({ 1, 0.5, 0.15 }, { t.X + 0.9, 3.9, tz - 1.62 }, "E3E9F0", { rot = { 0, -34, 20 } })
	trainer.eyes({ t.X, 5.1, tz - 1.6 }, 0.95, 1.1, { lid = "D92F2C", drop = 0.35, tilt = 14 })
	trainer.mouth({ t.X, 4.15, tz - 1.75 }, 0.9, { open = 0.4, teeth = true })
	place(trainer, cf, yard)
	yard.Parent = yards
end

---------------------------------------------------------------- Paisaje
local scenery = Instance.new("Model")
scenery.Name = "Scenery"
scenery.Parent = map
-- El maíz va aparte: perfilado de lejos sería una mancha negra.
local fields = Instance.new("Folder")
fields.Name = "Fields"
fields.Parent = map

local HOLE = "17121A"
-- Copa redonda, raíces y, en alguno, un hueco que de noche mira.
local function tree(x, z, s, haunted)
	local k = Kit.new("Tree")
	k.cyl(2 * s, 9 * s, { 0, 4.5 * s, 0 }, "7A4E2E", solid())
	k.rod({ 0, 5.6 * s, 0 }, { 3 * s, 9 * s, 0.5 * s }, 0.9 * s, "7A4E2E", { d = true })
	k.ball({ 4.4 * s, 2 * s, 3.8 * s }, { 0, 0.3 * s, 0 }, "6B4426")
	k.ball(9.8 * s, { 0, 11 * s, 0 }, "349A4A")
	k.ball(7.6 * s, { 2.6 * s, 14.2 * s, 1 * s }, "54C467")
	k.ball(7 * s, { -2.8 * s, 13 * s, -1.2 * s }, "3FAE55")
	k.ball(4.8 * s, { 0.2 * s, 16.8 * s, -0.6 * s }, "6BD37C", { d = true })
	if haunted then
		k.pair("ball", { 0.75 * s, 0.95 * s, 0.6 * s }, { 0.5 * s, 5.4 * s, -0.85 * s }, HOLE)
		k.pair("ball", { 0.3 * s, 0.36 * s, 0.4 * s }, { 0.5 * s, 5.35 * s, -1 * s }, HOLE, { name = "Eye" })
		k.ball({ 1.3 * s, 1.1 * s, 0.6 * s }, { 0, 3.8 * s, -0.85 * s }, HOLE)
	end
	place(
		k,
		CFrame.lookAt(Vector3.new(x, 0, z), Vector3.zero) * CFrame.Angles(0, haunted and 0 or rng:NextNumber(0, 6), 0),
		scenery
	)
end
-- Manos que salen de la tierra
local function deadTree(x, z, s, haunted)
	local k = Kit.new("DeadTree")
	local bark, dark = "4B4048", "3B3239"
	k.cyl(1.6 * s, 6 * s, { 0, 3 * s, 0 }, bark, solid())
	k.ball({ 3.6 * s, 2.4 * s, 3.2 * s }, { 0, 0.3 * s, 0 }, dark)
	k.horn({ 0, 1.5 * s, 0 }, { 0.3 * s, 11 * s, 0 }, 2.2 * s, 1.5 * s, bark, { n = 2 })
	for i, b in { { 5.6, 17, 0.6 }, { -5.2, 16, 1.2 }, { 1, 18.5, -3.2 }, { -1.6, 15.6, 3.6 } } do
		local elbow = { b[1] * 0.55 * s, (10 + i * 0.7) * s, b[3] * 0.6 * s }
		k.rod({ 0.2 * s, (8 + i * 0.6) * s, 0 }, elbow, 0.95 * s, bark)
		k.horn(
			elbow,
			{ b[1] * s, b[2] * s, b[3] * s },
			0.95 * s,
			0.22 * s,
			i % 2 == 0 and dark or bark,
			{ n = 3, bend = { b[1] * 0.12 * s, 0, 0 } }
		)
	end
	k.horn({ 3.4 * s, 13 * s, 0.4 * s }, { 6.8 * s, 14 * s, -1 * s }, 0.5 * s, 0.2 * s, dark, { n = 1, d = true })
	k.horn({ -3.2 * s, 12.8 * s, 0.8 * s }, { -6.8 * s, 13.4 * s, 0 }, 0.5 * s, 0.2 * s, dark, { n = 1, d = true })
	if haunted then
		k.pair("ball", { 0.8 * s, 1 * s, 0.6 * s }, { 0.5 * s, 6 * s, -0.9 * s }, HOLE)
		k.pair("ball", { 0.3 * s, 0.4 * s, 0.4 * s }, { 0.5 * s, 5.95 * s, -1.08 * s }, HOLE, { name = "Eye" })
		k.ball({ 1.2 * s, 1.9 * s, 0.7 * s }, { 0.05 * s, 4 * s, -0.85 * s }, HOLE)
	end
	place(
		k,
		CFrame.lookAt(Vector3.new(x, 0, z), Vector3.zero) * CFrame.Angles(0, haunted and 0 or rng:NextNumber(0, 6), 0),
		scenery
	)
end
-- Tres zarpazos paralelos
local function gouge(k, x, y, z, s)
	for i = 0, 2 do
		k.plank({ x + i * s * 0.7, y, z }, { x - s * 1.3 + i * s * 0.7, y - s * 4, z }, s * 0.28, 0.2, "2A1512")
	end
end
local function crow(k, p, yaw)
	k.at(p, { 0, yaw, 0 }, function()
		k.ball({ 0.9, 1, 1.8 }, { 0, 0.55, 0 }, "14141C", { rot = { 24, 0, 0 } })
		k.ball(0.78, { 0, 1.25, -0.65 }, "14141C")
		k.horn({ 0, 1.25, -0.95 }, { 0, 1.1, -1.6 }, 0.32, 0.12, "4A4438", { n = 2 })
		k.ball({ 0.66, 0.2, 0.2 }, { 0, 1.35, -0.92 }, HOLE, { name = "Eye" })
	end)
end

-- Granero con tejado quebrado, un portón descolgado y los ojos en el pajar
local function barn(cf)
	local k = Kit.new("Barn")
	local red, dark, trim = "B23A30", "8E2B24", "E9E2D0"
	k.box({ 26, 14, 34 }, { 0, 7, 0 }, red, solid({ mat = "WoodPlanks" }))
	k.box({ 26.6, 1.4, 34.6 }, { 0, 0.7, 0 }, "6E6A66")
	k.box({ 19.4, 6, 33.6 }, { 0, 16.2, 0 }, red, { mat = "WoodPlanks" })
	k.pair("wedge", { 33.6, 5, 3.4 }, { 11.4, 16.4, 0 }, red, { rot = { 0, -90, 0 }, mat = "WoodPlanks" })
	k.box({ 9, 3, 33.6 }, { 0, 20.3, 0 }, red, { mat = "WoodPlanks" })
	for s = -1, 1, 2 do
		-- Dos aguas por lado; la de la derecha, vencida
		k.plank({ s * 14.6, 13.2, 0 }, { s * 9.4, 20.4, 0 }, 37, 1.1, "4A4650")
		k.plank({ s * 9.8, 20, 0 }, { 0, 24.6 - (s > 0 and 0.6 or 0), 0 }, 37.6, 1.1, "57525E")
		k.box({ 1.2, 14, 1.2 }, { s * 13, 7, -17 }, trim)
		k.plank({ s * 13.6, 14, -17.3 }, { s * 9.2, 20, -17.3 }, 0.8, 1, trim)
		k.plank({ s * 9.2, 20, -17.3 }, { 0, 24, -17.3 }, 0.8, 1, trim)
		-- Hojas del portón en aspa
		k.at(
			{ s * 5.4, 0, -17.6 - (s > 0 and 1.6 or 0) },
			{ s > 0 and 0 or 0, s > 0 and 24 or 0, s > 0 and -5 or 0 },
			function()
				k.box({ 5, 10, 0.5 }, { -s * 2.6, 5.2, 0 }, dark, { mat = "WoodPlanks" })
				k.box({ 5.2, 0.8, 0.8 }, { -s * 2.6, 9.9, 0 }, trim)
				k.box({ 5.2, 0.8, 0.8 }, { -s * 2.6, 0.6, 0 }, trim)
				k.plank({ -s * 0.3, 0.8, -0.1 }, { -s * 4.9, 9.7, -0.1 }, 0.8, 0.8, trim)
				k.plank({ -s * 4.9, 0.8, -0.15 }, { -s * 0.3, 9.7, -0.15 }, 0.8, 0.8, trim)
			end
		)
		k.box({ 2.6, 3, 0.4 }, { s * 9.6, 7.5, -17.2 }, HOLE)
		k.plank({ s * 9.6 - 1.7, 6.6, -17.6 }, { s * 9.6 + 1.7, 8.2, -17.6 }, 0.4, 0.7, "7D6B4C")
	end
	k.box({ 10, 10.4, 0.4 }, { 0, 5.2, -17.1 }, HOLE)
	k.box({ 12, 0.9, 1 }, { 0, 10.9, -17.5 }, "2A2A35")
	-- Pajar: la boca de la que salen los ojos
	k.rbox({ 8.4, 6, 0.5 }, { 0, 16.4, -17 }, trim, { r = 2, axis = "z" })
	k.rbox({ 7.2, 4.8, 0.7 }, { 0, 16.4, -17.1 }, HOLE, { r = 1.7, axis = "z" })
	k.eyes({ 0, 16.6, -17.3 }, 2.8, 3.2, { lid = dark, drop = 0.4, tilt = 14 })
	for i = -2, 2 do
		k.plank({ i * 1.2, 14.2, -17.4 }, { i * 1.6 + 0.3, 12 - math.abs(i) * -0.5, -18.2 }, 0.3, 0.3, "D9B44A")
	end
	k.plank({ 0, 23.4, -17 }, { 0, 23.4, -21 }, 0.7, 0.7, "4B3828")
	k.limb({ { 0, 23.2, -20.6 }, { 0.3, 18.6, -20.6 } }, 0.2, 0.2, "C2A878")
	k.horn({ 0.3, 18.6, -20.6 }, { 0.3, 16.8, -21.2 }, 0.5, 0.2, "7D7F82", { n = 3 })
	gouge(k, 9, 13, -17.2, 1.2)
	-- Veleta y tablas que faltan
	k.box({ 3, 2.6, 3 }, { 0, 25.6, 4 }, trim)
	k.wedge({ 4, 1.8, 2.1 }, { 0, 27.8, 2.95 }, "4A4650")
	k.wedge({ 4, 1.8, 2.1 }, { 0, 27.8, 5.05 }, "4A4650", { rot = { 0, 180, 0 } })
	k.rod({ 0, 28.4, 4 }, { 0.5, 32, 4 }, 0.25, "2A2A35")
	k.plank({ -1.8, 31, 5 }, { 2.4, 31.3, 3 }, 0.2, 0.3, "2A2A35")
	crow(k, { -8, 21.4, -14 }, 20)
	crow(k, { 6.4, 22.3, -12 }, -30)
	place(k, cf, scenery)
end
local function silo(cf)
	local k = Kit.new("Silo")
	k.cyl(12, 28, { 0, 14, 0 }, "B9BEC8", solid({ mat = "Metal" }))
	for i = 0, 5 do
		k.cyl(12.5, 0.6, { 0, 2 + i * 5, 0 }, i == 3 and "8A4B24" or "7B8494")
	end
	k.ball({ 12.4, 11, 12.4 }, { 0, 28, 0 }, "9E3A2E")
	k.ball({ 3, 2, 3 }, { 0, 33.4, 0 }, "6E2A24")
	-- Escalera y churretes de óxido
	k.pair("box", { 0.3, 27, 0.3 }, { 1, 14, -6.5 }, "444B5C")
	for i = 0, 8 do
		k.box({ 2, 0.25, 0.25 }, { 0, 2 + i * 3, -6.5 }, "444B5C", { d = true })
	end
	for i, a in { 40, 74, -48, 120, -100 } do
		local x, z = math.sin(math.rad(a)) * 5.9, -math.cos(math.rad(a)) * 5.9
		k.ball({ 1.4, 7 + i % 3 * 2, 0.6 }, { x, 20 - i, z }, "8A4B24", { rot = { 0, -a, 0 } })
	end
	-- Tolva y un cobertizo pegado
	k.box({ 10, 7, 9 }, { 10, 3.5, 1 }, "7D6B4C", solid({ mat = "WoodPlanks" }))
	k.box({ 12, 0.7, 11 }, { 10.4, 7.8, 1 }, "4A4650", { rot = { 0, 0, -10 } })
	k.box({ 3.4, 5.4, 0.3 }, { 10, 2.8, -3.6 }, HOLE)
	k.eyes({ 10, 4, -3.8 }, 0.9, 1.1)
	crow(k, { 12, 7.9, -2 }, 10)
	place(k, cf, scenery)
end
-- El molino: torre de listones algo torcida. Las aspas son un modelo aparte que el cliente hace girar.
local function windmill(cf)
	local k = Kit.new("Windmill")
	k.cyl(12, 3, { 0, 1.5, 0 }, "7F888D", solid({ mat = "Slate" }))
	for i = 0, 4 do
		k.cyl(
			10.4 - i * 0.95,
			5,
			{ i * 0.16, 5 + i * 4.4, 0 },
			i % 2 == 0 and "D9CDB4" or "CDC0A6",
			i < 3 and solid() or {}
		)
		k.cyl(10.7 - i * 0.95, 0.5, { i * 0.16, 7.2 + i * 4.4, 0 }, "7D6B4C")
	end
	k.ball({ 8.6, 8, 8.6 }, { 0.8, 26, 0 }, "3E5C7A")
	k.ball({ 2, 1.4, 2 }, { 0.8, 30, 0 }, "2C4258")
	k.cyl(1.8, 4, { 0.8, 25, -4.6 }, "4B3828", { axis = "z" })
	-- Puerta y ventanas encendidas
	k.box({ 3.6, 5.6, 0.6 }, { 0, 5.4, -4.9 }, "4B3828")
	k.cyl(3.6, 0.6, { 0, 8.2, -4.9 }, "4B3828", { axis = "z" })
	k.ball(0.45, { 1.1, 5.4, -5.3 }, "gold")
	k.eyes({ 0.4, 16.4, -3.9 }, 1.9, 2.3, { lid = "CDC0A6", drop = 0.35, tilt = -12 })
	gouge(k, -2.6, 13, -4.3, 0.7)
	for i = 0, 5 do
		local a = i * 1.05
		k.ball({ 3, 2, 2.4 }, { math.cos(a) * 6.4, 0.7, math.sin(a) * 6.4 }, i % 2 == 0 and "5E8C3E" or "7F888D")
	end
	place(k, cf, scenery)
	local b = Kit.new("Blades")
	b.ball({ 2.4, 2.4, 1.8 }, { 0, 0, 0 }, "6E2A24", { name = "Hub" })
	for i = 0, 3 do
		b.at({ 0, 0, 0 }, { 0, 0, i * 90 }, function()
			local long = i == 2 and 8 or 14 -- una está partida
			b.box({ 0.5, long, 0.5 }, { 0, long / 2, 0 }, "4B3828")
			b.box({ 2.8, long - 3.4, 0.16 }, { 1.4, (long - 3.4) / 2 + 3, 0.1 }, i % 2 == 0 and "D8CBB0" or "C6B795")
			for bar = 0, i == 2 and 1 or 3 do
				b.box({ 3, 0.25, 0.3 }, { 1.4, 3.4 + bar * 3.2, 0 }, "4B3828")
			end
			if i == 2 then
				b.wedge({ 0.16, 2, 2.6 }, { 1.4, 8.4, 0.1 }, "D8CBB0", { rot = { 0, 90, 0 } })
			end
		end)
	end
	b.model:SetAttribute("Turn", true)
	place(b, cf * CFrame.new(0.8, 25, -7), scenery)
end
local function waterTower(cf)
	local k = Kit.new("WaterTower")
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		local x, z = math.cos(a), math.sin(a)
		k.cyl(1.4, 25, { x * 6.6, 12.5, z * 6.6 }, "6E655C", solid())
		k.cyl(2.6, 0.8, { x * 6.6, 0.4, z * 6.6 }, "7F888D")
		local n = math.rad(i * 90 + 135)
		local x2, z2 = math.cos(n), math.sin(n)
		k.rod({ x * 6.6, 2, z * 6.6 }, { x2 * 6.6, 12, z2 * 6.6 }, 0.4, "4F4841")
		k.rod({ x * 6.6, 12.5, z * 6.6 }, { x2 * 6.6, 22, z2 * 6.6 }, 0.4, "4F4841")
		k.rod({ x * 6.6, 12.2, z * 6.6 }, { x2 * 6.6, 12.2, z2 * 6.6 }, 0.6, "6E655C")
	end
	k.cyl(20, 0.8, { 0, 24.4, 0 }, "4B3828")
	k.cyl(17.4, 13, { 0, 31, 0 }, "8A6A48", solid({ mat = "WoodPlanks" }))
	for i = 0, 2 do
		k.cyl(17.9, 0.6, { 0, 26.4 + i * 4.4, 0 }, "444B5C")
	end
	for i = 0, 3 do
		k.cyl(19 - i * 4.6, 1.5, { 0, 38 + i * 1.35, 0 }, i % 2 == 0 and "4A4650" or "57525E")
	end
	k.ball({ 1.6, 1.4, 1.6 }, { 0, 43.4, 0 }, "8A4B24")
	k.cyl(1.6, 24, { 0, 12, 0 }, "5E6064")
	k.eyes({ 0, 33.4, -8.4 }, 4, 4.8, { lid = "8A6A48", drop = 0.35, tilt = -10 })
	k.mouth({ 0, 28.6, -8.7 }, 4.4, { open = 0.5, tongue = true, teeth = true })
	-- Gotea
	k.horn({ 3.6, 25.4, -8 }, { 3.7, 21.6, -8.2 }, 0.5, 0.2, "7FB4C9", { n = 3, tr = 0.3 })
	crow(k, { -6, 38.8, -5 }, 30)
	place(k, cf, scenery)
end
-- La casa. La luz del desván lleva años encendida.
local function house(cf)
	local k = Kit.new("House")
	local wall, dark, trim = "8C8577", "4A4650", "C9C0AC"
	k.box({ 24, 13, 20 }, { 0, 7.5, 0 }, wall, solid({ mat = "WoodPlanks" }))
	k.box({ 25, 1.6, 21 }, { 0, 0.8, 0 }, "5E5A55")
	k.box({ 12, 6, 18 }, { 0, 16, 0 }, wall, { mat = "WoodPlanks" })
	for s = -1, 1, 2 do
		k.plank({ s * 14, 13, 0 }, { 0, 24 - (s > 0 and 0.5 or 0), 0 }, 23, 1, s > 0 and dark or "57525E")
		k.plank({ s * 13.2, 13.6, -10.6 }, { 0, 23.6, -10.6 }, 0.7, 1, trim)
		-- Ventanas ciegas, tapiadas
		k.box({ 4.4, 5, 0.4 }, { s * 7.6, 8.4, -10.1 }, trim)
		k.box({ 3.6, 4.2, 0.5 }, { s * 7.6, 8.4, -10.2 }, HOLE)
		k.plank({ s * 7.6 - 2.6, 7.2, -10.6 }, { s * 7.6 + 2.6, 8.6 + s * 0.6, -10.6 }, 0.35, 0.9, "7D6B4C")
		k.plank({ s * 7.6 - 2.6, 10, -10.65 }, { s * 7.6 + 2.6, 9.4 - s * 0.5, -10.65 }, 0.35, 0.8, "6B5A3E")
		-- Porche
		k.cyl(0.9, 9, { s * 10.4, 5.8, -16 }, trim)
		k.plank({ s * 10.4, 3.8, -16 }, { s * 3.6, 3.8, -16 }, 0.4, 0.4, trim)
		for i = 0, 3 do
			k.box(
				{ 0.3, 2.4, 0.3 },
				{ s * (4.4 + i * 1.7), 2.8, -16 },
				trim,
				i == 2 and s > 0 and { rot = { 0, 0, 24 } } or nil
			)
		end
	end
	-- Frontón
	for i = 0, 3 do
		k.box({ 21 - i * 5.4, 2.4, 0.8 }, { 0, 14.8 + i * 2.2, -9.8 }, i % 2 == 0 and wall or "7E776A")
	end
	k.box({ 23, 0.8, 7 }, { 0, 1.4, -13.6 }, "6B5A3E", { mat = "WoodPlanks" })
	k.box({ 24, 0.6, 7.6 }, { 0, 10.9, -13.8 }, dark, { rot = { 9, 0, -2.5 } })
	k.box({ 6, 0.7, 2 }, { 0, 0.7, -18 }, "6B5A3E")
	-- La puerta, entreabierta
	k.box({ 4.6, 7.4, 0.4 }, { 0, 5.3, -10.1 }, trim)
	k.box({ 3.8, 6.8, 0.5 }, { 0, 5, -10.2 }, HOLE)
	k.at({ -1.9, 5, -10.4 }, { 0, 38, 0 }, function()
		k.box({ 3.6, 6.7, 0.35 }, { 1.8, 0, 0 }, "5A2E2A")
		k.ball(0.4, { 3.1, -0.2, -0.3 }, "gold")
	end)
	k.pair("ball", { 0.35, 0.4, 0.3 }, { 0.45, 6.4, -10.5 }, HOLE, { name = "Eye" })
	-- Desván
	k.cyl(4.4, 0.5, { 0, 18, -10.4 }, trim, { axis = "z" })
	k.cyl(3.6, 0.6, { 0, 18, -10.5 }, "FFC46B", { axis = "z", mat = "Neon", name = "Attic" })
	k.box({ 0.3, 3.6, 0.7 }, { 0, 18, -10.55 }, trim)
	k.box({ 3.6, 0.3, 0.7 }, { 0, 18, -10.55 }, trim)
	k.horn({ 0.75, 16.6, -10.85 }, { 0.8, 18.9, -10.85 }, 1.3, 0.8, HOLE, { n = 3 }) -- alguien asomado
	-- Chimenea
	k.box({ 3, 9, 3 }, { 7, 21, 3 }, "7A4A42", { mat = "Brick", rot = { 0, 0, 4 } })
	k.box({ 3.6, 0.8, 3.6 }, { 6.7, 25.6, 3 }, "5E3832", { rot = { 0, 0, 4 } })
	crow(k, { 5.6, 26, 3 }, 0)
	-- Mecedora en el porche
	k.at({ 6.8, 1.8, -14 }, { 0, -24, 0 }, function()
		k.box({ 2.4, 0.3, 2.2 }, { 0, 1.8, 0 }, "6B4426")
		k.box({ 2.4, 3, 0.3 }, { 0, 3.3, 1.1 }, "6B4426", { rot = { 12, 0, 0 } })
		k.mirror(function(s)
			k.limb({ { s * 1.1, 0.6, -1.7 }, { s * 1.1, 0.15, 0 }, { s * 1.1, 0.6, 1.8 } }, 0.25, 0.25, "4B3828")
			k.rod({ s * 1.1, 0.4, -0.8 }, { s * 1.1, 2.9, -0.8 }, 0.25, "4B3828")
		end)
	end)
	place(k, cf, scenery)
end

-- Cosas abandonadas entre los maizales
local function wreck(cf)
	local k = Kit.new("Wreck")
	local rust = "8A4B24"
	k.at({ 0, -0.4, 0 }, { 6, 0, 13 }, function()
		k.rbox({ 3.6, 3, 7 }, { 0, 4.2, -2 }, "7A5A3A", { r = 0.7, axis = "z" })
		k.box({ 4.4, 2.2, 3.6 }, { 0, 3.6, 3 }, rust)
		for i = 0, 3 do
			k.box({ 2.8, 0.25, 0.2 }, { 0, 3.2 + i * 0.5, -5.6 }, "2A2A35")
		end
		k.mirror(function(s)
			k.cyl(6.2, 1.6, { s * 3, 3, 3 }, "2A2A35", { axis = "x" })
			k.cyl(3.4, 1.8, { s * 3, 3, 3 }, rust, { axis = "x" })
			k.rod({ s * 1.7, 4.6, 4.4 }, { s * 1.9, 9.4, 4.6 }, 0.35, "444B5C")
			k.ball({ 1.2, 1.2, 0.8 }, { s * 1.2, 4.6, -5.5 }, "5E6064")
		end)
		k.cyl(3.2, 1.2, { 2.4, 1.6, -4.4 }, "2A2A35", { axis = "x" })
		-- Un solo faro, que de noche se enciende solo
		k.ball({ 0.9, 0.9, 0.6 }, { 1.2, 4.6, -5.75 }, "D8CBB0", { name = "Eye" })
		k.rod({ 1, 5.4, -2.8 }, { 1.2, 8.4, -2.9 }, 0.55, "3A2A22")
		k.box({ 4.6, 0.4, 4 }, { 0.3, 9.5, 3.9 }, rust, { rot = { 0, 0, -8 } })
		k.box({ 2, 1.8, 0.5 }, { 0, 5.6, 4.5 }, "3A2A22")
		gouge(k, 0.6, 5.6, -5.62, 0.45)
	end)
	k.ball({ 9, 2, 6 }, { 1.6, 0, -2 }, "8C7A4A")
	for i = 0, 5 do
		k.horn(
			{ -3.6 + i * 1.5, 0, -5.4 + math.sin(i * 2) },
			{ -3.9 + i * 1.6, 3 + math.sin(i * 3), -6 },
			0.35,
			0.12,
			"8FA04A",
			{ n = 2 }
		)
	end
	crow(k, { -2, 9.2, 4.2 }, 40)
	place(k, cf, scenery)
end
local function well(cf)
	local k = Kit.new("Well")
	for i = 0, 9 do
		local a = i * 36
		local x, z = math.cos(math.rad(a)) * 3.2, math.sin(math.rad(a)) * 3.2
		k.box(
			{ 1.1, 3.2, 2.1 },
			{ x, 1.6, z },
			i % 3 == 0 and "6E7479" or (i % 3 == 1 and "8A9398" or "7F888D"),
			solid({ rot = { 0, -a, 0 }, mat = "Slate" })
		)
	end
	k.cyl(5.6, 0.3, { 0, 2, 0 }, "0B0A10")
	k.pair("ball", { 0.6, 0.35, 0.6 }, { 0.7, 2.2, -0.2 }, HOLE, { name = "Eye" })
	k.pair("box", { 0.7, 9, 0.7 }, { 3.4, 4.5, 0 }, "4B3828")
	k.rod({ -4, 7, 0 }, { 4.4, 7, 0 }, 0.7, "6B4A2E")
	k.limb({ { 4.4, 7, 0 }, { 4.4, 5.8, 0 }, { 5.3, 5.8, 0 } }, 0.25, 0.25, "2A2A35")
	k.plank({ 0, 11.4, 0.1 }, { 0, 8.6, -3.8 }, 9.4, 0.5, "4A4650")
	k.plank({ 0, 11.4, -0.1 }, { 0, 8.6, 3.8 }, 9.4, 0.5, "57525E")
	k.rod({ 0.4, 7, 0 }, { 0.5, 4.8, 0 }, 0.16, "C2A878")
	k.cyl(1.6, 1.5, { 0.5, 4.1, 0 }, "7D6B4C")
	k.cyl(1.7, 0.2, { 0.5, 4.5, 0 }, "2A2A35")
	-- Alguien ha intentado salir
	for i = -1, 1 do
		k.plank({ -1 + i * 0.35, 3.3, -3.2 }, { -1.3 + i * 0.4, 1.4, -3.78 }, 0.12, 0.12, "2A1512")
	end
	place(k, cf, scenery)
end
local function graveyard(cf)
	local k = Kit.new("Graves")
	for i, g in
		{
			{ -11, 0, -7 },
			{ -5.4, 1.4, 5 },
			{ 0.4, -0.6, -3 },
			{ 6, 1.2, 11 },
			{ -8, 9, 4 },
			{ -1.6, 10, -8 },
			{ 5.2, 9.4, 3 },
		}
	do
		k.at({ g[1], 0, g[2] }, { 5 * math.sin(i * 2), 6 * math.cos(i), g[3] }, function()
			local tone = i % 2 == 0 and "7F888D" or "6E7479"
			if i % 3 == 0 then
				k.box({ 0.9, 5.4, 0.7 }, { 0, 2.6, 0 }, "4B3828")
				k.box({ 3.2, 0.8, 0.7 }, { 0, 3.8, 0 }, "4B3828")
			else
				k.box({ 3, 3, 0.9 }, { 0, 1.5, 0 }, tone, { mat = "Slate" })
				k.cyl(3, 0.9, { 0, 3, 0 }, tone, { axis = "z", mat = "Slate" })
				k.box({ 1.6, 0.2, 0.1 }, { 0, 2.8, -0.48 }, "3E4448")
				k.box({ 1.1, 0.2, 0.1 }, { 0, 2.2, -0.48 }, "3E4448")
			end
		end)
		k.ball({ 3, 1, 5 }, { g[1], 0, g[2] - 3 }, i == 4 and "3A2E24" or "6B5A3E")
	end
	-- La cuarta está abierta. Y hay una mano.
	k.ball({ 2.6, 0.5, 4.4 }, { 6, 0.42, -1.8 }, "0B0A10")
	for i = -2, 2 do
		k.horn(
			{ 6 + i * 0.22, 0.6, -3 },
			{ 6 + i * 0.42, 2.2 - math.abs(i) * 0.25, -3.5 },
			0.3,
			0.14,
			"9AA58C",
			{ n = 3 }
		)
	end
	-- Verja
	for s = -1, 1, 2 do
		for i = 0, 6 do
			k.box({ 0.3, 4.4, 0.3 }, { s * (3.4 + i * 1.8), 2.2, -9 }, "2A2A35", { rot = { 0, 0, i == 4 and 16 or 0 } })
			k.ball({ 0.5, 0.9, 0.5 }, { s * (3.4 + i * 1.8) - (i == 4 and s * 0 or 0), 4.6, -9 }, "2A2A35")
		end
		k.box({ 11.4, 0.3, 0.3 }, { s * 8.8, 3.5, -9 }, "2A2A35")
		k.box({ 11.4, 0.3, 0.3 }, { s * 8.8, 1, -9 }, "2A2A35")
	end
	crow(k, { 6.2, 4.4, 1.2 }, 14)
	place(k, cf, scenery)
end
-- "No hay un cuarto espantapájaros": pero hay un cuarto poste, y está vacío.
local function emptyPost(cf)
	local k = Kit.new("EmptyPost")
	k.limb({ { 0, 0, 0 }, { -0.2, 6, 0.1 }, { 0.1, 12, 0 } }, 0.95, 0.7, "4B3828")
	k.rod({ -4.6, 9.4, 0.1 }, { 4.6, 10.1, 0 }, 0.6, "4B3828")
	k.limb({ { -3.6, 9.6, 0 }, { -3.8, 7, -0.2 }, { -3.2, 5.6, -0.2 } }, 0.22, 0.2, "C2A878")
	k.limb({ { 3.6, 10, 0 }, { 3.7, 6.4, -0.1 } }, 0.22, 0.2, "C2A878")
	for i = 0, 8 do
		local a = i * 2.4
		k.plank(
			{ 0, 0.2, 0 },
			{ math.cos(a) * 2.6, 0.12, math.sin(a) * 2.6 },
			0.2,
			0.16,
			i % 2 == 0 and "D9B44A" or "B98F35"
		)
	end
	k.ball({ 3.4, 0.4, 3.2 }, { 2.2, 0.25, -2 }, "3B2C22", { rot = { 6, 0, 8 } })
	k.horn({ 2.2, 0.3, -2 }, { 3, 2.2, -1.4 }, 1.8, 0.6, "3B2C22", { n = 3 })
	-- Las huellas se alejan hacia el maíz
	for i = 0, 5 do
		k.ball({ 1, 0.1, 1.7 }, { -1 + (i % 2) * 1.3 - i * 0.5, 0.32, -3 - i * 2.6 }, "5A4326")
	end
	crow(k, { -2.4, 9.9, 0.1 }, -20)
	place(k, cf, scenery)
end

-- Entre parcela y parcela, un edificio; delante, algo abandonado; detrás, árboles. (1 y 5 son los marcadores.)
local function between(i, r)
	local a = math.rad((i - 0.5) * 45)
	return CFrame.lookAt(Vector3.new(math.sin(a) * r, 0, math.cos(a) * r), Vector3.zero)
end
for i, build in { [2] = barn, [3] = windmill, [4] = waterTower, [6] = silo, [7] = house, [8] = graveyard } do
	build(between(i, i == 8 and 212 or 236))
end
wreck(between(3, 184) * CFrame.Angles(0, 0.7, 0))
well(between(6, 190))
emptyPost(between(6, 150))
for i = 1, 66 do
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(262, 325)
	local kind = if i % 4 == 0 then deadTree else tree
	kind(math.cos(a) * r, math.sin(a) * r, rng:NextNumber(0.9, 1.7), i % 7 < 2)
end
deadTree(math.sin(math.rad(342)) * 232, math.cos(math.rad(342)) * 232, 1.7, true)
deadTree(math.sin(math.rad(298)) * 214, math.cos(math.rad(298)) * 214, 1.2, true)
deadTree(math.sin(math.rad(76)) * 214, math.cos(math.rad(76)) * 214, 1.25, false)
-- Colinas y montañas que cierran el horizonte
local hills = Kit.new("Hills")
for i = 0, 27 do
	local a = math.rad(i * 360 / 28)
	local r = 400 + (i % 3) * 22
	local w = 130 + (i % 4) * 26
	hills.ball(
		{ w, 80 + (i % 5) * 18, w },
		{ math.cos(a) * r, -8, math.sin(a) * r },
		i % 2 == 0 and "58B24A" or "4BA244",
		{ name = "Hill" }
	)
end
place(hills, CFrame.new(), land)
-- Maizales entre parcela y parcela: tapan justo lo suficiente para dudar de lo que has visto.
for patch = 1, 8 do
	local middle = math.rad(patch * 45 - 22.5)
	for i = 1, 13 do
		local a, r = middle + rng:NextNumber(-0.15, 0.15), rng:NextNumber(150, 186)
		local x, z = math.sin(a) * r, math.cos(a) * r
		local post = false
		for crow = 1, 3 do
			post = post or (Vector3.new(x, 0, z) - Layout.crowPost(crow).Position).Magnitude < 7
		end
		post = post or (Vector3.new(x, 0, z) - Layout.Playground.Position).Magnitude < 21
			or (Vector3.new(x, 0, z) - Layout.Places.Coop[1]).Magnitude < 13
		if not post then
			local k = Kit.new("Corn")
			for stalk = 0, 2 do
				local dx, dz = math.cos(stalk * 2.1) * 1.5, math.sin(stalk * 2.1) * 1.5
				local h = rng:NextNumber(8, 10.5)
				local lean = rng:NextNumber(-0.7, 0.7)
				k.horn(
					{ dx, -1.4, dz },
					{ dx + lean, h + 1.2, dz + lean * 0.6 },
					0.44,
					0.44,
					stalk == 1 and "8E9A3C" or "6FA03A",
					{ n = 1, over = 1.02 }
				)
				-- Hojas largas que caen a los lados
				for leaf = 0, stalk == 1 and 0 or 1 do
					local a = stalk * 2.1 + i + leaf * 2.6
					local y = h * (0.42 + leaf * 0.22)
					k.ball(
						{ 3.6, 0.2, 0.75 },
						{ dx + math.cos(a) * 1.5, y + 0.35, dz - math.sin(a) * 1.5 },
						leaf == 0 and "7FB544" or "93A443",
						{ rot = { 0, math.deg(a), 24 - leaf * 50 }, d = leaf == 1 }
					)
				end
				if stalk > 0 then
					k.ball({ 0.85, 2, 0.85 }, { dx + 0.45, h * 0.6, dz }, "F0C23C", { rot = { 0, 0, -14 } })
				end
			end
			place(k, CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), fields)
		end
	end
end
-- Pacas de heno en el borde del campo
-- Entre parcelas y fuera del campo: dentro taparían la cámara y el paso.
for i = 1, 11 do
	local gap = (i % Config.MaxPlayers + 0.5) / Config.MaxPlayers * math.pi * 2
	local a, r = math.pi / 2 - gap + rng:NextNumber(-0.1, 0.1), rng:NextNumber(163, 192)
	local k = Kit.new("Hay")
	k.cyl(5, 5, { 0, 2.5, 0 }, "E3BE5A", { axis = "x" })
	k.cyl(4.4, 5.4, { 0, 2.5, 0 }, "D9AE3E", { axis = "x" })
	k.cyl(2.8, 5.5, { 0, 2.5, 0 }, "C4982F", { axis = "x", d = true })
	k.cyl(1.2, 5.6, { 0, 2.5, 0 }, "A87F24", { axis = "x", d = true })
	for side = -1, 1, 2 do
		k.cyl(5.1, 0.22, { side * 1.4, 2.5, 0 }, "8A6236", { axis = "x", d = true })
	end
	k.ball({ 6.4, 0.7, 4.4 }, { 0, 0.1, 0 }, "D9B44A", { d = true })
	place(k, CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), scenery)
end

-- Muros invisibles
local walls = Kit.new("Walls")
for i = 0, 23 do
	local a = i * 15
	local r = math.rad(a)
	walls.box(
		{ 92, 160, 4 },
		{ math.sin(r) * 335, 80, math.cos(r) * 335 },
		"white",
		{ collide = true, tr = 1, rot = { 0, a, 0 }, name = "Wall" }
	)
end
place(walls, CFrame.new(), map)

---------------------------------------------------------------- Marcadores mundiales
for i, info in { { "BoardIncome", "TOP EARNERS", 0.5, "purple" }, { "BoardStreak", "LONGEST STREAK", 4.5, "blue" } } do
	local a = math.rad(info[3] * 45)
	local pos = Vector3.new(math.sin(a) * 200, 0, math.cos(a) * 200)
	local k = Kit.new(info[1])
	k.pair("cyl", 2, 34, { 17, 17, 1 }, "white", solid())
	k.box({ 36, 28, 1.6 }, { 0, 19, 0 }, "navy", solid({ name = "Screen" }))
	k.box({ 38, 5, 2.2 }, { 0, 34.6, 0 }, info[4])
	k.box({ 38.4, 1, 2.6 }, { 0, 4.8, 0 }, "gold")
	for x = -17, 17, 34 / 8 do
		k.ball(1.1, { x, 34.6, -1.3 }, "FFE07A", { mat = "Neon", d = true })
	end
	k.pair("ball", { 3, 3, 3 }, { 17, 35, 1 }, "gold")
	k.eyes({ 0, 39.5, -0.6 }, 5, 6, { lid = info[4], drop = 0.3, tilt = 8 })
	local model = place(k, CFrame.lookAt(pos, Vector3.zero), map)
	local gui = surface(model:FindFirstChild("Screen"), Enum.NormalId.Front)
	textLabel(gui, "Title", info[2], UDim2.fromScale(0.94, 0.13), UDim2.fromScale(0.03, 0.02), Color3.fromHex("FFD94D"))
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0.04, 0.17)
	list.Size = UDim2.fromScale(0.92, 0.8)
	list.Parent = gui
	for row = 1, 10 do
		local label = textLabel(
			list,
			"Row" .. row,
			row == 1 and "Loading..." or "",
			UDim2.fromScale(1, 0.092),
			UDim2.fromScale(0, (row - 1) * 0.1)
		)
		label.TextXAlignment = Enum.TextXAlignment.Left
	end
end

-- Lo que hay por el campo
print("campo: " .. require("./field")(Kit, Layout, map, fields, scenery, place, surface, textLabel) .. " piezas")

-- El desván, bajo tierra
print("desván: " .. require("./house")(Kit, Layout, map, solid, surface, textLabel) .. " piezas")

local spawn = Instance.new("SpawnLocation")
spawn.Size = Vector3.new(8, 1, 8)
Kit.finish(spawn, { 0, 0, -125 }, "white", { tr = 1, name = "Spawn" })
spawn.Duration = 0
spawn.Neutral = true
spawn.Parent = map

local count = 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		count += 1
	end
end
fs.writeFile("assets/Map.rbxm", roblox.serializeModel({ map }))
print("mapa listo: " .. count .. " piezas")
local kinds = {}
for _, holder in { scenery, yards:FindFirstChild("Yard1") } do
	for _, model in holder:GetChildren() do
		local entry = kinds[model.Name] or { 0, 0 }
		kinds[model.Name] = { entry[1] + 1, entry[2] + #model:GetDescendants() }
	end
end
for name, entry in kinds do
	print(name, entry[1], entry[2])
end
