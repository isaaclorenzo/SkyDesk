--!strict
-- Cuando el tornado te arranca a ti. El cliente dibuja el vuelo; el servidor manda en lo que ganas o sueltas.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StormMath = require(Shared.StormMath)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Ragdoll = require(script.Parent.Ragdoll)
local Carry = require(script.Parent.Carry)
local Storm = require(script.Parent.Storm)

local Flights = {}
local LANDING = 2.4 -- segundos de caída como muñeco después de salir despedido
local GRAB_COOLDOWN = 45

-- Lo rellena Tugs: soltar la cuerda si estabas tirando.
Flights.onBegin = function(_session: Sessions.Session) end
-- Lo rellena el arranque: gastar una vela.
Flights.onTaken = function(_session: Sessions.Session, _reason: string) end
-- Lo rellena House: sacarlo de la casa antes de que el viento se lo lleve.
Flights.fromHouse = function(_session: Sessions.Session) end
-- Algo cogido al vuelo también cuenta para la noche.
Flights.onGrab = function(_session: Sessions.Session) end

function Flights.begin(session: Sessions.Session, reason: string)
	local root = Sessions.root(session)
	local character = session.player.Character
	if session.flight or not root or not character then
		return
	end
	if session.indoors then
		Flights.fromHouse(session)
	end
	Flights.onBegin(session)
	local now = Storm.now()
	session.flight = { t0 = now, grabbed = false, landed = false }
	session.training = false
	for _, item in Carry.dropAll(session) do
		Storm.giveBack(item, session.player.UserId)
		Sessions.toast(session, "The storm took it back! Hook it again, it's reserved for you", "bad")
	end
	Flights.onTaken(session, reason)
	Ragdoll.set(character, true)
	Sessions.stat(session, "flights", 1)
	local center = Storm.center()
	local a0 = math.atan2(root.Position.Z - center.Z, root.Position.X - center.X)
	Net.all("flight", session.player.UserId, now, a0, math.max(1, Storm.ef), reason, now >= session.grabReady)
end

function Flights.finish(session: Sessions.Session)
	if not session.flight then
		return
	end
	session.flight = nil
	session.flightImmune = Storm.now() + 4
	local character = session.player.Character
	if character then
		Ragdoll.set(character, false)
	end
	Net.all("landed", session.player.UserId)
end

-- calm: mientras el Ojo mira no sopla el viento, así que quedarse quieto nunca te mata.
function Flights.step(calm: boolean)
	local now = Storm.now()
	local center = Storm.center()
	local capture = StormMath.captureRadius(Storm.ef)
	for _, session in Sessions.all do
		local flight = session.flight
		if flight then
			if now - flight.t0 > StormMath.FlightSpin + LANDING then
				Flights.finish(session)
			end
		elseif Storm.ef > 0 and not calm and now > session.flightImmune and not session.indoors then
			local root = Sessions.root(session)
			if root then
				local d = root.Position - center
				if d.X * d.X + d.Z * d.Z < capture * capture and d.Y < 90 then
					Flights.begin(session, "sucked")
				end
			end
		end
	end
end

function Flights.start()
	-- Volar deja coger UNA cosa al vuelo, aunque tu cuerda no llegue tan alto.
	Net.on("grab", function(player: Player, itemId: any)
		local session = Sessions.get(player)
		local flight = session and session.flight
		local item = if type(itemId) == "number" then Storm.items[itemId] else nil
		if not session or not flight or not item or flight.grabbed then
			return
		end
		local now = Storm.now()
		local root = Sessions.root(session)
		if
			now - flight.t0 > StormMath.FlightSpin + 0.4
			or now < session.grabReady
			or not root
			or Carry.full(session)
		then
			return
		end
		if
			item.tug
			or item.boss
			or item.rescue
			or item.ground
			or (item.reserved and item.reserved ~= player.UserId and now < (item.reservedUntil or 0))
		then
			return
		end
		if (Storm.position(item) - root.Position).Magnitude > 60 then
			return
		end
		if item.weight > session.data.power * 2 then
			Sessions.toast(session, "Too heavy to grab!", "bad")
			return
		end
		flight.grabbed = true
		session.grabReady = now + GRAB_COOLDOWN
		Storm.remove(item, "caught", player.UserId)
		Carry.give(session, item)
		Flights.onGrab(session)
		Sessions.quest(session, "grab", 1)
		Storm.celebrate(session, item)
		Net.all("announce", "🤯 " .. player.DisplayName .. " stole something MID-AIR!", "info")
	end)
end

return Flights
