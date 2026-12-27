--!strict
-- Partículas con trazo de tinta. Cada efecto es una receta de RECIPES; aquí se reparten los emisores, se cuida el
-- presupuesto del móvil y, si aún no has subido las hojas de fotogramas (assets/textures/Fx_*.png), se usan las
-- texturas que trae Roblox.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Vfx = {}
local rgb = Color3.fromHex
local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local GLOW = "rbxasset://textures/particles/sparkles_main.dds"
Vfx.Ink, Vfx.Paper, Vfx.Red, Vfx.Dust = rgb("17120F"), rgb("F7ECD0"), rgb("E5322D"), rgb("CDB88A")

-- La imagen subida: por número (tools/roblox.py texturas) o por nombre, si se importó desde el Asset Manager.
function Vfx.image(name: string): string?
	local id = (Config.Textures :: any)[name]
	if id and id ~= 0 then
		return "rbxassetid://" .. id
	end
	return if ReplicatedStorage:GetAttribute("Textures") then "rbxgameasset://Images/" .. name else nil
end

-- Viste una pieza creada por código con un material propio. Sin las imágenes, se queda lisa.
function Vfx.dress(part: BasePart, base: Enum.Material, name: string)
	if Vfx.image(name) then
		part.Material = base
		part.MaterialVariant = name
	end
end

---------------------------------------------------------------- Recetas
-- sheet: hoja propia y su cuadrícula. plain: textura de Roblox si falta la hoja (sin ella, el efecto no sale).
-- size y clear (transparencia) son curvas de principio a fin. wind: se la lleva el viento de la tormenta.
type Recipe = {
	sheet: string?,
	grid: number?,
	loop: number?,
	plain: string?,
	shrink: number?,
	size: { number },
	clear: { number },
	life: { number },
	speed: { number }?,
	spread: number?,
	drag: number?,
	fall: number?,
	spin: number?,
	flat: boolean?,
	along: boolean?,
	upright: boolean?,
	glow: number?,
	lit: number?,
	wind: boolean?,
	color: Color3,
	reach: number?,
}
local RECIPES: { [string]: Recipe } = {
	-- Nubes de polvo y humo dibujado
	Puff = {
		sheet = "Smoke",
		grid = 4,
		plain = SOFT,
		size = { 2.2, 4.6, 5.6 },
		clear = { 0, 0.05, 0.6 },
		life = { 0.6, 1 },
		speed = { 5, 11 },
		spread = 85,
		drag = 4,
		fall = -2,
		color = rgb("E9DCBB"),
	},
	Step = {
		sheet = "Smoke",
		grid = 4,
		plain = SOFT,
		size = { 0.7, 1.7 },
		clear = { 0.15, 0.5 },
		life = { 0.4, 0.6 },
		speed = { 1, 3 },
		spread = 50,
		drag = 3,
		color = rgb("CDB88A"),
		reach = 90,
	},
	Smoke = {
		sheet = "Smoke",
		grid = 4,
		plain = SOFT,
		size = { 1.6, 4, 6 },
		clear = { 0.1, 0.25, 1 },
		life = { 2.4, 3.6 },
		speed = { 3, 5 },
		spread = 12,
		drag = 0.4,
		fall = -1.5,
		spin = 30,
		wind = true,
		color = rgb("B8AE98"),
		reach = 420,
	},
	Storm = {
		sheet = "Smoke",
		grid = 4,
		plain = SOFT,
		size = { 6, 14, 19 },
		clear = { 0.35, 0.3, 1 },
		life = { 1.2, 2.2 },
		speed = { 6, 16 },
		spread = 75,
		spin = 60,
		color = Vfx.Dust,
		reach = 900,
	},
	Mist = {
		plain = SOFT,
		size = { 16, 26 },
		clear = { 1, 0.86, 1 },
		life = { 6, 9 },
		speed = { 0.5, 1.5 },
		spread = 180,
		spin = 8,
		wind = true,
		color = rgb("E9DFC6"),
		reach = 400,
	},
	-- Tinta
	Splash = {
		sheet = "Ink",
		grid = 4,
		plain = SOFT,
		size = { 6, 9 },
		clear = { 0, 0, 0.2 },
		life = { 0.55, 0.75 },
		speed = { 0, 2 },
		spread = 180,
		spin = 0,
		color = Vfx.Ink,
		reach = 400,
	},
	Drops = {
		sheet = "Ink",
		grid = 4,
		plain = SOFT,
		shrink = 0.6,
		size = { 1.6, 0.9 },
		clear = { 0, 0, 0.5 },
		life = { 0.7, 1.1 },
		speed = { 18, 34 },
		spread = 70,
		drag = 0.6,
		fall = 60,
		color = Vfx.Ink,
		reach = 400,
	},
	Drip = {
		sheet = "Ink",
		grid = 4,
		plain = SOFT,
		shrink = 0.5,
		size = { 0.5, 0.75, 0.3 },
		clear = { 0, 0, 0.3 },
		life = { 0.8, 1.2 },
		speed = { 0, 0.5 },
		spread = 30,
		fall = 14,
		color = Vfx.Ink,
		reach = 120,
	},
	Tear = {
		sheet = "Ink",
		grid = 4,
		plain = SOFT,
		shrink = 0.6,
		size = { 5, 3 },
		clear = { 0, 0, 0.4 },
		life = { 1.8, 2.6 },
		speed = { 2, 9 },
		spread = 180,
		fall = 30,
		color = Vfx.Red,
		reach = 900,
	},
	-- Papel, hojas, plumas y paja
	Scrap = {
		sheet = "Scrap",
		grid = 8,
		loop = 14,
		plain = SOFT,
		shrink = 0.3,
		size = { 1.5, 1.5, 1.1 },
		clear = { 0, 0, 1 },
		life = { 1.6, 2.8 },
		speed = { 12, 24 },
		spread = 60,
		drag = 2.2,
		fall = 9,
		spin = 120,
		wind = true,
		color = Vfx.Paper,
	},
	Leaf = {
		sheet = "Leaf",
		grid = 8,
		loop = 12,
		plain = SOFT,
		shrink = 0.3,
		size = { 1.3, 1.3, 1 },
		clear = { 0, 0, 1 },
		life = { 1.6, 2.8 },
		speed = { 10, 20 },
		spread = 70,
		drag = 2,
		fall = 9,
		spin = 110,
		wind = true,
		color = rgb("8FAE4E"),
	},
	Feather = {
		sheet = "Feather",
		grid = 8,
		loop = 9,
		plain = SOFT,
		shrink = 0.3,
		size = { 1.5, 1.5, 1.2 },
		clear = { 0, 0, 1 },
		life = { 2, 3.4 },
		speed = { 8, 18 },
		spread = 80,
		drag = 3,
		fall = 5,
		spin = 70,
		wind = true,
		color = rgb("4A4248"),
	},
	-- Destellos, chispas y fuego
	Spark = {
		sheet = "Spark",
		grid = 4,
		plain = GLOW,
		size = { 1.8, 2.6, 0.8 },
		clear = { 0, 0, 0.3 },
		life = { 0.35, 0.7 },
		speed = { 12, 30 },
		spread = 180,
		drag = 4,
		fall = 12,
		spin = 90,
		glow = 0.35,
		lit = 0,
		color = rgb("F2C24A"),
		reach = 420,
	},
	Glint = {
		sheet = "Spark",
		grid = 4,
		plain = GLOW,
		size = { 0.2, 1.1, 0.2 },
		clear = { 0.1, 0.1, 0.4 },
		life = { 0.8, 1.5 },
		speed = { 0, 1 },
		spread = 180,
		spin = 40,
		glow = 0.3,
		lit = 0,
		color = rgb("F2C24A"),
		reach = 130,
	},
	Ember = {
		sheet = "Spark",
		grid = 4,
		plain = GLOW,
		size = { 0.5, 0.7, 0.1 },
		clear = { 0, 0, 0.6 },
		life = { 1.2, 2.4 },
		speed = { 1, 4 },
		spread = 50,
		drag = 1,
		fall = -5,
		spin = 90,
		glow = 0.8,
		lit = 0,
		wind = true,
		color = rgb("FF8A3A"),
		reach = 220,
	},
	Flame = {
		sheet = "Flame",
		grid = 4,
		loop = 16,
		plain = GLOW,
		size = { 1, 1.4, 0.5 },
		clear = { 0, 0, 1 },
		life = { 0.5, 0.8 },
		speed = { 1, 2 },
		spread = 6,
		upright = true,
		glow = 0.4,
		lit = 0,
		color = rgb("FFB347"),
		reach = 160,
	},
	-- Onda por el suelo y pinceladas de viento
	Ring = {
		sheet = "Ring",
		grid = 4,
		size = { 5, 15 },
		clear = { 0, 0.1, 0.4 },
		life = { 0.55, 0.65 },
		speed = { 0.05, 0.05 },
		flat = true,
		color = rgb("E9DCBB"),
		reach = 500,
	},
	Gust = {
		sheet = "Wind",
		grid = 2,
		size = { 5, 11, 7 },
		clear = { 1, 0.45, 1 },
		life = { 0.4, 0.8 },
		speed = { 50, 90 },
		spread = 8,
		along = true,
		color = rgb("F7ECD0"),
		reach = 300,
	},
}
Vfx.Recipes = RECIPES

---------------------------------------------------------------- Emisores
local function lite(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local function curve(values: { number }, times: number): NumberSequence
	local points = {}
	for i, value in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), math.min(value * times, 10000))
	end
	return NumberSequence.new(points)
end

local GRID: { [number]: Enum.ParticleFlipbookLayout } = {
	[2] = Enum.ParticleFlipbookLayout.Grid2x2,
	[4] = Enum.ParticleFlipbookLayout.Grid4x4,
	[8] = Enum.ParticleFlipbookLayout.Grid8x8,
}
local function shrinkOf(recipe: Recipe): number
	return if recipe.sheet and Vfx.image("Fx_" .. recipe.sheet) then 1 else recipe.shrink or 1
end

local function build(name: string): ParticleEmitter?
	local recipe = RECIPES[name]
	local own = recipe.sheet and Vfx.image("Fx_" .. recipe.sheet)
	local texture = own or recipe.plain
	if not texture then
		return nil
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = texture :: string
	if own and recipe.grid then
		emitter.FlipbookLayout = GRID[recipe.grid]
		if recipe.loop then
			emitter.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			emitter.FlipbookFramerate = NumberRange.new(recipe.loop * 0.7, recipe.loop * 1.3)
			emitter.FlipbookStartRandom = true
		elseif recipe.grid == 2 then
			emitter.FlipbookMode = Enum.ParticleFlipbookMode.Random
			emitter.FlipbookFramerate = NumberRange.new(0, 0)
			emitter.FlipbookStartRandom = true
		else
			emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
	end
	emitter.Color = ColorSequence.new(recipe.color)
	emitter.Size = curve(recipe.size, shrinkOf(recipe))
	emitter.Transparency = curve(recipe.clear, 1)
	emitter.Lifetime = NumberRange.new(recipe.life[1], recipe.life[2])
	local speed = recipe.speed or { 0, 0 }
	emitter.Speed = NumberRange.new(speed[1], speed[2])
	emitter.SpreadAngle = Vector2.new(recipe.spread or 0, recipe.spread or 0)
	emitter.Drag = recipe.drag or 0
	emitter.Acceleration = Vector3.new(0, -(recipe.fall or 0), 0)
	emitter.LightEmission = recipe.glow or 0
	emitter.LightInfluence = recipe.lit or 0.7
	emitter.WindAffectsDrag = recipe.wind == true and (recipe.drag or 0) > 0
	if recipe.flat then
		emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif recipe.along then
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	if not recipe.along and not recipe.upright then
		emitter.Rotation = NumberRange.new(0, 360)
		local spin = recipe.spin or 20
		emitter.RotSpeed = NumberRange.new(-spin, spin)
	end
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	return emitter
end

-- Explosiones: unos pocos emisores por receta que se reutilizan. En Roblox, cambiar el color o el tamaño de un
-- emisor cambia también lo que ya está en el aire: por eso solo se comparte si el efecto es idéntico (`look`) o si
-- el emisor ya está vacío (`free`). Y nunca dos veces en el mismo fotograma: saldría todo del último sitio (`used`).
type Slot = { at: Attachment, emitter: ParticleEmitter, look: string, free: number, used: number }
local MOST = 10
local holder: BasePart? = nil
local pools: { [string]: { Slot } } = {}
local purse, filled = 300, 0
type Options = { color: Color3?, to: Color3?, scale: number?, up: Vector3? }

local function stage(): BasePart
	if not holder then
		local part = Instance.new("Part")
		part.Name = "Vfx"
		part.Size = Vector3.one * 0.1
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = Workspace
		holder = part
	end
	return holder :: BasePart
end

local function slotFor(name: string, look: string, now: number): (Slot?, boolean)
	local list = pools[name]
	if not list then
		list = {}
		pools[name] = list
	end
	local best: Slot? = nil
	for _, slot in list do
		if slot.look == look and now - slot.used > 0.05 then
			return slot, false
		elseif not best or slot.free < best.free then
			best = slot
		end
	end
	if best and (best.free < now or #list >= MOST) then
		return best, false
	end
	local emitter = build(name)
	if not emitter then
		return nil, false
	end
	local at = Instance.new("Attachment")
	at.Parent = stage()
	emitter.Parent = at
	local slot: Slot = { at = at, emitter = emitter, look = "", free = 0, used = 0 }
	table.insert(list, slot)
	return slot, true
end

function Vfx.at(name: string, position: Vector3, count: number, opt: Options?)
	local recipe = RECIPES[name]
	local scale = opt and opt.scale or 1
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > (recipe.reach or 240) * math.max(1, scale) then
		return
	end
	-- Monedero: como mucho 300 partículas por segundo (150 en un móvil), pase lo que pase en pantalla.
	local now = os.clock()
	local most = if lite() then 150 else 300
	purse, filled = math.min(most, purse + (now - filled) * most), now
	local amount = math.min(math.ceil(count * (if lite() then 0.55 else 1)), math.floor(purse))
	if amount < 1 then
		return
	end
	local color = opt and opt.color or recipe.color
	local to = opt and opt.to or color
	scale = math.max(0.1, math.round(scale * 5) / 5)
	local look = color:ToHex() .. to:ToHex() .. scale
	local slot, fresh = slotFor(name, look, now)
	if not slot then
		return
	end
	purse -= amount
	local up = opt and opt.up or Vector3.yAxis
	local side = if math.abs(up.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	slot.at.CFrame = CFrame.fromMatrix(position, side:Cross(up).Unit, up.Unit)
	slot.free, slot.used = now + recipe.life[2], now
	if slot.look ~= look then
		slot.look = look
		slot.emitter.Color = ColorSequence.new(color, to)
		slot.emitter.Size = curve(recipe.size, scale * shrinkOf(recipe))
		local speed = recipe.speed or { 0, 0 }
		local push = scale ^ 0.6
		slot.emitter.Speed = NumberRange.new(speed[1] * push, speed[2] * push)
	end
	if fresh then
		-- Recién creado, un emisor puede ignorar la primera orden: se le da un fotograma.
		task.delay(0.03, function()
			slot.emitter:Emit(amount)
		end)
	else
		slot.emitter:Emit(amount)
	end
end

---------------------------------------------------------------- Efectos que duran
-- Se encienden y se apagan solos según lo lejos que estén de la cámara. `power` (0 a 1) lo maneja quien lo pide.
export type Hold = {
	emitter: ParticleEmitter,
	host: BasePart,
	rate: number,
	reach: number,
	power: number,
	moved: boolean,
}
local holds: { Hold } = {}
function Vfx.hold(name: string, host: BasePart, rate: number, opt: Options?): Hold?
	local emitter = build(name)
	if not emitter then
		return nil
	end
	local recipe = RECIPES[name]
	local scale = opt and opt.scale or 1
	if opt and opt.color then
		emitter.Color = ColorSequence.new(opt.color, opt.to or opt.color)
	end
	emitter.Size = curve(recipe.size, scale * shrinkOf(recipe))
	emitter.Rate = 0
	emitter.Parent = host
	local hold: Hold = {
		emitter = emitter,
		host = host,
		rate = rate,
		reach = (recipe.reach or 240) * math.max(1, scale),
		power = 1,
		moved = true,
	}
	table.insert(holds, hold)
	return hold
end
function Vfx.power(hold: Hold?, power: number)
	if hold and math.abs(hold.power - power) > 0.02 then
		hold.power = power
		hold.moved = true
	end
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	local all = clock > 0.5
	if all then
		clock = 0
	end
	local camera = Workspace.CurrentCamera
	for i = #holds, 1, -1 do
		local hold = holds[i]
		if not (all or hold.moved) or not camera then
			continue
		end
		hold.moved = false
		if hold.emitter.Parent == nil or not hold.host:IsDescendantOf(Workspace) then
			table.remove(holds, i)
			hold.emitter:Destroy()
			continue
		end
		local near = (camera.CFrame.Position - hold.host.Position).Magnitude < hold.reach
		local rate = if near then hold.rate * hold.power * (if lite() then 0.5 else 1) else 0
		hold.emitter.Rate = rate
		hold.emitter.Enabled = rate > 0.01
	end
end)

---------------------------------------------------------------- Combinaciones que se repiten
-- Algo cae o brota del suelo.
function Vfx.thud(position: Vector3, size: number, color: Color3?)
	Vfx.at("Ring", position + Vector3.new(0, 0.4, 0), 1, { scale = size, color = color })
	Vfx.at("Puff", position + Vector3.new(0, 0.5, 0), 5 + size * 2, { scale = size * 0.7, color = color })
end
-- Algo de tinta revienta.
function Vfx.blot(position: Vector3, size: number, color: Color3?)
	Vfx.at("Splash", position, 2, { scale = size, color = color })
	Vfx.at("Drops", position, 8 + size * 4, { scale = 0.6 + size * 0.4, color = color })
end
-- Buenas noticias.
function Vfx.cheer(position: Vector3, size: number, color: Color3)
	Vfx.at("Spark", position, 8 + size * 5, { scale = 0.7 + size * 0.4, color = color, to = Vfx.Paper })
	Vfx.at("Puff", position, 3 + size * 2, { scale = 0.6 + size * 0.4 })
end

-- Salpicaduras en la pantalla. Solo con la hoja propia: sin ella serían manchas borrosas.
local glass: ScreenGui? = nil
function Vfx.splat(color: Color3, count: number)
	local image = Vfx.image("Fx_Ink")
	if not image then
		return
	end
	if not glass then
		local gui = Instance.new("ScreenGui")
		gui.Name = "Splats"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 45
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		glass = gui
	end
	for i = 1, count do
		-- Por los bordes: el centro es para jugar.
		local side = if i % 2 == 0 then math.random() * 0.2 else 0.8 + math.random() * 0.2
		local size = 0.35 + math.random() * 0.4
		local blot = Instance.new("ImageLabel")
		blot.BackgroundTransparency = 1
		blot.Image = image
		blot.ImageColor3 = color
		blot.ImageRectSize = Vector2.new(256, 256)
		blot.AnchorPoint = Vector2.new(0.5, 0.5)
		blot.Position = UDim2.fromScale(side, math.random())
		blot.Size = UDim2.fromScale(size, size)
		blot.SizeConstraint = Enum.SizeConstraint.RelativeYY
		blot.Rotation = math.random(0, 360)
		blot.Parent = glass
		for frame = 0, 8 do
			task.delay(frame * 0.03, function()
				blot.ImageRectOffset = Vector2.new(frame % 4, frame // 4) * 256
			end)
		end
		local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.5)
		TweenService:Create(blot, info, { ImageTransparency = 1, Position = blot.Position + UDim2.fromScale(0, 0.12) })
			:Play()
		Debris:AddItem(blot, 2.3)
	end
end

return Vfx
