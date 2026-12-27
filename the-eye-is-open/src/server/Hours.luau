--!strict
-- La una de la madrugada: una sorpresa distinta cada noche, que dura menos de medio minuto.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Items)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local Nights = require(Shared.Nights)
local Storms = require(Shared.Storms)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Eye = require(script.Parent.Eye)
local Scarecrows = require(script.Parent.Scarecrows)
local Creatures = require(script.Parent.Creatures)

local Hours = {}
type Active = { hour: Nights.Hour, ends: number, dreams: { number } }
Hours.active = nil :: Active?
Hours.tonight = nil :: string? -- lo rellena Omens
local doneCycle = -1
local dice = Random.new()

-- Lo más ligero del tema de esta noche: que lo pueda recoger cualquiera.
local function light(): string
	local best: Items.ItemDef = Items.ById.Duck
	local haul = Storm.haul
	for _, id in if haul then haul.items else {} do
		local def = Items.ById[id]
		if def.band == 1 then
			best = def
		end
	end
	return best.id
end

local starts: { [string]: (number) -> () } = {
	Quiet = function(length)
		Eye.lull(length)
	end,
	Shower = function()
		local kind = light()
		for _ = 1, 12 + 2 * Sessions.countPlayers() do
			Storm.drop({ k = kind, v = Storm.rollVariant(), s = Storm.rollSize() })
		end
	end,
	Gold = function(length)
		Storm.goldUntil = math.max(Storm.goldUntil, Storm.now() + length)
		for band = 1, 4 do
			Storm.spawn({ k = Storm.rollKind(band).id, v = "Golden", s = 1, band = band, rescue = nil })
		end
	end,
	Nightmare = function() end, -- se abre dos veces: ver Hours.step
	RollCall = function() end,
	Thunder = function(length)
		Storm.thunderUntil = Storm.now() + length
	end,
	Bell = function(length)
		Creatures.banish(length)
		Scarecrows.banish(length)
	end,
	Toys = function()
		for i = 1, 6 do
			local kind = Storm.rollKind(1 + i % 2).id
			local fake = if i <= 3 then dice:NextInteger(1, 9999) else nil
			Storm.spawn({ k = kind, v = "Golden", s = 1, band = 1, rescue = nil, mimic = fake })
		end
	end,
}

local function finish(active: Active)
	if active.hour.id == "RollCall" then
		local here: { Sessions.Session } = {}
		for _, session in Sessions.all do
			local root = Sessions.root(session)
			if root and not session.flight then
				local away = (root.Position - Layout.Well) * Vector3.new(1, 0, 1)
				if away.Magnitude < 26 then
					table.insert(here, session)
				end
			end
		end
		for _, session in here do
			local cash = Sessions.minutes(session, 0.8 + 0.6 * (#here - 1), 60)
			Sessions.addCash(session, cash, "RollCall")
			Net.to(session.player, "praise", if #here > 1 then #here .. " PRESENT!" else "PRESENT!", cash)
		end
	end
end

function Hours.begin(id: string)
	local hour = Nights.HourById[id]
	local now = Storm.now()
	Hours.active = { hour = hour, ends = now + Nights.HourLength, dreams = { now + 5, now + 17 } }
	starts[id](Nights.HourLength)
	Net.all("hour", id, now + Nights.HourLength)
end

function Hours.step()
	local now = Storm.now()
	local active = Hours.active
	if active then
		-- Los cinco segundos de antes son para leer el aviso.
		if active.hour.id == "Nightmare" and active.dreams[1] and now >= active.dreams[1] and Eye.dream() then
			table.remove(active.dreams, 1)
		end
		if now >= active.ends or Storm.ef == 0 then
			Hours.active = nil
			finish(active)
		end
		return
	end
	local cycle, t = Storms.cycleAt(now)
	if Hours.tonight and Storm.ef > 0 and doneCycle ~= cycle and t >= Nights.HourAt then
		doneCycle = cycle
		if t < Nights.HourAt + 10 then
			Hours.begin(Hours.tonight)
		end
	end
end

function Hours.send(player: Player)
	local active = Hours.active
	if active then
		Net.to(player, "hour", active.hour.id, active.ends)
	end
end

return Hours
