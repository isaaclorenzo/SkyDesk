--!strict
-- El pronóstico: qué clase de noche toca. Se decide al amanecer (Nights.plan) y la radio lo anuncia al atardecer.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Net = require(Shared.Net)
local Nights = require(Shared.Nights)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Creatures = require(script.Parent.Creatures)
local Hours = require(script.Parent.Hours)

local Omens = {}
Omens.plan = nil :: Nights.Plan?
Omens.tonight = nil :: Almanac.Omen?
local blind = false -- se eligió sin nadie delante
local dice = Random.new()

-- Manda quien más noches ha vivido: así una pandilla con un veterano no se queda en la primera noche.
-- Y se miran los cuadernos de todos, para no repetirle a nadie lo de anoche.
local function decide()
	local seen, met, books = 0, {} :: { [string]: boolean }, {}
	for _, session in Sessions.all do
		table.insert(books, session.data.nights)
		if session.data.stats.seen >= seen then
			seen, met = session.data.stats.seen, session.data.met
		end
	end
	blind = #books == 0
	local plan = Nights.plan(books, seen, met, dice)
	Omens.plan = plan
	Omens.tonight = Almanac.OmenById[plan.omen]
	Net.all("omen", plan.omen, plan.haul, plan.paper)
end

local function remember(session: Sessions.Session)
	local plan = Omens.plan
	if plan and session.nightKnown ~= Storm.cycle then
		session.nightKnown = Storm.cycle
		Nights.remember(session.data.nights, plan)
	end
end

local nextCut = 0
local cut = 0
-- El invitado: en las noches difíciles, de madrugada sale un segundo dibujo (siempre uno que ya conocéis).
-- El perro no: los espantapájaros le tienen miedo y no saldrían.
local GUESTS = { "Goat", "Lantern", "Doll", "Noon", "Extra" }
local invited = 0
local function guest()
	local allowed = 0
	if
		Horror.learned("Guest", Storm.danger)
		and Storm.ef >= (if Horror.learned("Early", Storm.danger) then 2 else 4)
	then
		allowed = if Horror.learned("Twin", Storm.danger) and Storm.ef >= 5 then 2 else 1
	end
	if invited >= allowed or Storm.bigOne then
		return
	end
	invited += 1
	local met, most = {} :: { [string]: boolean }, -1
	for _, session in Sessions.all do
		if session.data.stats.seen > most then
			most, met = session.data.stats.seen, session.data.met
		end
	end
	local pool = {}
	for _, id in GUESTS do
		if met[id] and not Creatures.has(id) then
			table.insert(pool, id)
		end
	end
	if #pool > 0 then
		local id = pool[dice:NextInteger(1, #pool)]
		Creatures.add({ id })
		Net.all("guest", id)
	end
end

-- La caja de fusibles: a las EF4 y a las EF5 se queda a oscuras la parcela de alguien que ya sepa de qué va esto.
local blown = 0
local function lamps()
	local due = math.max(0, Storm.ef - 3)
	if blown >= due or not Horror.learned("Lamps", Storm.danger) or Storm.mood.blackout or Storm.bigOne then
		return
	end
	blown = due
	local pool: { Sessions.Session } = {}
	for _, session in Sessions.all do
		if Horror.learned("Lamps", session.danger) then
			table.insert(pool, session)
		end
	end
	if #pool > 0 then
		local session = pool[dice:NextInteger(1, #pool)]
		Night.lightsOut(session.yard, Horror.LampsOut)
		Sessions.toast(session, "💡 Your lamps went out! They'll be back in " .. Horror.LampsOut .. " seconds", "bad")
	end
end

-- El apagón: cada rato se quedan a oscuras tres parcelas seguidas, y la oscuridad va dando la vuelta a la granja.
function Omens.step()
	guest()
	lamps()
	if not Storm.mood.blackout or Storm.ef < 1 or Storm.now() < nextCut then
		return
	end
	nextCut = Storm.now() + 20
	for i = 0, 2 do
		local index = (cut + i) % Config.MaxPlayers + 1
		local newcomer = false
		for _, session in Sessions.all do
			newcomer = newcomer or (session.yard == index and session.data.stats.seen == 0)
		end
		if not newcomer then
			Night.lightsOut(index, 18)
		end
	end
	cut += 3
	Net.all("powerCut")
end

-- La noche empieza de verdad: el plan se pone en marcha y se apunta en cada cuaderno.
local function apply()
	local plan, omen = Omens.plan, Omens.tonight
	if not plan or not omen then
		return
	end
	Storm.mood = omen.mood
	Storm.haul = Nights.HaulById[plan.haul]
	Hours.tonight = plan.hour
	nextCut = Storm.now() + 25
	invited, blown = 0, 0
	Creatures.summon(omen.creatures)
	for _, session in Sessions.all do
		remember(session)
	end
end

-- Vuelve a elegir la noche; si ya ha empezado, la cambia sobre la marcha.
function Omens.redo()
	decide()
	if Storm.ef > 0 then
		apply()
	end
end

-- Alguien entra. Se vuelve a elegir, sabiendo quién es, si la noche se eligió a ciegas
-- (el servidor estaba vacío) o si aún es de mañana y la radio no la ha anunciado.
function Omens.join(player: Player)
	local session = Sessions.get(player)
	if session and (blind or not Omens.plan or Storm.phase == "Rain") then
		Omens.redo()
		if Storm.ef > 0 and session.data.stats.seen > 0 then
			Storm.refill()
		end
	end
	local plan = Omens.plan
	if plan then
		Net.to(player, "omen", plan.omen, plan.haul, plan.paper)
	end
	if session and Storm.ef > 0 then
		remember(session)
	end
end

function Omens.phase(name: string)
	if name == "Rain" then
		Storm.mood = {}
		Storm.haul = nil
		Hours.tonight = nil
		Creatures.clear()
		decide()
	elseif Storm.ef > 0 then
		if not Omens.plan then
			decide()
		end
		if Hours.tonight == nil then
			apply()
		end
	end
end

return Omens
