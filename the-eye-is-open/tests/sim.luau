--!nocheck
-- Simula a un jugador medio para ver el ritmo de la partida. Uso: lune run tests/sim
local load = require("./load")
local Items, Tug, Gear, Economy, Storms, Math, F = load("Items"), load("Tug"), load("Gear"), load("Economy"), load("Storms"), load("StormMath"), load("Format")

print("== Tirón: segundos hasta conseguirlo según fuerza/peso ==")
-- Reflejos + red = "delay" segundos de retraso. torpe: siempre tira; niño: 0.6 s; normal: 0.4 s; bueno: 0.3 s apurando
local function play(ratio, releaseAt, resumeAt, delay)
	local wins, total, n = 0, 0, 80
	for i = 1, n do
		local s = Tug.new(100)
		Tug.join(s, "p", ratio * 100, 0, false, i * 0.37)
		local over, changeAt, want
		while not over and s.time < 60 do
			local p = s.pullers.p
			if not changeAt then
				if p.pulling and p.tension > releaseAt then changeAt, want = s.time + delay, false
				elseif not p.pulling and p.tension < resumeAt then changeAt, want = s.time + delay, true end
			elseif s.time >= changeAt then
				Tug.setPulling(s, "p", want)
				changeAt = nil
			end
			for _, e in Tug.step(s, 1 / 20) do over = e.kind end
		end
		if over == "done" then wins += 1; total += s.time end
	end
	return string.format("%3d%% %5.1fs", wins / n * 100, wins > 0 and total / wins or 0)
end
for _, r in { 0.25, 0.4, 0.6, 0.8, 1, 1.5, 2, 3, 5 } do
	print(string.format("x%-4s torpe %s | niño %s | normal %s | bueno %s", r, play(r, 9, 0, 0), play(r, 0.6, 0.35, 0.6), play(r, 0.7, 0.35, 0.4), play(r, 0.8, 0.4, 0.3)))
end

print("== Progreso (1 jugador, sin compras, sin eventos) ==")
local rng = require("./Random").new(5)
local DENS = { { 10, 8, 5, 2, 0, 0 }, { 9, 8, 7, 4, 1, 0 }, { 8, 8, 7, 6, 3, 1 }, { 8, 7, 7, 6, 5, 2 }, { 8, 7, 7, 7, 6, 4 } }
local function run(rank, keep)
	local cash, power, launcher, trainer, slots = 0, Gear.startPower(rank), 1, 1, 8
	local yard = keep or {}
	local t, pulls, log = 0, 0, {}
	local bestBand = 0
	local function income()
		local n = 0
		for _, it in yard do n += Economy.itemIncome(it) end
		return n * (1 + 0.5 * rank)
	end
	local function pass(dt) t += dt; cash += income() * dt end
	while t < 8 * 3600 do
		local _, ct = Storms.cycleAt(t + 40)
		local phase = Storms.phaseAt(ct)
		if phase.ef == 0 then
			pass(5); power += Gear.Trainers[trainer].gain * 5 * (1 + 0.5 * rank)
		else
			-- elige la mejor banda que alcanza y puede arrancar
			local best
			for band = 6, 1, -1 do
				if DENS[phase.ef][band] > 0 and Gear.Launchers[launcher].range >= Math.BandHeight[band] * 1.02 + 12 then
					local pool, total = {}, 0
					for _, d in Items.ByBand[band] do if power / d.weight >= 0.55 then table.insert(pool, d) total += d.chance end end
					if #pool > 0 then
						local roll = rng:NextNumber() * total
						for _, d in pool do roll -= d.chance if roll <= 0 then best = d break end end
						best = best or pool[1]
						break
					end
				end
			end
			local s = rng:NextNumber()
			local size = s < 0.005 and 3 or s < 0.055 and 2 or 1
			if power / (best.weight * Items.Sizes[size].weight) < 0.5 then size = 1 end
			local item = { k = best.id, s = size, r = 0, v = rng:NextNumber() < 0.12 and "Frozen" or nil }
			local w = Economy.itemWeight(item)
			pass(3 + math.min(20, 1.4 / Tug.rate(power / w, false)) + 12)
			power += Economy.powerGain(w, power, rank); pulls += 1
			if #yard < slots then table.insert(yard, item)
			else
				table.sort(yard, function(a, b) return Economy.itemIncome(a) < Economy.itemIncome(b) end)
				if Economy.itemIncome(yard[1]) < Economy.itemIncome(item) then cash += Economy.sellValue(yard[1]) yard[1] = item else cash += Economy.sellValue(item) end
			end
			if best.band > bestBand then bestBand = best.band; table.insert(log, string.format("  %6s banda %d (tirón %d, fuerza %s, %s/s)", F.time(t), bestBand, pulls, F.short(power), F.cash(income()))) end
		end
		while true do
			local nl, nt = Gear.Launchers[launcher + 1], Gear.Trainers[trainer + 1]
			local sc = slots < 24 and Gear.slotCost(slots, 8) or math.huge
			if nl and cash >= nl.cost then cash -= nl.cost launcher += 1 table.insert(log, string.format("  %6s lanzador %s", F.time(t), nl.name))
			elseif nt and cash >= nt.cost * 1.0 and (not nl or nt.cost < nl.cost) then cash -= nt.cost trainer += 1
			elseif cash >= sc and (not nl or sc < nl.cost * 0.5) then cash -= sc slots += 1
			else break end
		end
		if launcher >= Gear.rankLauncher(rank) and cash >= Gear.rankCost(rank) then
			table.insert(log, string.format("  %6s ** SUBE DE RANGO ** huecos %d, fuerza %s, %s/s", F.time(t), slots, F.short(power), F.cash(income())))
			table.sort(yard, function(a, b) return Economy.itemIncome(a) > Economy.itemIncome(b) end)
			return log, table.move(yard, 1, Gear.keepOnRankUp(rank), 1, {})
		end
	end
	return log, yard
end
local keep
for rank = 0, 5 do
	local log
	log, keep = run(rank, keep)
	print("Rango " .. rank); for _, l in log do print(l) end
end
