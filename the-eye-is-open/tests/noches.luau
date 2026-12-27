--!nocheck
-- ¿Cuántas noches seguidas puede jugar alguien sin repetir? Uso: lune run tests/noches [noches]
local process = require("@lune/process")
local E, FakeRandom = require("./engine"), require("./Random")
E.boot()
local function shared(name) return E.require(E.server, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name)) end
local Nights, Almanac = shared("Nights"), shared("Almanac")
for player = 1, 3 do
	local book, met, seen, first, count = Nights.blank(), {}, {}, nil, {}
	for night = 0, (tonumber(process.args[1]) or 800) - 1 do
		local plan = Nights.plan({ book }, night, met, FakeRandom.new(player * 100000 + night))
		for _, id in Almanac.OmenById[plan.omen].creatures do met[id] = true end
		count[plan.omen] = (count[plan.omen] or 0) + 1
		local mix = Nights.mix(plan)
		if seen[mix] and not first then first = night + 1 end
		seen[mix] = true
		Nights.remember(book, plan)
	end
	local least, most = math.huge, 0
	for id, n in count do if id ~= "Plain" then least, most = math.min(least, n), math.max(most, n) end end
	print(string.format("jugador %d: primera mezcla repetida en la noche %s; cada noche del almanaque sale entre %d y %d veces", player, tostring(first or "(ninguna)"), least, most))
end
