--!nocheck
-- ¿Se puede ganar la noche? Juegan personas prudentes y cuenta cuántas llegan al amanecer.
-- Uso: lune run tests/survive [jugadores] [semilla] [noche del almanaque] [sorpresa] [peligro]   («-» para dejarlo al azar)
local process = require("@lune/process")
local E, Bot = require("./engine"), require("./bot")
local players, seed = tonumber(process.args[1]) or 4, tonumber(process.args[2]) or 1
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Sessions, Storm, Night, Flights = server("Sessions"), server("Storm"), server("Night"), server("Flights")
local omen = if process.args[3] == "-" then nil else process.args[3]
local danger = tonumber(process.args[5]) or 1
local Nights = E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild("Nights"))
Nights.forced = omen or "Plain"
if process.args[4] and process.args[4] ~= "-" then Nights.Hours = { Nights.HourById[process.args[4]] } Nights.Hours[1].gentle = true end
local join = Night.join
Night.join = function(s) s.data.stats.danger = danger if danger > 1 then s.data.stats.seen, s.data.stats.pulls, s.data.met = danger, 10, { Goat = true, Lantern = true, Doll = true, Dog = true, Noon = true, Extra = true } s.data.flags.sawEye = true end return join(s) end
E.noonRight = function() for _, x in server("Creatures").actors do if x.id == "Noon" and x.extra.question then return x.extra.question.right end end end
E.step(0.05)
Storm.seed = seed * 37 % 100
local bots, why, opened = {}, {}, 0
local taken = Flights.onTaken
Flights.onTaken = function(s, reason)
	if Storm.ef > 0 then
		local key = "EF" .. Storm.ef .. " " .. reason
		why[key] = (why[key] or 0) + 1
	end
	return taken(s, reason)
end
for i = 1, players do
	local b = Bot.new(E.join(100 + seed * 10 + i, "P" .. i), { careful = true, skill = 0.8 })
	table.insert(bots, b)
end
local last
local result = {}
while Storm.phase ~= "Rain" do
	E.step(1 / 20)
	for _, b in bots do
		b:step(1 / 20)
		local s = Sessions.get(b.c.player)
		if s and omen and s.data.stats.pulls >= 1 then s.data.stats.pulls, s.data.stats.seen = math.max(10, s.data.stats.pulls), math.max(3, s.data.stats.seen) end
		if s then result[b] = s.candles .. "/" .. s.nightPulls end
	end
end
local list, alive = {}, 0
for _, b in bots do
	local s = Sessions.get(b.c.player)
	if s.data.stats.nights > 0 then alive += 1 end
	table.insert(list, result[b])
end
local causes = {}
for k, v in why do table.insert(causes, k .. "=" .. v) end
table.sort(causes)
print(string.format((omen or "") .. " %d jugadores, semilla %d: llegan %d. Velas/tirones: %s | %s | errores %d", players, seed, alive, table.concat(list, " "), table.concat(causes, ", "), #E.errors))
for i, e in E.errors do print(e) end
