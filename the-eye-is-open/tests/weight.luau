--!nocheck
-- Cuántas piezas dibuja cada jugador en plena noche, en ordenador y en móvil. Uso: lune run tests/weight
local roblox = require("@lune/roblox")
local E, Bot = require("./engine"), require("./bot")
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Storm, Sessions, Yards = server("Storm"), server("Sessions"), server("Yards")
E.step(0.05)
local list = {}
for i = 1, 4 do
	list[i] = Bot.new(E.join(i, "J" .. i, i > 2 and { input = roblox.Enum.PreferredInput.Touch, viewport = roblox.Vector2.new(844, 390) } or {}), {})
end
for _ = 1, 40 do E.step(0.05) end
E.inside(E.server, function()
	for _, b in list do
		local s = Sessions.get(b.c.player)
		for _, id in { "Cow", "Rex", "Toilet", "Shark", "HotDog", "Duck", "Fridge", "Bus" } do Yards.add(s, { k = id, v = nil, s = 1, r = 0 }) end
	end
end)
while Storm.ef < 4 do for _ = 1, 20 do E.step(0.05) end end
for _ = 1, 200 do E.step(0.05) end
-- En el simulador todos comparten Workspace: hay una carpeta "Storm" por cliente, en orden de llegada.
for _, holder in E.service("Workspace"):GetChildren() do
	local n = 0
	for _, d in holder:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then n += 1 end end
	if n > 20 then print(holder.Name, n) end
end
