--!strict
-- El pronóstico: qué clase de noche toca. Se decide al amanecer, la radio lo anuncia al atardecer.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Creatures = require(script.Parent.Creatures)

local Omens = {}
Omens.tonight = nil :: Almanac.Omen?
local recent: { string } = {}
local dice = Random.new()

-- Manda quien más noches ha vivido: así una pandilla con un veterano no se queda en la primera noche.
local function choose(): Almanac.Omen
	local seen, met = 0, {} :: { [string]: boolean }
	for _, session in Sessions.all do
		if session.data.stats.seen >= seen then
			seen, met = session.data.stats.seen, session.data.met
		end
	end
	local omen = Almanac.choose(seen, recent, met, dice:NextNumber())
	table.insert(recent, omen.id)
	if #recent > 3 then
		table.remove(recent, 1)
	end
	return omen
end

function Omens.send(player: Player)
	if Omens.tonight then
		Net.to(player, "omen", Omens.tonight.id)
	end
end

function Omens.set(omen: Almanac.Omen)
	Omens.tonight = omen
	Net.all("omen", omen.id)
end

local nextCut = 0
local cut = 0
-- El apagón: cada rato se quedan a oscuras tres parcelas seguidas, y la oscuridad va dando la vuelta a la granja.
function Omens.step()
	if not Storm.mood.blackout or Storm.ef < 1 or Storm.now() < nextCut then
		return
	end
	nextCut = Storm.now() + 20
	for i = 0, 2 do
		local index = (cut + i) % Config.MaxPlayers + 1
		local newcomer = false
		for _, session in Sessions.all do
			newcomer = newcomer or (session.yard == index and session.data.stats.seen == 0)
		end
		if not newcomer then
			Night.lightsOut(index, 18)
		end
	end
	cut += 3
	Net.all("powerCut")
end

function Omens.phase(name: string)
	if name == "Rain" then
		Storm.mood = {}
		Creatures.clear()
		Omens.set(choose())
	elseif Storm.ef > 0 then
		local omen = Omens.tonight
		if not omen then
			omen = choose()
			Omens.set(omen)
		end
		local tonight = omen :: Almanac.Omen
		if Storm.mood ~= tonight.mood then
			Storm.mood = tonight.mood
			nextCut = Storm.now() + 25
			Creatures.summon(tonight.creatures)
		end
	end
end

return Omens
