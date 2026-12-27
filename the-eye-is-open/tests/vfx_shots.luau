--!nocheck
-- Capturas de texturas y efectos, con las imágenes propias puestas. Uso: lune run tests/vfx_shots <carpeta> [tormenta] [regex]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF, C3 = roblox.Vector3.new, roblox.CFrame, roblox.Color3
local out, only = process.args[1], process.args[3] or "."
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Yards = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Yards")
if process.args[4] ~= "roblox" then E.service("ReplicatedStorage"):SetAttribute("Textures", true) end
table.insert(Storm.queue, { storm = process.args[2] or "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
run(1)
print("errores", #E.errors, E.errors[1])
local Layout = a:shared("Layout")
local s = Sessions.get(a.c.player)
E.inside(E.server, function()
	s.data.stats.pulls, s.data.power, s.data.launcher, s.data.flags.sawEye = 20, 60, 4, true
	for _, id in { "Cow", "Rex", "Toilet", "Shark", "HotDog", "Duck", "Fridge" } do Yards.add(s, { k = id, v = nil, s = 1, r = 0 }) end
	s.dirty = true
end)
for _, g in a.c.player:FindFirstChild("PlayerGui"):GetChildren() do if g.ClassName == "ScreenGui" then g.Enabled = false end end
local root = a.c.player.Character:FindFirstChild("HumanoidRootPart")
local eye, at
local function look() a.c.camera.CFrame = CF.lookAt(eye, at) root.CFrame = CF.new(eye - V(0, eye.Y - 3, 0) - (at - eye).Unit * 14) end
local function view(from, to, seconds) eye, at = from, to run(seconds or 0.6, look) end
local function wanted(name) for _, word in only:split(",") do if name:find(word) then return true end end return false end
local function shot(name) if wanted(name) then
	local d = Snapshot.take(a.c, name)
	d.screens, d.boards = {}, {}
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", d)) print(name, #d.puffs) end end
Eye.step = function() end
Crows.step = function() end
local yard = Layout.yardCFrame(s.yard)
local function Y(x, y, z) return (yard * CF.new(x, y, z)).Position end
local center = Storm.center()
local map = E.service("Workspace"):FindFirstChild("Map"):FindFirstChild("Scenery")
local function near(name, side, up, far)
	local m = map:FindFirstChild(name)
	local p, n = V(0, 0, 0), 0
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then p += d.Position n += 1 end end
	p /= n
	local dir = (V(0, 0, 0) - V(p.X, 0, p.Z)).Unit
	local right = V(dir.Z, 0, -dir.X)
	return V(p.X, 0, p.Z) + dir * far + right * side + V(0, up, 0), V(p.X, 0, p.Z)
end
local field = V(math.sin(0.3) * 118, 9, math.cos(0.3) * 118)
local function world(tag, wait)
	view(Y(24, 16, 34), Y(-4, 3, -24), wait) shot(tag .. "_parcela")
	local from, p = near("House", 26, 12, 58) view(from, p + V(0, 13, 0), wait) shot(tag .. "_casa")
	from, p = near("Barn", -24, 10, 62) view(from, p + V(0, 12, 0), wait) shot(tag .. "_granero")
	view(field, V(0, 40, 0), wait) shot(tag .. "_campo")
end
world("a_dia", 0.5)
while Storm.ef < 3 do run(1) end
world("b_noche", 6)
view(V(20, 16, 78), V(0, 34, 0), 2) shot("b_tormenta")
local Vfx = a:client("Vfx") -- aquí, y no antes: tiene que cargarlo primero el propio juego
-- Muestrario de efectos, en el campo
local spot = field * V(1, 0, 1) - field.Unit * V(1, 0, 1) * 26
local function show(name, fn, wait)
	view(field, spot + V(0, 5, 0), 0.6)
	E.inside(a.c, fn) run(wait or 0.3, look) shot("c_" .. name)
end
show("cae", function() Vfx.thud(spot, 1.8) end, 0.25)
show("tinta", function() Vfx.blot(spot + V(0, 6, 0), 1.6) end, 0.3)
show("premio", function() Vfx.cheer(spot + V(0, 6, 0), 1.8, C3.fromHex("F2C24A")) end, 0.25)
show("papeles", function() Vfx.at("Scrap", spot + V(0, 4, 0), 30) Vfx.at("Feather", spot + V(0, 4, 0), 12) end, 0.6)
show("rayo", function() a:client("Fx").bolt(spot) end, 0.1)
local Net = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Net"))
local function wake(state) E.inside(E.server, function() Net.all("eye", state, Storm.now() + 3, 1) end) end
wake("stirring") view(field, V(0, 62, 0), 1)
wake("open") view(field, V(0, 62, 0), 0.7) shot("d_ojo")
print("errores", #E.errors, E.errors[1])
