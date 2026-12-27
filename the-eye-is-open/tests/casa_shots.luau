--!nocheck
-- Capturas del desván. Uso: lune run tests/casa_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
local out = process.args[1]
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, House, Eye, Carry = server("Sessions"), server("Storm"), server("House"), server("Eye"), server("Carry")
local Layout = shared("Layout")
Eye.step = function() end
shared("Nights").forced = "Plain"
local a, b = Bot.new(E.join(1, "Ana"), {}), Bot.new(E.join(2, "Beto"), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
run(3)
local function S(x) return Sessions.get(x.c.player) end
for _, x in { a, b } do local s = S(x) s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye, s.data.flags.intro = 20, 3, true, true s.data.sheets = { Tom = true, June = true, Pearl = true, Sam = true, Walt = true, Etta = true } end
local folder = E.service("Workspace"):FindFirstChild("House")
local function use(x, name) E.fire(folder:FindFirstChild(name):FindFirstChild("Ask").Triggered, E.server, x.c.player) run(0.1) end
while Storm.phase ~= "EF1" do run(0.5) end
run(8)
local H = Layout.House.Inside
local function look(from, to) a.c.camera.CFrame = CF.lookAt((H * CF.new(from)).Position, (H * CF.new(to)).Position) end
local function take(name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) print(name) end
use(a, "Enter") use(b, "Enter")
House.ends = Storm.now() + 500
run(10)
look(V(0, 9, 44), V(0, 8, -48)) run(0.1) take("1_entrada")
for _, i in { 1, 2, 4, 5, 6 } do use(a, "Drawer" .. i) end
for i, k in { "Cow", "Duck", "PoliceCar" } do E.inside(E.server, function() Carry.give(S(b), { k = k, v = nil, s = 1 }) end) use(b, "Bed" .. (i + 2)) end
run(12)
look(V(-9, 9, 24), V(14, 5, -6)) run(0.1) take("2_cajones")
look(V(6, 8, -12), V(-22, 7, 8)) run(0.1) take("3_dibujos")
use(b, "Bed8") use(a, "Bed7")
House.ends = Storm.now()
while House.state ~= "count" do run(0.1) end
for _ = 1, 400 do run(0.05) if House.state == "count" and a:client("Drawings").all.Mother.stride > 44 then break end end
local m = H:PointToObjectSpace(a:client("Drawings").all.Mother.at.Position)
look(V(2, 6, m.Z - 24), V(-1, 8.5, m.Z)) run(0.05) take("4_ella")
-- Desde la cama
for _ = 1, 200 do run(0.05) m = H:PointToObjectSpace(a:client("Drawings").all.Mother.at.Position) if m.Z < -13 then break end end
look(V(-11, 5.4, -28), V(1, 9.5, m.Z)) run(0.05) take("6_cama")
E.inside(a.c, function() a:shared("Net").toServer("getUp") end)
S(a).data.flags.putOut = true
for _ = 1, 60 do run(0.05) m = H:PointToObjectSpace(a:client("Drawings").all.Mother.at.Position) local me = H:PointToObjectSpace(a.c.player.Character:FindFirstChild("HumanoidRootPart").Position) if (m - me).Magnitude < 15 then look(me + V(0, 4, -6), m + V(0, 10, 0)) run(0.05) break end end
take("5_corre")
for i, e in E.errors do print(i, e) end
