--!nocheck
-- Kit de modelado por piezas. Se ejecuta con Lune al "hornear" los modelos (no va dentro del juego).
-- Convención: el frente mira a -Z, la base está en Y = 0 y el centro en X = Z = 0.
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local Kit = {}

local PALETTE = {
	white = "FFFFFF",
	cream = "FFF3DC",
	black = "1E1E28",
	grey = "8E97A6",
	dark = "444B5C",
	steel = "C3CCD9",
	red = "F2413C",
	orange = "FF8A2A",
	yellow = "FFCF33",
	gold = "FFB81F",
	lime = "9BE33B",
	green = "3FBF5A",
	forest = "2C8A47",
	teal = "27C4B4",
	sky = "5CC6FF",
	blue = "2F7DF6",
	navy = "26407F",
	purple = "8F56F0",
	pink = "FF79B8",
	magenta = "E83E9C",
	brown = "9A6238",
	tan = "D9A668",
	wood = "B9783F",
	stone = "9AA3A8",
	skin = "FFC79A",
	mint = "A8F0D0",
	ice = "D4F3FF",
	rust = "B4552D",
	olive = "7A8B3A",
}

function Kit.color(name)
	return Color3.fromHex(PALETTE[name] or name)
end

local function finish(part, pos, colorName, opt)
	opt = opt or {}
	local cf = CFrame.new(pos[1], pos[2], pos[3])
	if opt.rot then
		cf = cf * CFrame.Angles(math.rad(opt.rot[1]), math.rad(opt.rot[2]), math.rad(opt.rot[3]))
	end
	if opt.post then
		cf = cf * opt.post
	end
	part.CFrame = cf
	part.Color = Kit.color(colorName)
	part.Material = Enum.Material[opt.mat or "SmoothPlastic"]
	part.Transparency = opt.tr or 0
	part.Reflectance = opt.refl or 0
	part.Name = opt.name or "Part"
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = opt.collide == true
	part.CanTouch = false
	part.CanQuery = opt.query == true
	part.CastShadow = opt.shadow == true
	return part
end
Kit.finish = finish

-- Suelda todas las piezas a una raíz invisible y apunta sus medidas. Devuelve el número de piezas.
function Kit.assemble(model)
	-- Caja envolvente en ejes del mundo.
	local V3 = Vector3
	local parts = 0
	local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
	for _, p in model:GetChildren() do
		local cf, s = p.CFrame, p.Size / 2
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local ext = V3.new(
			math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
			math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
			math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
		)
		lo, hi = lo:Min(cf.Position - ext), hi:Max(cf.Position + ext)
		parts += 1
	end

	-- La raíz invisible es lo único que se mueve por código; el resto va soldado a ella.
	local root = Instance.new("Part")
	root.Size = V3.new(1, 1, 1)
	Kit.finish(root, { 0, (hi.Y + lo.Y) / 2, 0 }, "white", { tr = 1, name = "Root" })
	for _, p in model:GetChildren() do
		local weld = Instance.new("Weld")
		weld.Name = "RootWeld"
		weld.Part0 = root
		weld.Part1 = p
		weld.C0 = root.CFrame:Inverse() * p.CFrame
		weld.C1 = CFrame.new()
		weld.Parent = p
		p.Anchored = false
		p.Massless = true
	end
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Size", hi - lo)
	model:SetAttribute("BaseOffset", (hi.Y - lo.Y) / 2)
	return parts
end

function Kit.new(name)
	local self = { model = Instance.new("Model") }
	self.model.Name = name

	local function add(part)
		part.Parent = self.model
		return part
	end

	function self.box(size, pos, color, opt)
		local p = Instance.new("Part")
		p.Size = Vector3.new(size[1], size[2], size[3])
		return add(finish(p, pos, color, opt))
	end

	-- axis: eje del cilindro ("x" por defecto en Roblox)
	function self.cyl(diameter, length, pos, color, opt)
		opt = opt or {}
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(length, diameter, diameter)
		local axis = opt.axis or "y"
		if axis == "y" then
			opt.post = CFrame.Angles(0, 0, math.rad(90))
		elseif axis == "z" then
			opt.post = CFrame.Angles(0, math.rad(90), 0)
		end
		return add(finish(p, pos, color, opt))
	end

	-- Elipsoide: una pieza con malla esférica se adapta a cualquier tamaño.
	function self.ball(size, pos, color, opt)
		if type(size) == "number" then
			size = { size, size, size }
		end
		local p = Instance.new("Part")
		p.Size = Vector3.new(size[1], size[2], size[3])
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return add(finish(p, pos, color, opt))
	end

	function self.wedge(size, pos, color, opt)
		local p = Instance.new("WedgePart")
		p.Size = Vector3.new(size[1], size[2], size[3])
		return add(finish(p, pos, color, opt))
	end

	-- Dos piezas simétricas en X. "cyl" lleva además la longitud: pair("cyl", diámetro, largo, pos, color, opt).
	function self.pair(kind, ...)
		local args = { ... }
		local base = kind == "cyl" and 3 or 2
		local pos, opt = args[base], args[base + 2] or {}
		for side = 1, -1, -2 do
			local copy = {}
			for k, v in opt do
				copy[k] = v
			end
			if opt.rot then
				copy.rot = { opt.rot[1], side * opt.rot[2], side * opt.rot[3] }
			end
			args[base] = { side * pos[1], pos[2], pos[3] }
			args[base + 2] = copy
			self[kind](table.unpack(args, 1, base + 2))
		end
	end

	-- Ojos saltones: la firma visual del juego.
	function self.eyes(pos, size, gap, opt)
		opt = opt or {}
		local look = opt.look or { 0.12, 0.05 }
		for side = -1, 1, 2 do
			local x = pos[1] + side * gap / 2
			self.ball({ size, size, size * 0.6 }, { x, pos[2], pos[3] }, "white", { name = "Eye" })
			self.ball(
				{ size * 0.5, size * 0.5, size * 0.3 },
				{ x + look[1] * size * (opt.cross and -side or 1), pos[2] + look[2] * size, pos[3] - size * 0.2 },
				"black",
				{ name = "Pupil" }
			)
		end
	end

	function self.mouth(pos, width, opt)
		opt = opt or {}
		self.ball({ width, width * (opt.open or 0.4), width * 0.25 }, pos, opt.color or "black", { name = "Mouth" })
		if opt.tongue then
			self.ball(
				{ width * 0.55, width * 0.28, width * 0.25 },
				{ pos[1], pos[2] - width * (opt.open or 0.4) * 0.25, pos[3] - width * 0.05 },
				"FF6B7F",
				{ name = "Tongue" }
			)
		end
	end

	return self
end

return Kit
