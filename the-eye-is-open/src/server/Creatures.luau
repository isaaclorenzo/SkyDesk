--!strict
-- Los otros dibujos: la cabra de June, el farol de Etta, el perro de Pearl, la muñeca de Sam y Miss Noon.
-- Aquí solo hay un punto invisible por criatura, con su estado; cada cliente dibuja el cuerpo y lo mueve suave.
-- Mientras el Ojo está despierto todas se quedan quietas: nunca hay dos reglas contrarias a la vez.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Items = require(Shared.Items)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local StormMath = require(Shared.StormMath)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Eye = require(script.Parent.Eye)
local Flights = require(script.Parent.Flights)
local Carry = require(script.Parent.Carry)
local Story = require(script.Parent.Story)

export type Actor = {
	id: string,
	part: BasePart,
	position: Vector3,
	state: string,
	ends: number,
	target: Sessions.Session?,
	last: Sessions.Session?,
	heat: { [Player]: number }, -- lo cerca que está cada uno de incumplir la regla
	extra: any,
}

local Creatures = {}
local actors: { Actor } = {}
Creatures.actors = actors
local dice = Random.new()
-- Cuanto peor es la noche, menos descansan entre visita y visita.
local function rest(seconds: number): number
	return seconds * (1 - 0.45 * Storm.heat)
end
local FLAT = Vector3.new(1, 0, 1)
local folder: Folder

---------------------------------------------------------------- Comunes
local function state(actor: Actor, name: string, seconds: number)
	actor.state = name
	actor.ends = Storm.now() + seconds
	actor.part:SetAttribute("State", name)
	actor.part:SetAttribute("Ends", actor.ends)
end

local function aim(actor: Actor, target: Sessions.Session?)
	actor.target = target
	actor.part:SetAttribute("Target", if target then target.player.UserId else 0)
end

local function put(actor: Actor, position: Vector3, look: Vector3?)
	local flat = position * FLAT
	local toward = if look then (look - position) * FLAT else actor.part.CFrame.LookVector * FLAT
	actor.position = flat
	actor.part.CFrame = if toward.Magnitude > 0.1 then CFrame.lookAt(flat, flat + toward) else CFrame.new(flat)
end

-- Camina hacia un punto sin pisar parcelas con luz: si hay una en medio, la rodea. Devuelve lo que falta.
local TURNS = { 0, 40, -40, 80, -80, 110, -110 }
local function walk(actor: Actor, goal: Vector3, speed: number, dt: number): number
	local way = (goal - actor.position) * FLAT
	local distance = way.Magnitude
	if distance > 0.2 then
		local stride = way.Unit * math.min(distance, speed * dt)
		for _, angle in TURNS do
			local nextAt = actor.position + CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(stride)
			if not Night.safe(nextAt + Vector3.new(0, 3, 0)) then
				put(actor, nextAt, goal)
				break
			end
		end
	end
	return distance
end

-- ¿Se le puede tocar? Los que aún están aprendiendo a jugar solo miran.
local function prey(session: Sessions.Session, now: number): BasePart?
	local root = Sessions.root(session)
	if
		not root
		or session.flight
		or now < session.flightImmune
		or session.data.stats.pulls < Config.SafeCatches
		or session.data.stats.seen < 1
	then
		return nil
	end
	return root
end
local function outside(session: Sessions.Session, now: number): BasePart?
	local root = prey(session, now)
	return if root and not Night.safe(root.Position) then root else nil
end

local function gap(actor: Actor, root: BasePart): number
	return ((root.Position - actor.position) * FLAT).Magnitude
end

local function pick(
	now: number,
	avoid: Sessions.Session?,
	test: ((Sessions.Session, BasePart) -> boolean)?
): Sessions.Session?
	local pool: { Sessions.Session } = {}
	for _, session in Sessions.all do
		local root = outside(session, now)
		if root and session ~= avoid and (not test or test(session, root)) then
			table.insert(pool, session)
		end
	end
	return if #pool > 0 then pool[dice:NextInteger(1, #pool)] else nil
end

local function take(actor: Actor, session: Sessions.Session)
	Story.meet(session, actor.id)
	Flights.begin(session, string.lower(actor.id))
end

local function slow(session: Sessions.Session?): number
	return if session and Sessions.carries(session, "Feather") then 0.8 else 1
end

local function praise(session: Sessions.Session, minutes: number, words: string)
	local cash = Sessions.minutes(session, minutes, 40)
	Sessions.addCash(session, cash, "Creature")
	Net.to(session.player, "praise", words, cash)
end

-- Persecución: corre hacia su presa hasta que la coge, se cansa o llega a una parcela con luz.
local function chase(actor: Actor, now: number, dt: number, speed: number, reach: number): boolean
	local target = actor.target
	local root = if target and Sessions.all[target.player] == target then outside(target, now) else nil
	if not target or not root or now >= actor.ends then
		return false
	end
	walk(actor, root.Position, speed * slow(target), dt)
	if gap(actor, root) < reach then
		take(actor, target)
		return false
	end
	return true
end

local function ring(radius: number): Vector3
	local angle = dice:NextNumber(0, math.pi * 2)
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

local brains: { [string]: { start: (Actor) -> (), step: (Actor, number, number) -> () } } = {}

---------------------------------------------------------------- La cabra: cuando llama, suelta la cuerda
local G = Almanac.Goat
brains.Goat = {
	start = function(actor: Actor)
		put(actor, ring(135), Vector3.zero)
		actor.extra.goal = ring(125)
		state(actor, "walk", 14)
	end,
	step = function(actor: Actor, now: number, dt: number)
		if actor.state == "home" then
			walk(actor, actor.position.Magnitude > 1 and actor.position.Unit * 145 or ring(145), 20, dt)
			if now >= actor.ends then
				state(actor, "walk", rest(12))
			end
		elseif actor.state == "walk" then
			if walk(actor, actor.extra.goal, 9, dt) < 3 or now >= (actor.extra.stroll or 0) then
				-- Ronda a la gente, a distancia: tiene que poder llegar si alguien contesta.
				actor.extra.stroll = now + 7
				local friend = pick(now)
				local root = friend and Sessions.root(friend)
				actor.extra.goal = if root
					then root.Position * FLAT + ring(dice:NextNumber(40, 60))
					else ring(dice:NextNumber(95, 140))
			end
			if now >= actor.ends then
				-- Llama a alguien por su nombre, mejor si está tirando.
				local called = pick(now, nil, function(session)
					return (Eye.isPulling(session))
				end) or pick(now)
				if not called then
					state(actor, "walk", 6)
					return
				end
				aim(actor, called)
				table.clear(actor.heat)
				table.clear(actor.extra.held)
				state(actor, "warn", G.Warn)
				Story.meetAll("Goat")
				Net.all("goat", called.player.DisplayName)
			end
		elseif actor.state == "warn" then
			if now >= actor.ends then
				state(actor, "listen", G.Listen)
			end
		elseif actor.state == "listen" then
			for player, session in Sessions.all do
				if session.tug and outside(session, now) then
					if Eye.isPulling(session) then
						actor.heat[player] = (actor.heat[player] or 0) + dt
						if actor.heat[player] >= G.Patience then
							aim(actor, session)
							state(actor, "chase", G.Chase)
							local root = Sessions.root(session)
							-- Desde lejos corre más: contestar nunca sale gratis, pero da tiempo a llegar a casa.
							actor.extra.speed = math.max(G.Speed, if root then gap(actor, root) / 4.2 else 0)
							Net.to(player, "hunted", "Goat")
							return
						end
					else
						actor.extra.held[player] = true
					end
				end
			end
			if now >= actor.ends then
				for player in actor.extra.held do
					local session = Sessions.get(player)
					if session then
						praise(session, 0.5, "GOOD MANNERS")
					end
				end
				aim(actor, nil)
				state(actor, "walk", rest(G.Every))
			end
		elseif not chase(actor, now, dt, actor.extra.speed or G.Speed, G.Reach) then
			aim(actor, nil)
			actor.extra.goal = ring(130)
			state(actor, "walk", rest(G.Every))
		end
	end,
}

---------------------------------------------------------------- El farol: el regalo, solo a oscuras
local L = Almanac.Lantern
-- Un regalo que alguien del servidor pueda cargar, y mejor que lo normal.
local function gift(power: number): any
	local best = Items.List[1]
	for _, def in Items.List do
		if def.weight <= power * 1.8 and dice:NextNumber() < 0.75 then
			best = def
		end
	end
	return { k = best.id, v = if dice:NextNumber() < 0.45 then "Golden" else Storm.rollVariant(), s = 1 }
end
local function lure(actor: Actor)
	local someone = pick(Storm.now())
	local spot = ring(dice:NextNumber(80, 130))
	for _ = 1, 8 do
		if (spot - Storm.center()).Magnitude > 60 then
			break
		end
		spot = ring(dice:NextNumber(80, 130))
	end
	local item = gift(if someone then someone.data.power else 30)
	actor.extra.item = item
	actor.part:SetAttribute("K", item.k)
	actor.part:SetAttribute("V", item.v or "")
	put(actor, spot, Vector3.zero)
	table.clear(actor.heat)
	state(actor, "lit", L.Lit)
end
brains.Lantern = {
	start = lure,
	step = function(actor: Actor, now: number, dt: number)
		for _, session in Sessions.all do
			local root = Sessions.root(session)
			if root and gap(actor, root) < 60 then
				Story.meet(session, "Lantern")
			end
		end
		if actor.state == "gone" then
			if now >= actor.ends then
				lure(actor)
			end
		elseif actor.state == "out" then
			for _, session in Sessions.all do
				local root = Sessions.root(session)
				if
					root
					and actor.extra.item
					and not session.flight
					and not session.tug
					and gap(actor, root) < L.Take
					and not Carry.full(session)
				then
					local extra: any = actor.extra
					local item = extra.item
					extra.item = nil
					Carry.give(session, item)
					Storm.celebrate(session, item)
					Night.pulled(session)
					session.flightImmune = math.max(session.flightImmune, now + 3)
					Net.to(session.player, "praise", "THANK YOU, ETTA", 0)
					state(actor, "gone", rest(L.Move))
					return
				end
			end
			if now >= actor.ends then
				state(actor, "lit", L.Lit + dice:NextNumber(-1.5, 2.5))
			end
		else
			-- Encendido (o a punto de apagarse): quien esté cerca se va.
			for player, session in Sessions.all do
				local root = prey(session, now)
				if root and gap(actor, root) < L.Danger then
					actor.heat[player] = (actor.heat[player] or 0) + dt
					if actor.heat[player] >= L.Patience then
						actor.heat[player] = nil
						take(actor, session)
					end
				else
					actor.heat[player] = nil
				end
			end
			if now >= actor.ends then
				if actor.state == "lit" then
					state(actor, "flicker", L.Flicker)
				else
					state(actor, "out", L.Out)
				end
			end
		end
	end,
}

---------------------------------------------------------------- El perro: no lo mires
local D = Almanac.Dog
local function staring(
	session: Sessions.Session,
	actor: Actor,
	now: number,
	rule: { Sight: number, Cone: number }
): boolean
	local look = session.look
	if not look or now - look.t > 1 then
		return false
	end
	local to = actor.position + Vector3.new(0, 4, 0) - look.eye
	return to.Magnitude < rule.Sight and to:Dot(look.dir) / math.max(0.01, to.Magnitude) > rule.Cone
end
brains.Dog = {
	start = function(actor: Actor)
		put(actor, ring(140), Vector3.zero)
		state(actor, "walk", 0)
	end,
	step = function(actor: Actor, now: number, dt: number)
		if actor.state == "chase" then
			if not chase(actor, now, dt, D.Speed, D.Reach) then
				aim(actor, nil)
				table.clear(actor.heat)
				actor.extra.goal = nil
				state(actor, "home", 9)
			end
			return
		elseif actor.state == "home" then
			walk(actor, actor.position.Magnitude > 1 and actor.position.Unit * 145 or ring(145), 20, dt)
			if now >= actor.ends then
				state(actor, "walk", 0)
			end
			return
		end
		-- Se sienta entre alguien y el tornado: justo donde quieres mirar.
		if actor.state == "sit" then
			if now >= actor.ends then
				actor.extra.goal = nil
				state(actor, "walk", 0)
			end
		else
			-- Cada dos segundos mira dónde está ahora su amigo y corrige el rumbo.
			if not actor.extra.goal or now >= (actor.extra.stroll or 0) then
				actor.extra.stroll = now + 2
				local same = actor.last
				local friend = if actor.extra.goal
						and same
						and outside(same, now)
					then same
					else pick(now, actor.last) or pick(now)
				local root = friend and Sessions.root(friend)
				if not friend or not root then
					return
				end
				actor.last = friend
				local way = (Storm.center() - root.Position) * FLAT
				local ahead = if way.Magnitude > 1 then way.Unit else Vector3.xAxis
				local side = Vector3.new(-ahead.Z, 0, ahead.X) * 7
				-- Ni encima del jugador ni dentro del embudo.
				local room = way.Magnitude - StormMath.captureRadius(Storm.ef)
				actor.extra.goal = root.Position * FLAT + ahead * math.clamp(room * 0.6, 14, 30) + side
			end
			if walk(actor, actor.extra.goal, D.Walk, dt) < 2 then
				local friend = actor.last
				local root = friend and Sessions.root(friend)
				if root then
					put(actor, actor.position, root.Position)
				end
				state(actor, "sit", D.Sit)
			end
		end
		local worst = 0
		for player, session in Sessions.all do
			local root = Sessions.root(session)
			if root and gap(actor, root) < 70 then
				Story.meet(session, "Dog")
			end
			if root and outside(session, now) and staring(session, actor, now, D) then
				actor.heat[player] = (actor.heat[player] or 0) + dt
			else
				actor.heat[player] = math.max(0, (actor.heat[player] or 0) - dt * 1.5)
			end
			local heat = actor.heat[player] / D.Patience
			worst = math.max(worst, heat)
			if heat >= 1 then
				aim(actor, session)
				state(actor, "chase", D.Chase)
				Net.to(player, "hunted", "Dog")
				return
			end
		end
		-- Lo molesto que está, para que se vea y se oiga antes de que salte.
		local mood = math.floor(worst * 10) / 10
		if actor.extra.mood ~= mood then
			actor.extra.mood = mood
			actor.part:SetAttribute("Mood", mood)
		end
	end,
}

---------------------------------------------------------------- La muñeca: pásala
local P = Almanac.Doll
local function hold(actor: Actor, session: Sessions.Session, ends: number)
	actor.last = actor.target
	aim(actor, session)
	actor.extra.passedAt = Storm.now()
	actor.state = "held"
	actor.ends = ends
	actor.part:SetAttribute("State", "held")
	actor.part:SetAttribute("Ends", ends)
	Story.meet(session, "Doll")
	Net.to(session.player, "doll", true)
	Net.all("announce", "🪆 " .. session.player.DisplayName .. " has the doll!", "bad")
end
local function drop(actor: Actor, seconds: number)
	if actor.target then
		Net.to(actor.target.player, "doll", false)
	end
	aim(actor, nil)
	state(actor, "gone", seconds)
end
brains.Doll = {
	start = function(actor: Actor)
		state(actor, "gone", 12)
	end,
	step = function(actor: Actor, now: number, _dt: number)
		if actor.state == "gone" then
			if now >= actor.ends then
				local someone = pick(now, actor.last) or pick(now)
				if someone then
					hold(actor, someone, now + P.Hold)
				else
					state(actor, "gone", 3)
				end
			end
			return
		end
		local holder = actor.target
		local root = holder and Sessions.root(holder)
		if not holder or Sessions.all[holder.player] ~= holder or not root then
			drop(actor, 6)
			return
		end
		put(actor, root.Position)
		if holder.flight then
			-- El tornado se la ha llevado con él: ya ha pagado.
			drop(actor, rest(P.Rest))
			return
		end
		if ((root.Position - Layout.Well) * FLAT).Magnitude < P.Well then
			praise(holder, 1.5, "SHE LIKES THE WELL")
			Net.all("announce", "🪣 " .. holder.player.DisplayName .. " gave the doll to the well", "good")
			drop(actor, rest(P.Rest))
			return
		end
		if now - actor.extra.passedAt > 1 then
			for _, session in Sessions.all do
				local other = prey(session, now)
				if
					other
					and session ~= holder
					and gap(actor, other) < P.Touch
					and (session ~= actor.last or now - actor.extra.passedAt > P.Back)
				then
					Net.to(holder.player, "doll", false)
					praise(holder, 0.4, "NOT YOUR PROBLEM ANYMORE")
					hold(actor, session, actor.ends)
					return
				end
			end
		end
		if now >= actor.ends then
			drop(actor, rest(P.Rest))
			take(actor, holder)
		end
	end,
}

---------------------------------------------------------------- Miss Noon: contesta
local N = Almanac.Noon
local asked = 0
local function lesson(session: Sessions.Session): Almanac.Question
	asked += 1
	local answers: { string }
	local text: string
	local kind = asked % 4
	if kind == 1 then
		-- Ortografía: enseña a leer nombres, que es lo que salva de los impostores.
		-- (algún nombre, como "Tornado Jr.", solo se puede escribir mal de una manera: ese no sirve)
		local first = dice:NextInteger(1, #Items.List)
		local seed = dice:NextInteger(1, 3000) * 3
		text = "Which one is spelled right?"
		answers = {}
		for i = 0, #Items.List - 1 do
			local name = Items.List[(first + i - 1) % #Items.List + 1].name
			answers = { name }
			for style = 0, 2 do
				local wrong = Horror.wrongName(name, seed + style)
				if #answers < 3 and not table.find(answers, wrong) then
					table.insert(answers, wrong)
				end
			end
			if #answers == 3 then
				break
			end
		end
	elseif kind == 2 then
		text = "How many candles do you have left?"
		local left = session.candles
		answers = { tostring(left), tostring(left + 1), tostring(if left > 0 then left - 1 else 5) }
	else
		-- Solo pregunta lo que ya has podido aprender: criaturas que conoces y páginas que has leído.
		local fair = {}
		for _, row in Almanac.Lessons do
			local needs: any = row[5]
			if
				needs == nil
				or (type(needs) == "number" and Almanac.read(session.data.story) >= needs)
				or session.data.met[needs]
			then
				table.insert(fair, row)
			end
		end
		local row = fair[dice:NextInteger(1, #fair)]
		text = row[1]
		answers = { row[2], row[3], row[4] }
	end
	local right = answers[1]
	for i = #answers, 2, -1 do
		local j = dice:NextInteger(1, i)
		answers[i], answers[j] = answers[j], answers[i]
	end
	return { text = text, answers = answers, right = table.find(answers, right) or 1 }
end

local function dismiss(actor: Actor, correct: boolean)
	local pupil = actor.target
	if pupil then
		Net.to(pupil.player, "question", nil)
		if correct then
			praise(pupil, 2, "GOLD STAR ⭐")
			pupil.flightImmune = math.max(pupil.flightImmune, Storm.now() + 4)
		else
			pupil.flightImmune = 0
			take(actor, pupil)
		end
	end
	actor.last = pupil
	actor.extra.question = nil
	aim(actor, nil)
	state(actor, "gone", rest(N.Every))
end
brains.Noon = {
	start = function(actor: Actor)
		state(actor, "gone", 16)
	end,
	step = function(actor: Actor, now: number, _dt: number)
		if actor.state == "gone" then
			if now < actor.ends then
				return
			end
			-- No interrumpe a quien está tirando ni a quien huye de algo.
			local pupil = pick(now, actor.last, function(session)
				return session.tug == nil
			end) or pick(now, nil, function(session)
				return session.tug == nil
			end)
			local root = pupil and Sessions.root(pupil)
			if not pupil or not root then
				state(actor, "gone", 2)
				return
			end
			local look = root.CFrame.LookVector * FLAT
			local ahead = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
			put(actor, root.Position + ahead * N.Gap, root.Position)
			aim(actor, pupil)
			Story.meet(pupil, "Noon")
			local question = lesson(pupil)
			actor.extra.question = question
			state(actor, "asking", N.Answer)
			-- Mientras contestas, nada más puede llevarte: solo hay que pensar en una cosa.
			pupil.flightImmune = math.max(pupil.flightImmune, actor.ends + 0.5)
			Net.to(pupil.player, "question", question.text, question.answers, actor.ends)
			return
		end
		local pupil = actor.target
		local root = pupil and Sessions.root(pupil)
		if not pupil or Sessions.all[pupil.player] ~= pupil or not root or pupil.flight then
			if pupil then
				Net.to(pupil.player, "question", nil)
			end
			aim(actor, nil)
			state(actor, "gone", rest(N.Every))
		elseif now >= actor.ends or gap(actor, root) > N.Leave then
			dismiss(actor, false)
		end
	end,
}

---------------------------------------------------------------- El de más: se pone la cara de un amigo
local X = Almanac.Extra
local function dressUp(actor: Actor, now: number)
	local victim = pick(now, actor.last) or pick(now)
	local root = victim and Sessions.root(victim)
	if not victim or not root then
		state(actor, "gone", 3)
		return
	end
	-- Se viste de cualquier otro. Si juegas solo, de ti.
	local others: { Sessions.Session } = {}
	for _, session in Sessions.all do
		if session ~= victim and Sessions.root(session) then
			table.insert(others, session)
		end
	end
	local wears = if #others > 0 then others[dice:NextInteger(1, #others)] else victim
	-- Sale a tu espalda, ni dentro de una parcela con luz ni del embudo.
	local look = victim.look
	local back = if look then -look.dir * FLAT else ring(1)
	back = if back.Magnitude > 0.1 then back.Unit else Vector3.xAxis
	local spot: Vector3? = nil
	for _, angle in { 0, 35, -35, 70, -70, 110, -110, 150, -150 } do
		local at = root.Position * FLAT + CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(back) * X.Near
		if
			not Night.safe(at + Vector3.new(0, 3, 0))
			and at.Magnitude < 150
			and ((at - Storm.center()) * FLAT).Magnitude > StormMath.captureRadius(Storm.ef) + 8
		then
			spot = at
			break
		end
	end
	if not spot then
		state(actor, "gone", 3)
		return
	end
	actor.last = victim
	table.clear(actor.heat)
	actor.extra.mood = 0
	actor.part:SetAttribute("Mood", 0)
	actor.part:SetAttribute("Wears", wears.player.UserId)
	actor.part:SetAttribute("Seed", dice:NextInteger(1, 3000))
	put(actor, spot, root.Position)
	aim(actor, victim)
	state(actor, "walk", X.Stay)
end
brains.Extra = {
	start = function(actor: Actor)
		state(actor, "gone", X.First)
	end,
	step = function(actor: Actor, now: number, dt: number)
		if actor.state ~= "walk" then
			if now >= actor.ends then
				if actor.state == "caught" then
					state(actor, "gone", rest(X.Every))
				else
					dressUp(actor, now)
				end
			end
			return
		end
		local target = actor.target
		local root = if target and Sessions.all[target.player] == target then outside(target, now) else nil
		if not target or not root or now >= actor.ends then
			-- Has llegado a casa, o se ha cansado: ya no hay nadie donde lo había.
			aim(actor, nil)
			state(actor, "gone", rest(X.Every))
			return
		end
		local worst, watched = 0, false
		for player, session in Sessions.all do
			local other = Sessions.root(session)
			if other and not session.indoors and gap(actor, other) < X.Meet then
				Story.meet(session, "Extra")
			end
			if other and not session.flight and not session.indoors and staring(session, actor, now, X) then
				watched = true
				actor.heat[player] = (actor.heat[player] or 0) + dt
			end
			worst = math.max(worst, (actor.heat[player] or 0) / X.Patience)
		end
		if worst >= 1 then
			for player, seconds in actor.heat do
				local session = Sessions.get(player)
				if session and seconds > 0.6 then
					praise(session, 1.2, "NOT ONE OF US")
				end
			end
			aim(actor, nil)
			state(actor, "caught", 1.4)
			return
		end
		local mood = math.floor(worst * 10) / 10
		if actor.extra.mood ~= mood then
			actor.extra.mood = mood
			actor.part:SetAttribute("Mood", mood)
		end
		if not watched then
			walk(actor, root.Position, X.Walk * (1 + 0.35 * Storm.heat) * slow(target), dt)
			if gap(actor, root) < X.Reach then
				aim(actor, nil)
				state(actor, "gone", rest(X.Every))
				take(actor, target)
			end
		end
	end,
}

---------------------------------------------------------------- Entrada y salida
function Creatures.has(id: string): boolean
	for _, actor in actors do
		if actor.id == id then
			return true
		end
	end
	return false
end

function Creatures.add(ids: { string })
	for _, id in ids do
		local part = Instance.new("Part")
		part.Name = id
		part.Size = Vector3.one
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		local actor: Actor = {
			id = id,
			part = part,
			position = Vector3.zero,
			state = "gone",
			ends = 0,
			target = nil,
			last = nil,
			heat = {},
			extra = { held = {}, passedAt = 0 },
		}
		brains[id].start(actor)
		part.Parent = folder
		table.insert(actors, actor)
	end
end

function Creatures.summon(ids: { string })
	Creatures.clear()
	Creatures.add(ids)
end

function Creatures.clear()
	for _, actor in actors do
		if actor.target and actor.id == "Doll" then
			Net.to(actor.target.player, "doll", false)
		elseif actor.target and actor.id == "Noon" then
			Net.to(actor.target.player, "question", nil)
		end
		actor.part:Destroy()
	end
	table.clear(actors)
end

-- La campana del granero: todas a casa un rato.
function Creatures.banish(seconds: number)
	for _, actor in actors do
		if actor.id == "Doll" then
			drop(actor, seconds)
		elseif actor.id == "Noon" then
			if actor.target then
				Net.to(actor.target.player, "question", nil)
				actor.target.flightImmune = Storm.now() + 2
			end
			aim(actor, nil)
			state(actor, "gone", seconds)
		elseif actor.id == "Lantern" or actor.id == "Extra" then
			aim(actor, nil)
			state(actor, "gone", seconds)
		else
			aim(actor, nil)
			table.clear(actor.heat)
			actor.extra.goal = ring(145)
			put(actor, ring(145), Vector3.zero)
			state(actor, "home", seconds)
		end
	end
end

local hushed = false
function Creatures.step(dt: number)
	if Storm.ef == 0 then
		return
	end
	local now = Storm.now()
	-- De The Hollow se esconden hasta los otros dibujos. Al irse, tardan seis segundos en volver a salir.
	local big = Storm.bigOne ~= nil
	if big and not hushed then
		Creatures.banish(6)
	end
	hushed = big
	if big then
		for _, actor in actors do
			actor.ends += dt
			actor.part:SetAttribute("Ends", actor.ends)
		end
		return
	end
	for _, actor in actors do
		if Eye.state ~= "asleep" and actor.state ~= "asking" then
			-- El reloj de todas se para con el Ojo.
			actor.ends += dt
			actor.part:SetAttribute("Ends", actor.ends)
		else
			brains[actor.id].step(actor, now, dt)
		end
	end
end

function Creatures.forget(player: Player)
	for _, actor in actors do
		actor.heat[player] = nil
		if actor.extra.held then
			actor.extra.held[player] = nil
		end
		if actor.last and actor.last.player == player then
			actor.last = nil
		end
	end
end

function Creatures.start()
	folder = Instance.new("Folder")
	folder.Name = "Creatures"
	folder.Parent = Workspace
	Net.on("answer", function(player: Player, choice: any)
		for _, actor in actors do
			if actor.id == "Noon" and actor.state == "asking" and actor.target and actor.target.player == player then
				local question = actor.extra.question
				if question and type(choice) == "number" then
					dismiss(actor, choice == question.right)
				end
				return
			end
		end
	end)
end

return Creatures
