--!nocheck
-- Las reglas de la noche, una por una: Ojo, espantapájaros, impostores, velas y racha.
local process = require("@lune/process")
local E = require("./engine")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Carry, Night, Eye, Crows, Yards = server("Sessions"), server("Storm"), server("Carry"), server("Night"), server("Eye"), server("Scarecrows"), server("Yards")
local Config, Items, Horror, Layout = shared("Config"), shared("Items"), shared("Horror"), shared("Layout")
-- Aquí solo se prueban el Ojo y compañía: todas las noches son la normal y sin encargos (lo demás, en tests/almanac)
shared("Nights").forced = "Plain"
server("Hours").step = function() end
server("Chores").step = function() end
local passed, failed = 0, 0
local function check(name, ok, extra)
	if ok then passed += 1 else failed += 1 print("FALLO: " .. name, extra or "") end
end
local function advance(seconds, each)
	for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end
end
local function join(id, name) return Bot.new(E.join(id, name), {}) end
local function S(b) return Sessions.get(b.c.player) end
local function send(b, ...) local args = table.pack(...) E.inside(b.c, function() b:shared("Net").toServer(table.unpack(args, 1, args.n)) end) end
local function root(b) return b.c.player.Character:FindFirstChild("HumanoidRootPart") end
local function put(b, x, z) root(b).CFrame = CFrame.new(x, 3, z) end
local function inServer(fn) E.inside(E.server, fn) end

-- Nombres falsos: nunca iguales al bueno ni a otro objeto de verdad
local real, bad = {}, 0
for _, def in Items.List do real[def.name] = true end
for _, def in Items.List do
	for seed = 1, 30 do
		for _, name in { def.name, "Giant Golden " .. def.name } do
			local fake = Horror.wrongName(name, seed)
			if fake == name or real[fake] or #fake < 2 then bad += 1 print(name, fake) end
		end
	end
end
check("todo nombre falso se distingue", bad == 0, bad)
check("reloj de la noche", Horror.clock(10) == "9:00 PM" and Horror.clock(325) == "6:00 AM" and Horror.clock(115):find("AM") ~= nil, Horror.clock(115))

E.step(0.05)
local a, b = join(1, "Ana"), join(2, "Beto")
advance(3)
for _, p in { a, b } do S(p).data.stats.pulls = 10 S(p).data.power = 1000 end
-- Hasta EF1 de la noche siguiente
local function untilPhase(name) for _ = 1, 20 * 400 do if Storm.phase == name then return true end E.step(1 / 20) end return false end
untilPhase("Calm") untilPhase("EF1")
advance(0.5)
check("dos velas al anochecer", S(a).candles == 2 and S(a).counts)
local crowStep = Crows.step
Crows.step = function() end

---------------------------------------------------------------- El Ojo
local EV = a:client("State")
local function wake()
	Eye.state = "asleep"
	advance(Horror.Rest + 0.2, function() S(a).flightImmune, S(b).flightImmune = Storm.now() + 1, Storm.now() + 1 end)
	Eye.noise = 1
	advance(0.3)
end
put(a, 140, 0) put(b, -140, 0)
wake()
check("avisa antes de abrirse", Eye.state == "stirring" and EV.eye.state == "stirring", Eye.state)
for _ = 1, 60 do if Eye.state == "open" then break end E.step(1 / 20) end
check("se abre", Eye.state == "open")
advance(0.2)
local parts = {}
for _, p in E.service("Workspace"):FindFirstChild("Eye"):GetChildren() do parts[p.Name] = p end
check("el ojo se ve en pantalla", parts.White ~= nil and parts.White.Transparency == 0)
S(a).data.flags.sawEye, S(b).data.flags.sawEye = true, true
S(a).flightImmune, S(b).flightImmune = 0, 0
local cash = S(a).data.cash
local x = -140
advance(1.6, function() x += 20 / 20 put(b, x, 0) end)
check("quien se mueve se va", S(b).flight ~= nil and S(b).candles == 1, S(b).candles)
check("quien se queda quieto, no", S(a).flight == nil and S(a).candles == 2)
advance(6)
check("premio por aguantar", S(a).data.cash > cash)
check("y se vuelve a dormir", Eye.state == "asleep" and Eye.noise < 0.5)

-- En la parcela con luz se puede uno mover; a oscuras, no
advance(3)
local yardA = Layout.yardCFrame(S(a).yard)
local function dance(seconds) local t = 0 advance(seconds, function() t += 0.05 local p = (yardA * CFrame.new(math.sin(t * 3) * 10, 3, 5)).Position root(a).CFrame = CFrame.new(p) end) end
root(a).CFrame = yardA + Vector3.new(0, 3, 0) put(b, -140, 0)
wake() S(a).flightImmune = 0
dance(5)
check("en casa con luz estás a salvo", S(a).flight == nil)
advance(4)
root(a).CFrame = yardA + Vector3.new(0, 3, 0)
wake()
inServer(function() Night.lightsOut(S(a).yard, 12) end)
S(a).flightImmune = 0
dance(5)
check("a oscuras no lo estás", S(a).flight ~= nil or S(a).candles == 1)
advance(14)
check("la luz vuelve", not Night.isDark(S(a).yard))

-- Primera vez: solo un aviso
S(a).data.stats.pulls, S(a).data.flags.sawEye = 0, nil
put(a, 140, 0) wake() S(a).flightImmune = 0
x = 140
local candles = S(a).candles
advance(4.4, function() x -= 0.5 put(a, x, 0) end)
check("la primera vez perdona", S(a).flight == nil and S(a).data.flags.sawEye == true and S(a).candles == candles)
S(a).data.stats.pulls = 10

-- Tirar también cuenta
put(b, -140, 0) advance(6)
wake() S(a).flightImmune = 0
put(a, 140, 0)
S(a).tug = nil
for _, it in Storm.items do
	if not it.ground and not it.boss and not it.rescue and not it.tug then
		S(a).data.launcher = 10 S(a).hookReady = 0
		put(a, Storm.position(it).X + 55, Storm.position(it).Z)
		send(a, "hook", it.id) advance(0.15)
		if S(a).tug then break end
	end
end
check("enganchado durante el aviso", S(a).tug ~= nil)
S(a).tug.item.weight = 1e6
S(a).tug.state.weight = 5000
advance(0.3)
send(a, "pull", true)
for _ = 1, 100 do if S(a).flight then break end E.step(1 / 20) if S(a).tug then S(a).tug.state.pullers[a.c.player].tension = 0.3 S(a).tug.state.pullers[a.c.player].overload = 0 end end
check("tirar con el Ojo abierto te delata", S(a).tug == nil and S(a).flight ~= nil, string.format("%s %s %s ef%d", Eye.state, tostring(S(a).tug), S(a).candles, Storm.ef))

---------------------------------------------------------------- Racha
advance(6)
S(a).candles, S(b).candles, S(a).nightPulls, S(b).nightPulls = 1, 2, 2, 0
S(a).counts, S(b).counts = true, true
S(a).data.streak, S(b).data.streak = 3, 3
local flights = server("Flights")
local mult = Sessions.mult(S(a))
local eyeStep, flightStep = Eye.step, flights.step
Eye.step = function() end
untilPhase("EF5")
flights.step = function() end
-- Aquí se prueba la racha, no a The Hollow (que ahora se lleva a todos si se escapa).
local begin = flights.begin
flights.begin = function() end
untilPhase("Rain") advance(0.3)
flights.step, flights.begin = flightStep, begin
check("sobrevivir suma una noche", S(a).data.streak == 4 and S(a).data.stats.nights == 1, S(a).data.streak)
check("la racha da dinero", math.abs(Sessions.mult(S(a)) / mult - 1.4 / 1.3) < 1e-6)
check("esconderse no suma ni resta", S(b).data.streak == 3)
untilPhase("EF2") advance(1)
check("velas nuevas cada noche", S(a).candles == 2 and S(a).nightPulls == 0)
put(a, 140, 0)
S(a).flightImmune = 0
inServer(function() flights.begin(S(a), "eye") end)
check("perder una vela no rompe la racha", S(a).candles == 1 and S(a).data.streak == 4)
advance(7)
inServer(function() flights.begin(S(a), "eye") end)
check("perder las dos, sí", S(a).candles == 0 and S(a).data.streak == 0)
advance(7)

---------------------------------------------------------------- Espantapájaros
Crows.step = crowStep
untilPhase("Calm") untilPhase("EF2") advance(0.5)
local crow = Crows.crows[1]
root(b).CFrame = Layout.yardCFrame(S(b).yard) + Vector3.new(0, 3, 0)
local post = crow.post.Position
local spot = post + (-post).Unit * 45
crow.position = post
local function stare(on)
	local from = root(a).Position + Vector3.new(0, 4, 0)
	local dir = (crow.position + Vector3.new(0, 4, 0) - from)
	S(a).look = { eye = from, dir = if on then dir.Unit else -dir.Unit, t = Storm.now() }
	a.c.camera.CFrame = CFrame.lookAt(from, from + S(a).look.dir)
end
S(a).flightImmune = 0
advance(2, function() S(a).flightImmune = 0 put(a, spot.X, spot.Z) stare(true) end)
check("mirándolo no se mueve", (crow.position - post).Magnitude < 0.01, (crow.position - post).Magnitude)
advance(1.5, function() put(a, spot.X, spot.Z) stare(false) end)
local moved = (crow.position - post).Magnitude
check("si no miras, avanza", moved > 8 and moved < 30, moved)
check("el cliente nota el peligro", EV.danger > 0.1, EV.danger)
advance(1, function() stare(true) end)
check("al volver a mirar, se para", math.abs((crow.position - post).Magnitude - moved) < 1.2)
local scared = false
for _ = 1, 20 * 6 do
	put(a, spot.X, spot.Z) stare(false) E.step(1 / 20)
	if S(a).flight then
		advance(0.2)
		local gui = a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Scares")
		scared = #gui:GetChildren() > 0
		break
	end
end
check("te alcanza", S(a).flight ~= nil)
check("susto en pantalla", scared)
check("y vuelve a su poste", (crow.position - post).Magnitude < 0.01)
advance(1.5)
check("el susto se quita solo", #a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Scares"):GetChildren() == 0)
advance(8)
-- No entra donde hay luz
crow.restUntil = 0
local yardFront = Layout.yardCFrame(S(a).yard)
root(a).CFrame = yardFront * CFrame.new(0, 3, 0)
inServer(function() crow.position = (yardFront * CFrame.new(0, 0, -45)).Position end)
advance(5, function() S(a).look = nil end)
check("con luz no entra ni ataca", S(a).flight == nil)

---------------------------------------------------------------- Impostores
Crows.step = function() end
put(a, 140, 0)
local function clear() inServer(function() Carry.dropAll(S(a)) end) advance(0.2) end
clear()
inServer(function() Carry.give(S(a), { k = "Cow", v = nil, s = 1, mimic = 7 }) end)
advance(0.5)
check("la etiqueta lo delata", a.c.player.Character:FindFirstChild("Carried"):FindFirstChildWhichIsA("TextLabel", true).Text:find("Cow\n") == nil)
cash = S(a).data.cash
check("botón de soltar", a:click("Hud", "Drop")) advance(0.3)
check("soltarlo tiene premio", S(a).data.cash > cash and #S(a).carry == 0 and S(a).data.stats.spotted == 1)
inServer(function() Carry.give(S(a), { k = "Cow", v = nil, s = 1 }) end) advance(0.6)
cash = S(a).data.cash
send(a, "drop", 1) advance(0.3)
local back = false
for _, it in Storm.items do back = back or (it.k == "Cow" and it.reserved == 1) end
check("soltar uno de verdad lo devuelve, sin premio", back and S(a).data.cash == cash and #S(a).carry == 0)
inServer(function() Carry.give(S(a), { k = "Cow", v = nil, s = 1, mimic = 7 }) end)
S(a).data.jar = 1000
local before = #S(a).data.items
advance(1)
root(a).CFrame = Layout.yardCFrame(S(a).yard) * CFrame.new(0, 3, 8)
local bite, lastJar = 0, S(a).data.jar
advance(3, function() bite = math.max(bite, 1 - S(a).data.jar / math.max(1, lastJar)) lastJar = S(a).data.jar end)
check("en casa se descubre", #S(a).carry == 0 and #S(a).data.items == before and S(a).data.stats.fooled == 1)
check("se come medio tarro", bite > 0.45 and bite < 0.55, bite)
check("y apaga la luz", Night.isDark(S(a).yard))
check("lo ves corretear", E.service("Workspace"):FindFirstChild("Loose") ~= nil)
advance(Horror.DarkTime)
check("hasta que se marcha", not Night.isDark(S(a).yard) and E.service("Workspace"):FindFirstChild("Loose") == nil)
inServer(function() Carry.give(S(b), { k = "Rex", v = nil, s = 1, mimic = 3 }) end)
put(b, -140, 0) advance(0.2)
local items = #S(b).data.items
E.leave(b.c) advance(3)
check("un impostor no se cuela en el guardado", #E.storage[Config.DataStoreName]["u_2"].data.items == items)

---------------------------------------------------------------- Luz de día y de noche
local function lighting() return E.inside(a.c, function() local l = E.service("Lighting") return l.Brightness, l:FindFirstChildOfClass("Atmosphere").Density end) end
untilPhase("EF3") advance(1)
local nightLight = lighting()
untilPhase("Calm") advance(5)
local dayLight = lighting()
check("de noche hay menos luz que de día", nightLight < dayLight - 0.3, nightLight .. " / " .. dayLight)

---------------------------------------------------------------- Tinta: de noche el mapa pierde el color y al amanecer lo recupera
local function barn() return E.inside(a.c, function() local g = E.service("Workspace"):FindFirstChild("Map"):FindFirstChild("Land"):FindFirstChild("Ground"):FindFirstChild("Grass").Color return g.R - g.B, g.G - g.R end) end
local _, dayGreen = barn()
untilPhase("EF3") advance(8)
local _, nightGreen = barn()
check("la noche entinta el campo", nightGreen < 0 and dayGreen > 0, dayGreen .. " / " .. nightGreen)
untilPhase("Calm") advance(9)
local _, dawnGreen = barn()
check("el amanecer devuelve el color exacto", math.abs(dawnGreen - dayGreen) < 0.001, dawnGreen .. " / " .. dayGreen)

for i, e in E.errors do print(i, e) end
print(string.format("%d comprobaciones bien, %d mal, %d errores de ejecución", passed, failed, #E.errors))
if failed > 0 or #E.errors > 0 then process.exit(1) end
