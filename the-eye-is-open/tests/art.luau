--!nocheck
-- Compone escenas para el icono y las miniaturas con los modelos reales. Uso: lune run tests/art <carpeta> [tormenta]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot = require("./engine"), require("./snapshot")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local out = process.args[1]
E.boot()
local Storm = E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Storm"))
table.insert(Storm.queue, { storm = process.args[2] or "Normal", by = "" })
E.step(0.05)
local c = E.join(1, "Ana")
for _ = 1, 20 * 197 do E.step(1 / 20) end
local ItemVisual = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("ItemVisual"))
local EyeShape = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("EyeShape"))
local Ink = E.require(c, E.clientSource:FindFirstChild("Ink"))
local line = 200 -- número de contorno de cada figura añadida
local function inked() line += 1 Snapshot.line = line return line end
local function wash(m, keep) E.inside(c, function() Ink.wash(m, keep) end) end
local StormMath = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("StormMath"))
local center = StormMath.center(Storm.now(), Storm.seed, nil)
local O = CF.new(center.X, 0, center.Z) * CF.Angles(0, math.pi / 8, 0) -- entre dos parcelas
for _, d in E.service("Workspace"):GetDescendants() do
	if d.ClassName == "Model" and (d.Name:find("^Item%d") or d:FindFirstChildOfClass("Humanoid")) then d:Destroy()
	elseif d.Name == "GuideTarget" or d.Name == "GuideRing" then d:Destroy() end
end
c.camera.CFrame = CF.new()
local base = Snapshot.take(c, "base")
if type(base) == "string" then error(base) end
base.beams, base.screens, base.boards = {}, {}, {}
-- La misma escena con el Ojo abierto: papel rojo. El ojo del juego se quita; aquí se pone a mano.
E.inside(E.server, function() E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Net")).all("eye", "open", Storm.now() + 6, 1) end)
for _ = 1, 30 do E.step(1 / 20) end
c.camera.CFrame = CF.new()
local red = Snapshot.take(c, "red")
red.beams, red.screens, red.boards = {}, {}, {}
do
	local kept = {}
	for _, part in red.parts do
		if not (part.g and part.g:find("Workspace%.Eye")) and not (part.g and part.g:find("Item%d")) then table.insert(kept, part) end
	end
	red.parts = kept
end

local function scene(name, view, fov, cam, fill, open)
	local base = if open then red else base
	local s = table.clone(base)
	s.name, s.view, s.fov = name, view, fov
	s.cam = { (O * cam):GetComponents() }
	s.parts, s.beams = table.clone(base.parts), {}
	local api = {}
	s.lights = {}
	for _, l in base.lights do table.insert(s.lights, l) end
	-- Quita el maíz y las vallas que taparían la foto
	function api.clear(p, radius)
		p = O * p
		local kept = {}
		for _, part in s.parts do
			local dx, dz = part.cf[1] - p.X, part.cf[3] - p.Z
			if part.cf[2] < 0.6 or dx * dx + dz * dz > radius * radius then table.insert(kept, part) end
		end
		s.parts = kept
	end
	function api.light(p, color, brightness, range)
		p = O * p
		local col = C3.fromHex(color)
		table.insert(s.lights, { p = { p.X, p.Y, p.Z }, d = { 0, -1, 0 }, c = { col.R, col.G, col.B }, b = brightness, r = range, a = 0 })
	end
	local function ball(cf, size, color, neon)
		local col = C3.fromHex(color)
		table.insert(s.parts, { shape = "Sphere", size = size, cf = { (O * cf):GetComponents() }, color = { col.R, col.G, col.B }, tr = 0, neon = neon, o = 199 })
	end
	function api.eye(face, size, gx, gy)
		EyeShape.draw(function(name, dimensions, cf)
			local look = EyeShape.Look[name:match("^%a+")]
			ball(cf, { dimensions.X, dimensions.Y, dimensions.Z }, look[1], look[2])
		end, face, size, 1, gx, gy, 1)
	end
	function api.crow(cf, scale, kind, arms)
		local m = E.service("ReplicatedStorage"):FindFirstChild("Monsters"):FindFirstChild(kind or "Scarecrow"):Clone()
		for name, turn in arms or {} do
			local weld = m:FindFirstChild(name):FindFirstChild("RootWeld")
			weld.C0 = weld.C0 * CF.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
		end
		ItemVisual.glow(m, C3.fromHex("E5322D"))
		wash(m, 0.1)
		inked()
		local low, first = math.huge, #s.parts + 1
		Snapshot.model(m, s.parts, CF.new())
		for i = first, #s.parts do low = math.min(low, s.parts[i].cf[2] - s.parts[i].size[2] / 2) end
		for i = first, #s.parts do
			local p = table.clone(s.parts[i])
			local at = CF.new(table.unpack(p.cf))
			local pos = at.Position
			p.size = { p.size[1] * scale, p.size[2] * scale, p.size[3] * scale }
			p.cf = { (O * cf * (CF.new(pos.X * scale, (pos.Y - low) * scale, pos.Z * scale) * (at - pos))):GetComponents() }
			s.parts[i] = p
		end
	end
	function api.item(kind, variant, cf, size, mood)
		local m = ItemVisual.create(kind, variant, 1, 1000, size)
		inked()
		if mood == "mimic" then
			ItemVisual.hollow(m, C3.fromHex("E5322D"), C3.fromHex("17120F"))
			ItemVisual.jaws(m, C3.fromHex("E5322D"))
		elseif mood == "glow" then
			ItemVisual.glow(m, C3.fromHex("FFF4DA"))
			wash(m, 0.36)
		end
		Snapshot.model(m, s.parts, O * cf)
	end
	function api.launcher(kind, cf)
		local m = E.service("ReplicatedStorage"):FindFirstChild("Launchers"):FindFirstChild(kind)
		if m then Snapshot.model(m, s.parts, O * cf) end
	end
	function api.rope(a, b, w, color)
		a, b = O * a, O * b
		local col = C3.fromHex(color or "FFFFFF")
		table.insert(s.beams, { a = { a.X, a.Y, a.Z }, b = { b.X, b.Y, b.Z }, c = { col.R, col.G, col.B }, w = w or 0.5 })
	end
	-- Personaje de bloques. pose: "pull" (echado atrás), "fly", "carry"
	function api.avatar(cf, skin, shirt, pose, hair, legs, turn)
		cf = O * cf
		local mine = inked()
		local function add(size, offset, color, shape)
			local col = C3.fromHex(color)
			table.insert(s.parts, { shape = shape or "Block", size = size, cf = { (cf * offset):GetComponents() }, color = { col.R, col.G, col.B }, tr = 0, neon = false, o = mine })
		end
		legs = legs or "2B3A67"
		add({ 2, 2, 1 }, CF.new(), shirt)
		add({ 2.02, 0.35, 1.02 }, CF.new(0, -0.6, 0), "FFFFFF")
		local H = CF.new(0, 1, 0) * CF.Angles(0, turn or 0, 0) * CF.new(0, -1, 0)
		add({ 1.5, 1.35, 1.35 }, H * CF.new(0, 1.7, 0), skin)
		add({ 1.62, 0.55, 1.5 }, H * CF.new(0, 2.3, 0.05), hair)
		add({ 1.62, 0.9, 0.5 }, H * CF.new(0, 1.95, 0.55), hair)
		for _, x in { 0.36, -0.36 } do
			add({ 0.46, 0.56, 0.2 }, H * CF.new(x, 1.82, -0.66), "FFFFFF", "Sphere")
			add({ 0.24, 0.3, 0.2 }, H * CF.new(x * 0.9, 1.82, -0.74), "14161F", "Sphere")
		end
		add({ 0.6, 0.38, 0.15 }, H * CF.new(0, 1.3, -0.68), "7A1522", "Sphere")
		add({ 0.42, 0.12, 0.17 }, H * CF.new(0, 1.4, -0.7), "FFFFFF")
		local function limb(x, y, rx, rz, color, foot)
			local j = CF.new(x, y, 0) * CF.Angles(rx, 0, rz)
			add({ 0.95, 2, 0.95 }, j * CF.new(0, -1, 0), color)
			if foot then add({ 1, 0.5, 1.25 }, j * CF.new(0, -1.85, -0.12), foot) end
		end
		if pose == "fly" then
			limb(1.35, 0.8, 0.5, 2.3, skin) limb(-1.35, 0.8, -0.4, -2.2, skin)
			limb(0.5, -1, -0.9, 0.5, legs, "F2F2F2") limb(-0.5, -1, 0.9, -0.5, legs, "F2F2F2")
		elseif pose == "lantern" then
			-- Una mano con el farol en alto; el cuerpo, encogido
			limb(1.4, 0.75, 1.75, 0.15, skin) limb(-1.35, 0.8, 0.35, -0.1, skin)
			limb(0.52, -1, 0.1, 0, legs, "F2F2F2") limb(-0.52, -1, -0.1, 0, legs, "F2F2F2")
			add({ 0.95, 1.2, 0.95 }, CF.new(1.7, -0.1, -2.3), "FFD27A") s.parts[#s.parts].neon = true
			for _, y in { 0.6, -0.8 } do add({ 1.2, 0.22, 1.2 }, CF.new(1.7, y, -2.3), "3A2A1E") end
		elseif pose == "carry" then
			limb(1.5, 0.85, math.pi, -0.12, skin) limb(-1.5, 0.85, math.pi, 0.12, skin)
			limb(0.5, -1, 0.75, 0, legs, "F2F2F2") limb(-0.5, -1, -0.75, 0, legs, "F2F2F2")
		else
			limb(1.35, 0.7, 1.75, -0.3, skin) limb(-1.35, 0.7, 1.45, 0.3, skin)
			limb(0.55, -1, 0.75, 0.12, legs, "F2F2F2") limb(-0.55, -1, 0.35, -0.12, legs, "F2F2F2")
		end
	end
	fill(api)
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", s))
	print(name, #s.parts)
end
local look, rad = CF.lookAt, math.rad
local HERO = { "F2B98A", "F2B632", "pull", "6B3A1E" }
local function flock(api, list)
	for i, it in list do
		local a = i * 2.399
		local r = StormMath.funnelRadius(it[3], 4) + 9
		local p = V(math.cos(a) * r, it[3], math.sin(a) * r) + StormMath.sway(Storm.now(), it[3])
		api.item(it[1], it[2], CF.new(p) * CF.Angles(math.sin(i * 3) * 0.5, i * 1.7, math.cos(i * 5) * 0.5), it[4], "glow")
	end
end
local crowd = {
	{ "Toilet", nil, 34, 13 }, { "Bus", nil, 105, 28 }, { "Chicken", nil, 40, 13 }, { "Shark", nil, 48, 20 },
	{ "HotDog", nil, 30, 14 }, { "Rex", nil, 112, 30 }, { "Piano", nil, 26, 16 }, { "Duck", nil, 24, 11 },
}

-- 1. El Ojo abierto y alguien muy pequeño que no se atreve a moverse.
scene("miniatura1", { 1920, 1080 }, 58, look(V(0, 5, -134), V(0, 28, -50)), function(api)
	api.clear(V(0, 0, -128), 34)
	api.eye(look(V(3, 46, -52), V(-2, 5, -134)), 84, -0.05, -0.01)
	api.avatar(look(V(-8, 3.8, -119), V(0, 3.8, -134)), HERO[1], HERO[2], "lantern", HERO[4], nil, rad(18))
	flock(api, crowd)
	api.light(V(-5, 6, -126), "FFC46B", 0.22, 18)
end, true)
-- 2. Detrás de ti.
scene("miniatura2", { 1920, 1080 }, 52, look(V(0, 6, -132), V(1, 9.5, -108)), function(api)
	api.clear(V(0, 0, -128), 13)
	api.crow(look(V(4.6, -0.5, -109), V(-1, -0.5, -132)) * CF.Angles(0, 0, rad(-4)), 1.35, "Scarecrow", { ArmL = { 34, -40, -14 }, ArmR = { 62, 30, 4 }, Head = { -8, -8, 14 } })
	api.crow(look(V(-19, 0, -92), V(-4, 0, -130)), 1.3, "Scarecrow3")
	api.crow(look(V(23, 0, -86), V(6, 0, -130)), 1.3, "Scarecrow2")
	api.avatar(look(V(-4.2, 4.2, -122.5), V(-1, 4.2, -132)), HERO[1], HERO[2], "lantern", HERO[4], nil, rad(-22))
	api.light(V(-3, 6, -128), "FFC46B", 0.17, 14)
	api.light(V(6, 8, -120), "FF9A4A", 0.42, 22)
end)
-- 3. Eso que llevas a casa no es una vaca.
scene("miniatura3", { 1920, 1080 }, 54, look(V(1, 8.6, -136), V(1, 9.6, -110)), function(api)
	api.clear(V(0, 0, -128), 24)
	api.avatar(look(V(-1.5, 4, -119.5), V(0, 4, -134)), HERO[1], HERO[2], "carry", HERO[4], nil)
	api.item("Cow", nil, look(V(-1.5, 12.4, -118), V(1, 9.5, -136)) * CF.Angles(0, rad(-16), rad(5)), 10.5, "mimic")
	api.light(V(-1, 6, -129), "FFC46B", 0.4, 20)
	api.light(V(3, 13, -130), "FF5A4A", 0.6, 24)
end)
-- Icono: el Ojo llena el cuadro.
scene("icono", { 1024, 1024 }, 44, look(V(0, 6, -132), V(0, 29, -50)), function(api)
	api.clear(V(0, 0, -128), 40)
	api.eye(look(V(0, 34, -50), V(0, 6, -132)), 66, 0, 0)
	api.avatar(look(V(0, 5.6, -115), V(0, 5.6, -40)), HERO[1], HERO[2], "lantern", HERO[4])
end, true)
-- 4. La cabra de June te llama a cenar; los demás dibujos esperan.
scene("miniatura4", { 1920, 1080 }, 52, look(V(0, 6, -132), V(1, 9.5, -108)), function(api)
	api.clear(V(0, 0, -128), 13)
	api.crow(look(V(2.4, -4.6, -112), V(-0.6, -4.6, -132)), 1.08, "Goat", { Head = { -4, 0, 14 } })
	api.crow(look(V(15.5, 0, -99), V(3, 0, -132)), 1.35, "Noon")
	api.crow(look(V(-25, 0, -90), V(-4, 0, -132)), 2, "Dog")
	api.avatar(look(V(-4.4, 4.2, -122.5), V(-1, 4.2, -132)), HERO[1], HERO[2], "lantern", HERO[4], nil, rad(-22))
	api.light(V(-3, 6, -128), "FFC46B", 0.17, 14)
	api.light(V(5, 8, -124), "FF9A4A", 0.42, 22)
end)
