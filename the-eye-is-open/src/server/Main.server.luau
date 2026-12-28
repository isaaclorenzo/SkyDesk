--!strict
-- Arranque del servidor: orden de los módulos, entrada y salida de jugadores, bucles.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Gear = require(Shared.Gear)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)

local Data = require(script.Parent.Data)
local Sessions = require(script.Parent.Sessions)
local Yards = require(script.Parent.Yards)
local Carry = require(script.Parent.Carry)
local Storm = require(script.Parent.Storm)
local Flights = require(script.Parent.Flights)
local Tugs = require(script.Parent.Tugs)
local Shop = require(script.Parent.Shop)
local Rewards = require(script.Parent.Rewards)
local Boards = require(script.Parent.Boards)
local LauncherVisual = require(script.Parent.LauncherVisual)
local Night = require(script.Parent.Night)
local Eye = require(script.Parent.Eye)
local Scarecrows = require(script.Parent.Scarecrows)
local Mimics = require(script.Parent.Mimics)
local Story = require(script.Parent.Story)
local Creatures = require(script.Parent.Creatures)
local Omens = require(script.Parent.Omens)
local Chores = require(script.Parent.Chores)
local Badges = require(script.Parent.Badges)
local Hours = require(script.Parent.Hours)
local House = require(script.Parent.House)

Players.CharacterAutoLoads = false

local function leaderstats(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in { "Power", "Rank" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = folder
	end
	folder.Parent = player
end

local function onCharacter(session: Sessions.Session, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not root then
		return
	end
	House.leave(session, false)
	humanoid.WalkSpeed = Config.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	local fresh = session.data.stats.pulls == 0
	local spawn = if fresh
		then Layout.firstSpawn(session.yard)
		else Layout.yardCFrame(session.yard) * CFrame.new(Layout.SpawnOffset + Vector3.new(0, 4, 0))
	character:PivotTo(spawn)
	session.flight = nil
	-- La primera vez, tiempo de sobra para leer las cinco láminas del principio.
	session.flightImmune = Storm.now() + (if session.data.flags.intro then 6 else 32)
	Carry.respawned(session)
	LauncherVisual.apply(session)
	Story.dress(session)
	humanoid.Died:Once(function()
		Tugs.release(session)
		session.flight = nil
		task.wait(2.5)
		if Sessions.get(session.player) == session then
			session.player:LoadCharacterAsync()
		end
	end)
end

local function onJoin(player: Player)
	local data = Data.load(player)
	if not data then
		return
	end
	local yard = Yards.claim(player)
	if not yard then
		player:Kick("This server is full. Please try another one!")
		return
	end
	leaderstats(player)
	local session = Sessions.create(player, data, yard)
	Rewards.refreshDay(session)
	Rewards.offline(session)
	Shop.loadPlayer(session)
	Yards.setup(session)
	Night.join(session)
	House.join(session)
	Badges.check(session)
	Sessions.push(session)
	Sessions.funnel(session, 1, "Joined")
	player.CharacterAdded:Connect(function(character)
		onCharacter(session, character)
	end)
	player:LoadCharacterAsync()
	Rewards.referral(session)
	Rewards.queueFriends()
end

-- El cliente avisa cuando ya puede recibir la lista de objetos.
Net.on("ready", function(player: Player)
	Storm.sendAll(player)
	Eye.send(player)
	Omens.join(player)
	Hours.send(player)
	Story.send(player)
	Chores.send(player)
	local session = Sessions.get(player)
	if session then
		session.dirty = true
		Storm.welcome(session)
	end
end)

Data.start(function(player: Player, leaving: boolean)
	local session = Sessions.get(player)
	if not session or not leaving then
		return
	end
	-- Lo que llevas encima no se pierde si te vas: se guarda en tu parcela si cabe.
	for _, carried in session.carry do
		if not carried.mimic and #session.data.items < session.data.slots then
			table.insert(
				session.data.items,
				{ uid = session.data.nextUid, k = carried.item.k, v = carried.item.v, s = carried.item.s, r = 0 }
			)
			session.data.nextUid += 1
		end
	end
	table.clear(session.carry)
end)

Players.PlayerRemoving:Connect(function(player)
	local session = Sessions.get(player)
	if session then
		Tugs.release(session)
		Storm.playerLeft(player)
		Yards.release(player, session.yard)
		Yards.forget(player)
		Carry.forget(player)
		Eye.forget(player)
		Mimics.forget(player)
		Creatures.forget(player)
		Sessions.remove(player)
		Rewards.queueFriends()
	end
end)

Yards.start()
Carry.start()
Flights.start()
Tugs.start()
Shop.start()
Rewards.start()
Boards.start()
Scarecrows.start()
Mimics.start()
Story.start()
Creatures.start()
House.start()
Flights.onTaken = Night.taken
Flights.onGrab = Night.pulled
Storm.onBigOne = function()
	Story.meetAll("Hollow")
end
Storm.onPhase = function(name: string)
	Night.phase(name)
	Omens.phase(name)
	Story.phase(name)
	Chores.phase(name)
	House.phase(name)
end

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

-- Cosas que dependen de dónde pisa cada jugador en su parcela.
local function yardZones(session: Sessions.Session, dt: number)
	local root = Sessions.root(session)
	if not root then
		return
	end
	local p = Layout.yardCFrame(session.yard):PointToObjectSpace(root.Position)
	local jar = p - Layout.JarOffset
	if jar.X * jar.X + jar.Z * jar.Z < 25 and session.data.jar >= 1 then
		Yards.collectJar(session)
	end
	local trainer = p - Layout.TrainerOffset
	local training = trainer.X * trainer.X + trainer.Z * trainer.Z < 25 and not session.flight and not session.tug
	if training then
		session.data.power += Gear.Trainers[session.data.trainer].gain * dt * (1 + 0.5 * session.data.rank)
	end
	if training ~= session.training then
		session.training = training
		session.player:SetAttribute("Training", training)
	end
	Carry.step(session)
end

local tugClock, slowClock, secondClock = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.25)
	tugClock += dt
	while tugClock >= 0.05 do
		tugClock -= 0.05
		Tugs.step(0.05)
	end
	slowClock += dt
	if slowClock >= 0.1 then
		Storm.step()
		Night.step()
		Eye.step(slowClock)
		Flights.step(Eye.state == "open")
		Scarecrows.step(slowClock)
		Omens.step()
		Hours.step()
		Creatures.step(slowClock)
		Chores.step(slowClock)
		House.step(slowClock)
		Story.step()
		for _, session in Sessions.all do
			yardZones(session, slowClock)
		end
		slowClock = 0
	end
	secondClock += dt
	if secondClock >= 0.5 then
		for _, session in Sessions.all do
			local data = session.data
			data.jar += Sessions.income(session) * secondClock
			data.stats.playtime += secondClock
			data.gifts.seconds += secondClock
			Rewards.refreshDay(session)
			if session.dirty then
				Sessions.push(session)
			else
				Net.to(session.player, "tick", data.jar, data.power, data.gifts.seconds)
			end
		end
		secondClock = 0
	end
end)
