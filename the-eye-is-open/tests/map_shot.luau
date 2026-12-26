--!nocheck
-- Vista general del mapa para revisarlo
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Snapshot = require("./engine"), require("./snapshot")
E.boot()
E.step(0.05)
local c = E.join(1, "Ana")
for _ = 1, 20 * (tonumber(process.args[2]) or 100) do E.step(1 / 20) end
local V, CF = roblox.Vector3, roblox.CFrame
local gui = c.player:FindFirstChild("PlayerGui")
for _, g in gui:GetChildren() do if g.ClassName == "ScreenGui" then g:Destroy() end end
for name, cam in { alto = CF.lookAt(V.new(-330, 230, -330), V.new(0, 60, 0)), jugador = CF.lookAt(V.new(20, 14, 150), V.new(0, 60, 0)), planta = CF.lookAt(V.new(0, 620, 1), V.zero) } do
	c.camera.CFrame = cam
	c.camera.FieldOfView = 70
	fs.writeFile(process.args[1] .. "/mapa_" .. name .. ".json", serde.encode("json", Snapshot.take(c, name)))
end
