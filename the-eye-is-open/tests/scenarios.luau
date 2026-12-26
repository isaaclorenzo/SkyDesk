--!nocheck
-- Situaciones límite: guardado, bloqueos, compras, tramposos, salidas a mitad de acción.
local process = require("@lune/process")
local E = require("./engine")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
E.boot()
local function server(name)
	return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name))
end
local function sharedServer(name)
	return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name))
end
local Sessions, Storm, Yards, Data, Carry = server("Sessions"), server("Storm"), server("Yards"), server("Data"), server("Carry")
local Config, Items, Gear, Layout = sharedServer("Config"), sharedServer("Items"), sharedServer("Gear"), sharedServer("Layout")
Config.Passes.DoubleCash.id, Config.Passes.BigBackpack.id = 11, 12
Config.Products.CashSmall.id, Config.Products.SummonGalaxy.id = 21, 22
Config.GroupId = 5
local Eye = server("Eye")
local eyeStep = Eye.step
Eye.step = function() end -- el Ojo tiene su propio apartado; aquí molestaría
local passed, failed = 0, 0
local function check(name, ok, extra)
	if ok then passed += 1 else failed += 1 print("FALLO: " .. name, extra or "") end
end
local bots = {}
local function advance(seconds, moving)
	for _ = 1, math.ceil(seconds * 20) do
		E.step(1 / 20)
		if moving then for _, b in bots do b:step(1 / 20) end end
	end
end
local function join(id, name, options)
	local b = Bot.new(E.join(id, name, options), options)
	table.insert(bots, b)
	return b
end
local function S(b) return Sessions.get(b.c.player) end
local function send(b, ...)
	local args = table.pack(...)
	E.inside(b.c, function() b:shared("Net").toServer(table.unpack(args, 1, args.n)) end)
end
local function root(b) return b.c.player.Character:FindFirstChild("HumanoidRootPart") end
local function key(b) return "u_" .. b.c.player.UserId end
local store = function() return E.storage[Config.DataStoreName] end

-- 1. Entrar, perfil nuevo
local a = join(1, "Ana")
advance(3)
check("sesión creada", S(a) ~= nil)
check("cartel de la parcela", E.service("Workspace"):FindFirstChild("Map"):FindFirstChild("Yard1", true):FindFirstChild("Sign", true):FindFirstChildWhichIsA("TextLabel", true).Text == "Ana's Yard")
check("bloqueo puesto", store()[key(a)].lock ~= nil)

-- 2. Irse con algo encima lo guarda en la parcela
Carry.give(S(a), { k = "Cow", v = "Golden", s = 1 })
advance(0.5)
local player = a.c.player
E.leave(a.c)
advance(3)
check("lo que llevabas se guarda", #store()[key(a)].data.items == 1 and store()[key(a)].data.items[1].k == "Cow")
check("bloqueo suelto al salir", store()[key(a)].lock == nil)
check("sesión borrada", Sessions.get(player) == nil)
check("parcela libre", Yards.owner(1) == nil)
check("sin modelos huérfanos", E.service("Workspace"):FindFirstChild("YardItems"):FindFirstChildWhichIsA("Model") == nil)

-- 3. Volver: progreso y dinero sin conexión
E.now += 3600
a = join(1, "Ana")
advance(3)
check("vuelve con su vaca", #S(a).data.items == 1)
check("ganó dinero fuera", S(a).data.jar > 100, S(a).data.jar)
check("ventana de bienvenida", a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Popups") ~= nil and a:click("Popups", "IT'S IN MY CASH JAR!"))

-- 4. Partida abierta en otro servidor
store()["u_2"] = { data = { cash = 5 }, lock = { job = "otro", t = E.epoch + math.floor(E.now) } }
local b = join(2, "Beto")
advance(4)
check("espera al otro servidor", S(b) == nil)
store()["u_2"].lock = nil
advance(8)
check("entra cuando se libera", S(b) ~= nil and S(b).data.cash >= 5)
check("partida vieja completada con campos nuevos", S(b) ~= nil and S(b).data.stats.pulls == 0 and S(b).data.slots == Config.StartSlots)

-- 5. Mejoras: cobran justo y no dejan negativo
local s = S(a)
s.data.cash = 59
send(a, "yard", "launcher") advance(0.3)
check("sin dinero no hay mejora", s.data.launcher == 1 and s.data.cash == 59)
s.data.cash = 60
send(a, "yard", "launcher") send(a, "yard", "launcher") advance(0.3)
check("mejora cobrada una vez", s.data.launcher == 2 and s.data.cash == 0, s.data.cash)

-- 6. Fusionar
for _ = 1, 3 do Yards.add(s, { k = "Duck", v = nil, s = 1, r = 0 }) end
local uid = s.data.items[#s.data.items].uid
send(a, "yard", "fuse", uid) advance(0.3)
local giants = 0
for _, it in s.data.items do if it.k == "Duck" and it.s == 2 then giants += 1 end end
check("tres patos hacen un pato gigante", giants == 1 and #s.data.items == 2, #s.data.items)

-- 7. Parcela llena: cambiar y vender
while #s.data.items < s.data.slots do Yards.add(s, { k = "Duck", v = nil, s = 1, r = 0 }) end
Carry.give(s, { k = "Rex", v = nil, s = 1 })
root(a).CFrame = Layout.yardCFrame(s.yard) + Vector3.new(0, 3, 0)
advance(5)
check("no cabe: sigue en las manos", #s.carry == 1)
check("botón de cambio en pantalla", a:click("Popups", "SWAP WITH"))
advance(0.5)
local hasRex = false
for _, it in s.data.items do hasRex = hasRex or it.k == "Rex" end
check("cambio hecho", hasRex and #s.carry == 0 and #s.data.items == s.data.slots)

-- 8. Rescate completo
S(b).data.stats.playtime = 0
s.data.stats.playtime = 1000
s.data.power = 1e6
local before = E.now
local starsBefore = 0
for _, it in s.data.items do starsBefore += it.r end
local rescuedAt
for _ = 1, 20 * 400 do
	E.step(1 / 20)
	for _, it in Storm.items do
		if it.rescue and it.rescue.player == a.c.player and not it.tug and not s.flight then
			root(a).CFrame = CFrame.new(Storm.position(it) - Vector3.new(30, 15, 0))
			if E.now % 1 < 0.05 then send(a, "hook", it.id) send(a, "pull", true) end
		end
	end
	if s.tug and E.now % 1 < 0.05 then send(a, "pull", true) end
	if process.args[1] == "log" and E.now % 5 < 0.05 then print(math.floor(E.now % 360), Storm.phase, Storm.rescueUser, next(s.lifted), s.flight ~= nil, s.tug and s.tug.state.progress, #s.data.items, s.data.stats.playtime) end
	local stars = 0
	for _, it in s.data.items do stars += it.r end
	if stars > starsBefore then rescuedAt = E.now - before break end
end
check("rescate da estrella", rescuedAt ~= nil)
check("nada queda en el aire", next(s.lifted) == nil)

-- 9. Tramposos: basura por la red
local bad = { "x", -1, 0 / 0, 1e300, true, Vector3.zero, a.c.player, { 1, 2, { k = "x" } }, string.rep("a", 5000) }
local errorsBefore = #E.errors
local cash = S(b).data.cash
for _, name in { "ready", "hook", "pull", "letgo", "grab", "yard", "full", "buy", "claim", "setting", "look", "drop", "nada" } do
	for _, v in bad do
		send(b, name, v)
		for _, w in bad do send(b, name, v, w) end
		advance(0.3)
	end
	send(b, name)
	for _, action in { "sell", "fuse", "launcher", "trainer", "slot", "rank", "swap", "pass", "product", "daily", "gift", "quest", "code", "group" } do
		for _, v in bad do send(b, name, action, v) end
		advance(0.25)
	end
end
check("los tramposos no rompen el servidor", #E.errors == errorsBefore, #E.errors)
check("el tramposo no gana lanzador", S(b).data.launcher == 1)
check("inundar mensajes no bloquea a otros", S(a) ~= nil)
-- Enganchar desde la otra punta del mapa
local far
for _, it in Storm.items do if not it.ground and not it.boss then far = it break end end
root(b).CFrame = CFrame.new(900, 3, 900)
advance(1.2)
if far then send(b, "hook", far.id) advance(0.3) check("no engancha a distancia imposible", S(b).tug == nil) end

-- 10. Compras: una vez, guardadas, y no se repiten
cash = s.data.cash
send(a, "buy", "product", "CashSmall") advance(1.5)
check("producto concedido", s.data.cash > cash and E.lastReceipt.result:find("PurchaseGranted") ~= nil, E.lastReceipt and E.lastReceipt.result)
check("recibo guardado", #store()[key(a)].data.receipts == 1)
cash = s.data.cash
local again
E.task.spawn(function() again = tostring(E.raw(E.service("MarketplaceService")).props.ProcessReceipt({ PlayerId = 1, ProductId = 21, PurchaseId = E.lastReceipt.PurchaseId })) end)
advance(1)
check("recibo repetido no paga dos veces", s.data.cash == cash and again:find("PurchaseGranted") ~= nil)
send(a, "buy", "pass", "DoubleCash") advance(1)
check("pase activo al momento", s.passes.DoubleCash == true)
send(a, "buy", "product", "SummonGalaxy") advance(1)
check("tormenta invocada en cola", #Storm.queue == 1)

-- 11. DataStore caído a ratos: no se pierde nada
E.dataFail = 0.5
s.data.cash = 777
for i = 1, 6 do E.inside(E.server, function() E.task.delay(i * 0.2, function() Data.save(a.c.player) end) end) end
advance(3)
E.dataFail = 0
advance(8)

-- 12. Subir de rango
s.data.launcher = 6
s.data.cash = 9e6
s.data.items[1].v = "Golden"
send(a, "letgo") advance(1)
for _ = 1, 60 do if next(s.lifted) or s.flight then advance(1) end end
Carry.dropAll(s)
s.data.cash = 9e6
send(a, "yard", "rank") advance(0.5)
check("sube de rango", s.data.rank == 1 and s.data.launcher == 1 and #s.data.items <= 3, s.data.rank)
check("conserva fuerza inicial del rango", s.data.power == Gear.startPower(1), s.data.power)

-- 13. Irse a mitad de un tirón, y morir a mitad de otro
for _ = 1, 20 * 380 do
	if Storm.ef > 0 and next(Storm.items) then break end
	E.step(1 / 20)
end
local function hookAny(b2)
	S(b2).data.launcher = 10
	for _, it in Storm.items do
		if not it.ground and not it.tug and not it.rescue and not it.boss then
			S(b2).flight = nil
			root(b2).CFrame = CFrame.new(Storm.position(it) * Vector3.new(1, 0, 1) + Vector3.new(60, 3, 0))
			S(b2).flightImmune = Storm.now() + 60
			S(b2).hookReady = 0
			send(b2, "hook", it.id)
			advance(0.15)
			if S(b2).tug then return it end
		end
	end
end
local it = hookAny(b)
check("engancha", it ~= nil)
b.c.player.Character:FindFirstChildOfClass("Humanoid").Health = 0
advance(0.3)
check("al morir se suelta", S(b).tug == nil and (not it or it.tug == nil))
advance(4)
check("reaparece", b.c.player.Character ~= nil and b.c.player.Character:FindFirstChild("Launcher") ~= nil)
it = hookAny(b)
E.leave(b.c)
advance(3)
check("al irse se suelta el objeto", it == nil or it.tug == nil)
check("guardado al irse", store()["u_2"].lock == nil)

-- 14. Servidor lleno
local extra = {}
for i = 1, 8 do extra[i] = join(100 + i, "P" .. i, { headless = true }) end
advance(6)
check("el noveno no entra", #E.kicks >= 1)
check("ocho parcelas", Yards.owner(8) ~= nil)

-- 15. Cierre del servidor
E.shutdown()
check("todo guardado al cerrar", store()[key(a)].lock == nil and store()[key(a)].data.rank == 1)

for w in E.warnings do print("AVISO", w) end
for i, e in E.errors do print(i, e) end
print(string.format("%d comprobaciones bien, %d mal, %d errores de ejecución", passed, failed, #E.errors))
if failed > 0 or #E.errors > 0 then process.exit(1) end
