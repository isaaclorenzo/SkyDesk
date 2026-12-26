--!strict
-- El día adorable y la noche que no lo es: luz, faroles, linternas y ojos encendidos.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Storms = require(Shared.Storms)
local ItemVisual = require(Shared.ItemVisual)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)

local Night = {}
local player = Players.LocalPlayer
local rgb = Color3.fromHex

-- 0 = pleno día, 1 = noche cerrada.
function Night.darkness(t: number): number
	local evening = math.clamp((t - 1) / 12, 0, 1)
	local morning = math.clamp((t - Horror.NightEnd) / 10, 0, 1)
	return evening * (1 - morning)
end

---------------------------------------------------------------- Cielo
local red = 0 -- 0..1, mientras el Ojo mira
local function sky(dark: number, t: number, dt: number)
	local storm = State.storm
	local def = Storms.Types[storm.type]
	local goal = if State.eye.state == "open" then 1 elseif State.eye.state == "stirring" then 0.35 else 0
	red += (goal - red) * math.min(1, dt * 5)
	Lighting.ClockTime = if t > 180 then 13.4 * (1 - dark) else 13.4 + 10.5 * dark
	Lighting.Brightness = 2.6 - dark * 1.1
	-- Noche azul, no negra: en un móvil a poco brillo tiene que verse por dónde andas.
	Lighting.OutdoorAmbient = rgb("A6B4C0"):Lerp(rgb("55648F"):Lerp(def.sky, 0.3), dark):Lerp(rgb("8A3A36"), red * 0.5)
	Lighting.Ambient = rgb("737A8C"):Lerp(rgb("38415F"), dark)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		local color = rgb("A9DDF7"):Lerp(def.sky, dark):Lerp(rgb("5E1F22"), red * 0.7)
		atmosphere.Color = color
		atmosphere.Decay = color
		atmosphere.Density = 0.22 + dark * 0.12
		atmosphere.Haze = 0.6 + dark * 1.4
	end
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if grade then
		grade.TintColor = Color3.new(1, 1, 1):Lerp(rgb("CBD6FF"), dark):Lerp(rgb("FFB4A6"), red * 0.8)
		grade.Saturation = 0.16 - dark * 0.16
		grade.Contrast = 0.06 + dark * 0.06
	end
end

---------------------------------------------------------------- Faroles
type Lamp = { part: BasePart, light: PointLight, color: Color3 }
local lamps: { { yard: Instance, list: { Lamp } } } = {}
local function findLamps()
	local yards = Workspace:WaitForChild("Map"):WaitForChild("Yards")
	for index = 1, Config.MaxPlayers do
		local yard = yards:WaitForChild("Yard" .. index)
		local list: { Lamp } = {}
		for _, part in yard:GetDescendants() do
			if part:IsA("BasePart") and part.Name == "Lamp" then
				local light = Instance.new("PointLight")
				light.Color = rgb("FFD58A")
				light.Range = 42
				light.Brightness = 0
				light.Enabled = false
				light.Parent = part
				table.insert(list, { part = part, light = light, color = part.Color })
			end
		end
		table.insert(lamps, { yard = yard, list = list })
	end
end

local function updateLamps(dark: number)
	local now = os.clock()
	local storm = State.storm
	for index, entry in lamps do
		local power = if dark > 0.35 and not entry.yard:GetAttribute("Dark") then 1 else 0
		-- Titilan (suave, sin destellos bruscos) cuando algo se acerca.
		local haunted = storm.rescueUser ~= 0 and entry.yard:GetAttribute("Owner") == storm.rescueUser
		if power > 0 and (State.eye.state ~= "asleep" or haunted) then
			power = math.clamp(0.62 + math.noise(now * 2.2, index * 7) * 0.75, 0.25, 1)
		end
		for _, lamp in entry.list do
			lamp.light.Enabled = power > 0
			lamp.light.Brightness = 1.5 * power
			lamp.part.Material = if power > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			lamp.part.Color = if power > 0
				then rgb("5A4426"):Lerp(rgb("FFD98F"), power)
				elseif dark > 0.35 then rgb("2B2A30")
				else lamp.color
		end
	end
end

---------------------------------------------------------------- Linternas
local torch: BasePart = nil :: any
local torchLight: SpotLight = nil :: any
local function spot(parent: Instance, brightness: number, shadows: boolean): SpotLight
	local light = Instance.new("SpotLight")
	light.Name = "Flashlight"
	light.Face = Enum.NormalId.Front
	light.Angle = 78
	light.Range = 60
	light.Brightness = brightness
	light.Color = rgb("FFF2D0")
	light.Shadows = shadows
	light.Enabled = false
	light.Parent = parent
	return light
end

local function torches(on: boolean)
	-- La tuya sigue a la cámara; las de los demás salen de su cabeza.
	local character = player.Character
	local head = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	torchLight.Enabled = on and head ~= nil and not State.flying
	if head then
		local look = Workspace.CurrentCamera.CFrame.LookVector
		torch.CFrame = CFrame.lookAt(
			head.Position + Vector3.new(0, 1.6, 0) + look * 1.5,
			head.Position + Vector3.new(0, 1.6, 0) + look * 10
		)
	end
	for _, other in Players:GetPlayers() do
		local root = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local light = root:FindFirstChild("Flashlight") or spot(root, 1.6, false);
			(light :: SpotLight).Enabled = on
		end
	end
end

---------------------------------------------------------------- Ojos del decorado
local dressed: boolean? = nil
local function dress(night: boolean)
	if dressed == night then
		return
	end
	dressed = night
	-- Graneros, depósitos y espantapájaros también miran.
	for _, place in { Workspace:FindFirstChild("Map"), Workspace:FindFirstChild("Monsters") } :: { any } do
		for _, model in place:GetDescendants() do
			if model:IsA("Model") and model:FindFirstChild("Eye") then
				ItemVisual.glow(
					model,
					if night then (if place.Name == "Monsters" then rgb("FF9A2E") else World.EyeColor) else nil
				)
			end
		end
	end
end

---------------------------------------------------------------- El molino
-- Gira a tirones, más deprisa cuanto peor es la noche. Diez veces por segundo bastan: está lejos.
local function millwork()
	local scenery = Workspace:WaitForChild("Map"):WaitForChild("Scenery")
	local blades = scenery:WaitForChild("Blades", 30)
	local hub = blades and blades:FindFirstChild("Hub") :: BasePart?
	if not blades or not hub then
		return
	end
	local axis = hub.CFrame
	local parts: { BasePart } = {}
	local rest: { CFrame } = {}
	local frames: { CFrame } = {}
	for _, part in blades:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(rest, axis:Inverse() * part.CFrame)
		end
	end
	local angle, clock = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.1 or not State.storm then
			return
		end
		local gust = 0.6 + math.noise(os.clock() * 0.5, 3) * 0.8
		angle += clock * (0.35 + World.phase().ef * 0.3) * math.max(0.05, gust)
		clock = 0
		local turned = axis * CFrame.Angles(0, 0, angle)
		for i, offset in rest do
			frames[i] = turned * offset
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

---------------------------------------------------------------- Tus cosas se giran a mirar
local turned: { [Model]: CFrame } = {}
local function stare(on: boolean)
	for model, home in turned do
		if model.Parent then
			model:PivotTo(home)
		end
	end
	table.clear(turned)
	if not on then
		return
	end
	local center = World.center()
	for _, model in CollectionService:GetTagged("YardItem") do
		if model:IsA("Model") then
			local home = model:GetPivot()
			turned[model] = home
			model:PivotTo(CFrame.lookAt(home.Position, Vector3.new(center.X, home.Position.Y, center.Z)))
			ItemVisual.glow(model, World.EyeColor)
		end
	end
end

function Night.start()
	torch = Instance.new("Part")
	torch.Name = "Torch"
	torch.Size = Vector3.one * 0.2
	torch.Transparency = 1
	torch.Anchored = true
	torch.CanCollide = false
	torch.CanTouch = false
	torch.CanQuery = false
	torch.Parent = Fx.folder
	torchLight = spot(torch, 3, true)
	task.spawn(findLamps)
	task.spawn(millwork)

	State.on("eye", function(state: string)
		if state == "open" then
			stare(true)
		elseif state == "asleep" then
			stare(false)
			for _, model in CollectionService:GetTagged("YardItem") do
				ItemVisual.glow(model, nil)
			end
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if not State.storm then
			return
		end
		local _, _, t = World.phase()
		local dark = Night.darkness(t)
		sky(dark, t, dt)
		updateLamps(dark)
		torches(dark > 0.5)
		if Workspace:FindFirstChild("Monsters") then
			dress(dark > 0.5)
		end
	end)
end

return Night
