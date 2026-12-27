--!nocheck
-- El tercer libro: la página, el final de la puerta, la nota y Rose en la parcela. Uso: lune run tests/puerta_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF = roblox.Vector3.new, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Creatures, Chores, Hours = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Creatures"), server("Chores"), server("Hours")
local Layout, Net = shared("Layout"), shared("Net")
Hours.step = function() end
Crows.step, Eye.step, Chores.step, Creatures.step = function() end, function() end, function() end, function() end
table.insert(Storm.queue, { storm = "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
for _ = 1, 40 do E.step(0.05) end
local s = Sessions.get(a.c.player)
local yard = Layout.yardCFrame(s.yard)
local spot, cam = (yard * CF.new(18, 3, -6)).Position, nil
local function run(seconds)
	for _ = 1, math.ceil(seconds * 20) do
		E.step(1 / 20)
		a.c.player.Character:FindFirstChild("HumanoidRootPart").CFrame = CF.lookAt(spot, (yard * CF.new(21, 3, -30)).Position)
		s.flightImmune = Storm.now() + 5
		a.c.camera.CFrame = CF.lookAt((yard * CF.new(12, 7, 2)).Position, (yard * CF.new(24.5, 4.2, -17.5)).Position)
	end
end
local function shot(name) fs.writeFile(process.args[1] .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(a.c, name))) print(name) end
run(1.5)
if a.c.player.PlayerGui:FindFirstChild("Intro") then a:click("Intro", "Skip") end
s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye = 20, 6, true
local story = s.data.story
story.edition, story.pages = 4, 0
E.inside(E.server, function() server("Story").dress(s) end)
s.dirty = true
run(3) shot("1_dia")
while Storm.ef < 2 do E.step(0.1) end
run(25) shot("2_noche")
story.edition, story.pages = 3, 5 s.dirty = true
E.inside(E.server, function() Net.to(a.c.player, "read", 3, 5, 1200) end) run(4) shot("3_pagina") run(10)
E.inside(E.server, function() Net.to(a.c.player, "postcard", 5, 1200) end) run(4) shot("4_nota") run(9)
E.inside(a.c, function() a:client("ui/Panels").open("Almanac") end) a:click("Panels", "TabPages") run(0.4) shot("5_libro")
a:click("Panels", "TabTonight") story.pages = 12 s.dirty = true run(2) shot("6_boton")
a:click("Panels", "EndingDoor") run(8.5) shot("7_final") run(7) shot("8_final") run(26) shot("9_titulo")
for i, e in E.errors do print(i, e) end
