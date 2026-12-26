--!strict
-- Avisos: mensajes, anuncios del servidor, capturas, bienvenida, parcela llena.
local CaptureService = game:GetService("CaptureService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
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

local Popups = {}
local new, text = Theme.new, Theme.text

local STYLE = {
	info = Theme.White, good = Color3.fromHex("8DFFA0"), bad = Color3.fromHex("FF8A8A"), cash = Color3.fromHex("7CFF8A"),
	gold = Color3.fromHex("FFD94D"), rare = Color3.fromHex("FF9BE8"),
} :: { [string]: Color3 }

local root: Frame
local toastList: Frame
local announceList: Frame
local order = 0

function Popups.toast(message: string, style: string?)
	order += 1
	local label = text(message, 24, { LayoutOrder = order, TextColor3 = STYLE[style or "info"], Size = UDim2.new(1, 0, 0, 30), Parent = toastList }, 3)
	Theme.pop(label, 0.5)
	-- Máximo 4 a la vez
	local labels = {}
	for _, child in toastList:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	if #labels > 4 then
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
		LayoutOrder = order, TextColor3 = STYLE[style or "info"], Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 0.35, BackgroundColor3 = Theme.Ink, Parent = announceList,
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
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 34), Size = if special then UDim2.fromOffset(300, 250) else UDim2.fromOffset(210, 176),
		BackgroundTransparency = 1, Parent = root,
	})
	celebration = frame
	local width = frame.Size.X.Offset
	-- Rayos de sol detrás
	if special then
		for i = 1, 6 do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(28, 280), Rotation = i * 30,
				BackgroundColor3 = color, BackgroundTransparency = 0.55, ZIndex = 0, Parent = frame,
			}, { Theme.corner(15) })
		end
	end
	Theme.portrait(info.k, info.v, info.s, { Size = UDim2.fromOffset(width - 60, frame.Size.Y.Offset - 92), Position = UDim2.fromOffset(30, 0), ZIndex = 2, Parent = frame })
	text(Items.displayName(info.k, info.v, info.s), if special then 34 else 26, { Position = UDim2.new(0, -100, 1, -92), Size = UDim2.new(1, 200, 0, 38), TextColor3 = color, ZIndex = 3, Parent = frame }, 4)
	local detail = string.upper(def.rarity) .. (if info.income > 0 then "   " .. Format.cash(info.income) .. "/s" else "")
	text(detail, 21, { Position = UDim2.new(0, -60, 1, -54), Size = UDim2.new(1, 120, 0, 26), ZIndex = 3, Parent = frame }, 3)
	if info.isNew then
		text("✨ NEW! ✨", 26, { Position = UDim2.new(0, 0, 0, -26), TextColor3 = Theme.Yellow, ZIndex = 3, Parent = frame }, 3)
	end
	Theme.pop(frame, 0.3)
	Fx.play(if rank >= 5 or info.s == 3 then "RareCatch" else "Catch", 0.9 + rank * 0.06)
	Fx.shake(0.4 + rank * 0.2)
	if rank >= 5 or info.s == 3 or info.v == "Cosmic" then
		Theme.button("📸 SHARE", Theme.Purple, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(150, 40), ZIndex = 4, Parent = frame }, function()
			pcall(function()
				CaptureService:CaptureScreenshot(function(contentId: any)
					pcall(function()
						CaptureService:PromptShareCapture(Content.fromUri(tostring(contentId)), "share", function() end, function() end)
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
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(500, height), BackgroundColor3 = Theme.Panel, Active = true, ZIndex = 10, Parent = root,
	}, { Theme.corner(22), Theme.stroke(Theme.Ink, 5) })
	text(title, 32, { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 40), TextColor3 = color, ZIndex = 11, Parent = frame }, 4)
	Theme.pop(frame, 0.6)
	return frame
end

local function offline(earned: number, away: number)
	local frame = dialog(240, "WELCOME BACK!", Theme.Yellow)
	text(string.format("Your things kept working for %s", Format.time(away)), 20, { Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 28), ZIndex = 11, Parent = frame }, 0)
	text("+" .. Format.cash(earned), 46, { Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 56), TextColor3 = Color3.fromHex("7CFF8A"), ZIndex = 11, Parent = frame }, 4)
	Theme.button("IT'S IN MY CASH JAR!", Theme.Green, { Position = UDim2.new(0, 60, 1, -74), Size = UDim2.new(1, -120, 0, 54), ZIndex = 11, TextSize = 24, Parent = frame }, function()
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
	Theme.portrait(info.k, info.v, info.s, { Position = UDim2.fromOffset(30, 58), Size = UDim2.fromOffset(130, 110), ZIndex = 11, Parent = frame })
	text(Items.displayName(info.k, info.v, info.s) .. "\n" .. Format.cash(Economy.itemIncome(info) * p.mult) .. "/s", 24, { Position = UDim2.fromOffset(170, 66), Size = UDim2.new(1, -190, 0, 90), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 11, Parent = frame }, 0)
	if worst then
		Theme.button(string.format("SWAP WITH %s (%s/s)", string.upper(Items.displayName(worst.k, worst.v, worst.s)), Format.cash(Economy.itemIncome(worst) * p.mult)), Theme.Green, { Position = UDim2.new(0, 24, 1, -122), Size = UDim2.new(1, -48, 0, 46), ZIndex = 11, TextSize = 18, Parent = frame }, function()
			Net.toServer("full", "swap", worst.uid)
			frame:Destroy()
		end)
	end
	Theme.button("SELL THE NEW ONE FOR " .. Format.cash(info.value), Theme.Red, { Position = UDim2.new(0, 24, 1, -64), Size = UDim2.new(1, -48, 0, 46), ZIndex = 11, TextSize = 18, Parent = frame }, function()
		Net.toServer("full", "sell")
		frame:Destroy()
	end)
end

-- Los números saltan a los lados para no tapar lo que pasa en el centro.
local function floating(message: string, color: Color3, size: number)
	local label = text(message, size, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(if math.random() < 0.5 then 0.3 else 0.7, 0.55), Size = UDim2.fromOffset(500, size + 8), TextColor3 = color, Parent = root,
	}, 4)
	label.Rotation = (math.random() - 0.5) * 14
	Theme.pop(label, 0.4)
	Theme.tween(label, 1.1, { Position = label.Position - UDim2.fromScale(0, 0.16) })
	Debris:AddItem(label, 1.1)
end

function Popups.start()
	root = Theme.canvas("Popups", 8)
	toastList = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -270), Size = UDim2.fromOffset(700, 130), BackgroundTransparency = 1, Parent = root }, { Theme.list(2, false, Enum.HorizontalAlignment.Center) })
	toastList:FindFirstChildOfClass("UIListLayout").VerticalAlignment = Enum.VerticalAlignment.Bottom
	announceList = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 160), Size = UDim2.fromOffset(620, 130), BackgroundTransparency = 1, Parent = root }, { Theme.list(5, false, Enum.HorizontalAlignment.Center) })

	Net.on("toast", Popups.toast)
	Net.on("announce", Popups.announce)
	Net.on("caught", Popups.caught)
	Net.on("offline", offline)
	Net.on("yardFull", yardFull)
	Net.on("collected", function(amount: number)
		floating("+" .. Format.cash(amount), Color3.fromHex("7CFF8A"), 44)
		Fx.play("Cash")
	end)
	Net.on("placed", function(info: any)
		floating("+" .. Format.cash(info.income) .. "/s", Color3.fromHex("7CFF8A"), 34)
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
		if kind == "launcher" then
			Popups.announce("🎣 " .. Gear.Launchers[level].name .. "! You can reach higher now!", "gold")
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
			Popups.announce("🚨 THE TORNADO IS COMING TO YOUR YARD! Rescue your stuff for a ⭐!", "gold")
		else
			Popups.announce("🚨 The tornado is heading to " .. name .. "'s yard! Go help!", "bad")
		end
		Fx.play("Thunder", 1.4)
	end)
	Net.on("bigone", function(id: number, ends: number)
		State.bigOne = { id = id, ends = ends }
		Popups.announce("⚠️ THE BIG ONE IS HERE! HOOK IT TOGETHER! ⚠️", "rare")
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
		floating("BIG ONE BONUS +" .. Format.cash(cash), Theme.Yellow, 44)
	end)
	State.on("hint", function(message: string)
		Popups.toast(message, "info")
	end)
	State.on("perfect", function(streak: number)
		floating(if streak > 1 then "PERFECT x" .. streak .. "!" else "PERFECT!", Color3.fromHex("FF9BE8"), math.min(60, 38 + streak * 4))
	end)
	State.on("snapped", function()
		floating("SNAP!", Theme.Red, 60)
		Popups.toast("Let go when the bar turns pink!", "info")
	end)
	State.on("flight", function(reason: string)
		floating(if reason == "yank" then "IT PULLED YOU IN!" else "WHOOOOOSH!", Theme.Yellow, 56)
		if not State.canGrab then
			Popups.toast("Enjoy the ride!", "info")
		end
	end)
end

return Popups
