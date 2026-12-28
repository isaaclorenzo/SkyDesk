--!strict
-- Ventanas: equipo, parcela, álbum, regalos, rango y tienda. Se construyen al abrirse.
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Horror = require(Shared.Horror)
local Items = require(Shared.Items)
local Storms = require(Shared.Storms)
local Gear = require(Shared.Gear)
local Quests = require(Shared.Quests)
local Config = require(Shared.Config)
local Economy = require(Shared.Economy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Theme = require(script.Parent.Theme)
local State = require(script.Parent.Parent.State)

local Panels = {}
local new, text = Theme.new, Theme.text

local COLORS = {
	Almanac = Color3.fromHex("8A5F3A"),
	Gear = Theme.Blue,
	Yard = Theme.Green,
	Album = Theme.Purple,
	Rewards = Theme.Pink,
	Rank = Theme.Orange,
	Shop = Theme.Yellow,
} :: { [string]: Color3 }
local TITLES = {
	Almanac = "📜 THE ALMANAC",
	Gear = "🛠️ GEAR",
	Yard = "🏡 MY YARD",
	Album = "📖 STORM ALBUM",
	Rewards = "🎁 GIFTS",
	Rank = "⭐ STORM RANK",
	Shop = "🛒 SHOP",
} :: { [string]: string }

local root: Frame
local window: Frame
local title: TextLabel
local body: ScrollingFrame
local current: string? = nil
local signature = ""
local upcomingEvent: any = nil
local live: { () -> () } = {} -- se ejecutan cada medio segundo con la ventana abierta

local function card(order: number, height: number, props: any?): Frame
	local frame = new(
		"Frame",
		{ BackgroundColor3 = Theme.Card, Size = UDim2.new(1, -8, 0, height), LayoutOrder = order, Parent = body },
		{ Theme.corner(14), Theme.stroke(Color3.fromHex("CDBB92"), 2) }
	)
	for key, value in props or {} do
		frame[key] = value
	end
	return frame
end

local function heading(order: number, label: string)
	text(label, 22, {
		LayoutOrder = order,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -8, 0, 30),
		Parent = body,
	}, 0)
end

local function buyRow(
	order: number,
	icon: string,
	name: string,
	desc: string,
	price: string,
	affordable: boolean,
	onBuy: (() -> ())?
)
	local frame = card(order, 84)
	text(icon, 42, { Size = UDim2.fromOffset(74, 84), Parent = frame }, 0)
	text(name, 23, {
		Position = UDim2.fromOffset(78, 12),
		Size = UDim2.new(1, -260, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	}, 0)
	text(desc, 17, {
		Position = UDim2.fromOffset(78, 42),
		Size = UDim2.new(1, -260, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = Color3.fromHex("6E5F4C"),
		Parent = frame,
	}, 0)
	Theme.button(price, if affordable then Theme.Green else Theme.Grey, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(158, 52),
		TextSize = 22,
		Parent = frame,
	}, function()
		if onBuy then
			onBuy()
		end
	end)
end

local builders: { [string]: (any) -> () } = {}

function builders.Gear(p)
	local gear, nextGear = Gear.Launchers[p.launcher], Gear.Launchers[p.launcher + 1]
	heading(1, "Launcher: reach higher, find rarer things")
	if nextGear then
		buyRow(
			2,
			"🎣",
			nextGear.name,
			string.format("Reach %d → %d", gear.range, nextGear.range),
			Format.cash(nextGear.cost),
			p.cash >= nextGear.cost,
			function()
				Net.toServer("yard", "launcher")
			end
		)
	else
		buyRow(2, "🎣", gear.name, "The best launcher in the world!", "MAX", false, nil)
	end
	heading(3, "Tug-O-Matic: stand on it to get stronger")
	local trainer, nextTrainer = Gear.Trainers[p.trainer], Gear.Trainers[p.trainer + 1]
	local boost = 1 + 0.5 * p.rank
	if nextTrainer then
		buyRow(
			4,
			"💪",
			"Tug-O-Matic Lv." .. (p.trainer + 1),
			string.format(
				"+%s → +%s power per second",
				Format.short(trainer.gain * boost),
				Format.short(nextTrainer.gain * boost)
			),
			Format.cash(nextTrainer.cost),
			p.cash >= nextTrainer.cost,
			function()
				Net.toServer("yard", "trainer")
			end
		)
	else
		buyRow(4, "💪", "Tug-O-Matic Lv." .. p.trainer, "Maximum gains!", "MAX", false, nil)
	end
	heading(5, "Yard: more room, more money")
	if p.slots < Config.MaxSlots then
		local cost = Gear.slotCost(p.slots, Config.StartSlots)
		buyRow(
			6,
			"🏡",
			"Extra Slot",
			string.format("%d → %d things on display", p.slots, p.slots + 1),
			Format.cash(cost),
			p.cash >= cost,
			function()
				Net.toServer("yard", "slot")
			end
		)
	else
		buyRow(6, "🏡", "Extra Slot", "Your yard is full size!", "MAX", false, nil)
	end
	heading(7, "All launchers")
	for i, launcher in Gear.Launchers do
		local owned = i <= p.launcher
		local row =
			card(7 + i, 40, { BackgroundColor3 = if i == p.launcher then Color3.fromHex("E3E6BC") else Theme.Card })
		text((if owned then "✅ " else "🔒 ") .. launcher.name, 18, {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(0.6, 0, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		}, 0)
		text("Reach " .. launcher.range .. (if owned then "" else "   " .. Format.cash(launcher.cost)), 17, {
			Position = UDim2.new(0.5, -14, 0, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.fromHex("6E5F4C"),
			Parent = row,
		}, 0)
	end
end

local function gridHolder(order: number, cellX: number, cellY: number, count: number, columns: number): Frame
	local rows = math.ceil(count / columns)
	return new("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, rows * (cellY + 10)),
		Parent = body,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cellX, cellY),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

---------------------------------------------------------------- Almanaque
local chapter = "Tonight"
local CHAPTERS = {
	{ "Tonight", "TONIGHT" },
	{ "Drawings", "DRAWINGS" },
	{ "House", "HOUSE" },
	{ "Pages", "PAGES" },
	{ "Keepsakes", "KEEPSAKES" },
}

local function words(
	message: string,
	size: number,
	x: number,
	y: number,
	width: number,
	height: number,
	parent: Instance,
	color: Color3?
): TextLabel
	return text(message, size, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.new(1, -x - width, 0, height),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = color or Theme.Ink,
		Parent = parent,
	}, 0)
end
local FADED = Color3.fromHex("6E5F4C")

local function lastPage(order: number, p: any)
	local options = Almanac.ready(p.story)
	if #options == 0 then
		return
	end
	local frame = card(order, 170, { BackgroundColor3 = Color3.fromHex("F6EFDC") })
	words("THE LAST PAGE IS BLANK", 28, 20, 14, 20, 34, frame)
	words(
		if options[1] == "Door"
			then "Rose is holding the other end of the crayon. She already knows what to draw."
			elseif options[1] == "Rose" then "Someone has written, very small, in red: you have a rope."
			else "Whatever you draw here will come true. There is half a red crayon, and one of you.",
		18,
		20,
		52,
		20,
		44,
		frame,
		FADED
	)
	for i, id in options do
		Theme.button(Almanac.Endings[id].button, if id == "Close" then Theme.Red else Theme.Green, {
			Name = "Ending" .. id,
			Position = UDim2.new((i - 1) / #options, 16, 1, -66),
			Size = UDim2.new(1 / #options, -32, 0, 50),
			TextSize = 21,
			Parent = frame,
		}, function()
			Panels.close()
			Net.toServer("ending", id)
		end)
	end
end

local chapters: { [string]: (any) -> () } = {}
function chapters.Tonight(p)
	lastPage(2, p)
	local omen = State.omen
	if omen then
		local frame = card(3, 152)
		text(omen.icon, 58, { Size = UDim2.fromOffset(96, 128), Parent = frame }, 0)
		words(string.upper(omen.name), 27, 100, 10, 16, 32, frame)
		words(
			(if Almanac.knowsAda(p.story) then '📻 Ada: "' else '📻 "')
				.. omen.radio
				.. (if State.haul then " " .. State.haul.radio else "")
				.. '"',
			17,
			100,
			44,
			16,
			44,
			frame,
			FADED
		)
		words(omen.rule, 19, 100, 94, 16, 26, frame, Theme.Red)
		words(
			string.format(
				"☠️ DANGER %d   •   🎣 Pull %d   •   Pays x%.1f",
				p.danger,
				Horror.quota(p.danger),
				Horror.dangerPay(p.danger) * (omen.mood.pay or 1)
			),
			18,
			100,
			120,
			16,
			24,
			frame
		)
	end
	-- La escalera: lo que ya sabe hacer, y a qué nivel espera lo siguiente.
	local danger = math.floor((Workspace:GetAttribute("Danger") :: number?) or p.danger)
	local nextRule = Horror.nextRule(danger)
	heading(4, "What the storm has learned")
	if danger < Horror.Rules[1].at then
		words("Nothing yet. It's your first night together.", 17, 14, 4, 16, 26, card(5, 38), FADED)
	end
	for i, rule in Horror.Rules do
		if rule.at <= danger or rule == nextRule then
			local known = rule.at <= danger
			local frame = card(5 + i, 62)
			text(if known then rule.icon else "❔", 30, { Size = UDim2.fromOffset(66, 62), Parent = frame }, 0)
			words(if known then rule.title else "? ? ?", 20, 70, 7, 110, 24, frame)
			words(
				if known then rule.text else "It's still working this one out.",
				16,
				70,
				32,
				16,
				24,
				frame,
				if known then Theme.Red else FADED
			)
			local level = words("☠️ " .. rule.at, 18, 70, 8, 16, 24, frame, FADED)
			level.TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	heading(40, "How a night works")
	for i, row in
		{
			{ "🎣", "PULL", "Hook things in the storm. Hold to pull, let go when the bar turns pink." },
			{
				"🏡",
				"BRING IT HOME",
				"Everything in your yard earns cash. Lit yards are safe, but you can't pull from the light.",
			},
			{
				"👁️",
				"FREEZE",
				"Pulling makes noise. When the Eye opens, don't move. On bad nights it only blinks. Wait.",
			},
			{
				"🕯️",
				"KEEP A CANDLE",
				"Every time you're taken, one goes out. Keep one lit until 6 AM to survive.",
			},
			{ "🎣", "PULL YOUR SHARE", "Hiding doesn't count. The number you need is at the top of your screen." },
			{ "☠️", "IT GETS WORSE", "Every night you survive makes the next one harder, and pay better." },
			{ "📜", "FIND THE PAGE", "One falls every night. Twelve of them tell you why all this happens." },
			{ "🏚️", "THE OLD HOUSE", "It opens after dark. Search the drawers. If you hear steps, get in a bed." },
		}
	do
		local frame = card(40 + i, 62)
		text(row[1], 32, { Size = UDim2.fromOffset(66, 62), Parent = frame }, 0)
		words(row[2], 20, 70, 7, 16, 24, frame)
		words(row[3], 16, 70, 32, 16, 24, frame, FADED)
	end
end

function chapters.Drawings(p)
	heading(2, "Eight children drew them. Each one does exactly what they wrote. All but one.")
	for i, creature in Almanac.Creatures do
		local known = p.met[creature.id] == true
		local frame = card(2 + i, 150)
		Theme.creature(creature.id, {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(120, 134),
			Parent = frame,
		}, not known)
		words(if known then string.upper(creature.name) else "? ? ?", 24, 140, 8, 16, 30, frame)
		if known then
			words(creature.by .. '. "' .. creature.wrote .. '"', 16, 140, 38, 16, 38, frame, FADED)
			words(creature.rule, 19, 140, 78, 16, 24, frame, Theme.Red)
			words(creature.how, 16, 140, 103, 16, 40, frame)
		else
			words("You haven't met this one yet. You will.", 17, 140, 42, 16, 40, frame, FADED)
		end
	end
end

function chapters.House(p)
	local found = 0
	for _ in p.sheets do
		found += 1
	end
	heading(
		2,
		string.format(
			"The old house opens after dark. Drawings found: %d of %d   (+%d%% cash)",
			found,
			#Almanac.Sheets,
			math.floor(found * Almanac.SheetBonus * 100 + 0.5)
		)
	)
	for i, row in
		{
			{ "🗄️", "SEARCH", "Cash, a candle, and one of the children's drawings every night. Drawers creak." },
			{
				"🛏️",
				"STEPS? GET IN A BED",
				"She counts the beds. Anyone who isn't in one gets put out into the storm.",
			},
			{
				"🕯️",
				"SHE NEVER GETS TO EIGHT",
				"Carry things in and put them to bed. Seven will do. The last one has to be one of you.",
			},
		}
	do
		local frame = card(2 + i, 62)
		text(row[1], 32, { Size = UDim2.fromOffset(66, 62), Parent = frame }, 0)
		words(row[2], 20, 70, 7, 16, 24, frame)
		words(row[3], 16, 70, 32, 16, 24, frame, FADED)
	end
	for i, sheet in Almanac.Sheets do
		local known = p.sheets[sheet.child] == true
		local frame = card(10 + i, 96)
		Theme.creature(sheet.creature, {
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.fromOffset(84, 84),
			Parent = frame,
		}, not known)
		words(
			if known then sheet.child .. ': "' .. sheet.title .. '"' else sheet.child .. "'s drawing",
			21,
			106,
			10,
			16,
			28,
			frame
		)
		words(
			if known then sheet.note else "Still in a drawer somewhere.",
			17,
			106,
			40,
			16,
			48,
			frame,
			if known then nil else FADED
		)
	end
end

function chapters.Pages(p)
	lastPage(2, p)
	local story = p.story
	local pages = if story.edition > 2 then Almanac.PageCount else story.pages
	if story.edition > 2 then
		-- El tercer libro va delante: es el que se está escribiendo.
		local read = if story.edition > 3 then Almanac.PageCount else story.pages
		heading(-20, string.format("Rose's pages   %d of %d", read, Almanac.PageCount))
		for i, body in Almanac.Third do
			local known = i <= read
			local frame = card(-20 + i, if known then 92 else 46)
			words(tostring(i), 24, 16, 10, 16, 30, frame, FADED)
			local line = words(
				if known then body else "Rose hasn't written this one yet.",
				if known then 24 else 18,
				54,
				10,
				16,
				74,
				frame,
				if known then nil else FADED
			)
			if known then
				line.FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold)
			end
		end
	end
	heading(
		3,
		string.format(
			"%s   %d of %d",
			if story.edition == 1 then "Ada's pages" else "Ada's pages, and what Rose wrote on them",
			pages,
			Almanac.PageCount
		)
	)
	for i, body in Almanac.Pages do
		-- En la segunda vuelta ya te sabes el texto; lo que falta son los márgenes.
		local known = story.edition > 1 or i <= pages
		local note = if story.edition > 1 and i <= pages then Almanac.Margins[i] else nil
		if (i - 1) % 3 == 0 then
			heading(i * 3 + 1, Almanac.Chapters[(i - 1) // 3 + 1])
		end
		local frame = card(i * 3 + 2, if not known then 46 elseif note then 116 else 84)
		words(tostring(i), 24, 16, 10, 16, 30, frame, FADED)
		words(
			if known then body else "This page is still in the storm.",
			18,
			54,
			12,
			16,
			62,
			frame,
			if known then nil else FADED
		)
		if note then
			local margin = words(note, 26, 54, 78, 16, 32, frame, Theme.Red)
			margin.FontFace = Font.new(Font.fromEnum(Enum.Font.IndieFlower).Family, Enum.FontWeight.Bold)
		end
	end
	heading(
		40,
		if story.edition > 2
			then "Ada always did hide things in first letters. So does her sister."
			else "Ada always did hide things in first letters."
	)
end

function chapters.Keepsakes(p)
	heading(2, "Carry one. Read more pages to find more.")
	for i, keepsake in Almanac.Keepsakes do
		local owned = Almanac.hasKeepsake(p.story, keepsake.id)
		local worn = p.story.keepsake == keepsake.id
		buyRow(
			2 + i,
			if owned then keepsake.icon else "❔",
			if owned then keepsake.name else "Page " .. keepsake.pages,
			if owned
				then keepsake.text
				else string.format("Read %d pages (you have %d)", keepsake.pages, Almanac.read(p.story)),
			if worn then "CARRYING" elseif owned then "CARRY" else "LOCKED",
			owned and not worn,
			function()
				Net.toServer("keepsake", keepsake.id)
			end
		)
	end
end

function builders.Almanac(p)
	local tabs = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 46),
		LayoutOrder = -100,
		Parent = body,
	}, { Theme.list(8, true) })
	for i, info in CHAPTERS do
		Theme.button(info[2], if chapter == info[1] then Theme.Ink else Color3.fromHex("A98B5F"), {
			Name = "Tab" .. info[1],
			LayoutOrder = i,
			Size = UDim2.new(1 / #CHAPTERS, -7, 1, -4),
			TextSize = 17,
			Parent = tabs,
		}, function()
			chapter = info[1]
			body.CanvasPosition = Vector2.zero
			Panels.rebuild()
		end)
	end
	chapters[chapter](p)
end
function Panels.chapter(name: string)
	chapter = name
end

function builders.Yard(p)
	heading(1, string.format("%d / %d slots   •   %s/s", #p.items, p.slots, Format.cash(p.income)))
	if #p.items == 0 then
		heading(2, "Empty! Pull something out of the storm and bring it here.")
		return
	end
	local copies: { [string]: number } = {}
	local function key(item: any): string
		return item.k .. "|" .. (item.v or "") .. "|" .. item.s
	end
	for _, item in p.items do
		copies[key(item)] = (copies[key(item)] or 0) + 1
	end
	local sorted = table.clone(p.items)
	table.sort(sorted, function(a: any, b: any)
		local ia, ib = Economy.itemIncome(a), Economy.itemIncome(b)
		return if ia == ib then a.uid < b.uid else ia > ib
	end)
	local holder = gridHolder(2, 158, 232, #sorted, 4)
	for i, item in sorted do
		local def = Items.ById[item.k]
		local color = Items.RarityColor[def.rarity]
		local cell = new(
			"Frame",
			{ BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.55), LayoutOrder = i, Parent = holder },
			{ Theme.corner(14), Theme.stroke(color, 3) }
		)
		Theme.portrait(
			item.k,
			item.v,
			item.s,
			{ Size = UDim2.new(1, -20, 0, 92), Position = UDim2.fromOffset(10, 6), Parent = cell }
		)
		text(
			Items.displayName(item.k, item.v, item.s),
			17,
			{ Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 36), TextWrapped = true, Parent = cell },
			0
		)
		text(
			(if item.r > 0 then string.rep("⭐", item.r) .. " " else "")
				.. Format.cash(Economy.itemIncome(item) * p.mult)
				.. "/s",
			17,
			{
				Position = UDim2.fromOffset(4, 136),
				Size = UDim2.new(1, -8, 0, 22),
				TextColor3 = Color3.fromHex("4F7A34"),
				Parent = cell,
			},
			0
		)
		local canFuse = copies[key(item)] >= 3 and item.s < #Items.Sizes
		local armed = false
		local sellButton: TextButton
		sellButton = Theme.button("SELL " .. Format.cash(Economy.sellValue(item) * p.mult), Theme.Red, {
			Position = UDim2.fromOffset(8, 162),
			Size = UDim2.new(1, -16, 0, 28),
			TextSize = 15,
			Parent = cell,
		}, function()
			-- Doble pulsación para no vender por accidente.
			if armed then
				Net.toServer("yard", "sell", item.uid)
			else
				armed = true
				sellButton.Text = "SURE?"
				task.delay(2.5, function()
					if sellButton.Parent then
						armed = false
						sellButton.Text = "SELL " .. Format.cash(Economy.sellValue(item) * p.mult)
					end
				end)
			end
		end)
		Theme.button(
			if canFuse then "FUSE x3!" else string.format("FUSE %d/3", math.min(3, copies[key(item)])),
			if canFuse then Theme.Purple else Theme.Grey,
			{
				Position = UDim2.fromOffset(8, 196),
				Size = UDim2.new(1, -16, 0, 28),
				TextSize = 15,
				Parent = cell,
			},
			function()
				if canFuse then
					Net.toServer("yard", "fuse", item.uid)
				end
			end
		)
	end
end

function builders.Album(p)
	local found = 0
	for _ in p.index do
		found += 1
	end
	heading(
		1,
		string.format(
			"Found %d   •   Bonus +%d%% cash (every 5 finds: +4%%)",
			found,
			math.floor(Economy.indexBonus(found) * 100 + 0.5)
		)
	)
	local holder = gridHolder(2, 126, 168, #Items.List, 5)
	for i, def in Items.List do
		local known = p.index[def.id] == true
		local color = Items.RarityColor[def.rarity]
		local cell = new("Frame", {
			BackgroundColor3 = if known then color:Lerp(Color3.new(1, 1, 1), 0.55) else Color3.fromHex("D8C9A3"),
			LayoutOrder = i,
			Parent = holder,
		}, { Theme.corner(12), Theme.stroke(color, 3) })
		Theme.portrait(
			def.id,
			nil,
			1,
			{ Size = UDim2.new(1, -16, 0, 86), Position = UDim2.fromOffset(8, 4), Parent = cell },
			not known
		)
		text(
			if known then def.name else "???",
			16,
			{ Position = UDim2.fromOffset(4, 90), Size = UDim2.new(1, -8, 0, 22), Parent = cell },
			0
		)
		text(def.rarity, 14, {
			Position = UDim2.fromOffset(4, 111),
			Size = UDim2.new(1, -8, 0, 18),
			TextColor3 = color:Lerp(Color3.new(), 0.35),
			Parent = cell,
		}, 0)
		-- Un punto de color por variante conseguida
		local dots = new("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 0, 138),
			Size = UDim2.new(1, -8, 0, 18),
			Parent = cell,
		}, { Theme.list(3, true, Enum.HorizontalAlignment.Center) })
		for _, variantId in Items.VariantOrder do
			local has = p.index[def.id .. ":" .. variantId] == true
			new("Frame", {
				Size = UDim2.fromOffset(15, 15),
				BackgroundColor3 = if has then Items.Variants[variantId].color else Color3.fromHex("BBA67C"),
				Parent = dots,
			}, { Theme.corner(8), Theme.stroke(if has then Theme.Ink else Color3.fromHex("9C8660"), 2) })
		end
	end
	heading(3, "Dots, in order: Golden x2, Frozen x2, Molten x2, Charged x3, Candy x3, Cosmic x6")
end

function builders.Rewards(p)
	local today = Quests.day(os.time())
	heading(1, "Daily reward")
	local reward = Quests.Daily[p.daily.count % #Quests.Daily + 1]
	local claimed = p.daily.day == today
	local desc = reward.minutes
		.. " min of income"
		.. (if reward.item then " + " .. Items.displayName(reward.item.k, reward.item.v, reward.item.s) else "")
	buyRow(
		2,
		"📅",
		"Day " .. (p.daily.count % #Quests.Daily + 1) .. " of 7",
		desc,
		if claimed then "TOMORROW" else "CLAIM!",
		not claimed,
		function()
			Net.toServer("claim", "daily")
		end
	)

	heading(3, "Free gifts for playing today")
	local gift = Quests.Gifts[p.gifts.claimed + 1]
	if gift then
		local frame = card(4, 66)
		text("🎁", 38, { Size = UDim2.fromOffset(74, 66), Parent = frame }, 0)
		local label = text("", 20, {
			Position = UDim2.fromOffset(78, 0),
			Size = UDim2.new(1, -260, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		}, 0)
		local button = Theme.button("...", Theme.Grey, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(158, 46),
			Parent = frame,
		}, function()
			Net.toServer("claim", "gift")
		end)
		local function refresh()
			local left = gift.at * 60 - State.profile.gifts.seconds
			label.Text = string.format(
				"Gift %d of %d: %d min of income",
				State.profile.gifts.claimed + 1,
				#Quests.Gifts,
				gift.minutes
			)
			button.Text = if left <= 0 then "OPEN!" else Format.time(left)
			button.BackgroundColor3 = if left <= 0 then Theme.Green else Theme.Grey
		end
		refresh()
		table.insert(live, refresh)
	else
		card(4, 44)
		text("All gifts opened. More tomorrow!", 18, { LayoutOrder = 4, Parent = body }, 0)
	end

	heading(5, "Daily quests")
	for i, quest in Quests.forDay(p.quests.day) do
		local progress = p.quests.progress[i]
		local done, got = progress >= quest.goal, p.quests.claimed[i]
		buyRow(
			5 + i,
			if got then "✅" else "📜",
			quest.text,
			string.format("%d / %d   •   %d min of income + power", progress, quest.goal, quest.minutes),
			if got then "DONE" elseif done then "CLAIM!" else string.format("%d/%d", progress, quest.goal),
			done and not got,
			function()
				Net.toServer("claim", "quest", i)
			end
		)
	end

	heading(12, "Friends")
	buyRow(
		13,
		"👥",
		"Invite friends",
		string.format(
			"+10%% cash per friend here (now: +%d%%)",
			math.floor(math.min(Config.MaxFriendBonus, p.friends * Config.FriendBonus) * 100 + 0.5)
		),
		"INVITE",
		true,
		function()
			pcall(function()
				SocialService:PromptGameInvite(Players.LocalPlayer)
			end)
		end
	)
	if Config.GroupId ~= 0 and not p.groupClaimed then
		buyRow(14, "💙", "Join our group", "One-time cash reward", "CLAIM", true, function()
			Net.toServer("claim", "group")
		end)
	end

	-- Próxima actualización: sale solo si has creado un evento en Creator Hub.
	if upcomingEvent then
		buyRow(
			14,
			"🗓️",
			upcomingEvent.DisplayTitle or upcomingEvent.Title or "Next update",
			"Tell me when it starts",
			"REMIND ME",
			true,
			function()
				pcall(function()
					SocialService:PromptRsvpToEventAsync(upcomingEvent.Id)
				end)
			end
		)
	end

	heading(15, "Codes")
	local frame = card(16, 62)
	local box = new("TextBox", {
		FontFace = Theme.Body,
		PlaceholderText = "Type a code...",
		Text = "",
		TextSize = 22,
		TextColor3 = Theme.Ink,
		ClearTextOnFocus = false,
		BackgroundColor3 = Color3.fromHex("EFE2C2"),
		Position = UDim2.fromOffset(12, 9),
		Size = UDim2.new(1, -200, 0, 44),
		Parent = frame,
	}, { Theme.corner(10) })
	Theme.button("REDEEM", Theme.Green, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(158, 44),
		Parent = frame,
	}, function()
		if box.Text ~= "" then
			Net.toServer("claim", "code", box.Text)
			box.Text = ""
		end
	end)

	heading(17, "Settings")
	for i, info in { { "music", "🎵 Music" }, { "sfx", "🔊 Sound effects" }, { "scares", "😱 Jumpscares" } } do
		local on = p.settings[info[1]]
		buyRow(17 + i, if on then "🟢" else "⚪", info[2], "", if on then "ON" else "OFF", on, function()
			p.settings[info[1]] = not on
			Net.toServer("setting", info[1], not on)
			State.fire("settings")
			Panels.rebuild()
		end)
	end
end

function builders.Rank(p)
	local need = Gear.rankLauncher(p.rank)
	local cost = p.rankCost
	local ready = p.launcher >= need and p.cash >= cost
	heading(1, string.format("You are Storm Rank %d", p.rank))
	local info = card(2, 176)
	local keep = Gear.keepOnRankUp(p.rank)
	text(
		string.format(
			"RANK %d GIVES YOU, FOREVER:\n💰 +50%% cash   (x%.1f total)\n💪 +50%% power from pulling\n🚀 Start with %s power\n⭐ Keep your best %d things",
			p.rank + 1,
			1 + 0.5 * (p.rank + 1),
			Format.short(Gear.startPower(p.rank + 1)),
			keep
		),
		21,
		{
			Position = UDim2.fromOffset(18, 10),
			Size = UDim2.new(1, -36, 1, -20),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = info,
		},
		0
	)
	heading(3, "You need")
	for i, row: any in
		{
			{ p.launcher >= need, Gear.Launchers[need].name },
			{ p.cash >= cost, Format.cash(cost) .. " cash" },
		}
	do
		local frame = card(3 + i, 44)
		text((if row[1] then "✅  " else "❌  ") .. row[2], 20, {
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -20, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = frame,
		}, 0)
	end
	heading(6, "Cash, gear, power and your other things start over.")
	local armed = false
	local button: TextButton
	button = Theme.button(
		if ready then "⭐ RANK UP!" else "NOT YET",
		if ready then Theme.Orange else Theme.Grey,
		{ LayoutOrder = 7, Size = UDim2.new(1, -8, 0, 62), TextSize = 28, Parent = body },
		function()
			if not ready then
				return
			end
			if armed then
				Net.toServer("yard", "rank")
				Panels.close()
			else
				armed = true
				button.Text = "TAP AGAIN TO CONFIRM"
			end
		end
	)
end

-- El precio lo dice Roblox, no nosotros: cambia según el país y las ofertas.
local prices: { [number]: string } = {}
local function priceOf(id: number, kind: Enum.InfoType): string
	if id == 0 then
		return "NO ID YET"
	end
	if not prices[id] then
		prices[id] = "BUY"
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(id, kind) :: any
			end)
			if ok and info and info.PriceInRobux then
				prices[id] = info.PriceInRobux .. " Robux"
				if current == "Shop" then
					Panels.rebuild()
				end
			elseif not ok then
				prices[id] = nil :: any
			end
		end)
	end
	return prices[id]
end

function builders.Shop(p)
	local studio = RunService:IsStudio()
	local order = 1
	local any = false
	-- Lo que aún no tiene número de Roblox solo se ve en Studio.
	local function section(label: string, list: any, keys: { string }, row: (string, any) -> ())
		local shown = false
		for _, key in keys do
			local entry = list[key]
			if entry.id ~= 0 or studio then
				if not shown then
					shown, any = true, true
					heading(order, label)
					order += 1
				end
				row(key, entry)
				order += 1
			end
		end
	end
	section(
		"Passes: yours forever",
		Config.Passes,
		{ "ExtraCandle", "DoubleCash", "VIP", "BigBackpack", "SteadyHands", "StormRadar" },
		function(key, pass)
			local owned = p.passes[key]
			buyRow(
				order,
				pass.icon,
				pass.name,
				pass.desc,
				if owned then "OWNED" else priceOf(pass.id, Enum.InfoType.GamePass),
				not owned and pass.id ~= 0,
				function()
					Net.toServer("buy", "pass", key)
				end
			)
		end
	)
	section("Cash", Config.Products, { "CashSmall", "CashMedium", "CashLarge" }, function(key, product)
		local now = math.max(product.floor * (1 + 0.5 * p.rank), p.income * 60 * product.minutes)
		buyRow(
			order,
			product.icon,
			product.name,
			product.desc .. " (now " .. Format.cash(now) .. ")",
			priceOf(product.id, Enum.InfoType.Product),
			product.id ~= 0,
			function()
				Net.toServer("buy", "product", key)
			end
		)
	end)
	if not p.restricted then
		section(
			"Choose the next night for EVERYONE here",
			Config.Products,
			{ "SummonFire", "SummonIce", "SummonCandy", "SummonGalaxy" },
			function(key, product)
				local storm = Storms.Types[product.storm]
				local variant = Items.Variants[storm.variant :: string]
				-- Probabilidades a la vista, como pide Roblox para lo que influye en resultados al azar.
				local odds = string.format(
					"6 min. New items: %d%% %s (x%d cash), 2%% Golden, the rest normal",
					math.floor(storm.variantChance * 98 + 0.5),
					variant.name,
					variant.mult
				)
				buyRow(
					order,
					product.icon,
					product.name,
					odds,
					priceOf(product.id, Enum.InfoType.Product),
					product.id ~= 0,
					function()
						Net.toServer("buy", "product", key)
					end
				)
			end
		)
	end
	if not any then
		heading(order, "The shop opens soon!")
	end
end

---------------------------------------------------------------- Ventana
function Panels.rebuild()
	if not current or not State.profile then
		return
	end
	local scroll = body.CanvasPosition
	table.clear(live)
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	builders[current](State.profile)
	body.CanvasPosition = scroll
end

-- Solo se reconstruye si cambia algo que se vea en esa ventana.
local function makeSignature(p: any): string
	local nextGear, nextTrainer = Gear.Launchers[p.launcher + 1], Gear.Trainers[p.trainer + 1]
	local list = {}
	for _, item in p.items do
		table.insert(list, item.uid .. ":" .. item.r)
	end
	local passes = 0
	for _ in p.passes do
		passes += 1
	end
	local found = 0
	for _ in p.index do
		found += 1
	end
	local met = 0
	for _ in p.met do
		met += 1
	end
	local sheets = 0
	for _ in p.sheets do
		sheets += 1
	end
	return table.concat({
		current or "",
		p.launcher,
		p.trainer,
		p.slots,
		p.rank,
		tostring(nextGear and p.cash >= nextGear.cost),
		tostring(nextTrainer and p.cash >= nextTrainer.cost),
		tostring(p.cash >= Gear.slotCost(p.slots, Config.StartSlots)),
		tostring(p.cash >= p.rankCost),
		table.concat(list, ","),
		table.concat(p.quests.progress, ","),
		tostring(p.quests.claimed[1]) .. tostring(p.quests.claimed[2]) .. tostring(p.quests.claimed[3]),
		p.gifts.claimed,
		p.daily.day,
		passes,
		found,
		p.friends,
		tostring(p.restricted),
		p.story.pages,
		p.story.edition,
		p.story.keepsake,
		met,
		p.danger,
		sheets,
		if State.omen then State.omen.id else "",
		if State.haul then State.haul.id else "",
	}, "/")
end

function Panels.close()
	current = nil
	State.panel = false
	window.Visible = false
end

function Panels.open(name: string)
	if current == name then
		Panels.close()
		return
	end
	current = name
	State.panel = true
	title.Text = TITLES[name];
	(window:FindFirstChild("Header") :: Frame).BackgroundColor3 = COLORS[name]
	window.Visible = true
	body.CanvasPosition = Vector2.zero
	Theme.pop(window, 0.8)
	signature = if State.profile then makeSignature(State.profile) else ""
	Panels.rebuild()
end

function Panels.start()
	task.spawn(function()
		local ok, events = pcall(function()
			return (SocialService :: any):GetUpcomingExperienceEventsAsync()
		end)
		for _, event in if ok and events then events else {} do
			if not event.HasStarted then
				upcomingEvent = event
				break
			end
		end
	end)
	root = Theme.canvas("Panels", 5, function(_, height)
		if window then
			window.Size = UDim2.fromOffset(740, math.min(560, height - 14))
		end
	end)
	window = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(740, math.min(560, root.AbsoluteSize.Y / Theme.scale - 14)),
		BackgroundColor3 = Theme.Panel,
		Visible = false,
		Active = true,
		Parent = root,
	}, { Theme.corner(22), Theme.stroke(Theme.Ink, 5) })
	new(
		"Frame",
		{ Name = "Header", BackgroundColor3 = Theme.Blue, Size = UDim2.new(1, 0, 0, 62), Parent = window },
		{ Theme.corner(20) }
	)
	title = text("", 32, { Size = UDim2.new(1, 0, 0, 60), Parent = window }, 3.5)
	Theme.button("✖", Theme.Red, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(46, 46),
		Parent = window,
	}, Panels.close)
	body = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 74),
		Size = UDim2.new(1, -30, 1, -88),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Theme.Ink,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = window,
	}, {
		Theme.list(10),
		new(
			"UIPadding",
			{ PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }
		),
	})

	State.on("profile", function(p)
		if current then
			local s = makeSignature(p)
			if s ~= signature then
				signature = s
				Panels.rebuild()
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if current then
				for _, fn in live do
					fn()
				end
			end
		end
	end)
end

return Panels
