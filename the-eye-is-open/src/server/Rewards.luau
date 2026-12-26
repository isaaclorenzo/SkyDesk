--!strict
-- Motivos para volver: diario, regalos por jugar, misiones, códigos, grupo, amigos e invitaciones.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Quests = require(Shared.Quests)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Yards = require(script.Parent.Yards)

local Rewards = {}

local function pay(session: Sessions.Session, minutes: number, floor: number, label: string): number
	local cash = Sessions.minutes(session, minutes, floor)
	Sessions.addCash(session, cash, label)
	Sessions.toast(session, label .. ": +" .. Format.cash(cash), "cash")
	return cash
end

-- Cambia de día: renueva misiones y regalos.
function Rewards.refreshDay(session: Sessions.Session)
	local today = Quests.day(os.time())
	local data = session.data
	if data.quests.day ~= today then
		data.quests = { day = today, progress = { 0, 0, 0 }, claimed = { false, false, false } }
		session.dirty = true
	end
	if data.gifts.day ~= today then
		data.gifts = { day = today, seconds = 0, claimed = 0 }
		session.dirty = true
	end
end

local claims = {} :: { [string]: (Sessions.Session, any) -> () }

function claims.daily(session)
	local data = session.data
	local today = Quests.day(os.time())
	if data.daily.day == today then
		return
	end
	local reward = Quests.Daily[data.daily.count % #Quests.Daily + 1]
	if reward.item and #session.data.items >= session.data.slots then
		Sessions.toast(session, "Free a slot in your yard to claim today's item!", "bad")
		return
	end
	data.daily.day = today
	data.daily.count += 1
	pay(session, reward.minutes, reward.floor, "Daily reward")
	if reward.item then
		Yards.add(session, reward.item)
		Sessions.discover(session, reward.item)
		Net.to(
			session.player,
			"caught",
			{ k = reward.item.k, v = reward.item.v, s = reward.item.s, isNew = true, income = 0, gift = true }
		)
	end
end

function claims.gift(session)
	local gifts = session.data.gifts
	local gift = Quests.Gifts[gifts.claimed + 1]
	if gift and gifts.seconds >= gift.at * 60 then
		gifts.claimed += 1
		pay(session, gift.minutes, gift.floor, "Free gift")
	end
end

function claims.quest(session, index)
	local quests = session.data.quests
	local quest = if type(index) == "number" then Quests.forDay(quests.day)[index] else nil
	if quest and quests.progress[index] >= quest.goal and not quests.claimed[index] then
		quests.claimed[index] = true
		pay(session, quest.minutes, quest.minutes * 25, "Quest")
		Sessions.addPower(session, session.data.power * 0.05 + 1)
	end
end

function claims.code(session, text)
	if type(text) ~= "string" or #text > 30 then
		return
	end
	local id = string.upper((string.gsub(text, "%s", "")))
	local code = (Config.Codes :: { [string]: any })[id]
	if not code then
		Sessions.toast(session, "That code doesn't exist", "bad")
	elseif session.data.codes[id] then
		Sessions.toast(session, "You already used that code", "bad")
	else
		session.data.codes[id] = true
		pay(session, code.minutes, code.floor, "Code " .. id)
	end
end

function claims.group(session)
	if Config.GroupId == 0 or session.data.flags.group then
		return
	end
	local ok, member = pcall(function()
		return session.player:IsInGroupAsync(Config.GroupId)
	end)
	if ok and member and not session.data.flags.group then
		session.data.flags.group = true
		pay(session, 20, 1000, "Group reward")
	else
		Sessions.toast(session, "Join the group first, then come back!", "bad")
	end
end

-- Amigos en el servidor: +10% de dinero cada uno.
local function recountFriends()
	for player, session in Sessions.all do
		local count = 0
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local ok, friends = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				if ok and friends then
					count += 1
				end
			end
		end
		if session.friends ~= count then
			if count > session.friends then
				Sessions.toast(
					session,
					string.format(
						"Friend boost! +%d%% cash",
						math.floor(math.min(Config.MaxFriendBonus, count * Config.FriendBonus) * 100 + 0.5)
					),
					"good"
				)
			end
			session.friends = count
			session.dirty = true
		end
	end
end

local recountQueued = false
function Rewards.queueFriends()
	if recountQueued then
		return
	end
	recountQueued = true
	task.delay(2, function()
		recountQueued = false
		recountFriends()
	end)
end

-- Quien llega por una invitación y quien invita reciben premio (una vez por invitado).
function Rewards.referral(session: Sessions.Session)
	local ok, joinData = pcall(function()
		return session.player:GetJoinData()
	end)
	local inviterId = ok and joinData and (joinData :: any).ReferredByPlayerId
	if
		not inviterId
		or inviterId == 0
		or inviterId == session.player.UserId
		or session.data.flags.referred
		or session.data.stats.pulls > 0
	then
		return
	end
	session.data.flags.referred = true
	pay(session, 10, 500, "Invited by a friend")
	local inviter = Players:GetPlayerByUserId(inviterId)
	local other = inviter and Sessions.get(inviter)
	if other then
		pay(other, 20, 1000, "Your friend joined")
	end
end

function Rewards.offline(session: Sessions.Session)
	local data = session.data
	if data.lastSeen <= 0 then
		return
	end
	local away = math.clamp(os.time() - data.lastSeen, 0, Config.OfflineHours * 3600)
	local earned = math.floor(Sessions.income(session) * away * Config.OfflineRate)
	if away > 120 and earned > 0 then
		data.jar += earned
		Net.to(session.player, "offline", earned, away)
	end
end

local busy: { [Player]: boolean } = {}
function Rewards.start()
	Net.on("claim", function(player: Player, kind: any, arg: any)
		local session = Sessions.get(player)
		local fn = if type(kind) == "string" then claims[kind] else nil
		if session and fn and not busy[player] then
			busy[player] = true
			local ok, err = pcall(fn, session, arg)
			busy[player] = nil
			if not ok then
				warn("[Rewards]", err)
			end
		end
	end)
	Net.on("setting", function(player: Player, name: any, value: any)
		local session = Sessions.get(player)
		if session and (name == "music" or name == "sfx" or name == "scares") then
			session.data.settings[name] = value == true
		end
	end)
end

return Rewards
