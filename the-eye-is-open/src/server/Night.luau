--!strict
-- La noche de cada jugador: velas, racha, y qué parcelas tienen luz.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local StormMath = require(Shared.StormMath)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Paper = require(script.Parent.Paper)
local Badges = require(script.Parent.Badges)

local Night = {}
local darkUntil: { [number]: number } = {}

---------------------------------------------------------------- Luz
local function mark(index: number, dark: boolean)
	local map = Workspace:FindFirstChild("Map")
	local yard = map and map:FindFirstChild("Yard" .. index, true)
	if yard then
		yard:SetAttribute("Dark", dark)
	end
end

function Night.isDark(index: number): boolean
	return darkUntil[index] ~= nil
end

function Night.lightsOut(index: number, seconds: number)
	darkUntil[index] = Storm.now() + seconds
	mark(index, true)
end

-- Dentro de cualquier parcela con luz no te pasa nada. A la casa abandonada tampoco llega nada de fuera:
-- allí manda otra regla (House).
function Night.safe(position: Vector3): boolean
	if Layout.indoors(position) then
		return true
	end
	for index = 1, Config.MaxPlayers do
		if not darkUntil[index] and Layout.inYard(index, position) then
			return true
		end
	end
	return false
end

function Night.step()
	local now = Storm.now()
	for index, ends in darkUntil do
		if now >= ends then
			darkUntil[index] = nil
			mark(index, false)
		end
	end
end

---------------------------------------------------------------- Velas y racha
function Night.maxCandles(session: Sessions.Session): number
	return Horror.Candles + (if session.passes.ExtraCandle then 1 else 0)
end

local function reset(session: Sessions.Session)
	session.candles = Night.maxCandles(session)
	session.danger = session.data.stats.danger
	session.nightPulls = 0
	session.doorUsed = false
	table.clear(session.tally)
	session.prize = nil
	session.dirty = true
end

-- Lo que comparten todos (el Ojo, los espantapájaros, los dibujos) va con el peligro medio de los presentes.
function Night.measure()
	local total, count = 0, 0
	for _, session in Sessions.all do
		total += session.danger
		count += 1
	end
	Storm.danger = if count > 0 then total / count else 1
	Storm.heat = Horror.heat(Storm.danger)
	StormMath.heat = Storm.heat
	Workspace:SetAttribute("Heat", Storm.heat)
	Workspace:SetAttribute("Danger", Storm.danger)
end

-- Algo arrancado: cuenta para la cuota de esta noche.
function Night.pulled(session: Sessions.Session)
	session.nightPulls += 1
	session.dirty = true
	local quota = Horror.quota(session.danger)
	if session.nightPulls == quota and quota > 1 and Storm.ef > 0 and session.counts then
		Sessions.toast(session, "🎣 That's enough for tonight to count. Now stay alive until 6 AM!", "good")
	end
end

-- Quien llega con la noche ya avanzada juega, pero esa noche no cuenta para la racha (ni a favor ni en contra).
function Night.join(session: Sessions.Session)
	reset(session)
	session.counts = Storm.ef <= 2
	local others = 0
	for _, other in Sessions.all do
		others += if other ~= session then 1 else 0
	end
	if others == 0 then
		Night.measure()
	end
end

-- Alguien ha sido arrastrado al tornado, por lo que sea.
function Night.taken(session: Sessions.Session, reason: string)
	Sessions.event(session, "Taken_" .. reason)
	if Storm.ef == 0 or session.candles <= 0 then
		return
	end
	if Sessions.carries(session, "Door") and not session.doorUsed then
		session.doorUsed = true
		Sessions.toast(session, "🚪 You fell out of a little door. No candle lost!", "good")
		return
	end
	session.candles -= 1
	session.dirty = true
	if not session.counts or session.data.stats.pulls < Config.SafeCatches then
		return
	end
	if session.candles == 0 and session.data.streak > 0 then
		Sessions.toast(
			session,
			string.format("Your candles went out. %d-night streak lost!", session.data.streak),
			"bad"
		)
		session.data.streak = 0
	elseif session.candles == 1 then
		Sessions.toast(session, "🕯️ One candle left tonight!", "bad")
	end
end

local function dawn()
	local paper = Paper.write() -- el mismo para todos: es el periódico del pueblo
	local letters: { { session: Sessions.Session, info: any } } = {}
	local before, total = Storm.danger, 0
	for _, session in Sessions.all do
		local data = session.data
		local info: { [string]: any } = { streak = data.streak, nights = data.stats.nights }
		if session.counts then
			data.stats.seen += 1
		end
		local quota = Horror.quota(session.danger)
		if not session.counts then
			info.result = "late"
		elseif session.candles <= 0 then
			info.result = "taken"
		elseif session.nightPulls < quota then
			info.result, info.pulls, info.quota = "hid", session.nightPulls, quota
		else
			data.stats.danger = session.danger + 1
			data.streak += 1
			data.stats.nights += 1
			data.stats.bestStreak = math.max(data.stats.bestStreak, data.streak)
			local cash = math.floor(
				Sessions.minutes(session, 1.5 + 0.25 * math.min(Horror.MaxStreak, data.streak), 80)
					* (Storm.mood.pay or 1)
					* Horror.dangerPay(session.danger)
			)
			Sessions.addCash(session, cash, "NightSurvived")
			Sessions.quest(session, "night", 1)
			info.result, info.streak, info.nights, info.cash = "survived", data.streak, data.stats.nights, cash
		end
		info.danger = data.stats.danger
		info.paper = paper
		Badges.check(session)
		total += data.stats.danger
		session.dirty = true
		table.insert(letters, { session = session, info = info })
	end
	-- ¿Aprende algo esta noche? Manda la media de los presentes, así que solo se sabe cuando están todas las cuentas.
	local after, learned = total / math.max(1, #letters), false
	for _, rule in Horror.Rules do
		learned = learned or (rule.at > before and rule.at <= after)
	end
	for _, letter in letters do
		letter.info.learned = learned
		Net.to(letter.session.player, "dawn", letter.info)
	end
end

function Night.phase(name: string)
	if name == "EF1" then
		for _, session in Sessions.all do
			reset(session)
			session.counts = true
		end
		Night.measure()
	elseif name == "Rain" then
		dawn()
	end
end

return Night
