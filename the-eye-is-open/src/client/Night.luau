--!strict
-- El día adorable y la noche que no lo es: luz, faroles, linternas y ojos encendidos.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local ItemVisual = require(Shared.ItemVisual)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Ink = require(script.Parent.Ink)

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
	local goal = if State.eye.state == "open" then 1 else 0
	red += (goal - red) * math.min(1, dt * (if goal > red then 9 else 3))
	-- Al despertar, el papel se enrojece a pulsos: es el aviso.
	local pulse = if State.eye.state == "stirring" then 0.22 + 0.16 * math.sin(os.clock() * 7) else 0
	Ink.step(dark, math.max(red, pulse), State.storm.type, State.paper, t, dt)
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
				light.Color = rgb("FFCB66")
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
				then rgb("5A4426"):Lerp(Ink.Butter, power)
				elseif dark > 0.35 then Ink.Black
				else lamp.color
		end
	end
end

---------------------------------------------------------------- El color es refugio
-- Tus cosas conservan su color mientras tu parcela tenga luz. Si se apaga, la tinta también las alcanza.
local function drain()
	local yards = Workspace:WaitForChild("Map"):WaitForChild("Yards")
	local function refresh(model: Instance)
		local owner = model:GetAttribute("Owner")
		for index = 1, Config.MaxPlayers do
			local yard = yards:FindFirstChild("Yard" .. index)
			if yard and yard:GetAttribute("Owner") == owner then
				if yard:GetAttribute("Dark") then
					Ink.wash(model, 0)
				else
					Ink.restore(model)
				end
			end
		end
	end
	for index = 1, Config.MaxPlayers do
		yards:WaitForChild("Yard" .. index):GetAttributeChangedSignal("Dark"):Connect(function()
			for _, model in CollectionService:GetTagged("YardItem") do
				refresh(model)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("YardItem"):Connect(refresh)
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
				if place.Name == "Monsters" then
					if night then
						Ink.wash(model, 0.1)
					else
						Ink.restore(model)
					end
				end
				ItemVisual.glow(
					model,
					if night then (if place.Name == "Monsters" then Ink.Red else World.EyeColor) else nil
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
	local angle, clock, push = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.1 or not State.storm then
			return
		end
		local gust = 0.6 + math.noise(os.clock() * 0.5, 3) * 0.8
		-- Con gente corriendo alrededor, coge velocidad; y le dura un rato.
		local chore = State.chore
		local goal = if chore and chore.id == "Mill" then (chore.done[1] or 0) * 1.6 else 0
		push += (goal - push) * math.min(1, clock * (if goal > push then 2 else 0.06))
		angle += clock * ((0.35 + World.phase().ef * 0.3) * math.max(0.05, gust) + push)
		clock = 0
		local turned = axis * CFrame.Angles(0, 0, angle)
		for i, offset in rest do
			frames[i] = turned * offset
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

---------------------------------------------------------------- El columpio
-- Uno está quieto. El otro lleva sesenta años con alguien encima. Cuando el Ojo se abre, también se para.
local function swings()
	local scenery = Workspace:WaitForChild("Map"):WaitForChild("Scenery")
	scenery:WaitForChild("SwingSet", 30)
	local parts: { BasePart }, rest: { CFrame }, frames: { CFrame } = {}, {}, {}
	local axis: CFrame? = nil
	for _, swing in scenery:GetChildren() do
		local hub = swing.Name == "Swing" and swing:GetAttribute("Sways") and swing:FindFirstChild("Hub")
		if hub then
			axis = (hub :: BasePart).CFrame
			for _, part in swing:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(parts, part)
					table.insert(rest, (axis :: CFrame):Inverse() * part.CFrame)
				end
			end
		end
	end
	if not axis then
		return
	end
	local home: CFrame = axis
	local swung, high, clock = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.05 or not State.storm then
			return
		end
		if State.eye.state ~= "open" then
			local goal = if World.phase().ef > 0 then 30 else 5
			high += (goal - high) * math.min(1, clock * 0.4)
			swung += clock * 1.9
			local turned = home * CFrame.Angles(math.rad(math.sin(swung) * high), 0, 0)
			for i, offset in rest do
				frames[i] = turned * offset
			end
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		clock = 0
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
	Ink.start()
	task.spawn(findLamps)
	task.spawn(drain)
	task.spawn(millwork)
	task.spawn(swings)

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
