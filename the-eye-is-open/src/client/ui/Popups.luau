--!strict
-- Avisos: mensajes, anuncios del servidor, capturas, bienvenida, parcela llena.
local CaptureService = game:GetService("CaptureService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Items = require(Shared.Items)
local Economy = require(Shared.Economy)
local Gear = require(Shared.Gear)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Theme = require(script.Parent.Theme)
local Client = script.Parent.Parent
local State = require(Client.State)
local World = require(Client.World)
local Fx = require(Client.Fx)
local Vfx = require(Client.Vfx)

local Popups = {}
local new, text = Theme.new, Theme.text

local STYLE = {
	info = Theme.White,
	good = Color3.fromHex("C9DE86"),
	bad = Color3.fromHex("F08A78"),
	cash = Color3.fromHex("C9DE86"),
	gold = Color3.fromHex("F2C24A"),
	rare = Color3.fromHex("F0B7C0"),
} :: { [string]: Color3 }

-- Siempre se explica por qué ha pasado: un susto que no se entiende solo enfada.
local TAKEN = { yank = "IT PULLED YOU IN", sucked = "TOO CLOSE TO THE STORM" } :: { [string]: string }
local TAKEN_TIP = {
	yank = "That was way too heavy. Get more POWER first",
	sucked = "Stay out of the red circle under the storm",
} :: { [string]: string }
for reason, id in Almanac.Alias do
	TAKEN[reason], TAKEN_TIP[reason] = Almanac.ById[id].taken, Almanac.ById[id].tip
end

local root: Frame
local toastList: Frame
local announceList: Frame
local order = 0

function Popups.toast(message: string, style: string?)
	order += 1
	local label = text(
		message,
		24,
		{ LayoutOrder = order, TextColor3 = STYLE[style or "info"], Size = UDim2.new(1, 0, 0, 30), Parent = toastList },
		3
	)
	Theme.pop(label, 0.5)
	-- Máximo 4 a la vez; 2 en pantallas bajas, para no pisar los avisos de arriba
	local most = if root.AbsoluteSize.Y / Theme.scale < 640 then 2 else 4
	local labels = {}
	for _, child in toastList:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	if #labels > most then
		table.sort(labels, function(a: any, b: any)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
	Debris:AddItem(label, 2.8)
end

function Popups.announce(message: string, style: string?)
	order += 1
	local label = text(message, 26, {
		LayoutOrder = order,
		TextColor3 = STYLE[style or "info"],
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Theme.Ink,
		Parent = announceList,
	}, 2.5)
	Theme.corner(12).Parent = label
	Theme.pop(label, 0.6)
	Debris:AddItem(label, 4.5)
end

---------------------------------------------------------------- Captura
local celebration: Frame? = nil
function Popups.caught(info: any)
	local def = Items.ById[info.k]
	local rank = Items.RarityRank[def.rarity]
	local special = info.isNew or rank >= 5 or info.s == 3
	local color = Items.RarityColor[def.rarity]
	if celebration then
		celebration:Destroy()
	end
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, if root.AbsoluteSize.Y / Theme.scale < 640 then 56 else 34),
		Size = if special then UDim2.fromOffset(300, 250) else UDim2.fromOffset(210, 176),
		BackgroundTransparency = 1,
		Parent = root,
	})
	celebration = frame
	local width = frame.Size.X.Offset
	-- Rayos de sol detrás
	if special then
		for i = 1, 6 do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.42),
				Size = UDim2.fromOffset(28, 280),
				Rotation = i * 30,
				BackgroundColor3 = color,
				BackgroundTransparency = 0.55,
				ZIndex = 0,
				Parent = frame,
			}, { Theme.corner(15) })
		end
	end
	Theme.portrait(info.k, info.v, info.s, {
		Size = UDim2.fromOffset(width - 60, frame.Size.Y.Offset - 92),
		Position = UDim2.fromOffset(30, 0),
		ZIndex = 2,
		Parent = frame,
	})
	text(Items.nameOf(info), if special then 34 else 26, {
		Position = UDim2.new(0, -100, 1, -92),
		Size = UDim2.new(1, 200, 0, 38),
		TextColor3 = color,
		ZIndex = 3,
		Parent = frame,
	}, 4)
	local detail = string.upper(def.rarity)
		.. (if info.income > 0 then "   " .. Format.cash(info.income) .. "/s" else "")
	text(
		detail,
		21,
		{ Position = UDim2.new(0, -60, 1, -54), Size = UDim2.new(1, 120, 0, 26), ZIndex = 3, Parent = frame },
		3
	)
	if info.isNew then
		text(
			"✨ NEW! ✨",
			26,
			{ Position = UDim2.new(0, 0, 0, -26), TextColor3 = Theme.Yellow, ZIndex = 3, Parent = frame },
			3
		)
	end
	Theme.pop(frame, 0.3)
	Fx.play(if rank >= 5 or info.s == 3 then "RareCatch" else "Catch", 0.9 + rank * 0.06)
	Fx.shake(0.4 + rank * 0.2)
	if rank >= 5 or info.s == 3 or info.v == "Cosmic" then
		Theme.button("📸 SHARE", Theme.Purple, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -20),
			Size = UDim2.fromOffset(150, 40),
			ZIndex = 4,
			Parent = frame,
		}, function()
			pcall(function()
				CaptureService:CaptureScreenshot(function(contentId: any)
					pcall(function()
						CaptureService:PromptShareCapture(
							Content.fromUri(tostring(contentId)),
							"share",
							function() end,
							function() end
						)
					end)
				end)
			end)
		end)
	end
	-- Mientras dura, los mensajes bajan para no taparla.
	toastList.Position = UDim2.new(0.5, 0, 1, -64)
	local life = if special then 3.6 else 2
	task.delay(life, function()
		frame:Destroy()
		if celebration == frame then
			celebration = nil
			toastList.Position = UDim2.new(0.5, 0, 1, -270)
		end
	end)
end

---------------------------------------------------------------- Ventanas pequeñas
local function dialog(height: number, title: string, color: Color3): Frame
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(500, height),
		BackgroundColor3 = Theme.Panel,
		Active = true,
		ZIndex = 10,
		Parent = root,
	}, { Theme.corner(22), Theme.stroke(Theme.Ink, 5) })
	text(title, 32, {
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 40),
		TextColor3 = color,
		ZIndex = 11,
		Parent = frame,
	}, 4)
	Theme.pop(frame, 0.6)
	return frame
end

local function offline(earned: number, away: number)
	local frame = dialog(240, "WELCOME BACK!", Theme.Yellow)
	text(
		string.format("Your things kept working for %s", Format.time(away)),
		20,
		{ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 28), ZIndex = 11, Parent = frame },
		0
	)
	text("+" .. Format.cash(earned), 46, {
		Position = UDim2.fromOffset(0, 92),
		Size = UDim2.new(1, 0, 0, 56),
		TextColor3 = Color3.fromHex("C9DE86"),
		ZIndex = 11,
		Parent = frame,
	}, 4)
	Theme.button("IT'S IN MY CASH JAR!", Theme.Green, {
		Position = UDim2.new(0, 60, 1, -74),
		Size = UDim2.new(1, -120, 0, 54),
		ZIndex = 11,
		TextSize = 24,
		Parent = frame,
	}, function()
		frame:Destroy()
	end)
end

local fullDialog: Frame? = nil
local function yardFull(info: any)
	if fullDialog then
		fullDialog:Destroy()
		fullDialog = nil
	end
	local p = State.profile
	if not info or not p then
		return
	end
	local lifted = {}
	for _, uid in p.lifted do
		lifted[uid] = true
	end
	local worst: any = nil
	for _, item in p.items do
		if not lifted[item.uid] and (not worst or Economy.itemIncome(item) < Economy.itemIncome(worst)) then
			worst = item
		end
	end
	local frame = dialog(300, "YOUR YARD IS FULL!", Theme.Orange)
	fullDialog = frame
	Theme.portrait(
		info.k,
		info.v,
		info.s,
		{ Position = UDim2.fromOffset(30, 58), Size = UDim2.fromOffset(130, 110), ZIndex = 11, Parent = frame }
	)
	text(
		Items.displayName(info.k, info.v, info.s) .. "\n" .. Format.cash(Economy.itemIncome(info) * p.mult) .. "/s",
		24,
		{
			Position = UDim2.fromOffset(170, 66),
			Size = UDim2.new(1, -190, 0, 90),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			ZIndex = 11,
			Parent = frame,
		},
		0
	)
	if worst then
		Theme.button(
			string.format(
				"SWAP WITH %s (%s/s)",
				string.upper(Items.displayName(worst.k, worst.v, worst.s)),
				Format.cash(Economy.itemIncome(worst) * p.mult)
			),
			Theme.Green,
			{
				Position = UDim2.new(0, 24, 1, -122),
				Size = UDim2.new(1, -48, 0, 46),
				ZIndex = 11,
				TextSize = 18,
				Parent = frame,
			},
			function()
				Net.toServer("full", "swap", worst.uid)
				frame:Destroy()
			end
		)
	end
	Theme.button("SELL THE NEW ONE FOR " .. Format.cash(info.value), Theme.Red, {
		Position = UDim2.new(0, 24, 1, -64),
		Size = UDim2.new(1, -48, 0, 46),
		ZIndex = 11,
		TextSize = 18,
		Parent = frame,
	}, function()
		Net.toServer("full", "sell")
		frame:Destroy()
	end)
end

-- Los números saltan a los lados para no tapar lo que pasa en el centro.
local function floating(message: string, color: Color3, size: number)
	local label = text(message, size, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(if math.random() < 0.5 then 0.3 else 0.7, 0.55),
		Size = UDim2.fromOffset(500, size + 8),
		TextColor3 = color,
		Parent = root,
	}, 4)
	label.Rotation = (math.random() - 0.5) * 14
	Theme.pop(label, 0.4)
	Theme.tween(label, 1.1, { Position = label.Position - UDim2.fromScale(0, 0.16) })
	Debris:AddItem(label, 1.1)
end

-- Un festejo a los pies del jugador, en el mundo.
local function cheer(size: number, color: Color3)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		Vfx.cheer(root.Position, size, color)
		Vfx.at("Ring", root.Position - Vector3.new(0, 2.6, 0), 1, { scale = size, color = color })
		Vfx.at("Scrap", root.Position, math.ceil(size * 8), { color = color, to = Vfx.Paper })
	end
end

---------------------------------------------------------------- El periódico de la mañana
-- Entra girando, como en las películas viejas. Arriba, lo tuyo; debajo, lo que se cuenta de los demás.
local function paper(info: any)
	local survived = info.result == "survived"
	local sheet = Color3.fromHex("EFE4C8")
	local faded = Color3.fromHex("6E5F4C")
	local frame = new("TextButton", {
		Name = "Paper",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 392),
		BackgroundColor3 = sheet,
		Rotation = -2,
		Parent = root,
	}, { Theme.stroke(Theme.Ink, 4) })
	local function print_(message: string, size: number, x: number, y: number, w: number, h: number, color: Color3?)
		return text(message, size, {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			TextColor3 = color or Theme.Ink,
			TextWrapped = true,
			Parent = frame,
		}, 0)
	end
	local function rule(y: number, thick: number)
		new("Frame", {
			Position = UDim2.fromOffset(18, y),
			Size = UDim2.fromOffset(604, thick),
			BackgroundColor3 = Theme.Ink,
			Parent = frame,
		})
	end
	local p = State.profile
	print_("The Morning Almanac", 38, 18, 8, 604, 44)
	rule(54, 3)
	print_(
		string.format("6 AM EDITION   •   NIGHT %d   •   PRICE: ONE DUCK", if p then p.stats.seen else 1),
		14,
		18,
		59,
		604,
		18,
		faded
	)
	rule(80, 1)
	print_(
		if survived
			then "YOU SURVIVED THE NIGHT"
			elseif info.result == "taken" then "THE NIGHT GOT YOU"
			else "IT'S MORNING",
		44,
		18,
		84,
		604,
		54,
		if info.result == "taken" then Theme.Red else nil
	)
	print_(
		if survived
			then string.format(
				"+%s   •   🔥 %d-night streak: +%d%% cash",
				Format.cash(info.cash),
				info.streak,
				math.min(100, info.streak * 10)
			)
			elseif info.result == "taken" then string.format(
				"☠️ DANGER %d is waiting for you again tomorrow",
				info.danger
			)
			elseif info.result == "hid" then string.format(
				"You pulled %d of %d. Hiding doesn't count",
				info.pulls,
				info.quota
			)
			else "Next full night counts for your streak",
		21,
		18,
		138,
		604,
		28,
		if survived then Color3.fromHex("5E7F42") else nil
	)
	rule(172, 1)
	-- Tres columnas, cada una con su titular
	for i, line in info.paper or {} do
		local x = 18 + (i - 1) * 206
		print_(line, if #line > 48 then 20 else 24, x, 180, 190, 128)
		if i > 1 then
			new("Frame", {
				Position = UDim2.fromOffset(x - 9, 182),
				Size = UDim2.fromOffset(1, 124),
				BackgroundColor3 = Theme.Ink,
				Parent = frame,
			})
		end
	end
	rule(316, 3)
	-- Al pie, lo que viene. Si la tormenta ha aprendido algo, se avisa aquí, pero no qué.
	local learned = info.learned == true
	print_(
		string.format("TONIGHT: ☠️ DANGER %d", info.danger)
			.. (if learned then "   •   IT HAS LEARNED SOMETHING NEW" else ""),
		22,
		18,
		322,
		604,
		32,
		if learned then Theme.Red else nil
	)
	print_("Tap to fold", 13, 18, 358, 604, 20, faded)
	local open = true
	local function fold()
		if open then
			open = false
			Theme.tween(frame, 0.35, { Position = UDim2.new(0.5, 0, 1.4, 0), Rotation = 24 })
			Debris:AddItem(frame, 0.5)
		end
	end
	frame.Activated:Connect(fold)
	task.delay(6, fold) -- el amanecer es corto y está lloviendo de todo
	-- La entrada: tres vueltas desde lejos y un golpe contra la pantalla
	local scale = new("UIScale", { Scale = 0.05, Parent = frame })
	frame.Rotation = -1082
	Theme.tween(scale, 0.7, { Scale = 1 })
	Theme.tween(frame, 0.7, { Rotation = -2 })
	task.delay(0.68, function()
		Fx.play("Page", 0.7)
		Fx.shake(0.15)
	end)
end

function Popups.start()
	root = Theme.canvas("Popups", 8)
	toastList = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -270),
		Size = UDim2.fromOffset(700, 130),
		BackgroundTransparency = 1,
		Parent = root,
	}, { Theme.list(2, false, Enum.HorizontalAlignment.Center) })
	toastList:FindFirstChildOfClass("UIListLayout").VerticalAlignment = Enum.VerticalAlignment.Bottom
	announceList = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 214),
		Size = UDim2.fromOffset(620, 130),
		BackgroundTransparency = 1,
		Parent = root,
	}, { Theme.list(5, false, Enum.HorizontalAlignment.Center) })

	Net.on("toast", Popups.toast)
	Net.on("announce", Popups.announce)
	Net.on("caught", Popups.caught)
	Net.on("offline", offline)
	Net.on("yardFull", yardFull)
	Net.on("collected", function(amount: number)
		floating("+" .. Format.cash(amount), Color3.fromHex("C9DE86"), 44)
		Fx.play("Cash")
	end)
	Net.on("placed", function(info: any)
		floating("+" .. Format.cash(info.income) .. "/s", Color3.fromHex("C9DE86"), 34)
		Fx.play("Cash", 1.2)
	end)
	Net.on("power", function(gain: number)
		floating("+" .. Format.short(gain) .. " 💪", Theme.Yellow, 32)
	end)
	Net.on("fused", function(info: any)
		Popups.caught({ k = info.k, v = info.v, s = info.s, isNew = false, income = 0 })
		Popups.toast("FUSED!", "rare")
	end)
	Net.on("upgraded", function(kind: string, level: number)
		Fx.play("Upgrade")
		Fx.shake(0.5)
		cheer(1.6, Theme.Yellow)
		if kind == "launcher" then
			Popups.announce("🎣 " .. Gear.Launchers[level].name .. "! Now you can reach what's higher up...", "gold")
		elseif kind == "rank" then
			Popups.announce("⭐ STORM RANK " .. level .. "! +50% cash forever!", "gold")
		else
			floating("UPGRADED!", Theme.Yellow, 40)
		end
	end)
	Net.on("rescued", function(info: any)
		Popups.caught({ k = info.k, v = info.v, s = info.s, isNew = false, income = 0 })
		floating("RESCUED! ⭐ +25% CASH", Theme.Yellow, 40)
	end)
	Net.on("siren", function(userId: number, name: string)
		if userId == Players.LocalPlayer.UserId then
			Popups.announce("🚨 IT'S COMING TO YOUR YARD! It wants something back. Rescue it for a ⭐!", "gold")
		else
			Popups.announce("🚨 It's at " .. name .. "'s yard. Go help!", "bad")
		end
		Fx.play("Thunder", 1.4)
	end)
	Net.on("bigone", function(id: number, ends: number)
		State.bigOne = { id = id, ends = ends }
		floating("IT'S HERE", Theme.Red, 64)
		Fx.play("Thunder", 0.7)
		Fx.shake(2)
		task.delay(math.max(0, ends - World.now()) + 0.5, function()
			if State.bigOne and State.bigOne.id == id then
				State.bigOne = nil
			end
		end)
	end)
	Net.on("bigoneReward", function(cash: number)
		State.bigOne = nil
		floating("HOLLOW BONUS +" .. Format.cash(cash), Theme.Yellow, 44)
	end)
	Net.on("eyeWarning", function()
		Fx.play("Scare", 0.8, 0.5)
		floating("IT ALMOST SAW YOU!", Theme.Red, 54)
		Popups.toast("Next time it opens: DON'T MOVE and let go of the rope", "bad")
	end)
	Net.on("stoodStill", function(cash: number)
		cheer(1, Vfx.Paper)
		floating("NERVES OF STEEL +" .. Format.cash(cash), Color3.fromHex("C9DE86"), 38)
	end)
	-- Con el Ojo despierto solo importa una cosa: se callan los demás avisos.
	State.on("eye", function(state: string)
		announceList.Visible = state == "asleep"
	end)
	State.on("praise", function(words: string, cash: number)
		floating(words, Color3.fromHex("C9DE86"), 40)
		if cash > 0 then
			Popups.toast("+" .. Format.cash(cash), "cash")
			Fx.play("Cash", 1.1)
		end
	end)
	State.on("chore", function(chore: any)
		Fx.play("Upgrade", 1.1)
		Popups.announce(chore.icon .. " Done! " .. chore.reward, "gold")
	end)
	State.on("behind", function()
		floating("BEHIND YOU", Theme.Red, 58)
	end)
	Net.on("mimicSpotted", function(cash: number)
		cheer(1.2, Theme.Yellow)
		Fx.play("RareCatch")
		floating("GOOD EYE! IT WAS A MIMIC", Color3.fromHex("C9DE86"), 46)
		Popups.toast("+" .. Format.cash(cash), "cash")
	end)
	State.on("mimicHome", function(item: any, eaten: number)
		Popups.announce("THAT WAS NOT A " .. string.upper(Items.ById[item.k].name), "bad")
		Popups.toast(
			if eaten > 0
				then "It ate " .. Format.cash(eaten) .. " from your jar. Your lights are out for 20s!"
				else "Your lights are out for 20s. You're not safe here!",
			"bad"
		)
	end)
	Net.on("dawn", function(info: any)
		Fx.play("Dawn")
		cheer(2, Theme.Yellow)
		paper(info)
	end)
	State.on("hint", function(message: string)
		Popups.toast(message, "info")
	end)
	State.on("perfect", function(streak: number)
		floating(
			if streak > 1 then "PERFECT x" .. streak .. "!" else "PERFECT!",
			Color3.fromHex("F0B7C0"),
			math.min(60, 38 + streak * 4)
		)
	end)
	State.on("snapped", function()
		floating("SNAP!", Theme.Red, 60)
		Popups.toast("Let go when the bar turns pink!", "info")
	end)
	State.on("flight", function(reason: string)
		floating(TAKEN[reason] or TAKEN.sucked, Theme.Red, 56)
		if not State.canGrab then
			Popups.toast(TAKEN_TIP[reason] or TAKEN_TIP.sucked, "info")
		end
	end)
end

return Popups
