--!strict
-- Insignias de Roblox. Mientras su número en Config.Badges sea 0, no pasa nada: el juego funciona igual sin ellas.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Sessions = require(script.Parent.Sessions)

local Badges = {}
-- Una vez por visita y por insignia: si ya la tiene, Roblox contesta que no y no hay que insistir cada mañana.
local asked: { [Player]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function Badges.award(session: Sessions.Session, name: string)
	local id = (Config.Badges :: { [string]: number })[name]
	local flag = "badge" .. name
	if not id or id == 0 or session.data.flags[flag] then
		return
	end
	local player = session.player
	local mine = asked[player] or {}
	if mine[name] then
		return
	end
	asked[player], mine[name] = mine, true
	task.spawn(function()
		local ok, given = pcall(function()
			return game:GetService("BadgeService"):AwardBadgeAsync(player.UserId, id)
		end)
		-- Si falla la red, no se apunta: ya se intentará la próxima vez que entre.
		if ok and given then
			session.data.flags[flag] = true
		end
	end)
end

-- Todo lo que se puede deducir de la partida guardada. Se mira al amanecer y al entrar.
function Badges.check(session: Sessions.Session)
	local data = session.data
	local stats = data.stats
	for name, earned in
		{
			FirstPull = stats.pulls >= 1,
			FirstNight = stats.nights >= 1,
			WeekOfNights = stats.bestStreak >= 7,
			DangerTen = stats.danger >= 10,
			KnowsYourName = stats.danger >= 30,
			Hollow = stats.bigones >= 1,
			EightDrawings = Sessions.sheets(data) >= 8,
			LastPage = data.story.edition > 1,
			RoseIsHome = data.story.edition > 2,
			EverybodyIsHome = data.story.edition > 3,
		} :: { [string]: boolean }
	do
		if earned then
			Badges.award(session, name)
		end
	end
end

return Badges
