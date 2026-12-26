--!strict
-- La forma del Ojo: carne, párpados con espinas, venas, iris de fibras y ojos pequeños que parpadean a destiempo.
-- Solo calcula; EyeView la dibuja en el juego y tests/art la usa para las imágenes.
local EyeShape = {}

type Put = (name: string, size: Vector3, cf: CFrame) -> ()
local RIM, LASHES, VEINS, SPOKES, ROOTS = 18, 15, 11, 16, 9
-- Ojos menores: posición (en anchos de ojo), tamaño y desfase del parpadeo
local SMALL = {
	{ -0.52, 0.34, 0.115, 0 },
	{ -0.3, 0.47, 0.07, 2.1 },
	{ 0.44, 0.4, 0.09, 4.4 },
	{ 0.62, 0.2, 0.06, 1.2 },
	{ -0.6, -0.26, 0.075, 3.3 },
	{ 0.36, -0.42, 0.1, 5.6 },
	{ 0.08, -0.47, 0.055, 0.7 },
}

-- Nombre (sin número) → color y si brilla
EyeShape.Look = {
	Flesh = { "1D0C13", false },
	Root = { "150910", false },
	Lid = { "0B0507", false },
	Blood = { "7A1408", true },
	White = { "F2E6C9", true },
	Rim = { "4A202A", false },
	Fold = { "341620", false },
	Lash = { "0E070A", false },
	Vein = { "C4231C", true },
	Ring = { "4E0B06", true },
	Iris = { "E5322D", true },
	Core = { "F6E8C0", true },
	Spoke = { "F2705A", true },
	Fiber = { "7A100D", true },
	Slit = { "050508", false },
	Glint = { "FFFFFF", true },
	Small = { "F2E6C9", true },
	Dot = { "050508", false },
} :: { [string]: { any } }

local function stick(put: Put, name: string, face: CFrame, a: Vector3, b: Vector3, thick: number)
	local span = (b - a).Magnitude
	if span > 0.01 then
		put(name, Vector3.new(thick, thick, span * 1.18), face * CFrame.lookAt((a + b) / 2, b))
	end
end

-- face mira hacia quien lo ve; open de 0 a 1; gx y gy, hacia dónde apunta la pupila (en anchos de ojo).
function EyeShape.draw(put: Put, face: CFrame, size: number, open: number, gx: number, gy: number, now: number)
	local h = math.max(0.02, open)
	local halfW, halfH = size * 0.5, size * 0.29 * h
	local cos, sin, tau = math.cos, math.sin, math.pi * 2

	put("Flesh", Vector3.new(size * 1.5, size * (0.34 + 0.72 * h), 9), face * CFrame.new(0, 0, 3))
	put("Lid", Vector3.new(size * 1.16, size * (0.1 + 0.62 * h), 9), face)
	put("Blood", Vector3.new(size * 1.01, halfH * 2.08, 9.6), face * CFrame.new(0, 0, 0.5))
	put("White", Vector3.new(size * 0.97, halfH * 1.9, 10), face * CFrame.new(0, 0, -1))

	-- Raíces que lo atan a la tormenta y se retuercen despacio
	for i = 1, ROOTS do
		local a = (i - 0.5) / ROOTS * tau + 0.2 * sin(i * 2.3)
		local wave = 0.28 * sin(now * 0.8 + i * 1.7)
		local long = size * (0.2 + 0.05 * sin(i * 4.9))
		local p = Vector3.new(cos(a) * size * 0.68, sin(a) * size * (0.13 + 0.33 * h), 2)
		for step = 1, 3 do
			local turn = a + wave * step * 0.7 + 0.3 * (if i % 2 == 0 then step else -step)
			local q = p + Vector3.new(cos(turn) * long, sin(turn) * long * 0.8, step * 0.8)
			stick(put, "Root" .. ((i - 1) * 3 + step), face, p, q, size * (0.095 - step * 0.023))
			p = q
		end
	end

	-- Párpados: un cordón de carne, más pesado por arriba
	for i = 1, RIM do
		local a, b = (i - 0.5) / RIM * tau, (i + 0.5) / RIM * tau
		local grow = 1.03 + 0.012 * sin(i * 2.7)
		local p = Vector3.new(cos(a) * halfW * grow, sin(a) * halfH * grow, -4.6)
		local q = Vector3.new(cos(b) * halfW * grow, sin(b) * halfH * grow, -4.6)
		local top = math.max(0, sin((a + b) / 2))
		local thick = size * (0.055 + 0.05 * top + 0.008 * sin(i * 4.1))
		put(
			(if i % 2 == 0 then "Rim" else "Fold") .. i,
			Vector3.new(thick, thick * 0.9, (q - p).Magnitude * 1.35 + thick * 0.4),
			face * CFrame.lookAt((p + q) / 2, q)
		)
	end
	-- Espinas en lugar de pestañas, que se mueven como si olfatearan
	for i = 1, LASHES do
		local upper = i <= 10
		local t = if upper then (i - 0.5) / 10 else (i - 10.5) / 5
		local a = if upper then 0.12 + t * (math.pi - 0.24) else math.pi + 0.45 + t * (math.pi - 0.9)
		local root = Vector3.new(cos(a) * halfW * 1.05, sin(a) * halfH * 1.08, -5)
		local out = Vector3.new(cos(a) * 0.75, sin(a), 0).Unit
		local long = size * (if upper then 0.15 + 0.05 * sin(i * 5.3) else 0.08 + 0.02 * sin(i * 3.1))
		local sway = 0.16 * sin(now * 1.7 + i * 1.9)
		local bend = Vector3.new(-out.Y * sway, out.X * sway, -0.35)
		local mid = root + (out + bend * 0.4) * long * 0.55
		stick(put, "Lash" .. i, face, root, mid, size * 0.034)
		stick(put, "Lash" .. (i + LASHES), face, mid, root + (out + bend) * long, size * 0.018)
	end

	-- Todo lo que va pegado al blanco sigue su curva
	local function onWhite(x: number, y: number): Vector3
		local r = math.min(0.98, (x / (size * 0.485)) ^ 2 + (y / (halfH * 0.95)) ^ 2)
		return Vector3.new(x, y, -1 - 5 * math.sqrt(1 - r) - 0.1)
	end
	for i = 1, VEINS do
		-- Salen de los dos lagrimales: arriba y abajo no hay blanco donde pintarlas.
		local a = i % 2 * math.pi + (i // 2 / (VEINS // 2) - 0.5) * 1.9 + 0.12 * sin(i * 3.7)
		local outer = onWhite(cos(a) * halfW * 0.9, sin(a) * halfH * 0.88)
		local bent = a + 0.13 * (if i % 2 == 0 then 1 else -1)
		local middle = onWhite(cos(bent) * halfW * 0.72, sin(bent) * halfH * 0.7)
		local tip = onWhite(cos(a) * halfW * (0.54 + 0.06 * sin(i * 2)), sin(a) * halfH * 0.5)
		stick(put, "Vein" .. i, face, outer, middle, size * 0.011)
		stick(put, "Vein" .. (i + VEINS), face, middle, tip, size * 0.006)
	end

	-- Iris: aro oscuro, fibras y un fulgor alrededor de la pupila
	local pupil = size * 0.43
	local tall = math.min(pupil, halfH * 1.86)
	local squash = tall / pupil
	local gaze = face * CFrame.new(gx * size, gy * size * open, -1.6)
	put("Ring", Vector3.new(pupil * 1.13, math.min(pupil * 1.13, halfH * 1.9), 7), gaze * CFrame.new(0, 0, -3.2))
	put("Iris", Vector3.new(pupil, tall, 7), gaze * CFrame.new(0, 0, -3.7))
	local function onIris(a: number, r: number): Vector3
		return Vector3.new(cos(a) * r * pupil / 2, sin(a) * r * pupil / 2 * squash, -3.72 - 3.5 * math.sqrt(1 - r * r))
	end
	for i = 1, SPOKES do
		local a = (i + 0.5) / SPOKES * tau -- medio paso de lado, para no cruzar la pupila
		local far = 0.86 + 0.08 * sin(i * 5.1)
		stick(
			put,
			(if i % 2 == 0 then "Spoke" else "Fiber") .. i,
			gaze,
			onIris(a, 0.38),
			onIris(a + 0.06, far),
			size * (if i % 2 == 0 then 0.02 else 0.015)
		)
	end
	put("Core", Vector3.new(pupil * 0.52, tall * 0.74, 6.6), gaze * CFrame.new(0, 0, -4.25))
	put("Slit", Vector3.new(pupil * (0.17 + 0.16 * (1 - open)), tall * 0.94, 7), gaze * CFrame.new(0, 0, -4.4))
	put(
		"Glint1",
		Vector3.new(size * 0.065, size * 0.065 * open, 3),
		gaze * CFrame.new(-pupil * 0.26, pupil * 0.25 * open, -6.4)
	)
	put(
		"Glint2",
		Vector3.new(size * 0.026, size * 0.026 * open, 2),
		gaze * CFrame.new(pupil * 0.24, -pupil * 0.22 * open, -6.6)
	)

	for i, eye in SMALL do
		local s = size * eye[3]
		-- Un parpadeo rápido cada pocos segundos, cada uno a su ritmo
		local beat = (now * 0.7 + eye[4]) % 3.4
		local lid = math.clamp(open * 1.4 - 0.3, 0.04, 1) * (if beat < 0.16 then 0.08 else 1)
		local at = face * CFrame.new(eye[1] * size, eye[2] * size * (0.45 + 0.55 * h), -2.4)
		put("Fold" .. (100 + i), Vector3.new(s * 1.45, s * 1.35, 5), at * CFrame.new(0, 0, 0.6))
		put("Small" .. i, Vector3.new(s, s * lid, 5), at * CFrame.new(0, 0, -0.5))
		put(
			"Dot" .. i,
			Vector3.new(s * 0.26, s * 0.8 * lid, 4),
			at * CFrame.new(math.clamp(gx * 3, -0.25, 0.25) * s, 0, -1.4)
		)
	end
end

return EyeShape
