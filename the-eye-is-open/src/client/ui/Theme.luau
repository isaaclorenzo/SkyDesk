--!strict
-- Piezas de interfaz reutilizables: mismo trazo grueso y mismos colores en todo el juego.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Fx = require(script.Parent.Parent.Fx)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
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
