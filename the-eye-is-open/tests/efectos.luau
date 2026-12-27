--!nocheck
-- Comprueba el sistema de partículas en una noche de verdad. Uso: lune run tests/efectos
local roblox = require("@lune/roblox")
local E, Bot = require("./engine"), require("./bot")
local V, C3 = roblox.Vector3.new, roblox.Color3
local good, bad = 0, 0
local function check(name, ok, detail)
	if ok then good += 1 else bad += 1 print("FALLO " .. name, detail) end
end
E.boot()
E.step(0.05)
local pc = E.join(1, "Ana")
local phone = E.join(2, "Beto", { input = roblox.Enum.PreferredInput.Touch, viewport = roblox.Vector2.new(844, 390) })
local a, b = Bot.new(pc, {}), Bot.new(phone, {})
local function run(seconds) for _ = 1, math.ceil(seconds * 20) do E.step(0.05) end end
run(3)
local Vfx = a:client("Vfx")
local at = pc.camera.CFrame.Position + V(0, 0, -20)
local function mark() local from = #E.puffs return function() local list = {} for i = from + 1, #E.puffs do table.insert(list, E.puffs[i]) end return list end end
local function inside(c, fn) E.inside(c, fn) end

-- Todas las recetas salen sin errores con las imágenes propias y sin ellas
for _, own in { false, true } do
	E.service("ReplicatedStorage"):SetAttribute("Textures", own or nil)
	local seen = mark()
	for name in Vfx.Recipes do
		inside(pc, function() Vfx.at(name, at, 3) end)
		run(0.3)
	end
	local names = {}
	for _, p in seen() do names[p.emitter.Name] = true end
	for name, r in Vfx.Recipes do
		if own or r.plain then
			-- (los emisores que se crearon sin imagen se quedan sin ella hasta volver a entrar)
			check("sale " .. name, names[name], own)
		end
	end
end
E.service("ReplicatedStorage"):SetAttribute("Textures", nil)
run(6)

-- Ningún emisor cambia de color mientras tiene algo en el aire
local alive = {}
local changed = 0
for i = 1, 40 do
	inside(pc, function() Vfx.at("Spark", at, 2, { color = C3.fromHSV(i % 8 / 8, 1, 1) }) end)
	run(0.1)
	for _, p in E.puffs do
		if p.emitter.Name == "Spark" and E.now - p.t < 0.6 and tostring(p.emitter.Color) ~= tostring(p.color) then changed += 1 end
	end
end
check("lo que vuela no cambia de color", changed == 0, changed)

-- Dos efectos iguales en el mismo fotograma salen de sitios distintos
run(3)
local seen = mark()
inside(pc, function() Vfx.at("Puff", at, 2) Vfx.at("Puff", at + V(30, 0, 0), 2) end)
run(0.2)
local list = {}
for _, p in seen() do if p.emitter.Name == "Puff" then table.insert(list, p) end end
check("dos a la vez, dos emisores", #list == 2 and list[1].emitter ~= list[2].emitter, #list)

-- Presupuesto: por mucho que se pida, hay un tope; y en el móvil es la mitad
local function flood(c, bot)
	run(3)
	local V2 = bot:client("Vfx")
	local seen = mark()
	local here = c.camera.CFrame.Position
	for _ = 1, 20 do inside(c, function() for _ = 1, 10 do V2.at("Drops", here, 40) end end) run(0.05) end
	local n = 0
	for _, p in seen() do if p.context == c and p.emitter.Name == "Drops" then n += p.n end end
	return n
end
local many, few = flood(pc, a), flood(phone, b)
check("tope en ordenador", many > 100 and many <= 620, many)
check("tope en móvil", few > 50 and few <= many * 0.6, few)

-- De noche hay cosas en el aire; con el Ojo abierto dejan de caer
local Storm = E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Storm"))
while Storm.ef < 2 do run(1) end
run(2)
local function floating()
	local rate, slow = 0, true
	for _, d in E.service("Workspace"):GetDescendants() do
		if d.ClassName == "ParticleEmitter" and E.raw(d).context == pc and E.raw(d).parent.Name == "Air" and d.Enabled then rate += d.Rate slow = slow and d.TimeScale < 0.1 end
	end
	return rate, slow
end
check("papeles en el aire", floating() > 1, floating())
local Server = E.service("ServerScriptService"):FindFirstChild("Server")
E.require(E.server, Server:FindFirstChild("Eye")).step = function() end
local Net = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Net"))
inside(E.server, function() Net.all("eye", "open", Storm.now() + 3, 1) end)
run(1)
check("el aire se para con el Ojo", floating() == 0, floating())
check("y el viento", E.service("Workspace").GlobalWind.Magnitude < 0.01)
print(string.format("%d comprobaciones bien, %d mal, %d errores de ejecución; %d partículas", good, bad, #E.errors, E.emitted))
if #E.errors > 0 then print(E.errors[1]) end
if bad + #E.errors > 0 then require("@lune/process").exit(1) end
