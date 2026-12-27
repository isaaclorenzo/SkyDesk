--!strict
-- Ninguna noche se repite. Cada una se monta con cuatro capas:
--   1. qué anda suelto            (Almanac.Omens)
--   2. qué se ha tragado el tornado (Hauls)
--   3. qué pasa a la una de la madrugada (Hours)
--   4. en qué papel se imprime     (Papers, y el tipo de tormenta)
-- La partida de cada jugador recuerda lo que ya ha vivido, así que tampoco se repite al cambiar de servidor.
-- Solo datos y funciones puras.
local Almanac = require(script.Parent.Almanac)
local Items = require(script.Parent.Items)

local Nights = {}

---------------------------------------------------------------- Lo que se ha tragado
export type Haul = { id: string, icon: string, title: string, radio: string, items: { string } }
Nights.Hauls = {
	{
		id = "Zoo",
		icon = "🦖",
		title = "IT ATE A ZOO",
		radio = "It crossed the zoo this afternoon.",
		items = { "Duck", "Chicken", "Cow", "HotDog", "Shark", "Rex" },
	},
	{
		id = "Bathroom",
		icon = "🚽",
		title = "IT ATE EVERY BATHROOM",
		radio = "Every bathroom in town is missing.",
		items = { "Duck", "Toilet", "Bathtub", "Outhouse", "Submarine" },
	},
	{
		id = "Highway",
		icon = "🚧",
		title = "IT ATE THE HIGHWAY",
		radio = "The highway is closed. The highway is gone.",
		items = { "Cone", "Cart", "Vending", "Tractor", "PoliceCar", "Bus", "Rocket" },
	},
	{
		id = "Fair",
		icon = "🎡",
		title = "IT ATE THE COUNTY FAIR",
		radio = "The county fair has left early.",
		items = { "Gnome", "Trampoline", "HotDog", "IceCreamTruck", "Balloon", "FerrisWheel" },
	},
	{
		id = "Street",
		icon = "📬",
		title = "IT ATE MAIN STREET",
		radio = "There will be no mail on Main Street.",
		items = { "Mailbox", "Vending", "PhoneBooth", "PoliceCar", "Bus", "Castle" },
	},
	{
		id = "Coast",
		icon = "🏴‍☠️",
		title = "IT ATE THE COAST",
		radio = "The sea is a little lower today.",
		items = { "Duck", "Bathtub", "HotDog", "Shark", "Submarine", "PirateShip", "Moon" },
	},
	{
		id = "House",
		icon = "🛋️",
		title = "IT ATE SOMEBODY'S HOUSE",
		radio = "If this is your sofa, please call.",
		items = { "Gnome", "Fridge", "Sofa", "Piano", "Balloon", "Castle" },
	},
	{
		id = "Museum",
		icon = "🗿",
		title = "IT ATE A MUSEUM",
		radio = "The museum asks for its dinosaur back.",
		items = { "Mailbox", "Trampoline", "Piano", "Helicopter", "Rex", "Moai", "Volcano" },
	},
	{
		id = "Sky",
		icon = "🛸",
		title = "IT ATE THE SKY",
		radio = "All flights are cancelled. So is the moon.",
		items = { "Cone", "Chicken", "PhoneBooth", "Balloon", "Helicopter", "Rocket", "UFO", "Moon" },
	},
} :: { Haul }
Nights.HaulById = {} :: { [string]: Haul }
for _, haul in Nights.Hauls do
	Nights.HaulById[haul.id] = haul
end

-- Cuánto más sale algo la noche que le toca. Abajo, dos de cada tres cosas son del tema: se tiene que ver de lejos.
-- Arriba, donde está el dinero, sube menos, y lo secreto nada: el tema no regala fortunas.
local SHARE = 0.66
function Nights.boost(haul: Haul?, def: Items.ItemDef): number
	if not haul or def.rarity == "Secret" or not table.find(haul.items, def.id) then
		return 1
	end
	if def.band > 3 then
		return if def.chance >= 13 then 6 else 3
	end
	local mine, rest = 0, 0
	for _, other in Items.ByBand[def.band] do
		if table.find(haul.items, other.id) then
			mine += other.chance
		else
			rest += other.chance
		end
	end
	return math.max(1, SHARE / (1 - SHARE) * rest / mine)
end

---------------------------------------------------------------- La una de la madrugada
export type Hour = { id: string, icon: string, title: string, rule: string, gentle: boolean? }
Nights.HourAt = 150 -- segundo del ciclo: la una en punto
Nights.HourLength = 28
Nights.Hours = {
	{
		id = "Quiet",
		icon = "🤫",
		title = "THE WIND HOLDS ITS BREATH",
		rule = "It can't hear you. PULL!",
		gentle = true,
	},
	{ id = "Shower", icon = "☔", title = "IT'S DROPPING THINGS", rule = "Run and grab them", gentle = true },
	{ id = "Gold", icon = "✨", title = "SOMETHING IS GLITTERING", rule = "There is gold in the wind", gentle = true },
	{
		id = "Nightmare",
		icon = "👁️",
		title = "THE EYE IS DREAMING",
		rule = "It opens twice, noise or no noise. Don't move",
	},
	{
		id = "RollCall",
		icon = "🪣",
		title = "ROLL CALL",
		rule = "Everyone to the well. The more of you, the more it pays",
	},
	{
		id = "Thunder",
		icon = "⚡",
		title = "THE SKY IS ANGRY",
		rule = "Lightning everywhere. Charged things are worth more",
	},
	{
		id = "Bell",
		icon = "🔔",
		title = "THE BELL RINGS BY ITSELF",
		rule = "Everything that walks goes home. For a while",
	},
	{
		id = "Toys",
		icon = "🎁",
		title = "WALT LEFT HIS TOYS OUT",
		rule = "Six golden toys. Three are mimics. Read the names",
	},
	{
		id = "Float",
		icon = "🎈",
		title = "THE GROUND LETS GO",
		rule = "Jump! There are stars up there to grab",
		gentle = true,
	},
	{
		id = "Hopscotch",
		icon = "🖍️",
		title = "THE HOPSCOTCH IS GLOWING",
		rule = "Step on the eight squares, in order. Yes, the eighth too",
		gentle = true,
	},
} :: { Hour }
Nights.Float = { Gravity = 60, Jump = 26 } -- lo que pesa la gente, y lo que salta, cuando el suelo la suelta
Nights.HourById = {} :: { [string]: Hour }
for _, hour in Nights.Hours do
	Nights.HourById[hour.id] = hour
end

---------------------------------------------------------------- Papel
-- Solo para la tormenta normal: las especiales ya tienen el suyo. Los colores, en Ink.
Nights.Papers = { "Sepia", "Moss", "Newsprint", "Lilac", "Seafoam" }

---------------------------------------------------------------- El cuaderno de cada jugador
export type Book = {
	count: { [string]: number }, -- veces que ha vivido cada cosa
	last: { [string]: { string } }, -- las últimas de cada capa, la más reciente al final
	mixes: { string }, -- combinaciones completas ya vividas
}
export type Plan = { omen: string, haul: string, hour: string, paper: string }

-- Cuántas noches tienen que pasar, como poco, para que algo pueda volver.
Nights.Gap = { omen = 5, haul = 4, hour = 3, paper = 2 } :: { [string]: number }
local MIXES = 800

function Nights.blank(): Book
	return { count = {}, last = {}, mixes = {} }
end

function Nights.mix(plan: { omen: string, haul: string, hour: string }): string
	return plan.omen:sub(1, 3) .. plan.haul:sub(1, 2) .. plan.hour:sub(1, 2)
end

function Nights.remember(book: Book, plan: Plan)
	for layer, id in plan :: any do
		local key = layer .. ":" .. id
		book.count[key] = (book.count[key] or 0) + 1
		local last = book.last[layer] or {}
		book.last[layer] = last
		table.insert(last, id)
		if #last > Nights.Gap[layer] then
			table.remove(last, 1)
		end
	end
	table.insert(book.mixes, Nights.mix(plan))
	if #book.mixes > MIXES then
		table.remove(book.mixes, 1)
	end
end

-- Lo que cuesta repetir algo, sumando a todos los presentes: lo de anoche, muchísimo; lo de hace poco, bastante;
-- y a igualdad, sale lo que menos veces se haya visto.
local function cost(layer: string, id: string, books: { Book }): number
	local total = 0
	for _, book in books do
		total += book.count[layer .. ":" .. id] or 0
		local last = book.last[layer] or {}
		for i, seen in last do
			if seen == id then
				total += if i == #last then 1e6 else 100 * i
			end
		end
	end
	return total
end

local function cheapest(list: { any }, price: (any) -> number, random: Random): any
	local best, least = {}, math.huge
	for _, entry in list do
		local value = price(entry)
		if value < least then
			best, least = { entry }, value
		elseif value == least then
			table.insert(best, entry)
		end
	end
	return best[random:NextInteger(1, #best)]
end

Nights.forced = nil :: string? -- para las pruebas: obliga a que salga esta noche

-- seen y met son de quien más noches lleva: las criaturas nuevas se presentan primero y de una en una.
function Nights.plan(books: { Book }, seen: number, met: { [string]: boolean }, random: Random): Plan
	local pool: { string }, fresh: { string } = {}, {}
	for _, omen in Almanac.Omens do
		-- La noche normal es solo para empezar.
		if omen.seen <= seen and (omen.id ~= "Plain" or seen == 0) then
			local new = 0
			for _, id in omen.creatures do
				new += if met[id] then 0 else 1
			end
			if new <= 1 then
				table.insert(pool, omen.id)
			end
			if new == 1 and #omen.creatures == 1 then
				table.insert(fresh, omen.id)
			end
		end
	end
	local omen: string = Nights.forced
		or cheapest(pool, function(id: string)
			return cost("omen", id, books) - (if table.find(fresh, id) then 5000 else 0)
		end, random)

	-- Tema y sorpresa se eligen juntos, para que la mezcla completa sea nueva.
	local known: { [string]: number } = {} -- cuántos de los presentes la han vivido ya
	for _, book in books do
		for _, mix in book.mixes do
			known[mix] = (known[mix] or 0) + 1
		end
	end
	local pairs_: { { haul: string, hour: string } } = {}
	for _, haul in Nights.Hauls do
		for _, hour in Nights.Hours do
			if hour.gentle or seen > 0 then
				table.insert(pairs_, { haul = haul.id, hour = hour.id })
			end
		end
	end
	local pair = cheapest(pairs_, function(entry: any)
		return cost("haul", entry.haul, books)
			+ cost("hour", entry.hour, books)
			+ (known[Nights.mix({ omen = omen, haul = entry.haul, hour = entry.hour })] or 0) * 1e4
	end, random)
	local paper = cheapest(Nights.Papers, function(id: string)
		return cost("paper", id, books)
	end, random)
	return { omen = omen, haul = pair.haul, hour = pair.hour, paper = paper }
end

return Nights
