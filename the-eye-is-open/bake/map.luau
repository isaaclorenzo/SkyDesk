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
place(ground, CFrame.new(), map)

---------------------------------------------------------------- Parcelas
local COLORS = { "red", "orange", "yellow", "lime", "teal", "sky", "purple", "pink" }
local function textLabel(parent, name, text, size, position, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Size = size
	label.Position = position or UDim2.new()
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("1B2440")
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

local yards = Instance.new("Folder")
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
		end
		base.box({ 0.6, 0.9, 56 }, { side * half, 3.1, 0 }, color, solid())
		base.box({ 0.6, 0.9, 56 }, { side * half, 1.5, 0 }, color, solid())
		base.box({ 19, 0.9, 0.6 }, { side * 18.5, 3.1, -half }, color, solid())
		base.box({ 19, 0.9, 0.6 }, { side * 18.5, 1.5, -half }, color, solid())
	end
	base.box({ 56, 0.9, 0.6 }, { 0, 3.1, half }, color, solid())
	base.box({ 56, 0.9, 0.6 }, { 0, 1.5, half }, color, solid())
	-- Arco de entrada
	for side = -1, 1, 2 do
		base.cyl(2, 15, { side * 9.6, 7.5, -half }, "white", solid())
		-- Faroles: la luz marca dónde estás a salvo. El cliente los enciende al anochecer.
		base.ball({ 3, 3.4, 3 }, { side * 9.6, 15.9, -half }, "FFF0C2", { name = "Lamp" })
		base.cyl(0.8, 11, { side * (half - 1), 5.5, half - 1 }, "dark", solid())
		base.ball({ 2.4, 2.8, 2.4 }, { side * (half - 1), 12, half - 1 }, "FFF0C2", { name = "Lamp" })
		base.cyl(2.8, 0.4, { side * (half - 1), 13.3, half - 1 }, "dark")
	end
	place(base, cf, yard)

	-- Las normas de la granja: el tutorial es un cartel clavado en la entrada.
	local rules = Kit.new("Rules")
	rules.pair("cyl", 0.7, 9, { 5, 4.5, 0 }, "6B4A2E", solid())
	rules.box({ 12, 7.4, 0.5 }, { 0, 5.6, -0.4 }, "E9D3A0", { name = "Board" })
	rules.box({ 12.6, 0.5, 0.7 }, { 0, 9.4, -0.4 }, "6B4A2E")
	rules.box({ 12.6, 0.5, 0.7 }, { 0, 1.8, -0.4 }, "6B4A2E")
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
	jar.cyl(5.2, 4.6, { j.X, 3.2, j.Z + 6 }, "ice", { tr = 0.5 })
	jar.cyl(4.6, 3, { j.X, 2.5, j.Z + 6 }, "green")
	jar.cyl(4, 0.8, { j.X, 5.8, j.Z + 6 }, "gold")
	jar.box({ 1.6, 0.9, 0.2 }, { j.X - 0.8, 3.9, j.Z + 3.5 }, "lime", { rot = { 0, 0, 20 } })
	jar.box({ 1.6, 0.9, 0.2 }, { j.X + 0.9, 3.4, j.Z + 3.45 }, "lime", { rot = { 0, 0, -14 } })
	place(jar, cf, yard)

	local trainer = Kit.new("Trainer")
	local t = Layout.TrainerOffset
	trainer.cyl(9, 0.4, { t.X, 0.75, t.Z }, "gold", { mat = "Neon", tr = 0.2 })
	trainer.box({ 9, 0.8, 2 }, { t.X, 0.9, t.Z + 6.4 }, "dark")
	trainer.cyl(1.2, 8, { t.X - 3.6, 4.4, t.Z + 6.4 }, "red")
	trainer.cyl(1.2, 8, { t.X + 3.6, 4.4, t.Z + 6.4 }, "red")
	trainer.cyl(1.1, 8.6, { t.X, 8.3, t.Z + 6.4 }, "steel", { axis = "x" })
	trainer.cyl(0.4, 4.4, { t.X, 6.2, t.Z + 6 }, "tan")
	trainer.ball({ 3, 3, 3 }, { t.X, 3.2, t.Z + 6 }, "black")
	trainer.eyes({ t.X, 3.6, t.Z + 4.6 }, 0.9, 1.1)
	place(trainer, cf, yard)
	yard.Parent = yards
end

---------------------------------------------------------------- Paisaje
local scenery = Instance.new("Folder")
scenery.Name = "Scenery"
scenery.Parent = map

local function tree(x, z, s)
	local k = Kit.new("Tree")
	k.cyl(2 * s, 9 * s, { 0, 4.5 * s, 0 }, "brown", solid())
	k.ball({ 11 * s, 9 * s, 11 * s }, { 0, 11 * s, 0 }, "3FAE55")
	k.ball({ 8 * s, 7 * s, 8 * s }, { 2.4 * s, 14.5 * s, 1 * s }, "54C467")
	k.ball({ 7 * s, 6 * s, 7 * s }, { -2.8 * s, 13.4 * s, -1.2 * s }, "349A4A")
	place(k, CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), scenery)
end
local function deadTree(x, z, s)
	local k = Kit.new("DeadTree")
	local bark = "4B4048"
	k.cyl(1.9 * s, 11 * s, { 0, 5.5 * s, 0 }, bark, solid())
	k.cyl(1.2 * s, 7 * s, { 1.8 * s, 12.6 * s, 0 }, bark, { rot = { 0, 0, -32 } })
	k.cyl(1.1 * s, 6 * s, { -1.9 * s, 12 * s, 0.3 * s }, bark, { rot = { 8, 0, 40 } })
	k.cyl(0.6 * s, 5 * s, { 5 * s, 15.6 * s, 0.4 * s }, bark, { rot = { 0, 0, -68 } })
	k.cyl(0.6 * s, 4.6 * s, { 3.1 * s, 17.2 * s, -0.5 * s }, bark, { rot = { 0, 0, 6 } })
	k.cyl(0.6 * s, 4.4 * s, { -5 * s, 14.4 * s, 0.6 * s }, bark, { rot = { 0, 0, 74 } })
	k.cyl(0.5 * s, 4 * s, { -3.4 * s, 15.9 * s, 0 }, bark, { rot = { 0, 0, 4 } })
	place(k, CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), scenery)
end
local function barn(cf)
	local k = Kit.new("Barn")
	k.box({ 26, 15, 34 }, { 0, 7.5, 0 }, "C93A34", solid({ mat = "WoodPlanks" }))
	k.box({ 20, 1.4, 37 }, { 6.8, 18.6, 0 }, "F2F2F2", { rot = { 0, 0, -38 } })
	k.box({ 20, 1.4, 37 }, { -6.8, 18.6, 0 }, "F2F2F2", { rot = { 0, 0, 38 } })
	k.box({ 14, 7, 33.6 }, { 0, 17.4, 0 }, "C93A34")
	k.box({ 10, 10, 0.6 }, { 0, 5, -17.1 }, "white")
	k.box({ 8.6, 8.8, 0.8 }, { 0, 4.7, -17.2 }, "A82F2A")
	k.box({ 1, 11, 0.9 }, { 0, 4.8, -17.3 }, "white", { rot = { 0, 0, 44 } })
	k.box({ 1, 11, 0.9 }, { 0, 4.8, -17.3 }, "white", { rot = { 0, 0, -44 } })
	k.eyes({ 0, 15, -17.2 }, 3.2, 4)
	place(k, cf, scenery)
end
local function silo(cf)
	local k = Kit.new("Silo")
	k.cyl(12, 30, { 0, 15, 0 }, "steel", solid())
	k.ball({ 12, 10, 12 }, { 0, 30, 0 }, "red")
	k.cyl(12.4, 1, { 0, 10, 0 }, "grey")
	k.cyl(12.4, 1, { 0, 20, 0 }, "grey")
	place(k, cf, scenery)
end
local function windmill(cf)
	local k = Kit.new("Windmill")
	k.cyl(9, 12, { 0, 6, 0 }, "cream", solid())
	k.cyl(7.4, 12, { 0, 17, 0 }, "cream", solid())
	k.ball({ 8.4, 7, 8.4 }, { 0, 24, 0 }, "blue")
	k.cyl(2, 3, { 0, 23, -4.6 }, "brown", { axis = "z" })
	for i = 0, 3 do
		k.box(
			{ 3, 15, 0.5 },
			{ math.sin(math.rad(i * 90 + 20)) * 9, 23 + math.cos(math.rad(i * 90 + 20)) * 9, -6 },
			"white",
			{ rot = { 0, 0, -(i * 90 + 20) } }
		)
	end
	place(k, cf, scenery)
end
local function waterTower(cf)
	local k = Kit.new("WaterTower")
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		k.cyl(1.4, 24, { math.cos(a) * 6, 12, math.sin(a) * 6 }, "grey", solid())
	end
	k.cyl(18, 13, { 0, 30, 0 }, "sky", solid())
	k.ball({ 18, 9, 18 }, { 0, 36.5, 0 }, "blue")
	k.eyes({ 0, 32, -9 }, 4, 5)
	k.mouth({ 0, 27.5, -9 }, 4, { open = 0.5, tongue = true })
	place(k, cf, scenery)
end

-- Entre parcela y parcela, un edificio; detrás, árboles.
local buildings = { barn, silo, windmill, waterTower }
for i = 1, 8 do
	local a = math.rad((i - 0.5) * 45)
	if i % 4 ~= 1 then
		local pos = Vector3.new(math.sin(a) * 236, 0, math.cos(a) * 236)
		buildings[(i - 1) % 4 + 1](CFrame.lookAt(pos, Vector3.zero))
	end
end
for i = 1, 90 do
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(250, 325)
	local kind = if i % 3 == 0 then deadTree else tree
	kind(math.cos(a) * r, math.sin(a) * r, rng:NextNumber(0.9, 1.7))
end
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
place(hills, CFrame.new(), scenery)
-- Maizales entre parcela y parcela: tapan justo lo suficiente para dudar de lo que has visto.
for patch = 1, 8 do
	local middle = math.rad(patch * 45 - 22.5)
	for i = 1, 15 do
		local a, r = middle + rng:NextNumber(-0.15, 0.15), rng:NextNumber(128, 164)
		local x, z = math.sin(a) * r, math.cos(a) * r
		local post = false
		for crow = 1, 3 do
			post = post or (Vector3.new(x, 0, z) - Layout.crowPost(crow).Position).Magnitude < 7
		end
		if not post then
			local k = Kit.new("Corn")
			for stalk = 0, 2 do
				local dx, dz = math.cos(stalk * 2.1) * 1.5, math.sin(stalk * 2.1) * 1.5
				local h = rng:NextNumber(7.5, 10)
				k.box(
					{ 0.4, h, 0.4 },
					{ dx, h / 2, dz },
					"6FA03A",
					{ rot = { rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5) } }
				)
				k.box({ 3, 0.12, 0.7 }, { dx, h * 0.55, dz }, "7FB544", { rot = { 0, stalk * 60, 26 } })
				k.ball({ 0.75, 1.9, 0.75 }, { dx + 0.35, h * 0.68, dz }, "F0C23C")
			end
			place(k, CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), scenery)
		end
	end
end
-- Pacas de heno en el borde del campo
for i = 1, 14 do
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(112, 152)
	local k = Kit.new("Hay")
	k.cyl(5, 5.4, { 0, 2.5, 0 }, "F0C95A", { axis = "x" })
	k.cyl(3, 5.5, { 0, 2.5, 0 }, "D9AE3E", { axis = "x" })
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
	k.eyes({ 0, 39.5, -0.6 }, 5, 6)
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
