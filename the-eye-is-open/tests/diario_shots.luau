--!nocheck
-- El periódico, la regla nueva y la escalera en el libro. Uso: lune run tests/diario_shots <carpeta>
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local E, Bot, Snapshot = require("./engine"), require("./bot"), require("./snapshot")
local V, CF, V2 = roblox.Vector3.new, roblox.CFrame, roblox.Vector2.new
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Crows, Creatures, Chores, Hours = server("Sessions"), server("Storm"), server("Eye"), server("Scarecrows"), server("Creatures"), server("Chores"), server("Hours")
Hours.step, Chores.step, Crows.step, Eye.step, Creatures.step = function() end, function() end, function() end, function() end, function() end
table.insert(Storm.queue, { storm = "Normal", by = "" })
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
local m = Bot.new(E.join(2, "Beto", { input = roblox.Enum.PreferredInput.Touch, viewport = V2(844, 390) }), {})
for _ = 1, 40 do E.step(0.05) end
for _, b in { a, m } do if b.c.player.PlayerGui:FindFirstChild("Intro") then b:click("Intro", "Skip") end end
local function S(b) return Sessions.get(b.c.player) end
local spot = V(20, 3, 118)
local function run(seconds, dt)
	for _ = 1, math.ceil(seconds / (dt or 0.05)) do
		E.step(dt or 0.05)
		for i, b in { a, m } do
			b.c.player.Character:FindFirstChild("HumanoidRootPart").CFrame = CF.new(spot + V(i * 6, 0, 0))
			S(b).flightImmune = Storm.now() + 5
			b.c.camera.CFrame = CF.lookAt(spot + V(0, 9, 20), V(0, 30, 0))
		end
	end
end
local function shot(b, name) fs.writeFile(process.args[1] .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(b.c, name))) print(name) end
for _, b in { a, m } do local d = S(b).data d.stats.pulls, d.stats.seen, d.stats.danger, d.flags.sawEye, d.streak = 20, 11, 5, true, 4 S(b).dirty = true end
while Storm.phase ~= "EF1" do E.step(0.2) end
while Storm.phase ~= "Rain" do
	E.step(0.2)
	for _, b in { a, m } do S(b).flightImmune = Storm.now() + 5 S(b).nightPulls = 6 end
	S(a).tally = { wakes = 4, pulls = 9, still = 3 } S(m).tally = { flights = 3, fooled = 1 }
	S(m).candles = if Storm.ef == 5 and process.args[2] ~= "2" then 0 else 2
	S(a).prize = { value = 3e6, name = "Golden Ferris Wheel" }
end
run(1.6) shot(a, "1_diario") shot(m, "2_diario_movil") run(9)
while Storm.phase ~= "EF1" do run(0.4, 0.2) end
run(8) shot(a, "3_aprende") shot(m, "4_aprende_movil")
E.inside(a.c, function() a:client("ui/Panels").open("Almanac") end) run(0.4)
local body for _, d in a.c.player.PlayerGui.Panels:GetDescendants() do if d.ClassName == "ScrollingFrame" then body = d end end
if body then body.CanvasPosition = V2(0, 170) end run(0.2) shot(a, "5_libro")
for i, e in E.errors do print(i, e) end
