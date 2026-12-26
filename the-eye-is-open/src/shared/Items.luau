--!strict
-- Catálogo de objetos. Para añadir uno: modelo en bake/ItemModels.luau y una línea aquí.
-- band = altura dentro del tornado (1 abajo, 6 en la corona); chance = peso dentro de su banda.

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
export type ItemDef = {
	id: string,
	name: string,
	band: number,
	rarity: Rarity,
	weight: number,
	income: number,
	chance: number,
	order: number,
}

local Horror = require(script.Parent.Horror)

local Items = {}

Items.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
Items.RarityRank = {} :: { [string]: number }
for i, r in Items.RarityOrder do
	Items.RarityRank[r] = i
end

Items.RarityColor = {
	Common = Color3.fromHex("DDD0B0"),
	Uncommon = Color3.fromHex("A9C95E"),
	Rare = Color3.fromHex("7DB7D6"),
	Epic = Color3.fromHex("B48FD0"),
	Legendary = Color3.fromHex("F2B632"),
	Mythic = Color3.fromHex("EE8AA0"),
	Secret = Color3.fromHex("8FE0CC"),
} :: { [string]: Color3 }

local rows: { { any } } = {
	-- id, nombre, banda, rareza, peso, ingreso/s, probabilidad
	{ "Duck", "Quackers", 1, "Common", 4, 1, 30 },
	{ "Cone", "Coney", 1, "Common", 6, 1.5, 26 },
	{ "Gnome", "Gnorman", 1, "Common", 8, 2, 20 },
	{ "Mailbox", "Mailvin", 1, "Common", 10, 2.5, 14 },
	{ "Toilet", "Flushy", 1, "Uncommon", 13, 3.5, 8 },
	{ "Cart", "Carty", 1, "Uncommon", 16, 5, 4 },

	{ "Chicken", "Cluckster", 2, "Uncommon", 24, 8, 30 },
	{ "Trampoline", "Boingo", 2, "Uncommon", 32, 10, 25 },
	{ "Fridge", "Chillbert", 2, "Uncommon", 42, 13, 20 },
	{ "Cow", "Moonado", 2, "Rare", 54, 17, 13 },
	{ "Vending", "Snackson", 2, "Rare", 68, 23, 8 },
	{ "Bathtub", "Tubbington", 2, "Rare", 85, 32, 4 },

	{ "Sofa", "Couchy", 3, "Rare", 125, 50, 30 },
	{ "Outhouse", "Sir Stinks", 3, "Rare", 165, 64, 25 },
	{ "HotDog", "Frank", 3, "Rare", 215, 82, 20 },
	{ "Piano", "Mozzart", 3, "Epic", 280, 108, 13 },
	{ "PhoneBooth", "Ring-a-Ding", 3, "Epic", 360, 145, 8 },
	{ "Tractor", "Tractina", 3, "Epic", 450, 200, 4 },

	{ "PoliceCar", "Officer Vroom", 4, "Epic", 650, 340, 30 },
	{ "Shark", "Finn", 4, "Epic", 850, 430, 25 },
	{ "IceCreamTruck", "Scoops", 4, "Epic", 1100, 550, 20 },
	{ "Balloon", "Puff", 4, "Epic", 1450, 720, 13 },
	{ "Bus", "Buster", 4, "Legendary", 1900, 980, 8 },
	{ "Helicopter", "Choppy", 4, "Legendary", 2400, 1350, 4 },

	{ "Submarine", "Subby", 5, "Legendary", 3500, 2400, 30 },
	{ "Rocket", "Blasty", 5, "Legendary", 4600, 3100, 25 },
	{ "Rex", "Rexy", 5, "Legendary", 6000, 4000, 20 },
	{ "FerrisWheel", "Wheelma", 5, "Legendary", 7800, 5200, 13 },
	{ "PirateShip", "Captain Plank", 5, "Mythic", 10000, 7000, 8 },
	{ "Moai", "Big Rocky", 5, "Mythic", 13000, 9800, 4 },

	{ "Volcano", "Lavanda", 6, "Mythic", 19000, 17000, 34 },
	{ "Castle", "King Keep", 6, "Mythic", 25000, 23000, 27 },
	{ "UFO", "Zorp", 6, "Mythic", 33000, 32000, 20 },
	{ "Moon", "Luna", 6, "Mythic", 45000, 46000, 13 },
	{ "Throne", "The Golden Throne", 6, "Secret", 65000, 95000, 5 },
	{ "TornadoJr", "Tornado Jr.", 6, "Secret", 90000, 250000, 1 },
}

Items.List = {} :: { ItemDef }
Items.ById = {} :: { [string]: ItemDef }
Items.ByBand = {} :: { [number]: { ItemDef } }

for order, row in rows do
	local def: ItemDef = {
		id = row[1],
		name = row[2],
		band = row[3],
		rarity = row[4],
		weight = row[5],
		income = row[6],
		chance = row[7],
		order = order,
	}
	table.insert(Items.List, def)
	Items.ById[def.id] = def
	Items.ByBand[def.band] = Items.ByBand[def.band] or {}
	table.insert(Items.ByBand[def.band], def)
end

Items.BandCount = #Items.ByBand

-- Tamaños: los raros son enormes, pesan más y dan más.
export type SizeDef = { name: string, scale: number, income: number, weight: number }
Items.Sizes = {
	{ name = "", scale = 1, income = 1, weight = 1 },
	{ name = "Giant", scale = 1.45, income = 3, weight = 2 },
	{ name = "Colossal", scale = 2, income = 10, weight = 4 },
} :: { SizeDef }

-- Variantes que dejan las tormentas especiales y los rayos.
export type VariantDef = { id: string, name: string, mult: number, color: Color3, material: string, blend: number }
Items.Variants = {
	Golden = {
		id = "Golden",
		name = "Golden",
		mult = 2,
		color = Color3.fromHex("FFC21A"),
		material = "SmoothPlastic",
		blend = 0.85,
	},
	Frozen = {
		id = "Frozen",
		name = "Frozen",
		mult = 2,
		color = Color3.fromHex("A5E8FF"),
		material = "Ice",
		blend = 0.65,
	},
	Molten = {
		id = "Molten",
		name = "Molten",
		mult = 2,
		color = Color3.fromHex("FF5A1F"),
		material = "SmoothPlastic",
		blend = 0.65,
	},
	Charged = {
		id = "Charged",
		name = "Charged",
		mult = 3,
		color = Color3.fromHex("FFF45C"),
		material = "Neon",
		blend = 0.55,
	},
	Candy = {
		id = "Candy",
		name = "Candy",
		mult = 3,
		color = Color3.fromHex("FF8AD0"),
		material = "SmoothPlastic",
		blend = 0.6,
	},
	Cosmic = {
		id = "Cosmic",
		name = "Cosmic",
		mult = 6,
		color = Color3.fromHex("6A3DFF"),
		material = "Neon",
		blend = 0.6,
	},
} :: { [string]: VariantDef }
Items.VariantOrder = { "Golden", "Frozen", "Molten", "Charged", "Candy", "Cosmic" }

Items.MaxStars = 5

-- Un objeto guardado: k = tipo, v = variante, s = tamaño (1..3), r = estrellas de rescate.
export type Owned = { uid: number, k: string, v: string?, s: number, r: number }

function Items.displayName(kind: string, variant: string?, size: number?): string
	local def = Items.ById[kind]
	local name = if def then def.name else kind
	local sizeName = Items.Sizes[size or 1].name
	if sizeName ~= "" then
		name = sizeName .. " " .. name
	end
	if variant and Items.Variants[variant] then
		name = Items.Variants[variant].name .. " " .. name
	end
	return name
end

-- El nombre que se ve: el de un impostor nunca está bien escrito.
function Items.nameOf(rec: any): string
	local name = Items.displayName(rec.k, rec.v, rec.s)
	return if rec.mimic then Horror.wrongName(name, rec.mimic) else name
end

-- Lo que merece que todo el servidor levante la vista.
function Items.isSpecial(item: { k: string, v: string?, s: number }): boolean
	local def = Items.ById[item.k]
	return def.rarity == "Secret" or (def.band >= 5 and (item.s == 3 or item.v == "Cosmic" or item.v == "Golden"))
end

return Items
