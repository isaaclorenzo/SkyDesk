--!strict
-- El mundo del tornado: ciclo, objetos en órbita, rayos, rescates, THE BIG ONE y lluvia de escombros.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Storms = require(Shared.Storms)
local StormMath = require(Shared.StormMath)
local Economy = require(Shared.Economy)
local Layout = require(Shared.Layout)
local Horror = require(Shared.Horror)
local Almanac = require(Shared.Almanac)
local Net = require(Shared.Net)
local Nights = require(Shared.Nights)
local Sessions = require(script.Parent.Sessions)
local Yards = require(script.Parent.Yards)
local Carry = require(script.Parent.Carry)

export type StormItem = {
	id: number,
	k: string,
	v: string?,
	s: number,
	r: number,
	h: number,
	w: number,
	a: number,
	band: number,
	reserved: number?, -- UserId con prioridad
	reservedUntil: number?,
	rescue: { player: Player, uid: number, expires: number }?,
	boss: boolean?,
	weight: number,
	tug: any,
	ground: Vector3?,
	landsAt: number?,
	mimic: number?, -- impostor: semilla de su nombre falso
}

local Storm = {}
local rng = Random.new()
local items: { [number]: StormItem } = {}
Storm.items = items
local nextId = 1
local respawnAt: { [number]: number } = {}

Storm.cycle = -1
Storm.seed = 0
Storm.type = "Normal"
Storm.ef = 0
Storm.phase = "Calm"
Storm.rescue = nil :: StormMath.Rescue?
Storm.rescueUser = 0
Storm.queue = {} :: { { storm: string, by: string } }
Storm.bigOne = nil :: { id: number, ends: number }?

-- Se rellena desde Tugs para cortar la cuerda cuando un objeto desaparece.
Storm.onRemoved = function(_item: StormItem, _reason: string) end
Storm.onBigOneFailed = function(_item: StormItem) end
Storm.onPhase = function(_name: string) end
Storm.onBigOne = function() end
-- Lo que tiene de especial esta noche (lo rellena Omens).
Storm.mood = {} :: Almanac.Mood
Storm.haul = nil :: Nights.Haul? -- de qué va lleno esta noche
Storm.thunderUntil = 0
Storm.danger = 1 -- la media de los presentes; la pone Night al anochecer
Storm.heat = 0
Storm.goldUntil = 0 -- el pozo ha pagado: hasta entonces sale mucho dorado

-- Cuántos objetos hay de cada altura según la intensidad.
local DENSITY = {
	{ 10, 8, 5, 2, 0, 0 },
	{ 9, 8, 7, 4, 1, 0 },
	{ 8, 8, 7, 6, 3, 1 },
	{ 8, 7, 7, 6, 5, 2 },
	{ 8, 7, 7, 7, 6, 4 },
}
local BIG_ONES = { "Cow", "Duck", "Rex", "Shark", "Toilet", "HotDog", "Chicken", "TornadoJr" }

function Storm.now(): number
	return Workspace:GetServerTimeNow()
end

function Storm.center(): Vector3
	return StormMath.center(Storm.now(), Storm.seed, Storm.rescue)
end

function Storm.position(item: StormItem): Vector3
	if item.ground then
		return item.ground
	end
	return StormMath.itemPosition(item, Storm.now(), Storm.seed, Storm.rescue)
end

local function pack(item: StormItem): { [string]: any }
	return {
		id = item.id,
		k = item.k,
		v = item.v,
		s = item.s,
		r = item.r,
		h = item.h,
		w = item.w,
		a = item.a,
		weight = item.weight,
		reserved = item.reserved,
		reservedUntil = item.reservedUntil,
		rescue = if item.rescue then item.rescue.player.UserId else nil,
		boss = item.boss,
		ground = item.ground,
		landsAt = item.landsAt,
		mimic = item.mimic,
	}
end

function Storm.packState(): { [string]: any }
	local upcoming = {}
	for i = 1, 3 do
		local queued = Storm.queue[i]
		upcoming[i] = if queued then queued.storm else Storms.typeFor(Storm.cycle + i)
	end
	return {
		cycle = Storm.cycle,
		seed = Storm.seed,
		type = Storm.type,
		rescue = Storm.rescue,
		rescueUser = Storm.rescueUser,
		upcoming = upcoming,
	}
end

local function pushState()
	Net.all("storm", Storm.packState())
end

function Storm.sendAll(player: Player)
	local list = {}
	for _, item in items do
		table.insert(list, pack(item))
	end
	Net.to(player, "storm", Storm.packState())
	Net.to(player, "items", list)
end

function Storm.remove(item: StormItem, reason: string, byUserId: number?)
	if items[item.id] ~= item then
		return
	end
	items[item.id] = nil
	if not item.ground and not item.boss and not item.rescue then
		respawnAt[item.band] = Storm.now() + 2
	end
	Net.all("gone", item.id, reason, byUserId)
	Storm.onRemoved(item, reason)
end

function Storm.rollKind(band: number): Items.ItemDef
	local pool = Items.ByBand[band]
	local total = 0
	for _, def in pool do
		total += def.chance * Nights.boost(Storm.haul, def)
	end
	local roll = rng:NextNumber() * total
	for _, def in pool do
		roll -= def.chance * Nights.boost(Storm.haul, def)
		if roll <= 0 then
			return def
		end
	end
	return pool[1]
end

function Storm.rollSize(): number
	local roll = rng:NextNumber()
	return if roll < 0.005 then 3 elseif roll < 0.055 then 2 else 1
end

function Storm.rollVariant(): string?
	if rng:NextNumber() < math.max(0.02, Storm.mood.golden or 0, if Storm.now() < Storm.goldUntil then 0.3 else 0) then
		return "Golden"
	end
	local storm = Storms.Types[Storm.type]
	if storm.variant and rng:NextNumber() < storm.variantChance then
		return storm.variant
	end
	return nil
end

type SpawnInfo = {
	k: string,
	v: string?,
	s: number,
	band: number,
	h: number?,
	weight: number?,
	boss: boolean?,
	rescue: any,
	reserved: number?,
	mimic: number?,
}
function Storm.spawn(info: SpawnInfo): StormItem
	local h = info.h or (StormMath.BandHeight[info.band] + rng:NextNumber(-9, 9))
	local item: StormItem = {
		id = nextId,
		k = info.k,
		v = info.v,
		s = info.s,
		h = h,
		-- Por fuera del embudo más ancho: así lo que ya vuela no se queda dentro cuando la tormenta crece.
		r = StormMath.funnelRadius(h, 5) + (if info.boss then 34 else rng:NextNumber(9, 16)),
		w = 0.62 - info.band * 0.05 + rng:NextNumber(-0.05, 0.05),
		a = rng:NextNumber(0, math.pi * 2),
		band = info.band,
		weight = info.weight or Economy.itemWeight(info),
		boss = info.boss,
		rescue = info.rescue,
		reserved = info.reserved,
		reservedUntil = if info.reserved then Storm.now() + 25 else nil,
		tug = nil,
		ground = nil,
		landsAt = nil,
		mimic = info.mimic,
	}
	nextId += 1
	items[item.id] = item
	Net.all("item", pack(item))
	return item
end

local function populate()
	local density = DENSITY[Storm.ef]
	if not density then
		return
	end
	local count = table.create(Items.BandCount, 0)
	for _, item in items do
		if not item.boss and not item.rescue and not item.ground then
			count[item.band] += 1
		end
	end
	local now = Storm.now()
	for band = 1, Items.BandCount do
		if count[band] < density[band] and now >= (respawnAt[band] or 0) then
			local def = Storm.rollKind(band)
			local size, variant = Storm.rollSize(), Storm.rollVariant()
			local mimic: number? = nil
			if rng:NextNumber() < Horror.mimicChance(Storm.ef, Storm.heat) then
				mimic = rng:NextInteger(1, 9999)
				-- El cebo: a menudo parece demasiado bueno.
				if not variant and rng:NextNumber() < 0.25 then
					variant = "Golden"
				end
			end
			Storm.spawn({ k = def.id, v = variant, s = size, band = band, rescue = nil, mimic = mimic })
			respawnAt[band] = now + 0.25
			if Items.isSpecial({ k = def.id, v = variant, s = size }) then
				local name = Items.displayName(def.id, variant, size)
				Net.all(
					"announce",
					"✨ " .. string.upper(if mimic then Horror.wrongName(name, mimic) else name) .. " is in the storm!",
					"rare"
				)
			end
		end
	end
end

-- Vacía el tornado para llenarlo con otra cosa (solo cuando no hay nadie tirando).
function Storm.refill()
	for _, item in table.clone(items) do
		if not item.ground and not item.boss and not item.rescue and not item.tug then
			Storm.remove(item, "home")
		end
	end
	table.clear(respawnAt)
end

-- Un objeto que alguien soltó vuelve a girar abajo, reservado un rato para él.
function Storm.giveBack(item: any, userId: number)
	if Storm.ef == 0 then
		return
	end
	Storm.spawn({ k = item.k, v = item.v, s = item.s, band = 1, rescue = nil, reserved = userId, mimic = item.mimic })
end

---------------------------------------------------------------- Rayos
local nextZap = 0
local function lightning(now: number)
	if now < Storm.thunderUntil then
		nextZap = math.min(nextZap, now + 1)
	end
	if Storm.ef < 2 or now < nextZap then
		return
	end
	nextZap = now + (if now < Storm.thunderUntil then rng:NextNumber(1, 2) else rng:NextNumber(12, 20))
	local pool: { StormItem } = {}
	for _, item in items do
		if not item.v and not item.tug and not item.boss and not item.rescue and not item.ground then
			table.insert(pool, item)
		end
	end
	if #pool > 0 then
		local item = pool[rng:NextInteger(1, #pool)]
		item.v = "Charged"
		Net.all("zap", item.id)
	end
end

---------------------------------------------------------------- Rescates
local rescueDone: { [number]: boolean } = {}
local lastRescued: { [Player]: number } = {}

local function rescueCandidate(): Sessions.Session?
	local best: Sessions.Session?, bestScore = nil, -math.huge
	for player, session in Sessions.all do
		if session.data.stats.playtime < 150 or next(session.lifted) then
			continue
		end
		local usable = 0
		for _, item in session.data.items do
			if item.r < Items.MaxStars then
				usable += 1
			end
		end
		if usable >= 2 then
			local score = Storm.now() - (lastRescued[player] or 0) + rng:NextNumber(0, 120)
			if score > bestScore then
				best, bestScore = session, score
			end
		end
	end
	return best
end

local function endRescue(item: StormItem, saved: boolean)
	local rescue = item.rescue
	if not rescue then
		return
	end
	local session = Sessions.get(rescue.player)
	if session then
		session.lifted[rescue.uid] = nil
		local _, owned = Yards.find(session, rescue.uid)
		if owned and saved then
			owned.r = math.min(Items.MaxStars, owned.r + 1)
			Sessions.stat(session, "rescues", 1)
			Sessions.quest(session, "rescue", 1)
			Net.to(rescue.player, "rescued", { k = owned.k, v = owned.v, s = owned.s, r = owned.r })
			Net.all(
				"announce",
				string.format(
					"⭐ %s rescued %s!",
					rescue.player.DisplayName,
					Items.displayName(owned.k, owned.v, owned.s)
				),
				"gold"
			)
		elseif owned then
			Sessions.toast(
				session,
				Items.displayName(owned.k, owned.v, owned.s) .. " crawled back home. No star this time!",
				"info"
			)
		end
		session.dirty = true
		Yards.refresh(session)
	end
end
Storm.endRescue = endRescue

local pendingLift: { session: Sessions.Session, at: number }? = nil
local function rescues(now: number, t: number)
	for i, start in Storms.RescueTimes do
		if t >= start and t < start + 5 and not rescueDone[i] then
			rescueDone[i] = true
			local session = rescueCandidate()
			if session then
				local point = Layout.rescuePoint(session.yard)
				lastRescued[session.player] = now
				Storm.rescue = { at = now, x = point.X, z = point.Z, length = Storms.RescueLength }
				Storm.rescueUser = session.player.UserId
				pendingLift = { session = session, at = now + 9 }
				pushState()
				Net.all("siren", session.player.UserId, session.player.DisplayName)
			end
		end
	end
	local lift = pendingLift
	if lift and now >= lift.at then
		pendingLift = nil
		local session = lift.session
		if Sessions.get(session.player) == session then
			local pool: { any } = {}
			for _, item in session.data.items do
				if item.r < Items.MaxStars then
					table.insert(pool, item)
				end
			end
			if #pool > 0 then
				local owned = pool[rng:NextInteger(1, #pool)]
				session.lifted[owned.uid] = true
				session.dirty = true
				Yards.refresh(session)
				Storm.spawn({
					k = owned.k,
					v = owned.v,
					s = owned.s,
					band = 1,
					h = 20,
					weight = math.min(Economy.itemWeight(owned), session.data.power * 1.1),
					rescue = { player = session.player, uid = owned.uid, expires = now + 45 },
				})
			end
		end
	end
	for _, item in items do
		if item.rescue and now >= item.rescue.expires and not item.tug then
			endRescue(item, false)
			Storm.remove(item, "home")
		end
	end
	if Storm.rescue and now > Storm.rescue.at + Storm.rescue.length then
		Storm.rescue = nil
		Storm.rescueUser = 0
		pushState()
	end
end

---------------------------------------------------------------- THE BIG ONE
local bigDone = false
-- The Hollow se disfraza de algo que pegue con la noche, si lo hay.
local function bigKind(): string
	local pool = {}
	local haul = Storm.haul
	for _, id in BIG_ONES do
		if haul and table.find(haul.items, id) then
			table.insert(pool, id)
		end
	end
	local from = if #pool > 0 then pool else BIG_ONES
	return from[rng:NextInteger(1, #from)]
end
local function bigOne(now: number, t: number)
	if t >= Storms.BigOneStart and not bigDone and Storm.ef == 5 then
		bigDone = true
		local total = 0
		for _, session in Sessions.all do
			total += session.data.power
		end
		local item = Storm.spawn({
			k = bigKind(),
			v = Storms.Types[Storm.type].variant,
			s = 1,
			band = 3,
			h = 58,
			weight = math.max(10, total * Horror.hollowWeight(Storm.heat)),
			boss = true,
			rescue = nil,
		})
		Storm.bigOne = { id = item.id, ends = now + Storms.BigOneLength }
		Net.all("bigone", item.id, now + Storms.BigOneLength)
		Storm.onBigOne()
	end
	local big = Storm.bigOne
	if big and now >= big.ends then
		Storm.bigOne = nil
		local item = items[big.id]
		if item then
			Storm.onBigOneFailed(item)
			Storm.remove(item, "escaped")
		end
	end
end

---------------------------------------------------------------- Lluvia de escombros
local function landing(): Vector3
	local angle, radius = rng:NextNumber(0, math.pi * 2), rng:NextNumber(18, Config.FieldRadius - 22)
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

function Storm.drop(info: { k: string, v: string?, s: number }, at: Vector3?)
	local def = Items.ById[info.k]
	local item = Storm.spawn({ k = info.k, v = info.v, s = info.s, band = def.band, rescue = nil, h = 200 })
	item.ground = at or landing()
	item.landsAt = Storm.now() + rng:NextNumber(1.2, 3)
	Net.all("fall", item.id, item.ground, item.landsAt)
end

-- Si alguien juega por primera vez cuando no hay tornado, le cae un pato justo delante:
-- nadie debería pasar sus primeros segundos sin nada que hacer.
function Storm.welcome(session: Sessions.Session)
	local data = session.data
	if Storm.ef > 0 or data.stats.pulls > 0 or #data.items > 0 or data.flags.welcomed then
		return
	end
	data.flags.welcomed = true
	local spot = (Layout.firstSpawn(session.yard) * CFrame.new(0, 0, -22)).Position
	Storm.drop({ k = "Duck", v = nil, s = 1 }, Vector3.new(spot.X, 0, spot.Z))
end

local function rain()
	for _, item in table.clone(items) do
		if item.boss or item.rescue then
			if item.rescue then
				endRescue(item, false)
			end
			Storm.remove(item, "home")
		elseif not item.ground then
			local owner: Player? = item.tug and item.tug.owner
			local spot = landing()
			if owner then
				-- Lo que estabas arrancando cae a tus pies.
				local session = Sessions.get(owner)
				local root = session and Sessions.root(session)
				if root then
					spot = Vector3.new(root.Position.X, 0, root.Position.Z)
				end
			end
			item.ground = spot
			item.landsAt = Storm.now() + rng:NextNumber(1, 4)
			Net.all("fall", item.id, item.ground, item.landsAt)
			Storm.onRemoved(item, "rain")
		end
	end
	Net.all("announce", "🌅 DAWN! It dropped everything. RUN AND GRAB IT!", "gold")
end

local heavyHint: { [Player]: number } = {}
local function pickup(now: number)
	for player, session in Sessions.all do
		if session.flight or session.tug or Carry.full(session) then
			continue
		end
		local root = Sessions.root(session)
		if not root then
			continue
		end
		for _, item in items do
			if item.ground and now >= (item.landsAt :: number) then
				local offset = root.Position - item.ground
				if offset.X * offset.X + offset.Z * offset.Z < 81 then
					if item.weight <= session.data.power * 2.5 then
						Storm.remove(item, "picked", player.UserId)
						Carry.give(session, item)
						Sessions.quest(session, "rain", 1)
						Storm.celebrate(session, item)
						break
					elseif now - (heavyHint[player] or 0) > 4 then
						heavyHint[player] = now
						Sessions.toast(session, "Too heavy to lift! You need more POWER", "bad")
					end
				end
			end
		end
	end
end

-- Aviso de captura: al jugador siempre; a todo el servidor si es algo especial.
function Storm.celebrate(session: Sessions.Session, item: any)
	local def = Items.ById[item.k]
	if item.mimic then
		-- Un impostor no entra en el álbum: quien se fije en eso tiene otra pista.
		Net.to(session.player, "caught", {
			k = item.k,
			v = item.v,
			s = item.s,
			isNew = false,
			mimic = item.mimic,
			income = Economy.itemIncome(item) * Sessions.mult(session),
		})
		return
	end
	local isNew = Sessions.discover(session, item)
	Net.to(session.player, "caught", {
		k = item.k,
		v = item.v,
		s = item.s,
		isNew = isNew,
		income = Economy.itemIncome(item) * Sessions.mult(session),
	})
	if item.v then
		Sessions.quest(session, "variant", 1)
	end
	if item.s >= 2 then
		Sessions.quest(session, "giant", 1)
	end
	local rank = Items.RarityRank[def.rarity]
	if rank >= Items.RarityRank.Mythic or item.s == 3 or (item.v == "Cosmic" and rank >= Items.RarityRank.Epic) then
		Net.all(
			"announce",
			string.format(
				"🎉 %s got %s!",
				session.player.DisplayName,
				string.upper(Items.displayName(item.k, item.v, item.s))
			),
			"rare"
		)
	end
end

---------------------------------------------------------------- Bucle
local function newCycle(index: number)
	for _, item in table.clone(items) do
		if item.rescue then
			endRescue(item, false)
		end
		if not item.ground then
			Storm.remove(item, "home")
		end
	end
	Storm.cycle = index
	Storm.seed = index
	Storm.rescue = nil
	Storm.rescueUser = 0
	Storm.bigOne = nil
	pendingLift = nil
	bigDone = false
	table.clear(rescueDone)
	table.clear(respawnAt)
	local summoned = table.remove(Storm.queue, 1)
	Storm.type = if summoned then summoned.storm else Storms.typeFor(index)
	pushState()
	local def = Storms.Types[Storm.type]
	if summoned then
		Net.all("announce", string.format("%s %s summoned a %s!", def.icon, summoned.by, def.name), "gold")
	end
end

function Storm.summon(stormId: string, by: string)
	table.insert(Storm.queue, { storm = stormId, by = by })
	pushState()
	local def = Storms.Types[stormId]
	Net.all("announce", string.format("%s %s called a %s! It's coming next!", def.icon, by, def.name), "gold")
end

function Storm.step()
	local now = Storm.now()
	local index, t = Storms.cycleAt(now)
	if index ~= Storm.cycle then
		newCycle(index)
	end
	local phase = Storms.phaseAt(t)
	if phase.name ~= Storm.phase then
		Storm.phase = phase.name
		Storm.ef = phase.ef
		if phase.name == "Rain" then
			rain()
		elseif phase.name == "EF1" then
			-- Lo que quedó en el suelo se puede recoger hasta que vuelve el viento.
			for _, item in table.clone(items) do
				if item.ground then
					Storm.remove(item, "faded")
				end
			end
		end
		Storm.onPhase(phase.name)
	end
	if Storm.ef > 0 then
		populate()
		lightning(now)
	end
	rescues(now, t)
	bigOne(now, t)
	pickup(now)
end

function Storm.playerLeft(player: Player)
	lastRescued[player] = nil
	heavyHint[player] = nil
	for _, item in table.clone(items) do
		if item.rescue and item.rescue.player == player then
			Storm.remove(item, "home")
		end
	end
end

return Storm
