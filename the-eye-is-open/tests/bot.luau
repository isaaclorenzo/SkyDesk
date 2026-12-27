--!nocheck
-- Jugador robot: usa el cliente de verdad (puntería, botón, interfaz) y solo simula dedos, piernas y gravedad.
local roblox = require("@lune/roblox")
local E = require("./engine")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Bot = {}
Bot.__index = Bot

function Bot.new(context, options)
	return setmetatable({ c = context, o = options or {}, log = {}, first = {}, holding = false, buyClock = 0, seen = {} }, Bot)
end
function Bot:client(name)
	local m = E.clientSource
	for part in name:gmatch("[^/]+") do m = m:FindFirstChild(part) end
	return E.require(self.c, m)
end
function Bot:shared(name)
	return E.require(self.c, E.service("ReplicatedStorage"):FindFirstChild("Shared"):FindFirstChild(name))
end
function Bot:mark(name)
	if not self.first[name] then self.first[name] = E.now - self.c.joined end
end
function Bot:hold(on)
	if on ~= self.holding then
		self.holding = on
		local Hook = self:client("Hook")
		if on then Hook.press(nil) else Hook.release() end
	end
end
function Bot:click(guiName, text)
	-- Pulsa un botón visible de la interfaz buscándolo por su texto.
	local gui = self.c.player:FindFirstChild("PlayerGui"):FindFirstChild(guiName)
	for _, d in gui:GetDescendants() do
		if d.ClassName == "TextButton" and (d.Text:find(text, 1, true) or d.Name == text) then
			E.fire(d.Activated, self.c)
			return true
		end
	end
	return false
end
function Bot:step(dt)
	if self.c.gone or not self.c.booted then return end
	E.inside(self.c, function() self:_step(dt) end)
end
function Bot:_step(dt)
	local State, World = self:client("State"), self:client("World")
	local p, storm = State.profile, State.storm
	local character = self.c.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not p or not storm or not root then return end
	self:mark("listo")
	local Gear, Layout = self:shared("Gear"), self:shared("Layout")
	local phase = World.phase()
	local center = World.center()
	local yard = Layout.yardCFrame(p.yard)
	-- cámara detrás del jugador mirando al tornado, a media altura
	local range = Gear.Launchers[p.launcher].range
	local toward = (center - root.Position) * Vector3.new(1, 0, 1)
	local direction = if toward.Magnitude > 1 then toward.Unit else Vector3.xAxis
	self.c.camera.CFrame = CFrame.lookAt(root.Position - direction * 14 + Vector3.new(0, 7, 0), root.Position + direction * 60 + Vector3.new(0, math.min(range, 200) * 0.55, 0))

	if State.flying then
		self:mark("vuelo")
		local Flight = self:client("Flight")
		if E.now % 0.4 < dt then self:hold(true) self:hold(false) end
		if Flight.candidate then self:mark("candidato") end
		if State.flightStart and os.clock then
			local v = root.AssemblyLinearVelocity
			if v.Magnitude > 0 then
				v -= Vector3.new(0, 196.2 * dt, 0)
				local pos = root.Position + v * dt
				if pos.Y < 3 then pos = Vector3.new(pos.X, 3, pos.Z) v = Vector3.zero end
				root.CFrame = CFrame.new(pos)
				root.AssemblyLinearVelocity = v
			end
		end
		return
	end
	if root.Position.Y > 3.01 then root.CFrame = CFrame.new(root.Position.X, math.max(3, root.Position.Y - 40 * dt), root.Position.Z) end

	-- El Ojo: un jugador atento suelta y se queda quieto; uno despistado, no.
	if State.eye.state ~= "asleep" and not self.o.reckless and phase.ef > 0 then
		self:mark("primer Ojo")
		self:hold(false)
		return
	end
	-- Los otros dibujos: quien lee las reglas las cumple (con el retraso de una persona).
	local rushing, quiet = nil, false
	if self.o.careful and phase.ef > 0 then
		local all = self:client("Drawings").all
		local goat, lamp, dog = all.Goat, all.Lantern, all.Dog
		if goat and (goat.state == "warn" or goat.state == "listen") then
			self.heard = self.heard or E.now
			if E.now - self.heard > 0.9 then quiet = true end
		else
			self.heard = nil
		end
		if self:client("ui/Book").asking then
			-- Contesta bien nueve de cada diez veces, después de leer.
			self.reading = self.reading or E.now
			if E.now - self.reading > 5 then
				self.reading = nil
				local gui = self.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Book")
				local right = E.noonRight and E.noonRight() or 1
				self:click("Book", "Answer" .. (if math.random() < 0.9 then right else right % 3 + 1))
			end
			return
		end
		if State.doll then rushing = Layout.Well end
		if lamp and lamp.state ~= "gone" then
			local away = (root.Position - lamp.at.Position) * Vector3.new(1, 0, 1)
			if away.Magnitude < 20 then rushing = root.Position + away.Unit * 15 end
		end
		local extra = all.Extra
		if extra and extra.state == "walk" and extra.part:GetAttribute("Target") == self.c.player.UserId then
			local gap = (root.Position - extra.at.Position) * Vector3.new(1, 0, 1)
			if gap.Magnitude < 24 then
				-- Oye el aviso, se da la vuelta, lee el nombre y no le quita la luz de encima.
				self.fake = self.fake or E.now
				if E.now - self.fake > 1.2 then
					self.c.camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 5, 0), extra.at.Position + Vector3.new(0, 4, 0))
					return
				end
			end
		else
			self.fake = nil
		end
		if dog and self:client("Drawings").stare() > 0.5 then self.shy = E.now end
		if self.shy and E.now - self.shy < 1.6 then
			self.c.camera.CFrame *= CFrame.Angles(0, math.rad(70), 0)
		end
	end
	-- THE HOLLOW: quien lee la pantalla lo deja todo (con dos segundos de reacción) y tira de él.
	local boss = nil
	if self.o.careful and phase.ef == 5 then
		for _, e in World.entities do if e.rec.boss then boss = e end end
	end
	self.bossAt = boss and (self.bossAt or E.now) or nil
	if boss and E.now - self.bossAt < 2 then boss = nil end
	local goal = nil
	local carrying = self.c.player:GetAttribute("Carrying") or 0
	if quiet then
		self:hold(false)
	elseif boss and not (State.tug and State.tug.boss) then
		if State.tug then self:client("Hook").letGo() end
		self:hold(false)
		self.c.camera.CFrame = CFrame.lookAt(root.Position - direction * 14 + Vector3.new(0, 7, 0), boss.position)
		goal = center - direction * (self:shared("StormMath").captureRadius(phase.ef) + 30)
		if State.target and State.target.rec.boss and E.now % 0.5 < dt then self:hold(true) end
	elseif State.tug then
		self:mark("primer gancho")
		local tug = State.tug
		if self.o.hopeless then self:hold(true)
		elseif tug.ratio < 0.3 and not tug.boss and tug.pulling and tug.progress == 0 and tug.tension > 0.5 then self:client("Hook").letGo()
		elseif tug.tension > (self.o.skill or 0.82) then self:hold(false)
		elseif tug.tension < 0.12 then self:hold(true) end
	else
		if self.holding then self:hold(false) end
		if carrying > 0 then
			self:mark("primera captura")
			local model = character:FindFirstChild("Carried")
			if model and model:GetAttribute("Mimic") and not self.o.gullible then
				self:mark("impostor")
				self.suspicious = self.suspicious or E.now
				if E.now - self.suspicious > 1.5 then self.suspicious = nil self:click("Hud", "Drop") end
			end
			goal = yard.Position
		elseif phase.ef == 0 then
			-- lluvia: a por lo más cercano
			local best = 1e9
			for _, e in World.entities do
				if e.rec.ground and e.rec.weight <= p.power * 2.5 then
					local d = (e.rec.ground - root.Position).Magnitude
					if d < best then goal, best = e.rec.ground, d end
				end
			end
			goal = goal or (if p.jar > 0 then yard:PointToWorldSpace(Layout.JarOffset) else yard:PointToWorldSpace(Layout.TrainerOffset))
		else
			local StormMath = self:shared("StormMath")
			local nextGear = Gear.Launchers[p.launcher + 1]
			local wants = nextGear and p.cash + p.jar >= nextGear.cost and p.cash < nextGear.cost
			if wants or p.jar > math.max(200, p.cash) then goal = yard:PointToWorldSpace(Layout.JarOffset)
			elseif self.o.suicidal and E.now % 90 < 20 then goal = center
			else
				local flat = -direction
				local keep = StormMath.captureRadius(phase.ef) + 16
				goal = center + flat * keep
				local Hook = self:client("Hook")
				if State.target and E.now % 0.5 < dt then
					local level = Hook.difficulty(State.target.rec.weight)
					if level ~= "heavy" or self.o.hopeless or State.target.rec.boss then self:hold(true) end
				end
			end
		end
	end
	goal = rushing or goal
	-- Jugador prudente: rodea el tornado, se aparta si se acerca y vigila a los espantapájaros.
	if self.o.careful and phase.ef > 0 then
		local danger = self:shared("StormMath").captureRadius(phase.ef) + 9
		local flatRoot = root.Position * Vector3.new(1, 0, 1)
		local out = flatRoot - center * Vector3.new(1, 0, 1)
		if out.Magnitude < danger then
			goal = flatRoot + out.Unit * 20
		elseif goal then
			local way = goal * Vector3.new(1, 0, 1) - flatRoot
			local along = math.clamp((-out):Dot(way.Unit), 0, way.Magnitude)
			local miss = (flatRoot + way.Unit * along - center * Vector3.new(1, 0, 1))
			if way.Magnitude > 1 and along > 0 and miss.Magnitude < danger then
				local side = Vector3.new(-out.Z, 0, out.X).Unit
				if side:Dot(way) < 0 then side = -side end
				goal = flatRoot + side * 20 + out.Unit * 4
			end
		end
		local monsters = E.service("Workspace"):FindFirstChild("Monsters")
		for _, model in monsters and monsters:GetChildren() or {} do
			local at = model.PrimaryPart.Position
			local gap = (at - root.Position) * Vector3.new(1, 0, 1)
			if model:GetAttribute("Target") == self.c.player.UserId and gap.Magnitude < 30 then
				-- Lo mira un momento de vez en cuando, y si está encima se marcha
				if E.now % 3 < 1.2 or gap.Magnitude < 14 then
					self.c.camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 5, 0), at + Vector3.new(0, 5, 0))
				end
				if gap.Magnitude < 14 then goal = flatRoot - gap.Unit * 15 end
			end
		end
	end
	if goal then
		local delta = (goal - root.Position) * Vector3.new(1, 0, 1)
		local stepLength = math.min(delta.Magnitude, humanoid.WalkSpeed * dt)
		if delta.Magnitude > 0.5 then root.CFrame += delta.Unit * stepLength end
	end

	-- compras y premios
	self.buyClock += dt
	if self.buyClock > 2 and not State.tug then
		self.buyClock = 0
		local Net, Config, Quests = self:shared("Net"), self:shared("Config"), self:shared("Quests")
		local nextGear, nextTrainer = Gear.Launchers[p.launcher + 1], Gear.Trainers[p.trainer + 1]
		if #p.items >= p.slots and p.slots < Config.MaxSlots and p.cash >= Gear.slotCost(p.slots, Config.StartSlots) then Net.toServer("yard", "slot")
		elseif nextGear and p.cash >= nextGear.cost then
			if self.o.ui then
				self:click("Hud", "Gear")
				self.pendingClick = "$"
			else Net.toServer("yard", "launcher") end
			self:mark("primera mejora")
		elseif nextTrainer and p.cash >= nextTrainer.cost * 2 then Net.toServer("yard", "trainer") end
		if p.daily.day ~= Quests.day(E.epoch + math.floor(E.now)) then Net.toServer("claim", "daily") end
		for i, q in Quests.forDay(p.quests.day) do
			if p.quests.progress[i] >= q.goal and not p.quests.claimed[i] then Net.toServer("claim", "quest", i) end
		end
		local gift = Quests.Gifts[p.gifts.claimed + 1]
		if gift and p.gifts.seconds >= gift.at * 60 then Net.toServer("claim", "gift") end
		-- parcela llena: aceptar el cambio o vender
		local popups = self.c.player:FindFirstChild("PlayerGui"):FindFirstChild("Popups")
		if popups and not self:click("Popups", "SWAP WITH") then self:click("Popups", "SELL THE NEW ONE") end
		self:click("Popups", "IT'S IN MY CASH JAR!")
	elseif self.pendingClick and self.buyClock > 1 then
		self:click("Panels", self.pendingClick)
		self.pendingClick = nil
		self:client("ui/Panels").close()
	end
end
return Bot
