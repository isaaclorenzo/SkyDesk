--!strict
-- Impostores: cosas que NO son lo que parecen. Si te das cuenta y lo sueltas, premio. Si lo metes en casa...
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Horror = require(Shared.Horror)
local Items = require(Shared.Items)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Carry = require(script.Parent.Carry)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Story = require(script.Parent.Story)

local Mimics = {}
local lastDrop: { [Player]: number } = {}

local function home(session: Sessions.Session, carried: Sessions.Carried)
	local eaten = math.floor(session.data.jar * 0.5)
	session.data.jar -= eaten
	session.dirty = true
	Night.lightsOut(session.yard, Horror.DarkTime)
	Sessions.stat(session, "fooled", 1)
	Story.meet(session, "Mimic")
	Net.all(
		"mimicHome",
		session.player.UserId,
		session.yard,
		{ k = carried.item.k, v = carried.item.v, s = carried.item.s },
		Horror.DarkTime,
		eaten
	)
	Net.all("announce", "🚪 " .. session.player.DisplayName .. " let something in...", "bad")
end

local function drop(player: Player, index: any)
	local session = Sessions.get(player)
	local now = Storm.now()
	if not session or session.flight or type(index) ~= "number" or now - (lastDrop[player] or 0) < 0.5 then
		return
	end
	local carried = Carry.drop(session, index)
	if not carried then
		return
	end
	lastDrop[player] = now
	local item = carried.item
	if carried.mimic then
		local cash = Sessions.minutes(session, 1, 60)
		Sessions.addCash(session, cash, "SpottedMimic")
		Sessions.stat(session, "spotted", 1)
		Story.meet(session, "Mimic")
		Sessions.quest(session, "mimic", 1)
		Net.to(player, "mimicSpotted", cash, { k = item.k, v = item.v, s = item.s })
	elseif Storm.ef > 0 then
		Storm.giveBack(item, player.UserId)
		Sessions.toast(
			session,
			"That " .. Items.displayName(item.k, item.v, item.s) .. " was real... it went back to the storm",
			"info"
		)
	else
		local root = Sessions.root(session)
		if root then
			local side = root.CFrame.LookVector * -16
			Storm.drop(
				{ k = item.k, v = item.v, s = item.s },
				Vector3.new(root.Position.X + side.X, 0, root.Position.Z + side.Z)
			)
		end
	end
end

function Mimics.start()
	Carry.onMimic = home
	Net.on("drop", drop)
end

function Mimics.forget(player: Player)
	lastDrop[player] = nil
end

return Mimics
