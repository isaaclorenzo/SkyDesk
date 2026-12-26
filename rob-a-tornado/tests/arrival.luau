--!nocheck
-- ¿Cuánto tarda alguien nuevo en tener su primer objeto, según el segundo del ciclo en que entra?
-- Uso: lune run tests/arrival <segundo> [segundo...]
local process = require("@lune/process")
local E = require("./engine")
local Bot = require("./bot")
E.boot()
local Sessions = E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Sessions"))
local pending = {}
for _, a in process.args do table.insert(pending, tonumber(a)) end
table.sort(pending)
local cycle = (E.now // 360 + 1) * 360
local id = 500
local bots = {}
local last = cycle + pending[#pending] + 75
while E.now < last do
	E.step(1 / 20)
	while pending[1] and E.now >= cycle + pending[1] do
		id += 1
		local b = Bot.new(E.join(id, "N" .. pending[1], {}), {})
		b.t0, b.at = E.now, table.remove(pending, 1)
		table.insert(bots, b)
	end
	for _, b in bots do
		b:step(1 / 20)
		local s = Sessions.get(b.c.player)
		if s then
			if not b.hand and (#s.carry > 0) then b.hand = E.now - b.t0 end
			if not b.home and #s.data.items > 0 then b.home = E.now - b.t0 end
		end
	end
end
for _, b in bots do print(string.format("entra en %3d s: en la mano a los %5.1f s, en casa a los %5.1f s", b.at, b.hand or -1, b.home or -1)) end
for i, e in E.errors do print(i, e) end
print("ERRORES", #E.errors)
