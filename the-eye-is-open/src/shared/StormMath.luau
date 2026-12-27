--!strict
-- Geometría del tornado como función pura del tiempo. Servidor y cliente calculan lo mismo,
-- así que no hace falta enviar por la red la posición de cada objeto.

local StormMath = {}

StormMath.TopHeight = 260
StormMath.BandHeight = { 15, 50, 94, 142, 192, 238 }

-- Lo difícil que es la noche, de 0 a 1. Lo pone el servidor al anochecer y el cliente lo lee del atributo
-- «Heat» de Workspace: con más peligro, el tornado es más ancho por abajo y barre más campo, más deprisa.
StormMath.heat = 0

export type Rescue = { at: number, x: number, z: number, length: number }
export type OrbitItem = { id: number, r: number, h: number, w: number, a: number }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
StormMath.smooth = smooth

-- Centro del tornado en el suelo. now = hora del servidor; seed = índice de ciclo.
function StormMath.center(now: number, seed: number, rescue: Rescue?): Vector3
	local s = (seed % 100) * 0.7
	local wide = 1 + 0.5 * StormMath.heat
	local x = math.sin(now * 0.11 + s) * 34 + math.sin(now * 0.047 + s * 2) * 22
	local z = math.cos(now * 0.093 + s) * 34 + math.cos(now * 0.053 + s * 3) * 22
	x *= wide
	z *= wide
	if rescue then
		local t = now - rescue.at
		if t > 0 and t < rescue.length then
			local w = math.min(smooth(t / 8), smooth((rescue.length - t) / 8))
			x += (rescue.x - x) * w
			z += (rescue.z - z) * w
		end
	end
	return Vector3.new(x, 0, z)
end

-- El embudo se retuerce con la altura.
function StormMath.sway(now: number, h: number): Vector3
	local k = h * 0.055
	return Vector3.new(math.sin(now * 0.7 + h * 0.021) * k, 0, math.cos(now * 0.55 + h * 0.017) * k)
end

-- A las nueve es un hilo; a las cuatro, media tormenta. Es solo lo que se ve: lo que te atrapa crece más despacio.
function StormMath.funnelRadius(h: number, ef: number): number
	return (8 + h * 0.2) * (0.6 + ef * 0.12)
end

-- Distancia a la que el tornado te atrapa.
function StormMath.captureRadius(ef: number): number
	return (8 * (0.78 + ef * 0.06) + 7) * (1 + 0.7 * StormMath.heat)
end

-- Distancia a la que empiezas a notar el viento.
function StormMath.windRadius(ef: number): number
	return (38 + ef * 4) * (1 + 0.25 * StormMath.heat)
end

function StormMath.itemOffset(item: OrbitItem, now: number): Vector3
	local angle = item.a + item.w * now
	local bob = math.sin(now * 1.3 + item.a * 5) * 2.5
	return Vector3.new(math.cos(angle) * item.r, item.h + bob, math.sin(angle) * item.r) + StormMath.sway(now, item.h)
end

function StormMath.itemPosition(item: OrbitItem, now: number, seed: number, rescue: Rescue?): Vector3
	return StormMath.center(now, seed, rescue) + StormMath.itemOffset(item, now)
end

-- Trayectoria de un jugador atrapado: sube en espiral y sale despedido.
StormMath.FlightSpin = 3.2
function StormMath.flightOffset(t: number, a0: number, ef: number): Vector3
	local p = math.clamp(t / StormMath.FlightSpin, 0, 1)
	local h = 6 + smooth(p) * 105
	local r = StormMath.funnelRadius(h, ef) + 5
	local angle = a0 + t * (3.4 + p * 1.6)
	return Vector3.new(math.cos(angle) * r, h, math.sin(angle) * r)
end

return StormMath
