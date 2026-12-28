--!strict
-- El periódico de la mañana: tres titulares sobre lo que ha pasado esta noche, con nombres y apellidos.
-- Nunca se ríe de nadie por perder: se ríe con él. Lo que sobra se llena con anuncios por palabras.
local Sessions = require(script.Parent.Sessions)

local Paper = {}
local dice = Random.new()

type Story = { key: string, least: number, worth: number, lines: { string } }
-- least: a partir de cuántas es noticia. worth: lo jugosa que es. %s es el nombre y %d, cuántas.
local STORIES: { Story } = {
	{
		key = "wakes",
		least = 1,
		worth = 3,
		lines = {
			"%s WOKE THE EYE (x%d). THE EYE DECLINED TO COMMENT",
			"WHO WOKE IT? IT WAS %s. x%d. WE CHECKED",
		},
	},
	{
		key = "flights",
		least = 1,
		worth = 3.2,
		lines = {
			"%s SEEN FLYING OVER FARM (x%d). NO TICKET",
			"LOCAL PILOT %s HAS NO PLANE. FLIGHTS: %d",
		},
	},
	{
		key = "still",
		least = 2,
		worth = 2.4,
		lines = {
			"NEW STATUE IN FIELD TURNS OUT TO BE %s (x%d)",
			"%s DID NOT MOVE. TWICE THE HERO. x%d",
		},
	},
	{
		key = "pulls",
		least = 4,
		worth = 1.2,
		lines = {
			"%s PULLED %d THINGS OUT OF THE SKY. BACK HURTS",
			"SKY MISSING SEVERAL ITEMS. %s HAS ALL %d",
		},
	},
	{
		key = "fooled",
		least = 1,
		worth = 5,
		lines = {
			'%s BRINGS HOME A "DUKC" (x%d). LIGHTS OUT',
			"%s DOES NOT READ LABELS. x%d",
		},
	},
	{
		key = "spotted",
		least = 1,
		worth = 3,
		lines = { "%s READS LABELS. FAKES CAUGHT: %d" },
	},
	{
		key = "chores",
		least = 1,
		worth = 2.6,
		lines = {
			"%s DID THE CHORES (x%d). MOTHER PROUD",
			"CHORES DONE AT MIDNIGHT BY %s (x%d). NOBODY ASKED",
		},
	},
	{
		key = "drawers",
		least = 3,
		worth = 1,
		lines = { "%s WENT THROUGH SOMEBODY ELSE'S DRAWERS. ALL %d" },
	},
	{
		key = "eights",
		least = 1,
		worth = 6,
		lines = { '"EIGHT," SAYS MOTHER. %s WAS THERE. TIMES: %d' },
	},
	{
		key = "bigones",
		least = 1,
		worth = 5,
		lines = { "%s AND FRIENDS PULL DOWN THE HOLLOW. x%d. STILL HOLLOW" },
	},
	{
		key = "assists",
		least = 2,
		worth = 2.2,
		lines = { "%s HOLDS EVERYBODY'S ROPE (x%d)" },
	},
	{
		key = "perfect",
		least = 10,
		worth = 1.1,
		lines = { "%s LETS GO AT EXACTLY THE RIGHT TIME. x%d" },
	},
}
local ADS = {
	"LOST: ONE DOLL. SHE IS NOT LOST, SHE IS JUST OUT",
	"FOR SALE: TOILET. SLIGHTLY FLOWN",
	"FOUND: A SHOE. WE HAVE SIX NOW",
	"WEATHER: CLEAR UNTIL NINE. THEN NOT",
	"MISSING: MAIN STREET",
	"COW NAMED SUSAN LANDS SAFELY. WILL NOT SAY WHERE SHE WAS",
	"FARM HAS THREE SCARECROWS, INSISTS FARMER",
	"WANTED: BIGGER ROPE",
	"DUCK RETURNS FROM STORM. SAME DUCK, SAYS DUCK",
	"SCHOOL CLOSED TODAY. ALSO SINCE 1964",
	"PIANO FALLS FROM SKY IN TUNE",
	"HEN DENIES BEING GOLDEN",
}

-- Una sola vez no se cuenta: "x1" no es noticia.
local function print_(line: string, name: string, n: number): string
	if n == 1 then
		line = string.gsub(string.gsub(line, " %(x%%d%)", ""), "%. x%%d", "")
	end
	return string.format(line, name, n)
end

type Headline = { worth: number, text: string, who: Player? }

function Paper.write(): { string }
	local found: { Headline } = {}
	local people, taken = 0, 0
	for player, session in Sessions.all do
		people += 1
		taken += if (session.tally.flights or 0) > 0 then 1 else 0
		local name = string.upper(player.DisplayName)
		for _, story in STORIES do
			local n = session.tally[story.key] or 0
			if n >= story.least then
				local line = story.lines[dice:NextInteger(1, #story.lines)]
				table.insert(found, {
					worth = story.worth * (1 + math.log(n / story.least + 0.5)) * dice:NextNumber(0.8, 1.25),
					text = print_(line, name, n),
					who = player,
				})
			end
		end
		local prize = session.prize
		if prize then
			table.insert(found, {
				worth = 1.6 + math.min(4, math.log10(math.max(10, prize.value)) / 2),
				text = string.format(
					"%s BROUGHT HOME: %s. NEIGHBORS PRETEND NOT TO LOOK",
					name,
					string.upper(prize.name)
				),
				who = player,
			})
		end
	end
	if people > 1 and taken == people then
		table.insert(found, { worth = 7, text = "ENTIRE FARM SEEN LEAVING BY AIR", who = nil })
	elseif people > 1 and taken == 0 then
		table.insert(found, { worth = 4, text = "NOBODY WAS TAKEN LAST NIGHT. FARM SUSPICIOUS", who = nil })
	end
	table.sort(found, function(a: Headline, b: Headline)
		return a.worth > b.worth
	end)
	-- Primero, uno por persona: que salga cuanta más gente, mejor. Después, lo que quede.
	local lines: { string }, named: { [Player]: boolean } = {}, {}
	for pass = 1, 2 do
		for _, one in found do
			local again = one.who ~= nil and named[one.who] == true
			if #lines < 3 and not table.find(lines, one.text) and (again == (pass == 2)) then
				table.insert(lines, one.text)
				if one.who then
					named[one.who] = true
				end
			end
		end
	end
	-- Siempre hay sitio para un anuncio, y si la noche ha sido tranquila, para más.
	if #lines == 3 and people < 3 then
		table.remove(lines)
	end
	while #lines < 3 do
		local ad = ADS[dice:NextInteger(1, #ADS)]
		if not table.find(lines, ad) then
			table.insert(lines, ad)
		end
	end
	return lines
end

-- Lo mejor que ha llegado a casa esta noche.
function Paper.prize(session: Sessions.Session, name: string, value: number)
	local best = session.prize
	if not best or value > best.value then
		session.prize = { value = value, name = name }
	end
end

return Paper
