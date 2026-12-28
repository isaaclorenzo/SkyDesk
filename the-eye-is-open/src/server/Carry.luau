--!strict
-- Llevar cosas en la cabeza desde el tornado hasta tu parcela.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Economy = require(Shared.Economy)
local Layout = require(Shared.Layout)
local ItemVisual = require(Shared.ItemVisual)
local Format = require(Shared.Format)
local Horror = require(Shared.Horror)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Yards = require(script.Parent.Yards)
local Paper = require(script.Parent.Paper)

local Carry = {}
local waiting: { [Player]: boolean } = {} -- parcela llena, esperando a que elija

-- Lo rellena Mimics: qué pasa cuando metes un impostor en casa.
Carry.onMimic = function(_session: Sessions.Session, _carried: Sessions.Carried) end

function Carry.capacity(session: Sessions.Session): number
	return if session.passes.BigBackpack then 2 else 1
end

function Carry.full(session: Sessions.Session): boolean
	return #session.carry >= Carry.capacity(session)
end

local function setSpeed(session: Sessions.Session)
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if #session.carry > 0 then Config.CarrySpeed else Config.WalkSpeed
	end
	session.player:SetAttribute("Carrying", #session.carry)
end

local function attach(session: Sessions.Session, carried: Sessions.Carried)
	local character = session.player.Character
	local root = Sessions.root(session)
	if not character or not root then
		return
	end
	local model = ItemVisual.create(carried.item.k, carried.item.v, carried.item.s, 0.7, 4.6 + carried.item.s)
	local base = 0
	for _, other in session.carry do
		if other ~= carried and other.model then
			base += (other.model:GetAttribute("Half") :: number) * 2
		end
	end
	local primary = model.PrimaryPart :: BasePart
	primary.Anchored = false
	primary.Massless = true
	model:PivotTo(root.CFrame * CFrame.new(0, 3.4 + base + (model:GetAttribute("Half") :: number), 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = primary
	weld.Parent = primary
	-- Todo el mundo ve lo que llevas y lo que vale: presumir también es jugar.
	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Size = UDim2.fromScale(11, 2.6)
	tag.StudsOffsetWorldSpace = Vector3.new(0, (model:GetAttribute("Half") :: number) + 2, 0)
	tag.MaxDistance = 150
	tag.PlayerToHideFrom = session.player -- a ti te taparía la vista
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new(Font.fromEnum(Enum.Font.GrenzeGotisch).Family, Enum.FontWeight.Bold)
	label.TextScaled = true
	label.TextColor3 = Items.RarityColor[Items.ById[carried.item.k].rarity]
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromHex("2B211C")
	local name = Items.displayName(carried.item.k, carried.item.v, carried.item.s)
	if carried.mimic then
		name = Horror.wrongName(name, carried.mimic)
		model:SetAttribute("Mimic", carried.mimic)
	end
	label.Text = name .. "\n" .. Format.cash(Economy.itemIncome(carried.item) * Sessions.mult(session)) .. "/s"
	label.Parent = tag
	tag.Parent = primary
	model.Name = "Carried"
	model.Parent = character
	carried.model = model
end

function Carry.give(session: Sessions.Session, item: { k: string, v: string?, s: number, mimic: number? })
	local root = Sessions.root(session)
	local carried: Sessions.Carried = {
		item = { uid = 0, k = item.k, v = item.v, s = item.s, r = 0 },
		model = nil,
		since = os.clock(),
		from = if root then root.Position else Vector3.zero,
		mimic = item.mimic,
	}
	table.insert(session.carry, carried)
	attach(session, carried)
	setSpeed(session)
end

-- Suelta todo lo que lleva y lo devuelve (para que vuelva al tornado).
function Carry.dropAll(session: Sessions.Session): { any }
	local dropped: { any } = {}
	for _, carried in session.carry do
		if carried.model then
			carried.model:Destroy()
		end
		table.insert(dropped, { k = carried.item.k, v = carried.item.v, s = carried.item.s, mimic = carried.mimic })
	end
	table.clear(session.carry)
	waiting[session.player] = nil
	setSpeed(session)
	return dropped
end

function Carry.respawned(session: Sessions.Session)
	for _, carried in session.carry do
		attach(session, carried)
	end
	setSpeed(session)
end

-- Suelta solo una de las cosas que llevas.
function Carry.drop(session: Sessions.Session, index: number): Sessions.Carried?
	if not session.carry[index] then
		return nil
	end
	local carried = table.remove(session.carry, index) :: Sessions.Carried
	if carried.model then
		carried.model:Destroy()
	end
	if waiting[session.player] then
		waiting[session.player] = nil
		Net.to(session.player, "yardFull", nil)
	end
	setSpeed(session)
	return carried
end

local function removeFirst(session: Sessions.Session)
	Carry.drop(session, 1)
end

local function placed(session: Sessions.Session, item: Items.Owned)
	Net.to(
		session.player,
		"placed",
		{ k = item.k, v = item.v, s = item.s, income = Economy.itemIncome(item) * Sessions.mult(session) }
	)
	Sessions.funnel(session, 4, "Placed first item")
	Paper.prize(session, Items.nameOf(item), Economy.sellValue(item))
end

function Carry.step(session: Sessions.Session)
	local carried = session.carry[1]
	local root = Sessions.root(session)
	if not carried or not root or session.flight then
		return
	end
	local inside = Layout.inYard(session.yard, root.Position)
	if waiting[session.player] then
		if not inside then
			waiting[session.player] = nil
			Net.to(session.player, "yardFull", nil)
		end
		return
	end
	if not inside then
		return
	end
	-- Freno sencillo a los teletransportes: el paseo necesita un tiempo mínimo.
	local distance = (root.Position - carried.from).Magnitude
	if os.clock() - carried.since < distance / 90 then
		return
	end
	if carried.mimic then
		removeFirst(session)
		Carry.onMimic(session, carried)
		return
	end
	if Yards.add(session, carried.item) then
		local item = carried.item
		removeFirst(session)
		placed(session, item)
	else
		waiting[session.player] = true
		Net.to(session.player, "yardFull", {
			k = carried.item.k,
			v = carried.item.v,
			s = carried.item.s,
			value = math.floor(Economy.sellValue(carried.item) * Sessions.mult(session)),
		})
	end
end

function Carry.start()
	-- Parcela llena: vender lo que traes o cambiarlo por otro.
	Net.on("full", function(player: Player, choice: any, uid: any)
		local session = Sessions.get(player)
		if not session or not waiting[player] or not session.carry[1] then
			return
		end
		local item = session.carry[1].item
		if choice == "sell" then
			local value = math.floor(Economy.sellValue(item) * Sessions.mult(session))
			removeFirst(session)
			Sessions.addCash(session, value, "SellCarried")
			Sessions.toast(session, "Sold for " .. Format.cash(value), "cash")
		elseif choice == "swap" then
			local index, old = Yards.find(session, uid)
			if not index or not old or session.lifted[old.uid] then
				return
			end
			local value = math.floor(Economy.sellValue(old) * Sessions.mult(session))
			table.remove(session.data.items, index)
			removeFirst(session)
			Yards.add(session, item)
			Sessions.addCash(session, value, "Swap")
			placed(session, item)
		end
	end)
end

function Carry.forget(player: Player)
	waiting[player] = nil
end

return Carry
