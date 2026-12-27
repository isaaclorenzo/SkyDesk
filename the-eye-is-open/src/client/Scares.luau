--!strict
-- Lo que te persigue y lo que te engaña: espantapájaros, impostores y sustos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Horror = require(Shared.Horror)
local ItemVisual = require(Shared.ItemVisual)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)
local Theme = require(script.Parent.ui.Theme)

local Scares = {}
local player = Players.LocalPlayer
local BLACK, RED = Color3.fromHex("17120F"), Color3.fromHex("E5322D")

---------------------------------------------------------------- Susto a pantalla completa
local scareGui: ScreenGui
local function gentle(): boolean
	local p = State.profile
	return p ~= nil and p.settings.scares == false
end

-- make crea el monstruo; center es la altura (en el modelo) a la que mira la cámara.
-- front y side: dónde queda la cara respecto al centro del modelo (los animales la llevan muy adelantada).
function Scares.jump(make: () -> Model, center: number, reach: number, front: number?, side: number?)
	if gentle() then
		return
	end
	local shade = Theme.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.08,
		Parent = scareGui,
	})
	local view = Theme.new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromHex("5A4A4A"),
		LightColor = Color3.fromHex("FFE0BC"),
		LightDirection = Vector3.new(0.2, 0.9, 0.6),
		Parent = shade,
	})
	local model = make()
	model:PivotTo(CFrame.new())
	model.Parent = view
	local camera = Theme.new("Camera", { FieldOfView = 50, Parent = view })
	view.CurrentCamera = camera
	Fx.play("Scare")
	Fx.shake(2.2)
	Vfx.splat(BLACK, 4)
	Vfx.splat(RED, 2)
	local born = os.clock()
	local x, z = side or 0, front or 0
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local age = os.clock() - born
		if age > 0.95 then
			connection:Disconnect()
			shade:Destroy()
			return
		end
		-- Se abalanza de golpe y se queda temblando.
		local rush = 1 - (1 - math.clamp(age / 0.16, 0, 1)) ^ 3
		local distance = reach * (3.4 - rush * 2.4)
		local tremble = math.sin(age * 38) * 0.05 * rush
		camera.CFrame = CFrame.lookAt(Vector3.new(x + tremble * reach, center, z - distance), Vector3.new(x, center, z))
			* CFrame.Angles(0, 0, tremble)
		if age > 0.7 then
			shade.BackgroundTransparency = 0.08 + (age - 0.7) / 0.25 * 0.92
			view.ImageTransparency = (age - 0.7) / 0.25
		end
	end)
end

---------------------------------------------------------------- Posturas de los espantapájaros
-- Solo cambian de postura al moverse, y solo se mueven cuando nadie mira: nunca los pillas haciéndolo.
local bones: { [Instance]: { [string]: CFrame } } = {}
local stood: { [Instance]: CFrame } = {}
local dice = Random.new()

-- near: 0 lejos (en cruz, como un espantapájaros cualquiera) … 1 encima de ti (brazos extendidos).
local function pose(model: Instance, near: number, wild: number)
	local rest = bones[model]
	if not rest then
		rest = {}
		for _, name in { "Head", "ArmL", "ArmR" } do
			local joint = model:FindFirstChild(name)
			local weld = joint and joint:FindFirstChild("RootWeld") :: Weld?
			if weld then
				rest[name] = weld.C0
			end
		end
		bones[model] = rest
		model.Destroying:Once(function()
			bones[model], stood[model] = nil :: any, nil :: any
		end)
	end
	local function turn(name: string, x: number, y: number, z: number)
		local joint = model:FindFirstChild(name)
		local weld = joint and joint:FindFirstChild("RootWeld") :: Weld?
		if weld and rest[name] then
			weld.C0 = rest[name] * CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
		end
	end
	local function roll(range: number): number
		return dice:NextNumber(-range, range) * wild
	end
	turn("Head", roll(8) - near * 6, roll(26), roll(14 + near * 22))
	for i, name in { "ArmL", "ArmR" } do
		local side = i * 2 - 3
		-- Un brazo siempre va más adelantado que el otro.
		local lead = near * dice:NextNumber(0.65, 1)
		turn(name, lead * 62 + roll(10), side * lead * 46 + roll(12), roll(10 + 8 * near))
	end
end
Scares.pose = pose

function Scares.scarecrow()
	-- El susto te lo da el que te ha cogido.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local kind, closest = "Scarecrow", math.huge
	local monsters = Workspace:FindFirstChild("Monsters")
	for _, crow in if monsters and root then monsters:GetChildren() else {} do
		if crow:IsA("Model") and crow.PrimaryPart then
			local distance = ((crow.PrimaryPart :: BasePart).Position - (root :: BasePart).Position).Magnitude
			if distance < closest then
				kind, closest = (crow:GetAttribute("Kind") :: string?) or kind, distance
			end
		end
	end
	local template = ReplicatedStorage:WaitForChild("Monsters"):WaitForChild(kind) :: Model
	Scares.jump(function()
		local model = template:Clone()
		ItemVisual.glow(model, RED)
		pose(model, 1, 0.5)
		return model
	end, template:GetAttribute("Face") :: number, template:GetAttribute("Reach") :: number)
end

-- Los demás dibujos: el que te ha llevado, de cerca.
local FACE = { Goat = 5, Dog = 4.6, Lantern = 7.5, Noon = 3, Doll = 2.2, Extra = 2.6 } :: { [string]: number }
function Scares.drawing(id: string)
	local template = ReplicatedStorage:WaitForChild("Monsters"):FindFirstChild(id) :: Model?
	if not template then
		return
	end
	-- La cara está donde están los ojos.
	local root = template.PrimaryPart :: BasePart
	local face, count, wide = Vector3.zero, 0, 0
	for _, part in template:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Eye" then
			local at = root.CFrame:PointToObjectSpace(part.Position)
			face, count = face + at, count + 1
			wide = math.max(wide, part.Size.Magnitude)
		end
	end
	face = if count > 0 then face / count else Vector3.new(0, template:GetAttribute("Face") :: number, 0)
	local reach = math.max(FACE[id] or 2.4, wide * 2)
	Scares.jump(function()
		local model = template:Clone()
		ItemVisual.glow(model, RED)
		return model
	end, face.Y - reach * (if id == "Lantern" then -0.1 else 0.2), reach, face.Z, face.X * 0.6)
end

local function nightmare(item: any): Model
	local model = ItemVisual.create(item.k, item.v, 1, 1)
	ItemVisual.hollow(model, World.MimicColor, BLACK)
	ItemVisual.jaws(model, RED)
	return model
end

-- Se encuadra por los ojos, sea un pato o un autobús.
function Scares.mimic(item: any)
	local sample = nightmare(item)
	local extent = sample:GetAttribute("Extent") :: Vector3
	local eye = sample:FindFirstChild("Eye")
	local weld = eye and eye:FindFirstChild("RootWeld") :: Weld?
	local height = if weld then weld.C0.Position.Y - extent.Y * 0.1 else 0
	local front = if weld then math.abs(weld.C0.Position.Z) else 0
	Scares.jump(function()
		return sample
	end, height, front + math.max(3.2, math.min(extent.X, extent.Y) * 0.85))
end

---------------------------------------------------------------- Impostor suelto por tu parcela
local function rampage(yard: number, item: any, seconds: number)
	local model = nightmare(item)
	model.Name = "Loose"
	model.Parent = Workspace
	local half = model:GetAttribute("Half") :: number
	local home = Layout.yardCFrame(yard)
	local ends = World.now() + seconds
	Vfx.hold("Smoke", model.PrimaryPart :: BasePart, 8, { color = BLACK, scale = 1.4 })
	Vfx.hold("Drip", model.PrimaryPart :: BasePart, 14, { scale = 2 })
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local left = ends - World.now()
		if left <= 0 then
			connection:Disconnect()
			Vfx.blot(model:GetPivot().Position, 2)
			Vfx.at("Smoke", model:GetPivot().Position, 8, { color = BLACK, scale = 1.6 })
			model:Destroy()
			return
		end
		local t = left * 0.9
		local a = home * Vector3.new(math.sin(t) * 19, 0, math.cos(t * 1.37) * 17)
		local b = home * Vector3.new(math.sin(t - 0.05) * 19, 0, math.cos((t - 0.05) * 1.37) * 17)
		local hop = math.abs(math.sin(left * 5)) * 4
		if (a - b).Magnitude > 0.01 then
			model:PivotTo(CFrame.lookAt(a, b) + Vector3.new(0, half + 0.8 + hop, 0))
		end
	end)
end

---------------------------------------------------------------- Bucle
local function carriedMimic(): Model?
	local character = player.Character
	for _, child in if character then character:GetChildren() else {} do
		if child.Name == "Carried" and child:GetAttribute("Mimic") then
			return child :: Model
		end
	end
	return nil
end

function Scares.start()
	scareGui = Theme.new("ScreenGui", {
		Name = "Scares",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 50,
		Parent = player:WaitForChild("PlayerGui"),
	})

	State.on("flight", function(reason: string)
		if reason == "scarecrow" then
			Scares.scarecrow()
		elseif Almanac.Alias[reason] and Almanac.ById[Almanac.Alias[reason]].model then
			Scares.drawing(Almanac.Alias[reason])
		end
	end)
	Net.on("mimicHome", function(userId: number, yard: number, item: any, seconds: number, eaten: number)
		Fx.play("LightsOut")
		rampage(yard, item, seconds)
		if userId == player.UserId then
			Scares.mimic(item)
			State.fire("mimicHome", item, eaten)
		end
	end)

	local lookClock, behindAt, glance = 0, 0, false
	RunService.Heartbeat:Connect(function(dt)
		local storm = State.storm
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not storm or not root then
			return
		end
		local phase = World.phase()
		local camera = Workspace.CurrentCamera.CFrame
		lookClock += dt
		if phase.ef >= 1 and lookClock >= 0.2 then
			lookClock = 0
			Net.toServer("look", camera.Position, camera.LookVector)
		end

		-- El que te sigue a ti
		local danger = 0
		local monsters = Workspace:FindFirstChild("Monsters")
		if phase.ef > 0 and monsters and not State.flying then
			for _, crow in monsters:GetChildren() do
				if not crow:IsA("Model") or not crow.PrimaryPart then
					continue
				end
				local cf = (crow.PrimaryPart :: BasePart).CFrame
				if stood[crow] ~= cf then
					local before = stood[crow]
					stood[crow] = cf
					if before and (before.Position - cf.Position).Magnitude > 1 then
						-- No lo has visto moverse, pero ha dejado caer algo.
						local foot = cf.Position - Vector3.new(0, 4, 0)
						Vfx.at("Feather", cf.Position + Vector3.new(0, 4, 0), 3)
						Vfx.at("Leaf", foot, 3, { color = Color3.fromHex("D9B44A") })
						Vfx.at("Puff", foot, 2, { scale = 0.6, color = Vfx.Dust })
					end
					local gap = (cf.Position - root.Position).Magnitude
					pose(crow, 1 - math.clamp((gap - 12) / 60, 0, 1), 1)
				end
				if crow:GetAttribute("Target") == player.UserId then
					local position = cf.Position
					local distance = (position - root.Position).Magnitude
					danger = math.max(danger, math.clamp(1 - (distance - 8) / 60, 0, 1))
					if
						distance < 32
						and not Horror.sees(camera.Position, camera.LookVector, position)
						and os.clock() - behindAt > 9
					then
						behindAt = os.clock()
						State.fire("behind")
					end
				end
			end
		end
		State.danger += (danger - State.danger) * math.min(1, dt * 4)
		-- Un solo latido para las dos cosas: ruido alto o algo cerca.
		local pulse = math.max(
			State.danger,
			math.clamp((State.eye.noise - 0.55) * 2, 0, 0.8),
			if State.eye.state ~= "asleep" then 0.9 else 0
		)
		Fx.loop("Heartbeat", if phase.ef > 0 then pulse * 0.8 else 0, 0.8 + pulse * 0.6)

		-- Lo que llevas encima susurra si no es lo que parece
		local mimic = carriedMimic()
		Fx.loop("Whisper", if mimic then 0.5 else 0)
		if mimic then
			-- Con las gafas de Walt se les nota mucho más.
			local every = if State.profile and State.profile.story.keepsake == "Glasses" then 1.4 else 3.6
			local now = (World.now() + (mimic:GetAttribute("Mimic") :: number)) % every < 0.6
			if now ~= glance then
				glance = now
				ItemVisual.glow(mimic, if now then World.MimicColor else nil)
			end
		end
	end)
end

return Scares
