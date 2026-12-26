--!strict
-- Crea copias de los modelos con su tamaño y su variante aplicados.
local Items = require(script.Parent.Items)
local templates = game:GetService("ReplicatedStorage"):WaitForChild("Items")

local ItemVisual = {}

local function paint(model: Model, variantId: string)
	local variant = Items.Variants[variantId]
	if not variant then
		return
	end
	for _, part in model:GetChildren() do
		-- Los ojos y la boca se quedan como están: siguen siendo personajes.
		if part:IsA("BasePart") and (part.Name == "Part" or part.Name == "Detail") then
			part.Color = part.Color:Lerp(variant.color, variant.blend)
			if part.Material ~= Enum.Material.Neon then
				-- El neón en todo el cuerpo ciega: solo brillan las piezas pequeñas.
				if variant.material == "Neon" then
					if part.Size.Magnitude < 3.2 then
						part.Material = Enum.Material.Neon
					end
				else
					part.Material = (Enum.Material :: any)[variant.material]
				end
			end
		end
	end
end

-- Ojos encendidos. Sin color, vuelven a ser los de siempre.
function ItemVisual.glow(model: Instance, color: Color3?)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Eye" then
			if not part:GetAttribute("Day") then
				part:SetAttribute("Day", part.Color)
			end
			part.Color = color or part:GetAttribute("Day") :: any
			part.Material = if color then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- Quita los adornos y las piezas diminutas: para lo que se ve de lejos en un móvil.
function ItemVisual.strip(model: Instance)
	local extent = model:GetAttribute("Extent") :: Vector3?
	local tiny = if extent then math.max(extent.X, extent.Y, extent.Z) * 0.105 else 0
	for _, part in model:GetChildren() do
		if part.Name == "Detail" or part.Name == "Glint" then
			part:Destroy()
		elseif part:IsA("BasePart") and (part.Name == "Part" or part.Name == "Tooth") then
			if math.max(part.Size.X, part.Size.Y, part.Size.Z) < tiny then
				part:Destroy()
			end
		end
	end
end

local BONE, GUM, TONGUE = Color3.fromHex("E8DFC0"), Color3.fromHex("4A0C18"), Color3.fromHex("A3182A")

-- La versión de pesadilla: casi negra (queda un rastro de su color, para reconocerla), con los ojos ardiendo.
function ItemVisual.hollow(model: Instance, eyes: Color3, body: Color3)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			if part.Name == "Eye" then
				part.Color = eyes
				part.Material = Enum.Material.Neon
			elseif part.Name == "Pupil" then
				-- La pupila se afila como la de un gato.
				part.Color = Color3.new(0, 0, 0)
				part.Size = Vector3.new(part.Size.X * 0.36, part.Size.Y * 1.35, part.Size.Z)
			elseif part.Name == "Glint" then
				part.Transparency = 1
			elseif part.Name == "Mouth" or part.Name == "Tongue" then
				part.Color = eyes:Lerp(Color3.new(1, 0.1, 0), 0.5)
				part.Material = Enum.Material.Neon
			elseif part.Name == "Tooth" then
				part.Color = BONE
			else
				part.Color = part.Color:Lerp(body, if part.Name == "Detail" then 0.72 else 0.86)
				part.Material = Enum.Material.SmoothPlastic
			end
		end
	end
end

-- Lo que esconde dentro: fauces con encías y colmillos, lengua, más ojos y patas de araña.
function ItemVisual.jaws(model: Model, glow: Color3)
	local root = model.PrimaryPart :: BasePart
	local eyes: { BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "Eye" then
				table.insert(eyes, part)
			elseif part.Name == "Mouth" or part.Name == "Tongue" or part.Name == "Tooth" then
				part.Transparency = 1 -- la sonrisa de antes sobra
			end
		end
	end
	if #eyes < 2 then
		return
	end
	local function at(part: BasePart): Vector3
		local weld = part:FindFirstChild("RootWeld") :: Weld?
		return if weld then weld.C0.Position else root.CFrame:PointToObjectSpace(part.Position)
	end
	local function add(offset: CFrame, dimensions: Vector3, color: Color3, neon: boolean, round: boolean): BasePart
		local part = Instance.new(if round then "Part" else "WedgePart") :: BasePart
		part.Name = "Jaw"
		part.Size = dimensions
		part.Color = color
		part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Massless = true
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		local weld = Instance.new("Weld")
		weld.Name = "RootWeld"
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.CFrame = root.CFrame * offset
		part.Parent = model
		return part
	end
	local function bone(a: Vector3, b: Vector3, thick: number, color: Color3)
		local up = if math.abs((b - a).Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		add(CFrame.lookAt((a + b) / 2, b, up), Vector3.new(thick, thick, (b - a).Magnitude * 1.16), color, false, true)
	end

	local a, b = at(eyes[1]), at(eyes[2])
	local middle, size = (a + b) / 2, eyes[1].Size.Y
	local extent = model:GetAttribute("Extent") :: Vector3
	local half = model:GetAttribute("Half") :: number
	local black, fire = Color3.fromHex("08060A"), eyes[1].Color
	local width = math.clamp(((a - b).Magnitude + size) * 1.3, size * 2, math.max(size * 2, extent.X * 0.92))
	local tall = width * 0.66
	local center = CFrame.new(middle.X, middle.Y - size * 0.5 - tall * 0.52, middle.Z - size * 0.15)
		* CFrame.Angles(0, 0, math.rad(4))

	-- Cuencas hundidas y ojos de sobra, sin orden
	for _, eye in { a, b } do
		add(CFrame.new(eye + Vector3.new(0, 0, size * 0.1)), Vector3.new(1.32, 1.32, 0.66) * size, black, false, true)
	end
	for _, spot in
		{ { 0.04, 0.6, 0.32 }, { 0.52, 0.84, 0.2 }, { -0.66, 0.8, 0.25 }, { 1.3, 0.3, 0.2 }, { -1.3, -0.12, 0.16 } }
	do
		local p = middle + Vector3.new(spot[1] * size, spot[2] * size, size * 0.2)
		add(CFrame.new(p), Vector3.one * spot[3] * size * 1.5, black, false, true)
		add(CFrame.new(p - Vector3.new(0, 0, spot[3] * size * 0.4)), Vector3.one * spot[3] * size, fire, true, true)
	end

	add(center, Vector3.new(width * 1.12, tall * 1.16, size * 0.86), GUM, false, true)
	add(center * CFrame.new(0, 0, -size * 0.06), Vector3.new(width, tall, size * 0.86), black, false, true)
	add(
		center * CFrame.new(0, -tall * 0.1, -size * 0.12),
		Vector3.new(width * 0.6, tall * 0.5, size * 0.8),
		glow,
		true,
		true
	)
	-- Dientes: ninguno igual que el de al lado, un hueco y dos colmillos enormes
	local lengths = { 0.2, 0.3, 0.52, 0.24, 0.33, 0, 0.6, 0.27, 0.19 }
	local count = #lengths
	for i, length in lengths do
		local x = (i - (count + 1) / 2) / count * width * 0.94
		local rise = math.sqrt(math.max(0.02, 1 - (x / (width / 2)) ^ 2)) * tall / 2
		for side = -1, 1, 2 do
			local long = (if side > 0 then length else lengths[(i + 3) % count + 1] * 0.72) * tall
			if long > 0 then
				local lean = math.rad(math.sin(i * 4.7 + side) * 9)
				add(
					center
						* CFrame.new(x, side * (rise * 0.98 - long / 2), -size * 0.46)
						* CFrame.Angles(0, 0, lean + (if side > 0 then math.pi else 0))
						* CFrame.Angles(0, math.rad(if i % 2 == 0 then 90 else -90), 0),
					Vector3.new(size * 0.16, long, width / count * 1.02),
					BONE,
					false,
					false
				)
			end
		end
	end
	-- Lengua que cuelga y se curva hacia ti
	local previous = (center * CFrame.new(width * 0.08, -tall * 0.2, -size * 0.35)).Position
	for i = 1, 5 do
		local t = i / 5
		local nextPoint = (center * CFrame.new(
			width * (0.08 + 0.12 * math.sin(t * 4)),
			-tall * (0.2 + t * 0.95),
			-size * (0.35 + math.sin(t * 2.6) * 0.75)
		)).Position
		bone(previous, nextPoint, width * (0.25 - t * 0.13), TONGUE)
		previous = nextPoint
	end
	-- Baba
	for _, x in { -0.27, 0.31 } do
		local drool = add(
			center * CFrame.new(x * width, -tall * 0.5, -size * 0.5),
			Vector3.new(size * 0.06, tall * 0.75, size * 0.06),
			Color3.fromHex("B8D8C8"),
			false,
			true
		)
		drool.Transparency = 0.4
	end
	-- Patas: salen de los costados, suben hasta la rodilla y se clavan en el suelo
	local thick = math.max(0.22, math.min(extent.X, extent.Y, extent.Z) * 0.075)
	for side = -1, 1, 2 do
		for i = -1, 1 do
			local crook = 1 + 0.12 * math.sin(i * 3 + side)
			local hip = Vector3.new(side * extent.X * 0.28, -extent.Y * 0.08, i * extent.Z * 0.22)
			local knee = Vector3.new(
				side * (extent.X * 0.5 + extent.Y * 0.24 * crook),
				extent.Y * (0.2 + 0.07 * i) * crook,
				i * extent.Z * 0.42
			)
			local foot =
				Vector3.new(side * (extent.X * 0.56 + extent.Y * 0.4 * crook), -half * 1.12, i * extent.Z * 0.62)
			bone(hip, knee, thick * 1.25, black)
			bone(knee, foot, thick * 0.8, black)
		end
	end
end

-- fit: si se indica, limita la dimensión mayor a esos studs; si no, usa la escala tal cual.
function ItemVisual.create(kind: string, variant: string?, size: number, scale: number, fit: number?): Model
	local model = (templates:FindFirstChild(kind) or templates:FindFirstChild("Duck") :: any):Clone() :: Model
	if variant then
		paint(model, variant)
	end
	local base = model:GetAttribute("Size") :: Vector3
	local final = scale * Items.Sizes[size].scale
	if fit then
		local largest = math.max(base.X, base.Y, base.Z)
		final = math.min(final, fit / largest)
	end
	if math.abs(final - 1) > 0.01 then
		model:ScaleTo(final)
	end
	model:SetAttribute("Half", (model:GetAttribute("BaseOffset") :: number) * final)
	model:SetAttribute("Extent", base * final)
	return model
end

return ItemVisual
