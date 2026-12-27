--!strict
-- Piezas de interfaz reutilizables: mismo trazo grueso y mismos colores en todo el juego.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fx = require(script.Parent.Parent.Fx)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemVisual = require(Shared.ItemVisual)

local Theme = {}

-- Letra de imprenta. La gótica se queda en los letreros de madera: en mayúsculas y con prisa no se lee.
local PRINT = Font.fromEnum(Enum.Font.Merriweather).Family
Theme.Body = Font.new(PRINT, Enum.FontWeight.Bold)
Theme.Title = Font.new(PRINT, Enum.FontWeight.Heavy)
local TITLE_FROM = 27 -- a partir de este tamaño, titular
Theme.Ink = Color3.fromHex("2B211C")
Theme.Panel = Color3.fromHex("F2E6C9")
Theme.Card = Color3.fromHex("FBF3DC")
Theme.Blue = Color3.fromHex("557F9E")
Theme.Green = Color3.fromHex("6F9A4E")
Theme.Yellow = Color3.fromHex("E9B93A")
Theme.Orange = Color3.fromHex("D47A35")
Theme.Red = Color3.fromHex("C8322B")
Theme.Purple = Color3.fromHex("7C5F92")
Theme.Pink = Color3.fromHex("CC7F90")
Theme.Grey = Color3.fromHex("A39880")
Theme.White = Color3.fromHex("FFF8E6")

type Props = { [any]: any }

function Theme.new(class: string, props: Props, children: { Instance }?): any
	local instance = Instance.new(class) :: any
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end
local new = Theme.new

function Theme.corner(radius: number?): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, math.ceil((radius or 14) * 0.4)) })
end

-- UIScale no afecta al grosor de los contornos: se ajustan aquí.
Theme.scale = 1
local strokes: { [UIStroke]: number } = setmetatable({}, { __mode = "k" }) :: any

function Theme.stroke(color: Color3?, thickness: number?, onText: boolean?): UIStroke
	local stroke = new("UIStroke", {
		Color = color or Theme.Ink,
		Thickness = math.max(1, (thickness or 3) * Theme.scale),
		ApplyStrokeMode = if onText then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
	strokes[stroke] = thickness or 3
	return stroke
end

function Theme.pad(x: number, y: number?): UIPadding
	local h, v = UDim.new(0, x), UDim.new(0, y or x)
	return new("UIPadding", { PaddingLeft = h, PaddingRight = h, PaddingTop = v, PaddingBottom = v })
end

function Theme.list(gap: number, horizontal: boolean?, align: Enum.HorizontalAlignment?): UIListLayout
	return new("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,
	})
end

-- Texto con contorno. props sobrescribe lo que haga falta.
function Theme.text(text: string, size: number, props: Props?, outline: number?): TextLabel
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = if size >= TITLE_FROM then Theme.Title else Theme.Body,
		Text = text,
		TextSize = if size >= TITLE_FROM then size * 0.92 else size * 0.86,
		TextColor3 = if outline == 0 then Theme.Ink else Theme.White,
		Size = UDim2.new(1, 0, 0, size + 6),
	})
	if outline ~= 0 then
		Theme.stroke(Theme.Ink, outline or 2.5, true).Parent = label
	end
	for key, value in props or {} do
		label[key] = value
	end
	return label
end

function Theme.pop(gui: GuiObject, from: number?)
	local scale = gui:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = gui })
	scale.Scale = from or 0.6
	TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

function Theme.tween(object: Instance, seconds: number, goal: Props, style: Enum.EasingStyle?): Tween
	local tween = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goal
	)
	tween:Play()
	return tween
end

-- Botón con "suelo" oscuro debajo que se hunde al pulsar.
function Theme.button(text: string, color: Color3, props: Props, onClick: () -> ()): TextButton
	local button = new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = color,
		FontFace = Theme.Title,
		Text = text,
		TextColor3 = Theme.White,
		TextSize = 18,
		Size = UDim2.new(1, 0, 0, 46),
	}, { Theme.corner(12), Theme.stroke(Theme.Ink, 3), Theme.stroke(Theme.Ink, 2, true) })
	button:FindFirstChildOfClass("UIStroke").Name = "Border"
	new(
		"UIGradient",
		{ Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("DCCDA7")), Parent = button }
	)
	for key, value in props do
		button[key] = if key == "TextSize" then value * 0.88 else value
	end
	local scale = new("UIScale", { Parent = button })
	button.MouseButton1Down:Connect(function()
		Theme.tween(scale, 0.07, { Scale = 0.92 })
	end)
	local function up()
		Theme.tween(scale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
	button.Activated:Connect(function()
		Fx.play("Click")
		onClick()
	end)
	return button
end

-- Barra de progreso. Devuelve el marco y una función para fijar su valor (0..1).
function Theme.bar(color: Color3, props: Props): (Frame, (number) -> (), Frame)
	local fill = new(
		"Frame",
		{ Name = "Fill", BackgroundColor3 = color, Size = UDim2.fromScale(0, 1) },
		{ Theme.corner(10) }
	)
	local frame = new(
		"Frame",
		{ BackgroundColor3 = Color3.fromHex("4A3D30"), Size = UDim2.new(1, 0, 0, 20) },
		{ Theme.corner(10), Theme.stroke(Theme.Ink, 3), fill }
	)
	for key, value in props do
		(frame :: any)[key] = value
	end
	return frame, function(value: number)
		fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
	end, fill
end

-- Retrato 3D de un objeto. shadow = silueta para lo que aún no se ha descubierto.
function Theme.portrait(kind: string, variant: string?, size: number, props: Props, shadow: boolean?): ViewportFrame
	local frame = new("ViewportFrame", {
		BackgroundTransparency = 1,
		Ambient = if shadow then Color3.new() else Color3.fromHex("CFC6B2"),
		LightColor = if shadow then Color3.new() else Color3.fromHex("FFF4DC"),
		LightDirection = Vector3.new(0.4, -1, 0.7),
		Size = UDim2.fromScale(1, 1),
	})
	if shadow then
		frame.ImageColor3 = Color3.fromHex("3B3028")
	end
	local model = ItemVisual.create(kind, variant, 1, 1)
	model:PivotTo(CFrame.new())
	local extent = model:GetAttribute("Extent") :: Vector3
	model.Parent = frame
	local camera = new("Camera", { FieldOfView = 30, Parent = frame })
	local distance = extent.Magnitude * (1.55 + math.min(size, 3) * 0)
	camera.CFrame = CFrame.lookAt(Vector3.new(-0.5, 0.3, -1).Unit * distance, Vector3.zero)
	frame.CurrentCamera = camera
	for key, value in props do
		(frame :: any)[key] = value
	end
	return frame
end

-- Un ojo dibujado, como un grabado: tiras verticales que forman la almendra. Devuelve el marco y una función
-- para abrirlo (0..1). shadow = solo la silueta; line = color del trazo (sobre negro, hace falta otro).
local STRIPS = 30
function Theme.eye(props: Props, shadow: boolean?, line: Color3?): (Frame, (number) -> ())
	local ink = if shadow then Color3.fromHex("3B3028") else line or Theme.Ink
	local frame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 120) })
	local function strip(x: number, width: number, color: Color3, z: number): Frame
		return new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.5),
			Size = UDim2.fromScale(width, 0),
			BackgroundColor3 = color,
			ZIndex = z,
			Parent = frame,
		})
	end
	local lids, whites, heights = {}, {}, {}
	for i = 1, STRIPS do
		local x = (i - 0.5) / STRIPS
		local u = x * 2 - 1
		heights[i] = 0.62 * (1 - math.abs(u) ^ 1.7)
		lids[i] = strip(x, 1.12 / STRIPS, ink, 2)
		whites[i] = strip(x, 1.12 / STRIPS, if shadow then ink else Color3.fromHex("F2E6C9"), 3)
	end
	-- Pestañas, solo arriba, cada una de un largo
	local lashes = {}
	for i = 1, 7 do
		local u = (i - 4) / 3 * 0.78
		lashes[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromScale(0.022, 0.13 + (i % 2) * 0.05),
			Rotation = u * 42,
			BackgroundColor3 = ink,
			ZIndex = 1,
			Parent = frame,
		})
	end
	local function disc(color: Color3, z: number): Frame
		local round = strip(0.5, 0.4, color, z)
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = round })
		return round
	end
	local iris, pupil = disc(Color3.fromHex("E5322D"), 4), disc(Color3.fromHex("17120F"), 5)
	for key, value in props do
		(frame :: any)[key] = value
	end
	local function set(open: number)
		open = math.clamp(open, 0, 1)
		for i, height in heights do
			lids[i].Size = UDim2.fromScale(1.12 / STRIPS, height * open + 0.075)
			whites[i].Size = UDim2.fromScale(1.12 / STRIPS, math.max(0, height * open - 0.015))
		end
		for i, lash in lashes do
			local u = (i - 4) / 3 * 0.78
			lash.Position = UDim2.fromScale(0.5 + u * 0.5, 0.5 - 0.31 * (1 - math.abs(u) ^ 1.7) * open)
		end
		iris.Size = UDim2.fromScale(0.42, math.min(0.42, 0.56 * open))
		pupil.Size = UDim2.fromScale(0.09, math.min(0.34, 0.46 * open))
		iris.Visible, pupil.Visible = open > 0.05 and not shadow, open > 0.05 and not shadow
	end
	set(1)
	return frame, set
end

-- Retrato de una criatura del almanaque. shadow = silueta de lo que aún no has visto.
function Theme.creature(id: string, props: Props, shadow: boolean?): GuiObject
	if id == "Eye" then
		local holder = new("Frame", { BackgroundTransparency = 1 })
		Theme.eye({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.86, 0.86),
			Parent = holder,
		}, shadow)
		new("UIAspectRatioConstraint", { Parent = holder:FindFirstChildOfClass("Frame") })
		for key, value in props do
			holder[key] = value
		end
		return holder
	end
	local frame = new("ViewportFrame", {
		BackgroundTransparency = 1,
		Ambient = if shadow then Color3.new() else Color3.fromHex("CFC6B2"),
		LightColor = if shadow then Color3.new() else Color3.fromHex("FFF4DC"),
		LightDirection = Vector3.new(0.4, -1, 0.7),
	})
	if shadow then
		frame.ImageColor3 = Color3.fromHex("3B3028")
	end
	local model: Model
	local extent: Vector3
	if id == "Mimic" or id == "Hollow" then
		model = ItemVisual.create(if id == "Mimic" then "Duck" else "Cow", nil, 1, 1)
		ItemVisual.hollow(model, Color3.fromHex("E5322D"), Color3.fromHex("2B211C"))
		ItemVisual.jaws(model, Color3.fromHex("E5322D"))
		extent = model:GetAttribute("Extent") :: Vector3
	else
		local source = ReplicatedStorage:WaitForChild("Monsters"):WaitForChild(id) :: Model
		model = source:Clone()
		if id ~= "Rose" and id ~= "Page" then
			ItemVisual.glow(model, Color3.fromHex("E5322D"))
		end
		extent = model:GetAttribute("Size") :: Vector3
	end
	model:PivotTo(CFrame.new())
	model.Parent = frame
	local camera = new("Camera", { FieldOfView = 30, Parent = frame })
	camera.CFrame = CFrame.lookAt(Vector3.new(-0.42, 0.12, -1).Unit * extent.Magnitude * 1.75, Vector3.zero)
	frame.CurrentCamera = camera
	for key, value in props do
		frame[key] = value
	end
	return frame
end

-- Marco raíz del tamaño de la pantalla segura. Dentro, todo se diseña para 1280x720 y se escala solo;
-- en teléfonos se agranda para que se lea y se pueda tocar. onFit(ancho, alto) recibe el espacio disponible.
function Theme.canvas(name: string, order: number, onFit: ((number, number) -> ())?): Frame
	local gui = new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local scale = new("UIScale", {})
	local frame = new(
		"Frame",
		{ Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui },
		{ scale }
	)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function fit()
		local size = gui.AbsoluteSize
		if size.X < 10 or size.Y < 10 then
			size = Vector2.new(1280, 684)
		end
		local value = math.min(size.X / 1280, size.Y / 684)
		if size.Y < 500 then
			value *= 1.35
		end
		value = math.clamp(value, 0.5, 1.6)
		scale.Scale = value
		frame.Size = UDim2.fromScale(1 / value, 1 / value)
		if Theme.scale ~= value then
			Theme.scale = value
			for stroke, base in strokes do
				stroke.Thickness = math.max(1, base * value)
			end
		end
		if onFit then
			onFit(size.X / value, size.Y / value)
		end
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return frame
end

return Theme
