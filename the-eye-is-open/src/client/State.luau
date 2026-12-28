--!strict
-- Copia local de la partida y del estado de la tormenta, con avisos cuando cambian.
local State = {}

State.profile = nil :: any
State.storm = nil :: any
State.tug = nil :: any -- { id, owner, tension, progress, gust, pulling, boss }
State.flying = false
State.canGrab = false
State.flightStart = 0
State.bigOne = nil :: { id: number, ends: number }?
State.eye = { state = "asleep", ends = 0, noise = 0, culprit = 0 }
State.danger = 0 -- 0..1, lo cerca que está el espantapájaros que te sigue
-- Almanaque
State.omen = nil :: any -- qué noche toca (Almanac.Omen)
State.haul = nil :: any -- de qué va lleno el tornado (Nights.Haul)
State.paper = "Sepia" -- en qué papel se imprime la noche
State.hour = nil :: { hour: any, ends: number }? -- la sorpresa de la una
State.chore = nil :: { id: string, ends: number, done: { number }, aux: any }?
State.page = nil :: Vector3? -- dónde ha caído la página de hoy
State.reading = false -- hay una ficha, la radio o un título en pantalla: lo demás espera
State.panel = false -- hay un panel abierto (tienda, almanaque…)
State.doll = false -- la llevas tú
State.indoors = false -- en el desván de la casa
State.bed = nil :: number? -- en qué cama estás
State.mother = "gone" -- "gone" | "steps" | "count" | "eight"
State.motherEnds = 0
State.target = nil :: any -- objeto apuntado

local listeners: { [string]: { (...any) -> () } } = {}

function State.on(name: string, fn: (...any) -> ())
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end

function State.fire(name: string, ...: any)
	for _, fn in listeners[name] or {} do
		task.spawn(fn, ...)
	end
end

return State
