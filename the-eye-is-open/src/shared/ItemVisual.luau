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
		if part:IsA("BasePart") and part.Name == "Part" then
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

-- La versión de pesadilla: silueta negra, ojos y boca ardiendo.
function ItemVisual.hollow(model: Instance, eyes: Color3, body: Color3)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			if part.Name == "Eye" then
				part.Color = eyes
				part.Material = Enum.Material.Neon
			elseif part.Name == "Mouth" or part.Name == "Tongue" then
				part.Color = eyes:Lerp(Color3.new(1, 0.1, 0), 0.5)
				part.Material = Enum.Material.Neon
			elseif part.Name ~= "Pupil" then
				part.Color = part.Color:Lerp(body, 0.88)
				part.Material = Enum.Material.SmoothPlastic
			end
		end
	end
end

-- Le crece una boca que antes no tenía, justo debajo de los ojos.
function ItemVisual.jaws(model: Model, glow: Color3)
	local root = model.PrimaryPart :: BasePart
	local eyes: { BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Eye" then
			table.insert(eyes, part)
		end
	end
	if #eyes < 2 then
		return
	end
	local function at(part: BasePart): Vector3
		local weld = part:FindFirstChild("RootWeld") :: Weld?
		return if weld then weld.C0.Position else root.CFrame:PointToObjectSpace(part.Position)
	end
	local a, b = at(eyes[1]), at(eyes[2])
	local middle, size = (a + b) / 2, eyes[1].Size.Y
	local width = math.max((a - b).Magnitude + size, size * 2) * 1.15
	local function add(offset: CFrame, dimensions: Vector3, color: Color3, neon: boolean, round: boolean)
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
	end
	local center = CFrame.new(middle.X, middle.Y - size * 0.55 - width * 0.3, middle.Z - size * 0.15)
	add(center, Vector3.new(width, width * 0.6, size * 0.9), Color3.fromHex("050408"), false, true)
	add(
		center * CFrame.new(0, -width * 0.05, -size * 0.12),
		Vector3.new(width * 0.72, width * 0.36, size * 0.8),
		glow,
		true,
		true
	)
	-- Dientes: arriba y abajo, algo torcidos
	for i = -2, 2 do
		local x = i * width * 0.17
		local rise = math.sqrt(math.max(0, 1 - (x / (width / 2)) ^ 2)) * width * 0.26
		local tooth = Vector3.new(size * 0.18, width * 0.19, width * 0.13)
		add(
			center * CFrame.new(x, rise * 0.72, -size * 0.52) * CFrame.Angles(math.pi, math.rad(90), 0),
			tooth,
			Color3.fromHex("FFF6DC"),
			false,
			false
		)
		add(
			center * CFrame.new(x + width * 0.06, -rise * 0.72, -size * 0.52) * CFrame.Angles(0, math.rad(90), 0),
			tooth,
			Color3.fromHex("FFF6DC"),
			false,
			false
		)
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
