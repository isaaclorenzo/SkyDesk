--!strict
-- El cuerpo de las criaturas. El servidor mueve un punto invisible diez veces por segundo; aquí se dibuja encima
-- el modelo, se suaviza el paso y se anima según su estado.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local ItemVisual = require(Shared.ItemVisual)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)
local Horror = require(Shared.Horror)
local Ink = require(script.Parent.Ink)

local Drawings = {}
local player = Players.LocalPlayer
local rgb = Color3.fromHex
local PAPER = rgb("FFF4DA")

export type Drawing = {
	id: string,
	part: BasePart,
	model: Model,
	root: BasePart,
	half: number,
	rest: { [string]: { weld: Weld, c0: CFrame } },
	at: CFrame,
	rise: number, -- 0 bajo tierra, 1 de pie
	speed: number,
	stride: number,
	printed: number,
	out: boolean,
	state: string,
	light: PointLight?,
	gift: Model?,
	giftKey: string,
	clock: number,
	eyes: Color3?,
	mask: Model?, -- el amigo del que va vestido The Extra One
	tall: number,
	warned: boolean,
}
local drawings: { [string]: Drawing } = {}
Drawings.all = drawings

local function monsters(): Instance
	return ReplicatedStorage:WaitForChild("Monsters")
end

-- Copia de una plantilla lista para mover a mano. Sirve también para Rose y para los retratos.
function Drawings.clone(id: string): Model
	local model = monsters():WaitForChild(id):Clone() :: Model
	local root = model.PrimaryPart :: BasePart
	root.Anchored = true
	return model
end

-- Los estados de reposo de cada articulación, para girarlas desde ahí.
function Drawings.joints(model: Model): { [string]: { weld: Weld, c0: CFrame } }
	local rest = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency == 1 and part.Name ~= "Root" then
			local weld = part:FindFirstChild("RootWeld") :: Weld?
			if weld then
				rest[part.Name] = { weld = weld, c0 = weld.C0 }
			end
		end
	end
	return rest
end

local function turn(drawing: Drawing, joint: string, x: number, y: number, z: number)
	local entry = drawing.rest[joint]
	if entry then
		entry.weld.C0 = entry.c0 * CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
	end
end

local function eyes(drawing: Drawing, color: Color3?)
	if drawing.eyes ~= color then
		drawing.eyes = color
		ItemVisual.glow(drawing.model, color)
	end
end

---------------------------------------------------------------- Aparecer y desaparecer
local function add(part: Instance)
	if not part:IsA("BasePart") or not Almanac.ById[part.Name] then
		return
	end
	local id = part.Name
	local model = Drawings.clone(id)
	Ink.wash(model, 0.1)
	Ink.outline(model)
	local drawing: Drawing = {
		id = id,
		part = part,
		model = model,
		root = model.PrimaryPart :: BasePart,
		half = model:GetAttribute("BaseOffset") :: number,
		rest = Drawings.joints(model),
		at = part.CFrame,
		rise = 0,
		speed = 0,
		stride = 0,
		printed = 0,
		out = false,
		state = "",
		light = nil,
		gift = nil,
		giftKey = "",
		clock = 0,
		eyes = nil,
		mask = nil,
		tall = 3,
		warned = false,
	}
	eyes(drawing, PAPER)
	if id == "Lantern" or id == "Mother" then
		local lamp = model:FindFirstChild("Lamp") :: BasePart
		local light = Instance.new("PointLight")
		light.Color = rgb("FFCB66")
		light.Range = 34
		light.Brightness = 0
		light.Parent = lamp
		drawing.light = light
	end
	model.Parent = Fx.folder
	drawings[id] = drawing
	-- Nunca terminan de secarse
	local root = model.PrimaryPart :: BasePart
	if id == "Dog" then
		Vfx.hold("Drip", root, 9, { scale = 1.5 })
	elseif id == "Goat" or id == "Noon" then
		Vfx.hold("Drip", root, 3)
	elseif id == "Lantern" or id == "Mother" then
		Vfx.hold("Ember", model:FindFirstChild("Lamp") :: BasePart, 5)
	end
end

-- Vuelve a ser lo que era: tinta y trozos de papel.
local function leave(drawing: Drawing)
	local small = drawing.id == "Doll"
	Vfx.blot(drawing.at.Position + Vector3.new(0, drawing.half, 0), if small then 0.5 else 1.4)
	Vfx.at("Scrap", drawing.at.Position + Vector3.new(0, drawing.half, 0), if small then 5 else 14)
end

local function remove(part: Instance)
	local drawing = drawings[part.Name]
	if drawing and drawing.part == part then
		drawings[part.Name] = nil
		if drawing.gift then
			drawing.gift:Destroy()
		end
		if drawing.rise > 0.3 then
			leave(drawing)
		end
		if drawing.mask then
			drawing.mask:Destroy()
		end
		drawing.model:Destroy()
	end
end

---------------------------------------------------------------- Cómo se mueve cada una
local function near(position: Vector3): number
	return (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
end
local function loudness(position: Vector3, reach: number): number
	return math.clamp(1.15 - near(position) / reach, 0, 1)
end

local function walk(drawing: Drawing, legs: { string }, long: number)
	local swing = math.min(1, drawing.speed / 10) * 26
	for i, leg in legs do
		turn(drawing, leg, math.sin(drawing.stride / long + i * 2.1) * swing, 0, 0)
	end
end

-- ¿Lo tienes delante?
local SCREEN = { Sight = 200, Cone = 0.7 }
local function facing(drawing: Drawing, rule: { Sight: number, Cone: number }): boolean
	local camera = Workspace.CurrentCamera.CFrame
	local to = drawing.at.Position + Vector3.new(0, 4, 0) - camera.Position
	return to.Magnitude < rule.Sight and to:Dot(camera.LookVector) / math.max(0.01, to.Magnitude) > rule.Cone
end

local animate: { [string]: (Drawing, number, number) -> () } = {}

function animate.Goat(drawing, now, dt)
	walk(drawing, { "LegA", "LegB", "LegC" }, 1.6)
	local calling = drawing.state == "warn" or drawing.state == "listen"
	local nod = math.sin(now * 1.7) * 4
	if drawing.state == "warn" then
		turn(drawing, "Head", 16, math.sin(now * 40) * 5, 0)
	elseif calling then
		-- Ladea la cabeza, atenta a la respuesta.
		turn(drawing, "Head", -6, 0, 22)
	elseif drawing.state == "chase" then
		turn(drawing, "Head", -34, math.sin(now * 22) * 7, 0)
	else
		turn(drawing, "Head", nod, math.sin(now * 0.6) * 18, 0)
	end
	eyes(drawing, if calling or drawing.state == "chase" then Ink.Red else PAPER)
end

function animate.Dog(drawing, now, dt)
	walk(drawing, { "LegA", "LegD", "LegB", "LegC" }, 2)
	local mood = (drawing.part:GetAttribute("Mood") :: number?) or 0
	local angry = drawing.state == "chase"
	turn(drawing, "Tail", 0, if angry then 0 else math.sin(now * (6 + mood * 4)) * (22 - mood * 20), 0)
	turn(
		drawing,
		"Head",
		if angry then -10 else 4 - mood * 14 + math.sin(now * 1.3) * 3,
		0,
		if angry then 0 else 14 * (1 - mood)
	)
	eyes(drawing, if angry then Ink.Red else PAPER:Lerp(Ink.Red, math.floor(mood * 5) / 5))
	drawing.clock -= dt
	if (mood >= Almanac.Dog.Warn or angry) and drawing.clock <= 0 then
		drawing.clock = 1.7
		Fx.play("Growl", if angry then 1.25 else 0.8 + mood * 0.3, loudness(drawing.at.Position, 150))
	end
end

local function gift(drawing: Drawing)
	local k, v = drawing.part:GetAttribute("K") :: string?, drawing.part:GetAttribute("V") :: string?
	local key = if drawing.state == "gone" or not k then "" else k .. ":" .. (v or "")
	if key ~= drawing.giftKey then
		drawing.giftKey = key
		if drawing.gift then
			drawing.gift:Destroy()
			drawing.gift = nil
		end
		if key ~= "" then
			local model = ItemVisual.create(k :: string, if v ~= "" then v else nil, 1, 0.7, 4.5)
			model.Name = "Gift"
			model.Parent = Fx.folder
			drawing.gift = model
		end
	end
end
function animate.Lantern(drawing, now, dt)
	gift(drawing)
	local state = drawing.state
	local power = if state == "lit"
		then 1
		elseif state == "flicker" then (if math.noise(now * 9, 3) > 0 then 0.9 else 0.25)
		else 0
	local light = drawing.light
	if light then
		light.Brightness += (power * 2.4 - light.Brightness) * math.min(1, dt * 14)
		light.Enabled = light.Brightness > 0.05
		local lamp = light.Parent :: BasePart
		lamp.Color = rgb("2A2420"):Lerp(Ink.Butter, power)
		lamp.Material = if power > 0.1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	-- Solo abre los ojos cuando está encendido: es cuando te ve.
	eyes(drawing, if power > 0.5 then Ink.Red else Ink.Black)
	turn(drawing, "Head", math.sin(now * 1.1) * 5, 0, math.sin(now * 0.8) * 7)
	if drawing.gift then
		local spot = drawing.at * CFrame.new(0, 0, -3.4)
		local half = drawing.gift:GetAttribute("Half") :: number
		drawing.gift:PivotTo(
			CFrame.new(spot.Position + Vector3.new(0, half + 0.5 + math.sin(now * 2) * 0.3, 0))
				* CFrame.Angles(0, now * 0.9, 0)
		)
	end
	Fx.loop("Buzz", if state == "gone" then 0 else power * 0.6 * loudness(drawing.at.Position, 70))
end

function animate.Doll(drawing, now, dt)
	turn(drawing, "ArmL", math.sin(now * 3) * 14, 0, 0)
	turn(drawing, "ArmR", math.sin(now * 3 + 2) * 14, 0, 0)
	turn(drawing, "Head", 0, 0, math.sin(now * 2.2) * 12)
	eyes(drawing, PAPER)
	if drawing.state == "held" then
		local left = ((drawing.part:GetAttribute("Ends") :: number?) or 0) - World.now()
		drawing.clock -= dt
		if drawing.clock <= 0 then
			-- Cuanto menos queda, más se ríe.
			drawing.clock = math.clamp(left * 0.2, 1.3, 7)
			Fx.play("Giggle", 1.15 - math.clamp(left / 42, 0, 1) * 0.25, loudness(drawing.at.Position, 90) * 0.9)
		end
	end
end

function animate.Noon(drawing, now, dt)
	-- Se mueve a golpes, como el segundero.
	local tick = math.floor(now * 2)
	turn(drawing, "Head", 0, 0, if tick % 2 == 0 then 9 else -9)
	turn(drawing, "ArmR", if drawing.state == "asking" then 24 else 0, 0, 0)
	eyes(drawing, if drawing.state == "asking" then Ink.Red else PAPER)
	Fx.loop("Tick", if drawing.state == "asking" then loudness(drawing.at.Position, 80) else 0, 1, 0.4)
end

-- Ella no tiembla ni salta: anda despacio, y gira la cabeza hacia cada cama.
function animate.Mother(drawing, now, dt)
	local angry = ((drawing.part:GetAttribute("Target") :: number?) or 0) ~= 0
	local calm = drawing.state == "eight"
	local sway = math.sin(drawing.stride * 0.42)
	turn(
		drawing,
		"Head",
		if angry then -12 elseif calm then 16 else 6,
		if angry or calm then 0 else math.sin(drawing.stride * 0.314) * 34,
		if angry then math.sin(now * 19) * 5 else sway * 4
	)
	-- El dedo sube y baja con cada cama
	turn(drawing, "ArmL", if angry then 46 else math.sin(drawing.stride * 0.628) * 16 + 8, 0, if angry then 10 else 0)
	turn(drawing, "ArmR", if angry then 24 else sway * 3, 0, 0)
	eyes(drawing, if angry then Ink.Red else PAPER)
	local light = drawing.light
	if light then
		light.Enabled = drawing.rise > 0
		light.Color = if angry then Ink.Red else rgb("FFCB66")
		light.Brightness = (if calm then 3 else 2.2) + math.noise(now * 6, 9) * 0.9
	end
end

-- Copia a un jugador tal y como está en este instante: por eso no mueve las piernas. El nombre, según Walt.
local function disguise(drawing: Drawing)
	local who = Players:GetPlayerByUserId((drawing.part:GetAttribute("Wears") :: number?) or 0)
	local character = who and who.Character
	if not who or not character then
		return
	end
	character.Archivable = true
	local mask = character:Clone()
	mask.Name = "Friend"
	for _, thing in mask:GetDescendants() do
		if thing:IsA("BasePart") then
			thing.Anchored = true
			thing.CanCollide = false
			thing.CanTouch = false
			thing.CanQuery = false
		elseif
			thing:IsA("LuaSourceContainer")
			or thing:IsA("BillboardGui")
			or thing:IsA("Light")
			or thing:IsA("Sound")
			or thing:IsA("ParticleEmitter")
			or thing:IsA("Highlight")
			or (thing:IsA("Model") and thing.Parent == mask) -- ni gancho ni carga
		then
			thing:Destroy()
		end
	end
	local root = mask:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = mask:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		mask:Destroy()
		return
	end
	drawing.tall = if humanoid.RigType == Enum.HumanoidRigType.R6 then 3 else humanoid.HipHeight + root.Size.Y / 2
	humanoid.DisplayName = Horror.wrongPerson(who.DisplayName, (drawing.part:GetAttribute("Seed") :: number?) or 1)
	humanoid.EvaluateStateMachine = false
	mask.PrimaryPart = root
	Ink.outline(mask)
	mask.Parent = Fx.folder
	drawing.mask = mask
end

function animate.Extra(drawing, now, dt)
	eyes(drawing, Ink.Red)
	turn(drawing, "Head", 0, 0, math.sin(now * 31) * 9)
	turn(drawing, "ArmL", 0, 0, math.sin(now * 27) * 16)
	turn(drawing, "ArmR", 0, 0, math.sin(now * 23) * -16)
end

local function pretend(drawing: Drawing, goal: CFrame, now: number, dt: number)
	local mask = drawing.mask
	if drawing.state == "walk" then
		if drawing.rise == 0 then
			drawing.rise, drawing.at = 1, goal
			drawing.clock = 2
			drawing.warned = false
			disguise(drawing)
			mask = drawing.mask
		end
		drawing.at = drawing.at:Lerp(goal, math.min(1, dt * 7))
		drawing.clock -= dt
		if drawing.clock <= 0 then
			drawing.clock = 3.5 + math.random() * 3
			Fx.play("Giggle", 0.62, loudness(drawing.at.Position, 60) * 0.8)
		end
		-- Si viene por ti y no lo has visto, una sola vez, un aviso. Al darte la vuelta solo verás a un amigo.
		if not drawing.warned and drawing.part:GetAttribute("Target") == player.UserId then
			local character = player.Character
			local me = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if me and (me.Position - drawing.at.Position).Magnitude < 24 then
				drawing.warned = true
				if not facing(drawing, SCREEN) then
					Fx.play("Whisper", 0.9)
					State.fire("behind")
				end
			end
		end
	elseif drawing.state == "caught" then
		if mask then
			-- Se le cae el disfraz
			mask:Destroy()
			drawing.mask, mask = nil, nil
			Vfx.at("Scrap", drawing.at.Position + Vector3.new(0, 3, 0), 22)
			Vfx.blot(drawing.at.Position + Vector3.new(0, 3, 0), 1)
			Fx.play("Page", 0.7)
			Fx.play("Giggle", 0.5, loudness(drawing.at.Position, 120))
		end
	elseif drawing.rise > 0 then
		drawing.rise = 0
		leave(drawing)
		if mask then
			mask:Destroy()
			drawing.mask, mask = nil, nil
		end
	end
	if mask then
		-- Cuanto más lo miras, peor se le da
		local mood = (drawing.part:GetAttribute("Mood") :: number?) or 0
		local shiver = CFrame.Angles(0, math.sin(now * 37) * mood * 0.18, math.sin(now * 43) * mood * 0.12)
		mask:PivotTo(drawing.at * CFrame.new(0, drawing.tall, 0) * shiver)
	end
	-- El papel de verdad solo se ve cuando ya no hay disfraz.
	local bare = drawing.rise > 0 and mask == nil
	drawing.root.CFrame = if bare then drawing.at * CFrame.new(0, drawing.half, 0) else CFrame.new(0, -300, 0)
	animate.Extra(drawing, now, dt)
end

local function holder(drawing: Drawing): BasePart?
	local who = Players:GetPlayerByUserId((drawing.part:GetAttribute("Target") :: number?) or 0)
	local character = who and who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function step(drawing: Drawing, now: number, dt: number)
	drawing.state = (drawing.part:GetAttribute("State") :: string?) or "gone"
	local goal = drawing.part.CFrame
	if drawing.id == "Extra" then
		pretend(drawing, goal, now, dt)
		return
	end
	if drawing.id == "Doll" then
		-- A la espalda de quien la lleve, mirando por encima de su hombro.
		local root = holder(drawing)
		if root and drawing.state == "held" then
			drawing.at = root.CFrame * CFrame.new(0.5, -1.1, 1.25) * CFrame.Angles(math.rad(-8), 0, 0)
			drawing.rise = 1
		else
			drawing.rise = 0
		end
	elseif drawing.id == "Mother" then
		-- Entra y sale por la puerta de la escalera, no de la tierra.
		local before = drawing.at.Position
		if drawing.state == "count" or drawing.state == "eight" then
			drawing.at = if drawing.rise == 0 then goal else drawing.at:Lerp(goal, math.min(1, dt * 9))
			drawing.rise = 1
			drawing.stride += (drawing.at.Position - before).Magnitude
		else
			drawing.at, drawing.rise, drawing.stride = goal, 0, 0
		end
	else
		-- Al reaparecer en otro sitio no cruza el campo resbalando: sale de la tierra donde toca.
		local jump = (goal.Position - drawing.at.Position).Magnitude
		if drawing.state == "gone" then
			if drawing.out then
				drawing.out = false
				leave(drawing)
			end
			drawing.rise = math.max(0, drawing.rise - dt * 2.5)
		else
			if jump > 26 then
				drawing.at = goal
				drawing.rise = 0
				drawing.out = false
			end
			drawing.rise = math.min(1, drawing.rise + dt * 2.2)
			if not drawing.out and drawing.rise > 0.05 then
				-- La tierra se abre
				drawing.out = true
				Vfx.thud(drawing.at.Position, 1.6, rgb("6E5B42"))
				Vfx.at("Drops", drawing.at.Position, 12, { scale = 1.2 })
				Vfx.at("Scrap", drawing.at.Position, 6)
			end
		end
		if drawing.rise > 0 then
			local before = drawing.at.Position
			drawing.at = drawing.at:Lerp(goal, math.min(1, dt * 9))
			local moved = (drawing.at.Position - before).Magnitude
			drawing.speed += (moved / math.max(dt, 0.001) - drawing.speed) * math.min(1, dt * 8)
			drawing.stride += moved
			if drawing.stride - drawing.printed > 7 then
				-- Pisa fuerte, y deja manchas
				drawing.printed = drawing.stride
				Vfx.at("Puff", drawing.at.Position, 2, { scale = 0.7, color = Vfx.Dust })
				Vfx.at("Drops", drawing.at.Position, 2, { scale = 0.5 })
			end
		end
	end
	local up = 1 - (1 - drawing.rise) ^ 3
	local sunk = drawing.half * 2.2 * (1 - up)
	drawing.root.CFrame = drawing.at * CFrame.new(0, drawing.half - sunk, 0)
	animate[drawing.id](drawing, now, dt)
end

-- ¿Está mirándote a ti?
function Drawings.mine(id: string): Drawing?
	local drawing = drawings[id]
	return if drawing and drawing.part:GetAttribute("Target") == player.UserId then drawing else nil
end

-- Cuánto le molesta tu mirada al perro (0..1): el aviso sale de aquí para que no dependa de la red.
local stare, expose = 0, 0
function Drawings.stare(): number
	return stare
end
-- Y cuánto le falta al de más para deshacerse. Solo cuenta mientras lo miras.
function Drawings.expose(): number
	return expose
end

function Drawings.start()
	task.spawn(function()
		local folder = Workspace:WaitForChild("Creatures")
		folder.ChildAdded:Connect(add)
		folder.ChildRemoved:Connect(remove)
		for _, part in folder:GetChildren() do
			add(part)
		end
	end)
	RunService.PreRender:Connect(function(dt)
		local now = os.clock()
		for _, drawing in drawings do
			step(drawing, now, dt)
		end
		if not drawings.Lantern then
			Fx.loop("Buzz", 0)
		end
		if not drawings.Noon then
			Fx.loop("Tick", 0)
		end
		local dog = drawings.Dog
		local watching = false
		if dog and not State.flying and dog.state ~= "chase" and dog.state ~= "home" then
			watching = facing(dog, Almanac.Dog)
		end
		local extra = drawings.Extra
		expose = if extra
				and extra.state == "walk"
				and not State.flying
				and facing(extra, Almanac.Extra)
			then math.max(0.01, (extra.part:GetAttribute("Mood") :: number?) or 0)
			else 0
		stare = math.clamp(stare + (if watching then dt else -dt * 1.5) / Almanac.Dog.Patience, 0, 1)
	end)
end

return Drawings
