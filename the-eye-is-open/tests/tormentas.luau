--!nocheck
-- Los cinco papeles de la noche y el sol de día. Uso: lune run tests/tormentas <carpeta> <tormenta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
local out, kind = process.args[1], process.args[2] or "Normal"
E.boot()
local Storm = E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Storm"))
table.insert(Storm.queue, { storm = kind, by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local function run(seconds) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) end end
local function look(from, to) a.c.player.Character:FindFirstChild("HumanoidRootPart").CFrame = CF.lookAt(from, V(to.X, from.Y, to.Z)) a.c.camera.CFrame = CF.lookAt(from + V(0, 5, 0) - (to - from).Unit * 14, to) end
local function shot(name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) end
run(4)
if kind == "Normal" then
	local dir = CF.Angles(0, math.rad(200), 0).LookVector
	look(-dir * 90 + V(0, 3, 0), dir * 200 + V(0, 90, 0)) run(0.1) shot("sol")
	-- Con números de mentira, para ver la tienda como la verá un jugador
	for _, side in { E.server, a.c } do
		local C = E.require(side, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Config"))
		for _, list in { C.Passes, C.Products } do for _, e in list do e.id = 1 end end
	end
	E.inside(a.c, function() a:client("ui/Panels").open("Shop") end) run(0.5) shot("tienda")
	E.inside(a.c, function() a:client("ui/Panels").open("Album") end) run(0.5) shot("album")
	E.inside(a.c, function() a:client("ui/Panels").open("Gear") end) run(0.5) shot("equipo")
	return
end
while Storm.ef < 3 do run(1) end
run(5)
local c = Storm.center()
look(V(math.sin(0.3) * 118, 3, math.cos(0.3) * 118), V(c.X, 45, c.Z)) run(0.1) shot("t_" .. kind)
