--!strict
-- Todo lo que quizá quieras tocar está aquí.
-- Los identificadores a 0 están desactivados: su botón no aparece hasta que pongas el tuyo.

local Config = {}

Config.GameName = "The Eye Is Open"
Config.Version = "1.0"
Config.DataStoreName = "TheEyeIsOpen_v1"
Config.MaxPlayers = 8

-- Identificador de tu grupo de Roblox (premio por unirse). 0 = desactivado.
Config.GroupId = 0

-- Pases (Creator Hub > tu juego > Monetization > Passes). El precio se pone allí; "suggested" es orientativo.
Config.Passes = {
	ExtraCandle = {
		id = 0,
		name = "Extra Candle",
		desc = "3 candles every night instead of 2.",
		icon = "🕯️",
		suggested = 149,
	},
	DoubleCash = {
		id = 0,
		name = "2x Cash",
		desc = "Double money from everything, forever.",
		icon = "💰",
		suggested = 299,
	},
	SteadyHands = {
		id = 0,
		name = "Steady Hands",
		desc = "Your rope heats up 35% slower.",
		icon = "🧤",
		suggested = 149,
	},
	BigBackpack = { id = 0, name = "Big Backpack", desc = "Carry 2 things at once.", icon = "🎒", suggested = 199 },
	StormRadar = {
		id = 0,
		name = "Night Radar",
		desc = "Points at the best thing you can grab right now.",
		icon = "📡",
		suggested = 99,
	},
	VIP = {
		id = 0,
		name = "VIP Survivor",
		desc = "+25% cash, gold rope and a VIP tag.",
		icon = "👑",
		suggested = 249,
	},
}

-- Productos de desarrollador (se pueden comprar varias veces).
Config.Products = {
	CashSmall = {
		id = 0,
		name = "Pile of Cash",
		desc = "30 minutes of income",
		icon = "💵",
		minutes = 30,
		floor = 1500,
		suggested = 49,
	},
	CashMedium = {
		id = 0,
		name = "Truck of Cash",
		desc = "3 hours of income",
		icon = "🚚",
		minutes = 180,
		floor = 12000,
		suggested = 149,
	},
	CashLarge = {
		id = 0,
		name = "Storm of Cash",
		desc = "12 hours of income",
		icon = "🌪️",
		minutes = 720,
		floor = 75000,
		suggested = 399,
	},
	SummonFire = {
		id = 0,
		name = "Summon Ember Night",
		desc = "The next night burns, for the whole server",
		icon = "🔥",
		storm = "Fire",
		suggested = 79,
	},
	SummonIce = {
		id = 0,
		name = "Summon Frozen Night",
		desc = "The next night freezes, for the whole server",
		icon = "❄️",
		storm = "Ice",
		suggested = 79,
	},
	SummonCandy = {
		id = 0,
		name = "Summon Carnival Night",
		desc = "The circus comes next night, for the whole server",
		icon = "🎪",
		storm = "Candy",
		suggested = 129,
	},
	SummonGalaxy = {
		id = 0,
		name = "Summon Void Night",
		desc = "The next night opens the Void, for the whole server",
		icon = "🌌",
		storm = "Galaxy",
		suggested = 249,
	},
}

-- Códigos canjeables. cash = minutos de ingresos (con un mínimo).
Config.Codes = {
	DONTMOVE = { minutes = 10, floor = 250 },
	NINEPM = { minutes = 20, floor = 500 },
	DCUK = { minutes = 15, floor = 400 },
	-- Secreto: la primera letra de cada página del almanaque. No lo publiques, deja que lo descubran.
	WEDREWTHEEYE = { minutes = 45, floor = 5000 },
	-- Y el del tercer libro, el que escribe Rose.
	NOWDRAWADOOR = { minutes = 60, floor = 25000 },
}

-- Texturas propias (assets/textures). A 0, el juego usa los materiales y las partículas que trae Roblox.
-- «python3 tools/roblox.py texturas» las sube y apunta aquí sus números. _n es el relieve; Fx_, las partículas.
Config.Textures = {
	Planks = 0,
	Planks_n = 0,
	Wood = 0,
	Wood_n = 0,
	Bark = 0,
	Bark_n = 0,
	Leaves = 0,
	Leaves_n = 0,
	Grass = 0,
	Grass_n = 0,
	Earth = 0,
	Earth_n = 0,
	Gravel = 0,
	Gravel_n = 0,
	Stone = 0,
	Stone_n = 0,
	Rock = 0,
	Rock_n = 0,
	Brick = 0,
	Brick_n = 0,
	Shingles = 0,
	Shingles_n = 0,
	Iron = 0,
	Iron_n = 0,
	Tin = 0,
	Tin_n = 0,
	Rust = 0,
	Rust_n = 0,
	Burlap = 0,
	Burlap_n = 0,
	Fur = 0,
	Fur_n = 0,
	Straw = 0,
	Straw_n = 0,
	Plaster = 0,
	Plaster_n = 0,
	Paint = 0,
	Paint_n = 0,
	Paper = 0,
	Paper_n = 0,
	Rope = 0,
	Rope_n = 0,
	Fx_Feather = 0,
	Fx_Flame = 0,
	Fx_Ink = 0,
	Fx_Leaf = 0,
	Fx_Ring = 0,
	Fx_Scrap = 0,
	Fx_Smoke = 0,
	Fx_Spark = 0,
	Fx_Wind = 0,
}

-- Sonidos propios: sube los archivos de la carpeta "audio" y pega aquí su número. Mientras valgan 0,
-- el juego usa sonidos que ya vienen con Roblox (o silencio, si no hay equivalente).
Config.Sounds = {
	Music = 0,
	Wind = 0,
	Siren = 0,
	Hook = 0,
	Reel = 0,
	Perfect = 0,
	Snap = 0,
	Cash = 0,
	Catch = 0,
	RareCatch = 0,
	Upgrade = 0,
	Thunder = 0,
	Yank = 0,
	Click = 0,
	-- Terror
	Night = 0,
	Heartbeat = 0,
	Whisper = 0,
	Stir = 0,
	Open = 0,
	Scare = 0,
	LightsOut = 0,
	Dawn = 0,
	-- Almanaque
	Radio = 0,
	Page = 0,
	Goat = 0,
	Growl = 0,
	Giggle = 0,
	Tick = 0,
	Lullaby = 0,
	Buzz = 0,
	-- La casa
	Creak = 0,
	Stair = 0,
	Tally = 0,
}

-- Insignias. Créalas en Creator Hub (nombres, textos e imágenes en marketing/insignias), copia aquí su número
-- y se dan solas.
Config.Badges = {
	FirstPull = 0, -- "Mine Now": arranca algo del tornado
	FirstNight = 0, -- "Is It Morning?": sobrevive una noche
	WeekOfNights = 0, -- "Seven in a Row": siete noches seguidas
	DangerTen = 0, -- "It Learned to Pretend": llega a peligro 10
	KnowsYourName = 0, -- "It Knows Your Name": llega a peligro 30
	Hollow = 0, -- "Still Hollow": derribad a The Hollow
	EightDrawings = 0, -- "All Eight": los ocho dibujos de la casa
	LastPage = 0, -- "The Last Page": termina el almanaque
	RoseIsHome = 0, -- "Rose Is Home"
	EverybodyIsHome = 0, -- "Everybody Is Home"
}

-- Mundo (studs)
Config.FieldRadius = 160
Config.YardRadius = 200
Config.YardSize = 56
Config.WalkSpeed = 24
Config.CarrySpeed = 20

-- Los primeros enganches de una partida nueva no se pueden romper.
Config.SafeCatches = 3

Config.StartSlots = 8
Config.MaxSlots = 24
Config.OfflineRate = 0.35
Config.OfflineHours = 8
Config.FriendBonus = 0.1
Config.MaxFriendBonus = 0.4

return Config
