--!strict
-- El desván de la casa, visto por quien está dentro: la penumbra, los cajones que se abren, los dibujos de tu pared
-- y los avisos de cuándo sube Ella. El servidor (House) decide; aquí solo se ve y se oye.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)
local Ink = require(script.Parent.Ink)
local Theme = require(script.Parent.ui.Theme)

local Attic = {}
local player = Players.LocalPlayer
local new, text = Theme.new, Theme.text
local HOME = Layout.House.Inside
local rgb = Color3.fromHex

---------------------------------------------------------------- Cajones
-- Cómo se abre cada mueble, en su propio marco (el frente es -Z): se desliza, se levanta o gira sobre una bisagra.
local function hinge(x: number, y: number, z: number, turn: CFrame): CFrame
	return CFrame.new(x, y, z) * turn * CFrame.new(-x, -y, -z)
end
local OPEN: { CFrame } = {
	CFrame.new(0, 0, -1.3),
	hinge(0, 3.4, 2, CFrame.Angles(math.rad(52), 0, 0)),
	CFrame.new(0, 0, -0.9) * CFrame.Angles(math.rad(-8), 0, 0),
	hinge(3.1, 5, -2, CFrame.Angles(0, math.rad(-96), 0)),
	hinge(0.5, 2.8, -1.5, CFrame.Angles(0, math.rad(-100), 0)),
	hinge(0, 3.1, 1.9, CFrame.Angles(math.rad(58), 0, 0)),
	CFrame.new(0, 0, -1),
	CFrame.new(0.9, 0.7, -0.6) * CFrame.Angles(0, 0, math.rad(-16)),
}
type Lid = { parts: { BasePart }, rest: { CFrame }, frame: CFrame, open: number }
local lids: { Lid } = {}
local function furniture(index: number): CFrame
	local spot = Layout.drawer(index)
	local yaw = if index > 6 then 180 elseif spot.X > 0 then 90 else -90
	return HOME * CFrame.new(spot) * CFrame.Angles(0, math.rad(yaw), 0)
end

---------------------------------------------------------------- Vestir la habitación
local sheets: { { BasePart } } = {}
local lamps: { BasePart } = {}
local window: BasePart, pupil: BasePart, crack: BasePart = nil :: any, nil :: any, nil :: any
local bulb: PointLight, moon: PointLight, slit: PointLight = nil :: any, nil :: any, nil :: any

local function glow(parent: BasePart, color: string, range: number): PointLight
	return new("PointLight", { Color = rgb(color), Range = range, Brightness = 0, Enabled = false, Parent = parent })
end

local function prepare(inside: Instance)
	for i = 1, #Almanac.Sheets do
		sheets[i] = {}
		lids[i] = { parts = {}, rest = {}, frame = furniture(i), open = 0 }
	end
	for _, part in inside:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local name = part.Name
		local lid, sheet = tonumber(name:match("^Lid(%d)$")), tonumber(name:match("^Sheet(%d)$"))
		if sheet then
			table.insert(sheets[sheet], part)
			part.Transparency = 1
		elseif name == "Lamp" then
			table.insert(lamps, part)
		elseif name == "Window" then
			window = part
		elseif name == "Pupil" then
			pupil = part
			part.Transparency = 1
		elseif name == "Crack" then
			crack = part
		elseif name ~= "Quilt" then
			-- Aquí dentro siempre es de noche: todo en tinta, menos las colchas.
			part.Color = Ink.tone(part.Color):Lerp(part.Color, 0.3)
		end
		if lid then
			table.insert(lids[lid].parts, part)
			table.insert(lids[lid].rest, part.CFrame)
		end
	end
	bulb = glow(lamps[1], "FFCB66", 60)
	for _, lamp in lamps do
		-- La grande es la del centro; la otra, la de la casa de muñecas.
		if lamp.Size.X > 1.5 then
			bulb.Parent = lamp
		end
	end
	moon = glow(window, "FFE0A8", 52)
	slit = glow(crack, "FFCB66", 26)
	Ink.outline(inside:WaitForChild("Nursery"))
end

---------------------------------------------------------------- Lo que se lee
local message: TextLabel, detail: TextLabel, spoken: TextLabel, tally: TextLabel =
	nil :: any, nil :: any, nil :: any, nil :: any
local getUp: TextButton = nil :: any
local shade: Frame = nil :: any
local spokenUntil, helloUntil = 0, 0
local beds = 0

local function say(words: string, seconds: number, size: number)
	spoken.Text = '"' .. words .. '"'
	spoken.TextSize = size
	spokenUntil = os.clock() + seconds
	Theme.pop(spoken, 0.7)
end

local function screens()
	local canvas = Theme.canvas("Attic", 3)
	message = text("", 52, {
		Name = "Message",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 132),
		Size = UDim2.fromOffset(1100, 60),
		Visible = false,
		Parent = canvas,
	}, 5)
	detail = text("", 25, {
		Name = "Detail",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 190),
		Size = UDim2.fromOffset(1000, 32),
		Visible = false,
		Parent = canvas,
	}, 3)
	-- Ella habla en cursiva de libro viejo, no como los avisos del juego.
	spoken = text("", 44, {
		Name = "Spoken",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromOffset(1000, 70),
		FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold),
		Visible = false,
		Parent = canvas,
	}, 4)
	tally = text("", 22, {
		Name = "Tally",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -28),
		Size = UDim2.fromOffset(760, 30),
		Visible = false,
		Parent = canvas,
	}, 3)
	getUp = Theme.button("GET UP", Theme.Green, {
		Name = "GetUp",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -70),
		Size = UDim2.fromOffset(230, 58),
		TextSize = 28,
		Visible = false,
		Parent = canvas,
	}, function()
		Net.toServer("getUp")
	end)
	local black = new("ScreenGui", {
		Name = "Dark",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Parent = player:WaitForChild("PlayerGui"),
	})
	shade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Active = false,
		Parent = black,
	})
end

-- Una sola frase, la que importa ahora.
local function advice(p: any, now: number): (string?, string?, Color3)
	local bed = State.bed ~= nil
	local mother = State.mother
	if mother == "steps" then
		if bed then
			return "SHH. STAY IN BED", "She's coming up to count", Theme.White
		end
		return string.format("SHE'S COMING UP! %.1f", math.max(0, State.motherEnds - now)), "GET IN A BED", Theme.Yellow
	elseif mother == "count" then
		if bed then
			return nil, "Don't get up. She only wants everybody in bed", Theme.White
		end
		return "GET IN A BED!!!", nil, Theme.Red -- sin más: que se le vean los ojos
	elseif mother == "eight" then
		return "SHE COUNTED EIGHT", "She's going to sleep. The drawers are all yours tonight", Theme.Yellow
	elseif bed then
		return "SHE'S GONE", "Get up. There are more drawers", Theme.White
	elseif os.clock() < helloUntil then
		return "SEARCH THE DRAWERS", "When you hear steps on the stairs, get in a bed", Theme.White
	elseif #p.opened >= #Almanac.Sheets then
		return nil, "You've opened every drawer tonight. Take the stairs when you're ready", Theme.White
	end
	return nil, nil, Theme.White
end

local function count(list: any): number
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end

---------------------------------------------------------------- Entrar y salir
local function cross(indoors: boolean)
	State.indoors = indoors
	Ink.indoors = indoors
	shade.BackgroundTransparency = 0
	Theme.tween(shade, 0.9, { BackgroundTransparency = 1 })
	Fx.play("Creak", 0.8)
	Fx.play("LightsOut", 0.7, 0.5)
	bulb.Enabled, moon.Enabled, slit.Enabled = indoors, indoors, indoors
	helloUntil = os.clock() + 7
	-- Al entrar se mira al fondo, a la ventana; al salir, al campo.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local toward = (if indoors then HOME else Layout.House.Porch).LookVector
		local head = root.Position + Vector3.new(0, 2, 0)
		Workspace.CurrentCamera.CFrame = CFrame.lookAt(head - toward * 12 + Vector3.new(0, 4, 0), head + toward * 20)
	end
end

local function drawer(index: number, kind: string, child: string, amount: number)
	local lid = lids[index]
	local at = if lid then (lid.frame * CFrame.new(0, 4, -2)).Position else HOME.Position
	Fx.play("Creak", 1.1 + math.random() * 0.2)
	Vfx.at("Puff", at, 4, { scale = 0.7, color = Vfx.Dust })
	if kind == "cash" then
		State.fire("praise", "FOUND SOMETHING", amount)
		Vfx.at("Glint", at, 6)
	elseif kind == "candle" then
		Fx.play("Upgrade", 1.1)
		State.fire("praise", "A CANDLE STUB!", 0)
		State.fire("hint", "🕯️ One of your candles is burning again")
		Vfx.at("Ember", at, 10)
	elseif kind == "sheet" then
		Fx.play("RareCatch", 0.85)
		Vfx.at("Scrap", at, 16)
		Vfx.at("Glint", at, 10)
		State.fire("sheet", child, amount)
	end
end

---------------------------------------------------------------- Bucle
local function prompts(p: any)
	local folder = Workspace:FindFirstChild("House")
	if not folder then
		return
	end
	local bed = State.bed ~= nil
	local loaded = ((player:GetAttribute("Carrying") :: number?) or 0) > 0
	for _, part in folder:GetChildren() do
		local ask = part:FindFirstChild("Ask") :: ProximityPrompt?
		if ask then
			local index = tonumber(part.Name:match("^Drawer(%d)$"))
			if index then
				ask.Enabled = not bed and table.find(p.opened, index) == nil
			elseif part.Name ~= "Enter" then
				ask.Enabled = not bed
				if part.Name ~= "Exit" then
					ask.ActionText = if loaded then "Put it to bed" else "Get in bed"
				end
			end
		end
	end
end

local function open(p: any, dt: number)
	for index, lid in lids do
		local goal = if table.find(p.opened, index) then 1 else 0
		if math.abs(lid.open - goal) > 0.001 then
			lid.open += (goal - lid.open) * math.min(1, dt * 7)
			if math.abs(lid.open - goal) < 0.004 then
				lid.open = goal
			end
			local move = lid.frame * CFrame.new():Lerp(OPEN[index], lid.open) * lid.frame:Inverse()
			for i, part in lid.parts do
				part.CFrame = move * lid.rest[i]
			end
		end
	end
end

local function hang(p: any)
	for i, sheet in Almanac.Sheets do
		local clear = if p.sheets[sheet.child] then 0 else 1
		for _, part in sheets[i] do
			part.Transparency = clear
		end
	end
end

local function light(now: number, dt: number)
	local eye = State.eye.state
	local calm = State.mother == "eight"
	-- La bombilla se encoge cuando Ella sube.
	local power = if calm then 2.2 elseif State.mother == "gone" then 1.05 else 0.42
	power *= 0.93 + math.noise(now * 1.7, 5) * 0.22
	bulb.Brightness += (power - bulb.Brightness) * math.min(1, dt * 3)
	for _, lamp in lamps do
		lamp.Material = Enum.Material.Neon
		lamp.Color = rgb("5A4426"):Lerp(Ink.Butter, math.clamp(bulb.Brightness, 0, 1))
	end
	-- Por la ventana se ve el campo. A veces, el campo os ve a vosotros. Aquí dentro da igual: no puede entrar.
	local watching = eye == "open"
	window.Color = window.Color:Lerp(if watching then Ink.Red else rgb("F2C878"), math.min(1, dt * 5))
	pupil.Transparency = if watching then 0 else 1
	moon.Color = window.Color
	moon.Brightness = if watching then 1.6 else 0.8
	-- Luz bajo la puerta: ya está en la escalera.
	local left = State.motherEnds - now
	local near = if State.mother == "steps" then math.clamp(1 - left / Almanac.Mother.Steps, 0.15, 1) else 0
	crack.Transparency = 1 - near
	slit.Brightness = near * 3
end

function Attic.start()
	screens()
	local ready = false
	task.spawn(function()
		prepare(Workspace:WaitForChild("Map"):WaitForChild("Inside"))
		ready = true
	end)

	Net.on("drawer", drawer)
	Net.on("beds", function(full: number)
		beds = full
	end)
	Net.on("house", function(what: string, a: any, b: any)
		if what == "count" then
			say(Almanac.Counting[a] or "...", 1.3, 40 + a * 5)
			Fx.play("Tally", 0.8 + a * 0.05)
		elseif what == "said" then
			say(a, 4, 44)
			if b >= 8 then
				Fx.play("Lullaby", 1.05, 0.8)
			end
		elseif what == "out" then
			Fx.shake(2)
		end
	end)
	Net.on("putOut", function()
		Fx.play("Scare", 0.6, 0.6)
		State.fire("praise", "SHE PUT YOU OUT", 0)
		State.fire("hint", "🕯️ " .. Almanac.ById.Mother.tip)
	end)
	-- Saltar también es levantarse: es lo primero que prueba todo el mundo.
	UserInputService.JumpRequest:Connect(function()
		if State.bed then
			Net.toServer("getUp")
		end
	end)

	local slow, step, last = 0, 0, ""
	RunService.PreRender:Connect(function(dt)
		local p = State.profile
		if not ready or not p or not State.storm then
			return
		end
		State.bed = player:GetAttribute("Bed") :: number?
		local indoors = player:GetAttribute("Indoors") == true
		if indoors ~= State.indoors then
			cross(indoors)
		end
		local now = World.now()
		local folder = Workspace:FindFirstChild("Creatures")
		local mother = folder and folder:FindFirstChild("Mother")
		State.mother = if mother then (mother:GetAttribute("State") :: string?) or "gone" else "gone"
		State.motherEnds = if mother then (mother:GetAttribute("Ends") :: number?) or 0 else 0

		slow += dt
		if slow > 0.2 then
			slow = 0
			prompts(p)
			hang(p)
		end
		open(p, dt)
		message.Visible, detail.Visible, getUp.Visible, tally.Visible = false, false, false, false
		spoken.Visible = indoors and os.clock() < spokenUntil
		if not indoors then
			last = ""
			return
		end
		light(now, dt)

		if State.mother ~= last then
			if State.mother == "steps" then
				step = 0
			elseif State.mother == "count" then
				Fx.play("Creak", 0.55)
				Fx.play("Lullaby", 0.72, 0.5)
			end
			last = State.mother
		end
		if State.mother == "steps" then
			-- Un peldaño cada vez más cerca.
			step -= dt
			if step <= 0 then
				step = 0.82
				local near = 1 - math.clamp((State.motherEnds - now) / Almanac.Mother.Steps, 0, 1)
				Fx.play("Stair", 0.9 + near * 0.15, 0.35 + near * 0.65)
				Fx.shake(0.12 + near * 0.3)
			end
		end

		if State.reading and State.mother == "gone" then
			return
		end
		local words, more, color = advice(p, now)
		message.Visible, detail.Visible = words ~= nil, more ~= nil
		-- Sin titular, la frase va abajo: que no le tape la cara a Ella.
		detail.Position = if words then UDim2.new(0.5, 0, 0, 190) else UDim2.new(0.5, 0, 1, -176)
		message.Text, detail.Text, message.TextColor3 = words or "", more or "", color
		getUp.Visible = State.bed ~= nil
		getUp.BackgroundColor3 = if State.mother == "gone" or State.mother == "eight" then Theme.Green else Theme.Grey
		tally.Visible = true
		tally.Text = string.format(
			"🗄️ Drawers %d/%d   •   🖼️ Drawings %d/%d   •   🛏️ Beds full %d/8",
			#p.opened,
			#Almanac.Sheets,
			count(p.sheets),
			#Almanac.Sheets,
			beds
		)
	end)
end

return Attic
