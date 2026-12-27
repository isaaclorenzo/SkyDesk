--!strict
-- Enganchar y tirar. El objeto es de quien lo engancha primero; quien ayuda cobra, nunca roba.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Tug = require(Shared.Tug)
local Gear = require(Shared.Gear)
local StormMath = require(Shared.StormMath)
local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Carry = require(script.Parent.Carry)
local Storm = require(script.Parent.Storm)
local Flights = require(script.Parent.Flights)
local Eye = require(script.Parent.Eye)
local Night = require(script.Parent.Night)

export type ActiveTug = {
	item: Storm.StormItem,
	owner: Player?,
	state: Tug.State,
	helpers: { [Player]: number }, -- segundos tirando
}

local Tugs = {}
local active: { [number]: ActiveTug } = {}
local rng = Random.new()

local function leave(session: Sessions.Session)
	local tug = session.tug :: ActiveTug?
	if tug then
		tug.state.pullers[session.player] = nil
		session.tug = nil
		Net.all("unhook", tug.item.id, session.player.UserId)
	end
end

local function finish(tug: ActiveTug, result: string)
	if active[tug.item.id] ~= tug then
		return
	end
	active[tug.item.id] = nil
	tug.item.tug = nil
	for player in tug.state.pullers do
		local session = Sessions.get(player)
		if session then
			session.tug = nil
		end
	end
	Net.all("tugEnd", tug.item.id, result, if tug.owner then tug.owner.UserId else 0)
end

local function reward(tug: ActiveTug)
	local item = tug.item
	for player, seconds in tug.helpers do
		local session = Sessions.get(player)
		if session and player ~= tug.owner and seconds > 0.4 then
			-- El premio por ayudar se limita a lo que tú mismo podrías levantar.
			local value = Economy.sellValue(item) * 0.5
			local cap = Sessions.minutes(session, 3, 60)
			local cash = math.floor(math.min(value, cap))
			Sessions.addCash(session, cash, "Assist")
			Sessions.addPower(
				session,
				Economy.powerGain(
					math.min(item.weight, session.data.power * 1.5),
					session.data.power,
					session.data.rank
				) * 0.6
			)
			Sessions.stat(session, "assists", 1)
			Night.pulled(session) -- ayudar también es tirar
			Sessions.quest(session, "assist", 1)
			Sessions.toast(session, "Team pull! +" .. Format.cash(cash), "cash")
		end
	end
end

local function success(tug: ActiveTug)
	local item = tug.item
	local owner = tug.owner
	local session = owner and Sessions.get(owner)
	finish(tug, "done")
	if not session or not owner then
		Storm.remove(item, "home")
		return
	end
	reward(tug)
	local data = session.data
	local gain = Economy.powerGain(item.weight, data.power, data.rank)
	Sessions.addPower(session, gain)
	Sessions.stat(session, "pulls", 1)
	Night.pulled(session)
	Sessions.quest(session, "pull", 1)
	Net.to(owner, "power", gain)
	if item.rescue then
		Storm.remove(item, "rescued", owner.UserId)
		Storm.endRescue(item, true)
		return
	end
	if data.stats.pulls <= Config.SafeCatches then
		item.mimic = nil -- las primeras capturas nunca engañan
	end
	Storm.remove(item, "caught", owner.UserId)
	Carry.give(session, item)
	Storm.celebrate(session, item)
	Sessions.funnel(session, 3, "First catch")
end

local function bigOneDown(tug: ActiveTug)
	local item = tug.item
	finish(tug, "done")
	Storm.bigOne = nil
	Storm.remove(item, "bigone")
	Net.all("announce", "💥 THE HOLLOW IS DOWN! LOOT EVERYWHERE!", "rare")
	for player, seconds in tug.helpers do
		local session = Sessions.get(player)
		if session and seconds > 1 then
			local cash = Sessions.minutes(session, 6, 400)
			Sessions.addCash(session, cash, "BigOne")
			Sessions.addPower(session, session.data.power * 0.06 + 1)
			Night.pulled(session)
			Sessions.stat(session, "bigones", 1)
			Sessions.quest(session, "bigone", 1)
			Net.to(player, "bigoneReward", cash)
			-- Botín a medida: cosas que este jugador sí puede cargar.
			for _ = 1, 3 do
				local best = Items.List[1]
				for _, def in Items.List do
					if def.weight <= session.data.power * 1.6 and rng:NextNumber() < 0.72 then
						best = def
					end
				end
				Storm.drop({ k = best.id, v = Storm.rollVariant(), s = 1 }, nil)
			end
		end
	end
end

local function hook(player: Player, itemId: any)
	local session = Sessions.get(player)
	local item = if type(itemId) == "number" then Storm.items[itemId] else nil
	if not session or not item or item.ground or session.flight or session.tug then
		return
	end
	local now = Storm.now()
	if now < session.hookReady then
		return
	end
	local root = Sessions.root(session)
	if not root or session.indoors then
		return
	end
	-- La luz protege, pero desde ella no se roba: para llevarte algo hay que salir al campo.
	-- (Menos lo tuyo, cuando el tornado viene a quitártelo.)
	if not item.boss and not item.rescue and Night.safe(root.Position) then
		Net.to(player, "miss", "You can't pull from the light. Step out into the field!")
		return
	end
	local data = session.data
	local launcher = Gear.Launchers[data.launcher]
	local position = Storm.position(item)
	if item.boss then
		if ((position - root.Position) * Vector3.new(1, 0, 1)).Magnitude > 170 then
			Sessions.toast(session, "Get closer to THE HOLLOW!", "bad")
			return
		end
	else
		if Carry.full(session) and not item.rescue and not item.tug then
			Sessions.toast(session, "Hands full! Take it to your yard first", "bad")
			return
		end
		-- Un poco de margen por el retardo de la red.
		if (position - root.Position).Magnitude > launcher.range * 1.08 + 10 then
			Net.to(player, "miss", "Too far! Get closer or upgrade your launcher")
			return
		end
		if item.reserved and item.reserved ~= player.UserId and now < (item.reservedUntil or 0) then
			Net.to(player, "miss", "Someone just dropped this. Try another one!")
			return
		end
	end
	session.hookReady = now + 0.5

	local tug = item.tug :: ActiveTug?
	if not tug then
		if item.rescue and item.rescue.player ~= player then
			Net.to(
				player,
				"miss",
				"Only " .. item.rescue.player.DisplayName .. " can start this rescue. Then help them pull!"
			)
			return
		end
		local created: ActiveTug = {
			item = item,
			owner = if item.boss then nil else player,
			state = Tug.new(item.weight, item.boss),
			helpers = {},
		}
		tug = created
		item.tug = created
		active[item.id] = created
	end
	local current = tug :: ActiveTug
	local grip = launcher.grip + (if session.passes.SteadyHands then 0.35 else 0)
	local safe = data.stats.pulls < Config.SafeCatches
	local power = data.power * (if item.rescue and item.rescue.player == player then 1.5 else 1)
	-- El primer objeto de todos sale rápido, pese lo que pese.
	if data.stats.pulls == 0 and not item.boss then
		power = math.max(power, item.weight * 1.5)
	end
	Tug.join(current.state, player, power, math.min(0.7, grip), safe, rng:NextNumber(0, Tug.SurgePeriod))
	current.helpers[player] = current.helpers[player] or 0
	session.tug = current
	session.training = false
	Net.all(
		"hooked",
		item.id,
		player.UserId,
		if current.owner then current.owner.UserId else 0,
		Tug.teamRatio(current.state)
	)
	Sessions.funnel(session, 2, "First hook")
end

local function handle(tug: ActiveTug, event: Tug.Event)
	if event.kind == "done" then
		if tug.item.boss then
			bigOneDown(tug)
		else
			success(tug)
		end
		return
	end
	local player = event.who :: Player
	local session = Sessions.get(player)
	if not session or session.tug ~= tug then
		return
	end
	local wasOwner = tug.owner == player
	if event.kind == "snap" then
		Net.all("snap", tug.item.id, player.UserId)
		Eye.add(player, 0.12)
		session.hookReady = Storm.now() + 1
		leave(session)
	elseif event.kind == "yank" then
		leave(session)
		Flights.begin(session, "yank")
	end
	if wasOwner then
		finish(tug, event.kind)
	end
end

local frame = 0
function Tugs.step(dt: number)
	frame += 1
	for _, tug in table.clone(active) do
		for player, puller in tug.state.pullers do
			if puller.pulling then
				tug.helpers[player] = (tug.helpers[player] or 0) + dt
			end
			-- Si se aleja demasiado, la cuerda se suelta sola.
			local session = Sessions.get(player)
			local root = session and Sessions.root(session)
			if session and root and not tug.item.boss then
				local reach = Gear.Launchers[session.data.launcher].range
					+ StormMath.funnelRadius(tug.item.h, Storm.ef)
					+ 60
				if ((root.Position - Storm.center()) * Vector3.new(1, 0, 1)).Magnitude > reach then
					handle(tug, { kind = "snap", who = player })
				elseif not tug.item.rescue and Night.safe(root.Position) then
					Tugs.release(session)
					Net.to(player, "miss", "Your rope won't hold in the light. Pull from the field!")
				end
			end
		end
		if active[tug.item.id] ~= tug then
			continue
		end
		for _, event in Tug.step(tug.state, dt) do
			if active[tug.item.id] == tug then
				handle(tug, event)
			end
		end
	end
	if frame % 2 == 0 then
		local packed = {}
		for id, tug in active do
			local pullers = {}
			for player, p in tug.state.pullers do
				table.insert(
					pullers,
					{ player.UserId, math.floor(p.tension * 100), p.pulling, Tug.gust(tug.state.time, p.seed) }
				)
			end
			table.insert(packed, {
				id,
				math.floor(tug.state.progress * 1000) / 1000,
				pullers,
				math.floor(Tug.teamRatio(tug.state) * 100) / 100,
			})
		end
		if #packed > 0 then
			Net.fastAll("tugs", packed)
		end
	end
end

function Tugs.release(session: Sessions.Session)
	local tug = session.tug :: ActiveTug?
	if not tug then
		return
	end
	local wasOwner = tug.owner == session.player
	leave(session)
	if wasOwner then
		finish(tug, "released")
	end
end

function Tugs.start()
	Net.on("hook", hook)
	Net.on("pull", function(player: Player, pulling: any)
		local session = Sessions.get(player)
		local tug = session and session.tug :: ActiveTug?
		if session and tug and Tug.setPulling(tug.state, player, pulling == true) then
			Net.to(player, "perfect", tug.state.perfects)
			Sessions.quest(session, "perfect", 1)
			Eye.add(player, -0.02)
		end
	end)
	Net.on("letgo", function(player: Player)
		local session = Sessions.get(player)
		if session then
			Tugs.release(session)
		end
	end)
	Flights.onBegin = Tugs.release
	Storm.onRemoved = function(item, _reason)
		local tug = item.tug
		if tug then
			finish(tug, "lost")
		end
	end
	Storm.onBigOneFailed = function(item)
		local tug = item.tug :: ActiveTug?
		Net.all("announce", "💀 THE HOLLOW IS STILL HUNGRY...", "bad")
		if tug then
			finish(tug, "escaped")
		end
		-- Se lleva a todos, tiraran o no: esconderse mientras los demás tiran no es un plan.
		for _, session in Sessions.all do
			if session.data.stats.seen >= 1 and session.data.stats.pulls >= Config.SafeCatches then
				Flights.begin(session, "hollow")
			end
		end
	end
end

return Tugs
