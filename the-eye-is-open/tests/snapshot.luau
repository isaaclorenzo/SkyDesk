--!nocheck
-- Exporta lo que ve un cliente simulado (piezas, cámara e interfaz) para dibujarlo en el navegador.
local E = require("./engine")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local raw = E.raw
local Materials = require("../bake/Materials")
local S = {}

local function rgb(c) return { c.R, c.G, c.B } end
local function ends(value, isColor)
	local k = value.Keypoints
	local a, b = k[1].Value, k[#k].Value
	return if isColor then { rgb(a), rgb(b) } else { a, b }
end
local function part(inst, cf, list, tint)
	if inst.Transparency >= 0.99 then return end
	local shape = "Block"
	if inst.ClassName == "WedgePart" then shape = "Wedge"
	elseif inst:FindFirstChildOfClass("SpecialMesh") then shape = "Sphere"
	elseif inst.ClassName == "Part" then
		local s = tostring(inst.Shape)
		if s:find("Cylinder") then shape = "Cylinder" elseif s:find("Ball") then shape = "Sphere" end
	end
	local size = inst.Size
	-- En una esfera deformada (SpecialMesh) Roblox no promete el material: se dibuja lisa, como el peor caso.
	local dress = if inst:FindFirstChildOfClass("SpecialMesh") then nil else Materials[inst.MaterialVariant]
	if dress and tostring(inst.Material):match("(%w+)$") ~= dress[1] then dress = nil end
	table.insert(list, { mat = dress and (dress[4] or inst.MaterialVariant), tile = dress and dress[2], shape = shape, size = { size.X, size.Y, size.Z }, cf = { cf:GetComponents() }, color = rgb(inst.Color), tr = inst.Transparency, neon = tostring(inst.Material):find("Neon") ~= nil, n = inst.Name, g = S.group, o = S.line })
end

local SKIN = { "FFCC99", "C98A5B", "8D5A3B", "F2B98A" }
local SHIRT = { "2F8CFF", "FF4D6D", "37C95B", "8F56F0", "FF8A2A" }
local function avatar(character, seed, list)
	local root = character:FindFirstChild("HumanoidRootPart")
	local ragdoll = character:GetAttribute("Ragdoll")
	local cf = root.CFrame
	local function add(size, offset, color, shape)
		local c = cf * offset
		table.insert(list, { shape = shape or "Block", size = size, cf = { c:GetComponents() }, color = rgb(roblox.Color3.fromHex(color)), tr = 0, neon = false })
	end
	local skin, shirt = SKIN[seed % 4 + 1], SHIRT[seed % 5 + 1]
	local pulling = character:GetAttribute("Pulling")
	add({ 2, 2, 1 }, CFrame.new(0, 0, 0), shirt)
	add({ 1.25, 1.25, 1.25 }, CFrame.new(0, 1.65, 0), skin, "Sphere")
	add({ 1.4, 0.6, 1.4 }, CFrame.new(0, 2.15, 0.05), "4A2E1F", "Sphere")
	add({ 0.18, 0.3, 0.1 }, CFrame.new(0.25, 1.75, -0.62), "151515")
	add({ 0.18, 0.3, 0.1 }, CFrame.new(-0.25, 1.75, -0.62), "151515")
	local function limb(x, y, angle, side, color)
		add({ 0.95, 2, 0.95 }, CFrame.new(x, y, 0) * CFrame.Angles(angle, 0, side) * CFrame.new(0, -1, 0), color)
	end
	if ragdoll then
		limb(1.5, 0.9, 2.4, 0.9, skin) limb(-1.5, 0.9, 2.1, -1.1, skin) limb(0.5, -1, -0.8, 0.5, "2B3A67") limb(-0.5, -1, 0.9, -0.4, "2B3A67")
	else
		local arms = if #character:GetChildren() > 0 and character:FindFirstChild("Carried") then 3 elseif pulling then 1.5 else 0.3
		limb(1.5, 0.9, arms, 0, skin) limb(-1.5, 0.9, arms, 0, skin) limb(0.5, -1, 0.5, 0, "2B3A67") limb(-0.5, -1, -0.5, 0, "2B3A67")
	end
end

-- Resuelve las soldaduras: en el motor simulado solo se mueve la raíz.
local function model(m, list, rootFrame)
	local primary = m.PrimaryPart
	local base = rootFrame or (primary and primary.CFrame) or CFrame.new()
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			local weld = d:FindFirstChild("RootWeld")
			local parent = weld and weld.Part0 ~= primary and weld.Part0 and weld.Part0:FindFirstChild("RootWeld")
			part(d, if weld then base * (if parent then parent.C0 else CFrame.new()) * weld.C0 else d.CFrame, list)
		end
	end
end

local function gui(inst, out, viewports)
	local r = raw(inst)
	local node = { class = r.class, name = inst.Name, kids = {} }
	local function u2(v) return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if inst:IsA("GuiObject") then
		if not inst.Visible then return end
		node.pos, node.size, node.anchor = u2(inst.Position), u2(inst.Size), { inst.AnchorPoint.X, inst.AnchorPoint.Y }
		node.bg, node.bgt, node.z, node.order, node.rot = rgb(inst.BackgroundColor3), inst.BackgroundTransparency, inst.ZIndex, inst.LayoutOrder, inst.Rotation
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			node.text = if inst:IsA("TextBox") and inst.Text == "" then inst.PlaceholderText else inst.Text
			node.ts, node.tc, node.scaled, node.wrap = inst.TextSize, rgb(inst.TextColor3), inst.TextScaled, inst.TextWrapped
			node.tx, node.ty = tostring(inst.TextXAlignment):match("(%a+)%)?>?$"), tostring(inst.TextYAlignment):match("(%a+)%)?>?$")
			node.tt = inst.TextTransparency
			local shown = inst.MaxVisibleGraphemes
			if shown and shown >= 0 then node.text = node.text:sub(1, (utf8.offset(node.text, shown + 1) or #node.text + 1) - 1) end
			node.font = if inst.FontFace then tostring(inst.FontFace.Family):match("(%a+)%.json") else nil
		end
		if inst:IsA("ScrollingFrame") then node.clip = true end
		if r.class == "ViewportFrame" then
			local list = {}
			for _, m in inst:GetChildren() do if m:IsA("Model") then model(m, list) end end
			node.view = { parts = list, cam = { inst.CurrentCamera.CFrame:GetComponents() }, fov = inst.CurrentCamera.FieldOfView, dark = inst.Ambient.R < 0.1, tint = rgb(inst.ImageColor3) }
		end
	end
	for _, c in inst:GetChildren() do
		local cr = raw(c)
		if c:IsA("GuiObject") then gui(c, node.kids)
		elseif cr.class == "UICorner" then node.corner = { c.CornerRadius.Scale, c.CornerRadius.Offset }
		elseif cr.class == "UIAspectRatioConstraint" then node.aspect = c.AspectRatio or 1
		elseif cr.class == "UIScale" then node.scale = c.Scale
		elseif cr.class == "UIStroke" then
			local info = { t = c.Thickness, c = rgb(c.Color) }
			if tostring(c.ApplyStrokeMode):find("Border") then node.border = info else node.outline = info end
		elseif cr.class == "UIPadding" then node.pad = { c.PaddingLeft.Offset, c.PaddingTop.Offset, c.PaddingRight.Offset, c.PaddingBottom.Offset }
		elseif cr.class == "UIListLayout" then
			node.list = { gap = c.Padding.Offset, h = tostring(c.FillDirection):find("Horizontal") ~= nil, ha = tostring(c.HorizontalAlignment):match("(%a+)%)?>?$"), va = tostring(c.VerticalAlignment):match("(%a+)%)?>?$") }
		elseif cr.class == "UIGridLayout" then node.grid = { u2(c.CellSize), u2(c.CellPadding) }
		elseif cr.class == "UIGradient" then node.gradient = ends(c.Color, true) node.grot = c.Rotation node.gtr = { c.Transparency.Keypoints[1].Value, c.Transparency.Keypoints[#c.Transparency.Keypoints].Value } end
	end
	table.insert(out, node)
end

---------------------------------------------------------------- Partículas
-- Misma fórmula que Roblox: frenado exponencial hacia la velocidad del viento, más gravedad propia.
local dice
local function pick(range) return range.Min + dice:NextNumber() * (range.Max - range.Min) end
local function along(sequence, t)
	local k = sequence.Keypoints
	for i = 1, #k - 1 do
		if t <= k[i + 1].Time then
			local f = (t - k[i].Time) / math.max(1e-6, k[i + 1].Time - k[i].Time)
			return if type(k[i].Value) == "number" then k[i].Value + (k[i + 1].Value - k[i].Value) * f else k[i].Value:Lerp(k[i + 1].Value, f)
		end
	end
	return k[#k].Value
end
local GRID = { Grid2x2 = 2, Grid4x4 = 4, Grid8x8 = 8 }
local function short(item) return tostring(item):match("(%w+)$") end
local function fly(e, source, age, from, out)
	local life = pick(e.Lifetime)
	if age >= life then return end
	local spread = e.SpreadAngle
	local a, b = math.rad((dice:NextNumber() * 2 - 1) * spread.X), math.rad((dice:NextNumber() * 2 - 1) * spread.Y)
	local v = (from.Rotation * CFrame.Angles(a, 0, b)):VectorToWorldSpace(Vector3.yAxis) * pick(source.speed or e.Speed)
	local pull, slow = e.Acceleration, e.Drag * math.log(2)
	local wind = if e.WindAffectsDrag then E.service("Workspace").GlobalWind else Vector3.zero
	local age2 = age * e.TimeScale
	local p, now
	if slow > 0.001 then
		local final = wind + pull / slow
		local left = math.exp(-slow * age2)
		p, now = from.Position + final * age2 + (v - final) * ((1 - left) / slow), final + (v - final) * left
	else
		p, now = from.Position + v * age2 + pull * (age2 * age2 / 2), v + pull * age2
	end
	local t = age / life
	local grid = GRID[short(e.FlipbookLayout)] or 1
	local mode, frame = short(e.FlipbookMode), 0
	if grid > 1 then
		local start = if e.FlipbookStartRandom then dice:NextInteger(0, grid * grid - 1) else 0
		frame = if mode == "OneShot" then math.min(grid * grid - 1, t * grid * grid // 1) else (start + age * pick(e.FlipbookFramerate) // 1) % (grid * grid)
	end
	local tint = along(source.color or e.Color, t)
	table.insert(out, { p = { p.X, p.Y, p.Z }, v = { now.X, now.Y, now.Z }, s = along(source.size or e.Size, t), a = 1 - along(e.Transparency, t),
		c = { tint.R, tint.G, tint.B }, r = pick(e.Rotation) + pick(e.RotSpeed) * age, tex = e.Texture:match("([%w_]+)[%.%w]*$"), grid = grid, frame = frame, o = short(e.Orientation), glow = e.LightEmission })
end
function S.particles(context)
	dice = require("./Random").new(5)
	local out = {}
	for _, puff in E.puffs do
		if puff.context == context and E.now - puff.t < 8 then
			for _ = 1, puff.n do fly(puff.emitter, puff, E.now - puff.t, puff.cf, out) end
		end
	end
	for _, d in E.service("Workspace"):GetDescendants() do
		if raw(d).class == "ParticleEmitter" and d.Enabled and d.Rate > 0 and raw(d).context == context then
			local host = raw(d).parent
			local size = host.Size
			for i = 0, math.min(400, d.Rate * d.Lifetime.Max // 1) do
				local at
				if short(d.ShapeStyle) == "Surface" then
					local turn = dice:NextNumber() * math.pi * 2
					at = CFrame.new(math.cos(turn) * size.X / 2, (dice:NextNumber() - 0.5) * size.Y, math.sin(turn) * size.Z / 2)
				else
					at = CFrame.new((dice:NextNumber() - 0.5) * size.X, (dice:NextNumber() - 0.5) * size.Y, (dice:NextNumber() - 0.5) * size.Z)
				end
				fly(d, {}, i / d.Rate, host.CFrame * at, out)
			end
		end
	end
	return out
end

function S.take(context, name)
	return E.inside(context, function()
		local workspace = E.service("Workspace")
		local parts, beams = {}, {}
		local lines, inks = 0, {}
		S.line = nil
		local function walk(inst)
			for _, c in inst:GetChildren() do
				local path = c:GetFullName()
				S.group = path
				-- Contorno: el Highlight encendido más cercano hacia arriba (solo los de este cliente).
				local above = S.line
				for _, h in c:GetChildren() do
					if h.ClassName == "Highlight" and h.Enabled and raw(h).context == context then
						lines += 1
						S.line = lines
						inks[lines] = rgb(h.OutlineColor)
					end
				end
				if c:FindFirstChildOfClass("Humanoid") then

					local owner
					for _, p in E.service("Players"):GetPlayers() do if p.Character == c then owner = p end end
					avatar(c, owner and owner.UserId or 1, parts)
					local root = c:FindFirstChild("HumanoidRootPart")
					local carried, launcher = c:FindFirstChild("Carried"), c:FindFirstChild("Launcher")
					if carried then
						local w = carried.PrimaryPart:FindFirstChildOfClass("WeldConstraint")
						model(carried, parts, root.CFrame * raw(w).offset)
					end
					if launcher then model(launcher, parts, root.CFrame * CFrame.new(1.45, 1.15, -0.3)) end
				elseif c:IsA("Model") and c.PrimaryPart then
					model(c, parts)
					-- y lo que cuelgue dentro
				elseif c:IsA("BasePart") then
					-- Lo creado por otros clientes simulados no se ve desde este.
					if raw(c).context == context or raw(c).context == E.server or raw(c).context == nil then
						part(c, c.CFrame, parts)
						for _, slab in c:GetChildren() do
							if slab:IsA("BasePart") then
								local weld = slab:FindFirstChildOfClass("Weld")
								part(slab, c.CFrame * weld.C0, parts)
							elseif raw(slab).class == "Beam" and slab.Enabled and slab.Attachment0 and slab.Attachment1 then
								local a, b = slab.Attachment0, slab.Attachment1
								local p0 = (raw(a).parent.CFrame * a.CFrame).Position
								local p1 = (raw(b).parent.CFrame * b.CFrame).Position
								table.insert(beams, { a = { p0.X, p0.Y, p0.Z }, b = { p1.X, p1.Y, p1.Z }, c = rgb(slab.Color.Keypoints[1].Value), w = slab.Width0 })
							end
						end
					end
				elseif c:IsA("Folder") or c:IsA("Model") then
					if not (raw(c).context ~= context and raw(c).context ~= E.server) then walk(c) end
				end
				S.line = above
			end
		end
		walk(workspace)
		-- Interfaz
		local screens, boards = {}, {}
		for _, g in context.player:FindFirstChild("PlayerGui"):GetChildren() do
			local kids = {}
			for _, k in g:GetChildren() do if k:IsA("GuiObject") then gui(k, kids) end end
			if g.ClassName == "ScreenGui" then table.insert(screens, { name = g.Name, order = g.DisplayOrder, kids = kids, full = g.IgnoreGuiInset })
			elseif g.Enabled and g.Adornee and raw(g.Adornee).parent then
				local p = g.Adornee.CFrame.Position + g.StudsOffsetWorldSpace
				if (p - context.camera.CFrame.Position).Magnitude < (if g.MaxDistance > 0 then g.MaxDistance else 1e9) then
					table.insert(boards, { p = { p.X, p.Y, p.Z }, size = { g.Size.X.Scale, g.Size.X.Offset, g.Size.Y.Scale, g.Size.Y.Offset }, top = g.AlwaysOnTop, near = g.DistanceLowerLimit, kids = kids })
				end
			end
		end
		table.sort(screens, function(a, b) return a.order < b.order end)
		-- Carteles con SurfaceGui (texto plano)
		local signs = {}
		for _, d in workspace:FindFirstChild("Map"):GetDescendants() do
			if raw(d).class == "SurfaceGui" then
				local host = raw(d).parent
				local kids = {}
				for _, k in d:GetChildren() do gui(k, kids) end
				table.insert(signs, { cf = { host.CFrame:GetComponents() }, size = { host.Size.X, host.Size.Y, host.Size.Z }, kids = kids })
			end
		end
		local lighting = E.service("Lighting")
		local v = context.camera.ViewportSize
		-- Luces encendidas y ambiente, para que la noche se vea de noche.
		local lights = {}
		for _, d in workspace:GetDescendants() do
			local k = raw(d).class
			if (k == "PointLight" or k == "SpotLight") and d.Enabled and (raw(d).context == context or raw(d).context == nil) then
				local host = raw(d).parent
				local cf = host.CFrame
				table.insert(lights, { p = { cf.Position.X, cf.Position.Y, cf.Position.Z }, d = { cf.LookVector.X, cf.LookVector.Y, cf.LookVector.Z }, c = rgb(d.Color), b = d.Brightness, r = d.Range, a = if k == "SpotLight" then d.Angle else 0 })
			end
		end
		local grade = lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		return { puffs = S.particles(context), name = name, view = { v.X, v.Y }, cam = { context.camera.CFrame:GetComponents() }, fov = context.camera.FieldOfView, parts = parts, beams = beams, screens = screens, boards = boards, signs = signs,
			sky = rgb(lighting:FindFirstChildOfClass("Atmosphere").Color), bright = lighting.Brightness,
			lights = lights, ambient = rgb(lighting.OutdoorAmbient), indoor = rgb(lighting.Ambient), density = lighting:FindFirstChildOfClass("Atmosphere").Density, tint = grade and rgb(grade.TintColor), night = lighting.ClockTime > 15,
			clock = lighting.ClockTime, inks = inks, contrast = grade and grade.Contrast, shift = rgb(lighting.ColorShift_Top) }
	end)
end
S.model = model
return S
