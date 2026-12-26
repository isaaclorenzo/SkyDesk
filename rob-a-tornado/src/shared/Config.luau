--!strict
-- Todo lo que quizá quieras tocar está aquí.
-- Los identificadores a 0 están desactivados: su botón no aparece hasta que pongas el tuyo.

local Config = {}

Config.GameName = "Rob a Tornado"
Config.Version = "1.0"
Config.DataStoreName = "RobATornado_v1"
Config.MaxPlayers = 8

-- Identificador de tu grupo de Roblox (premio por unirse). 0 = desactivado.
Config.GroupId = 0

-- Pases (Creator Hub > tu juego > Monetization > Passes). El precio se pone allí; "suggested" es orientativo.
Config.Passes = {
	DoubleCash = { id = 0, name = "2x Cash", desc = "Double money from everything, forever.", icon = "💰", suggested = 299 },
	SteadyHands = { id = 0, name = "Steady Hands", desc = "Your rope heats up 35% slower.", icon = "🧤", suggested = 149 },
	BigBackpack = { id = 0, name = "Big Backpack", desc = "Carry 2 things at once.", icon = "🎒", suggested = 199 },
	StormRadar = { id = 0, name = "Storm Radar", desc = "Points at the best thing you can grab right now.", icon = "📡", suggested = 99 },
	VIP = { id = 0, name = "VIP Chaser", desc = "+25% cash, gold rope and a VIP tag.", icon = "👑", suggested = 249 },
}

-- Productos de desarrollador (se pueden comprar varias veces).
Config.Products = {
	CashSmall = { id = 0, name = "Pile of Cash", desc = "30 minutes of income", icon = "💵", minutes = 30, floor = 1500, suggested = 49 },
	CashMedium = { id = 0, name = "Truck of Cash", desc = "3 hours of income", icon = "🚚", minutes = 180, floor = 12000, suggested = 149 },
	CashLarge = { id = 0, name = "Storm of Cash", desc = "12 hours of income", icon = "🌪️", minutes = 720, floor = 75000, suggested = 399 },
	SummonFire = { id = 0, name = "Summon Firenado", desc = "Next storm is a Firenado for the whole server", icon = "🔥", storm = "Fire", suggested = 79 },
	SummonIce = { id = 0, name = "Summon Blizzard", desc = "Next storm is a Blizzard for the whole server", icon = "❄️", storm = "Ice", suggested = 79 },
	SummonCandy = { id = 0, name = "Summon Candy Twister", desc = "Next storm is a Candy Twister for the whole server", icon = "🍭", storm = "Candy", suggested = 129 },
	SummonGalaxy = { id = 0, name = "Summon Galaxy Storm", desc = "Next storm is a Galaxy Storm for the whole server", icon = "🌌", storm = "Galaxy", suggested = 249 },
}

-- Códigos canjeables. cash = minutos de ingresos (con un mínimo).
Config.Codes = {
	TWISTER = { minutes = 10, floor = 250 },
	MOONADO = { minutes = 20, floor = 500 },
	QUACK = { minutes = 15, floor = 400 },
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
