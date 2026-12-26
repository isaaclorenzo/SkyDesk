--!strict
-- La mecánica central: mantener pulsado para tirar, soltar antes de que la cuerda se rompa.
-- Módulo puro: el servidor lo ejecuta y las pruebas también.

export type Puller = {
	power: number,
	grip: number, -- 0..1, cuánto frena el calentamiento de la cuerda
	safe: boolean, -- no se puede romper (primeras capturas)
	pulling: boolean,
	tension: number,
	perfectAt: number,
	seed: number,
	overload: number,
}
export type State = {
	weight: number,
	boss: boolean,
	time: number,
	progress: number,
	pullers: { [any]: Puller },
	perfects: number,
}
export type Event = { kind: "snap" | "yank" | "perfect" | "done", who: any }

local Tug = {}

Tug.SurgePeriod = 2.6
Tug.SurgeStart = 1.8
Tug.WarnStart = 1.35
Tug.PerfectMin = 0.7
Tug.HopelessRatio = 0.3
Tug.YankDelay = 1.6

function Tug.new(weight: number, boss: boolean?): State
	return { weight = weight, boss = boss == true, time = 0, progress = 0, pullers = {}, perfects = 0 }
end

function Tug.join(state: State, who: any, power: number, grip: number, safe: boolean, seed: number)
	state.pullers[who] = {
		power = power,
		grip = grip,
		safe = safe,
		pulling = true,
		tension = 0,
		perfectAt = -10,
		seed = seed,
		overload = 0,
	}
end

-- 0 = calma, 1 = aviso, 2 = ráfaga
function Tug.gust(time: number, seed: number): number
	local p = (time + seed) % Tug.SurgePeriod
	return if p >= Tug.SurgeStart then 2 elseif p >= Tug.WarnStart then 1 else 0
end

function Tug.ratio(state: State): number
	local total = 0
	for _, p in state.pullers do
		if p.pulling then
			total += p.power
		end
	end
	return total / state.weight
end

function Tug.rate(ratio: number, boss: boolean): number
	if boss then
		return math.clamp(0.05 * ratio ^ 0.8, 0, 0.11)
	end
	return math.clamp(0.19 * ratio ^ 0.7, 0.03, 0.75)
end

-- Cambia entre tirar y soltar. Devuelve true si la suelta fue PERFECTA.
function Tug.setPulling(state: State, who: any, pulling: boolean): boolean
	local p = state.pullers[who]
	if not p or p.pulling == pulling then
		return false
	end
	p.pulling = pulling
	if not pulling and p.tension >= Tug.PerfectMin and state.time - p.perfectAt > 0.8 then
		p.perfectAt = state.time
		p.tension *= 0.45
		state.progress = math.min(0.999, state.progress + (if state.boss then 0.02 else 0.06))
		state.perfects += 1
		return true
	end
	return false
end

function Tug.step(state: State, dt: number): { Event }
	local events: { Event } = {}
	state.time += dt
	local ratio = Tug.ratio(state)
	local anyPulling = false

	for who, p in state.pullers do
		if p.pulling then
			anyPulling = true
			local rise = 0.08 + 0.3 / math.max(ratio, 0.4)
			if Tug.gust(state.time, p.seed) == 2 then
				rise *= 2.5
			end
			p.tension += rise * (1 - p.grip) * dt
			if ratio < Tug.HopelessRatio and not p.safe then
				p.overload += dt
				if p.overload >= Tug.YankDelay then
					table.insert(events, { kind = "yank", who = who })
				end
			end
			if p.tension >= 1 then
				if p.safe then
					p.tension = 0.97
				else
					table.insert(events, { kind = "snap", who = who })
				end
			end
		else
			p.tension = math.max(0, p.tension - 1.15 * dt)
			p.overload = math.max(0, p.overload - dt)
		end
	end

	if anyPulling and ratio >= Tug.HopelessRatio then
		state.progress += Tug.rate(ratio, state.boss) * dt
	elseif not anyPulling then
		state.progress = math.max(0, state.progress - (if state.boss then 0.008 else 0.03) * dt)
	end
	if state.progress >= 1 then
		state.progress = 1
		table.insert(events, { kind = "done", who = nil })
	end
	return events
end

return Tug
