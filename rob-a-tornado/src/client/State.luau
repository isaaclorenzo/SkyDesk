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
