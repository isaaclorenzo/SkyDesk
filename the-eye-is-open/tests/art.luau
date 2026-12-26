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

local function scene(name, view, fov, cam, fill)
	local s = table.clone(base)
	s.name, s.view, s.fov = name, view, fov
	s.cam = { (O * cam):GetComponents() }
	s.parts, s.beams = table.clone(base.parts), {}
	local api = {}
	function api.item(kind, variant, cf, size)
		local m = ItemVisual.create(kind, variant, 1, 1000, size)
		local list = {}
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
		local function add(size, offset, color, shape)
			local col = C3.fromHex(color)
			table.insert(s.parts, { shape = shape or "Block", size = size, cf = { (cf * offset):GetComponents() }, color = { col.R, col.G, col.B }, tr = 0, neon = false })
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
local HERO = { "F2B98A", "FF4D6D", "pull", "6B3A1E" }
local function flock(api, list)
	for i, it in list do
		local a = i * 2.399
		local r = StormMath.funnelRadius(it[3], 4) + 9
		local p = V(math.cos(a) * r, it[3], math.sin(a) * r) + StormMath.sway(Storm.now(), it[3])
		api.item(it[1], it[2], CF.new(p) * CF.Angles(math.sin(i * 3) * 0.5, i * 1.7, math.cos(i * 5) * 0.5), it[4])
	end
end
local crowd = {
	{ "Toilet", nil, 34, 13 }, { "Bus", nil, 95, 28 }, { "Chicken", nil, 48, 13 }, { "IceCreamTruck", nil, 120, 26 }, { "Shark", nil, 74, 24 },
	{ "HotDog", nil, 58, 18 }, { "UFO", nil, 140, 30 }, { "Rex", "Golden", 108, 30 }, { "Piano", nil, 82, 18 }, { "Duck", nil, 24, 11 },
}

-- 1. El gancho: chico echado atrás, cuerda tensa, vaca gigante, tornado detrás.
scene("miniatura1", { 1920, 1080 }, 50, look(V(-30, 5, -124), V(-3, 20, 0)), function(api)
	local me = V(-34, 4.4, -110)
	local cow = V(6, 22.5, -70)
	local flat = V(cow.X, me.Y, cow.Z)
	api.avatar(look(me, flat) * CF.Angles(rad(24), 0, 0), HERO[1], HERO[2], "pull", HERO[4], nil, rad(75))
	api.item("Cow", nil, look(cow, V(-34, 20, -124)) * CF.Angles(rad(-4), rad(-14), rad(-12)), 33)
	api.rope(me + V(1.6, 1.4, 1.6), cow + V(-8, -5, -7), 0.5, "FFE14D")
	flock(api, crowd)
end)
-- 2. THE BIG ONE: todos tirando del pato.
scene("miniatura2", { 1920, 1080 }, 56, look(V(0, 6, -142), V(0, 37, 0)), function(api)
	local duck = V(0, 40, -52)
	api.item("Duck", nil, look(duck, V(0, 26, -142)) * CF.Angles(0, rad(10), rad(-6)), 50)
	local team = { { -30, -106, "FF4D6D", "F2B98A", "6B3A1E" }, { -20, -116, "2F8CFF", "8D5A3B", "1E1A18" }, { -8, -124, "37C95B", "FFD0A6", "E8A33D" }, { 8, -124, "FF8A2A", "C98A5B", "2E1C14" }, { 20, -116, "8F56F0", "F2B98A", "C2472C" }, { 30, -106, "FFD23F", "8D5A3B", "1E1A18" } }
	for i, m in team do
		local p = V(m[1], 4.2, m[2])
		local side = if m[1] < 0 then 1 else -1
		api.avatar(look(p, V(duck.X, 4.2, duck.Z)) * CF.Angles(rad(22), 0, 0), m[4], m[3], "pull", m[5], nil, side * rad(130))
		api.rope(p + V(0, 1.4, 1.4), duck + V(m[1] * 0.45, -14, -14), 0.4, if i % 2 == 0 then "FFFFFF" else "FFE14D")
	end
	api.avatar(CF.new(-26, 37, -98) * CF.Angles(rad(20), rad(-15), rad(40)), "FFD0A6", "FF7AC8", "fly", "8A4B22")
	flock(api, crowd)
end)
-- 3. El tornado te lleva a ti.
scene("miniatura3", { 1920, 1080 }, 56, look(V(-10, 40, -118), V(0, 46, 0)), function(api)
	api.avatar(look(V(-15, 39.8, -106), V(-10, 41, -118)) * CF.Angles(rad(-14), rad(10), rad(-24)), HERO[1], HERO[2], "fly", HERO[4])
	api.item("Cow", nil, look(V(16, 55, -74), V(-10, 40, -118)) * CF.Angles(rad(8), rad(20), rad(-24)), 25)
	api.item("Toilet", nil, look(V(11, 31, -86), V(-10, 40, -118)) * CF.Angles(rad(-15), rad(-20), rad(28)), 13)
	api.item("Duck", nil, look(V(-42, 60, -62), V(-10, 40, -118)) * CF.Angles(0, rad(15), rad(18)), 17)
	flock(api, crowd)
end)
-- Icono: la vaca llena el cuadro.
scene("icono", { 1024, 1024 }, 44, look(V(0, 26, -104), V(0, 37, 0)), function(api)
	api.item("Cow", nil, look(V(-2.5, 26, -64), V(0, 27, -104)) * CF.Angles(rad(-4), rad(-18), rad(12)), 31)
	api.rope(V(24, 8, -98), V(3, 23, -72), 0.9, "FFE14D")
	flock(api, { { "Toilet", nil, 60, 14 }, { "Duck", nil, 72, 16 }, { "Bus", nil, 95, 26 }, { "Shark", nil, 84, 20 } })
end)
