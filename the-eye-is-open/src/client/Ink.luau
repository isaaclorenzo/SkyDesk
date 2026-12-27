--!strict
-- «Almanaque de tinta roja». De día, la granja es un almanaque ilustrado coloreado a mano; al caer la noche
-- la tinta se come el color y todo queda en papel y negro. El rojo significa una sola cosa: te está viendo.
-- Aquí vive la cúpula de papel (cielo, sol y trazos), la luz, los contornos y el entintado del mapa.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Horror = require(Shared.Horror)
local Storms = require(Shared.Storms)

local Ink = {}
local rgb = Color3.fromHex

Ink.Black = rgb("17120F")
Ink.Paper = rgb("F2E6C9")
Ink.Red = rgb("E5322D")
Ink.Butter = rgb("F2B632")
Ink.line = rgb("2B211C") -- el color del trazo ahora mismo
Ink.indoors = false -- lo pone Attic: dentro de la casa no entra ni el sol ni la bruma
Ink.fog = 0 -- 0..1, lo pone Vibe en las noches de niebla
Ink.home = false -- lo pone Vibe: ¿han bajado ya todos? (el último final). Entonces lo de arriba son estrellas.

-- Las cuatro tintas de la noche, de la más oscura al papel.
local TONES = { rgb("17120F"), rgb("3B3028"), rgb("7D6C54"), rgb("CDBC94") }

---------------------------------------------------------------- Paletas
-- sky: del horizonte al cenit. sun: color del sol directo. ambient: luz del papel. line: color del trazo.
type Palette = { sky: { Color3 }, sun: Color3, ambient: Color3, line: Color3 }
local function palette(sky: { string }, sun: string, ambient: string, line: string): Palette
	local bands = {}
	for i, hex in sky do
		bands[i] = rgb(hex)
	end
	return { sky = bands, sun = rgb(sun), ambient = rgb(ambient), line = rgb(line) }
end
local DAY = palette({ "F6EBCB", "E9E7CE", "D3E0CD", "B9D4CB", "A2C7C7", "8FBAC2" }, "FFF1D6", "B9B6A6", "2B211C")
local RED = palette({ "E0402E", "D23327", "BC2820", "97201A", "661613", "2C0C0B" }, "FF8A78", "A3423A", "120808")
-- Los dos únicos momentos en que el cielo se enciende: justo antes y justo después de la noche.
local DUSK = palette({ "F8D79A", "F2B983", "DF9A85", "B78593", "857491", "5F6488" }, "FFD9A0", "B39C8C", "2B211C")
local DAWN = palette({ "FDEBB8", "FAD7A6", "F3BDA6", "D8AFB8", "AFAFC8", "93B7C9" }, "FFE6BE", "BDB0A6", "2B211C")
-- Cada noche se imprime en un papel distinto. La del Vacío es el negativo: tiza sobre papel negro.
local NIGHTS: { [string]: Palette } = {
	Normal = palette({ "DCCDA7", "CDBB92", "BBA67C", "9C8660", "6E5B42", "3A2E24" }, "FFEBC4", "A2957C", "17120F"),
	Fire = palette({ "EBB678", "DD9C5C", "C67F45", "A05F32", "693C22", "331C12" }, "FFD0A0", "A88460", "1A0E08"),
	Ice = palette({ "DDE4DE", "C6D3D2", "A9BDC2", "859DA8", "586E7C", "2A3742" }, "E6F4FF", "8E9DA3", "10171C"),
	Candy = palette({ "EBCBBE", "DDB1AB", "C7929A", "A06F82", "6C4860", "35212F" }, "FFDFD8", "A48A8C", "1C0F18"),
	Galaxy = palette({ "6A5A94", "54467C", "3F3463", "2D254B", "1E1835", "100C1F" }, "C9B8FF", "6E6594", "E9DFC6"),
}
-- La tormenta normal, que es la que más sale, cambia de papel cada noche (los elige Nights.plan).
local PAPERS: { [string]: Palette } = {
	Sepia = NIGHTS.Normal,
	Moss = palette({ "D3D3A4", "BFC28E", "A6AC77", "85895C", "5B5F41", "2E3223" }, "F4F6C8", "969A7C", "14170F"),
	Newsprint = palette({ "DEDBD3", "CBC8C0", "B2AFA8", "8D8A85", "605E5B", "302F2E" }, "FBF8F0", "9C9A94", "121212"),
	Lilac = palette({ "D9CBD3", "C5B4C2", "AA98AB", "85758A", "594D61", "2D2734" }, "F6E8F8", "978C9A", "17121A"),
	Seafoam = palette({ "C8DACB", "B0C7B9", "94AEA3", "70897F", "4A5D57", "25312F" }, "E4FAEE", "879A91", "0F1715"),
}
Ink.Nights, Ink.Papers = NIGHTS, PAPERS

---------------------------------------------------------------- Entintar piezas
local original: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any

function Ink.tone(color: Color3): Color3
	local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return TONES[if light > 0.64 then 4 elseif light > 0.4 then 3 elseif light > 0.2 then 2 else 1]
end

-- keep: cuánto se le nota aún su color (0 = tinta pura). Los ojos, la boca y lo que brilla no se tocan.
function Ink.wash(model: Instance, keep: number)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and (part.Name == "Part" or part.Name == "Detail") then
			if part.Material ~= Enum.Material.Neon then
				local base = original[part] or part.Color
				original[part] = base
				part.Color = Ink.tone(base):Lerp(base, keep)
			end
		end
	end
end

function Ink.restore(model: Instance)
	for _, part in model:GetChildren() do
		local base = original[part :: BasePart]
		if base then
			(part :: BasePart).Color = base
			original[part :: BasePart] = nil :: any
		end
	end
end

-- El mapa se entinta en oleada: la mancha sale del tornado y llega hasta las colinas.
type Stain = { part: BasePart, day: Color3, night: Color3, far: number }
local stains: { Stain } = {}
local soil: { Stain } = {} -- suelo y colinas: son pocas piezas y muy grandes, así que siguen oscureciendo toda la noche
local front = 0 -- cuántas piezas están ya entintadas (van ordenadas por distancia)
local reach = 0 -- radio de la mancha
local REACH, SPREAD = 460, 5 -- studs y segundos
local SKIP = { Lamp = true, Eye = true, Pupil = true, Glint = true, Spawn = true }

local function gather(map: Instance)
	local inside = map:FindFirstChild("Inside") -- el desván se viste solo (Attic)
	for _, part in map:GetDescendants() do
		if inside and part:IsDescendantOf(inside) then
			continue
		end
		if part:IsA("BasePart") and part.Transparency < 1 and not SKIP[part.Name] and part.Name:sub(1, 3) ~= "Pad" then
			local night = Ink.tone(part.Color)
			if part.Material == Enum.Material.Neon then
				night = Ink.Butter -- lo que brilla es refugio
			elseif part.Name == "Grass" or part.Name:sub(1, 5) == "Field" then
				-- El suelo, papel gastado: las siluetas tienen que recortarse contra él.
				night = rgb("A8956F"):Lerp(night, 0.18)
			end
			local stain = {
				part = part,
				day = part.Color,
				night = night,
				far = (part.Position * Vector3.new(1, 0, 1)).Magnitude,
			}
			table.insert(stains, stain)
			if
				part.Name == "Grass"
				or part.Name == "Hill"
				or part.Name == "Furrow"
				or part.Name:sub(1, 5) == "Field"
			then
				table.insert(soil, stain)
			end
		end
	end
	table.sort(stains, function(a: Stain, b: Stain)
		return a.far < b.far
	end)
end

local function spread(night: boolean, dt: number)
	reach = math.clamp(reach + (if night then dt else -dt) * REACH / SPREAD, 0, REACH)
	local budget = 500 -- piezas por fotograma, como mucho
	while budget > 0 and front < #stains and stains[front + 1].far < reach do
		front += 1
		stains[front].part.Color = stains[front].night
		budget -= 1
	end
	while budget > 0 and front > 0 and stains[front].far >= reach do
		stains[front].part.Color = stains[front].day
		front -= 1
		budget -= 1
	end
end

local burnt = 0
local function burn(age: number)
	if math.abs(age - burnt) < 0.03 then
		return
	end
	burnt = age
	for _, stain in soil do
		-- Solo lo que la mancha ya ha alcanzado.
		if stain.far < reach then
			stain.part.Color = stain.night:Lerp(Ink.Black, age * 0.42)
		end
	end
end

---------------------------------------------------------------- Cúpula de papel
local RADIUS, SIDES = 640, 28
local ELEVATION = { -3, 7, 15, 25, 38, 54, 90 }
local bands: { { BasePart } } = {}
-- Los trazos van en cuatro tandas: a las nueve se ve la primera, y a las cuatro el cielo está rayado entero.
local strokes: { { BasePart } } = { {}, {}, {}, {} }
local sunParts: { { part: BasePart, rest: CFrame } } = {}
-- Los que se llevó, mirando desde arriba. Uno más cada poco, a partir de las doce.
type Watcher = { eyes: { BasePart }, star: { BasePart }, blink: number }
local watchers: { Watcher } = {}
local WATCHERS = 13
local sunFace: { [string]: { BasePart } } = { disc = {}, ray = {}, lid = {}, eye = {}, pupil = {} }

local function sheet(folder: Instance, name: string, azimuth: number, elevation: number, size: Vector3, near: number)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Material = Enum.Material.Neon -- plano, sin sombras: es papel impreso
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	local direction = CFrame.Angles(0, azimuth, 0) * CFrame.Angles(elevation, 0, 0)
	part.CFrame = direction * CFrame.new(0, 0, -(RADIUS - near))
	part.Parent = folder
	return part
end

-- El sol del almanaque también es un reloj: de noche cruza el cielo, y al amanecer vuelve rodando a su sitio.
function Ink.sunAt(age: number): CFrame
	return CFrame.Angles(0, math.rad(200 + 140 * age), 0)
		* CFrame.Angles(math.rad(27 + 15 * math.sin(age * math.pi) - 7 * age), 0, 0)
		* CFrame.new(0, 0, -(RADIUS - 24))
end
local sunAge = 0
local function rollSun(age: number, dt: number)
	local goal = sunAge + math.clamp(age - sunAge, -dt * 0.12, dt * 0.12)
	if math.abs(goal - sunAge) < 1e-4 then
		return
	end
	sunAge = goal
	local at = Ink.sunAt(goal)
	for _, entry in sunParts do
		entry.part.CFrame = at * entry.rest
	end
end

local function buildDome()
	local folder = Instance.new("Folder")
	folder.Name = "Paper"
	folder.Parent = Workspace
	local tau = math.pi * 2
	for b = 1, #ELEVATION - 1 do
		local low, high = math.rad(ELEVATION[b]), math.rad(ELEVATION[b + 1])
		local size =
			Vector3.new(2 * RADIUS * math.cos(low) * math.tan(math.pi / SIDES) * 1.06, RADIUS * (high - low) * 1.06, 2)
		bands[b] = {}
		for i = 1, SIDES do
			table.insert(bands[b], sheet(folder, "Sky", i / SIDES * tau, (low + high) / 2, size, 0))
		end
	end
	-- Trazos de grabado: más juntos y más gruesos cuanto más arriba.
	local dice = Random.new(7)
	for i = 1, 130 do
		local elevation = 9 + dice:NextNumber() ^ 0.8 * 52
		local e = math.rad(elevation)
		local size = Vector3.new(dice:NextNumber(60, 210) * math.cos(e), 1.2 + 2.4 * elevation / 55, 2)
		local stroke = sheet(folder, "Stroke", dice:NextNumber() * tau, e, size, 16)
		stroke.Transparency = 1
		table.insert(strokes[1 + (i * 7) % 4], stroke)
	end
	for i = 1, WATCHERS do
		local azimuth = (i * 0.382 % 1) * tau
		local elevation = math.rad(34 + (i * 0.618 % 1) * 24)
		local entry: Watcher = { eyes = {}, star = {}, blink = dice:NextNumber(0, 9) }
		local function dot(side: number, width: number, height: number): BasePart
			local part: BasePart = sheet(folder, "Watcher", azimuth, elevation, Vector3.new(width, height, 2), 14)
			part.CFrame *= CFrame.new(side, 0, 0) * CFrame.Angles(0, 0, math.rad(dice:NextNumber(-9, 9)))
			part.Color = Ink.Paper
			part.Transparency = 1
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
			return part
		end
		local s = dice:NextNumber(0.8, 1.25)
		entry.eyes = { dot(-4.6 * s, 6 * s, 8 * s), dot(4.6 * s, 6 * s, 8 * s) }
		entry.star = { dot(0, 4 * s, 4 * s) }
		table.insert(watchers, entry)
	end
	-- El sol del almanaque, con cara. De día duerme. De noche es negro. Cuando el Ojo se abre, él también.
	local function mark(kind: string, x: number, y: number, z: number, size: Vector3, turn: number, round: boolean)
		local part: BasePart = sheet(folder, "Sun", 0, 0, size, 0)
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		local rest = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(turn))
		part.CFrame = Ink.sunAt(0) * rest
		table.insert(sunFace[kind], part)
		table.insert(sunParts, { part = part, rest = rest })
	end
	for i = 1, 16 do
		local a = i / 16 * tau
		local long = if i % 2 == 0 then 34 else 22
		local r = 50 + long / 2
		mark(
			"ray",
			math.cos(a) * r,
			math.sin(a) * r,
			0,
			Vector3.new(long, if i % 2 == 0 then 9 else 5, 2),
			math.deg(a),
			true
		)
	end
	mark("disc", 0, 0, 1, Vector3.new(92, 92, 4), 0, true)
	for _, s in { -1, 1 } do
		mark("lid", s * 19, 7, 4, Vector3.new(22, 3.4, 2), s * 8, true)
		mark("lid", s * 24, 3, 4, Vector3.new(6, 2, 2), s * -50, true)
		mark("eye", s * 19, 8, 4, Vector3.new(24, 17, 2), s * 8, true)
		mark("pupil", s * 19, 8, 5.4, Vector3.new(5, 15, 2), 0, true)
	end
	mark("lid", 0, -9, 4, Vector3.new(3, 15, 2), 0, true)
	mark("lid", 0, -25, 4, Vector3.new(30, 3.4, 2), 0, true)
	mark("lid", -16, -22, 4, Vector3.new(7, 3, 2), -40, true)
	mark("lid", 16, -22, 4, Vector3.new(7, 3, 2), 40, true)
end

local painted: { [any]: Color3 } = {}
local function tint(group: { BasePart }, color: Color3)
	local last = painted[group]
	if last and math.abs(last.R - color.R) + math.abs(last.G - color.G) + math.abs(last.B - color.B) < 0.012 then
		return
	end
	painted[group] = color
	for _, part in group do
		part.Color = color
	end
end
local shown: { [any]: boolean } = {}
local function show(group: { BasePart }, visible: boolean)
	if shown[group] ~= visible then
		shown[group] = visible
		for _, part in group do
			part.Transparency = if visible then 0 else 1
		end
	end
end

---------------------------------------------------------------- Contornos
-- Un solo Highlight por grupo: rodea la silueta del conjunto y cuesta lo mismo tenga una pieza o mil.
local lines: { Highlight } = {}
function Ink.outline(model: Instance)
	local line = Instance.new("Highlight")
	line.Name = "Ink"
	line.FillTransparency = 1
	line.OutlineColor = Ink.Black
	line.OutlineTransparency = 0.1
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = model
	table.insert(lines, line)
	line.Destroying:Once(function()
		local at = table.find(lines, line)
		if at then
			table.remove(lines, at)
		end
	end)
end

---------------------------------------------------------------- Cada fotograma
local mixed: { Color3 } = {}
local function bump(t: number, from: number, peak: number, to: number): number
	if t <= from or t >= to then
		return 0
	end
	local x = if t < peak then (t - from) / (peak - from) else (to - t) / (to - peak)
	return x * x * (3 - 2 * x)
end
Ink.dusk = { -9, 3, 14 } -- segundos del ciclo: empieza, está en lo mejor, se acaba
Ink.dawn = { Horror.NightEnd - 7, Horror.NightEnd + 9, Horror.NightEnd + 26 }

-- dark: 0 día, 1 noche. red: 0 tranquilo, 1 el Ojo te mira.
function Ink.step(dark: number, red: number, storm: string, paper: string, t: number, dt: number)
	local night = if storm == "Normal" then PAPERS[paper] or NIGHTS.Normal else NIGHTS[storm] or NIGHTS.Normal
	local function pick(a: Color3, b: Color3, c: Color3): Color3
		return a:Lerp(b, dark):Lerp(c, red)
	end
	-- La noche envejece: el papel se va quemando de arriba abajo. A las cuatro solo queda claro el horizonte.
	local age = Horror.nightProgress(t) * dark
	local early = if t > Storms.CycleLength / 2 then t - Storms.CycleLength else t
	local dusk = bump(early, Ink.dusk[1], Ink.dusk[2], Ink.dusk[3]) * (1 - red)
	local dawn = bump(t, Ink.dawn[1], Ink.dawn[2], Ink.dawn[3]) * (1 - red)
	for b = 1, #bands do
		local deeper = night.sky[math.min(#bands, b + 2)]
		local old = night.sky[b]:Lerp(deeper, math.min(1, age * (0.4 + 0.14 * b))):Lerp(Ink.Black, age * age * 0.1 * b)
		mixed[b] = pick(DAY.sky[b], old, RED.sky[b]):Lerp(DUSK.sky[b], dusk * 0.9):Lerp(DAWN.sky[b], dawn * 0.9)
		tint(bands[b], mixed[b])
	end
	local line = pick(DAY.line, night.line, RED.line)
	Ink.line = line
	for i, set in strokes do
		tint(set, line)
		show(set, dark > 0.5 and age > (i - 1) * 0.22)
	end
	burn(age)
	rollSun(age, dt)
	local clock = os.clock()
	for i, one in watchers do
		-- Al abrirse el Ojo, ellos lo cierran: ya saben lo que viene.
		local up = dark > 0.9 and age > 0.33 + i / WATCHERS * 0.5
		local open = up and not Ink.home and red < 0.3 and (clock + one.blink) % 6.5 > 0.16
		show(one.eyes, open)
		show(one.star, up and Ink.home)
	end
	for _, highlight in lines do
		if highlight.OutlineColor ~= line then
			highlight.OutlineColor = line
		end
	end

	-- El sol
	local awake = red > 0.5
	local disc = rgb("EDB33C"):Lerp(line, dark)
	tint(sunFace.disc, disc)
	tint(sunFace.ray, rgb("E09A34"):Lerp(line, dark))
	tint(sunFace.lid, DAY.line:Lerp(mixed[3] or Ink.Paper, dark))
	tint(sunFace.eye, Ink.Paper)
	tint(sunFace.pupil, Ink.Black)
	show(sunFace.eye, awake)
	show(sunFace.pupil, awake)

	-- Luz: el sol baja y las sombras se alargan, pero nunca deja de verse.
	Lighting.ClockTime = 13.4 + 3.3 * dark + 0.35 * age
	Lighting.Brightness = 2.3 - dark * 0.5 - age * 0.45
	Lighting.ColorShift_Top = Color3.new():Lerp(night.sun, dark * 0.16):Lerp(RED.sun, red * 0.4)
	Lighting.OutdoorAmbient = pick(DAY.ambient, night.ambient:Lerp(Ink.Black, age * 0.24), RED.ambient)
		:Lerp(DUSK.ambient, dusk * 0.6)
		:Lerp(DAWN.ambient, dawn * 0.6)
	Lighting.Ambient = pick(rgb("8C897C"), night.ambient:Lerp(Ink.Black, 0.35), rgb("6E2A25"))
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		-- El mismo papel que la cúpula: si un aparato flojo no la dibuja, el cielo sigue siendo de papel.
		atmosphere.Color = mixed[2]
		atmosphere.Decay = mixed[2]
		-- Poca, para que la cúpula se vea nítida. Salvo las noches de niebla.
		atmosphere.Density = 0.1 + dark * 0.05 + Ink.fog * 0.4
		atmosphere.Haze = 2 + Ink.fog * 7
	end
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if grade then
		grade.TintColor = Color3.new(1, 1, 1)
			:Lerp(night.sun, dark * 0.35)
			:Lerp(DUSK.sun, dusk * 0.45)
			:Lerp(DAWN.sun, dawn * 0.45)
			:Lerp(rgb("FFEDE6"), red)
		grade.Saturation = 0
		grade.Contrast = 0.05 + dark * 0.08
	end
	if Ink.indoors then
		Lighting.Brightness = 0
		Lighting.Ambient, Lighting.OutdoorAmbient = rgb("5E5344"), rgb("5E5344")
		if atmosphere then
			atmosphere.Density = 0
		end
		if grade then
			grade.TintColor = rgb("FFF1DC")
			grade.Contrast = 0.14
		end
	end
	spread(dark > 0.12, dt)
end

function Ink.start()
	buildDome()
	task.spawn(function()
		local map = Workspace:WaitForChild("Map")
		local scenery = map:WaitForChild("Scenery")
		task.wait(2.5) -- que termine de llegar (y de aligerarse, en móviles)
		gather(map)
		-- En pantallas táctiles solo se perfila lo importante: monstruos y tormenta.
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
			Ink.outline(scenery)
			Ink.outline(map:WaitForChild("Land"))
			Ink.outline(map:WaitForChild("Yards"))
			local things = Workspace:WaitForChild("YardItems", 30)
			if things then
				Ink.outline(things)
			end
			local function dress(player: Player)
				if player.Character then
					Ink.outline(player.Character)
				end
				player.CharacterAdded:Connect(Ink.outline)
			end
			for _, player in Players:GetPlayers() do
				task.spawn(dress, player)
			end
			Players.PlayerAdded:Connect(dress)
		end
		local monsters = Workspace:WaitForChild("Monsters", 30)
		if monsters then
			for _, crow in monsters:GetChildren() do
				Ink.outline(crow)
			end
			monsters.ChildAdded:Connect(Ink.outline)
		end
	end)
end

return Ink
