--!strict
-- Encargos de medianoche: dos por noche, para salir del campo, ir juntos a algún sitio y ganar un respiro para todos.
-- Fallarlos no castiga. Hacerlos cambia la noche.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)

local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local Storms = require(Shared.Storms)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Eye = require(script.Parent.Eye)
local Carry = require(script.Parent.Carry)
local Scarecrows = require(script.Parent.Scarecrows)
local Creatures = require(script.Parent.Creatures)

local Chores = {}
-- Lo que hay que recordar de cada uno: por dónde va dando vueltas, si está en el aire, dónde estaba hace un instante.
type Mine = {
	angle: number?,
	sum: number,
	best: number,
	low: number,
	up: boolean,
	at: Vector3?,
	still: number,
	look: Vector3?,
	turned: number,
}
type Order = { id: string, trap: boolean, ends: number, fresh: boolean }
type Leg = { from: Vector3, to: Vector3, t0: number, t1: number, rest: number }
export type Aux = { say: string?, hen: Leg?, holder: number? }
type Active = {
	chore: Almanac.Chore,
	ends: number,
	done: { number },
	helpers: { [Player]: number },
	sent: number,
	mine: { [Player]: Mine },
	order: Order?,
	leg: Leg?,
	legs: number,
	holder: Player?,
	aux: Aux?,
}
Chores.active = nil :: Active?
local dice = Random.new()
local bag: { Almanac.Chore } = {}
local given = 0 -- cuántos se han dado esta noche

local function pack(active: Active): (string, number, { number }, Aux?)
	return active.chore.id, active.ends, active.done, active.aux
end

-- Lo que cada encargo tiene de propio: la orden del teléfono, por dónde va la gallina, quién lleva la carta.
local function tell(active: Active, aux: Aux)
	active.aux = aux
	Net.all("choreAux", aux)
end

function Chores.begin(chore: Almanac.Chore)
	local active: Active = {
		chore = chore,
		ends = Storm.now() + Almanac.ChoreLength,
		done = {},
		helpers = {},
		sent = 0,
		mine = {},
		order = nil,
		leg = nil,
		legs = 0,
		holder = nil,
		aux = nil,
	}
	for i in Layout.Places[chore.place] do
		active.done[i] = 0
	end
	Chores.active = active
	Net.all("chore", pack(active))
end

local function stop(result: string)
	local active = Chores.active
	Chores.active = nil
	Net.all("choreEnd", if active then active.chore.id else "", result)
end

local function pay(active: Active)
	for player in active.helpers do
		local session = Sessions.get(player)
		if session then
			local cash = Sessions.minutes(session, 1.5, 120)
			Sessions.addCash(session, cash, "Chore")
			Sessions.stat(session, "chores", 1)
			Sessions.quest(session, "chore", 1)
			Net.to(player, "praise", "CHORE DONE", cash)
			if active.chore.id == "Graves" and session.candles < Night.maxCandles(session) then
				session.candles += 1
				session.dirty = true
				Sessions.toast(session, "🕯️ One of your candles is burning again", "good")
			end
		end
	end
end

local rewards: { [string]: (Active) -> () } = {
	Mill = function()
		Eye.lull(40)
	end,
	Bell = function()
		Creatures.banish(40)
		Scarecrows.banish(40)
	end,
	Graves = function() end,
	Well = function()
		Storm.goldUntil = Storm.now() + 40
	end,
	Phone = function(active)
		local line = Almanac.Phone[dice:NextInteger(1, #Almanac.Phone)]
		for player in active.helpers do
			Net.to(player, "phone", line)
		end
	end,
	Hen = function(active)
		-- Se la lleva quien la ha cogido. A los demás ya se les ha pagado.
		local session = active.holder and Sessions.get(active.holder)
		if session then
			Carry.give(session, { k = "Chicken", v = "Golden", s = 1 })
		end
	end,
	Letter = function(active)
		local line = Almanac.Letters[dice:NextInteger(1, #Almanac.Letters)]
		for player in active.helpers do
			local session = Sessions.get(player)
			if session then
				Night.pulled(session)
				Net.to(player, "phone", line)
			end
		end
	end,
}

local function finish(active: Active)
	pay(active)
	rewards[active.chore.id](active)
	stop("done")
end

-- El pozo no quiere compañía: quiere cosas.
local function feed(active: Active, session: Sessions.Session)
	for index, carried in session.carry do
		if not carried.mimic then
			local value = math.floor(Economy.sellValue(carried.item) * Sessions.mult(session) * 2)
			Carry.drop(session, index)
			Sessions.addCash(session, value, "Well")
			Sessions.toast(session, "🪣 The well paid " .. Format.cash(value), "cash")
			active.helpers[session.player] = 1
			active.done[1] = active.chore.seconds
			return
		end
	end
end

---------------------------------------------------------------- Cómo se hace cada uno
local FLAT = Vector3.new(1, 0, 1)

local function mineOf(active: Active, player: Player): Mine
	local found = active.mine[player]
	if found then
		return found
	end
	local mine: Mine = {
		angle = nil,
		sum = 0,
		best = 0,
		low = math.huge,
		up = false,
		at = nil,
		still = 0,
		look = nil,
		turned = 0,
	}
	active.mine[player] = mine
	return mine
end

-- Quién está en ese sitio, con los pies en el suelo de este mundo. La llave del granero vale por dos.
local function present(place: Vector3, reach: number): { { session: Sessions.Session, at: Vector3, force: number } }
	local list = {}
	for _, session in Sessions.all do
		local root = Sessions.root(session)
		if root and not session.flight and not session.indoors then
			if ((root.Position - place) * FLAT).Magnitude < reach then
				local force = if Sessions.carries(session, "Key") then 2 else 1
				table.insert(list, { session = session, at = root.Position, force = force })
			end
		end
	end
	return list
end

local function help(active: Active, player: Player, i: number, amount: number, limit: number)
	active.done[i] = math.clamp(active.done[i] + amount, 0, limit)
	active.helpers[player] = (active.helpers[player] or 0) + math.max(0, amount)
end

-- ¿Acaba de saltar? Se mide contra lo más bajo que se le ha visto, que hay avatares de todos los tamaños.
local function jumped(mine: Mine, y: number): boolean
	mine.low = math.min(mine.low, y)
	if mine.up then
		mine.up = y > mine.low + 1.4
		return false
	end
	mine.up = y > mine.low + 3
	return mine.up
end

local verbs: { [string]: (Active, number) -> () } = {}

-- Correr en círculo. Dar vueltas a un lado y al otro sin moverse del sitio no cuenta.
function verbs.Mill(active)
	local place = Layout.Places.Mill[1]
	local here: { [Player]: boolean } = {}
	for _, one in present(place, Layout.PlaceReach + 3) do
		local player = one.session.player
		local mine = mineOf(active, player)
		local away = one.at - place
		if away.X * away.X + away.Z * away.Z < 5 then
			mine.angle = nil
			continue
		end
		here[player] = true
		local angle = math.atan2(away.X, away.Z)
		if mine.angle then
			mine.sum += (angle - mine.angle + math.pi) % (2 * math.pi) - math.pi
			local gain = math.abs(mine.sum) - mine.best
			if gain > 0 then
				mine.best += gain
				help(active, player, 1, gain / (2 * math.pi) * one.force, active.chore.seconds)
			elseif gain < -math.pi / 2 then
				mine.sum, mine.best = 0, 0 -- ha cambiado de sentido: empieza otra vuelta
			end
		end
		mine.angle = angle
	end
	for player, mine in active.mine do
		if not here[player] then
			mine.angle = nil
		end
	end
end

-- Saltar a por la cuerda. Cada campanada se oye en toda la granja, también ahí arriba.
function verbs.Bell(active)
	for _, one in present(Layout.Places.Barn[1], Layout.PlaceReach) do
		if jumped(mineOf(active, one.session.player), one.at.Y) then
			help(active, one.session.player, 1, one.force, active.chore.seconds)
			Eye.add(one.session.player, 0.05)
		end
	end
end

-- Quieto, o se apaga la cerilla.
function verbs.Graves(active, dt)
	local places = Layout.Places.Graves
	local each = active.chore.seconds / #places
	for i, place in places do
		if active.done[i] >= each then
			continue
		end
		local lit = false
		for _, one in present(place, Layout.PlaceReach) do
			local mine = mineOf(active, one.session.player)
			local moved = if mine.at then (one.at - mine.at).Magnitude else 1
			mine.at = one.at
			if moved < 0.3 then
				lit = true
				help(active, one.session.player, i, dt * one.force, each)
			end
		end
		if not lit then
			active.done[i] = math.max(0, active.done[i] - dt * 2)
		end
	end
end

function verbs.Well(active)
	for _, one in present(Layout.Places.Well[1], Layout.PlaceReach) do
		if active.done[1] < 1 then
			feed(active, one.session)
		end
	end
end

-- "Rose dice". Las que no llevan "Rose says" son trampa: hay que no hacerlas.
local function order(active: Active)
	local trap = active.legs > 0 and dice:NextNumber() < 0.34
	local options = if trap then { 1, 3 } else { 1, 2, 3 }
	local pick = Almanac.Orders[options[dice:NextInteger(1, #options)]]
	active.legs += 1
	active.order = { id = pick.id, trap = trap, ends = Storm.now() + (if trap then 3 else 7), fresh = true }
	for _, mine in active.mine do
		mine.still, mine.turned, mine.look = 0, 0, nil
	end
	tell(active, { say = if trap then pick.text .. "!" else "ROSE SAYS: " .. pick.text })
end
function verbs.Phone(active, dt)
	local here = present(Layout.Places.House[1], Layout.PlaceReach)
	if #here == 0 then
		if active.order then
			active.order = nil
			tell(active, {})
		end
		return
	end
	local current = active.order
	if not current then
		order(active)
		return
	end
	for _, one in here do
		local mine = mineOf(active, one.session.player)
		local root = Sessions.root(one.session) :: BasePart
		local hop = jumped(mine, one.at.Y)
		local moved = if mine.at then (one.at - mine.at).Magnitude else 1
		mine.at = one.at
		mine.still = if moved < 0.3 then mine.still + dt else 0
		local look = root.CFrame.LookVector * FLAT
		if look.Magnitude > 0.1 then
			look = look.Unit
			if mine.look then
				mine.turned += math.acos(math.clamp(look:Dot(mine.look), -1, 1))
			end
			mine.look = look
		end
		if current.fresh then
			continue -- lo que estuviera haciendo antes de oírla no cuenta
		end
		local did = if current.id == "Jump"
			then hop
			elseif current.id == "Freeze" then mine.still >= 1.8
			else mine.turned >= math.pi * 1.9
		if did then
			help(active, one.session.player, 1, if current.trap then -1 else one.force, active.chore.seconds)
			if current.trap then
				Net.to(one.session.player, "tricked")
			end
			active.order = nil
			return
		end
	end
	current.fresh = false
	if Storm.now() >= current.ends then
		if current.trap then
			help(active, here[1].session.player, 1, 1, active.chore.seconds)
		end
		active.order = nil
	end
end

-- La gallina corre a tirones, más que tú, y para a respirar. Cuanto más la persigues, más le cuesta.
local function henAt(leg: Leg, now: number): Vector3
	return leg.from:Lerp(leg.to, math.clamp((now - leg.t0) / math.max(0.01, leg.t1 - leg.t0), 0, 1))
end
local function run(active: Active, from: Vector3, threat: Vector3?, now: number)
	local best, score = from, -math.huge
	for _ = 1, 14 do
		local angle = dice:NextNumber(0, 2 * math.pi)
		local long = if threat then dice:NextNumber(25, 33) else dice:NextNumber(6, 10)
		local to = from + Vector3.new(math.sin(angle), 0, math.cos(angle)) * long
		local r = to.Magnitude
		local value = if threat then (to - threat).Magnitude else 0
		-- Ni pegada al tornado ni metida en las parcelas
		value -= math.max(0, r - 150) * 4 + math.max(0, 55 - (to - Storm.center() * FLAT).Magnitude) * 3
		if value > score then
			best, score = to, value
		end
	end
	active.legs += if threat then 1 else 0
	local seconds = (best - from).Magnitude / (if threat then 36 else 7)
	local rest = if threat then math.min(1.6, 0.4 + active.legs * 0.06) else dice:NextNumber(1, 2)
	local leg: Leg = { from = from, to = best, t0 = now, t1 = now + seconds, rest = rest }
	active.leg = leg
	tell(active, { hen = leg })
end
function verbs.Hen(active)
	local now = Storm.now()
	local leg = active.leg
	if not leg then
		run(active, Layout.between(4, 140).Position * FLAT, nil, now)
		return
	end
	local at = henAt(leg, now)
	local nearest: Vector3?, gap = nil, 30
	for _, one in present(at, 30) do
		local away = ((one.at - at) * FLAT).Magnitude
		active.helpers[one.session.player] = (active.helpers[one.session.player] or 0) + 0.1
		-- Las tres primeras carreras no hay quien la coja: se escurre. Luego ya se va cansando.
		if away < 4.5 + one.force * 1.5 and active.legs > 3 then
			active.holder = one.session.player
			active.done[1] = active.chore.seconds
			return
		end
		if away < gap then
			nearest, gap = one.at * FLAT, away
		end
	end
	if
		now >= leg.t1 + leg.rest
		or (now >= leg.t1 and gap < 7 and active.legs <= 3)
		or (nearest and leg.t1 - leg.t0 > 0.1 and now < leg.t1 and active.legs == 0)
	then
		run(active, at, nearest, now)
	end
end

-- Llevar la carta. Si el viento se lleva a quien la lleva, la carta vuelve al granero.
function verbs.Letter(active)
	local places = Layout.Places.Letter
	local holder = active.holder
	if holder then
		local session = Sessions.get(holder)
		if not session or session.flight or session.indoors or not Sessions.root(session) then
			active.holder = nil
			active.done[1] = 0
			tell(active, {})
			Net.all("choreAt", active.done)
			return
		end
		for _, one in present(places[2], Layout.PlaceReach) do
			if one.session == session then
				help(active, holder, 2, 1, 1)
			end
		end
		return
	end
	local here = present(places[1], Layout.PlaceReach)
	if here[1] then
		active.holder = here[1].session.player
		help(active, here[1].session.player, 1, 1, 1)
		tell(active, { holder = here[1].session.player.UserId })
	end
end

local function work(active: Active, dt: number)
	verbs[active.chore.id](active, dt)
	local total = 0
	for _, done in active.done do
		total += done
	end
	if total >= active.chore.seconds - 0.001 then
		finish(active)
	elseif math.abs(total - active.sent) > 0.12 then
		active.sent = total
		Net.fastAll("choreAt", active.done)
	end
end

function Chores.step(dt: number)
	local now = Storm.now()
	local active = Chores.active
	if active then
		if Storm.ef == 0 or now >= active.ends then
			stop("late")
		else
			work(active, dt)
		end
		return
	end
	if Storm.ef == 0 or given >= #Almanac.ChoreTimes then
		return
	end
	local _, t = Storms.cycleAt(now)
	local start = Almanac.ChoreTimes[given + 1]
	if t >= start then
		given += 1
		if t < start + 15 then
			if #bag == 0 then
				bag = table.clone(Almanac.Chores)
			end
			Chores.begin(table.remove(bag, dice:NextInteger(1, #bag)) :: Almanac.Chore)
		end
	end
end

function Chores.phase(name: string)
	if name == "EF1" or name == "Rain" then
		given = 0
	end
end

function Chores.send(player: Player)
	local active = Chores.active
	if active then
		Net.to(player, "chore", pack(active))
	end
end

return Chores
