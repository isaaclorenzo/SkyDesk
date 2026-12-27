--!nocheck
-- Los encargos y las dos sorpresas nuevas, a medio hacer. Uso: lune run tests/encargos_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Creatures, Chores, Hours, Story = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Creatures"), server("Chores"), server("Hours"), server("Story")
local Layout, Almanac, Nights = shared("Layout"), shared("Almanac"), shared("Nights")
Nights.forced = "Supper"
local choreStep, hourStep = Chores.step, Hours.step
Hours.step, Chores.step = function() end, function() end
Crows.step, Eye.step, Creatures.step = function() end, function() end, function() end
table.insert(Storm.queue, { storm = "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
for _ = 1, 40 do E.step(0.05) end
if a.c.player.PlayerGui:FindFirstChild("Intro") then a:click("Intro", "Skip") end
local s = Sessions.get(a.c.player)
s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye, s.dirty = 20, 6, true, true
while Storm.ef < 2 do E.step(0.1) end
s.pageTonight = true s.dirty = true
Chores.step, Hours.step = choreStep, hourStep
local clock = 0
local function run(seconds, at, cam, target)
	for _ = 1, math.ceil(seconds * 20) do
		clock += 0.05
		local p = if type(at) == "function" then at(clock) else at
		a.c.player.Character:FindFirstChild("HumanoidRootPart").CFrame = CF.lookAt(p, V(target.X, p.Y, target.Z))
		s.flightImmune = Storm.now() + 5
		a.c.camera.CFrame = CF.lookAt(cam, target)
		E.step(0.05)
	end
end
local function shot(name) fs.writeFile(process.args[1] .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) print(name) end
local function begin(id) E.inside(E.server, function() Chores.active = nil Chores.begin(Almanac.ChoreById[id]) end) end
local up = V(0, 3, 0)
local function from(place, back, side, high) local out = V(place.X, 0, place.Z).Unit return place - out * back + V(out.Z, 0, -out.X) * side + V(0, high, 0) end
local P = Layout.Places
run(9, P.Mill[1] + up, from(P.Mill[1], 26, 10, 13), P.Mill[1] + V(0, 12, 0))
begin("Mill") run(5, function(t) return P.Mill[1] + V(math.sin(t * 3) * 7, 3, math.cos(t * 3) * 7) end, from(P.Mill[1], 26, 10, 13), P.Mill[1] + V(0, 12, 0)) shot("1_molino")
begin("Bell") run(4.1, function(t) return P.Barn[1] + V(0, 3 + math.max(0, math.sin(t * 6)) * 6, 0) end, from(P.Barn[1], 20, 8, 9), P.Barn[1] + V(0, 9, 0)) shot("2_campana")
begin("Phone") run(2, P.House[1] + from(P.House[1], 5, 0, 3) - P.House[1], from(P.House[1], 20, 7, 9), P.House[1] + V(0, 5, 0)) shot("3_telefono")
begin("Hen") run(0.6, from(V(P.Coop[1].X, 0, P.Coop[1].Z) , 60, 3, 3), from(P.Coop[1], 74, 5, 9), P.Coop[1] + V(0, 4, 0)) shot("4_gallina")
begin("Letter") run(1.5, P.Letter[1] + from(P.Letter[1], 4, 4, 3) - P.Letter[1], from(P.Letter[1], 20, 7, 9), P.Letter[1] + V(0, 6, 0)) shot("5_carta")
E.inside(E.server, function() Chores.active = nil server("Night") shared("Net").all("choreEnd", "Letter", "late") end)
E.inside(E.server, function() Hours.begin("Hopscotch") end)
local hop = Layout.Playground
for i = 1, 4 do run(0.5, Layout.Hopscotch[i].Position + up, (hop * CF.new(-14, 10, -38)).Position, (hop * CF.new(0, 4, -10)).Position) end
shot("6_rayuela")
E.inside(E.server, function() Hours.active = nil Hours.begin("Float") end)
run(6, function(t) return V(0, 3 + math.abs(math.sin(t)) * 18, 122) end, V(6, 9, 150), V(0, 22, 70)) shot("7_flotar")
for i, e in E.errors do print(i, e) end
