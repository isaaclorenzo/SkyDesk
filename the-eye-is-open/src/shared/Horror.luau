--!strict
-- Las reglas de la noche, en números. Módulo puro: lo usan servidor, cliente y pruebas.
local Storms = require(script.Parent.Storms)

local Horror = {}

Horror.Candles = 2 -- velas (vidas) por noche
Horror.StreakBonus = 0.1 -- cada noche seguida da +10% de dinero
Horror.MaxStreak = 10

---------------------------------------------------------------- Peligro
-- Cada noche que sobrevives, la siguiente es más difícil. Si te apagan las velas no baja: la misma noche te espera.
-- Lo que la tormenta va aprendiendo. Cada cosa llega a su nivel, se anuncia esa noche y se queda para siempre.
-- Son reglas con nombre, no números que suben a escondidas: quien pierde sabe con qué ha perdido.
export type Rule = { id: string, at: number, icon: string, title: string, text: string }
Horror.Rules = {
	{
		id = "Quota",
		at = 2,
		icon = "🎣",
		title = "ONE IS NOT ENOUGH",
		text = "You need 2 pulls for a night to count. Later on, more.",
	},
	{
		id = "Blink",
		at = 3,
		icon = "👁️",
		title = "IT LEARNED TO BLINK",
		text = "Sometimes it closes and opens again. Wait before you move.",
	},
	{
		id = "Guest",
		at = 4,
		icon = "🖍️",
		title = "TWO DRAWINGS AT A TIME",
		text = "In the small hours another drawing gets up. One you've met.",
	},
	{
		id = "Crows",
		at = 5,
		icon = "🎃",
		title = "ONE MORE SCARECROW",
		text = "There's always one more of them walking than before.",
	},
	{
		id = "Lamps",
		at = 6,
		icon = "💡",
		title = "IT FOUND THE FUSE BOX",
		text = "Twice a night, one yard goes dark for a while. Maybe yours.",
	},
	{
		id = "Early",
		at = 8,
		icon = "🕘",
		title = "THE DRAWINGS SLEEP LESS",
		text = "The second drawing now gets up before midnight.",
	},
	{
		id = "Twice",
		at = 10,
		icon = "👀",
		title = "IT LEARNED TO PRETEND",
		text = "Now it can blink twice in a row. Don't trust it.",
	},
	{
		id = "Grudge",
		at = 12,
		icon = "😠",
		title = "IT REMEMBERS WHO WOKE IT",
		text = "If it was you, the smallest step is enough.",
	},
	{
		id = "Mother",
		at = 15,
		icon = "🕯️",
		title = "SHE CAN'T SLEEP EITHER",
		text = "In the old house, she comes up sooner. Every time.",
	},
	{
		id = "Twin",
		at = 18,
		icon = "🖍️",
		title = "THREE DRAWINGS AT A TIME",
		text = "When the storm is at its worst, a third one gets up.",
	},
	{
		id = "Restless",
		at = 22,
		icon = "🎃",
		title = "SCARECROWS STOPPED RESTING",
		text = "After they catch someone, they come straight back.",
	},
	{
		id = "Name",
		at = 30,
		icon = "📻",
		title = "IT KNOWS YOUR NAME",
		text = "There's nothing left for it to learn. Goodnight.",
	},
} :: { Rule }
local ruleAt: { [string]: number } = {}
for _, rule in Horror.Rules do
	ruleAt[rule.id] = rule.at
end
function Horror.learned(id: string, danger: number): boolean
	return danger >= ruleAt[id]
end
-- Lo próximo que va a aprender, para poder enseñar a qué nivel espera.
function Horror.nextRule(danger: number): Rule?
	for _, rule in Horror.Rules do
		if rule.at > danger then
			return rule
		end
	end
	return nil
end
Horror.LampsOut = 16 -- segundos que se queda a oscuras la parcela
Horror.GrudgeExposure = 0.15 -- lo que aguanta moviéndose quien ha despertado al Ojo

-- Todo sube con este número, de 0 a 1. Nunca deja de crecer, pero cada vez menos: siempre peor, nunca imposible.
function Horror.heat(danger: number): number
	return 1 - math.exp(-(danger - 1) / 9)
end

-- Cuántas cosas hay que arrancar para que la noche cuente. Esconderse no es sobrevivir.
function Horror.quota(danger: number): number
	return math.min(6, 1 + danger // 2)
end

-- Lo que pesa The Hollow frente a la fuerza de todos juntos. Si tiran todos, siempre se puede (también en solitario);
-- cuanto peor es la noche, menos gente puede faltar.
function Horror.hollowWeight(heat: number): number
	return 0.7 + 0.8 * heat
end

-- A más peligro, mejor paga.
function Horror.dangerPay(danger: number): number
	return math.min(3, 1 + 0.1 * (danger - 1))
end

---------------------------------------------------------------- El Ojo
function Horror.stir(heat: number): number -- aviso: "se está despertando"
	return 2.6 - 1.1 * heat
end
Horror.Blink = 1.2 -- cuánto dura un parpadeo
function Horror.blinkChance(danger: number): number
	return if not Horror.learned("Blink", danger) then 0 else 0.65 * Horror.heat(danger)
end
Horror.Grace = 0.7 -- margen para frenar (y para el retardo de la red)
Horror.Exposure = 0.3 -- segundos seguidos moviéndote antes de que te lleve
Horror.StillSpeed = 3.5 -- por debajo de esto cuenta como quieto (studs/s)
Horror.Rest = 5 -- tras cerrarse, el ruido no cuenta durante este rato

function Horror.openTime(ef: number, heat: number): number
	return 3.2 + ef * 0.35 + heat * 2.2
end

-- Ruido por segundo que hace UN jugador tirando. Cuanta más gente, menos pesa cada uno,
-- pero ocho tirando a la vez siguen haciendo más ruido que uno solo.
function Horror.pullNoise(tension: number, players: number): number
	return 0.036 * (0.7 + tension * 1.1) / math.max(1, players) ^ 0.75
end

-- El Ojo nunca duerme del todo: aunque nadie haga ruido, al rato se inquieta.
function Horror.noiseMult(heat: number): number
	return 1 + 1.3 * heat
end
function Horror.baseNoise(ef: number, quietFor: number): number
	return 0.0045 * ef * (if quietFor > 45 then 4 else 1)
end

---------------------------------------------------------------- Espantapájaros
Horror.CrowReach = 5.5
Horror.CrowSight = 150
Horror.CrowPosts = 3
function Horror.crows(ef: number, players: number, heat: number): number
	local n = if ef >= 5 then 3 elseif ef >= 4 then 2 elseif ef >= 2 then 1 else 0
	if heat >= Horror.heat(ruleAt.Crows) - 1e-6 and ef >= 2 then
		n = math.min(Horror.CrowPosts, n + 1)
	end
	return math.min(n, players + 1)
end
function Horror.crowSpeed(ef: number, heat: number): number
	return (8 + ef * 1.2) * (1 + 0.35 * heat) -- mucho más lento que tú: solo te alcanza si te olvidas de él
end

-- ¿Se ve ese punto desde esa cámara? Un cono generoso: ante la duda, lo estás mirando.
function Horror.sees(eye: Vector3, look: Vector3, point: Vector3): boolean
	local to = point - eye
	local distance = to.Magnitude
	return distance < 1 or to:Dot(look) / distance > 0.55
end

---------------------------------------------------------------- Impostores
function Horror.mimicChance(ef: number, heat: number): number
	return if ef < 2 then 0 else 0.08 + ef * 0.012 + 0.1 * heat
end
Horror.DarkTime = 20 -- segundos sin luz en tu parcela si metes uno en casa

local VOWELS = { a = "o", e = "a", i = "u", o = "u", u = "o" } :: { [string]: string }

-- El nombre del impostor: casi igual que el bueno. Siempre el mismo para la misma semilla.
function Horror.wrongName(name: string, seed: number): string
	-- Trabaja sobre la última palabra: es la que nombra la cosa.
	local head, word = string.match(name, "^(.* )(%S+)$")
	if not word then
		head, word = "", name
	end
	local w, h = word :: string, head :: string
	local style = seed % 3
	if style == 0 then
		for i = 2, #w - 1 do
			local a, b = string.sub(w, i, i), string.sub(w, i + 1, i + 1)
			if a ~= b and string.match(a .. b, "^%l%l$") then
				return h .. string.sub(w, 1, i - 1) .. b .. a .. string.sub(w, i + 2)
			end
		end
	elseif style == 1 then
		for i = 2, #w do
			local a = string.sub(w, i, i)
			if VOWELS[a] then
				return h .. string.sub(w, 1, i - 1) .. VOWELS[a] .. string.sub(w, i + 1)
			end
		end
	end
	return h .. string.sub(w, 1, 2) .. string.sub(w, 2) -- letra repetida
end

-- El nombre de una persona, mal escrito. Vale para cualquier alfabeto: si no se puede cambiar una letra, repite la última.
function Horror.wrongPerson(name: string, seed: number): string
	if string.match(name, "^[%w_ ]+$") then
		for i = 0, 2 do
			local wrong = Horror.wrongName(name, seed + i)
			if wrong ~= name then
				return wrong
			end
		end
	end
	local last = utf8.offset(name, -1)
	return name .. (if last then string.sub(name, last) else "e")
end

---------------------------------------------------------------- Reloj de la noche
Horror.NightStart = Storms.Phases[2].start
Horror.NightEnd = Storms.Phases[7].start

-- 0 al anochecer, 1 al amanecer.
function Horror.nightProgress(t: number): number
	return math.clamp((t - Horror.NightStart) / (Horror.NightEnd - Horror.NightStart), 0, 1)
end

-- De 9 PM a 6 AM.
function Horror.clock(t: number): string
	local minutes = 21 * 60 + math.floor(Horror.nightProgress(t) * 540 / 10) * 10
	local hour = (minutes // 60) % 24
	local twelve = if hour % 12 == 0 then 12 else hour % 12
	return string.format("%d:%02d %s", twelve, minutes % 60, if hour >= 12 then "PM" else "AM")
end

function Horror.streakMult(streak: number): number
	return 1 + Horror.StreakBonus * math.min(Horror.MaxStreak, streak)
end

return Horror
