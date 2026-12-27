--!strict
-- Lo que se ve siempre: previsión, dinero, fuerza, botones y el botón gigante de gancho.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace") :: any
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Items = require(Shared.Items)
local Storms = require(Shared.Storms)
local Gear = require(Shared.Gear)
local Quests = require(Shared.Quests)
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local Format = require(Shared.Format)
local Horror = require(Shared.Horror)
local Net = require(Shared.Net)
local Theme = require(script.Parent.Theme)
local Client = script.Parent.Parent
local State = require(Client.State)
local World = require(Client.World)
local Hook = require(Client.Hook)
local Flight = require(Client.Flight)

local Hud = {}
local new, text = Theme.new, Theme.text

function Hud.questReady(): number
	local p = State.profile
	local ready = 0
	if not p then
		return 0
	end
	if p.daily.day ~= Quests.day(os.time()) then
		ready += 1
	end
	local gift = Quests.Gifts[p.gifts.claimed + 1]
	if gift and p.gifts.seconds >= gift.at * 60 then
		ready += 1
	end
	for i, quest in Quests.forDay(p.quests.day) do
		if p.quests.progress[i] >= quest.goal and not p.quests.claimed[i] then
			ready += 1
		end
	end
	return ready
end

-- Lo que había en el almanaque la última vez que lo abriste.
local seenPages: number? = nil
local function amount(p: any): number
	local count = Almanac.read(p.story)
	for _ in p.met do
		count += 1
	end
	return count
end
function Hud.unread(p: any): boolean
	local now = amount(p)
	seenPages = seenPages or now
	return now > (seenPages :: number) or Almanac.canEnd(p.story, "Close") or Almanac.canEnd(p.story, "Rose")
end

function Hud.start(openPanel: (string) -> ())
	local left: Frame
	local arrange: (() -> ())? = nil
	local screenHeight = 684
	local root = Theme.canvas("Hud", 1, function(_, height)
		screenHeight = height
		if arrange then
			arrange()
		end
	end)

	---------------------------------------------------------------- Previsión
	local forecast = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(430, 106),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		ClipsDescendants = true,
		Parent = root,
	}, { Theme.corner(18) })
	local stormName =
		text("", 26, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 30), Parent = forecast })
	local bar, setBar, barFill = Theme.bar(
		Theme.Blue,
		{ Position = UDim2.new(0, 16, 0, 38), Size = UDim2.new(1, -32, 0, 10), Parent = forecast }
	)
	local nextLabel = text("", 17, {
		Position = UDim2.fromOffset(0, 51),
		Size = UDim2.new(1, 0, 0, 22),
		TextColor3 = Color3.fromHex("E6D9B8"),
		Parent = forecast,
	}, 1.5)
	bar.Name = "PhaseBar"
	-- El ruido: lo hacéis entre todos, y lo paga cualquiera.
	local noiseIcon = text(
		"👁️",
		22,
		{ Position = UDim2.fromOffset(14, 74), Size = UDim2.fromOffset(30, 26), Parent = forecast },
		0
	)
	local noiseBar, setNoise, noiseFill = Theme.bar(
		Theme.Yellow,
		{ Position = UDim2.new(0, 50, 0, 79), Size = UDim2.new(1, -140, 0, 16), Parent = forecast }
	)
	local noiseText = text(
		"NOISE",
		17,
		{ Position = UDim2.new(1, -84, 0, 74), Size = UDim2.fromOffset(76, 26), Parent = forecast },
		1.5
	)

	---------------------------------------------------------------- Bordes de la pantalla
	-- Se cierran en negro de noche y en rojo cuando algo va a por ti.
	local edges: { Frame } = {}
	local edgeGui = new("ScreenGui", {
		Name = "Edges",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 0,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	for i, info in
		{
			{ UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 },
			{ UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 },
			{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.16), 90 },
			{ UDim2.fromScale(0, 0.84), UDim2.fromScale(1, 0.16), 270 },
		}
	do
		edges[i] = new("Frame", {
			Name = "Edge",
			Position = info[1],
			Size = info[2],
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			ZIndex = 0,
			Active = false,
			Parent = edgeGui,
		}, {
			new("UIGradient", {
				Rotation = info[3],
				Color = ColorSequence.new(Color3.new(1, 1, 1)),
				Transparency = NumberSequence.new(0, 1),
			}),
		})
	end

	---------------------------------------------------------------- El Ojo te mira
	local alarm = text("", 62, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(1000, 70),
		Visible = false,
		ZIndex = 6,
		Parent = root,
	}, 5)
	local alarmSub = text("", 27, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.47, 50),
		Size = UDim2.fromOffset(1000, 34),
		Visible = false,
		ZIndex = 6,
		Parent = root,
	}, 3)

	---------------------------------------------------------------- Lo que llevas, y soltarlo
	local drops: { any } = {}
	for i = 1, 2 do
		local frame = new("Frame", {
			Name = "Carry" .. i,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -28 - (i - 1) * 66),
			Size = UDim2.fromOffset(430, 58),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.2,
			Visible = false,
			Parent = root,
		}, { Theme.corner(16) })
		local name = text("", 24, {
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -150, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = frame,
		})
		Theme.button("DROP IT", Theme.Red, {
			Name = "Drop",
			Position = UDim2.new(1, -126, 0, 7),
			Size = UDim2.fromOffset(118, 44),
			TextSize = 21,
			Parent = frame,
		}, function()
			Net.toServer("drop", i)
		end)
		drops[i] = { frame = frame, name = name }
	end

	---------------------------------------------------------------- Recursos
	left = new("Frame", {
		Position = UDim2.fromOffset(14, 130),
		Size = UDim2.fromOffset(230, 400),
		BackgroundTransparency = 1,
		Parent = root,
	}, { Theme.list(4) })
	local cash = text("$0", 40, {
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("C9DE86"),
		LayoutOrder = 1,
		Parent = left,
	}, 3.5)
	local income = text("", 19, { TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = left })
	local power = text("", 28, {
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("F2C24A"),
		LayoutOrder = 3,
		Parent = left,
	}, 3)
	local streak = text("", 21, {
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("EBA85C"),
		LayoutOrder = 3,
		Parent = left,
	}, 2.5)
	-- La siguiente meta, siempre a la vista: nadie debería preguntarse "¿y ahora qué?"
	local goal = new("TextButton", {
		Name = "Goal",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromOffset(222, 38),
		BackgroundTransparency = 1,
		LayoutOrder = 4,
		Parent = left,
	})
	local goalText = text("", 16, {
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = goal,
	}, 2)
	local _, setGoal, goalFill =
		Theme.bar(Theme.Blue, { Position = UDim2.fromOffset(2, 23), Size = UDim2.new(1, -4, 0, 11), Parent = goal })
	local goalPanel = "Gear"
	goal.Activated:Connect(function()
		openPanel(goalPanel)
	end)
	local grid = new(
		"Frame",
		{ Size = UDim2.fromOffset(302, 158), BackgroundTransparency = 1, LayoutOrder = 5, Parent = left },
		{
			new("UIGridLayout", {
				CellSize = UDim2.fromOffset(68, 68),
				CellPadding = UDim2.fromOffset(9, 9),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			new("UIPadding", { PaddingTop = UDim.new(0, 6) }),
		}
	)
	local badges: { [string]: TextLabel } = {}
	for i, info: any in
		{
			{ "Almanac", "📜", "ALMANAC", Color3.fromHex("8A5F3A") },
			{ "Gear", "🛠️", "GEAR", Theme.Blue },
			{ "Yard", "🏡", "YARD", Theme.Green },
			{ "Album", "📖", "ALBUM", Theme.Purple },
			{ "Rewards", "🎁", "GIFTS", Theme.Pink },
			{ "Rank", "⭐", "RANK", Theme.Orange },
			{ "Shop", "🛒", "SHOP", Theme.Yellow },
		}
	do
		local button = Theme.button("", info[4], { Name = info[1], LayoutOrder = i, Parent = grid }, function()
			openPanel(info[1])
			if info[1] == "Almanac" and State.profile then
				seenPages = amount(State.profile)
				badges.Almanac.Visible = Hud.unread(State.profile)
			end
		end)
		text(info[2], 30, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 3), Parent = button }, 0)
		text(info[3], 15, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -21), Parent = button }, 2)
		local badge = text("!", 18, {
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.Red,
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.new(1, -14, 0, -8),
			Visible = false,
			ZIndex = 5,
			Parent = button,
		}, 1.5)
		Theme.corner(12).Parent = badge
		badges[info[1]] = badge
	end

	---------------------------------------------------------------- Invitar
	local invite = Theme.button("", Theme.Green, { Name = "Invite", LayoutOrder = 8, Parent = grid }, function()
		pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer)
		end)
	end)
	text("👥", 26, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 1), Parent = invite }, 0)
	text("+10%", 14, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -35), Parent = invite }, 2)
	text("INVITE", 15, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -21), Parent = invite }, 2)

	arrange = function()
		-- En el móvil la columna sube y se acorta: abajo a la izquierda va el pulgar que mueve al personaje.
		local phone = screenHeight < 600
		left.Position = UDim2.fromOffset(14, if phone then 0 else math.max(2, (screenHeight - 400) * 0.4))
	end
	arrange()

	---------------------------------------------------------------- Botón de gancho
	local hook = new("TextButton", {
		Name = "HookButton",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Theme.Orange,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -26, 1, -150),
		Size = UDim2.fromOffset(138, 138),
		Parent = root,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), Theme.stroke(Theme.Ink, 5) })
	local hookIcon =
		text("🎣", 54, { Size = UDim2.new(1, 0, 0, 66), Position = UDim2.fromOffset(0, 14), Parent = hook }, 0)
	local hookText =
		text("HOOK", 26, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -52), Parent = hook }, 3)
	local hookScale = new("UIScale", { Parent = hook })
	local keyHint =
		text("", 15, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, 6), Parent = hook }, 1.5)
	hook.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			hookScale.Scale = 0.9
			Hook.press(nil)
		end
	end)
	hook.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			hookScale.Scale = 1
			Hook.release()
		end
	end)
	local letGo = Theme.button("✖", Theme.Red, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -170, 1, -152),
		Size = UDim2.fromOffset(52, 52),
		Visible = false,
		Parent = root,
	}, Hook.letGo)

	---------------------------------------------------------------- Tirón
	local tugFrame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(470, 108),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = root,
	}, { Theme.corner(20) })
	local tugTitle =
		text("", 24, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 28), Parent = tugFrame })
	local _, setProgress = Theme.bar(
		Theme.Green,
		{ Position = UDim2.new(0, 18, 0, 40), Size = UDim2.new(1, -36, 0, 22), Parent = tugFrame }
	)
	local heat, setHeat, heatFill = Theme.bar(
		Theme.Yellow,
		{ Position = UDim2.new(0, 18, 0, 72), Size = UDim2.new(1, -36, 0, 22), Parent = tugFrame }
	)
	-- La zona PERFECTA está dibujada: es toda la explicación que hace falta.
	new("Frame", {
		BackgroundColor3 = Color3.fromHex("F0B7C0"),
		BackgroundTransparency = 0.45,
		Position = UDim2.fromScale(0.7, 0),
		Size = UDim2.fromScale(0.3, 1),
		ZIndex = 3,
		Parent = heat,
	}, { Theme.corner(10) })
	text(
		"PERFECT",
		14,
		{ Position = UDim2.fromScale(0.7, 0), Size = UDim2.fromScale(0.3, 1), ZIndex = 4, Parent = heat },
		1.5
	)
	local prompt = text("", 40, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -214),
		Size = UDim2.fromOffset(700, 48),
		Visible = false,
		Parent = root,
	}, 4)

	---------------------------------------------------------------- Ficha del objetivo
	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.fromOffset(330, 74),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = root,
	}, { Theme.corner(18) })
	local cardName = text("", 25, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 30), Parent = card })
	local cardInfo =
		text("", 18, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 24), Parent = card }, 2)

	---------------------------------------------------------------- THE BIG ONE
	local big = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(520, 62),
		BackgroundColor3 = Color3.fromHex("5A120E"),
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = root,
	}, { Theme.corner(16), Theme.stroke(Theme.Red, 4) })
	local bigText = text("", 22, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 28), Parent = big })
	local _, setBig =
		Theme.bar(Theme.Yellow, { Position = UDim2.new(0, 14, 0, 36), Size = UDim2.new(1, -28, 0, 16), Parent = big })

	---------------------------------------------------------------- Actualización
	local shownCash, shownPower = 0, 0
	State.on("profile", function(p)
		-- Hay algo que leer: una página sin abrir, una criatura nueva o el final.
		badges.Almanac.Visible = Hud.unread(p)
		badges.Gear.Visible = false
		local nextGear, nextTrainer = Gear.Launchers[p.launcher + 1], Gear.Trainers[p.trainer + 1]
		if
			(nextGear and p.cash >= nextGear.cost)
			or (nextTrainer and p.cash >= nextTrainer.cost)
			or (p.slots < Config.MaxSlots and p.cash >= Gear.slotCost(p.slots, Config.StartSlots))
		then
			badges.Gear.Visible = true
		end
		local ranking = p.launcher >= Gear.rankLauncher(p.rank)
		local cost = if ranking then p.rankCost elseif nextGear then nextGear.cost else p.rankCost
		goalPanel = if ranking then "Rank" else "Gear"
		goalText.Text = (
			if ranking or not nextGear then "⭐ Storm Rank " .. (p.rank + 1) else "🎯 " .. nextGear.name
		)
			.. ": "
			.. Format.cash(cost)
		setGoal(p.cash / cost)
		goalFill.BackgroundColor3 = if p.cash >= cost then Theme.Green else Theme.Blue
		badges.Rank.Visible = p.launcher >= Gear.rankLauncher(p.rank) and p.cash >= p.rankCost
		income.Text = "+" .. Format.cash(p.income) .. "/s"
		streak.Text = (if p.candles > 0 then string.rep("🕯️", p.candles) else "💨")
			.. (if p.streak > 0
				then string.format(
					"  %d NIGHT%s  +%d%%",
					p.streak,
					if p.streak == 1 then "" else "S",
					math.floor((Horror.streakMult(p.streak) - 1) * 100 + 0.5)
				)
				else "  NO STREAK")
			.. "   ☠️ "
			.. p.danger
	end)
	State.on("tugStart", function(tug)
		local rec = tug.rec
		tugFrame.Visible = true
		letGo.Visible = true
		Theme.pop(tugFrame, 0.8)
		tugTitle.Text = if rec.boss then "THE HOLLOW" else Items.nameOf(rec)
		tugTitle.TextColor3 = World.rarityColor(rec.k)
	end)
	State.on("tugStop", function()
		tugFrame.Visible = false
		letGo.Visible = false
	end)

	local blinkAt = -10
	Net.on("blink", function()
		blinkAt = os.clock()
	end)
	local questClock = 0
	RunService.PreRender:Connect(function(dt)
		local storm, p = State.storm, State.profile
		if not storm or not p then
			return
		end
		-- Contadores que corren en vez de saltar
		shownCash += (p.cash - shownCash) * math.min(1, dt * 9)
		if math.abs(shownCash - p.cash) < 1 then
			shownCash = p.cash
		end
		shownPower += (p.power - shownPower) * math.min(1, dt * 9)
		cash.Text = Format.cash(shownCash)
		power.Text = "💪 " .. Format.short(math.floor(shownPower + 0.05)) .. " POWER"

		local phase, remaining, t = World.phase()
		local def = Storms.Types[storm.type]
		if phase.ef > 0 then
			stormName.Text = string.format(
				"%s %s   •   %s",
				def.icon,
				Horror.clock(t),
				string.upper(if State.omen then State.omen.name else def.name)
			)
		elseif phase.name == "Rain" then
			stormName.Text = "🌅 DAWN! GRAB EVERYTHING!"
		else
			stormName.Text = "🌇 NIGHT IS COMING..."
		end
		-- De día no hay nada que despertar
		forecast.Size = UDim2.fromOffset(430, if phase.ef > 0 then 106 else 78)
		noiseIcon.Visible, noiseBar.Visible, noiseText.Visible = phase.ef > 0, phase.ef > 0, phase.ef > 0
		setNoise(if State.eye.state == "asleep" then State.eye.noise else 1)
		local loud = State.eye.noise
		noiseFill.BackgroundColor3 = if State.eye.state ~= "asleep" or loud > 0.8
			then Theme.Red
			else Theme.Yellow:Lerp(Theme.Orange, loud)
		noiseIcon.Rotation = if loud > 0.7 and phase.ef > 0 then math.sin(os.clock() * 24) * 9 else 0
		noiseText.Text = if State.eye.state == "open"
			then "AWAKE"
			elseif State.eye.state == "stirring" then "WAKING"
			else "NOISE"
		setBar(t / Storms.CycleLength)
		barFill.BackgroundColor3 = def.funnel2
		local first = Storms.Types[storm.upcoming[1]]
		local upcoming = first.icon .. " " .. first.name .. " in " .. Format.time(Storms.CycleLength - t)
		if phase.ef == 0 and State.omen and phase.name ~= "Rain" then
			upcoming = "Tonight: " .. State.omen.icon .. " " .. State.omen.name
		end
		if phase.ef == 5 then
			upcoming = "Dawn in " .. Format.time(remaining)
		elseif phase.ef > 0 then
			upcoming = string.format("Storm grows in %s", Format.time(remaining))
		end
		local special = State.hour
		if special and (phase.ef == 0 or World.now() >= special.ends) then
			State.hour, special = nil, nil
		end
		if special then
			upcoming = string.format(
				"%s %s   •   %ds",
				special.hour.icon,
				special.hour.title,
				math.ceil(special.ends - World.now())
			)
		end
		-- De noche, lo que falta para que cuente; de día, cuánto queda para la noche del Vacío.
		if phase.ef > 0 then
			local quota = Horror.quota(p.danger)
			nextLabel.Text = (
				if p.nightPulls >= quota
					then "✅ Stay alive until 6 AM"
					else `🎣 Pull {p.nightPulls}/{quota} before 6 AM`
			)
				.. "   •   "
				.. upcoming
		elseif storm.type == "Galaxy" or Storms.secondsToGalaxy(World.now()) <= 0 then
			nextLabel.Text = upcoming
		else
			nextLabel.Text = upcoming .. "   •   🌌 Void in " .. Format.time(Storms.secondsToGalaxy(World.now()))
		end

		questClock += dt
		if questClock > 1 then
			questClock = 0
			badges.Rewards.Visible = Hud.questReady() > 0
		end

		-- Lo que llevas encima
		local character = Players.LocalPlayer.Character
		local index = 0
		for _, child in if character then character:GetChildren() else {} do
			if child.Name == "Carried" and index < 2 then
				index += 1
				local label = child:FindFirstChildWhichIsA("TextLabel", true)
				drops[index].frame.Visible = not State.tug and not State.flying and not State.bed
				drops[index].name.Text = if label then string.split(label.Text, "\n")[1] else ""
			end
		end
		for i = index + 1, 2 do
			drops[i].frame.Visible = false
		end

		-- El Ojo
		local eye = State.eye
		local mine = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local sheltered = false
		if mine then
			for i = 1, Config.MaxPlayers do
				if Layout.inYard(i, mine.Position) then
					local yard = Workspace.Map.Yards:FindFirstChild("Yard" .. i)
					sheltered = not (yard and yard:GetAttribute("Dark"))
				end
			end
		end
		local watched = eye.state ~= "asleep" and phase.ef > 0 and not State.flying and not State.indoors
		alarm.Visible = watched
		alarmSub.Visible = watched
		if watched then
			if eye.state == "stirring" then
				local blink = os.clock() - blinkAt < Horror.Blink + 0.5
				alarm.Text = if blink then "👁️ IT ONLY BLINKED!" else "👁️ IT'S WAKING UP..."
				alarm.TextColor3 = Theme.Yellow
				-- Si jugáis varios, se sabe quién ha sido.
				local who = if #Players:GetPlayers() > 1 then Players:GetPlayerByUserId(eye.culprit) else nil
				local blame = if blink
					then "DON'T MOVE YET!   "
					elseif not who then ""
					elseif who == Players.LocalPlayer then "🔊 That was YOU!   "
					else "🔊 " .. who.DisplayName .. " woke it up!   "
				alarmSub.Text = blame
					.. (
						if sheltered
							then "You're safe in the light"
							else string.format("STOP IN %.1f", math.max(0, eye.ends - World.now()))
					)
			elseif sheltered then
				alarm.Text = "DON'T GO OUTSIDE"
				alarm.TextColor3 = Theme.White
				alarmSub.Text = "The lights keep you safe here"
			else
				local speed = if mine then (mine.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude else 0
				local pulling = State.tug and State.tug.pulling
				local bad = speed > 2 or pulling
				alarm.Text = if bad then (if pulling then "LET GO!!!" else "STOP!!!") else "DON'T MOVE"
				alarm.TextColor3 = if bad then Theme.Red else Theme.White
				alarmSub.Text = "It only sees things that move"
			end
		end
		local menace = math.max(State.danger, if watched and not sheltered then 0.7 else 0)
		local night = if phase.ef > 0 then 0.45 else 0
		for _, edge in edges do
			edge.BackgroundColor3 = Color3.new(0, 0, 0.02):Lerp(Color3.fromHex("A8140F"), menace)
			edge.BackgroundTransparency += ((1 - math.max(night, menace * (0.75 + math.sin(os.clock() * 7) * 0.1))) - edge.BackgroundTransparency) * math.min(
				1,
				dt * 5
			)
		end

		-- Botón y avisos según el momento
		local tug, target = State.tug, State.target
		hook.Visible = not State.indoors
		local input = UserInputService.PreferredInput
		keyHint.Text = if input == Enum.PreferredInput.KeyboardAndMouse
			then "CLICK / E"
			elseif input == Enum.PreferredInput.Gamepad then "R2"
			else ""
		prompt.Visible = false
		card.Visible = false
		if State.flying then
			local candidate = Flight.candidate
			hookIcon.Text = "✋"
			hookText.Text = "GRAB"
			hook.BackgroundColor3 = if candidate then Theme.Green else Theme.Grey
			if candidate then
				prompt.Visible = true
				prompt.Text = "GRAB " .. string.upper(Items.nameOf(candidate.rec)) .. "!"
				prompt.TextColor3 = Theme.White
			end
		elseif tug then
			hookIcon.Text = "💪"
			hookText.Text = "PULL"
			local danger = tug.tension >= 0.7
			hook.BackgroundColor3 = if danger and tug.pulling then Theme.Red else Theme.Green
			setProgress(tug.progress)
			setHeat(tug.tension)
			heatFill.BackgroundColor3 = Theme.Yellow:Lerp(Theme.Red, tug.tension)
			prompt.Visible = true
			if tug.pulling and tug.ratio < (if tug.boss then 0.5 else 0.3) then
				prompt.Text = if tug.boss then "GET MORE PLAYERS PULLING!" else "TOO HEAVY! LET GO!!"
				prompt.TextColor3 = Theme.Red
			elseif danger and tug.pulling then
				prompt.Text = if tug.tension >= 1 then "LET GO NOW!!!" else "RELEASE!"
				prompt.TextColor3 = Color3.fromHex("F0B7C0")
			elseif not tug.pulling then
				prompt.Text = if tug.tension > 0.35 then "WAIT..." else "HOLD TO PULL!"
				prompt.TextColor3 = Theme.White
			elseif tug.gust == 2 then
				prompt.Text = "💨 GUST!"
				prompt.TextColor3 = Theme.Yellow
			else
				prompt.Visible = false
			end
			local shiver = if danger and tug.pulling then math.sin(os.clock() * 50) * 4 else 0
			tugFrame.Position = UDim2.new(0.5, shiver, 1, -96)
		else
			hookIcon.Text = "🎣"
			hookText.Text = "HOOK"
			hook.BackgroundColor3 = if target then Theme.Orange else Theme.Grey
			if target then
				local rec = target.rec
				local level = Hook.difficulty(rec.weight)
				card.Visible = true
				cardName.Text = if rec.boss then "💀 THE HOLLOW 💀" else Items.nameOf(rec)
				cardName.TextColor3 = World.rarityColor(rec.k)
				if rec.boss then
					cardInfo.Text = "Everyone pull together!"
				else
					local label = if level == "easy"
						then "🟢 EASY"
						elseif level == "good" then "🟡 GOOD FIGHT"
						elseif level == "hard" then "🟠 HARD"
						else "🔴 IT WILL PULL YOU IN!"
					cardInfo.Text = string.format("%s   💪 %s", label, Format.short(rec.weight))
				end
			end
		end

		local bigInfo = State.bigOne
		if bigInfo then
			local entity = World.entities[bigInfo.id]
			big.Visible = true
			bigText.Text =
				string.format("💀 PULL TOGETHER OR IT TAKES YOU ALL  %s", Format.time(bigInfo.ends - World.now()))
			setBig(if entity and entity.rec.tug then entity.rec.tug.progress else 0)
		else
			big.Visible = false
		end
	end)
end

return Hud
