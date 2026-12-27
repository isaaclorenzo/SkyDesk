--!nocheck
-- Capturas del almanaque. Uso: lune run tests/almanac_shots <carpeta> [mundo|libro]
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF, V2 = roblox.Vector3.new, roblox.CFrame, roblox.Vector2.new
local out, part = process.args[1], process.args[2]
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Creatures, Chores, Story, Yards, Omens = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Creatures"), server("Chores"), server("Story"), server("Yards"), server("Omens")
local Almanac, Layout, Net = shared("Almanac"), shared("Layout"), shared("Net")
local Nights, Hours = shared("Nights"), server("Hours")
Nights.forced = "Supper"
local hoursStep = Hours.step
Hours.step = function() end
Crows.step, Eye.step, Chores.step = function() end, function() end, function() end
E.traffic = {}
table.insert(Storm.queue, { storm = "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local m = Bot.new(E.join(2, "Beto", { input = roblox.Enum.PreferredInput.Touch, viewport = V2(844, 390) }), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function S(b) return Sessions.get(b.c.player) end
local function root(b) return b.c.player.Character:FindFirstChild("HumanoidRootPart") end
local function shot(b, name) fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(b.c, name))) print(name) end
local function inServer(fn) E.inside(E.server, fn) end
if part == "libro" then
	run(2.6) shot(a, "b1_intro") shot(m, "b1_intro_movil") a:click("Intro", "Page")
	for i = 2, 5 do
		run(0.1)
		for _, d in a.c.player.PlayerGui.Intro:GetChildren() do E.inside(a.c, function() E.fire(d.Activated, a.c) end) end
		run(2.9) shot(a, "b" .. i .. "_intro")
	end
end
if part ~= "libro" then run(2) end
for _, b in { a, m } do if b.c.player.PlayerGui:FindFirstChild("Intro") then b:click("Intro", "Skip") end end
run(2)
inServer(function()
	for _, b in { a, m } do
		local s = S(b)
		s.data.stats.pulls, s.data.stats.seen, s.data.power, s.data.streak, s.data.launcher, s.data.flags.sawEye = 20, 6, 60, 4, 4, true
		for _, id in { "Cow", "Rex", "Toilet", "HotDog", "Duck" } do Yards.add(s, { k = id, v = nil, s = 1, r = 0 }) end
		s.dirty = true
	end
end)
local function aim(b, from, to, back, up)
	root(b).CFrame = CF.lookAt(from, V(to.X, from.Y, to.Z))
	local look = (V(to.X, 0, to.Z) - V(from.X, 0, from.Z)).Unit
	b.c.camera.CFrame = CF.lookAt(from - look * (back or 14) + V(0, up or 6, 0), to)
	S(b).flightImmune = Storm.now() + 5
end
local field = V(math.sin(0.3) * 118, 3, math.cos(0.3) * 118)
local function storm(y) local c = Storm.center() return V(c.X, y, c.Z) end
local function hold(seconds) run(seconds, function() aim(a, field, storm(45)) aim(m, field + V(8, 0, 4), storm(45)) end) end
local function sky(b) for _ = 1, 200 do if not b:client("ui/Book") then break end return end end
local function waitPhase(name, slow) for _ = 1, 2000 do if Storm.phase == name then return end E.step(slow or 0.2) end end
local function put(id, spot, state, seconds, target)
	inServer(function()
		for _, x in Creatures.actors do
			if x.id == id then
				x.position, x.state, x.ends, x.target = spot, state, Storm.now() + seconds, target
				x.part.CFrame = CF.lookAt(V(spot.X, 0, spot.Z), V(field.X, 0, field.Z))
				x.part:SetAttribute("State", state) x.part:SetAttribute("Ends", x.ends) x.part:SetAttribute("Target", target and target.player.UserId or 0)
			end
		end
	end)
end
local brain = Creatures.step
Creatures.step = function() end
if part == "mundo" then
	waitPhase("EF2")
	inServer(function() Creatures.summon({ "Goat", "Lantern", "Dog", "Doll", "Noon" }) end)
	inServer(function() for _, p in { S(a), S(m) } do for _, c in Almanac.Creatures do p.data.met[c.id] = true end p.dirty = true end end)
	hold(0.5)
	local away = V(0, 0, -900)
	local toward = ((storm(0) - field) * V(1, 0, 1)).Unit
	local spot = field + toward * 22 + V(-toward.Z, 0, toward.X) * 5
	local function scene(name, id, state, target, extra)
		for _, other in { "Goat", "Lantern", "Dog", "Doll", "Noon" } do if other ~= id then put(other, away, "gone", 60) end end
		put(id, spot, state, 20, target)
		if extra then extra() end
		run(0.9, function() aim(a, field, spot + V(0, 6, 0), 10, 5) end)
		aim(a, field, spot + V(0, 6, 0), 10, 5) run(0.05)
		shot(a, name)
	end
	scene("c1_cabra", "Goat", "listen", S(a), function() inServer(function() Net.all("goat", "Ana") end) end)
	scene("c2_farol", "Lantern", "lit") scene("c2_farol_apagado", "Lantern", "out")
	scene("c3_perro", "Dog", "sit", nil, function() inServer(function() Creatures.actors[3].part:SetAttribute("Mood", 0.6) end) end)
	scene("c5_noon", "Noon", "asking", S(a), function() inServer(function() Net.to(a.c.player, "question", "Which one is spelled right?", { "Toliet", "Toilet", "Toillet" }, Storm.now() + 16) end) end)
	inServer(function() Net.to(a.c.player, "question", nil) end)
	put("Noon", away, "gone", 60)
	put("Doll", field, "held", 24, S(a)) inServer(function() Net.to(a.c.player, "doll", true) end)
	local side = V(-toward.Z, 0, toward.X)
	run(0.6, function() aim(a, field, storm(20)) end)
	a.c.camera.CFrame = CF.lookAt(field - toward * 7 + side * 3 + V(0, 3, 0), field + V(0, 1, 0)) run(0.05, function() S(a).flightImmune = Storm.now() + 5 end) shot(a, "c4_muneca")
	put("Doll", away, "gone", 60) inServer(function() Net.to(a.c.player, "doll", false) end)
	inServer(function() Chores.begin(Almanac.ChoreById.Graves) end)
	local g = Layout.Places.Graves[2]
	run(0.4, function() aim(a, g * 0.8 + V(0, 3, 0), g + V(0, 3, 0), 12, 7) end) shot(a, "c6_tumbas")
	inServer(function() Chores.active = nil Net.all("choreEnd", "Graves", "late") end)
	local page = Story.page
	run(0.4, function() aim(a, page + (field - page).Unit * 14 + V(0, 3, 0), page + V(0, 3, 0), 10, 6) end) shot(a, "c7_pagina")
	hold(0.1) aim(a, field, V(150, 12, 60)) run(0.05) E.inside(a.c, function() a:client("Vibe").glimpse(root(a)) end)
	run(0.3) shot(a, "c8_rose_lejos")
	S(a).data.story.edition = 3 inServer(function() Story.dress(S(a)) end) run(0.3)
	local yard = Layout.yardCFrame(S(a).yard)
	root(a).CFrame = yard * CF.new(14, 3, -21)
	a.c.camera.CFrame = CF.lookAt((yard * CF.new(4, 8, -18)).Position, (yard * CF.new(23, 3, -21)).Position) run(0.3) shot(a, "c9_rose_casa")
	E.inside(a.c, function() a:client("Scares").drawing("Goat") end) run(0.35) shot(a, "d1_susto_cabra") run(1)
	E.inside(a.c, function() a:client("Scares").drawing("Noon") end) run(0.35) shot(a, "d2_susto_noon") run(1)
	E.inside(a.c, function() a:client("Scares").drawing("Dog") end) run(0.35) shot(a, "d3_susto_perro") run(1)
	E.inside(a.c, function() a:client("Scares").drawing("Doll") end) run(0.35) shot(a, "d4_susto_muneca")
	E.inside(a.c, function() a:client("Scares").drawing("Lantern") end) run(0.35) shot(a, "d5_susto_farol")
	Nights.forced = "Fog" inServer(Omens.redo) hold(8) shot(a, "e1_niebla")
elseif part == "papeles" then
	-- La misma granja, impresa en cada papel, con lo que se ha tragado cada noche
	waitPhase("Rain") waitPhase("EF1")
	for i, id in { "Fair", "Zoo", "Bathroom", "Coast", "Sky" } do
		inServer(function()
			Storm.type = "Normal"
			Net.all("storm", Storm.packState())
			Storm.haul = Nights.HaulById[id]
			Storm.refill()
			Net.all("omen", "Plain", id, Nights.Papers[i])
		end)
		hold(5, function() aim(a, V(-70, 0, 70), storm(60)) end) shot(a, "p" .. i .. "_" .. id)
	end
	inServer(function() Hours.begin("Toys") end) hold(1.5) shot(a, "p6_hora") shot(m, "p6_hora_movil")
else
	waitPhase("Rain") waitPhase("Calm") hold(4.5) shot(a, "f1_radio") shot(m, "f1_radio_movil")
	waitPhase("EF1") hold(2) shot(a, "f2_titulo") shot(m, "f2_titulo_movil") hold(5)
	inServer(function() Story.meet(S(a), "Goat") Story.meet(S(m), "Dog") end) hold(1.2) shot(a, "f3_ficha") shot(m, "f3_ficha_movil") hold(8)
	inServer(function() Net.to(a.c.player, "read", 1, 5, 1200) Net.to(m.c.player, "read", 2, 11, 1200) end) hold(3.2) shot(a, "f4_pagina") shot(m, "f4_margen_movil") hold(10)
	hold(0.3) shot(a, "f5_hud") shot(m, "f5_hud_movil")
	inServer(function() Net.to(m.c.player, "question", "How many scarecrows are on this farm?", { "Four", "Three", "There is one behind me" }, Storm.now() + 16) end) hold(0.4) shot(m, "f6_pregunta_movil")
	inServer(function() Net.to(m.c.player, "question", nil) end)
	S(a).data.story.pages = 12 S(a).data.met = { Eye = true, Scarecrow = true, Mimic = true, Goat = true, Dog = true } S(a).dirty = true
	S(m).data.story.pages, S(m).data.story.edition = 5, 2 S(m).dirty = true hold(0.4)
	for _, b in { a, m } do E.inside(b.c, function() b:client("ui/Panels").open("Almanac") end) end
	for i, tab in { "TabTonight", "TabDrawings", "TabPages", "TabKeepsakes" } do
		for _, b in { a, m } do b:click("Panels", tab) end run(0.3) shot(a, "g" .. i .. "_" .. tab) shot(m, "g" .. i .. "_" .. tab .. "_movil")
	end
	E.inside(m.c, function() m:client("ui/Panels").close() end)
	a:click("Panels", "TabTonight") run(0.3) a:click("Panels", "EndingClose") hold(8) shot(a, "h1_final") hold(19) shot(a, "h2_final") hold(12)
	inServer(function() Net.to(a.c.player, "ending", "Rose") end) hold(4.2) shot(a, "h3_rose")
end
for i, e in E.errors do print(i, e) end
