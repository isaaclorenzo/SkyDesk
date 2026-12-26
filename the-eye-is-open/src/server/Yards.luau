--!strict
-- Parcelas: asignación, objetos expuestos, dinero acumulado, mejoras.
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Economy = require(Shared.Economy)
local Gear = require(Shared.Gear)
local Layout = require(Shared.Layout)
local ItemVisual = require(Shared.ItemVisual)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local LauncherVisual = require(script.Parent.LauncherVisual)

local Yards = {}
local owners: { [number]: Player } = {}
local shown: { [Player]: { [number]: Model } } = {} -- uid -> modelo
local folder = Instance.new("Model") -- modelo y no carpeta: así admite un contorno
folder.Name = "YardItems"
folder.Parent = Workspace

function Yards.claim(player: Player): number?
	for i = 1, Config.MaxPlayers do
		if not owners[i] then
			owners[i] = player
			return i
		end
	end
	return nil
end

function Yards.owner(index: number): Player?
	return owners[index]
end

local function yardModel(index: number): Instance?
	local map = Workspace:FindFirstChild("Map")
	local yards = map and map:FindFirstChild("Yards")
	return yards and yards:FindFirstChild("Yard" .. index)
end

local function setSign(index: number, text: string)
	local model = yardModel(index)
	local sign = model and model:FindFirstChild("Sign", true)
	local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
	if label then
		label.Text = text
	end
end

-- Coloca los modelos que faltan y quita los que sobran.
function Yards.refresh(session: Sessions.Session)
	local models = shown[session.player]
	if not models then
		models = {}
		shown[session.player] = models
	end
	local yard = Layout.yardCFrame(session.yard)
	local alive: { [number]: boolean } = {}
	for slot, item in session.data.items do
		if session.lifted[item.uid] then
			continue
		end
		alive[item.uid] = true
		local model = models[item.uid]
		if not model or model:GetAttribute("Stars") ~= item.r then
			if model then
				model:Destroy()
			end
			model = ItemVisual.create(item.k, item.v, item.s, 1, 8.6)
			local m = model :: Model
			m.Name = item.k
			m:SetAttribute("Uid", item.uid)
			m:SetAttribute("Kind", item.k)
			m:SetAttribute("Variant", item.v or "")
			m:SetAttribute("SizeTier", item.s)
			m:SetAttribute("Stars", item.r)
			m:SetAttribute("Owner", session.player.UserId)
			m:SetAttribute("Income", Economy.itemIncome(item))
			m.Parent = folder
			CollectionService:AddTag(m, "YardItem")
			models[item.uid] = m
		end
		local placed = models[item.uid]
		local half = placed:GetAttribute("Half") :: number
		local offset = Layout.slotOffset(slot)
		placed:PivotTo(yard * CFrame.new(offset.X, 0.9 + half, offset.Z))
	end
	for uid, model in models do
		if not alive[uid] then
			model:Destroy()
			models[uid] = nil :: any
		end
	end
	-- Los huecos comprados se ven; el resto quedan apagados.
	local model = yardModel(session.yard)
	if model then
		model:SetAttribute("Slots", session.data.slots)
	end
end

function Yards.setup(session: Sessions.Session)
	setSign(session.yard, session.player.DisplayName .. "'s Yard")
	local model = yardModel(session.yard)
	if model then
		model:SetAttribute("Owner", session.player.UserId)
	end
	Yards.refresh(session)
end

function Yards.release(player: Player, index: number)
	owners[index] = nil
	for _, model in shown[player] or {} do
		model:Destroy()
	end
	shown[player] = nil
	setSign(index, "Free Yard")
	local model = yardModel(index)
	if model then
		model:SetAttribute("Owner", 0)
		model:SetAttribute("Slots", 0)
	end
end

-- Añade un objeto a la partida. Devuelve false si no cabe.
function Yards.add(session: Sessions.Session, item: any): boolean
	local data = session.data
	if #data.items >= data.slots then
		return false
	end
	local owned: Items.Owned = { uid = data.nextUid, k = item.k, v = item.v, s = item.s, r = item.r or 0 }
	data.nextUid += 1
	table.insert(data.items, owned)
	session.dirty = true
	Yards.refresh(session)
	return true
end

local function find(session: Sessions.Session, uid: any): (number?, Items.Owned?)
	for i, item in session.data.items do
		if item.uid == uid then
			return i, item
		end
	end
	return nil, nil
end
Yards.find = find

function Yards.collectJar(session: Sessions.Session)
	local amount = math.floor(session.data.jar)
	if amount < 1 then
		return
	end
	session.data.jar -= amount
	Sessions.addCash(session, amount, "Jar")
	Net.to(session.player, "collected", amount)
	Sessions.funnel(session, 5, "Collected cash")
end

local function sell(session: Sessions.Session, uid: any)
	local i, item = find(session, uid)
	if not i or not item or session.lifted[item.uid] then
		return
	end
	table.remove(session.data.items, i)
	local value = math.floor(Economy.sellValue(item) * Sessions.mult(session))
	Sessions.addCash(session, value, "Sell")
	Sessions.toast(
		session,
		"Sold " .. Items.displayName(item.k, item.v, item.s) .. " for " .. Format.cash(value),
		"cash"
	)
	Yards.refresh(session)
end

-- Tres iguales se fusionan en uno del tamaño siguiente.
local function fuse(session: Sessions.Session, uid: any)
	local _, base = find(session, uid)
	if not base or base.s >= #Items.Sizes then
		return
	end
	local matches: { Items.Owned } = {}
	for _, item in session.data.items do
		if item.k == base.k and item.v == base.v and item.s == base.s and not session.lifted[item.uid] then
			table.insert(matches, item)
		end
	end
	if #matches < 3 then
		Sessions.toast(session, "You need 3 of the same to fuse", "bad")
		return
	end
	table.sort(matches, function(a: any, b: any)
		return a.r < b.r
	end)
	local stars = 0
	for i = 1, 3 do
		stars = math.max(stars, matches[i].r)
		local index = find(session, matches[i].uid)
		table.remove(session.data.items, index :: number)
	end
	Yards.add(session, { k = base.k, v = base.v, s = base.s + 1, r = stars })
	Sessions.quest(session, "giant", 1)
	Net.to(session.player, "fused", { k = base.k, v = base.v, s = base.s + 1 })
	Sessions.event(session, "Fuse")
end

local function buyLauncher(session: Sessions.Session)
	local nextGear = Gear.Launchers[session.data.launcher + 1]
	if nextGear and Sessions.spend(session, nextGear.cost, "Launcher") then
		session.data.launcher += 1
		LauncherVisual.apply(session)
		Net.to(session.player, "upgraded", "launcher", session.data.launcher)
		Sessions.funnel(session, 6, "First launcher upgrade")
		Sessions.event(session, "Launcher", session.data.launcher)
	end
end

local function buyTrainer(session: Sessions.Session)
	local nextTrainer = Gear.Trainers[session.data.trainer + 1]
	if nextTrainer and Sessions.spend(session, nextTrainer.cost, "Trainer") then
		session.data.trainer += 1
		Net.to(session.player, "upgraded", "trainer", session.data.trainer)
	end
end

local function buySlot(session: Sessions.Session)
	local data = session.data
	if
		data.slots < Config.MaxSlots and Sessions.spend(session, Gear.slotCost(data.slots, Config.StartSlots), "Slot")
	then
		data.slots += 1
		Yards.refresh(session)
		Net.to(session.player, "upgraded", "slot", data.slots)
	end
end

local function rankUp(session: Sessions.Session)
	local data = session.data
	if next(session.lifted) or #session.carry > 0 or session.tug then
		Sessions.toast(session, "Finish what you're doing first!", "bad")
		return
	end
	if data.launcher < Gear.rankLauncher(data.rank) or data.cash < Gear.rankCost(data.rank) then
		return
	end
	local keep = Gear.keepOnRankUp(data.rank)
	table.sort(data.items, function(a, b)
		return Economy.itemIncome(a) > Economy.itemIncome(b)
	end)
	for i = #data.items, keep + 1, -1 do
		table.remove(data.items, i)
	end
	data.rank += 1
	data.cash = 0
	data.jar = 0
	data.launcher = 1
	data.trainer = 1
	data.power = Gear.startPower(data.rank)
	session.dirty = true
	Yards.refresh(session)
	LauncherVisual.apply(session)
	Net.all("announce", string.format("⭐ %s reached Storm Rank %d!", session.player.DisplayName, data.rank), "gold")
	Net.to(session.player, "upgraded", "rank", data.rank)
	Sessions.event(session, "RankUp", data.rank)
end

local lastAction: { [Player]: number } = {}
local actions: any =
	{ sell = sell, fuse = fuse, launcher = buyLauncher, trainer = buyTrainer, slot = buySlot, rank = rankUp }

function Yards.start()
	Net.on("yard", function(player: Player, action: any, arg: any)
		local session = Sessions.get(player)
		if type(action) ~= "string" then
			return
		end
		local fn = actions[action] :: ((any, any) -> ())?
		local now = os.clock()
		if not session or not fn or now - (lastAction[player] or 0) < 0.08 then
			return
		end
		lastAction[player] = now
		fn(session, arg)
	end)
end

function Yards.forget(player: Player)
	lastAction[player] = nil
end

return Yards
