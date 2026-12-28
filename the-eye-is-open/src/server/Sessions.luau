--!strict
-- Estado en memoria de cada jugador y su envío al cliente.
local Players = game:GetService("Players")
local AnalyticsService = game:GetService("AnalyticsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Items)
local Economy = require(Shared.Economy)
local Gear = require(Shared.Gear)
local Quests = require(Shared.Quests)
local Net = require(Shared.Net)
local Data = require(script.Parent.Data)

-- mimic: si no es lo que parece, la semilla de su nombre falso.
export type Carried = { item: Items.Owned, model: Model?, since: number, from: Vector3, mimic: number? }
export type Session = {
	player: Player,
	data: Data.Profile,
	yard: number,
	carry: { Carried },
	flight: { t0: number, grabbed: boolean, landed: boolean }?,
	flightImmune: number,
	grabReady: number,
	tug: any,
	friends: number,
	passes: { [string]: boolean },
	restricted: boolean,
	lifted: { [number]: boolean }, -- objetos propios que ahora mismo están en el tornado
	training: boolean,
	dirty: boolean,
	joinedAt: number,
	hookReady: number,
	-- Terror
	candles: number,
	nightPulls: number,
	counts: boolean, -- esta noche cuenta para la racha
	look: { eye: Vector3, dir: Vector3, t: number }?,
	eyeAt: Vector3?,
	exposure: number,
	inSight: boolean,
	danger: number, -- lo difícil que es esta noche para él
	nightKnown: number, -- último ciclo apuntado en su cuaderno de noches
	tally: { [string]: number }, -- lo que ha hecho esta noche, para el periódico
	prize: { value: number, name: string }?, -- lo mejor que se ha llevado a casa esta noche
	doorUsed: boolean, -- la puertecita ya le ha salvado una vela esta noche
	pageTonight: boolean, -- ya ha recogido la página de esta noche
	-- La casa
	indoors: boolean,
	movedAt: number, -- cuándo se le llevó de un sitio a otro: su cliente tarda un momento en enterarse
	bed: number?,
	house: House,
}
-- Lo que le espera en los cajones esta noche, y los que ya ha abierto.
export type House = { opened: { [number]: boolean }, sheet: number, candle: number, visited: boolean }

local Sessions = {}
local all: { [Player]: Session } = {}
Sessions.all = all

function Sessions.get(player: Player): Session?
	return all[player]
end

function Sessions.create(player: Player, data: Data.Profile, yard: number): Session
	local session: Session = {
		player = player,
		data = data,
		yard = yard,
		carry = {},
		flight = nil,
		flightImmune = 0,
		grabReady = 0,
		tug = nil,
		friends = 0,
		passes = {},
		restricted = false,
		lifted = {},
		training = false,
		dirty = true,
		joinedAt = os.clock(),
		hookReady = 0,
		candles = 0,
		nightPulls = 0,
		counts = false,
		look = nil,
		eyeAt = nil,
		exposure = 0,
		inSight = false,
		danger = data.stats.danger,
		nightKnown = -1,
		tally = {},
		prize = nil,
		doorUsed = false,
		pageTonight = false,
		indoors = false,
		movedAt = 0,
		bed = nil,
		house = { opened = {}, sheet = 1, candle = 2, visited = false },
	}
	all[player] = session
	return session
end

function Sessions.remove(player: Player)
	all[player] = nil
end

function Sessions.root(session: Session): BasePart?
	local character = session.player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Sessions.countIndex(data: Data.Profile): number
	local n = 0
	for _ in data.index do
		n += 1
	end
	return n
end

-- Finales escritos: el de la primera edición, el de Rose y el de la puerta.
function Sessions.endings(data: Data.Profile): number
	return math.clamp(data.story.edition - 1, 0, 3)
end

function Sessions.sheets(data: Data.Profile): number
	local n = 0
	for _ in data.sheets do
		n += 1
	end
	return n
end

-- ¿Lleva puesto ese recuerdo?
function Sessions.carries(session: Session, id: string): boolean
	return session.data.story.keepsake == id
end

function Sessions.mult(session: Session): number
	return Economy.cashMult({
		rank = session.data.rank,
		index = Sessions.countIndex(session.data),
		friends = session.friends,
		double = session.passes.DoubleCash == true,
		vip = session.passes.VIP == true,
		streak = session.data.streak,
		endings = Sessions.endings(session.data),
		crayon = Sessions.carries(session, "Crayon"),
		sheets = Sessions.sheets(session.data),
	})
end

-- Ingresos por segundo con todo aplicado.
function Sessions.income(session: Session): number
	local total = 0
	for _, item in session.data.items do
		if not session.lifted[item.uid] then
			total += Economy.itemIncome(item)
		end
	end
	return total * Sessions.mult(session)
end

-- Premio equivalente a X minutos de ingresos, con un mínimo para quien empieza.
function Sessions.minutes(session: Session, minutes: number, floor: number): number
	return math.floor(math.max(floor * (1 + 0.5 * session.data.rank), Sessions.income(session) * 60 * minutes))
end

function Sessions.addCash(session: Session, amount: number, reason: string)
	amount = math.floor(amount)
	if amount == 0 then
		return
	end
	session.data.cash = math.max(0, session.data.cash + amount)
	session.dirty = true
	task.spawn(pcall, function()
		AnalyticsService:LogEconomyEvent(
			session.player,
			if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Cash",
			math.abs(amount),
			session.data.cash,
			"Gameplay",
			reason
		)
	end)
end

function Sessions.spend(session: Session, cost: number, reason: string): boolean
	if session.data.cash < cost then
		return false
	end
	Sessions.addCash(session, -cost, reason)
	return true
end

function Sessions.addPower(session: Session, amount: number)
	session.data.power += amount
	session.dirty = true
end

function Sessions.toast(session: Session, text: string, style: string?)
	Net.to(session.player, "toast", text, style or "info")
end

function Sessions.stat(session: Session, name: string, amount: number)
	session.data.stats[name] = (session.data.stats[name] or 0) + amount
	session.tally[name] = (session.tally[name] or 0) + amount
end

function Sessions.quest(session: Session, id: string, amount: number)
	session.tally[id] = (session.tally[id] or 0) + amount
	local quests = session.data.quests
	for i, quest in Quests.forDay(quests.day) do
		if quest.id == id and quests.progress[i] < quest.goal then
			quests.progress[i] = math.min(quest.goal, quests.progress[i] + amount)
			session.dirty = true
			if quests.progress[i] >= quest.goal then
				Sessions.toast(session, "Quest complete! Claim it in GIFTS", "good")
			end
		end
	end
end

-- Apunta el objeto en el álbum. Devuelve true si es nuevo.
function Sessions.discover(session: Session, item: { k: string, v: string? }): boolean
	local index = session.data.index
	local isNew = false
	for _, id in { item.k, if item.v then item.k .. ":" .. item.v else item.k } do
		if not index[id] then
			index[id] = true
			isNew = true
		end
	end
	if isNew then
		session.dirty = true
	end
	return isNew
end

-- Embudo de iniciación para ver en Creator Hub dónde se va la gente.
function Sessions.funnel(session: Session, step: number, name: string)
	local flag = "funnel" .. step
	if session.data.flags[flag] then
		return
	end
	session.data.flags[flag] = true
	task.spawn(pcall, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(session.player, step, name)
	end)
end

function Sessions.event(session: Session, name: string, value: number?)
	task.spawn(pcall, function()
		AnalyticsService:LogCustomEvent(session.player, name, value or 1)
	end)
end

function Sessions.push(session: Session)
	session.dirty = false
	local d = session.data
	local lifted = {}
	for uid in session.lifted do
		table.insert(lifted, uid)
	end
	local opened = {}
	for i in session.house.opened do
		table.insert(opened, i)
	end
	Net.to(session.player, "profile", {
		cash = d.cash,
		jar = d.jar,
		power = d.power,
		launcher = d.launcher,
		trainer = d.trainer,
		slots = d.slots,
		rank = d.rank,
		items = d.items,
		index = d.index,
		stats = d.stats,
		quests = d.quests,
		gifts = d.gifts,
		daily = d.daily,
		settings = d.settings,
		passes = session.passes,
		friends = session.friends,
		yard = session.yard,
		lifted = lifted,
		mult = Sessions.mult(session),
		income = Sessions.income(session),
		restricted = session.restricted,
		rankCost = Gear.rankCost(d.rank),
		temporary = Data.isTemporary(session.player),
		groupClaimed = d.flags.group == true,
		carryCap = if session.passes.BigBackpack then 2 else 1,
		streak = d.streak,
		candles = session.candles,
		danger = session.danger,
		nightPulls = session.nightPulls,
		story = d.story,
		met = d.met,
		pageTonight = session.pageTonight,
		sheets = d.sheets,
		opened = opened,
		visited = session.house.visited,
		intro = d.flags.intro == true,
	})
	-- Datos que ve todo el mundo.
	session.player:SetAttribute("Launcher", d.launcher)
	session.player:SetAttribute("Rank", d.rank)
	session.player:SetAttribute("VIP", session.passes.VIP == true)
	local stats = session.player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Power") :: any).Value = math.floor(d.power);
		(stats:FindFirstChild("Rank") :: any).Value = d.rank
	end
end

function Sessions.countPlayers(): number
	return #Players:GetPlayers()
end

return Sessions
