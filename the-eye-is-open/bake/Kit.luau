--!nocheck
-- Kit de modelado por piezas. Se ejecuta con Lune al "hornear" los modelos (no va dentro del juego).
-- Convención: el frente mira a -Z, la base está en Y = 0 y el centro en X = Z = 0.
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local Materials, Skins = require("./Materials"), require("./Skins")

local Kit = {}

local PALETTE = {
	white = "F7EFDC",
	cream = "F2E6C9",
	black = "1F1A18",
	grey = "8F8B7E",
	dark = "4A4640",
	steel = "C2BCA8",
	red = "C24E3A",
	orange = "D9803A",
	yellow = "E9C04C",
	gold = "D9A02E",
	lime = "A9BC4E",
	green = "6FA257",
	forest = "4C7A4A",
	teal = "4F9C94",
	sky = "82B8C6",
	blue = "4C7CA8",
	navy = "35466B",
	purple = "7E6299",
	pink = "DE8FA0",
	magenta = "B8527A",
	brown = "8C5C3A",
	tan = "CDA06A",
	wood = "AD7A46",
	stone = "989685",
	skin = "F0BE94",
	mint = "B4D3B4",
	ice = "D8E6E2",
	rust = "A8542F",
	olive = "7F8440",
}

-- Los colores sueltos pasan por el mismo «papel»: menos plástico y un punto de crema.
local PAPER = Color3.fromHex("F2E6C9")
function Kit.color(name)
	if PALETTE[name] then
		return Color3.fromHex(PALETTE[name])
	end
	local c = Color3.fromHex(name)
	local grey = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	c = c:Lerp(Color3.new(grey, grey, grey), 0.2)
	return c:Lerp(Color3.new(c.R * PAPER.R, c.G * PAPER.G, c.B * PAPER.B), 0.75)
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
	part.CFrame = opt.cf or cf
	part.Color = Kit.color(colorName)
	part.Material = Enum.Material[opt.mat or "SmoothPlastic"]
	part.Transparency = opt.tr or 0
	part.Reflectance = opt.refl or 0
	-- "Detail" son los adornos: en móviles se quitan de los objetos lejanos.
	part.Name = opt.name or (opt.d and "Detail" or "Part")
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

-- Viste la pieza con un material propio. Si la imagen no está subida, se ve el de Roblox que hay debajo.
function Kit.dress(part, name)
	part.Material = Enum.Material[Materials[name][1]]
	part.MaterialVariant = name
end

-- Suelda todas las piezas a una raíz invisible y apunta sus medidas. Devuelve el número de piezas.
function Kit.assemble(model, kit)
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
	-- Articulaciones: piezas invisibles de las que cuelga un grupo (cabeza, brazos…).
	local joints, groups = {}, kit and kit.groups or {}
	for name, cf in kit and kit.joints or {} do
		local joint = Instance.new("Part")
		joint.Size = V3.new(0.4, 0.4, 0.4)
		Kit.finish(joint, { 0, 0, 0 }, "white", { tr = 1, name = name, cf = cf })
		joint.Parent = model
		joints[name] = joint
	end
	for _, p in model:GetChildren() do
		local parent = joints[groups[p] or ""] or root
		local weld = Instance.new("Weld")
		weld.Name = "RootWeld"
		weld.Part0 = parent
		weld.Part1 = p
		weld.C0 = parent.CFrame:Inverse() * p.CFrame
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

local SMOOTH = {
	Eye = true,
	Pupil = true,
	Glint = true,
	Mouth = true,
	Tongue = true,
	Tooth = true,
	Lamp = true,
	Sign = true,
	Screen = true,
}

function Kit.new(name)
	local self = { model = Instance.new("Model"), frame = CFrame.new(), groups = {}, joints = {}, group = nil }
	self.model.Name = name

	local skin = Skins[name] or {}
	local function finish(part, pos, color, opt)
		Kit.finish(part, pos, color, opt)
		local tex = skin[color]
		-- Ojos, bocas, neones y cristales se quedan lisos.
		if tex and not (opt and (opt.mat == "Neon" or (opt.tr or 0) > 0.4 or SMOOTH[opt.name or ""])) then
			Kit.dress(part, tex)
		end
		return part
	end
	local function add(part)
		part.CFrame = self.frame * part.CFrame
		if self.group then
			self.groups[part] = self.group
		end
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
		opt = table.clone(opt or {})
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
		local large, small = math.max(size[1], size[2], size[3]), math.min(size[1], size[2], size[3])
		if large / small < 1.09 and (opt == nil or opt.name == nil) then
			-- Casi redonda: esfera de verdad, que además enseña mejor el material.
			local d = (size[1] + size[2] + size[3]) / 3
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.new(d, d, d)
			return add(finish(p, pos, color, opt))
		end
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

	-- Todo lo que se añada dentro de fn queda colocado y girado respecto a este punto.
	function self.at(pos, rot, fn)
		local before = self.frame
		rot = rot or { 0, 0, 0 }
		self.frame = before
			* CFrame.new(pos[1], pos[2], pos[3])
			* CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
		fn()
		self.frame = before
	end

	-- Lo que se añada dentro cuelga de una articulación que luego se puede girar.
	function self.joint(jointName, pos, fn)
		self.joints[jointName] = self.frame * CFrame.new(pos[1], pos[2], pos[3])
		local before = self.group
		self.group = jointName
		fn()
		self.group = before
	end

	function self.mirror(fn)
		fn(1)
		fn(-1)
	end

	-- Caja con las cuatro aristas de un eje redondeadas: 2 cajas y 4 cilindros.
	function self.rbox(size, pos, color, opt)
		opt = opt or {}
		local r, axis = opt.r or 0.5, opt.axis or "y"
		local function o(extra)
			local t = {
				mat = opt.mat,
				tr = opt.tr,
				refl = opt.refl,
				d = opt.d,
				collide = opt.collide,
				query = opt.query,
				name = opt.name,
			}
			for key, v in extra or {} do
				t[key] = v
			end
			return t
		end
		self.at(pos, opt.rot, function()
			local x, y, z = size[1], size[2], size[3]
			if axis == "y" then
				self.box({ x - 2 * r, y, z }, { 0, 0, 0 }, color, o())
				self.box({ x, y, z - 2 * r }, { 0, 0, 0 }, color, o())
				for sx = -1, 1, 2 do
					for sz = -1, 1, 2 do
						self.cyl(2 * r, y, { sx * (x / 2 - r), 0, sz * (z / 2 - r) }, color, o())
					end
				end
			elseif axis == "z" then
				self.box({ x - 2 * r, y, z }, { 0, 0, 0 }, color, o())
				self.box({ x, y - 2 * r, z }, { 0, 0, 0 }, color, o())
				for sx = -1, 1, 2 do
					for sy = -1, 1, 2 do
						self.cyl(2 * r, z, { sx * (x / 2 - r), sy * (y / 2 - r), 0 }, color, o({ axis = "z" }))
					end
				end
			else
				self.box({ x, y - 2 * r, z }, { 0, 0, 0 }, color, o())
				self.box({ x, y, z - 2 * r }, { 0, 0, 0 }, color, o())
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						self.cyl(2 * r, x, { 0, sy * (y / 2 - r), sz * (z / 2 - r) }, color, o({ axis = "x" }))
					end
				end
			end
		end)
	end

	local function toward(a, b)
		local up = math.abs((b - a).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
		return CFrame.lookAt((a + b) / 2, b, up)
	end
	local function vec(p)
		return typeof(p) == "Vector3" and p or Vector3.new(p[1], p[2], p[3])
	end

	-- Barra redonda de un punto a otro.
	function self.rod(a, b, d, color, opt)
		a, b = vec(a), vec(b)
		opt = table.clone(opt or {})
		opt.cf = toward(a, b) * CFrame.Angles(0, math.rad(90), 0)
		opt.axis = "x"
		return self.cyl(d, (b - a).Magnitude, { 0, 0, 0 }, color, opt)
	end
	-- Lo mismo, plana: tablas, varillas, hojas.
	function self.plank(a, b, w, h, color, opt)
		a, b = vec(a), vec(b)
		opt = table.clone(opt or {})
		opt.cf = toward(a, b) * CFrame.Angles(0, 0, math.rad(opt.roll or 0))
		return self.box({ w, h, (b - a).Magnitude }, { 0, 0, 0 }, color, opt)
	end
	-- Rama o brazo: tramos cada vez más finos, con codos redondos.
	function self.limb(points, d0, d1, color, opt)
		local n = #points - 1
		for i = 1, n do
			local d = d0 + (d1 - d0) * (i - 1) / math.max(1, n - 1)
			self.rod(points[i], points[i + 1], d, color, opt)
			if i < n then
				self.ball(d * 1.02, points[i + 1], color, opt)
			end
		end
	end
	-- Cuerno, cola, colmillo o sombrero: esferas solapadas que se afinan siguiendo una curva.
	function self.horn(a, b, d0, d1, color, opt)
		opt = opt or {}
		local n, bend = opt.n or 4, vec(opt.bend or { 0, 0, 0 })
		a, b = vec(a), vec(b)
		local function point(t)
			return a:Lerp(b, t) + bend * (4 * t * (1 - t))
		end
		for i = 1, n do
			local t = (i - 0.5) / n
			local p, q = point(t - 0.5 / n), point(t + 0.5 / n)
			local d = d0 + (d1 - d0) * (n == 1 and 0.5 or (i - 1) / (n - 1))
			local o = { cf = toward(p, q), mat = opt.mat, d = opt.d, name = opt.name, tr = opt.tr, refl = opt.refl }
			self.ball({ d * (opt.flat or 1), d, (q - p).Magnitude * (opt.over or 2.1) }, { 0, 0, 0 }, color, o)
		end
	end

	-- Rueda con flanco redondeado, llanta y tapacubos.
	function self.wheel(pos, d, w, rim, opt)
		opt = opt or {}
		local s = pos[1] < 0 and -1 or 1
		self.cyl(d, w * 0.72, pos, opt.tire or "2A2A35", { axis = "x" })
		self.cyl(d * 0.9, w, pos, opt.tire or "2A2A35", { axis = "x" })
		self.cyl(d * 0.56, w * 0.2, { pos[1] + s * w * 0.46, pos[2], pos[3] }, rim, { axis = "x" })
		if opt.hub then
			self.ball({ w * 0.3, d * 0.2, d * 0.2 }, { pos[1] + s * w * 0.56, pos[2], pos[3] }, opt.hub, { d = true })
		end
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
	-- lid = color del párpado; drop = cuánto baja (0 a 1); tilt = grados (positivo, enfadado; negativo, triste).
	function self.eyes(pos, size, gap, opt)
		opt = opt or {}
		local look = opt.look or { 0.1, 0.02 }
		for side = -1, 1, 2 do
			local x = pos[1] + side * gap / 2
			local s = size * (opt.odd and side > 0 and opt.odd or 1)
			local px = x + look[1] * s * (opt.cross and -side or 1)
			local py = pos[2] + look[2] * s
			self.ball({ s, s, s * 0.6 }, { x, pos[2], pos[3] }, "white", { name = "Eye" })
			self.ball({ s * 0.54, s * 0.58, s * 0.3 }, { px, py, pos[3] - s * 0.2 }, "black", { name = "Pupil" })
			self.ball(
				{ s * 0.18, s * 0.18, s * 0.12 },
				{ px - s * 0.12, py + s * 0.15, pos[3] - s * 0.33 },
				"white",
				{ name = "Glint" }
			)
			if opt.lid then
				local drop = opt.drop or 0.3
				self.at({ x, pos[2], pos[3] + s * 0.05 }, { 0, 0, side * (opt.tilt or 0) }, function()
					self.ball({ s * 1.1, s * 0.62, s * 0.74 }, { 0, s * (0.56 - drop * 0.62), 0 }, opt.lid)
				end)
			end
		end
	end

	-- kind: "smile" (por defecto), "o", "flat". teeth añade dos dientes de conejo.
	function self.mouth(pos, width, opt)
		opt = opt or {}
		local h = width * (opt.open or 0.4)
		self.ball({ width, h, width * 0.25 }, pos, opt.color or "4A1424", { name = "Mouth" })
		if opt.tongue then
			self.ball(
				{ width * 0.6, h * 0.55, width * 0.24 },
				{ pos[1], pos[2] - h * 0.2, pos[3] - width * 0.03 },
				"FF6B7F",
				{ name = "Tongue" }
			)
		end
		if opt.teeth then
			self.box(
				{ width * 0.34, h * 0.32, width * 0.1 },
				{ pos[1], pos[2] + h * 0.3, pos[3] - width * 0.09 },
				"white",
				{ name = "Tooth" }
			)
		end
	end
	function self.cheeks(pos, size, gap, color)
		self.pair(
			"ball",
			{ size, size * 0.62, size * 0.3 },
			{ gap / 2, pos[2], pos[3] },
			color or "FF9DA8",
			{ d = true }
		)
	end

	return self
end

return Kit
