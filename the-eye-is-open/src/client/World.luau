--!strict
-- Dibuja el tornado y todo lo que lleva dentro. Las posiciones se calculan aquí con la misma fórmula del servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Items)
local Storms = require(Shared.Storms)
local StormMath = require(Shared.StormMath)
local ItemVisual = require(Shared.ItemVisual)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)
local Ink = require(script.Parent.Ink)

export type Entity = {
	rec: any,
	model: Model,
	root: BasePart,
	orbit: StormMath.OrbitItem,
	lag: number,
	born: number,
	progress: number,
	position: Vector3,
	extent: number,
	fallFrom: Vector3?,
	fallAt: number,
	landed: boolean,
	pillar: BasePart?,
	spin: number,
	red: boolean?,
}

local World = {}
local entities: { [number]: Entity } = {}
World.entities = entities

local localPlayer = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Storm"
folder.Parent = Workspace
-- Todo lo que gira va en un mismo modelo: un único contorno de tinta para todos.
local loot = Instance.new("Model")
loot.Name = "Loot"
loot.Parent = folder

-- Lo pequeño se ve ampliado dentro del embudo para distinguirlo desde lejos.
local BAND_SCALE = { 1.7, 1.5, 1.25, 1.1, 1.05, 1.05 }

-- Papel: te ignora. Rojo: te está viendo.
World.EyeColor = Color3.fromHex("FFF4DA")
World.MimicColor = Ink.Red
-- Lo que gira de noche conserva un rastro de color, para reconocerlo; las variantes lo conservan entero.
local TRACE = 0.36
local function nightfall(model: Model, rec: any)
	ItemVisual.glow(model, World.EyeColor)
	if not rec.v then
		Ink.wash(model, TRACE)
	end
end

function World.now(): number
	return Workspace:GetServerTimeNow()
end

function World.phase(): (Storms.Phase, number, number)
	local _, t = Storms.cycleAt(World.now())
	local phase, left = Storms.phaseAt(t)
	return phase, left, t
end

function World.center(): Vector3
	local storm = State.storm
	if not storm then
		return Vector3.zero
	end
	return StormMath.center(World.now(), storm.seed, storm.rescue)
end

---------------------------------------------------------------- Embudo
local RINGS = 15
local SLABS = 9
local funnel: { { root: BasePart, h: number, spin: number } } = {}
local funnelFolder = Instance.new("Folder")
funnelFolder.Name = "Funnel"
funnelFolder.Parent = folder
local funnelEf = -1
local funnelType = ""
local appear = 0 -- 0 invisible, 1 completo
local funnelParts: { { part: BasePart, tr: number } } = {}
local dustPart: BasePart? = nil
local edgePart: BasePart? = nil

local function ghost(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

-- El polvo llega justo hasta donde el tornado te atrapa: «fuera del polvo» es verdad al pie de la letra.
local function dustSize(ef: number): Vector3
	local across = StormMath.captureRadius(math.max(1, ef)) * 2
	return Vector3.new(across, 2, across)
end
-- Mancha de tinta roja en el suelo: quien la pisa, vuela. Crece con la noche y con el peligro.
local function edgeSize(ef: number): Vector3
	local across = StormMath.captureRadius(math.max(1, ef)) * 2
	return Vector3.new(0.2, across, across)
end

local function buildFunnel(ef: number, stormId: string)
	funnelFolder:ClearAllChildren()
	table.clear(funnel)
	table.clear(funnelParts)
	dustPart, edgePart = nil, nil
	if ef == 0 then
		return
	end
	local def = Storms.Types[stormId]
	for i = 1, RINGS do
		local f = (i - 1) / (RINGS - 1)
		local h = 3 + f ^ 1.15 * (StormMath.TopHeight - 6)
		local radius = StormMath.funnelRadius(h, ef)
		local root = Instance.new("Part")
		root.Name = "Ring"
		root.Size = Vector3.one
		root.Transparency = 1
		root.Anchored = true
		ghost(root)
		root.CFrame = CFrame.new(0, h, 0)
		local slabHeight = (StormMath.TopHeight / RINGS) * (0.75 + f * 0.7)
		for s = 1, SLABS do
			local angle = s / SLABS * math.pi * 2 + i * 0.5
			local slab = Instance.new("Part")
			slab.Name = "Slab"
			slab.Size = Vector3.new(radius * 2 * math.pi / SLABS * 0.8, slabHeight, 1.4 + f * 3)
			-- Tiras de tinta, y una de cada cinco con el color de esa noche.
			local accent = (s * 2 + i) % 5 == 0
			slab.Material = if accent and (stormId == "Fire" or stormId == "Galaxy")
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
			slab.Color = if accent then def.funnel2 elseif (s + i) % 3 == 0 then def.funnel else Ink.Black
			if slab.Material ~= Enum.Material.Neon then
				Vfx.dress(slab, Enum.Material.Fabric, "Straw") -- pinceladas a lo largo de la tira
			end
			ghost(slab)
			slab.Massless = true
			local tr = 0.04 + f * 0.08 + (s % 2) * 0.05
			slab.Transparency = 1
			local weld = Instance.new("Weld")
			weld.Part0 = root
			weld.Part1 = slab
			-- Inclinadas hacia fuera y ladeadas: dan sensación de giro.
			weld.C0 = CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, -radius)
				* CFrame.Angles(math.rad(-12), 0, math.rad(14))
			weld.Parent = slab
			slab.Parent = root
			table.insert(funnelParts, { part = slab, tr = tr })
		end
		root.Parent = funnelFolder
		table.insert(funnel, { root = root, h = h, spin = 3.4 - f * 2.2 })
	end
	-- Lo que arrastra: dos cilindros invisibles que giran con el embudo, con las partículas cosidas a ellos.
	for i, row in
		{ { 8, "Scrap", 1.6, Vfx.Paper }, { 22, "Leaf", 1.7, def.funnel2 }, { 52, "Scrap", 2.2, def.funnel2 } }
	do
		local radius = StormMath.funnelRadius(row[1] :: number, ef) * 1.25
		local root = Instance.new("Part")
		root.Name = "Debris"
		root.Size = Vector3.new(radius * 2, 14, radius * 2)
		root.Transparency = 1
		root.Anchored = true
		ghost(root)
		local hold =
			Vfx.hold(row[2] :: string, root, 9 + ef * 3, { scale = row[3] :: number, color = row[4] :: Color3 })
		if hold then
			local emitter = hold.emitter
			emitter.Shape = Enum.ParticleEmitterShape.Cylinder
			emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			emitter.LockedToPart = true
			emitter.WindAffectsDrag = false
			emitter.Speed = NumberRange.new(2, 7)
			emitter.Acceleration = Vector3.new(0, 4, 0)
			hold.reach = 420
		end
		root.Parent = funnelFolder
		table.insert(funnel, { root = root, h = row[1] :: number, spin = 2.6 - i * 0.4 })
	end
	-- Polvo a ras de suelo
	local base = Instance.new("Part")
	base.Name = "Dust"
	base.Size = dustSize(ef)
	base.Transparency = 1
	base.Anchored = true
	ghost(base)
	base.Parent = funnelFolder
	dustPart = base
	Vfx.hold("Storm", base, 18 + ef * 7, { color = def.funnel2, to = def.funnel, scale = 0.9 + ef * 0.08 })
	local edge = Instance.new("Part")
	edge.Name = "Edge"
	edge.Shape = Enum.PartType.Cylinder
	edge.Size = edgeSize(ef)
	edge.Color = Ink.Red
	edge.Material = Enum.Material.SmoothPlastic
	edge.Transparency = 1
	edge.Anchored = true
	ghost(edge)
	edge.Parent = funnelFolder
	edgePart = edge
	table.insert(funnelParts, { part = edge, tr = 0.6 })
end

---------------------------------------------------------------- Cielo
local clouds: { BasePart } = {}
local function buildClouds()
	for i = 1, 9 do
		local cloud = Instance.new("Part")
		cloud.Name = "Cloud"
		cloud.Anchored = true
		ghost(cloud)
		local angle = i / 9 * math.pi * 2
		local reach = if i == 9 then 0 else 85
		cloud.Size = Vector3.new(170, 40 + (i % 3) * 14, 170)
		cloud.Position = Vector3.new(math.cos(angle) * reach, 285 + (i % 4) * 9, math.sin(angle) * reach)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = cloud
		cloud.Color = Color3.fromHex("6C7F8E")
		cloud.Transparency = 0.08
		cloud.Parent = folder
		table.insert(clouds, cloud)
	end
end

-- La luz del cielo la lleva Night; aquí solo se tiñen las nubes.
local function applyClouds(stormId: string, ef: number)
	local def = Storms.Types[stormId]
	local info = TweenInfo.new(5, Enum.EasingStyle.Sine)
	for _, cloud in clouds do
		TweenService:Create(cloud, info, {
			Color = if ef == 0 then Color3.fromHex("FBF3DC") else def.funnel,
			Transparency = if ef == 0 then 0.25 else 0.02,
		}):Play()
	end
end

---------------------------------------------------------------- Objetos
-- En móviles, lo que se ve de lejos va sin adornos: una cuarta parte menos de piezas y no se nota.
function World.lite(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function rarityColor(kind: string): Color3
	return Items.RarityColor[Items.ById[kind].rarity]
end

local function add(rec: any)
	if entities[rec.id] then
		return
	end
	local def = Items.ById[rec.k]
	if not def then
		return
	end
	-- THE BIG ONE mide siempre unos 62 studs, sea lo que sea: tiene que dar risa y miedo a la vez.
	local model = if rec.boss
		then ItemVisual.create(rec.k, rec.v, 1, 1000, 62)
		else ItemVisual.create(rec.k, rec.v, rec.s, BAND_SCALE[def.band])
	model.Name = "Item" .. rec.id
	if not rec.boss and World.lite() then
		ItemVisual.strip(model)
	end
	local root = model.PrimaryPart :: BasePart
	if rec.boss then
		ItemVisual.hollow(model, Ink.Red, Ink.Black)
		ItemVisual.jaws(model, Ink.Red)
		local ember = Instance.new("PointLight")
		ember.Color = Color3.fromHex("FF5A2A")
		ember.Range = 60
		ember.Brightness = 3
		ember.Parent = root
		-- Humea y gotea
		Vfx.hold("Smoke", root, 7, { color = Ink.Black, scale = 5 })
		Vfx.hold("Tear", root, 5, { color = Ink.Black, scale = 1.6 })
	elseif World.phase().ef > 0 then
		nightfall(model, rec)
	end
	local extent = (model:GetAttribute("Extent") :: Vector3).Magnitude / 2
	local entity: Entity = {
		rec = rec,
		model = model,
		root = root,
		orbit = { id = rec.id, r = rec.r, h = rec.h, w = rec.w, a = rec.a },
		lag = 0,
		born = os.clock(),
		progress = 0,
		position = Vector3.new(0, rec.h, 0),
		extent = extent,
		fallFrom = nil,
		fallAt = 0,
		landed = false,
		pillar = nil,
		spin = math.random() * 6,
	}
	if rec.rescue == localPlayer.UserId or rec.boss then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = if rec.boss then Ink.Red else Ink.Butter
		highlight.Parent = model
	end
	if Items.isSpecial(rec) and not rec.boss and not rec.rescue then
		-- Baliza: se ve desde cualquier parcela.
		local beacon = Instance.new("BillboardGui")
		beacon.Name = "Beacon"
		beacon.Size = UDim2.fromOffset(260, 50)
		beacon.StudsOffsetWorldSpace = Vector3.new(0, extent + 4, 0)
		beacon.AlwaysOnTop = true
		beacon.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = Font.new(Font.fromEnum(Enum.Font.GrenzeGotisch).Family, Enum.FontWeight.Bold)
		label.TextSize = 28
		label.TextColor3 = rarityColor(rec.k)
		label.Text = "✨ " .. string.upper(Items.nameOf(rec)) .. "\n▼"
		local outline = Instance.new("UIStroke")
		outline.Color = Ink.Black
		outline.Thickness = 2.5
		outline.Parent = label
		label.Parent = beacon
		beacon.Parent = root
	end
	-- Los que llevan su propio contorno van fuera del grupo: dos contornos a la vez se estorban.
	model.Parent = if model:FindFirstChildOfClass("Highlight") then folder else loot
	entities[rec.id] = entity
	if rec.ground then
		World.fall(rec.id, rec.ground, rec.landsAt)
	end
end

function World.fall(id: number, ground: Vector3, landsAt: number)
	local entity = entities[id]
	if entity then
		entity.rec.ground = ground
		entity.rec.landsAt = landsAt
		entity.fallFrom = entity.position
		entity.fallAt = World.now()
	end
end

local function remove(id: number, reason: string)
	local entity = entities[id]
	if not entity then
		return
	end
	entities[id] = nil
	if reason == "caught" or reason == "picked" or reason == "rescued" then
		local size = math.clamp(entity.extent / 5, 0.7, 2.4)
		Vfx.cheer(entity.position, size, rarityColor(entity.rec.k))
		Vfx.at("Leaf", entity.position, 4, { scale = size })
	elseif reason == "bigone" then
		-- THE HOLLOW se deshace en tinta y devuelve todo el papel que se había tragado.
		Vfx.blot(entity.position, 6)
		Vfx.at("Scrap", entity.position, 60, { scale = 3 })
		Vfx.at("Spark", entity.position, 40, { scale = 3 })
		Vfx.thud(entity.position * Vector3.new(1, 0, 1), 6, Vfx.Dust)
		Fx.flash(entity.position, Color3.fromHex("FFE9B0"), 60, 1.2)
		Fx.shake(2.4)
		Fx.play("Thunder")
	end
	entity.model:Destroy()
	if entity.pillar then
		entity.pillar:Destroy()
	end
end

local function pillarFor(entity: Entity): BasePart
	local pillar = Instance.new("Part")
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(60, 1.6, 1.6)
	pillar.CFrame = CFrame.new(entity.rec.ground + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Anchored = true
	ghost(pillar)
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 0.55
	pillar.Color = rarityColor(entity.rec.k)
	pillar.Parent = folder
	return pillar
end

local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}

local function step(dt: number)
	local storm = State.storm
	if not storm then
		return
	end
	local now = World.now()
	local phase = World.phase()
	local center = World.center()
	local eye = State.eye.state
	table.clear(movedParts)
	table.clear(movedFrames)

	if phase.ef ~= funnelEf or storm.type ~= funnelType then
		funnelEf, funnelType = phase.ef, storm.type
		buildFunnel(phase.ef, storm.type)
		applyClouds(storm.type, phase.ef)
		for _, entity in entities do
			if phase.ef > 0 and not entity.rec.boss and not entity.rec.ground then
				nightfall(entity.model, entity.rec)
			end
		end
		appear = if phase.ef <= 1 then 0 else 0.6
		State.fire("phase", phase, storm.type)
	end
	if #funnel > 0 then
		if appear < 1 then
			appear = math.min(1, appear + dt * 0.5)
			for _, entry in funnelParts do
				entry.part.Transparency = 1 - (1 - entry.tr) * appear
			end
		end
		for i, ring in funnel do
			table.insert(movedParts, ring.root)
			table.insert(
				movedFrames,
				CFrame.new(center + StormMath.sway(now, ring.h) + Vector3.new(0, ring.h * (0.35 + appear * 0.65), 0))
					* CFrame.Angles(0, -(now * ring.spin + i) % (math.pi * 2), 0)
			)
		end
		if dustPart then
			table.insert(movedParts, dustPart)
			table.insert(movedFrames, CFrame.new(center + Vector3.new(0, 1.5, 0)))
		end
		if edgePart then
			table.insert(movedParts, edgePart)
			table.insert(movedFrames, CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)))
		end
	end

	for _, entity in entities do
		local rec = entity.rec
		local position: Vector3
		if rec.ground then
			local from = entity.fallFrom or (rec.ground + Vector3.new(0, 200, 0))
			local f = math.clamp((now - entity.fallAt) / math.max(0.1, rec.landsAt - entity.fallAt), 0, 1)
			local rest = rec.ground + Vector3.new(0, (entity.model:GetAttribute("Half") :: number) + 0.3, 0)
			position = Vector3.new(
				from.X + (rest.X - from.X) * f,
				from.Y + (rest.Y - from.Y) * f * f,
				from.Z + (rest.Z - from.Z) * f
			)
			if f >= 1 then
				if not entity.landed then
					entity.landed = true
					ItemVisual.glow(entity.model, nil) -- al amanecer vuelven a ser adorables
					Ink.restore(entity.model)
					entity.pillar = pillarFor(entity)
					Vfx.thud(rec.ground, math.clamp(entity.extent / 6, 0.5, 2.5), Vfx.Dust)
					Vfx.at("Spark", rest, 5, { color = rarityColor(rec.k) })
				end
				position += Vector3.new(0, 1 + math.sin(now * 3 + rec.id) * 0.6, 0)
			end
		else
			local tug = rec.tug
			if tug then
				entity.lag += rec.w * dt * (if rec.boss then 0.4 else 0.85)
			elseif entity.lag ~= 0 then
				entity.lag *= math.max(0, 1 - dt * 1.5)
			end
			entity.orbit.a = rec.a - entity.lag
			position = center + StormMath.itemOffset(entity.orbit, now)
			-- Al nacer, sube desde el suelo.
			local age = os.clock() - entity.born
			if age < 1.6 then
				local f = StormMath.smooth(age / 1.6)
				position = Vector3.new(center.X, 0, center.Z):Lerp(position, f)
			end
			local goal = if tug then tug.progress else 0
			entity.progress += (goal - entity.progress) * math.min(1, dt * 8)
			if entity.progress > 0.01 and tug and tug.puller then
				local character = tug.puller.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local pull = if rec.boss then 0.35 else 1
					position =
						position:Lerp(root.Position + Vector3.new(0, 9, 0), StormMath.smooth(entity.progress) * pull)
				end
			end
			if tug and tug.pulling then
				-- Forcejeo
				position += Vector3.new(math.noise(now * 9, rec.id), math.noise(now * 9, rec.id + 50), 0) * 2.2
			end
		end
		entity.position = position
		-- La mirada del impostor: medio segundo en rojo cada varios segundos. Hay que fijarse.
		if rec.mimic then
			local red = (now + rec.mimic) % 4.5 < 0.55
			if red ~= entity.red then
				entity.red = red
				ItemVisual.glow(
					entity.model,
					if red then World.MimicColor elseif rec.ground then nil else World.EyeColor
				)
			end
		end
		local t = now * 0.9 + entity.spin
		local tilt = if rec.ground then 0 else 1
		table.insert(movedParts, entity.root)
		if rec.boss then
			-- THE HOLLOW no gira: te mira, estés donde estés.
			local eyeAt = Workspace.CurrentCamera.CFrame.Position
			table.insert(
				movedFrames,
				CFrame.lookAt(position, Vector3.new(eyeAt.X, position.Y - 18, eyeAt.Z))
					* CFrame.Angles(0, math.sin(t * 0.8) * 0.12, math.sin(t * 1.3) * 0.14)
			)
			continue
		end
		table.insert(
			movedFrames,
			CFrame.new(position)
				* CFrame.Angles(math.sin(t * 1.3) * 0.45 * tilt, t % (math.pi * 2), math.cos(t) * 0.4 * tilt)
		)
	end
	Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)

	-- Ambiente cerca del embudo
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and phase.ef > 0 then
		local distance = ((root.Position - center) * Vector3.new(1, 0, 1)).Magnitude
		local close = math.clamp(1 - (distance - 15) / 110, 0, 1)
		Fx.rumble(close * close * (0.1 + phase.ef * 0.045))
		-- Cuando se despierta, todo se calla: el silencio es el aviso.
		Fx.loop("Wind", if eye == "asleep" then 0.1 + close * 0.6 else 0, nil, 0.15)
	else
		Fx.rumble(0)
		Fx.loop("Wind", 0.03)
	end
	local night = phase.ef > 0
	Fx.loop("Music", if night then (if eye == "asleep" then 0.1 else 0) else 0.35, if night then 0.5 else 1)
	Fx.loop("Night", if not night then 0 elseif eye == "asleep" then 0.45 else 0, nil, 0.15)
	Fx.loop("Siren", if storm.rescue and eye == "asleep" then 0.12 else 0)
end

---------------------------------------------------------------- Viento que te empuja
local function wind(dt: number)
	local storm = State.storm
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not storm or not root or State.flying then
		return
	end
	local phase = World.phase()
	if phase.ef == 0 or State.eye.state == "open" then
		return -- en el Ojo no hay viento: quedarse quieto siempre es seguro
	end
	local offset = (World.center() - root.Position) * Vector3.new(1, 0, 1)
	local distance = offset.Magnitude
	local reach = StormMath.windRadius(phase.ef)
	if distance < reach and distance > 1 then
		local strength = (1 - distance / reach) ^ 1.4 * (4 + phase.ef * 2.4)
		local tangent = Vector3.new(-offset.Z, 0, offset.X)
		root.CFrame += (offset + tangent * 0.6).Unit * strength * dt
	end
end

-- Saca a uno del grupo mientras lleva un contorno propio (el del gancho) y lo devuelve después.
local apart: Model? = nil
function World.single(model: Model?)
	if apart ~= model then
		if apart and apart.Parent == folder and not apart:FindFirstChildOfClass("Highlight") then
			apart.Parent = loot
		end
		apart = model
		if model and model.Parent == loot then
			model.Parent = folder
		end
	end
end

function World.start()
	local function heat()
		StormMath.heat = (Workspace:GetAttribute("Heat") :: number?) or 0
	end
	heat()
	Workspace:GetAttributeChangedSignal("Heat"):Connect(function()
		heat()
		-- El polvo marca justo hasta dónde te atrapa.
		if dustPart then
			dustPart.Size = dustSize(World.phase().ef)
		end
		if edgePart then
			edgePart.Size = edgeSize(World.phase().ef)
		end
	end)
	buildClouds()
	Net.on("storm", function(state)
		State.storm = state
		State.fire("storm", state)
	end)
	Net.on("items", function(list)
		for _, rec in list do
			add(rec)
		end
	end)
	Net.on("item", add)
	Net.on("gone", remove)
	Net.on("fall", World.fall)
	Net.on("zap", function(id: number)
		local entity = entities[id]
		if not entity then
			return
		end
		local rec = entity.rec
		rec.v = "Charged"
		Fx.bolt(entity.position)
		Fx.shake(0.5)
		Fx.play("Thunder", 0.9 + math.random() * 0.3, 0.7)
		-- Cambia el modelo por su versión eléctrica conservando el sitio.
		local model = ItemVisual.create(rec.k, "Charged", rec.s, BAND_SCALE[Items.ById[rec.k].band])
		model.Name = entity.model.Name
		model:PivotTo(entity.root.CFrame)
		entity.model:Destroy()
		entity.model = model
		entity.root = model.PrimaryPart :: BasePart
		ItemVisual.glow(model, World.EyeColor)
		model.Parent = loot
	end)
	Ink.outline(loot)
	RunService.PreRender:Connect(step)
	RunService.Heartbeat:Connect(wind)
end

World.rarityColor = rarityColor
return World
