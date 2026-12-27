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
type Active = { chore: Almanac.Chore, ends: number, done: { number }, helpers: { [Player]: number }, sent: number }
Chores.active = nil :: Active?
local dice = Random.new()
local bag: { Almanac.Chore } = {}
local given = 0 -- cuántos se han dado esta noche

local function pack(active: Active): (string, number, { number })
	return active.chore.id, active.ends, active.done
end

function Chores.begin(chore: Almanac.Chore)
	local active: Active =
		{ chore = chore, ends = Storm.now() + Almanac.ChoreLength, done = {}, helpers = {}, sent = 0 }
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

local function work(active: Active, dt: number)
	local chore = active.chore
	local places = Layout.Places[chore.place]
	local each = chore.seconds / #places
	for player, session in Sessions.all do
		local root = Sessions.root(session)
		if not root or session.flight then
			continue
		end
		for i, place in places do
			local away = (root.Position - place) * Vector3.new(1, 0, 1)
			if away.Magnitude < Layout.PlaceReach and active.done[i] < each then
				if chore.id == "Well" then
					feed(active, session)
				else
					local speed = if Sessions.carries(session, "Key") then 2 else 1
					active.done[i] = math.min(each, active.done[i] + dt * speed)
					active.helpers[player] = (active.helpers[player] or 0) + dt
				end
			end
		end
	end
	local total = 0
	for _, done in active.done do
		total += done
	end
	if total >= chore.seconds - 0.001 then
		finish(active)
	elseif math.abs(total - active.sent) > 0.25 then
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
