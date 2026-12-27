--!nocheck
-- La casa abandonada, de principio a fin. Uso: lune run tests/casa
local E = require("./engine")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, House, Eye, Creatures, Flights, Carry, Night = server("Sessions"), server("Storm"), server("House"), server("Eye"), server("Creatures"), server("Flights"), server("Carry"), server("Night")
local Layout, Almanac, Nights, Storms, Horror = shared("Layout"), shared("Almanac"), shared("Nights"), shared("Storms"), shared("Horror")
Nights.forced = "Plain"
local passed, failed = 0, 0
local function check(name, ok, extra)
	if ok then passed += 1 else failed += 1 print("FALLO: " .. name, extra == nil and "" or extra) end
end
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function inServer(fn) local out E.inside(E.server, function() out = fn() end) return out end

-- Geometría
for i = 1, 8 do
	for j = 1, 8 do
		local a, b = Layout.bed(i), Layout.drawer(j)
		check("cama " .. i .. " y mueble " .. j .. " no se pisan", math.abs(a.X - b.X) > 9 or math.abs(a.Z - b.Z) > 5.9)
	end
	check("cama dentro", Layout.indoors(Layout.House.Inside * Layout.bed(i)))
	check("mueble dentro", Layout.indoors(Layout.House.Inside * Layout.drawer(i)))
	check("el campo no es la casa", not Layout.indoors(Layout.yardCFrame(i).Position))
end
check("el porche está fuera", not Layout.indoors(Layout.House.Porch.Position))
check("ocho dibujos, ocho niños", #Almanac.Sheets == 8)
for _, sheet in Almanac.Sheets do check("dibujo de " .. sheet.child, Almanac.ById[sheet.creature] ~= nil) end

local a, b = Bot.new(E.join(1, "Ana"), {}), Bot.new(E.join(2, "Beto"), {})
run(3)
local function S(x) return Sessions.get(x.c.player) end
local function root(x) return x.c.player.Character:FindFirstChild("HumanoidRootPart") end
local folder = E.service("Workspace"):FindFirstChild("House")
local function use(x, name) E.fire(folder:FindFirstChild(name):FindFirstChild("Ask").Triggered, E.server, x.c.player) run(0.05) end
local function view(x) return x:client("State") end
local function screen(x, name) return x.c.player.PlayerGui:FindFirstChild("Attic", true):FindFirstChild(name, true) end
for _, x in { a, b } do local s = S(x) s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye, s.data.flags.intro = 20, 3, true, true end
Eye.step = function() end

-- De día está cerrada
while Storm.ef ~= 0 do run(1) end
root(a).CFrame = Layout.House.Porch
use(a, "Enter")
check("de día no se entra", not S(a).indoors)
while Storm.phase ~= "EF1" do run(0.5) end
run(1)
check("cada noche, cajones nuevos", next(S(a).house.opened) == nil and S(a).house.sheet ~= S(a).house.candle)

-- Se anuncia sola cuando ya no queda página que buscar
S(a).pageTonight = true S(a).dirty = true
root(a).CFrame = CFrame.new(Layout.House.Porch.Position * 0.7 + Vector3.new(0, 3, 0))
local function strip() for _, l in a.c.player.PlayerGui:GetDescendants() do if l:IsA("TextLabel") and l.Text == "THE OLD HOUSE IS OPEN" then local x = l while x and x:IsA("GuiObject") do if not x.Visible then return false end x = x.Parent end return true end end return false end
local told = false
for _ = 1, 400 do run(0.05) if strip() then told = true break end end
check("la pantalla cuenta que la casa está abierta", told)

-- Entrar
use(a, "Enter")
run(0.5)
check("de noche sí", S(a).indoors and Layout.indoors(root(a).Position))
check("el cliente lo sabe", view(a).indoors == true)
check("dentro no te toca nada de fuera", Night.safe(root(a).Position))
check("se conoce a Ella", S(a).data.met.Mother == true)
check("no hay cuerda dentro", view(a).target == nil)
inServer(function() for id in Storm.items do E.pick = id break end end)
check("sin tornado en el techo", S(a).flight == nil)
local place = root(a).CFrame

-- Cajones: en los ocho hay un dibujo, una vela si te falta, y dinero
local s = S(a)
s.candles = 1
local cash, mult = s.data.cash, Sessions.mult(s)
local before = House.ends
use(a, "Drawer1")
check("abrir hace que suba antes", House.ends < before - 1)
check("un cajón se abre una vez", (function() local n = s.data.stats.drawers use(a, "Drawer1") return s.data.stats.drawers == n end)())
House.ends = Storm.now() + 60
for i = 2, 8 do use(a, "Drawer" .. i) end
run(1)
check("ocho abiertos", s.data.stats.drawers == 8, s.data.stats.drawers)
check("un dibujo por noche", Sessions.sheets(s.data) == 1 and s.data.sheets.Tom == true)
check("la vela vuelve", s.candles == 2, s.candles)
check("y dinero", s.data.cash > cash)
check("el dibujo paga para siempre", math.abs(Sessions.mult(s) / mult - 1.02) < 0.001, Sessions.mult(s) / mult)
local lid = E.service("Workspace"):FindFirstChild("Map"):FindFirstChild("Inside"):FindFirstChild("Nursery")
check("el dibujo cuelga en la pared", lid:FindFirstChild("Sheet1").Transparency == 0 or lid:FindFirstChild("Sheet1").Transparency == 1)

-- Pasos: a la cama
House.ends = Storm.now()
run(0.3)
check("pasos en la escalera", House.state == "steps" and view(a).mother == "steps", House.state)
check("se avisa", screen(a, "Message").Visible and screen(a, "Message").Text:find("COMING") ~= nil, screen(a, "Message").Text)
use(a, "Bed3")
run(0.3)
check("en la cama", s.bed == 3 and view(a).bed == 3 and root(a).Anchored)
check("tumbado boca arriba", root(a).CFrame.LookVector.Y > 0.99)
check("cama ocupada", (function() use(b, "Enter") run(0.2) use(b, "Bed3") return S(b).indoors and S(b).bed == nil end)())
use(b, "Bed4")
check("la de al lado sí", S(b).bed == 4)
local said, flights = {}, 0
while House.state ~= "count" do run(0.2) end
run(0.3)
check("botón de levantarse", screen(a, "GetUp").Visible)
local candles = s.candles
local seen = false
while House.state == "count" do
	run(0.2)
	if screen(a, "Spoken").Visible then said[screen(a, "Spoken").Text] = true end
	seen = seen or a:client("Drawings").all.Mother.rise == 1
end
check("se la ve pasar", seen)
check("cuenta dos", said['"One."'] and said['"Two."'] and not said['"Three."'])
check("y no están todos", said['"' .. Almanac.verdict(2) .. '"'])
check("en la cama no pasa nada", s.candles == candles and s.indoors and S(b).indoors)
E.inside(a.c, function() a:shared("Net").toServer("getUp") end)
run(0.3)
check("te levantas", s.bed == nil and not root(a).Anchored and Layout.indoors(root(a).Position))

-- Levantado: la primera vez solo te echa; la segunda, te lleva el viento
while House.state ~= "gone" do run(0.2) end
House.ends = Storm.now()
for _ = 1, 200 do run(0.1) if not s.indoors then break end end
check("la primera vez, a la calle y sin castigo", not s.indoors and s.candles == candles and s.flight == nil)
check("al porche", (root(a).Position - Layout.House.Porch.Position).Magnitude < 12, root(a).Position)
check("con un momento para mirar", s.flightImmune > Storm.now() + 1)
run(4)
use(a, "Enter")
run(4)
while House.state == "count" do run(0.2) end
House.ends = Storm.now()
local flew = false
for _ = 1, 200 do run(0.1) if s.flight then flew = true break end end
check("la segunda vuelas", flew and s.candles == candles - 1 and not s.indoors, s.candles)
check("Beto sigue acostado", S(b).bed == 4 and S(b).indoors)
while s.flight do run(0.5) end

-- Acostar cosas: siete como mucho, y la octava tiene que respirar
E.inside(b.c, function() b:shared("Net").toServer("getUp") end)
run(0.2)
House.ends = Storm.now() + 500
local t = S(b)
for i = 1, 8 do
	if i ~= 4 then
		inServer(function() Carry.give(t, { k = "Duck", v = nil, s = 1 }) end)
		local had = t.data.cash
		use(b, "Bed" .. i)
		check("acuesta el " .. i, House.tucked[i] ~= nil and #t.carry == 0 and t.data.cash > had)
	end
end
check("siete llenas", House.filled() == 7)
inServer(function() Carry.give(t, { k = "Cow", v = nil, s = 1 }) end)
use(b, "Bed4")
check("la octava no admite cosas", House.filled() == 7 and #t.carry == 1)
inServer(function() Carry.drop(t, 1) end)
inServer(function() Carry.give(t, { k = "Cow", v = nil, s = 1, mimic = 5 }) end)
check("un impostor no se deja acostar", (function() use(b, "Bed4") return #t.carry == 1 end)())
inServer(function() Carry.drop(t, 1) end)
use(b, "Bed4")
check("la octava eres tú", t.bed == 4)
House.ends = Storm.now()
t.candles = 1
local had, eights = t.data.cash, false
for _ = 1, 400 do run(0.1) if House.state == "eight" then eights = true break end end
check("cuenta ocho", eights and t.data.stats.eights == 1)
check("y paga", t.data.cash > had + 500 and t.candles == 2)
run(1)
check("se lee", screen(b, "Message").Text == "SHE COUNTED EIGHT", screen(b, "Message").Text)
run(10)
check("las camas quedan libres", House.filled() == 0 and House.state == "gone")
House.ends = 0
run(3)
check("esa noche ya no vuelve", House.state == "gone")

-- Amanece
while Storm.ef > 0 do run(1) end
run(1)
check("al amanecer, todos fuera", not t.indoors and t.bed == nil and not Layout.indoors(root(b).Position) and not root(b).Anchored)
check("de día otra vez cerrada", (function() use(b, "Enter") return not t.indoors end)())

-- Irse del juego acostado, y reaparecer
while Storm.phase ~= "EF1" do run(0.5) end
run(1)
use(b, "Enter") run(0.2) use(b, "Bed8")
check("acostado en la ocho", t.bed == 8)
E.leave(b.c)
run(1)
use(a, "Enter") run(0.2) use(a, "Bed8")
check("su cama queda libre", s.bed == 8)
root(a).Parent:FindFirstChildOfClass("Humanoid").Health = 0
run(6)
check("reaparece en su parcela", not s.indoors and s.bed == nil and Layout.inYard(s.yard, root(a).Position), root(a).Position)
-- Un tramposo que se cuela por el suelo
root(a).CFrame = Layout.House.Inside * CFrame.new(0, 3, 0)
s.movedAt = 0
run(0.5)
check("colarse no vale", not Layout.indoors(root(a).Position))
check("sin errores", #E.errors == 0, E.errors[1])
print(passed .. " bien, " .. failed .. " mal")
