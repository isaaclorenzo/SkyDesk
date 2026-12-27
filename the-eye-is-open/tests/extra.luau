--!nocheck
-- The Extra One: se viste de amigo. Uso: lune run tests/extra
local E, Bot = require("./engine"), require("./bot")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3.new, roblox.CFrame
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Sessions, Storm, Eye, Creatures, Crows = server("Sessions"), server("Storm"), server("Eye"), server("Creatures"), server("Scarecrows")
local Horror, Almanac, Nights, Layout = shared("Horror"), shared("Almanac"), shared("Nights"), shared("Layout")
local passed, failed = 0, 0
local function check(name, ok, extra) if ok then passed += 1 else failed += 1 print("FALLO: " .. name, extra == nil and "" or extra) end end
for _, name in { "Ana", "Beto", "xX_Pro_99", "Li", "A", "BBB", "Ñandú", "Иван", "たけし", "Big Joe", "zzz" } do
	for seed = 1, 9 do
		local wrong = Horror.wrongPerson(name, seed)
		check("nombre falso de " .. name, wrong ~= name and utf8.len(wrong) ~= nil, wrong)
	end
end
Nights.forced = "Headcount"
Eye.step, Crows.step = function() end, function() end
local a, b = Bot.new(E.join(1, "Ana"), {}), Bot.new(E.join(2, "Beto"), {})
local function run(seconds, each) for _ = 1, math.ceil(seconds * 20) do E.step(1 / 20) if each then each() end end end
local function S(x) return Sessions.get(x.c.player) end
local function root(x) return x.c.player.Character:FindFirstChild("HumanoidRootPart") end
run(3)
for _, x in { a, b } do local s = S(x) s.data.stats.pulls, s.data.stats.seen, s.data.flags.sawEye, s.data.flags.intro = 20, 4, true, true end
while Storm.phase ~= "EF1" do run(0.5) end
check("está en la noche", Creatures.has("Extra"))
local actor for _, x in Creatures.actors do if x.id == "Extra" then actor = x end end
local spotA, home = V(-60, 3, 70), Layout.yardCFrame(S(b).yard).Position + V(0, 3, 0)
local function look(x, to) x.c.camera.CFrame = CF.lookAt(root(x).Position + V(0, 5, 0), to) end
local gaze = "away"
local function hold()
	root(a).CFrame = CF.new(spotA) S(a).flight = nil
	root(b).CFrame = CF.new(home) -- Beto está a salvo, en casa
	look(b, home + V(0, 5, 500))
	look(a, if gaze == "at" then actor.position + V(0, 4, 0) else spotA + (spotA - actor.position) * V(1, 0, 1) + V(0, 5, 0))
end
local function wait_(state, limit) for _ = 1, limit * 20 do hold() E.step(1 / 20) if actor.state == state then return true end end return false end
check("aparece", wait_("walk", 40))
check("va a por quien está fuera, vestido del otro", actor.target == S(a) and actor.part:GetAttribute("Wears") == 2)
check("a la espalda y lejos", (actor.position - spotA * V(1, 0, 1)).Magnitude > 30, (actor.position - spotA).Magnitude)
run(0.2, hold)
local d = a:client("Drawings").all.Extra
check("se ve a Beto", d.mask ~= nil and d.mask:FindFirstChild("HumanoidRootPart") ~= nil)
local wrong = d.mask:FindFirstChildOfClass("Humanoid").DisplayName
check("con el nombre mal", wrong ~= "Beto" and wrong ~= "" and #wrong >= 4, wrong)
check("y sin gancho", d.mask:FindFirstChild("Launcher") == nil and b.c.player.Character:FindFirstChild("Launcher") ~= nil)
local still = true for _, part in d.mask:GetDescendants() do if part:IsA("BasePart") then still = still and part.Anchored and not part.CanCollide end end
check("quieto y sin chocar", still)
local from = (actor.position - spotA * V(1, 0, 1)).Magnitude
run(1.5, hold)
local after = (actor.position - spotA * V(1, 0, 1)).Magnitude
check("se acerca si no miras", after < from - 8, from - after)
gaze = "at" run(0.6, hold)
local at = actor.position run(0.5, hold)
check("se para si lo miras", (actor.position - at).Magnitude < 0.1)
run(0.5, hold)
local alarm = a.c.player.PlayerGui:FindFirstChild("Book")
local text = false for _, l in alarm:GetDescendants() do if l:IsA("TextLabel") and l.Visible and l.Text == "KEEP LOOKING!" then text = true end end
check("se anima a seguir", text)
local cash = S(a).data.cash
check("se deshace", wait_("caught", 6))
run(0.2, hold)
check("cae el disfraz", d.mask == nil and d.rise == 1)
check("y paga", S(a).data.cash > cash)
check("se guarda en el almanaque", S(a).data.met.Extra == true)
check("se va", wait_("gone", 4))
-- Si nadie lo mira, llega
gaze = "away"
local candles = S(a).candles
check("vuelve", wait_("walk", 40))
local caught = false
for _ = 1, 12 * 20 do root(a).CFrame = CF.new(spotA) look(a, spotA + (spotA - actor.position) * V(1, 0, 1) + V(0, 5, 0)) root(b).CFrame = CF.new(home) E.step(1 / 20) if S(a).flight then caught = true break end end
check("si no lo miras, te lleva", caught and S(a).candles == candles - 1)
run(0.3)
check("no deja nada suelto", d.mask == nil)
check("avisa una vez de que hay alguien detrás", d.warned == true)
-- Volver a casa lo despista
while S(a).flight do run(0.5) end
S(a).flightImmune = 0
check("tercera visita", wait_("walk", 60))
run(0.3, function() root(a).CFrame = CF.new(Layout.yardCFrame(S(a).yard).Position + V(0, 3, 0)) end)
check("en casa desaparece", actor.state == "gone")
-- A solas se viste de ti
E.leave(b.c) run(1)
b = nil
hold = function() root(a).CFrame = CF.new(spotA) S(a).flight = nil end
wait_ = function(state, limit) for _ = 1, limit * 20 do hold() E.step(1 / 20) if actor.state == state then return true end end return false end
check("a solas también", wait_("walk", 60) and actor.part:GetAttribute("Wears") == 1)
while Storm.ef > 0 do run(1) end run(1)
check("de día no queda nadie", a:client("Drawings").all.Extra == nil)
check("sin errores", #E.errors == 0, E.errors[1])
print(passed .. " bien, " .. failed .. " mal")
