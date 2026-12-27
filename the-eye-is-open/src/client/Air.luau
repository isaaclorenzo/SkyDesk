--!strict
-- Lo que flota: hojas y polen de día; de noche, lo que toque según la tormenta (papeles, brasas, nieve, confeti…).
-- También los pequeños detalles del mundo: chimenea, polillas en los faroles, polvo al correr, cosas que se posan.
-- Y una regla de miedo: cuando el Ojo se abre, todo lo que está en el aire se queda quieto. Tú también deberías.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Vfx = require(script.Parent.Vfx)
local Ink = require(script.Parent.Ink)

local Air = {}
local player = Players.LocalPlayer
local rgb = Color3.fromHex

local function ghost(name: string, size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = Workspace
	return part
end

---------------------------------------------------------------- Qué hay en el aire
-- { receta, cuántas por segundo, color, segundo color, tamaño, caída (negativa: sube) }
type Floating = { string | number | Color3 }
local PAPER, AUTUMN = Vfx.Paper, rgb("D9803A")
local DAY: { Floating } = {
	{ "Leaf", 2.2, rgb("A9BC4E"), AUTUMN, 1, 3 },
	{ "Glint", 3, rgb("FFF1C4"), PAPER, 0.5, -0.4 },
}
local NIGHT: { [string]: { Floating } } = {
	Normal = { { "Scrap", 5, PAPER, rgb("CDBC94"), 1, 3 }, { "Leaf", 3, rgb("5A4632"), Vfx.Ink, 1, 4 } },
	Fire = { { "Ember", 12, rgb("FFB347"), rgb("E5532D"), 1.1, -4 }, { "Scrap", 3, rgb("3B3028"), Vfx.Ink, 1, -1 } },
	Ice = { { "Glint", 20, rgb("F2FAFF"), rgb("B9DDF2"), 0.8, 6 }, { "Leaf", 1.5, rgb("8FA9B8"), PAPER, 0.9, 5 } },
	Candy = { { "Scrap", 7, rgb("E8628E"), rgb("F2C24A"), 0.9, 4 }, { "Scrap", 5, rgb("6FB6A8"), PAPER, 0.8, 4 } },
	Galaxy = { { "Glint", 14, rgb("B79BFF"), rgb("F2B8FF"), 0.9, -2 }, { "Scrap", 3, rgb("4A3A78"), Vfx.Ink, 1, -2 } },
}

local cloud: BasePart
local current: { any } = {}
local shown = ""
local function fill(kind: string)
	if shown == kind then
		return
	end
	shown = kind
	-- Los de antes dejan de salir, pero lo que ya vuela termina su camino.
	for _, entry in current do
		local hold = entry.hold
		Vfx.power(hold, 0)
		task.delay(6, function()
			hold.emitter:Destroy()
		end)
	end
	table.clear(current)
	local list = if kind == "Day" then DAY else NIGHT[kind] or NIGHT.Normal
	for _, row in list do
		local hold = Vfx.hold(
			row[1] :: string,
			cloud,
			row[2] :: number,
			{ color = row[3] :: Color3, to = row[4] :: Color3, scale = (row[5] :: number) * 1.5 }
		)
		if hold then
			local emitter = hold.emitter
			emitter.Lifetime = NumberRange.new(5, 8)
			emitter.Speed = NumberRange.new(1, 4)
			emitter.SpreadAngle = Vector2.new(180, 180)
			emitter.Drag = 0.7
			emitter.WindAffectsDrag = true
			table.insert(current, { hold = hold, fall = row[6] })
		end
	end
end

---------------------------------------------------------------- Detalles del mapa
local function find(name: string): Instance?
	local map = Workspace:WaitForChild("Map")
	return map:WaitForChild("Scenery"):WaitForChild(name, 20)
end
local smokes: { any } = {}
local function chimney()
	-- La casa lleva años vacía. La chimenea, no.
	local house = find("House")
	local crown: BasePart? = nil
	for _, part in if house then house:GetChildren() else {} do
		if part:IsA("BasePart") and part.Name == "Part" and part.Position.Y > 25 and part.Position.Y < 26.2 then
			if part.Size.X < 4 and part.Size.Z < 4 and part.Size.Y < 1 then
				crown = part
			end
		end
	end
	if crown then
		local mouth = ghost("Chimney", Vector3.new(1.6, 0.2, 1.6))
		mouth.CFrame = CFrame.new(crown.Position + Vector3.new(0, 0.6, 0))
		table.insert(smokes, Vfx.hold("Smoke", mouth, 1.6, { scale = 1.3 }))
	end
end

type Moth = { yard: Instance, hold: any, lamp: BasePart }
local moths: { Moth } = {}
local function lamps()
	local yards = Workspace:WaitForChild("Map"):WaitForChild("Yards")
	for index = 1, Config.MaxPlayers do
		local yard = yards:WaitForChild("Yard" .. index)
		local here: { BasePart } = {}
		for _, part in yard:GetDescendants() do
			if part:IsA("BasePart") and part.Name == "Lamp" then
				table.insert(here, part)
				local hold = Vfx.hold("Glint", part, 2.5, { color = rgb("FFE9B0"), scale = 0.55 })
				if hold then
					hold.emitter.Speed = NumberRange.new(2, 5)
					hold.emitter.Drag = 1.5
					Vfx.power(hold, 0)
					table.insert(moths, { yard = yard, hold = hold, lamp = part })
				end
			end
		end
		yard:GetAttributeChangedSignal("Dark"):Connect(function()
			for _, lamp in here do
				if yard:GetAttribute("Dark") then
					Vfx.at("Spark", lamp.Position, 7, { scale = 0.8 })
					Vfx.at("Smoke", lamp.Position, 4, { scale = 0.7, color = rgb("5A5048") })
				else
					Vfx.at("Spark", lamp.Position, 5, { scale = 0.6 })
				end
			end
		end)
	end
end

local function settled()
	-- Lo que llega a una parcela se posa con peso. Lo que ya estaba al entrar, no.
	local since = os.clock()
	CollectionService:GetInstanceAddedSignal("YardItem"):Connect(function(model)
		if os.clock() - since < 6 or not model:IsA("Model") then
			return
		end
		task.wait(0.1)
		if model.Parent then
			local half = (model:GetAttribute("Half") :: number?) or 2
			local extent = (model:GetAttribute("Extent") :: Vector3?) or Vector3.one * 4
			local foot = model:GetPivot().Position - Vector3.new(0, half, 0)
			Vfx.thud(foot, math.clamp(math.max(extent.X, extent.Z) / 7, 0.4, 2), Vfx.Dust)
		end
	end)
end

---------------------------------------------------------------- Lluvia de tinta
-- Trazos finos alrededor de la cámara, no partículas: así, cuando el Ojo se abre, cada gota se para en el aire.
local DROP, SPREAD, TALL = Vector3.new(0.06, 3.8, 0.06), 40, 44
local drops: { BasePart } = {}
local falling: { Vector3 } = {} -- dónde va cada una, dentro de una caja que se repite
local wetness = 0 -- 0 seco, 1 chaparrón
local frames: { CFrame } = {}
local function pour(dt: number, goal: number, camera: Camera, wind: Vector3, stopped: boolean, line: Color3)
	wetness += math.clamp(goal - wetness, -dt * 0.4, dt * 0.25)
	if wetness <= 0 and #drops > 0 and drops[1].Parent == nil then
		return
	end
	if #drops == 0 then
		if wetness <= 0 then
			return
		end
		local dice = Random.new(3)
		for i = 1, if World.lite() then 44 else 110 do
			local part = ghost("Rain", DROP)
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			drops[i] = part
			falling[i] = Vector3.new(dice:NextNumber(), dice:NextNumber(), dice:NextNumber())
			frames[i] = CFrame.new()
		end
	end
	local slant = Vector3.new(wind.X, -95, wind.Z)
	local tilt = CFrame.lookAt(Vector3.zero, slant) * CFrame.Angles(math.rad(90), 0, 0)
	local eye = camera.CFrame.Position
	local shown = math.floor(#drops * wetness + 0.5)
	for i, part in drops do
		part.Parent = if wetness > 0 then Workspace else nil
		part.Transparency = if i <= shown then 0.35 else 1
		part.Color = line
		if not stopped then
			falling[i] += slant * dt / Vector3.new(SPREAD * 2, TALL, SPREAD * 2)
		end
		-- La caja va con la cámara, pero cada gota se queda en su sitio del mundo.
		local f = falling[i] - eye / Vector3.new(SPREAD * 2, TALL, SPREAD * 2)
		f = Vector3.new(f.X % 1 - 0.5, f.Y % 1 - 0.5, f.Z % 1 - 0.5)
		local at = eye + f * Vector3.new(SPREAD * 2, TALL, SPREAD * 2)
		-- Ni bajo tierra ni pegada al ojo, que parecería un poste.
		local hidden = at.Y < 0.5 or (at - eye).Magnitude < 9
		frames[i] = tilt + (if hidden then Vector3.new(at.X, -50, at.Z) else at)
	end
	Workspace:BulkMoveTo(drops, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- Bucle
function Air.start()
	cloud = ghost("Air", Vector3.new(96, 40, 96))
	local ground = ghost("GroundMist", Vector3.new(170, 1, 170))
	local gusts = ghost("Gusts", Vector3.new(46, 22, 46))
	local mist = Vfx.hold("Mist", ground, 5)
	local gust = Vfx.hold("Gust", gusts, 14)
	Vfx.power(mist, 0)
	Vfx.power(gust, 0)
	task.spawn(chimney)
	task.spawn(lamps)
	settled()

	local slow, stride = 0, 0
	local frozen = false
	local last = Vector3.zero
	RunService.Heartbeat:Connect(function(dt)
		local storm = State.storm
		local camera = Workspace.CurrentCamera
		if not storm or not camera then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- Polvo al correr
		if root and not State.flying and not State.indoors then
			local moved = (root.Position - last) * Vector3.new(1, 0, 1)
			last = root.Position
			if moved.Magnitude < 8 then
				stride += moved.Magnitude
			end
			local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
			if stride > 6.5 then
				stride = 0
				if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
					Vfx.at("Step", root.Position - Vector3.new(0, 2.7, 0), 1)
				end
			end
		end

		do
			-- Llueve de cuatro a seis y mientras escampa. Y siempre que truena.
			local now = World.phase()
			local hour = State.hour
			local thunder = hour and hour.hour.id == "Thunder" and World.now() < hour.ends
			local goal = if State.indoors
				then 0
				elseif now.ef >= 5 or thunder then 1
				elseif now.ef == 4 then 0.35
				elseif now.name == "Rain" then 0.6
				else 0
			pour(dt, goal, camera, Workspace.GlobalWind, State.eye.state == "open", Ink.line)
		end

		slow += dt
		if slow < 0.15 then
			return
		end
		slow = 0
		local phase = World.phase()
		if State.indoors then
			-- En el desván no corre el aire.
			for _, entry in current do
				Vfx.power(entry.hold, 0)
			end
			Vfx.power(mist, 0)
			Vfx.power(gust, 0)
			return
		end
		local night = phase.ef > 0
		local open = State.eye.state == "open"
		fill(if night then storm.type else "Day")

		local look = camera.CFrame
		local focus = look.Position + look.LookVector * 30
		cloud.CFrame = CFrame.new(focus.X, math.max(20, focus.Y + 4), focus.Z)
		ground.CFrame = CFrame.new(focus.X, 1.5, focus.Z)

		-- El viento da vueltas alrededor de la tormenta y tira hacia ella.
		local away = (focus - World.center()) * Vector3.new(1, 0, 1)
		local distance = math.max(1, away.Magnitude)
		local close = math.clamp(1 - (distance - 20) / 150, 0, 1)
		local around = Vector3.new(away.Z, 0, -away.X) / distance
		local breeze = Vector3.new(3, 0, 2)
		local force = if night then 6 + phase.ef * 3 + close * 30 else 0
		local wind = if open then Vector3.zero else breeze + (around - away / distance * 0.45) * force
		Workspace.GlobalWind = wind

		-- El silencio también se ve.
		if open ~= frozen then
			frozen = open
		end
		for _, entry in current do
			local emitter = entry.hold.emitter
			emitter.TimeScale = if open then 0.04 elseif State.eye.state == "stirring" then 0.35 else 1
			emitter.Acceleration = Vector3.new(0, -entry.fall, 0)
			Vfx.power(entry.hold, if open then 0 elseif night then 0.6 + close * 0.8 else 1)
		end
		Vfx.power(mist, if not night then 0 elseif Ink.fog > 0.3 then 1 else 0.35)
		if gust then
			local blowing = if night
					and not open
					and wind.Magnitude > 14
				then math.clamp((wind.Magnitude - 14) / 26, 0, 1)
				else 0
			Vfx.power(gust, blowing)
			if blowing > 0 then
				-- Las pinceladas salen por la cara de arriba: se tumba la caja en la dirección del viento.
				local at = focus - wind.Unit * 22
				gusts.CFrame = CFrame.lookAt(Vector3.new(at.X, math.max(10, focus.Y), at.Z), at + wind)
					* CFrame.Angles(math.rad(-90), 0, 0)
			end
		end
		for _, moth in moths do
			Vfx.power(moth.hold, if night and not moth.yard:GetAttribute("Dark") then 1 else 0)
		end
	end)
end

return Air
