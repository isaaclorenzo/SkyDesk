--!strict
-- La una de la madrugada: una sorpresa distinta cada noche, que dura menos de medio minuto.
local Workspace = game:GetService("Workspace")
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
type Active = {
	hour: Nights.Hour,
	ends: number,
	dreams: { number },
	stars: { [number]: Vector3 }, -- las que quedan por coger
	hops: { [Player]: number }, -- casillas pisadas de la rayuela
}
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

-- El suelo suelta a todo el mundo: menos peso y saltos enormes.
local WEIGHT, LEAP = Workspace.Gravity, 7.2
local function float(on: boolean)
	Workspace.Gravity = if on then Nights.Float.Gravity else WEIGHT
	for _, session in Sessions.all do
		local character = session.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.UseJumpPower = false
			humanoid.JumpHeight = if on then Nights.Float.Jump else LEAP
		end
	end
end

local starts: { [string]: (number) -> () } = {
	Float = function()
		local active = Hours.active :: Active
		for i = 1, 8 + 2 * Sessions.countPlayers() do
			local a, r = dice:NextNumber(0, 2 * math.pi), dice:NextNumber(85, 150)
			active.stars[i] = Vector3.new(math.sin(a) * r, dice:NextNumber(13, 24), math.cos(a) * r)
		end
		float(true)
	end,
	Hopscotch = function() end, -- la rayuela ya está pintada: ver Hours.step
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

local FLAT = Vector3.new(1, 0, 1)
local function grab(active: Active)
	for _, session in Sessions.all do
		local root = Sessions.root(session)
		if not root or session.flight or session.indoors then
			continue
		end
		for i, star in active.stars do
			if (root.Position - star).Magnitude < 7 then
				active.stars[i] = nil
				local cash = Sessions.minutes(session, 0.6, 45)
				Sessions.addCash(session, cash, "Star")
				Net.to(session.player, "praise", "STAR!", cash)
				Net.all("star", i)
			end
		end
	end
end
local function hop(active: Active)
	for player, session in Sessions.all do
		local root = Sessions.root(session)
		local done = active.hops[player] or 0
		local cell = Layout.Hopscotch[done + 1]
		if not root or not cell or session.flight then
			continue
		end
		if ((root.Position - cell.Position) * FLAT).Magnitude < 3 then
			active.hops[player] = done + 1
			Net.to(player, "hopped", done + 1)
			if done + 1 == #Layout.Hopscotch then
				local cash = Sessions.minutes(session, 3, 200)
				Sessions.addCash(session, cash, "Hopscotch")
				Net.to(player, "praise", "EIGHT!", cash)
			end
		end
	end
end

local function finish(active: Active)
	if active.hour.id == "Float" then
		float(false)
	end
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

-- Las estrellas que quedan, en una lista sin huecos: una tabla con huecos no viaja entera por la red.
local function list(active: Active): { { i: number, at: Vector3 } }
	local out = {}
	for i, at in active.stars do
		table.insert(out, { i = i, at = at })
	end
	return out
end

function Hours.begin(id: string)
	local hour = Nights.HourById[id]
	local now = Storm.now()
	local active: Active =
		{ hour = hour, ends = now + Nights.HourLength, dreams = { now + 5, now + 17 }, stars = {}, hops = {} }
	Hours.active = active
	starts[id](Nights.HourLength)
	Net.all("hour", id, now + Nights.HourLength, list(active))
end

function Hours.step()
	local now = Storm.now()
	local active = Hours.active
	if active then
		-- Los cinco segundos de antes son para leer el aviso.
		if active.hour.id == "Nightmare" and active.dreams[1] and now >= active.dreams[1] and Eye.dream() then
			table.remove(active.dreams, 1)
		elseif active.hour.id == "Float" then
			grab(active)
		elseif active.hour.id == "Hopscotch" then
			hop(active)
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
		Net.to(player, "hour", active.hour.id, active.ends, list(active))
	end
end

return Hours
