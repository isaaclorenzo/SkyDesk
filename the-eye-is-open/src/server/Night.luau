--!strict
-- La noche de cada jugador: velas, racha, y qué parcelas tienen luz.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)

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

-- Dentro de cualquier parcela con luz no te pasa nada.
function Night.safe(position: Vector3): boolean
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
	session.nightPulls = 0
	session.dirty = true
end

-- Quien llega con la noche ya avanzada juega, pero esa noche no cuenta para la racha (ni a favor ni en contra).
function Night.join(session: Sessions.Session)
	reset(session)
	session.counts = Storm.ef <= 2
end

-- Alguien ha sido arrastrado al tornado, por lo que sea.
function Night.taken(session: Sessions.Session, reason: string)
	Sessions.event(session, "Taken_" .. reason)
	if Storm.ef == 0 or session.candles <= 0 then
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
	for _, session in Sessions.all do
		local data = session.data
		local info: { [string]: any } = { streak = data.streak, nights = data.stats.nights }
		if session.counts then
			data.stats.seen += 1
		end
		if session.candles <= 0 then
			info.result = "taken"
		elseif not session.counts then
			info.result = "late"
		elseif session.nightPulls == 0 then
			info.result = "hid"
		else
			data.streak += 1
			data.stats.nights += 1
			data.stats.bestStreak = math.max(data.stats.bestStreak, data.streak)
			local cash = math.floor(
				Sessions.minutes(session, 1.5 + 0.25 * math.min(Horror.MaxStreak, data.streak), 80)
					* (Storm.mood.pay or 1)
			)
			Sessions.addCash(session, cash, "NightSurvived")
			Sessions.quest(session, "night", 1)
			info.result, info.streak, info.nights, info.cash = "survived", data.streak, data.stats.nights, cash
		end
		session.dirty = true
		Net.to(session.player, "dawn", info)
	end
end

function Night.phase(name: string)
	if name == "EF1" then
		for _, session in Sessions.all do
			reset(session)
			session.counts = true
		end
	elseif name == "Rain" then
		dawn()
	end
end

return Night
