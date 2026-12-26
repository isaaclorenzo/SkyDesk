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
