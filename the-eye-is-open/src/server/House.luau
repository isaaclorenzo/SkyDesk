--!strict
-- La casa abandonada: de noche se puede entrar. Dentro no te ve el Ojo ni entra nada de fuera, pero la casa es de Ella.
-- Se registran cajones y, cuando suenan pasos en la escalera, hay que estar en una cama. Ella cuenta las ocho,
-- como cada noche desde hace sesenta años, y siempre le falta alguien.
-- Lo que traigas de la tormenta puede ocupar una cama. Siete, como mucho: la octava tiene que respirar.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local ItemVisual = require(Shared.ItemVisual)
local Items = require(Shared.Items)
local Horror = require(Shared.Horror)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Tugs = require(script.Parent.Tugs)
local Flights = require(script.Parent.Flights)
local Carry = require(script.Parent.Carry)
local Story = require(script.Parent.Story)

local House = {}
local BEDS, DRAWERS = 8, #Almanac.Sheets
local HOME = Layout.House.Inside
local M = Almanac.Mother
local FLAT = Vector3.new(1, 0, 1)
local dice = Random.new()

House.state = "gone" -- "gone" | "steps" | "count" | "eight"
House.ends = 0
House.tucked = {} :: { [number]: { k: string, v: string?, s: number, model: Model } }
local visits = 0
local calm = false -- ya le ha salido la cuenta esta noche: no vuelve a subir
local at = Layout.House.Stairs -- dónde está Ella, en coordenadas de la casa
local back = false -- ya ha contado y se marcha
local counted, passed = 0, {} :: { [number]: boolean }
local mother: BasePart

---------------------------------------------------------------- Comunes
local function root(session: Sessions.Session): BasePart?
	return Sessions.root(session)
end

local function each(fn: (Sessions.Session) -> ())
	for _, session in Sessions.all do
		if session.indoors then
			fn(session)
		end
	end
end

local function tell(...: any)
	local args = table.pack(...)
	each(function(session)
		Net.to(session.player, "house", table.unpack(args, 1, args.n))
	end)
end

local function sleeper(index: number): Sessions.Session?
	for _, session in Sessions.all do
		if session.bed == index then
			return session
		end
	end
	return nil
end
function House.filled(): number
	local n = 0
	for _ in House.tucked do
		n += 1
	end
	return n
end

-- El punto invisible que cada cliente viste de Ella (Drawings).
local function put(position: Vector3, look: Vector3)
	at = position
	local flat = (look - position) * FLAT
	local from = HOME * position
	mother.CFrame = if flat.Magnitude > 0.05 then CFrame.lookAt(from, HOME * (position + flat)) else CFrame.new(from)
end
local function become(state: string, seconds: number)
	House.state = state
	House.ends = Storm.now() + seconds
	mother:SetAttribute("State", state)
	mother:SetAttribute("Ends", House.ends)
end
local function away(first: boolean?)
	local seconds = if first then M.First else math.max(M.Least, (M.Away - visits * M.Sooner) * (1 - 0.35 * Storm.heat))
	become("gone", seconds * (if Horror.learned("Mother", Storm.danger) then 0.75 else 1))
	mother:SetAttribute("Target", 0)
end

---------------------------------------------------------------- Camas
-- side: por qué lado del pasillo se levanta uno.
local function rise(session: Sessions.Session)
	local index = session.bed
	if not index then
		return
	end
	session.bed = nil
	session.player:SetAttribute("Bed", nil)
	local character, body = session.player.Character, root(session)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and body and humanoid then
		body.Anchored = false
		humanoid.PlatformStand = false
		local bed = Layout.bed(index)
		local floor = Vector3.new(math.sign(bed.X) * 5.6, 3.1, bed.Z)
		character:PivotTo(CFrame.lookAt(HOME * floor, HOME * Vector3.new(0, 3.1, bed.Z - 0.1)))
	end
end

local function lie(session: Sessions.Session, index: number)
	local character, body = session.player.Character, root(session)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not body or not humanoid then
		return
	end
	session.bed = index
	session.player:SetAttribute("Bed", index)
	-- Boca arriba, con la cabeza en la almohada. Anclado: nadie te mueve de ahí, ni tú.
	local bed = Layout.bed(index)
	local outward = HOME:VectorToWorldSpace(Vector3.new(math.sign(bed.X), 0, 0))
	local place = HOME * (bed + Vector3.new(-math.sign(bed.X) * 0.6, 4.3, 0))
	humanoid.PlatformStand = true
	body.Anchored = true
	character:PivotTo(CFrame.lookAt(place, place + Vector3.yAxis, outward))
end

local function announceBeds(session: Sessions.Session)
	local n = House.filled()
	Net.all(
		"announce",
		string.format(
			"🛏️ %s put something to bed in the old house. %d of 8 beds are full%s",
			session.player.DisplayName,
			n,
			if n == BEDS - 1 then ". The last one has to be somebody" else ""
		),
		"gold"
	)
end

local function tuck(session: Sessions.Session, index: number)
	local carried = session.carry[1]
	if House.filled() >= BEDS - 1 then
		Sessions.toast(session, "She'd notice. The last bed has to be somebody warm", "info")
		return
	end
	if carried.mimic then
		Sessions.toast(session, "It won't lie still. That is not what it says it is", "bad")
		return
	end
	Carry.drop(session, 1)
	local item = carried.item
	local bed = Layout.bed(index)
	local side = math.sign(bed.X)
	local model = ItemVisual.create(item.k, item.v, 1, 0.8, 5.5)
	local half = model:GetAttribute("Half") :: number
	model.Name = "Tucked" .. index
	model:PivotTo(
		CFrame.lookAt(HOME * (bed + Vector3.new(side * 1.5, 3.1 + half, 0)), HOME * Vector3.new(0, 3.1 + half, bed.Z))
	)
	model.Parent = Workspace:FindFirstChild("House")
	House.tucked[index] = { k = item.k, v = item.v, s = item.s, model = model }
	local cash = math.floor(Economy.sellValue(item) * Sessions.mult(session))
	Sessions.addCash(session, cash, "Tucked")
	Sessions.toast(
		session,
		"🛏️ Goodnight, " .. Items.displayName(item.k, item.v, item.s) .. ". +" .. Format.cash(cash),
		"cash"
	)
	Sessions.event(session, "Tucked", House.filled())
	announceBeds(session)
	Net.all("beds", House.filled())
end

function House.bed(session: Sessions.Session, index: number)
	if not session.indoors or session.flight or session.bed then
		return
	end
	if House.tucked[index] or sleeper(index) then
		Sessions.toast(session, "That bed is taken!", "bad")
	elseif session.carry[1] then
		tuck(session, index)
	else
		lie(session, index)
	end
end

---------------------------------------------------------------- Entrar y salir
local function deal(session: Sessions.Session)
	local sheet = dice:NextInteger(1, DRAWERS)
	session.house = {
		opened = {},
		sheet = sheet,
		candle = (sheet + dice:NextInteger(1, DRAWERS - 1) - 1) % DRAWERS + 1,
		visited = false,
	}
	session.dirty = true
end

function House.enter(session: Sessions.Session): boolean
	local character, body = session.player.Character, root(session)
	if session.indoors or session.flight or not character or not body then
		return false
	end
	if Storm.ef == 0 then
		Sessions.toast(session, '🚪 Locked. There\'s a note: "Come back after dark"', "info")
		return false
	end
	Tugs.release(session)
	local alone = true
	each(function()
		alone = false
	end)
	if alone and House.state == "gone" then
		away(true)
	end
	session.indoors = true
	session.movedAt = Storm.now()
	session.training = false
	session.dirty = true
	session.player:SetAttribute("Indoors", true)
	character:PivotTo(HOME * CFrame.new(dice:NextNumber(-3, 3), 3.1, Layout.House.Stairs.Z - 5))
	if not session.house.visited then
		session.house.visited = true
		Sessions.event(session, "House")
	end
	Story.meet(session, "Mother")
	Net.to(session.player, "beds", House.filled())
	return true
end

-- toPorch: falso si el personaje ya no está (se va del juego o reaparece).
function House.leave(session: Sessions.Session, toPorch: boolean)
	if not session.indoors then
		return
	end
	rise(session)
	session.indoors = false
	session.dirty = true
	session.player:SetAttribute("Indoors", nil)
	local character = session.player.Character
	if toPorch and character then
		session.movedAt = Storm.now()
		character:PivotTo(Layout.House.Porch * CFrame.new(dice:NextNumber(-4, 4), 0, 0))
		-- Un momento para ver qué está pasando fuera antes de que pase contigo.
		session.flightImmune = math.max(session.flightImmune, Storm.now() + 4)
	end
end

---------------------------------------------------------------- Cajones
local function nextSheet(session: Sessions.Session): Almanac.Sheet?
	for _, sheet in Almanac.Sheets do
		if not session.data.sheets[sheet.child] then
			return sheet
		end
	end
	return nil
end

function House.search(session: Sessions.Session, index: number)
	local house = session.house
	if not session.indoors or session.flight or session.bed or house.opened[index] then
		return
	end
	house.opened[index] = true
	session.dirty = true
	Sessions.stat(session, "drawers", 1)
	Sessions.quest(session, "drawer", 1)
	if House.state == "gone" and not calm then
		-- Los cajones chirrían, y Ella tiene buen oído.
		House.ends = math.max(Storm.now() + 1.5, House.ends - M.Hurry)
		mother:SetAttribute("Ends", House.ends)
	end
	local sheet = nextSheet(session)
	if index == house.sheet and sheet then
		session.data.sheets[sheet.child] = true
		Sessions.event(session, "Sheet", Sessions.sheets(session.data))
		Net.to(session.player, "drawer", index, "sheet", sheet.child, Sessions.sheets(session.data))
	elseif index == house.candle and session.candles < Night.maxCandles(session) then
		session.candles += 1
		Net.to(session.player, "drawer", index, "candle", "", 0)
	else
		local cash = Sessions.minutes(session, if index == house.sheet then 1 else 0.35, 30)
		Sessions.addCash(session, cash, "Drawer")
		Net.to(session.player, "drawer", index, "cash", "", cash)
	end
end

---------------------------------------------------------------- Ella
-- A quien pilla levantado lo pone en la calle. La primera vez, solo eso.
local function putOut(session: Sessions.Session)
	local flags = session.data.flags
	Net.to(session.player, "house", "out")
	if not flags.putOut or session.data.stats.pulls < Config.SafeCatches then
		flags.putOut = true
		House.leave(session, true)
		Net.to(session.player, "putOut")
	else
		Flights.begin(session, "mother")
	end
end

local function up(session: Sessions.Session): Vector3?
	local body = root(session)
	if not session.indoors or session.bed or session.flight or not body then
		return nil
	end
	return HOME:PointToObjectSpace(body.Position) * FLAT
end

local function eight()
	become("eight", 9)
	calm = true
	local names = {}
	each(function(session)
		table.insert(names, session.player.DisplayName)
		local cash = Sessions.minutes(session, 8, 800)
		Sessions.addCash(session, cash, "Eight")
		Sessions.stat(session, "eights", 1)
		Sessions.event(session, "Eight")
		session.candles = math.min(Night.maxCandles(session), session.candles + 1)
		session.dirty = true
		Net.to(session.player, "praise", "SHE COUNTED EIGHT", cash)
	end)
	Net.all(
		"announce",
		"🕯️ Eight. For the first time in sixty years, the old house is quiet. " .. table.concat(names, ", "),
		"gold"
	)
end

local function clearBeds()
	for index, entry in House.tucked do
		entry.model:Destroy()
		House.tucked[index] = nil
	end
	Net.all("beds", 0)
end

-- Cuenta las camas según pasa por delante, de la escalera a la ventana.
local function count()
	for index = 1, BEDS do
		-- Primero la de un lado del pasillo y luego la del otro: de una en una, para que se oigan todas.
		if not passed[index] and at.Z <= Layout.bed(index).Z + (if index % 2 == 1 then 3 else -5.5) then
			passed[index] = true
			if House.tucked[index] or sleeper(index) then
				counted += 1
				tell("count", counted, index)
			end
		end
	end
end

local function walk(dt: number)
	-- Primero, quien esté levantado.
	local target: Sessions.Session?, spot, best = nil, Vector3.zero, math.huge
	each(function(session)
		local p = up(session)
		if p and (p - at).Magnitude < best then
			target, spot, best = session, p, (p - at).Magnitude
		end
	end)
	mother:SetAttribute("Target", if target then (target :: Sessions.Session).player.UserId else 0)
	if target then
		if best < M.Reach then
			putOut(target)
		else
			local way = (spot - at) * FLAT
			put(at + way.Unit * math.min(way.Magnitude, M.Rush * dt), spot)
		end
		return
	end
	local goal = if back then Layout.House.Stairs else Vector3.new(0, 0, Layout.House.Window)
	local way = goal - at
	local speed = M.Walk * (if back then 1.8 else 1) * (1 + 0.25 * Storm.heat)
	if way.Magnitude > 0.5 then
		put(at + way.Unit * math.min(way.Magnitude, speed * dt), goal)
	end
	if not back then
		count()
	end
	if (goal - at).Magnitude <= 0.5 then
		if back then
			visits += 1
			away()
		else
			back = true
			tell("said", Almanac.verdict(counted), counted)
			if counted >= BEDS then
				eight()
			end
		end
	end
end

function House.step(dt: number)
	local now = Storm.now()
	local anyone = false
	for _, session in Sessions.all do
		-- Un trompicón, una caída, un tramposo: manda dónde está de verdad.
		local body = root(session)
		if body and now > session.movedAt + 3 and Layout.indoors(body.Position) ~= session.indoors then
			if session.indoors then
				House.leave(session, false)
			else
				session.indoors = true
				House.leave(session, true)
			end
		end
		anyone = anyone or session.indoors
	end
	if House.state == "gone" then
		if anyone and not calm and now >= House.ends then
			counted, back = 0, false
			table.clear(passed)
			put(Layout.House.Stairs, Vector3.zero)
			become("steps", M.Steps * (1 - 0.25 * Storm.heat))
		elseif not anyone then
			House.ends = math.max(House.ends, now + 4)
		end
	elseif House.state == "steps" then
		if now >= House.ends then
			become("count", M.Longest)
		end
	elseif House.state == "count" then
		walk(dt)
		if House.state == "count" and now >= House.ends then
			visits += 1
			away()
		end
	elseif now >= House.ends then
		clearBeds()
		away()
	end
end

function House.phase(name: string)
	if name == "EF1" then
		visits, calm = 0, false
		for _, session in Sessions.all do
			deal(session)
		end
	elseif name == "Rain" then
		each(function(session)
			House.leave(session, true)
			Sessions.toast(session, "🚪 Morning. The door closed behind you", "info")
		end)
		away()
	end
end

function House.join(session: Sessions.Session)
	deal(session)
end

function House.start()
	local folder = Instance.new("Folder")
	folder.Name = "House"
	-- Los avisos de «pulsa para…» son los de Roblox: funcionan igual con teclado, mando y dedo.
	local function prompt(name: string, position: Vector3, action: string, object: string, hold: number, reach: number)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.one
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Position = position
		local ask = Instance.new("ProximityPrompt")
		ask.Name = "Ask"
		ask.ActionText = action
		ask.ObjectText = object
		ask.HoldDuration = hold
		ask.MaxActivationDistance = reach
		ask.RequiresLineOfSight = false
		ask.KeyboardKeyCode = Enum.KeyCode.F -- la E ya es la cuerda
		ask.Parent = part
		part.Parent = folder
		return ask
	end
	local function on(ask: ProximityPrompt, fn: (Sessions.Session) -> ())
		ask.Triggered:Connect(function(player: Player)
			local session = Sessions.get(player)
			if session then
				fn(session)
			end
		end)
	end
	on(prompt("Enter", Layout.House.Door, "Go inside", "The old house", 0.4, 13), function(session)
		House.enter(session)
	end)
	on(prompt("Exit", HOME * Vector3.new(0, 5, 47), "Go outside", "The stairs", 0.4, 10), function(session)
		House.leave(session, true)
	end)
	for index = 1, BEDS do
		local bed = Layout.bed(index)
		local spot = HOME * (bed + Vector3.new(-math.sign(bed.X) * 5, 4, 0))
		on(prompt("Bed" .. index, spot, "Get in bed", Almanac.Sheets[index].child .. "'s bed", 0, 9), function(session)
			House.bed(session, index)
		end)
	end
	for index = 1, DRAWERS do
		local spot = Layout.drawer(index)
		on(prompt("Drawer" .. index, HOME * (spot + Vector3.new(0, 4, 0)), "Search", "", 1.4, 9), function(session)
			House.search(session, index)
		end)
	end
	folder.Parent = Workspace

	mother = Instance.new("Part")
	mother.Name = "Mother"
	mother.Size = Vector3.one
	mother.Transparency = 1
	mother.Anchored = true
	mother.CanCollide = false
	mother.CanTouch = false
	mother.CanQuery = false
	mother:SetAttribute("Target", 0)
	put(Layout.House.Stairs, Vector3.zero)
	away()
	mother.Parent = Workspace:WaitForChild("Creatures")

	-- Lo que se lleva la tormenta sale primero por la puerta.
	Flights.fromHouse = function(session: Sessions.Session)
		House.leave(session, true)
	end
	Net.on("getUp", function(player: Player)
		local session = Sessions.get(player)
		if session and session.bed then
			rise(session)
		end
	end)
end

return House
