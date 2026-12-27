--!nocheck
-- Capturas de The Extra One y del capítulo de la casa. Uso: lune run tests/extra_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
local out = process.args[1]
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Creatures, Crows = server("Sessions"), server("Storm"), server("Eye"), server("Creatures"), server("Scarecrows")
shared("Nights").forced = "Headcount"
Eye.step, Crows.step = function() end, function() end
local a, b = Bot.new(E.join(1, "Ana"), {}), Bot.new(E.join(2, "Beto"), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function S(x) return Sessions.get(x.c.player) end
local function root(x) return x.c.player.Character:FindFirstChild("HumanoidRootPart") end
run(3)
for _, x in { a, b } do local s = S(x) s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye, s.data.flags.intro = 20, 4, true, true s.data.sheets = { Tom = true, June = true, Walt = true } s.data.met = { Extra = true } s.dirty = true end
while Storm.phase ~= "EF1" do run(0.5) end
local actor for _, x in Creatures.actors do if x.id == "Extra" then actor = x end end
local spot = V(-70, 3, 80)
local side = V(-5, 0, 7)
local function hold(at) root(a).CFrame = CF.lookAt(spot, V(actor.position.X, 3, actor.position.Z)) root(b).CFrame = CF.lookAt(V(-61, 3, 66), V(0, 3, 0)) S(a).flight, S(b).flight = nil, nil
	S(b).flightImmune = Storm.now() + 5
	a.c.camera.CFrame = at and CF.lookAt(spot + V(0, 5, 0) - (actor.position - spot * V(1, 0, 1)).Unit * 8, actor.position + V(0, 3.5, 0)) or CF.lookAt(spot, spot * 2) end
for _ = 1, 1600 do hold(false) E.step(0.05) if actor.state == "walk" and (actor.position - spot * V(1, 0, 1)).Magnitude < 20 then break end end
run(0.1, function() hold(true) end)
local function take(name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) print(name) end
take("1_amigo")
for _ = 1, 100 do hold(true) E.step(0.05) if actor.state == "caught" then break end end
run(0.35, function() hold(true) end)
take("2_papel")
run(6)
E.inside(a.c, function() a:client("ui/Panels").open("Almanac") end)
run(0.3) a:click("Panels", "TabHouse") run(0.4) take("3_capitulo")
for _, frame in a.c.player.PlayerGui:FindFirstChild("Panels"):GetDescendants() do if frame:IsA("ScrollingFrame") then frame.CanvasPosition = roblox.Vector2.new(0, 330) end end
run(0.2) take("4_dibujos")
E.inside(a.c, function() a:client("ui/Panels").close() end)
-- La casa por fuera, cuando ya tienes la página
S(a).nightPage = true
local door = shared("Layout").House.Door
Creatures.clear()
for _ = 1, 60 do root(a).CFrame = CF.lookAt(shared("Layout").House.Porch.Position * V(0.86, 1, 0.86), door) a.c.camera.CFrame = CF.lookAt(root(a).Position * V(0.9, 0, 0.9) + V(0, 9, 0), door + V(0, 9, 0)) S(a).flight = nil E.step(0.05) end
take("5_casa")
for i, e in E.errors do print(i, e) end
