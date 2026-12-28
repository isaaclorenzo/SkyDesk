--!strict
-- El libro que habla: la introducción, la radio del atardecer, las fichas de criatura, las páginas,
-- las preguntas de Miss Noon, los avisos de cada dibujo y el final.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Nights = require(Shared.Nights)
local Format = require(Shared.Format)
local Horror = require(Shared.Horror)
local Net = require(Shared.Net)
local Storms = require(Shared.Storms)
local Theme = require(script.Parent.Theme)
local Client = script.Parent.Parent
local State = require(Client.State)
local World = require(Client.World)
local Drawings = require(Client.Drawings)
local Fx = require(Client.Fx)

local Book = {
	asking = false,
	full = false, -- introducción o final a pantalla completa
}
local new, text = Theme.new, Theme.text
local player = Players.LocalPlayer
local root: Frame
local PAPER, LEATHER = Color3.fromHex("F2E6C9"), Color3.fromHex("6B4A2E")
local FADED = Color3.fromHex("6E5F4C")

-- Escribe letra a letra. Devuelve cuánto tardará.
local function typewrite(label: TextLabel, message: string, speed: number?): number
	label.Text = message
	label.MaxVisibleGraphemes = 0
	local count = utf8.len(message) or #message
	local rate = speed or 38
	task.spawn(function()
		local shown = 0
		while label.Parent and shown < count do
			shown += rate * task.wait()
			label.MaxVisibleGraphemes = math.floor(shown)
		end
		label.MaxVisibleGraphemes = -1
	end)
	return count / rate
end

---------------------------------------------------------------- Fichas, de una en una
-- Nunca tapan un peligro: esperan a que el Ojo duerma y a que estés en el suelo.
type Card = { life: number, build: (Frame) -> (), width: number, height: number }
local queue: { Card } = {}
local showing: Frame? = nil
local closeAt = 0
local shown: Card? = nil -- la ficha que se está enseñando
local shownAt = 0

local function busy(): boolean
	if State.flying or Book.asking or Book.full then
		return true
	end
	-- En la casa el peligro es otro.
	return if State.indoors then State.mother ~= "gone" else State.eye.state ~= "asleep"
end

local function closeCard()
	if showing then
		showing:Destroy()
		showing = nil
	end
end

local function nextCard()
	local card = table.remove(queue, 1)
	if not card then
		return
	end
	local frame = new("TextButton", {
		Name = "Card",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(card.width, card.height),
		BackgroundColor3 = PAPER,
		Parent = root,
	}, { Theme.corner(14), Theme.stroke(Theme.Ink, 5) })
	frame.Activated:Connect(closeCard)
	card.build(frame)
	Theme.pop(frame, 0.7)
	showing = frame
	shown, shownAt = card, os.clock()
	closeAt = shownAt + card.life
end

local function line(
	message: string,
	size: number,
	x: number,
	y: number,
	h: number,
	parent: Instance,
	color: Color3?
): TextLabel
	return text(message, size, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.new(1, -x - 18, 0, h),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = color or Theme.Ink,
		Parent = parent,
	}, 0)
end

local function meet(id: string)
	local creature = Almanac.ById[id]
	if not creature then
		return
	end
	table.insert(queue, {
		life = 8,
		width = 600,
		height = 196,
		build = function(frame)
			Fx.play("Page")
			new("Frame", {
				BackgroundColor3 = Color3.fromHex("E0D0A6"),
				Position = UDim2.fromOffset(14, 14),
				Size = UDim2.fromOffset(150, 168),
				Parent = frame,
			}, { Theme.corner(8), Theme.stroke(LEATHER, 2) })
			Theme.creature(id, {
				Position = UDim2.fromOffset(18, 18),
				Size = UDim2.fromOffset(142, 160),
				ZIndex = 2,
				Parent = frame,
			})
			line("NEW IN YOUR ALMANAC", 15, 180, 14, 20, frame, FADED)
			line(string.upper(creature.name), 31, 180, 32, 36, frame)
			line(creature.by .. '. "' .. creature.wrote .. '"', 17, 180, 70, 44, frame, FADED)
			line(creature.rule, 24, 180, 118, 62, frame, Theme.Red)
		end,
	})
end

local function read(edition: number, page: number, cash: number)
	table.insert(queue, {
		life = 12,
		width = 620,
		height = 214,
		build = function(frame)
			Fx.play("Page")
			Fx.play("Lullaby", 1, 0.5)
			local chapter = Almanac.Chapters[(page - 1) // 3 + 1]
			local heading = if edition == 1
				then "ADA'S ALMANAC   •   " .. string.upper(chapter)
				elseif edition == 2 then "WRITTEN IN THE MARGIN, IN RED"
				else "A NEW PAGE. ROSE WROTE THIS ONE"
			line(heading, 16, 22, 14, 22, frame, FADED)
			line(string.format("Page %d of %d", page, Almanac.PageCount), 16, 22, 184, 22, frame, FADED)
			line("+" .. Format.cash(cash), 16, 500, 184, 22, frame, Color3.fromHex("5E7F42"))
			local body = line("", 29, 22, 44, 134, frame)
			if edition > 1 then
				body.TextColor3 = if edition == 2 then Theme.Red else Theme.Ink
				body.FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold)
				body.TextSize = if edition == 2 then 40 else 34
			end
			typewrite(body, Almanac.page(edition, page), 44)
			-- ¿Qué te da haber leído hasta aquí?
			for _, keepsake in Almanac.Keepsakes do
				if keepsake.pages == (edition - 1) * Almanac.PageCount + page then
					State.fire(
						"hint",
						keepsake.icon .. " New keepsake: " .. keepsake.name .. "! Open the ALMANAC to carry it"
					)
				end
			end
			if page == Almanac.PageCount then
				State.fire("hint", "📕 The last page is ready. Open the ALMANAC to finish it")
			end
		end,
	})
end

-- "Ha aprendido algo": la regla nueva de esta noche. Como mucho una por noche. Primero, lo que
-- acaba de aprender (es lo que ha prometido el periódico); las noches tranquilas, lo que te perdiste, por orden.
local told: { [string]: boolean }? = nil
local lastDanger = math.huge
local function learned(p: any)
	local danger = (Workspace:GetAttribute("Danger") :: number?) or p.danger
	local known: { [string]: boolean } = told or {}
	if not told then
		-- Lo que ya sabía de otros días no se vuelve a contar.
		for _, rule in Horror.Rules do
			known[rule.id] = rule.at < p.danger
		end
		told = known
	end
	local order = table.clone(Horror.Rules)
	for i = #order, 1, -1 do
		if order[i].at <= danger and order[i].at > lastDanger then
			table.insert(order, 1, order[i])
			break
		end
	end
	lastDanger = danger
	for _, rule in order do
		if rule.at <= danger and not known[rule.id] then
			known[rule.id] = true
			-- Delante de cualquier otra ficha que esté esperando
			table.insert(queue, 1, {
				life = 7,
				width = 600,
				height = 134,
				build = function(frame)
					Fx.play("Stir", 1.2, 0.7)
					text(rule.icon, 58, { Size = UDim2.fromOffset(110, 134), Parent = frame }, 0)
					line(
						"☠️ DANGER " .. rule.at .. "   •   THE STORM HAS LEARNED SOMETHING",
						15,
						112,
						14,
						20,
						frame,
						FADED
					)
					line(rule.title, 29, 112, 34, 36, frame)
					line(rule.text, 21, 112, 72, 52, frame, Theme.Red)
				end,
			})
			return
		end
	end
end

-- Con los tres libros leídos, cada noche hay una nota de alguno de los que han vuelto.
local function postcard(index: number, cash: number)
	local note = Almanac.Postcards[index]
	if not note then
		return
	end
	table.insert(queue, {
		life = 8,
		width = 560,
		height = 160,
		build = function(frame)
			Fx.play("Page")
			line("A NOTE, UNDER A STONE", 16, 22, 14, 22, frame, FADED)
			line("+" .. Format.cash(cash), 16, 440, 14, 22, frame, Color3.fromHex("5E7F42"))
			local body = line("", 32, 22, 40, 78, frame)
			body.FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold)
			typewrite(body, note[2], 40)
			line("- " .. note[1], 22, 22, 122, 28, frame, FADED)
		end,
	})
end

-- Un dibujo encontrado en la casa: qué era y lo que Ada escribió detrás.
local function sheet(child: string, found: number)
	local info: Almanac.Sheet? = nil
	for _, other in Almanac.Sheets do
		if other.child == child then
			info = other
		end
	end
	if not info then
		return
	end
	local it = info :: Almanac.Sheet
	table.insert(queue, {
		life = 9,
		width = 620,
		height = 200,
		build = function(frame)
			Fx.play("Page")
			Theme.creature(it.creature, {
				Position = UDim2.fromOffset(16, 16),
				Size = UDim2.fromOffset(142, 164),
				Parent = frame,
			})
			line(
				string.upper(child) .. "'S DRAWING   •   " .. found .. " of " .. #Almanac.Sheets,
				16,
				176,
				14,
				20,
				frame,
				FADED
			)
			line('"' .. it.title .. '"', 28, 176, 34, 34, frame)
			line("On the back, in Ada's handwriting:", 15, 176, 70, 20, frame, FADED)
			typewrite(line("", 20, 176, 91, 74, frame), it.note, 44)
			line(
				string.format("+%d%% cash, forever", math.floor(Almanac.SheetBonus * 100 + 0.5)),
				17,
				176,
				168,
				22,
				frame,
				Color3.fromHex("5E7F42")
			)
		end,
	})
end

---------------------------------------------------------------- Radio y títulos
local radio: Frame
local radioTitle: TextLabel
local radioLine: TextLabel
local radioRule: TextLabel
local radioUntil = 0
function Book.radio(title: string, message: string, rule: string, seconds: number)
	Fx.play("Radio")
	radio.Visible = true
	radioTitle.Text = title
	radioRule.Text = ""
	radioUntil = os.clock() + seconds
	local wait = typewrite(radioLine, message)
	local mark = radioUntil
	task.delay(wait + 0.3, function()
		if radioUntil == mark then
			radioRule.Text = rule
		end
	end)
	Theme.pop(radio, 0.85)
end

local function forecast()
	local omen = State.omen
	if omen then
		local message = omen.radio .. (if State.haul then " " .. State.haul.radio else "")
		if State.profile and Horror.learned("Name", State.profile.danger) then
			message ..= " Goodnight, " .. player.DisplayName .. "."
		end
		local p = State.profile
		local who = if p and Almanac.knowsAda(p.story) then "📻  ADA SAYS: " else "📻  TONIGHT: "
		Book.radio(who .. string.upper(omen.name) .. " " .. omen.icon, message, omen.rule, 13)
	end
end

local titleUntil = 0
local titled: Frame? = nil
-- El nombre de la noche, como el título de un capítulo.
local function title()
	local omen, p = State.omen, State.profile
	if not omen or not p or Book.full then
		return
	end
	if titled then
		titled:Destroy()
	end
	local def = Storms.Types[State.storm.type]
	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(900, 130),
		BackgroundTransparency = 1,
		Parent = root,
	})
	local top = text(
		string.format(
			"☠️ DANGER %d   •   %s   •   %s",
			p.danger,
			def.icon .. " " .. string.upper(def.name),
			if State.haul then State.haul.icon .. " " .. State.haul.title else ""
		),
		20,
		{ Size = UDim2.new(1, 0, 0, 26), Parent = holder },
		2.5
	)
	local name = text(
		string.upper(omen.name),
		62,
		{ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 66), Parent = holder },
		5
	)
	local rule = text(omen.rule, 22, {
		Position = UDim2.fromOffset(0, 98),
		Size = UDim2.new(1, 0, 0, 28),
		TextColor3 = Theme.Yellow,
		Parent = holder,
	}, 3)
	for _, label in { top, name, rule } do
		label.TextTransparency = 1
		Theme.tween(label, 0.8, { TextTransparency = 0 })
	end
	task.delay(4.2, function()
		for _, label in { top, name, rule } do
			Theme.tween(label, 0.8, { TextTransparency = 1 })
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				Theme.tween(stroke, 0.6, { Transparency = 1 })
			end
		end
	end)
	-- El servidor echa las cuentas del peligro al empezar la noche: se le da un momento.
	task.delay(2, function()
		if State.profile then
			learned(State.profile)
		end
	end)
	titled = holder
	titleUntil = os.clock() + 5.2
	Debris:AddItem(holder, 5.2)
end

---------------------------------------------------------------- Miss Noon pregunta
local dialog: Frame? = nil
local choose: ((number) -> ())? = nil
local function question(ask: string?, answers: { string }?, ends: number?)
	if dialog then
		dialog:Destroy()
		dialog = nil
	end
	choose = nil
	Book.asking = ask ~= nil
	if not ask or not answers or not ends then
		return
	end
	closeCard()
	local frame = new("Frame", {
		Name = "Question",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(640, 330),
		BackgroundColor3 = Color3.fromHex("2F3B33"), -- pizarra
		Active = true,
		ZIndex = 10,
		Parent = root,
	}, { Theme.corner(14), Theme.stroke(LEATHER, 8) })
	dialog = frame
	Theme.creature("Noon", {
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.fromOffset(150, 270),
		ZIndex = 11,
		Parent = frame,
	})
	text("MISS NOON HAS A QUESTION", 17, {
		Position = UDim2.fromOffset(172, 16),
		Size = UDim2.new(1, -190, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.Yellow,
		ZIndex = 11,
		Parent = frame,
	}, 0)
	text(ask, 26, {
		Position = UDim2.fromOffset(172, 42),
		Size = UDim2.new(1, -190, 0, 68),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = PAPER,
		ZIndex = 11,
		Parent = frame,
	}, 0)
	local answered = false
	local function pick(i: number)
		if not answered then
			answered = true
			Net.toServer("answer", i)
		end
	end
	choose = pick
	local keys = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	for i, answer in answers do
		Theme.button((if keys then i .. ".  " else "") .. answer, Color3.fromHex("8C7355"), {
			Name = "Answer" .. i,
			Position = UDim2.fromOffset(172, 112 + (i - 1) * 60),
			Size = UDim2.new(1, -192, 0, 52),
			TextSize = 23,
			ZIndex = 11,
			Parent = frame,
		}, function()
			pick(i)
		end)
	end
	local _, setBar = Theme.bar(
		Theme.Yellow,
		{ Position = UDim2.new(0, 20, 1, -32), Size = UDim2.new(1, -40, 0, 14), ZIndex = 11, Parent = frame }
	)
	task.spawn(function()
		local total = math.max(1, ends - World.now())
		while frame.Parent do
			setBar((ends - World.now()) / total)
			task.wait(0.1)
		end
	end)
	Theme.pop(frame, 0.7)
end

---------------------------------------------------------------- Avisos grandes
local alarm: TextLabel
local alarmSub: TextLabel
local caller = ""
local shoutUntil, shout, shoutSub, shoutRed = 0, "", "", true

-- Qué hay que hacer AHORA MISMO con las criaturas. Una sola cosa cada vez.
local function warning(): (string?, string?, boolean)
	if State.flying or State.indoors or State.eye.state ~= "asleep" or Book.full then
		return nil, nil, false
	end
	if os.clock() < shoutUntil then
		return shout, shoutSub, shoutRed
	end
	local goat = Drawings.all.Goat
	if goat and (goat.state == "warn" or goat.state == "listen") then
		local pulling = State.tug and State.tug.pulling
		return if pulling then "LET GO OF THE ROPE!" else '🔔 "' .. string.upper(caller) .. '... SUPPER!"',
			if pulling then "Don't answer the goat" else "Don't answer. Don't pull. It will go away",
			pulling == true
	end
	local stare = Drawings.stare()
	if stare >= 0.4 then
		return "LOOK AWAY!", "He's shy. Turn your camera", true
	end
	-- Solo cuando ya lo has pillado mirándolo: descubrirlo es cosa tuya.
	if Drawings.expose() >= 0.3 then
		return "KEEP LOOKING!", "That's not your friend. It's coming apart", false
	end
	return nil, nil, false
end

---------------------------------------------------------------- El final
local function ending(id: string)
	local info = Almanac.Endings[id]
	if not info then
		return
	end
	Book.full = true
	closeCard()
	local gui = new("ScreenGui", {
		Name = "Ending",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 60,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local shade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromHex("17120F"),
		BackgroundTransparency = 1,
		Active = true,
		Parent = gui,
	})
	Theme.tween(shade, 1.2, { BackgroundTransparency = 0 })
	local setEye: ((number) -> ())? = nil
	local leaf: Frame? = nil
	if id == "Door" then
		-- Una puerta torcida, a cera, y detrás la luz.
		local hole = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromScale(0.2, 0.44),
			Rotation = -3,
			BackgroundColor3 = Color3.fromHex("FFE9B0"),
			Parent = shade,
		}, { Theme.stroke(Theme.Red, 7), new("UIAspectRatioConstraint", { AspectRatio = 0.56 }) })
		local door = new("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromHex("2B211C"),
			Parent = hole,
		}, { Theme.stroke(Theme.Red, 4) })
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.82, 0.54),
			Size = UDim2.fromScale(0.13, 0.075),
			BackgroundColor3 = Theme.Red,
			Parent = door,
		}, { Theme.corner(20) })
		leaf = door
	elseif id == "Rose" then
		local view = Theme.creature("Rose", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromScale(0.5, 0.5),
			Parent = shade,
		}) :: any
		view.ImageTransparency = 1
		Theme.tween(view, 6, { ImageTransparency = 0 })
	else
		local eye, set = Theme.eye({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromScale(0.42, 0.42),
			Parent = shade,
		}, false, Color3.fromHex("A98B5F"))
		new("UIAspectRatioConstraint", { Parent = eye })
		setEye = set
	end
	Fx.play("Lullaby", if id == "Close" or id == "Open" then 0.9 else 1.08, 1)
	local label = text("", 34, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.fromScale(0.8, 0.2),
		TextWrapped = true,
		Parent = shade,
	}, 0)
	label.TextColor3 = PAPER
	task.spawn(function()
		task.wait(1.4)
		for i, message in info.lines do
			local seconds = typewrite(label, message, 26)
			local door = leaf
			if door and i == 3 then
				Fx.play("Creak", 0.9, 1)
				Theme.tween(door, 2.2, { Size = UDim2.fromScale(0.12, 1) })
			end
			local eye = setEye
			if eye then
				if id == "Close" and i == 2 then
					Fx.play("Stir", 0.8, 0.6)
					for step = 20, 0, -1 do
						eye(step / 20)
						task.wait(0.09)
					end
				elseif id == "Open" and i == 4 then
					for step = 20, 0, -1 do
						eye(0.35 + math.abs(step / 10 - 1) * 0.65)
						task.wait(0.04)
					end
				elseif id == "Close" and i == 4 then
					for _ = 1, 3 do
						Fx.play("Thunder", 1.6, 0.4)
						task.wait(0.35)
					end
				end
			end
			task.wait(seconds + 1.9)
		end
		label.Text = ""
		text('"' .. string.upper(info.title) .. '"', 46, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.66),
			Size = UDim2.fromScale(1, 0.12),
			TextColor3 = Theme.Yellow,
			Parent = shade,
		}, 0)
		text(
			if id == "Door"
				then "+15% cash forever. Tonight, look up: those are just stars"
				elseif
					id == "Rose"
				then "+15% cash forever. She'll be waiting in your yard, and she has things to write"
				else "+15% cash forever. The book starts again, and someone has been writing in it",
			22,
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.76),
				Size = UDim2.fromScale(0.9, 0.08),
				TextWrapped = true,
				TextColor3 = PAPER,
				Parent = shade,
			},
			0
		)
		Fx.play("Dawn")
		task.wait(5.5)
		Theme.tween(shade, 1, { BackgroundTransparency = 1 })
		task.wait(0.6)
		gui:Destroy()
		Book.full = false
	end)
end

---------------------------------------------------------------- La introducción
-- Cinco láminas. Se pasan solas o tocando; nadie tiene que leer nada para poder jugar.
local INTRO = {
	{ "EVERY NIGHT AT NINE, A STORM CROSSES THIS FARM.", "It steals everything it can carry. Steal it back.", "Cow" },
	{ "PULLING MAKES NOISE. NOISE WAKES THE EYE.", "When it opens, don't move.", "Eye" },
	{ "COLOR IS SAFE.", "Take what you catch home, where the lamps are lit.", "House" },
	{
		"YOU HAVE TWO CANDLES.",
		"Each time it takes you, one goes out. Keep one lit until 6 AM.",
		"Candles",
	},
	{
		"SIXTY YEARS AGO, EIGHT CHILDREN DREW SOMETHING IN THIS BOOK.",
		"Find the pages. Find out what they did.",
		"Page",
	},
}
function Book.intro()
	Book.full = true
	local gui = new("ScreenGui", {
		Name = "Intro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local page = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = PAPER,
		Parent = gui,
	})
	-- El marco doble de las portadas antiguas
	for i, inset in { 22, 32 } do
		new("Frame", {
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
			BackgroundTransparency = 1,
			Parent = page,
		}, { Theme.stroke(Theme.Ink, if i == 1 then 4 else 1.5) })
	end
	local art = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromScale(0.5, 0.46),
		BackgroundTransparency = 1,
		Parent = page,
	})
	local head = text("", 38, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.84, 0.16),
		TextWrapped = true,
		Parent = page,
	}, 0)
	local sub = text("", 27, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.83),
		Size = UDim2.fromScale(0.84, 0.1),
		TextWrapped = true,
		TextColor3 = Theme.Red,
		Parent = page,
	}, 0)
	local skipped, turn = false, false
	Theme.button("SKIP ▶", LEATHER, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -46, 1, -46),
		Size = UDim2.fromOffset(130, 46),
		ZIndex = 3,
		Parent = page,
	}, function()
		skipped = true
	end)
	page.Activated:Connect(function()
		turn = true
	end)
	Fx.play("Lullaby", 1, 0.8)
	task.spawn(function()
		for _, sheet in INTRO do
			if skipped then
				break
			end
			art:ClearAllChildren()
			local full = { Size = UDim2.fromScale(1, 1), Parent = art }
			local setEye: ((number) -> ())? = nil
			if sheet[3] == "Eye" then
				local eye, set = Theme.eye({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
					Parent = art,
				})
				new("UIAspectRatioConstraint", { Parent = eye })
				set(0)
				setEye = set
			elseif sheet[3] == "Page" then
				Theme.creature("Page", full)
			elseif sheet[3] == "House" then
				-- El círculo de luz es del color de los faroles.
				new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.96, 0.96),
					BackgroundColor3 = Color3.fromHex("F2B632"),
					Parent = art,
				}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIAspectRatioConstraint", {}) })
				Theme.portrait("Duck", nil, 1, full)
			elseif sheet[3] == "Candles" then
				text("🕯️🕯️", 170, { Size = UDim2.fromScale(1, 1), Parent = art }, 0)
			else
				Theme.portrait(sheet[3], nil, 1, full)
			end
			Fx.play("Page", 1, 0.6)
			sub.Text = ""
			local wait = typewrite(head, sheet[1], 46)
			turn = false
			local born = os.clock()
			while not skipped and not turn and os.clock() - born < wait + 2.3 do
				local age = os.clock() - born
				if age > wait * 0.8 and sub.Text == "" then
					sub.Text = sheet[2]
				end
				local set = setEye
				if set then
					set((age - 0.9) * 4)
				end
				task.wait()
			end
		end
		Net.toServer("introDone")
		Theme.tween(page, 0.5, { BackgroundTransparency = 1 })
		for _, child in page:GetDescendants() do
			if child:IsA("GuiObject") then
				child.Visible = false
			end
		end
		task.wait(0.5)
		gui:Destroy()
		Book.full = false
	end)
end

---------------------------------------------------------------- Arranque
function Book.start()
	root = Theme.canvas("Book", 9)
	radio = new("Frame", {
		Name = "Radio",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 118),
		Size = UDim2.fromOffset(680, 154),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.12,
		Visible = false,
		Parent = root,
	}, { Theme.corner(16), Theme.stroke(LEATHER, 4) })
	radioTitle = text("", 25, { Position = UDim2.fromOffset(0, 8), Parent = radio, TextColor3 = Theme.Yellow }, 0)
	radioLine = text("", 21, {
		Position = UDim2.fromOffset(24, 40),
		Size = UDim2.new(1, -48, 0, 80),
		TextWrapped = true,
		TextColor3 = PAPER,
		Parent = radio,
	}, 0)
	radioRule = text("", 19, {
		Position = UDim2.new(0, 0, 1, -32),
		Size = UDim2.new(1, 0, 0, 24),
		TextColor3 = Color3.fromHex("F0B7C0"),
		Parent = radio,
	}, 0)
	alarm = text("", 54, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 172),
		Size = UDim2.fromOffset(1100, 62),
		Visible = false,
		Parent = root,
	}, 5)
	alarmSub = text("", 25, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 230),
		Size = UDim2.fromOffset(1000, 32),
		Visible = false,
		Parent = root,
	}, 3)

	Net.on("meet", meet)
	Net.on("read", read)
	Net.on("postcard", postcard)
	State.on("sheet", sheet)
	Net.on("question", question)
	Net.on("ending", ending)
	Net.on("omen", function(id: string, haul: string, paper: string)
		State.omen, State.haul, State.paper = Almanac.OmenById[id], Nights.HaulById[haul], paper
		State.fire("omen")
		-- Quien llega a mitad de la noche también tiene que saber en qué se mete.
		if State.storm and World.phase().ef > 0 then
			task.delay(1.5, title)
		end
	end)
	-- La sorpresa de la una: el aviso, cinco segundos; la cuenta atrás se queda en el marcador.
	Net.on("hour", function(id: string, ends: number, stars: { any }?)
		local hour = Nights.HourById[id]
		State.hour = { hour = hour, ends = ends }
		State.fire("hour", id, ends, stars or {})
		shoutUntil, shoutRed = os.clock() + 5, not hour.gentle
		shout, shoutSub = hour.icon .. " " .. hour.title, hour.rule
		Fx.play(if hour.gentle then "Perfect" else "LightsOut")
	end)
	-- En las noches difíciles, de madrugada se despierta otro dibujo.
	Net.on("guest", function(id: string)
		local creature = Almanac.ById[id]
		shoutUntil, shoutRed = os.clock() + 5, true
		shout, shoutSub = creature.icon .. " ANOTHER DRAWING WAKES UP", creature.name .. ": " .. creature.rule
		Fx.play("Page")
	end)
	Net.on("goat", function(name: string)
		caller = name
		Fx.play("Goat")
	end)
	Net.on("hunted", function(id: string)
		shoutUntil, shoutRed = os.clock() + 2.6, true
		shout = "RUN TO A LIT YARD!"
		shoutSub = if id == "Goat" then "You answered. It's coming to get you" else "You stared too long"
		Fx.shake(1.2)
	end)
	Net.on("praise", function(words: string, cash: number)
		State.fire("praise", words, cash)
	end)
	Net.on("phone", function(message: string)
		Book.radio("☎️  SOMEBODY IS ON THE LINE", message, "...click.", 8)
	end)
	Net.on("powerCut", function()
		Fx.play("LightsOut")
		State.fire("hint", "🔌 The dark is moving. Find a yard with lights!")
	end)

	local last = ""
	RunService.PreRender:Connect(function(dt)
		if not State.storm then
			return
		end
		local phase = World.phase()
		if phase.name ~= last then
			if phase.name == "Calm" and last ~= "" then
				forecast()
			elseif phase.name == "EF1" and last ~= "" then
				title()
			end
			last = phase.name
		end
		if radio.Visible and os.clock() > radioUntil then
			radio.Visible = false
		end
		if showing and State.panel then
			-- Con un panel abierto, la ficha espera detrás sin gastar su tiempo.
			showing.Visible = false
			closeAt += dt
			shownAt += dt
		elseif showing and busy() then
			-- Interrumpida nada más salir: se queda para luego.
			if shown and os.clock() - shownAt < 2.5 then
				table.insert(queue, 1, shown)
			end
			closeCard()
		elseif showing then
			showing.Visible = true
			if os.clock() > closeAt then
				closeCard()
			end
		elseif #queue > 0 and not State.panel and not busy() and not radio.Visible and os.clock() > titleUntil then
			nextCard()
		end
		State.reading = showing ~= nil or radio.Visible or Book.asking or os.clock() < titleUntil
		local message, sub, urgent = warning()
		alarm.Visible, alarmSub.Visible = message ~= nil, sub ~= nil
		if titled then
			titled.Visible = message == nil -- lo urgente manda sobre el título
		end
		if message and sub then
			alarm.Text, alarmSub.Text = message, sub
			alarm.TextColor3 = if urgent then Theme.Red else Theme.White
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local pick = choose
		if processed or not pick then
			return
		end
		local index = table.find({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }, input.KeyCode)
		if index then
			pick(index)
		end
	end)
	-- La introducción, solo la primera vez en la vida.
	local asked = false
	State.on("profile", function(p)
		if not asked then
			asked = true
			if not p.intro then
				Book.intro()
			end
		end
	end)
end

return Book
