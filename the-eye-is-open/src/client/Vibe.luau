--!strict
-- Lo que pasa cuando no pasa nada: la niebla, una nana a lo lejos, pasos detrás y una niña que saluda desde el maíz.
-- Nada de esto hace daño. Está para que mires dos veces.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Layout = require(Shared.Layout)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Drawings = require(script.Parent.Drawings)
local Fx = require(script.Parent.Fx)
local Ink = require(script.Parent.Ink)

local Vibe = {}
local player = Players.LocalPlayer
local dice = Random.new()

---------------------------------------------------------------- Rose
type Girl = { model: Model, half: number, wave: { weld: Weld, c0: CFrame }? }
local function girl(): Girl
	local model = Drawings.clone("Rose")
	model.Name = "Rose"
	-- Un poco de luz propia: es papel blanco en mitad de la noche.
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("FFF2D0")
	light.Range = 12
	light.Brightness = 1
	light.Parent = model.PrimaryPart;
	(model :: any).Parent = Fx.folder
	return {
		model = model,
		half = model:GetAttribute("BaseOffset") :: number,
		wave = Drawings.joints(model).ArmR,
	}
end
local function stand(rose: Girl, at: CFrame, turned: number, waving: boolean)
	(rose.model.PrimaryPart :: BasePart).CFrame = at * CFrame.new(0, rose.half, 0) * CFrame.Angles(0, turned, 0)
	if rose.wave then
		local angle = if waving then math.sin(os.clock() * 7) * 24 else 0
		rose.wave.weld.C0 = rose.wave.c0 * CFrame.Angles(0, 0, math.rad(angle))
	end
end

local seen: Girl? = nil
local spot = CFrame.new()
local leaves = 0
-- Aparece lejos, dentro de lo que ya estabas mirando. Si te acercas, ya no está.
function Vibe.glimpse(root: BasePart): boolean
	if seen then
		return false
	end
	local look = Workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return false
	end
	-- Prueba unos cuantos sitios: dentro de la granja y nunca pegada al tornado.
	local at: Vector3? = nil
	for _ = 1, 12 do
		local way = CFrame.Angles(0, math.rad(dice:NextNumber(-28, 28)), 0):VectorToWorldSpace(look.Unit)
		local try = root.Position * Vector3.new(1, 0, 1) + way * dice:NextNumber(58, 90)
		if try.Magnitude < 185 and (try - World.center()).Magnitude > 45 then
			at = try
			break
		end
	end
	if not at then
		return false
	end
	spot = CFrame.lookAt(at, Vector3.new(root.Position.X, 0, root.Position.Z))
	seen = girl()
	leaves = os.clock() + 7
	Fx.play("Lullaby", 1, 0.55)
	return true
end

local function body(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Lo que dice cuando te acercas. De día, cosas suyas; de noche, lo que ella sabe de esa noche (y nunca miente).
local bubble: BillboardGui? = nil
local bubbleText: TextLabel? = nil
local hushAt, talkAgain, said = 0, 0, 0
local function talk(rose: Girl, night: boolean)
	local now = os.clock()
	if now < talkAgain then
		return
	end
	local gui, label = bubble, bubbleText
	if not gui or not label then
		local made = Instance.new("BillboardGui")
		made.Name = "Says"
		made.Size = UDim2.fromOffset(300, 84)
		made.StudsOffsetWorldSpace = Vector3.new(0, 5.4, 0)
		made.MaxDistance = 60
		made.ResetOnSpawn = false
		made.Parent = player:WaitForChild("PlayerGui")
		local words = Instance.new("TextLabel")
		words.Size = UDim2.fromScale(1, 1)
		words.BackgroundTransparency = 1
		words.FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold)
		words.TextSize = 27
		words.TextWrapped = true
		words.TextYAlignment = Enum.TextYAlignment.Bottom
		words.TextColor3 = Color3.fromHex("FFF4DC")
		local edge = Instance.new("UIStroke")
		edge.Color = Color3.fromHex("17120F")
		edge.Thickness = 3
		edge.Parent = words
		words.Parent = made
		bubble, bubbleText, gui, label = made, words, made, words
	end
	local omen = State.omen
	local line = night and omen and Almanac.RoseTonight[omen.id]
	if not line then
		said = said % #Almanac.RoseSays + 1
		line = Almanac.RoseSays[said]
	end
	(label :: TextLabel).Text = line :: string
	local shown = gui :: BillboardGui
	shown.Adornee = rose.model.PrimaryPart
	shown.Enabled = true
	hushAt, talkAgain = now + 6, now + 24
	Fx.play("Page", 1.3, 0.5)
end

local home: { [Player]: Girl } = {}
local doors: { [Player]: Model } = {}
local function keepRose(night: boolean)
	if bubble and bubble.Enabled and os.clock() > hushAt then
		bubble.Enabled = false
	end
	-- Quien la ha traído a casa la tiene en su parcela, de día y de noche.
	for _, other in Players:GetPlayers() do
		local yard = other:GetAttribute("Rose") and Vibe.yardOf(other)
		if yard and not home[other] then
			home[other] = girl()
		end
		local rose = home[other]
		if rose and yard then
			local root = body()
			local place = Layout.yardCFrame(yard) * CFrame.new(23, 0.6, -21)
			local face = if root then Vector3.new(root.Position.X, place.Position.Y, root.Position.Z) else Vector3.zero
			local close = root and (root.Position - place.Position).Magnitude < 26
			if close and State.eye.state == "asleep" and not State.flying then
				talk(rose, night)
			end
			-- Y quien ha dibujado la puerta la tiene al lado, entreabierta.
			if other:GetAttribute("Home") and not doors[other] then
				local door = Drawings.clone("LittleDoor")
				door.Name = "LittleDoor"
				local lamp = Instance.new("PointLight")
				lamp.Color = Color3.fromHex("FFD98A")
				lamp.Range = 16
				lamp.Brightness = 1.6
				lamp.Parent = door.PrimaryPart;
				(door.PrimaryPart :: BasePart).CFrame = Layout.yardCFrame(yard)
					* CFrame.new(25.4, 0.6 + door:GetAttribute("BaseOffset") :: number, -14.6)
					* CFrame.Angles(0, math.rad(90), 0)
				door.Parent = Fx.folder
				doors[other] = door
			end
			if (face - place.Position).Magnitude > 1 then
				stand(rose, CFrame.lookAt(place.Position, face), 0, close == true)
			end
		end
	end
	for other, rose in home do
		if other.Parent == nil then
			if bubble and bubble.Adornee == rose.model.PrimaryPart then
				bubble.Enabled = false
				bubble.Adornee = nil
			end
			rose.model:Destroy()
			home[other] = nil
			if doors[other] then
				doors[other]:Destroy()
				doors[other] = nil
			end
		end
	end
end
function Vibe.yardOf(other: Player): number?
	local map = Workspace:FindFirstChild("Map")
	local yards = map and map:FindFirstChild("Yards")
	for index = 1, 8 do
		local yard = yards and yards:FindFirstChild("Yard" .. index)
		if yard and yard:GetAttribute("Owner") == other.UserId then
			return index
		end
	end
	return nil
end

function Vibe.start()
	local fog = 0
	local nextAt = os.clock() + 40
	local turn = 0
	RunService.PreRender:Connect(function(dt)
		if not State.storm then
			return
		end
		local phase = World.phase()
		local omen = State.omen
		local goal = if omen and omen.mood.fog and phase.ef > 0 then 1 else 0
		fog += (goal - fog) * math.min(1, dt * 0.5)
		Ink.fog = fog
		Ink.home = player:GetAttribute("Home") == true
		keepRose(phase.ef > 0)
		local root = body()
		local rose = seen
		if rose then
			local left = leaves - os.clock()
			local close = root and (root.Position - spot.Position).Magnitude < 46
			if close and left > 0.4 then
				leaves = os.clock() + 0.4
				left = 0.4
			end
			if left <= 0 or phase.ef == 0 then
				rose.model:Destroy()
				seen = nil
			else
				-- Es de papel: para irse, se pone de canto.
				stand(rose, spot, math.rad(90) * (1 - math.clamp(left / 0.4, 0, 1)), true)
			end
		end
		if os.clock() < nextAt or not root or phase.ef == 0 then
			return
		end
		if State.eye.state ~= "asleep" or State.danger > 0.2 or State.flying or State.indoors then
			nextAt = os.clock() + 6
			return
		end
		nextAt = os.clock() + dice:NextNumber(38, 70)
		turn += 1
		local found = player:GetAttribute("Rose") == true
		if turn % 3 == 1 and not found then
			if not Vibe.glimpse(root) then
				nextAt = os.clock() + 5
				turn -= 1
			end
		elseif turn % 3 == 2 then
			Fx.play("Lullaby", 0.82, 0.3)
		else
			-- Tres pasos, detrás.
			for i = 1, 3 do
				task.delay(i * 0.55, function()
					Fx.play("Reel", 0.28, 0.9)
				end)
			end
		end
	end)
end

return Vibe
