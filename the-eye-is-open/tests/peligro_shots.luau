--!nocheck
-- Capturas del tornado según el peligro. Uso: lune run tests/peligro_shots <carpeta> <peligro>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
local out, danger = process.args[1], tonumber(process.args[2]) or 1
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Night, Eye, Crows, Chores = server("Sessions"), server("Storm"), server("Night"), server("Eye"), server("Scarecrows"), server("Chores")
Eye.step, Crows.step, Chores.step = function() end, function() end, function() end
shared("Nights").forced = "Plain"
E.traffic = {}
table.insert(Storm.queue, { storm = "Normal", by = "" })
local join = Night.join
Night.join = function(s)
	local d = s.data
	d.stats.danger, d.stats.seen, d.stats.pulls, d.flags.sawEye, d.flags.intro, d.power, d.streak = danger, danger, 20, true, true, 60, danger - 1
	return join(s)
end
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function S() return Sessions.get(a.c.player) end
local function stand()
	local c = Storm.center()
	local from = V(c.X, 3, c.Z) + V(math.sin(0.5) * 52, 0, math.cos(0.5) * 52)
	a.c.player.Character:FindFirstChild("HumanoidRootPart").CFrame = CF.lookAt(from, V(c.X, 3, c.Z))
	local back = (from - V(c.X, 3, c.Z)).Unit
	a.c.camera.CFrame = CF.lookAt(from + back * 16 + V(0, 11, 0), V(c.X, 12, c.Z))
	S().flightImmune = Storm.now() + 5
	S().candles = 2
end
while Storm.phase ~= "EF4" do E.step(0.2) end
run(3, stand)
fs.writeFile(out .. "/d" .. danger .. ".json", serde.encode("json", Snapshot.take(a.c, "d" .. danger)))
for _ = 1, 2000 do if Storm.phase == "Rain" then break end E.step(0.2) stand() S().nightPulls = 9 end
run(0.8)
fs.writeFile(out .. "/e" .. danger .. ".json", serde.encode("json", Snapshot.take(a.c, "e" .. danger)))
for i, e in E.errors do print(i, e) end
print("listo", danger, S().data.stats.danger)
