--!nocheck
-- Capturas de la noche en momentos provocados. Uso: lune run tests/night_shots <carpeta> [tormenta]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF, V2 = roblox.Vector3.new, roblox.CFrame, roblox.Vector2.new
local out = process.args[1]
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Sessions, Storm, Carry, Eye, Crows, Yards = server("Sessions"), server("Storm"), server("Carry"), server("Eye"), server("Scarecrows"), server("Yards")
E.traffic = {}
table.insert(Storm.queue, { storm = process.args[2] or "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local m = Bot.new(E.join(2, "Beto", { input = roblox.Enum.PreferredInput.Touch, viewport = V2(844, 390) }), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
run(3)
local Layout = a:shared("Layout")
local function S(b) return Sessions.get(b.c.player) end
local function root(b) return b.c.player.Character:FindFirstChild("HumanoidRootPart") end
local function shot(b, name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(b.c, name))) print(name) end
E.inside(E.server, function()
	for _, b in { a, m } do
		local s = S(b)
		s.data.stats.pulls, s.data.power, s.data.streak, s.data.launcher, s.data.flags.sawEye = 20, 60, 4, 4, true
		for _, id in { "Cow", "Rex", "Toilet", "Shark", "HotDog", "Duck", "Fridge" } do Yards.add(s, { k = id, v = nil, s = 1, r = 0 }) end
		s.dirty = true
	end
end)
local function aim(b, from, to, back, up)
	root(b).CFrame = CF.lookAt(from, V(to.X, from.Y, to.Z))
	local look = (V(to.X, 0, to.Z) - V(from.X, 0, from.Z)).Unit
	b.c.camera.CFrame = CF.lookAt(from - look * (back or 14) + V(0, up or 6, 0), to)
	S(b).flightImmune = Storm.now() + 5
end
local field = V(math.sin(0.3) * 118, 3, math.cos(0.3) * 118)
local function storm(y) local c = Storm.center() return V(c.X, y, c.Z) end
Crows.step = function() end
Eye.step = function() end
aim(a, field, storm(45)) aim(m, field + V(8, 0, 4), storm(45))
shot(a, "n0_dia")
while Storm.ef < 3 do run(1) end
local E2 = a:client("State")
local function eye(state, noise)
	E.inside(E.server, function() a:shared("Net") E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Net")).all("eye", state, Storm.now() + 3, 1) end)
	run(0.8, function() E.inside(a.c, function() E2.eye.noise = noise end) end)
end
aim(a, field, storm(45)) run(0.3, function() aim(a, field, storm(45)) E.inside(a.c, function() E2.eye.noise = 0.45 end) end)
shot(a, "n1_noche")
eye("stirring", 1) aim(a, field, storm(60)) run(0.1) shot(a, "n2_despierta")
eye("open", 1) aim(a, field, storm(60)) run(0.4) shot(a, "n3_ojo")
aim(m, field + V(8, 0, 4), storm(60)) run(0.1) shot(m, "n3_ojo_movil")
eye("asleep", 0)
-- Espantapájaros a cuatro pasos
local crow = Crows.crows[1]
local face = crow.post.Position
crow.root.CFrame = CF.lookAt(field + (face - field).Unit * 16, field) * CF.new(0, crow.half, 0)
crow.model:SetAttribute("Target", 1)
aim(a, field, crow.root.Position + V(0, 2, 0), 9, 4) run(0.8, function() aim(a, field, crow.root.Position + V(0, 2, 0), 9, 4) end)

for i, other in Crows.crows do
	-- Cada uno, a su distancia, y su susto
	local spot = field + (other.post.Position - field).Unit * 15
	aim(a, field, spot + V(0, other.half + 2, 0), 9, 4)
	other.root.CFrame = CF.lookAt(spot, field) * CF.new(0, other.half, 0)
	run(0.5, function() aim(a, field, spot + V(0, other.half + 2, 0), 9, 4) end)
	shot(a, "n4_espantapajaros" .. i)
	E.inside(a.c, function() a:client("Scares").scarecrow() end) run(0.35) shot(a, "n5_susto" .. i) run(1)
	other.root.CFrame = other.post * CF.new(0, other.half, 0)
end
crow.root.CFrame = crow.post * CF.new(0, crow.half, 0) crow.model:SetAttribute("Target", 0)
-- Impostor en la cabeza
E.inside(E.server, function() Carry.give(S(a), { k = "Cow", v = "Golden", s = 1, mimic = 7 }) end)
aim(a, field, storm(30), 15, 8) run(0.4) shot(a, "n6_impostor")
E.inside(E.server, function() Carry.dropAll(S(a)) end)
E.inside(a.c, function() a:client("Scares").mimic({ k = "Duck", v = nil, s = 1 }) end)
run(0.35) shot(a, "n7_susto_pato") run(1)
-- Parcela
local yard = Layout.yardCFrame(S(a).yard)
root(a).CFrame = yard * CF.new(0, 3.5, -18)
a.c.camera.CFrame = CF.lookAt((yard * CF.new(24, 20, 34)).Position, (yard * CF.new(-4, 3, -24)).Position)
run(0.3) shot(a, "n8_parcela")
a.c.camera.CFrame = CF.lookAt((yard * CF.new(-15, 8, -17)).Position, (yard * CF.new(-19, 6, -35)).Position) run(0.1) shot(a, "n9_normas")
-- La granja de noche: qué hay entre parcela y parcela
for name, spot in { granero = { 67.5, 150, 236, 12 }, molino = { 112.5, 150, 232, 16 }, torre = { 157.5, 160, 236, 20 }, pozo = { 247.5, 120, 190, 5 }, casa = { 292.5, 165, 236, 11 }, tumbas = { 337.5, 172, 212, 3 } } do
	local r = math.rad(spot[1])
	local d = V(math.sin(r), 0, math.cos(r))
	root(a).CFrame = CF.new(d * (spot[2] + 10) + V(0, 3, 0))
	a.c.camera.CFrame = CF.lookAt(d * spot[2] + V(0, 9, 0), d * spot[3] + V(0, spot[4], 0))
	run(0.2) shot(a, "g_" .. name)
end
-- THE HOLLOW
while not Storm.bigOne do run(1) end
local boss = Storm.items[Storm.bigOne.id]
local function face() local p = Storm.position(boss) local d = (V(p.X, 0, p.Z) - storm(0)).Unit aim(a, storm(0) + d * 125 + V(0, 3, 0), V(p.X, 58, p.Z), 14, 4) end
run(3, face) shot(a, "n10_hollow")
while Storm.phase ~= "Rain" do run(1) end
aim(a, field, storm(20)) run(2.2) shot(a, "n11_amanecer")
run(0)
for i, e in E.errors do print(i, e) end
