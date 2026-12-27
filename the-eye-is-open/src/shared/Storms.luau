--!strict
-- Tipos de tormenta y calendario. El calendario sale de la hora UTC, así que TODOS los servidores
-- tienen la misma previsión y la tormenta Galaxia cae siempre a las en punto.

export type StormDef = {
	id: string,
	name: string,
	icon: string,
	variant: string?,
	variantChance: number,
	funnel: Color3,
	funnel2: Color3,
	sky: Color3,
}

local Storms = {}

Storms.CycleLength = 360

Storms.Types = {
	Normal = {
		id = "Normal",
		name = "Black Twister",
		icon = "🌪️",
		variant = nil,
		variantChance = 0,
		funnel = Color3.fromHex("3B3028"),
		funnel2 = Color3.fromHex("B8A47C"),
		sky = Color3.fromHex("2A3454"),
	},
	Fire = {
		id = "Fire",
		name = "Ember Night",
		icon = "🔥",
		variant = "Molten",
		variantChance = 0.35,
		funnel = Color3.fromHex("2A100C"),
		funnel2 = Color3.fromHex("E88A2E"),
		sky = Color3.fromHex("5A2A22"),
	},
	Ice = {
		id = "Ice",
		name = "Frozen Night",
		icon = "❄️",
		variant = "Frozen",
		variantChance = 0.35,
		funnel = Color3.fromHex("2B4A66"),
		funnel2 = Color3.fromHex("B9DDF2"),
		sky = Color3.fromHex("3C5872"),
	},
	Candy = {
		id = "Candy",
		name = "Carnival Night",
		icon = "🎪",
		variant = "Candy",
		variantChance = 0.3,
		funnel = Color3.fromHex("5A1440"),
		funnel2 = Color3.fromHex("E8D8B0"),
		sky = Color3.fromHex("4A2850"),
	},
	Galaxy = {
		id = "Galaxy",
		name = "Void Night",
		icon = "🌌",
		variant = "Cosmic",
		variantChance = 0.3,
		funnel = Color3.fromHex("120A2E"),
		funnel2 = Color3.fromHex("7A3CF0"),
		sky = Color3.fromHex("24184E"),
	},
} :: { [string]: StormDef }

-- Fases dentro del ciclo de 6 minutos. ef = intensidad.
export type Phase = { name: string, start: number, ef: number }
Storms.Phases = {
	{ name = "Forming", start = 0, ef = 0 },
	{ name = "EF1", start = 10, ef = 1 },
	{ name = "EF2", start = 65, ef = 2 },
	{ name = "EF3", start = 125, ef = 3 },
	{ name = "EF4", start = 190, ef = 4 },
	{ name = "EF5", start = 250, ef = 5 },
	{ name = "Rain", start = 325, ef = 0 },
	{ name = "Calm", start = 350, ef = 0 },
} :: { Phase }

Storms.RescueTimes = { 95, 160, 215 } -- segundo del ciclo en que el tornado va a por una parcela
Storms.RescueLength = 34
Storms.BigOneStart = 262
Storms.BigOneLength = 50

function Storms.cycleAt(now: number): (number, number)
	local index = math.floor(now / Storms.CycleLength)
	return index, now - index * Storms.CycleLength
end

function Storms.phaseAt(cycleTime: number): (Phase, number)
	local current = Storms.Phases[1]
	local nextStart = Storms.CycleLength
	for i, phase in Storms.Phases do
		if cycleTime >= phase.start then
			current = phase
			nextStart = if Storms.Phases[i + 1] then Storms.Phases[i + 1].start else Storms.CycleLength
		end
	end
	return current, nextStart - cycleTime
end

local HOUR = { "Normal", "Normal", "Normal", "Normal", "Fire", "Fire", "Ice", "Ice", "Candy" }
function Storms.typeFor(cycleIndex: number): string
	-- 10 ciclos de 6 minutos = 1 hora: el primero de cada hora es Galaxia.
	if cycleIndex % 10 == 0 then
		return "Galaxy"
	end
	-- Las otras nueve se barajan cada hora, sin poner nunca dos especiales iguales seguidas.
	local dice = Random.new(math.floor(cycleIndex / 10) * 7919 + 13)
	while true do
		local hour = table.clone(HOUR)
		for i = #hour, 2, -1 do
			local j = dice:NextInteger(1, i)
			hour[i], hour[j] = hour[j], hour[i]
		end
		local good = true
		for i = 2, #hour do
			good = good and (hour[i] == "Normal" or hour[i] ~= hour[i - 1])
		end
		if good then
			return hour[cycleIndex % 10]
		end
	end
end

function Storms.secondsToGalaxy(now: number): number
	local index, t = Storms.cycleAt(now)
	return ((10 - index % 10) % 10) * Storms.CycleLength - t
end

return Storms
