--!nocheck
-- El mismo rincón de la granja en cada momento de la noche. Uso: lune run tests/etapas_shots <carpeta> [tormenta]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
local out, kind = process.args[1], process.args[2] or "Normal"
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Chores = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Chores")
Eye.step, Crows.step, Chores.step = function() end, function() end, function() end
shared("Nights").forced = "Plain"
table.insert(Storm.queue, { storm = kind, by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local spot = V(math.sin(0.3) * 122, 3, math.cos(0.3) * 122)
local up = 26
local function stand()
	local session = Sessions.get(a.c.player)
	local root = a.c.player.Character and a.c.player.Character:FindFirstChild("HumanoidRootPart")
	if not session or not root then return end
	session.flightImmune = Storm.now() + 5
	session.data.stats.pulls, session.data.stats.seen, session.pageTonight, session.house.visited = 20, 3, true, true -- sin flechas de tutorial
	session.dirty = true
	session.data.flags.sawEye, session.data.flags.intro = true, true
	local c = if Storm.ef > 0 then Storm.center() else V(0, 0, 0)
	local way = (V(c.X, 0, c.Z) - spot * V(1, 0, 1)).Unit
	root.CFrame = CF.lookAt(spot, spot + way)
	a.c.camera.CFrame = CF.lookAt(spot - way * 34 + V(0, 34, 0), V(c.X, up, c.Z))
end
local function run(seconds) for _ = 1, math.ceil(seconds * 20) do stand() E.step(1 / 20) end stand() end
local function shot(name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) print(name, Storm.phase, Storm.ef) end
local function eye(state) E.inside(E.server, function() shared("Net").all("eye", state, Storm.now() + 6, 1) end) end
run(5)
while Storm.phase ~= "Forming" do E.step(0.1) end
if kind ~= "Normal" then
	while Storm.ef < 3 do E.step(0.1) end
	run(4) shot("papel_" .. kind)
	return
end
run(3) shot("2_atardecer")
while Storm.ef < 1 do run(0.2) end run(8) shot("3_nueve")
while Storm.ef < 3 do E.step(0.1) end run(6) shot("4_medianoche")
up = 40 eye("open") run(1.4) shot("5_ojo") eye("asleep") up = 26
while Storm.ef < 5 do E.step(0.1) end run(8) shot("6_cuatro")
up = 190 run(0.2) shot("8_arriba") eye("open") run(1) up = 26 run(0.2) shot("9_congelada") eye("asleep")
while Storm.phase ~= "Rain" do E.step(0.1) end run(4) shot("7_amanecer")
while Storm.phase ~= "Calm" do E.step(0.1) end run(4) shot("1_dia")
for i, e in E.errors do print(i, e) end
