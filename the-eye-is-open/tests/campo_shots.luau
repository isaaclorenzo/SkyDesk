--!nocheck
-- El campo, de día y de noche, desde varios sitios. Uso: lune run tests/campo_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot = require("./engine"), require("./snapshot")
E.boot()
E.step(0.05)
local c = E.join(1, "Ana")
local Storm = E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Storm"))
local Layout = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Layout"))
local V, CF = roblox.Vector3.new, roblox.CFrame
local play = Layout.Playground
local views = {
	vuelo = CF.lookAt(V(-60, 190, 150), V(0, 0, 10)),
	jugador = CF.lookAt(V(math.sin(0.5) * 156, 13, math.cos(0.5) * 156), V(0, 14, 0)),
	recreo = CF.lookAt((play * CF.new(-15, 8, -44)).Position, (play * CF.new(0, 5, -4)).Position),
	bancal = CF.lookAt(Layout.between(7, 108).Position + V(0, 9, 0), Layout.between(7, 150).Position),
}
local function shots(tag)
	for name, cam in views do
		c.camera.CFrame = cam
		fs.writeFile(process.args[1] .. "/" .. tag .. "_" .. name .. ".json", serde.encode("json", Snapshot.take(c, name)))
	end
end
while Storm.phase ~= "Calm" do E.step(0.1) end
for _ = 1, 60 do E.step(0.05) end
shots("dia")
while Storm.ef < 3 do E.step(0.1) end
for _ = 1, 100 do E.step(0.05) end
shots("noche")
for i, e in E.errors do print(i, e) end
