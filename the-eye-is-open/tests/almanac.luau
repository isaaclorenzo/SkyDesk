--!nocheck
-- El almanaque, regla por regla: noches, criaturas, encargos, páginas, recuerdos y finales.
-- Uso: lune run tests/almanac [cabra|perro|noon|noches|historia|sorpresas|peligro|reglas]…   (sin nada, todo; por partes se pueden lanzar a la vez)
local process = require("@lune/process")
local E = require("./engine")
local Bot = require("./bot")
local FakeRandom = require("./Random")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Night, Eye, Crows, Creatures, Chores, Story, Omens, Carry, Flights =
	server("Sessions"), server("Storm"), server("Night"), server("Eye"), server("Scarecrows"), server("Creatures"), server("Chores"), server("Story"), server("Omens"), server("Carry"), server("Flights")
local Almanac, Layout, Items, Net = shared("Almanac"), shared("Layout"), shared("Items"), shared("Net")
local passed, failed = 0, 0
local function check(name, ok, extra) if ok then passed += 1 else failed += 1 print("FALLO: " .. name, extra or "") end end
local function advance(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function until_(limit, test, each) for _ = 1, limit * 20 do if test() then return true end E.step(1 / 20) if each then each() end end return test() end
-- Esperar a otra fase no necesita tanta finura: pasos cuatro veces más largos
local function untilPhase(name) for _ = 1, 400 * 5 do if Storm.phase == name then return true end E.step(1 / 5) end return false end
local function S(b) return Sessions.get(b.c.player) end
local function root(b) return b.c.player.Character:FindFirstChild("HumanoidRootPart") end
local function put(b, v) root(b).CFrame = CFrame.new(v.X, 3, v.Z) end
local function inServer(fn) E.inside(E.server, fn) end
local function send(b, ...) local args = table.pack(...) E.inside(b.c, function() b:shared("Net").toServer(table.unpack(args, 1, args.n)) end) end
local function has(b, gui, text)
	for _, d in b.c.player:FindFirstChild("PlayerGui"):FindFirstChild(gui):GetDescendants() do
		if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and d.Text:find(text, 1, true) then return true end
	end
	return false
end

---------------------------------------------------------------- Datos
local acrostic = ""
for _, page in Almanac.Pages do acrostic ..= page:sub(1, 1) end
check("las páginas esconden el código", shared("Config").Codes[acrostic] ~= nil, acrostic)
acrostic = ""
for _, page in Almanac.Third do acrostic ..= page:sub(1, 1):upper() end
check("el tercer libro esconde otro código", shared("Config").Codes[acrostic] ~= nil and #Almanac.Third == Almanac.PageCount, acrostic)
for _, omen in Almanac.Omens do check("Rose sabe qué pasa en " .. omen.id, Almanac.RoseTonight[omen.id] ~= nil) end
check("doce páginas y doce márgenes", #Almanac.Pages == Almanac.PageCount and #Almanac.Margins == Almanac.PageCount)
for _, omen in Almanac.Omens do for _, id in omen.creatures do check("criatura de " .. omen.id, Almanac.ById[id] ~= nil) end end
for _, chore in Almanac.Chores do check("lugar de " .. chore.id, Layout.Places[chore.place] ~= nil) end
-- Cien noches seguidas de alguien nuevo: la primera normal, presentando de una en una y sin repetir nada cercano
local Nights = shared("Nights")
local book, met, order, plans, mixes = Nights.blank(), {}, {}, {}, {}
for night = 0, 99 do
	local plan = Nights.plan({ book }, night, met, FakeRandom.new(night * 7 + 3))
	local new = 0
	for _, id in Almanac.OmenById[plan.omen].creatures do if not met[id] then new += 1 end met[id] = true end
	check("noche " .. night .. ": una novedad como mucho", new <= 1, plan.omen)
	for layer, gap in Nights.Gap do for back = 1, math.min(night, layer == "omen" and night < 14 and 1 or gap) do
		check("no vuelve tan pronto: " .. layer, plans[night + 1 - back][layer] ~= plan[layer], night)
	end end
	check("mezcla nueva", not mixes[Nights.mix(plan)], Nights.mix(plan))
	mixes[Nights.mix(plan)] = true
	Nights.remember(book, plan)
	table.insert(plans, plan) table.insert(order, plan.omen)
	if night == 9 then for _, id in { "Goat", "Lantern", "Doll", "Dog", "Noon" } do check("en diez noches sale " .. id, met[id]) end end
end
check("la primera noche es normal", order[1] == "Plain" and not table.find(order, "Plain", 2))
check("la primera sorpresa es amable", Nights.HourById[plans[1].hour].gentle)
print("  noches: " .. table.concat(order, " → ", 1, 12))
for _, haul in Nights.Hauls do for _, id in haul.items do check("objeto de " .. haul.id, Items.ById[id] ~= nil, id) end end

---------------------------------------------------------------- Preparación
E.step(0.05)
local a = Bot.new(E.join(1, "Ana"), {})
advance(2)
check("la introducción sale la primera vez", a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Intro") ~= nil)
check("y se puede saltar", a:click("Intro", "Skip"))
advance(1.5)
check("saltada, se va y no vuelve", a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Intro") == nil and S(a).data.flags.intro == true)
local b = Bot.new(E.join(2, "Beto"), {})
advance(14)
check("sin tocar nada, también termina", until_(20, function() return b.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Intro") == nil end))
local Hours = server("Hours")
local hoursStep = Hours.step
Hours.step = function() end -- la sorpresa de la una se prueba aparte
Nights.forced = "Plain"
local crowStep, choreStep, eyeStep = Crows.step, Chores.step, Eye.step
Crows.step, Chores.step = function() end, function() end
Eye.step = function() end
for _, p in { a, b } do local s = S(p) s.data.stats.pulls, s.data.stats.seen, s.data.power, s.data.flags.sawEye = 10, 3, 1000, true end
local function night(id)
	Nights.forced = id
	untilPhase("Rain") untilPhase("EF1") advance(0.3)
	for _, p in { a, b } do S(p).flightImmune = 0 end
end
local far, other = Vector3.new(-120, 0, 60), Vector3.new(120, 0, 60)
local function calm() for _, p in { a, b } do S(p).flightImmune = 0 S(p).candles = 2 end end
local function actor(id) for _, x in Creatures.actors do if x.id == id then return x end end end
local function body(p, id) return p:client("Drawings").all[id] end
local function landed(p) return until_(15, function() return S(p).flight == nil end) end
local parts = {}
local money = 0
---------------------------------------------------------------- La cabra
function parts.cabra()
night("Supper")
check("la noche llega al cliente", a:client("State").omen.id == "Supper" and Storm.mood == Almanac.OmenById.Supper.mood)
check("la cabra existe y se dibuja", actor("Goat") ~= nil and body(a, "Goat") ~= nil)
put(a, far) put(b, other)
local pulling = {}
local isPulling = Eye.isPulling
Eye.isPulling = function(s) return pulling[s] == true end
local goat = actor("Goat")
goat.ends = 0
until_(5, function() return goat.state == "warn" end, function() put(a, far) put(b, other) calm() end)
check("avisa y llama por el nombre", goat.state == "warn" and goat.target ~= nil and has(a, "Book", "SUPPER"), goat.state)
check("ya sabes qué es la cabra", S(a).data.met.Goat and S(b).data.met.Goat)
until_(3, function() return goat.state == "listen" end)
S(a).tug = { fake = true, item = {}, state = { pullers = {} } }
S(b).tug = { fake = true, item = {}, state = { pullers = {} } }
pulling[S(a)] = true
money = S(b).data.cash
for _ = 1, 20 do inServer(function() Creatures.step(1 / 20) end) if goat.state == "chase" then break end end
check("quien sigue tirando ha contestado", goat.state == "chase" and goat.target == S(a), goat.state)
S(a).tug, S(b).tug = nil, nil
pulling = {}
until_(6, function() return S(a).flight ~= nil end, function() put(a, far) S(a).flightImmune = 0 end)
check("y va a por él", S(a).flight ~= nil and S(a).candles == 1, S(a).candles)
advance(0.2)
check("con su susto", #a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Scares"):GetChildren() > 0)
landed(a) calm()
put(a, far) put(b, other)
goat.ends = 0
until_(5, function() return goat.state == "listen" end, function() put(a, far) put(b, other) calm() end)
S(b).tug = { fake = true, item = {}, state = { pullers = {} } }
for _ = 1, 10 do inServer(function() Creatures.step(1 / 20) end) end
S(b).tug = nil
money = S(b).data.cash
until_(6, function() return goat.state == "walk" end)
check("quien suelta cobra", S(b).data.cash > money and S(b).flight == nil)
-- Dentro de una parcela con luz no llega
goat.ends = 0
until_(5, function() return goat.state == "listen" end, function() put(b, other) calm() end)
inServer(function() goat.target = S(b) goat.state = "chase" goat.ends = Storm.now() + 5 end)
advance(4, function() root(b).CFrame = Layout.yardCFrame(S(b).yard) + Vector3.new(0, 3, 0) S(b).flightImmune = 0 end)
check("la parcela con luz protege", S(b).flight == nil and goat.state == "walk", goat.state)
Eye.isPulling = isPulling

---------------------------------------------------------------- El farol
night("Lamps")
local lamp = actor("Lantern")
check("el farol trae un regalo", lamp.extra.item ~= nil and Items.ById == nil or lamp.part:GetAttribute("K") ~= nil)
advance(0.5)
check("se ve el regalo y la luz", body(a, "Lantern").gift ~= nil and body(a, "Lantern").light.Brightness > 1)
put(b, other)
local near = lamp.position + Vector3.new(5, 0, 0)
until_(9, function() return lamp.state == "lit" and lamp.ends - Storm.now() > 3 end, calm)
until_(3, function() return S(a).flight ~= nil end, function() put(a, near) calm() end)
check("encendido, te lleva", S(a).flight ~= nil)
landed(a) calm() put(a, far)
until_(20, function() return lamp.state == "out" end, function() put(a, far) end)
advance(0.3)
check("apagado, se queda a oscuras", body(a, "Lantern").light.Brightness < 0.5)
local gifted = lamp.extra.item
until_(3, function() return lamp.state == "gone" end, function() put(a, lamp.position + Vector3.new(4, 0, 0)) calm() end)
check("apagado, el regalo es tuyo", lamp.state == "gone" and #S(a).carry == 1 and S(a).carry[1].item.k == gifted.k and S(a).flight == nil)
inServer(function() Carry.dropAll(S(a)) end)
check("y luego se va a otro sitio", until_(20, function() return lamp.state == "lit" end, function() put(a, far) calm() end))

end

---------------------------------------------------------------- El perro
function parts.perro()
night("Dog")
local dog = actor("Dog")
check("con el perro no hay espantapájaros", Storm.mood.crows == "none")
until_(40, function() return dog.state == "sit" end, function() put(a, far) put(b, other) calm() end)
check("se sienta entre alguien y el tornado", dog.state == "sit", dog.state)
local function look(p, at, on)
	local from = root(p).Position + Vector3.new(0, 4, 0)
	local dir = (at + Vector3.new(0, 4, 0) - from).Unit
	S(p).look = { eye = from, dir = if on then dir else -dir, t = Storm.now() }
	p.c.camera.CFrame = CFrame.lookAt(from, from + S(p).look.dir)
end
local victim = if dog.last == S(a) then a else b
local where = if victim == a then far else other
advance(1.3, function() dog.ends = Storm.now() + 5 put(victim, where) calm() look(victim, dog.position, true) end)
check("la mirada lo enfada y el cliente avisa", dog.state == "sit" and (dog.part:GetAttribute("Mood") or 0) >= 0.4 and has(victim, "Book", "LOOK AWAY"), string.format("ánimo %s, a %.0f, vuelo %s, seguro %s, aviso %s", tostring(dog.part:GetAttribute("Mood")), ((root(victim).Position - dog.position) * Vector3.new(1, 0, 1)).Magnitude, tostring(S(victim).flight ~= nil), tostring(Night.safe(root(victim).Position)), tostring(victim:client("Drawings").stare())))
advance(1.5, function() dog.ends = Storm.now() + 5 put(victim, where) calm() look(victim, dog.position, false) end)
check("si apartas la vista se calma", dog.state == "sit" and dog.part:GetAttribute("Mood") == 0, dog.part:GetAttribute("Mood"))
until_(8, function() return S(victim).flight ~= nil end, function() if dog.state == "sit" then dog.ends = Storm.now() + 5 end put(victim, where) calm() look(victim, dog.position, true) end)
check("si no, te lleva", S(victim).flight ~= nil)
landed(victim) calm()

---------------------------------------------------------------- La muñeca
night("Doll")
local doll = actor("Doll")
until_(20, function() return doll.state == "held" end, function() put(a, far) put(b, other) calm() end)
local holder = if doll.target == S(a) then a else b
local friend = if holder == a then b else a
advance(0.3)
check("la lleva alguien y se le avisa", doll.state == "held" and holder:client("State").doll == true and has(holder, "Tasks", "GET RID OF HER"))
advance(1.2)
put(friend, root(holder).Position + Vector3.new(4, 0, 0))
advance(0.4)
check("tocando a otro, se pasa", doll.target == S(friend) and holder:client("State").doll == false and friend:client("State").doll == true)
put(holder, if holder == a then far else other)
advance(0.3)
money = S(friend).data.cash
put(friend, Layout.Well + Vector3.new(6, 0, 0))
advance(0.4)
check("el pozo la acepta y paga", doll.state == "gone" and S(friend).data.cash > money and S(friend).flight == nil)
doll.ends = 0
until_(5, function() return doll.state == "held" end, function() put(a, far) put(b, other) calm() end)
holder = if doll.target == S(a) then a else b
doll.ends = Storm.now() + 0.5
root(holder).CFrame = Layout.yardCFrame(S(holder).yard) + Vector3.new(0, 3, 0)
until_(3, function() return S(holder).flight ~= nil end, calm)
check("en casa tampoco se libra", S(holder).flight ~= nil)
landed(holder) calm()

end

---------------------------------------------------------------- Miss Noon
function parts.noon()
night("School")
local noon = actor("Noon")
local function ask()
	noon.ends = 0
	until_(20, function() return noon.state == "asking" end, function() if noon.state == "gone" then noon.ends = 0 end put(a, far) put(b, other) calm() end)
	advance(0.2)
	return if noon.target == S(a) then a else b
end
local pupil = ask()
local q = noon.extra.question
check("pregunta con tres respuestas distintas", #q.answers == 3 and q.answers[1] ~= q.answers[2] and q.answers[2] ~= q.answers[3] and q.answers[1] ~= q.answers[3])
check("se ve la pizarra", has(pupil, "Book", q.text) and has(pupil, "Book", q.answers[2]))
money = S(pupil).data.cash
check("se contesta tocando", pupil:click("Book", "Answer" .. q.right))
advance(0.3)
check("bien: estrella y dinero", S(pupil).data.cash > money and S(pupil).flight == nil and noon.state == "gone" and not pupil:client("ui/Book").asking)
pupil = ask()
pupil:click("Book", "Answer" .. (noon.extra.question.right % 3 + 1))
advance(0.3)
check("mal: castigada", S(pupil).flight ~= nil)
landed(pupil)
pupil = ask()
advance(0.5, function() put(pupil, -root(pupil).Position) end)
check("marcharse es de mala educación", S(pupil).flight ~= nil)
landed(pupil)
for _ = 1, 40 do
	pupil = ask()
	q = noon.extra.question
	check("pregunta sensata", q.right and #q.answers == 3 and q.answers[1] ~= q.answers[2] and q.answers[2] ~= q.answers[3] and q.answers[1] ~= q.answers[3], table.concat(q.answers, "|"))
	send(pupil, "answer", q.right)
	advance(0.1)
	if Storm.ef == 0 then night("School") noon = actor("Noon") end
end

end

---------------------------------------------------------------- Apagón y ánimo de la noche
function parts.noches()
night("Blackout")
advance(26)
local dark = 0
for i = 1, 8 do if E.service("Workspace"):FindFirstChild("Map"):FindFirstChild("Yards"):FindFirstChild("Yard" .. i):GetAttribute("Dark") then dark += 1 end end
check("el apagón deja tres parcelas a oscuras", dark == 3, dark)
advance(20)
night("Fog") advance(4)
check("la niebla se espesa", a:client("Ink").fog > 0.8, a:client("Ink").fog)
night("Harvest")
Crows.step = crowStep
advance(0.2)
Crows.step = function() end
untilPhase("Rain") advance(0.2)
check("de día no queda ninguna criatura", #Creatures.actors == 0 and #E.service("Workspace"):FindFirstChild("Creatures"):GetChildren() == 1) -- queda el punto de Ella, sin vestir

---------------------------------------------------------------- Encargos
end
function parts.encargos()
Chores.step = choreStep
night("Plain")
check("a media noche llega un encargo", until_(120, function() return Chores.active ~= nil end, function() put(a, far) put(b, other) end))
advance(0.3)
check("y se ve qué hacer", has(a, "Tasks", Chores.active.chore.name))
local function chore(id)
	inServer(function() Chores.active = nil Chores.begin(Almanac.ChoreById[id]) end)
	advance(0.2)
	money = S(a).data.cash
	S(a).flightImmune = Storm.now() + 90
end
local clock = 0
local function tick(fn) return function() clock += 1 / 20 fn(clock) end end
local flat = Vector3.new(1, 0, 1)
local mill, barn, phone = Layout.Places.Mill[1], Layout.Places.Barn[1], Layout.Places.House[1]
-- El molino: hay que correr en círculo
chore("Mill")
advance(3, function() put(a, mill + Vector3.new(6, 0, 0)) end)
check("molino: quedarse quieto no lo mueve", Chores.active.done[1] < 0.05, Chores.active.done[1])
advance(3, tick(function(t) put(a, mill + Vector3.new(6, 0, math.sin(t * 6) * 3)) end))
check("ir y venir tampoco", Chores.active.done[1] < 0.5, Chores.active.done[1])
until_(14, function() return Chores.active == nil end, tick(function(t) put(a, mill + Vector3.new(math.sin(t * 3) * 7, 0, math.cos(t * 3) * 7)) end))
check("molino: el Ojo no oye", Chores.active == nil and S(a).data.cash > money and S(a).data.stats.chores == 1)
Eye.step = eyeStep
Eye.noise = 0
inServer(function() Eye.noise = 1 end) advance(1)
check("ni con mucho ruido", Eye.state == "asleep", Eye.state)
Eye.step = function() end
-- La campana: hay que saltar
local function lift(who, v) root(who).CFrame = CFrame.new(v.X, 3 + v.Y, v.Z) end
local function hop(t) return Vector3.new(0, math.max(0, math.sin(t * 6)) * 7, 0) end
chore("Bell")
advance(3, function() put(a, barn) end)
check("campana: de pie no suena", Chores.active.done[1] == 0)
until_(14, function() return Chores.active == nil end, tick(function(t) lift(a, barn + hop(t)) end))
local home = true
for _, crow in Crows.crows do home = home and crow.restUntil > Storm.now() + 30 end
check("campana: todos a casa", Chores.active == nil and home)
-- Las tumbas: hay que estarse quieto
chore("Graves")
S(a).candles = 1
advance(4, tick(function(t) put(a, Layout.Places.Graves[1] + Vector3.new(math.sin(t * 5) * 4, 0, 0)) end))
check("tumbas: moviéndose no prende", Chores.active.done[1] < 0.5, Chores.active.done[1])
for i = 1, 3 do advance(3.3, function() put(a, Layout.Places.Graves[i]) end) end
check("tumbas: vuelve una vela", Chores.active == nil and S(a).candles == 2, S(a).candles)
-- El pozo: hay que darle algo
chore("Well")
inServer(function() Carry.dropAll(S(a)) end) -- puede haber recogido algo durante la lluvia
put(a, Layout.Well) advance(0.5)
check("el pozo no acepta manos vacías", Chores.active ~= nil, Storm.phase .. " " .. S(a).data.cash - money .. " " .. #S(a).carry)
inServer(function() Carry.give(S(a), { k = "Cow", v = nil, s = 1 }) end) advance(0.5)
check("pozo: paga y llena el viento de oro", Chores.active == nil and #S(a).carry == 0 and Storm.goldUntil > Storm.now() and S(a).data.cash > money)
-- El teléfono: Rose dice
chore("Phone")
put(a, phone) advance(0.4)
check("teléfono: da una orden", Chores.active.order ~= nil and has(a, "Tasks", "ROSE SAYS"))
local orders, traps = {}, 0
local function obey(t)
	local order = Chores.active and Chores.active.order
	local at, look = phone, Vector3.new(0, 0, -1)
	if order then
		if order.trap then traps += 1 elseif order.id == "Jump" then at += hop(t) elseif order.id == "Spin" then look = Vector3.new(math.sin(t * 4), 0, math.cos(t * 4)) end
		orders[order.id] = true
	end
	lift(a, at)
	root(a).CFrame = CFrame.lookAt(root(a).Position, root(a).Position + look)
end
for round = 1, 6 do
	until_(50, function() return Chores.active == nil end, tick(obey))
	check("teléfono: obedeciendo, se acaba", Chores.active == nil, round)
	advance(0.3)
	if round == 1 then check("teléfono: alguien contesta", has(a, "Book", "ON THE LINE")) end
	if round < 6 then chore("Phone") end
end
check("han salido las tres órdenes y alguna trampa", orders.Jump and orders.Freeze and orders.Spin and traps > 0)
chore("Phone") put(a, phone) advance(0.4)
Chores.active.done[1] = 2
Chores.active.order = { id = "Jump", trap = true, ends = Storm.now() + 9, fresh = false }
until_(3, function() return Chores.active.done[1] < 2 end, tick(function(t) lift(a, phone + hop(t)) end))
check("si no lo dice Rose y lo haces, retrocede", Chores.active.done[1] == 1, Chores.active.done[1])
-- La gallina: hay que cogerla, y se puede coger corriendo a 24
chore("Hen")
local pos, spent = Layout.Places.Coop[1] * flat, 0
until_(55, function() return Chores.active == nil end, function()
	spent += 1 / 20
	local leg = Chores.active and Chores.active.leg
	if leg then
		local hen = leg.from:Lerp(leg.to, math.clamp((Storm.now() - leg.t0) / (leg.t1 - leg.t0), 0, 1))
		local way = (hen - pos) * flat
		if way.Magnitude > 0.1 then pos += way.Unit * math.min(way.Magnitude, 24 / 20) end
	end
	put(a, pos)
end)
print(string.format("  una persona sola coge la gallina en %.1f s", spent))
check("gallina: uno solo la coge, pero no a la primera", Chores.active == nil and spent > 3 and spent < 45, spent)
check("y era de oro", S(a).carry[1] ~= nil and S(a).carry[1].item.k == "Chicken" and S(a).carry[1].item.v == "Golden")
inServer(function() Carry.dropAll(S(a)) end) advance(0.3)
check("la gallina desaparece del campo", a:client("Fx").folder:FindFirstChild("Hen") == nil)
-- La carta: hay que llevarla
chore("Letter")
local letter, pulls = Layout.Places.Letter, S(a).nightPulls
put(a, letter[2]) advance(0.5)
check("carta: sin carta no hay entrega", Chores.active ~= nil and Chores.active.holder == nil)
put(a, letter[1]) advance(0.5)
check("carta: la coge", Chores.active.holder == a.c.player and has(a, "Tasks", "YOU HAVE THE LETTER"))
inServer(function() S(a).flight = { t0 = Storm.now(), to = far } end) advance(0.3)
check("carta: si vuela, se pierde", Chores.active.holder == nil and Chores.active.done[1] == 0)
inServer(function() S(a).flight = nil end)
put(a, letter[1]) advance(0.5) put(a, letter[2]) advance(0.5)
check("carta: entregada, cuenta como un tirón", (Chores.active == nil or Chores.active.chore.id ~= "Letter") and S(a).nightPulls == pulls + 1, string.format("%s, %d tirones y antes %d, %s, vuela %s", Chores.active and table.concat(Chores.active.done, "/") or "acabado", S(a).nightPulls, pulls, Storm.phase, tostring(S(a).flight ~= nil)))
advance(0.3)
chore("Mill") Chores.active.ends = Storm.now() put(a, far) advance(0.3)
check("no hacerlo no castiga", Chores.active == nil and a:client("State").chore == nil and S(a).flight == nil)
Chores.step = function() end

end

---------------------------------------------------------------- Páginas, recuerdos y finales
function parts.historia()
local story = S(a).data.story
story.pages, story.edition, story.ending, story.keepsake = 0, 1, "", ""
night("Plain")
check("cae una página", Story.page ~= nil and a:client("State").page ~= nil)
put(a, Story.page) advance(0.3)
check("quien la encuentra la lee", story.pages == 1 and S(a).pageTonight)
local text = Almanac.Pages[1]:sub(1, 20)
check("y se ve en pantalla", until_(25, function() return has(a, "Book", text) end, function() put(a, far) S(a).flightImmune = Storm.now() + 2 end))
put(a, Story.page) advance(0.3)
check("una por noche", story.pages == 1)
put(b, Story.page) advance(0.3)
check("no se la quita a nadie", S(b).pageTonight and S(b).data.story.pages >= 1)
send(a, "keepsake", "Socks") advance(0.2)
check("sin leer no hay recuerdos", story.keepsake == "")
send(a, "ending", "Close") advance(0.2)
check("ni final", story.edition == 1)
story.pages = 12 S(a).dirty = true advance(0.3)
for _, k in { "Socks", "Glasses", "Feather", "Key" } do send(a, "keepsake", k) advance(0.2) check("se lleva " .. k, story.keepsake == k) end
send(a, "keepsake", "Crayon") advance(0.2)
check("la cera, solo al final", story.keepsake == "Key")
local mult = Sessions.mult(S(a))
send(a, "ending", "Rose") advance(0.2)
check("Rose no sale en la primera vuelta", story.edition == 1)
E.inside(a.c, function() a:client("ui/Panels").open("Almanac") end) advance(0.2)
check("el botón del final está", has(a, "Panels", "DRAW ITS EYELID SHUT"))
for _, tab in { "TabDrawings", "TabPages", "TabKeepsakes", "TabTonight" } do check("pestaña " .. tab, a:click("Panels", tab)) advance(0.1) end
check("se pulsa", a:click("Panels", "EndingClose")) advance(0.5)
check("final escrito", story.edition == 2 and story.ending == "Close" and story.pages == 0)
check("con su escena", a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Ending") ~= nil)
check("y su premio", Sessions.mult(S(a)) > mult)
check("la escena se cierra sola", until_(60, function() return a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Ending") == nil end, function() S(a).flightImmune = Storm.now() + 2 end))
check("título sobre la cabeza", root(a):FindFirstChild("Title") ~= nil)
story.pages = 12
send(a, "ending", "Rose") advance(0.5)
check("Rose vuelve a casa", story.edition == 3 and a.c.player:GetAttribute("Rose") == true)
advance(1)
local rose = false
for _, d in b:client("Fx").folder:GetChildren() do rose = rose or d.Name == "Rose" end
check("y todos la ven en su parcela", rose)
send(a, "keepsake", "Crayon") advance(0.2)
check("con la cera roja", story.keepsake == "Crayon")
put(b, Vector3.new(-90, 0, 90))
b.c.camera.CFrame = CFrame.lookAt(Vector3.new(-90, 6, 90), Vector3.new(-90, 6, -200))
-- El tercer libro: escribe Rose, y la última página es una puerta
check("ya no se puede repetir el de Rose", not Almanac.canEnd({ pages = 12, edition = 3 }, "Rose") and not Almanac.canEnd({ pages = 11, edition = 3 }, "Door"))
send(a, "keepsake", "Door") advance(0.2)
check("la puertecita aún no", story.keepsake == "Crayon")
story.pages = 12
local before = Sessions.mult(S(a))
send(a, "ending", "Door") advance(0.5)
check("bajan todos", story.edition == 4 and a.c.player:GetAttribute("Home") == true and Sessions.mult(S(a)) > before)
check("treinta y seis páginas", Almanac.read(story) == 36)
advance(0.2)
check("y arriba quedan estrellas", a:client("Ink").home == true)
send(a, "keepsake", "Door") advance(0.2)
check("se lleva la puertecita", story.keepsake == "Door")
S(a).pageTonight, S(a).candles, S(a).doorUsed = false, 2, false
if Story.page then
	put(a, Story.page) advance(0.3)
	check("en vez de páginas, notas", S(a).pageTonight and story.pages == 0)
end
inServer(function() server("Night").taken(S(a), "test") end)
check("la puertecita salva una vela", S(a).candles == 2 and S(a).doorUsed)
inServer(function() server("Night").taken(S(a), "test") end)
check("pero solo una", S(a).candles == 1)
story.keepsake = "Crayon"
local glimpsed = false
E.inside(b.c, function() glimpsed = b:client("Vibe").glimpse(root(b)) end)
check("a veces hay una niña saludando a lo lejos", glimpsed)
until_(60, function() return a.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Ending") == nil end)
end

---------------------------------------------------------------- Ninguna noche igual
function parts.sorpresas()
-- Tres amigos con historias distintas, cada uno con su cuaderno: a nadie se le repite lo de anoche
Nights.forced = nil
local books, before, seenMix, twice = { Nights.blank(), Nights.blank(), Nights.blank() }, {}, { {}, {}, {} }, 0
local met = { Goat = true, Lantern = true, Doll = true, Dog = true, Noon = true }
for n = 1, 120 do
	-- A ratos juega uno solo (o en otro servidor), a ratos dos, a ratos los tres
	local group = {}
	for i = 1, 3 do if (n // (i * 2)) % 2 == 0 or i == 1 + n % 3 then table.insert(group, i) end end
	local with = {} for _, i in group do table.insert(with, books[i]) end
	local plan = Nights.plan(with, 20, met, FakeRandom.new(n * 31))
	for _, i in group do
		for layer in Nights.Gap do check("grupo: anoche no fue igual (" .. layer .. ")", not before[i] or before[i][layer] ~= plan[layer], n) end
		if seenMix[i][Nights.mix(plan)] then twice += 1 end
		seenMix[i][Nights.mix(plan)], before[i] = true, plan
		Nights.remember(books[i], plan)
	end
end
check("grupo: ninguna mezcla repetida en 120 noches", twice == 0, twice)
-- El tema no regala fortunas: lo que vale de media cada altura, con tema y sin él
local ratios, total, n_ = {}, 0, 0
for _, haul in Nights.Hauls do
	local plain, themed = 0, 0
	for band = 1, 6 do
		local a0, w0, a1, w1 = 0, 0, 0, 0
		for _, def in Items.ByBand[band] do
			local k = def.chance * Nights.boost(haul, def)
			a0 += def.chance * def.income w0 += def.chance a1 += k * def.income w1 += k
		end
		total += (a1 / w1) / (a0 / w0) n_ += 1
		check("altura " .. band .. " de " .. haul.id .. " no se dispara", (a1 / w1) / (a0 / w0) < 2.6, (a1 / w1) / (a0 / w0))
	end
end
print(string.format("  con tema, las cosas valen de media x%.2f", total / n_))
-- El calendario de tormentas: cien horas sin dos especiales iguales seguidas
local Storms, specials = shared("Storms"), 0
for c = 1, 1000 do
	local now_, last_ = Storms.typeFor(c), Storms.typeFor(c - 1)
	if now_ ~= "Normal" then specials += 1 check("tormentas seguidas", now_ ~= last_, now_) end
	if c % 10 == 0 then check("Galaxia a las en punto", now_ == "Galaxy") end
end
check("más de la mitad, especiales", specials == 600, specials)

-- En el juego de verdad: seis noches seguidas, lo que se ve y lo que se guarda
Nights.forced = nil
local papers, themes, skies = {}, {}, {}
for n = 1, 6 do
	untilPhase("Rain") untilPhase("EF1") advance(1)
	local plan = Omens.plan
	check("el plan llega al cliente", a:client("State").omen.id == plan.omen and a:client("State").haul.id == plan.haul and a:client("State").paper == plan.paper)
	check("y se apunta en su cuaderno", #S(a).data.nights.mixes >= n and S(a).data.nights.last.haul[#S(a).data.nights.last.haul] == plan.haul)
	check("la noche dice qué se ha tragado", has(a, "Book", Nights.HaulById[plan.haul].title))
	check("tema distinto", plan.haul ~= themes[n - 1]) themes[n] = plan.haul
	untilPhase("EF4")
	local mine, all = 0, 0
	for _, item in Storm.items do if not item.ground then all += 1 if table.find(Nights.HaulById[plan.haul].items, item.k) then mine += 1 end end end
	check("el tornado va lleno de eso", mine / all > 0.3, plan.haul .. " " .. mine .. "/" .. all)
	print(string.format("  noche %d: %s · %s · %s · %s · papel %s · del tema %d de %d", n, plan.omen, plan.haul, plan.hour, Storm.type, plan.paper, mine, all))
end

-- La una de la madrugada, sorpresa por sorpresa
Nights.forced = "Plain"
Hours.step = hoursStep
local function startNight() Hours.tonight = nil untilPhase("Rain") untilPhase("EF3") Hours.tonight = nil advance(0.2) calm() end
startNight()
local function begin(id) inServer(function() Hours.begin(id) end) advance(0.3) end
local function over() inServer(function() Hours.active = nil end) end
begin("Quiet")
check("sorpresa: se anuncia", has(a, "Book", Nights.HourById.Quiet.title) and has(a, "Hud", Nights.HourById.Quiet.title))
over()
local function ground() local n = 0 for _, item in Storm.items do if item.ground then n += 1 end end return n end
local floor = ground() begin("Shower") check("llueven cosas", ground() - floor >= 10, ground() - floor) over()
local function count(test) local n = 0 for _, item in Storm.items do if test(item) then n += 1 end end return n end
local gold = count(function(i) return i.v == "Golden" end) begin("Gold")
check("brilla el oro", count(function(i) return i.v == "Golden" end) >= gold + 4 and Storm.goldUntil > Storm.now()) over()
local fakes = count(function(i) return i.mimic end) begin("Toys")
check("tres juguetes de Walt", count(function(i) return i.mimic end) >= fakes + 3) over()
local zaps = count(function(i) return i.v == "Charged" end) begin("Thunder") advance(8)
check("rayos por todas partes", count(function(i) return i.v == "Charged" end) >= zaps + 3) over()
Crows.crows[1].position = Vector3.new(0, 0, 90) begin("Bell")
check("la campana los manda a casa", Crows.crows[1].restUntil > Storm.now() + 20) over()
-- Pasar lista: cobra quien está, y más si sois dos
startNight() begin("RollCall")
local w = Layout.Well
local paid, paidB = S(a).data.cash, S(b).data.cash
until_(40, function() return Hours.active == nil end, function() put(a, w + Vector3.new(8, 0, 0)) put(b, w + Vector3.new(-8, 0, 0)) calm() S(a).flightImmune = Storm.now() + 2 S(b).flightImmune = Storm.now() + 2 end)
check("pasar lista paga a los dos", S(a).data.cash > paid and S(b).data.cash > paidB) advance(0.3)
check("y lo dice", has(a, "Popups", "PRESENT") or has(a, "Hud", "PRESENT"))
-- La pesadilla: se abre dos veces, sola
Eye.step = eyeStep
startNight() inServer(function() Eye.lull(60) end) begin("Nightmare")
local opens, was = 0, Eye.state
until_(28, function() return false end, function() calm() S(a).flightImmune, S(b).flightImmune = Storm.now() + 2, Storm.now() + 2 if Eye.state == "open" and was ~= "open" then opens += 1 end was = Eye.state end)
check("la pesadilla abre el Ojo dos veces", opens == 2, opens)
Eye.step = function() end
-- El suelo suelta a la gente
startNight()
local Workspace_ = E.service("Workspace")
begin("Float") advance(0.4)
local hum = a.c.player.Character:FindFirstChildOfClass("Humanoid")
check("flotar: pesa menos y salta más", Workspace_.Gravity < 100 and hum.JumpHeight > 20)
local left, stars = 0, Hours.active.stars
for _ in stars do left += 1 end
check("flotar: hay estrellas y se ven", left >= 10 and a:client("Fx").folder:FindFirstChild("Star") ~= nil, left)
money = S(a).data.cash
root(a).CFrame = CFrame.new(stars[1]) S(a).flightImmune = Storm.now() + 60 advance(0.3, function() root(a).CFrame = CFrame.new(stars[1] or far) end)
check("flotar: la estrella paga", S(a).data.cash > money and Hours.active.stars[1] == nil)
until_(40, function() return Hours.active == nil end, calm)
advance(0.3)
check("y luego todo vuelve a pesar", Workspace_.Gravity > 190 and hum.JumpHeight < 8 and a:client("Fx").folder:FindFirstChild("Star") == nil)
-- La rayuela, en orden
startNight()
begin("Hopscotch") advance(0.3)
money = S(a).data.cash S(a).flightImmune = Storm.now() + 60
local function step(i) local p = Layout.Hopscotch[i].Position put(a, Vector3.new(p.X, 0, p.Z)) advance(0.25) end
step(3) check("rayuela: no se puede empezar por la tres", (Hours.active.hops[a.c.player] or 0) == 0)
for i = 1, 8 do step(i) end
check("rayuela: las ocho, y paga", Hours.active.hops[a.c.player] == 8 and S(a).data.cash > money and a:client("Fx").folder:FindFirstChild("Hop") == nil)
over() advance(0.3)
-- Y sale sola a su hora
Eye.step = function() end
untilPhase("Rain") untilPhase("EF3")
local plan = Omens.plan
check("a la una sale la que tocaba", until_(40, function() return Hours.active ~= nil end, calm) and Hours.active.hour.id == plan.hour)
local late = Bot.new(E.join(3, "Cora"), {}) advance(3)
check("quien llega tarde también la ve", late:client("State").hour ~= nil and late:client("State").haul.id == plan.haul)
check("y no cambia la noche de los demás", Omens.plan == plan)
end

---------------------------------------------------------------- El peligro: cada noche, peor que la anterior
function parts.peligro()
local Horror, Tugs = shared("Horror"), server("Tugs")
for d = 1, 60 do
	local x, y = Horror.heat(d), Horror.heat(d + 1)
	check("más difícil " .. d, y > x and Horror.stir(y) < Horror.stir(x) and Horror.openTime(3, y) > Horror.openTime(3, x) and Horror.noiseMult(y) > Horror.noiseMult(x)
		and Horror.crowSpeed(3, y) > Horror.crowSpeed(3, x) and Horror.mimicChance(3, y) > Horror.mimicChance(3, x) and Horror.quota(d + 1) >= Horror.quota(d) and Horror.dangerPay(d + 1) >= Horror.dangerPay(d))
	check("nunca imposible " .. d, Horror.stir(y) >= 1.4 and Horror.crowSpeed(5, y) < 21 and Horror.quota(d) <= 6)
end
-- El tornado crece y barre más, pero nunca llega a una parcela ni deja a nadie fuera del alcance de su primera cuerda
local StormMath = shared("StormMath")
local keep = StormMath.heat
StormMath.heat = 0 local small = StormMath.captureRadius(5)
StormMath.heat = 1 local big, far_, touches = StormMath.captureRadius(5), 0, false
for t = 0, 3000, 0.5 do
	local c = StormMath.center(t, t // 360, nil)
	far_ = math.max(far_, c.Magnitude)
	for y = 1, 8 do if c.Magnitude > 1 and Layout.inYard(y, c + c.Unit * big) then touches = true end end
end
StormMath.heat = keep
check("el tornado crece con el peligro", big > small * 1.5 and big < shared("Gear").Launchers[1].range - 12, big)
check("y nunca entra en una parcela", not touches, far_)
check("la primera noche, como siempre", Horror.heat(1) == 0 and Horror.quota(1) == 1 and Horror.dangerPay(1) == 1)
-- Amanecer: cuatro maneras de acabar la noche
local begin = Flights.begin
Flights.begin = function() end
local function dawnWith(danger, candles, pulls, counts)
	night("Plain")
	local s = S(a)
	s.danger, s.data.stats.danger, s.data.streak = danger, danger, 2
	untilPhase("EF5")
	s.candles, s.nightPulls, s.counts = candles, pulls, counts
	untilPhase("Rain") advance(0.3)
	return s.data
end
local d = dawnWith(5, 1, 3, true) check("sobrevivir sube el peligro", d.stats.danger == 6 and d.streak == 3, d.stats.danger)
check("y lo dice", has(a, "Popups", "DANGER 6"))
d = dawnWith(5, 1, 2, true) check("sin la cuota no cuenta", d.stats.danger == 5 and d.streak == 2) check("y dice cuánto faltó", has(a, "Popups", "2 of 3"))
d = dawnWith(5, 0, 9, true) check("si te lleva, la misma noche te espera", d.stats.danger == 5) check("y lo dice también", has(a, "Popups", "DANGER 5"))
d = dawnWith(5, 0, 9, false) check("quien llegó tarde ni gana ni pierde", d.stats.danger == 5 and d.streak == 2 and not has(a, "Popups", "GOT YOU"))
Flights.begin = begin
-- La media de los presentes manda en lo compartido, y se enseña
S(a).data.stats.danger, S(b).data.stats.danger = 9, 7
for _, p in { a, b } do S(p).data.met = { Goat = true } end
night("Plain") advance(0.5)
check("el cliente ve el mismo tornado", E.require(a.c, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("StormMath")).heat == Storm.heat)
check("peligro del servidor", Storm.danger == 8 and Storm.heat == Horror.heat(8), Storm.danger)
check("cada uno ve el suyo y su cuota", has(a, "Hud", "0/" .. Horror.quota(9)) and has(b, "Hud", "0/" .. Horror.quota(7)))
untilPhase("EF2") advance(0.5)
check("de madrugada sale otro dibujo, uno conocido", actor("Goat") ~= nil and #Creatures.actors == 1, #Creatures.actors)
check("y se avisa", has(a, "Book", "ANOTHER DRAWING"))
-- The Hollow: los demás dibujos se esconden
untilPhase("EF5") until_(60, function() return Storm.bigOne ~= nil end, function() calm() end)
Crows.step = crowStep
advance(0.5, calm)
local goat = actor("Goat")
check("la cabra se esconde de The Hollow", Storm.bigOne ~= nil and goat.state ~= "warn" and goat.state ~= "listen" and goat.state ~= "chase", goat.state)
advance(5, calm)
check("y sigue escondida", goat.state ~= "warn" and goat.state ~= "listen" and goat.state ~= "chase", goat.state)
local out = 0 for _, crow in Crows.crows do if crow.position ~= crow.post.Position then out += 1 end end
check("los espantapájaros también", out == 0, out)
Crows.step = function() end
-- Si se escapa, se lleva a todos
put(a, far) put(b, other)
until_(60, function() return S(a).flight ~= nil and S(b).flight ~= nil end, function() for _, p in { a, b } do S(p).flightImmune = 0 if not S(p).flight then S(p).candles = 2 end end if not S(a).flight then put(a, far) end if not S(b).flight then put(b, other) end end)
check("si se escapa se lleva a todos, tiraran o no", S(a).flight ~= nil and S(b).flight ~= nil)
end

---------------------------------------------------------------- La escalera: lo que va aprendiendo
function parts.escalera()
local Horror, Paper, Config = shared("Horror"), server("Paper"), shared("Config")
local last = 1
for _, rule in Horror.Rules do
	check("la escalera va en orden: " .. rule.id, rule.at > last and #rule.title <= 28 and #rule.text <= 62, #rule.title .. "/" .. #rule.text) last = rule.at
	check("se aprende justo a su nivel: " .. rule.id, Horror.learned(rule.id, rule.at) and not Horror.learned(rule.id, rule.at - 1))
	check("y antes se anuncia: " .. rule.id, Horror.nextRule(rule.at - 1) == rule)
end
check("al final no queda nada", Horror.nextRule(30) == nil)
check("el espantapájaros de más sale a su nivel", Horror.crows(2, 4, Horror.heat(5)) == 2 and Horror.crows(2, 4, Horror.heat(4)) == 1)
local function both(danger)
	for _, p in { a, b } do local d = S(p).data d.stats.danger, d.stats.seen, d.stats.pulls = danger, 20, 20 d.met = { Goat = true, Lantern = true, Doll = true, Noon = true } end
	night("Plain") advance(0.3)
end
local function darkOnes() local n, mine = 0, false for i = 1, 8 do if Night.isDark(i) then n += 1 mine = mine or i == S(a).yard or i == S(b).yard end end return n, mine end
-- La caja de fusibles
both(5) untilPhase("EF4") advance(1)
check("con peligro 5 no se va la luz", darkOnes() == 0)
both(6)
check("se presenta la regla nueva", until_(30, function() return has(a, "Book", "FUSE BOX") end, calm))
untilPhase("EF4") advance(0.5)
local n, mine = darkOnes()
check("con peligro 6, una parcela, y de alguien", n == 1 and mine, n)
check("y se le dice", has(a, "Popups", "lamps went out") or has(b, "Popups", "lamps went out"))
advance(Horror.LampsOut + 1, calm)
check("vuelve sola", darkOnes() == 0)
untilPhase("EF5") advance(0.5)
check("y otra a las cinco", darkOnes() == 1)
-- Fingir: puede parpadear dos veces
Eye.step = eyeStep
local chance = Horror.blinkChance
Horror.blinkChance = function() return 1 end
local function opens(danger)
	both(danger) untilPhase("EF2")
	inServer(function() Eye.dream() end)
	local count, was = 0, "asleep"
	until_(60, function() return count > 0 and Eye.state == "asleep" end, function() put(a, far) put(b, other) S(a).flightImmune, S(b).flightImmune = Storm.now() + 2, Storm.now() + 2 if Eye.state == "open" and was ~= "open" then count += 1 end was = Eye.state end)
	return count
end
local nine, ten = opens(9), opens(10)
check("hasta el nueve, un parpadeo; desde el diez, dos", nine == 2 and ten == 3, nine .. " " .. ten)
Horror.blinkChance = function() return 0 end
-- El rencor: a quien la despertó no le pasa una
local function grudge(danger)
	both(danger) untilPhase("EF2")
	inServer(function() Eye.noise = 0 Eye.add(a.c.player, 1) end)
	until_(20, function() return Eye.state == "open" end, function() put(a, far) put(b, other) S(a).flightImmune, S(b).flightImmune = Storm.now() + 0.5, Storm.now() + 0.5 end)
	advance(Horror.Grace + 0.5, function() put(a, far) put(b, other) end)
	S(a).flightImmune, S(b).flightImmune = 0, 0
	-- Los dos dan el mismo paso corto
	for i = 1, 5 do put(a, far + Vector3.new(i * 0.5, 0, 0)) put(b, other + Vector3.new(i * 0.5, 0, 0)) advance(0.05) end
	return S(a).flight ~= nil, S(b).flight ~= nil
end
local a11, b11 = grudge(11)
local a12, b12 = grudge(12)
check("un paso corto se perdona, menos a quien la despertó", not a11 and not b11 and a12 and not b12, table.concat({ tostring(a11), tostring(b11), tostring(a12), tostring(b12) }, " "))
Horror.blinkChance = chance
Eye.step = function() end
-- Tres dibujos
both(18) untilPhase("EF2") advance(0.5, calm)
check("con 18, el segundo antes de medianoche", #Creatures.actors == 1, #Creatures.actors)
untilPhase("EF5") advance(0.5, calm)
check("y un tercero al final", #Creatures.actors == 2, #Creatures.actors)
-- El periódico
S(a).tally, S(b).tally = { wakes = 3, still = 4 }, { flights = 2 }
S(a).prize = { value = 5e5, name = "Golden Cow" }
local lines = Paper.write()
local text = table.concat(lines, " | ")
check("tres titulares, con los dos dentro", #lines == 3 and text:find("ANA") ~= nil and text:find("BETO") ~= nil, text)
print("  " .. text)
S(a).tally, S(b).tally, S(a).prize = { wakes = 1, bigones = 1, chores = 1 }, { fooled = 1, flights = 1 }, nil
for _ = 1, 30 do for _, l in Paper.write() do check("una vez no se cuenta", not l:find("x1") and not l:find("%%d") and not l:find("  "), l) end end
S(a).tally, S(b).tally, S(a).prize = {}, {}, nil
lines = Paper.write()
check("y si no pasa nada, también hay periódico", #lines == 3 and lines[1] ~= lines[2] and lines[2] ~= lines[3], table.concat(lines, " | "))
for _ = 1, 200 do S(a).tally, S(b).tally = {}, {} for _, key in { "wakes", "flights", "still", "pulls", "fooled", "spotted", "chores", "drawers", "eights", "bigones", "assists", "perfect" } do S(a).tally[key], S(b).tally[key] = math.random(0, 12), math.random(0, 12) end for _, l in Paper.write() do check("el titular cabe", #l <= 75, l) end end
for _, p in { a, b } do S(p).counts, S(p).candles, S(p).nightPulls = true, 2, 9 end
S(a).danger, S(b).danger = 9, 9 Storm.danger = 9
untilPhase("Rain") advance(1.2)
check("llega el periódico y avisa de que ha aprendido", has(a, "Popups", "The Morning Almanac") and has(a, "Popups", "LEARNED SOMETHING"))
-- Insignias: apagadas no molestan, y si Roblox falla se intentará otro día
Config.Badges.FirstPull = 123
inServer(function() server("Badges").check(S(a)) end) advance(0.2)
Config.Badges.FirstPull = 0
check("las insignias no rompen nada", true)
end

function parts.reglas()
local Horror = shared("Horror")
-- Desde la luz no se roba
night("Plain") untilPhase("EF2")
local home = Layout.yardCFrame(S(a).yard)
local function free() for _, it in Storm.items do if not it.ground and not it.boss and not it.rescue and not it.tug and it.weight < 400 then return it end end end
S(a).data.launcher = 10
root(a).CFrame = home + Vector3.new(0, 3, 0) S(a).hookReady = 0
send(a, "hook", free().id) advance(0.2)
check("desde casa con luz no se engancha", S(a).tug == nil and has(a, "Popups", "from the light"))
local spot = Storm.position(free())
for _ = 1, 20 do local it = free() local p = Storm.position(it) put(a, Vector3.new(p.X + 55, 0, p.Z)) S(a).hookReady = 0 S(a).flightImmune = Storm.now() + 9 if not Night.safe(root(a).Position) then send(a, "hook", it.id) end advance(0.15) if S(a).tug then break end end
check("desde el campo sí", S(a).tug ~= nil, tostring(spot))
root(a).CFrame = home + Vector3.new(0, 3, 0) advance(0.4)
check("y no vale meterse en casa con la cuerda", S(a).tug == nil, string.format("%s, a oscuras %s, a %.0f de casa, vuela %s, rescate %s", Storm.phase, tostring(Night.isDark(S(a).yard)), (root(a).Position - home.Position).Magnitude, tostring(S(a).flight ~= nil), tostring(S(a).tug and S(a).tug.item.rescue ~= nil)))
-- El Ojo: el molino vale aunque estuviera despierta, y solo parpadea una vez
Eye.step = eyeStep
Eye.state = "asleep" advance(0.2)
inServer(function() Eye.dream() end) check("despierta", Eye.state == "stirring") inServer(function() Eye.lull(30) check("un sueño no se pierde", Eye.dream() == false) end)
until_(20, function() return Eye.state == "asleep" end, calm)
Eye.noise = 0 inServer(function() Eye.add(a.c.player, 1) end) advance(1)
check("adormecida después de despertarse", Eye.noise == 0 and Eye.state == "asleep")
local chance = Horror.blinkChance
Horror.blinkChance = function() return 1 end
inServer(function() Eye.dream() end)
local opens, was, warned = 0, "", false
until_(25, function() return Eye.state == "asleep" end, function() calm() if Eye.state == "open" and was ~= "open" then opens += 1 end was = Eye.state if has(a, "Hud", "BLINKED") then warned = true end end)
check("parpadea una vez, avisa y se cierra", opens == 2 and warned, opens)
Horror.blinkChance = chance
Eye.step = function() end
-- Miss Noon no pregunta lo que no has podido aprender
for _, row in Almanac.Lessons do check("lección", #row >= 4 and (row[5] == nil or type(row[5]) == "number" or Almanac.ById[row[5]] ~= nil)) end
for _, p in { a, b } do S(p).data.met = { Noon = true } S(p).data.story.pages, S(p).data.story.edition = 0, 1 end
night("School")
local noon, asked = actor("Noon"), {}
for _ = 1, 6 do
	noon.ends = 0
	until_(20, function() return noon.state == "asking" end, function() if noon.state == "gone" then noon.ends = 0 end put(a, far) put(b, other) calm() end)
	local text = noon.extra.question and noon.extra.question.text
	for _, row in Almanac.Lessons do if row[1] == text then table.insert(asked, row) check("pregunta justa", row[5] == nil, text) end end
	noon.ends = 0 until_(3, function() return noon.state ~= "asking" end, calm) for _, p in { a, b } do landed(p) end
end
check("y sí pregunta", #asked >= 2, #asked)
end

local order_ = { "peligro", "reglas", "sorpresas", "cabra", "perro", "noon", "noches", "historia" }
for _, name in if #process.args > 0 then process.args else order_ do parts[name]() end

for i, e in E.errors do print(i, e) end
print(string.format("%d comprobaciones bien, %d mal, %d errores de ejecución", passed, failed, #E.errors))
