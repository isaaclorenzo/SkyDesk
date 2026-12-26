--!nocheck
-- Partida completa con varios jugadores robot. Uso: lune run tests/play [minutos] [deferred|immediate]
local process = require("@lune/process")
local E = require("./engine")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local minutes = tonumber(process.args[1]) or 13
E.deferred = process.args[2] ~= "immediate"
E.boot()
local function server(name)
	return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name))
end
E.step(0.05)
local bots = {}
local function join(id, name, options)
	local b = Bot.new(E.join(id, name, options), options)
	table.insert(bots, b)
	return b
end
E.friends["101:102"] = true
join(101, "Ana", { ui = true })
join(102, "Beto", { suicidal = true, input = roblox.Enum.PreferredInput.Touch, viewport = roblox.Vector2.new(844, 390) })
join(103, "Caro", { skill = 0.95, gullible = true })
join(104, "Dani", { hopeless = true, reckless = true, load = 6 })
local dt = 1 / 20
local seen = {}
local entities = 0
local Sessions = server("Sessions")
local why, opened = {}, 0
local Flights = server("Flights")
local onTaken = Flights.onTaken
Flights.onTaken = function(session, reason)
	local key = session.player.Name .. ":" .. reason
	why[key] = (why[key] or 0) + 1
	return onTaken(session, reason)
end
local lastEye
while E.now < minutes * 60 do
	E.step(dt)
	for _, b in bots do b:step(dt) end
	local eye = server("Eye")
	if eye.state == "open" and lastEye ~= "open" then opened += 1 end
	lastEye = eye.state
	if process.args[3] == "big" and math.floor(E.now * 20) % 100 == 0 then
		local S = server("Storm")
		local it = S.bigOne and S.items[S.bigOne.id]
		if it then
			local where = {}
			for _, b in bots do
				local s = Sessions.get(b.c.player)
				table.insert(where, b.c.name .. "=" .. (if s.flight then "vuela" elseif s.tug and s.tug.item == it then "TIRA" elseif s.tug then "otro" else "libre c" .. #s.carry))
			end
			print(string.format("%.0f BIG %s peso %.0f progreso %.2f  %s", E.now, it.k, it.weight, it.tug and it.tug.state.progress or -1, table.concat(where, " ")))
		end
	end
	if process.args[3] == "log" then
		for _, b in bots do
			local s = Sessions.get(b.c.player)
			local tug = s and s.tug
			if tug ~= b.lastTug then
				if tug then print(string.format("%.1f %s engancha %s peso %.0f fuerza %.0f h %.0f", E.now, b.c.name, tug.item.k, tug.item.weight, s.data.power, tug.item.h)) else print(string.format("%.1f %s fin (tension %.2f progreso %.2f)", E.now, b.c.name, b.lastTension or -1, b.lastTug.state.progress)) end
				b.lastTug = tug
			end
			if tug then local me = tug.state.pullers[b.c.player] b.lastTension = me and me.tension end
		end
	end
	if #E.errors >= 40 then break end
end
for _, b in bots do
	local s = Sessions.get(b.c.player)
	local d = s and s.data
	local t = {}
	for k, v in b.first do table.insert(t, string.format("%s %.0fs", k, v)) end
	print(b.c.name, d and string.format("cash=%d power=%.0f lanzador=%d entrenador=%d huecos=%d objetos=%d ingreso=%.0f/s", d.cash, d.power, d.launcher, d.trainer, d.slots, #d.items, Sessions.income(s)))
	if d then
		local st = {}
		for k, v in d.stats do table.insert(st, k .. "=" .. math.floor(v)) end
		print("   ", table.concat(st, " "), "|", table.concat(t, ", "))
	end
end
local list = {}
for k, v in why do table.insert(list, k .. "=" .. v) end
table.sort(list)
print("--- vuelos por motivo: " .. table.concat(list, "  ") .. "   | el Ojo se abrió " .. opened .. " veces")
print("--- economía")
local eco = {}
for k, v in E.economy do table.insert(eco, string.format("%s=%d", k, v)) end
table.sort(eco)
print("   ", table.concat(eco, "  "))
print("--- red (por mensaje): veces, bytes medios, máximo")
local rows = {}
local total = 0
for k, v in E.traffic do table.insert(rows, { k, v }) total += v.bytes end
table.sort(rows, function(a, b) return a[2].bytes > b[2].bytes end)
for i = 1, math.min(12, #rows) do print("   ", rows[i][1], rows[i][2].n, math.floor(rows[i][2].bytes / rows[i][2].n), rows[i][2].max) end
print(string.format("    total %.1f KB/s", total / E.now / 1024))
for w in E.warnings do print("AVISO", w) end
for i, e in E.errors do print(i, e) end
print("ERRORES", #E.errors)
if #E.errors > 0 then process.exit(1) end
