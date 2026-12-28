--!strict
-- EL OJO. Tirar hace ruido; cuando el ruido se llena, el tornado se despierta y mira.
-- Mientras mira, quien se mueva o tire fuera de una parcela con luz, se va con él.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Flights = require(script.Parent.Flights)
local Story = require(script.Parent.Story)

local Eye = {}
Eye.state = "asleep" -- "asleep" | "stirring" | "open"
Eye.noise = 0
Eye.ends = 0 -- cuándo termina el estado actual
local closedAt = 0
local openedAt = 0
local deafUntil = 0 -- el molino, o el viento que se para
local blinks = 0 -- cuántas veces ha parpadeado en este despertar
local woke: Player? = nil -- quién la ha despertado
local dice = Random.new()
local blame: { [Player]: number } = {}

local function change(state: string, seconds: number, culprit: Player?)
	Eye.state = state
	Eye.ends = Storm.now() + seconds
	Net.all("eye", state, Eye.ends, if culprit then culprit.UserId else 0)
end

function Eye.send(player: Player)
	Net.to(player, "eye", Eye.state, Eye.ends, 0)
end

-- Ruido puntual: una cuerda rota suena; una suelta perfecta, al revés, es puro sigilo.
function Eye.add(player: Player, amount: number)
	if Eye.state ~= "asleep" or Storm.ef == 0 or Storm.now() < math.max(deafUntil, closedAt + Horror.Rest) then
		return
	end
	Eye.noise = math.clamp(Eye.noise + amount, 0, 1)
	if amount > 0 then
		blame[player] = (blame[player] or 0) + amount
	end
end

function Eye.isPulling(session: Sessions.Session): (boolean, number)
	local puller = session.tug and session.tug.state.pullers[session.player]
	if puller and puller.pulling then
		return true, puller.tension
	end
	return false, 0
end

local function listen(now: number, dt: number)
	if now < math.max(deafUntil, closedAt + Horror.Rest) then
		return
	end
	local players = Sessions.countPlayers()
	local rise = Horror.baseNoise(Storm.ef, now - closedAt)
	for player, session in Sessions.all do
		local pulling, tension = Eye.isPulling(session)
		if pulling then
			-- Contra THE HOLLOW hay que tirar todos: el Ojo está más ocupado y oye la mitad.
			local mine = Horror.pullNoise(tension, players)
				* (if Storm.bigOne then 0.5 else 1)
				* (if Sessions.carries(session, "Socks") then 0.7 else 1)
			rise += mine
			blame[player] = (blame[player] or 0) + mine * dt
		end
	end
	Eye.noise = math.min(1, Eye.noise + rise * dt * (Storm.mood.noise or 1) * Horror.noiseMult(Storm.heat))
	if Eye.noise >= 1 then
		blinks = 0
		local culprit: Player?, most = nil, 0
		for player, amount in blame do
			if amount > most and player.Parent then
				culprit, most = player, amount
			end
		end
		if culprit then
			local session = Sessions.get(culprit)
			if session then
				Sessions.stat(session, "wakes", 1)
			end
		end
		woke = culprit
		change("stirring", Horror.stir(Storm.heat), culprit)
		Story.meetAll("Eye")
	end
end

local function watch(now: number, dt: number)
	local judging = now > openedAt + Horror.Grace
	for _, session in Sessions.all do
		local root = Sessions.root(session)
		if not root or session.flight then
			session.eyeAt = nil
			continue
		end
		local position = root.Position
		local last = session.eyeAt
		session.eyeAt = position
		if Night.safe(position) or now < session.flightImmune then
			session.inSight = false
			continue
		end
		if not judging or not last then
			session.exposure = 0
			continue
		end
		local speed = ((position - last) * Vector3.new(1, 0, 1)).Magnitude / dt
		if speed > Horror.StillSpeed or Eye.isPulling(session) then
			session.exposure += dt
			-- A quien la ha despertado no le pasa una.
			local limit = if session.player == woke and Horror.learned("Grudge", Storm.danger)
				then Horror.GrudgeExposure
				else Horror.Exposure
			if session.exposure >= limit then
				session.inSight = false
				if session.data.flags.sawEye or session.data.stats.pulls >= Config.SafeCatches then
					Flights.begin(session, "eye")
				else
					-- La primera vez es solo un aviso: nadie nace sabiendo.
					session.data.flags.sawEye = true
					session.flightImmune = Eye.ends + 2
					Net.to(session.player, "eyeWarning")
				end
			end
		else
			session.exposure = math.max(0, session.exposure - dt)
		end
	end
end

local function close(reward: boolean)
	for _, session in Sessions.all do
		if reward and session.inSight and not session.flight then
			-- El tornado se ha movido mientras estabas quieto: tiempo para apartarte.
			session.flightImmune = math.max(session.flightImmune, Storm.now() + 3)
			local cash = Sessions.minutes(session, 0.4, 12)
			Sessions.addCash(session, cash, "StoodStill")
			Sessions.quest(session, "still", 1)
			Net.to(session.player, "stoodStill", cash)
		end
		session.eyeAt = nil
		session.inSight = false
		session.exposure = 0
	end
	Eye.noise = 0
	closedAt = Storm.now()
	table.clear(blame)
	change("asleep", 0)
end

-- Durante unos segundos no oye nada (el molino la adormece). Si ya estaba despierta, vale para cuando se duerma.
function Eye.lull(seconds: number)
	deafUntil = math.max(deafUntil, Storm.now() + seconds)
	if Eye.state == "asleep" then
		Eye.noise = 0
	end
end

-- Una pesadilla: se despierta sin que nadie haya hecho ruido. Devuelve false si ya estaba despierta.
function Eye.dream(): boolean
	if Eye.state == "asleep" and Storm.ef > 0 then
		blinks, woke = 0, nil
		change("stirring", Horror.stir(Storm.heat))
		Story.meetAll("Eye")
		return true
	end
	return false
end

local sendClock = 0
function Eye.step(dt: number)
	local now = Storm.now()
	if Storm.ef == 0 then
		if Eye.state ~= "asleep" or Eye.noise > 0 then
			close(false)
		end
		closedAt, deafUntil = now, 0
		return
	end
	if Eye.state == "asleep" then
		listen(now, dt)
	elseif Eye.state == "stirring" then
		if now >= Eye.ends then
			openedAt = now
			for _, session in Sessions.all do
				session.exposure = 0
				session.eyeAt = nil
				session.inSight = true
			end
			change("open", Horror.openTime(Storm.ef, Storm.heat))
		end
	else
		watch(now, dt)
		if now >= Eye.ends then
			-- En las noches malas, a veces no se ha dormido: solo ha parpadeado.
			local most = if Horror.learned("Twice", Storm.danger) then 2 else 1
			if blinks < most and dice:NextNumber() < Horror.blinkChance(Storm.danger) then
				blinks += 1
				change("stirring", Horror.Blink)
				Net.all("blink")
			else
				close(true)
			end
		end
	end
	sendClock += dt
	if sendClock >= 0.25 then
		sendClock = 0
		Net.fastAll("noise", math.floor(Eye.noise * 100) / 100)
	end
end

function Eye.forget(player: Player)
	blame[player] = nil
end

return Eye
