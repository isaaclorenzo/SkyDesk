--!strict
-- El almanaque: la historia, las criaturas y lo que promete cada noche. Solo datos y funciones puras.
--
-- LA HISTORIA. Lo que se escribe en el almanaque, ocurre. Hace sesenta años, los ocho niños de las ocho parcelas
-- dibujaron un ojo para que alguien los cuidara de noche, y debajo escribieron: «Si algo se mueve de noche,
-- ponlo a salvo». El Ojo no caza: obedece. Todas las criaturas son dibujos de aquellos niños, y la regla
-- de cada una sale de la frase, mal escrita, que le pusieron debajo. Todas menos una: a Ella no la dibujó nadie.
-- Volvió de la cosecha, encontró las camas vacías, y desde entonces cuenta.
local Almanac = {}

---------------------------------------------------------------- Criaturas
export type Creature = {
	id: string,
	name: string,
	icon: string,
	model: string?, -- plantilla de ReplicatedStorage.Monsters
	by: string, -- quién la dibujó
	wrote: string, -- lo que escribió debajo
	rule: string, -- qué hacer, en una frase corta y en mayúsculas
	how: string, -- por qué, para quien quiera leer más
	taken: string, -- titular cuando te lleva
	tip: string, -- y cómo evitarlo la próxima vez
}
Almanac.Creatures = {
	{
		id = "Eye",
		name = "The Eye",
		icon = "👁️",
		by = "Drawn by all eight of us",
		wrote = "If anything moves at night, keep it safe.",
		rule = "WHEN IT OPENS, DON'T MOVE",
		how = "Pulling makes noise. Noise wakes it. It can only see things that move.",
		taken = "IT SAW YOU MOVE",
		tip = "When the Eye opens: stop, let go, wait",
	},
	{
		id = "Scarecrow",
		name = "Tom's Scarecrows",
		icon = "🌾",
		model = "Scarecrow",
		by = "Drawn by Tom, age 9",
		wrote = "Guard the field. Don't let anyone see you walk.",
		rule = "DON'T LOOK AWAY",
		how = "They only walk while nobody is watching. Keep them on your screen.",
		taken = "YOU LOOKED AWAY",
		tip = "Keep the scarecrow on your screen",
	},
	{
		id = "Mimic",
		name = "Walt's Mimics",
		icon = "🎁",
		by = "Drawn by Walt, age 6",
		wrote = "Make moor toys. Spell there names nice.",
		rule = "NAME SPELLED WRONG? DROP IT",
		how = "Read the name of what you carry. Walt could not spell, so his toys can't either.",
		taken = "THAT WAS NOT REAL",
		tip = "Read the name before you take it home",
	},
	{
		id = "Goat",
		name = "June's Goat",
		icon = "🐐",
		model = "Goat",
		by = "Drawn by June, age 7",
		wrote = "Call us in for supper. If we answer, come and get us.",
		rule = "WHEN IT CALLS, LET GO OF THE ROPE",
		how = "It rings its bell and calls your name. Anyone still pulling has answered.",
		taken = "YOU ANSWERED THE GOAT",
		tip = "When the bell rings, stop pulling until it's quiet",
	},
	{
		id = "Lantern",
		name = "Etta's Night Light",
		icon = "🏮",
		model = "Lantern",
		by = "Drawn by Etta, age 5",
		wrote = "A light so no one is alone. Give them presents.",
		rule = "TAKE THE GIFT WHILE THE LIGHT IS OUT",
		how = "Real lamps never move. This one leaves a gift underneath and waits. Go in when it goes dark.",
		taken = "THAT WAS NOT YOUR LAMP",
		tip = "Only go near it while its light is out",
	},
	{
		id = "Dog",
		name = "Pearl's Dog",
		icon = "🐕",
		model = "Dog",
		by = "Drawn by Pearl, age 8",
		wrote = "A dog for Rose. He is shy. Don't stare at him.",
		rule = "DON'T STARE AT IT",
		how = "It sits between you and the storm. Look up, look past it, but never look at it for long.",
		taken = "YOU STARED TOO LONG",
		tip = "Turn your camera away from the dog",
	},
	{
		id = "Doll",
		name = "Sam's Doll",
		icon = "🪆",
		model = "Doll",
		by = "Drawn by Sam, age 4",
		wrote = "She never wants to be put down.",
		rule = "GIVE HER TO SOMEONE, OR TO THE WELL",
		how = "Touch another player to pass her on. The well will take her too. Your yard won't help.",
		taken = "SHE WANTED TO BE HELD",
		tip = "Touch a friend or run to the well before time runs out",
	},
	{
		id = "Noon",
		name = "Miss Noon",
		icon = "🕛",
		model = "Noon",
		by = "Drawn by Rose, age 8. After she was gone",
		wrote = "there's no school up here so i drew one. it's rude to walk away",
		rule = "ANSWER HER. DON'T WALK AWAY",
		how = "She asks one question. Everything you need to know is on your screen or in this book.",
		taken = "WRONG ANSWER",
		tip = "Take your time, read all three answers, and stay close",
	},
	{
		id = "Extra",
		name = "The Extra One",
		icon = "👥",
		model = "Extra",
		by = "Drawn by Walt, age 6, on a bad night",
		wrote = "Make one moor of us, so she counts rite.",
		rule = "FRIEND'S NAME SPELLED WRONG? KEEP YOUR LIGHT ON IT",
		how = "It looks like somebody who is here tonight. It has no hook, its legs don't move, and Walt still can't spell.",
		taken = "THAT WAS NOT YOUR FRIEND",
		tip = "Read the name over their head. Point your light at it until it comes apart",
	},
	{
		id = "Hollow",
		name = "The Hollow",
		icon = "💀",
		by = "Drawn by Ada, age 10",
		wrote = "Somewhere big enough for everyone it keeps.",
		rule = "EVERYONE PULLS TOGETHER",
		how = "It comes after 4 AM, and everything else hides from it. If it gets away, it takes you all.",
		taken = "THE HOLLOW TOOK YOU",
		tip = "Get everyone on a rope at the same time",
	},
	{
		id = "Mother",
		name = "Mother",
		icon = "🕯️",
		model = "Mother",
		by = "Nobody drew her",
		wrote = "Seven. Seven. Seven.",
		rule = "STEPS ON THE STAIRS? GET IN A BED",
		how = "She lives in the old house and counts the beds all night. Anyone out of bed is not one of hers.",
		taken = "SHE PUT YOU OUT",
		tip = "In the old house, when you hear steps, get in a bed and stay there",
	},
} :: { Creature }

Almanac.ById = {} :: { [string]: Creature }
for _, creature in Almanac.Creatures do
	Almanac.ById[creature.id] = creature
end
-- Los tres espantapájaros son el mismo dibujo.
Almanac.Alias = {
	eye = "Eye",
	scarecrow = "Scarecrow",
	goat = "Goat",
	lantern = "Lantern",
	dog = "Dog",
	doll = "Doll",
	noon = "Noon",
	extra = "Extra",
	hollow = "Hollow",
	mother = "Mother",
} :: { [string]: string }

---------------------------------------------------------------- Noches
-- Qué cambia respecto a una noche normal. Todo es opcional.
export type Mood = {
	noise: number?, -- multiplica el ruido que hacéis
	crows: string?, -- "none" (ninguno) o "all" (los tres desde el principio)
	crowSpeed: number?,
	golden: number?, -- probabilidad de que algo salga dorado
	fog: boolean?,
	blackout: boolean?, -- las parcelas se van quedando sin luz por turnos
	pay: number?, -- multiplica lo que pagas por sobrevivir
}
export type Omen = {
	id: string,
	name: string,
	icon: string,
	seen: number, -- noches vividas a partir de las que puede salir
	creatures: { string },
	mood: Mood,
	radio: string, -- lo que dice la radio al atardecer
	rule: string, -- y lo que hay que saber, en una línea
}
Almanac.Omens = {
	{
		id = "Plain",
		name = "An Ordinary Night",
		icon = "🌙",
		seen = 0,
		creatures = {},
		mood = {},
		radio = "Clear until nine. Then wind. Nothing else is expected.",
		rule = "Pull quietly. If the Eye opens, don't move.",
	},
	{
		id = "Supper",
		name = "Suppertime",
		icon = "🐐",
		seen = 1,
		creatures = { "Goat" },
		mood = { pay = 1.25 },
		radio = "You may hear a bell tonight. You may hear your name. Do not answer.",
		rule = "When the bell rings, let go of the rope.",
	},
	{
		id = "Lamps",
		name = "Borrowed Light",
		icon = "🏮",
		seen = 1,
		creatures = { "Lantern" },
		mood = { pay = 1.25 },
		radio = "Count the lamps on your porch. If there is one more in the field, it is not yours.",
		rule = "Take the gift only while the light is out.",
	},
	{
		id = "Fog",
		name = "Low Cloud",
		icon = "🌫️",
		seen = 1,
		creatures = {},
		mood = { fog = true, noise = 0.6, golden = 0.08, pay = 1.25 },
		radio = "Fog, down to the ground. You won't see it. The good news is, it can hardly hear you.",
		rule = "It's hard to see, but you make less noise.",
	},
	{
		id = "Doll",
		name = "Somebody's Doll",
		icon = "🪆",
		seen = 2,
		creatures = { "Doll" },
		mood = { pay = 1.5 },
		radio = "A child has lost her doll. If you find it, please. Please do not keep it.",
		rule = "Pass her to someone, or throw her in the well.",
	},
	{
		id = "Dog",
		name = "The Dog Is Out",
		icon = "🐕",
		seen = 2,
		creatures = { "Dog" },
		mood = { crows = "none", pay = 1.5 },
		radio = "The scarecrows are staying on their posts tonight. They're afraid of the dog.",
		rule = "Don't stare at the dog. Tonight the scarecrows don't walk.",
	},
	{
		id = "Gold",
		name = "Light Sleeper",
		icon = "✨",
		seen = 2,
		creatures = {},
		mood = { noise = 1.5, golden = 0.16 },
		radio = "Gold in the wind tonight. And a very light sleeper. Tread softly.",
		rule = "Much more gold, but it wakes up easily.",
	},
	{
		id = "Headcount",
		name = "Headcount",
		icon = "👥",
		seen = 3,
		creatures = { "Extra" },
		mood = { pay = 1.5 },
		radio = "If you are out with friends tonight, count them. If you came alone, count anyway.",
		rule = "Name spelled wrong? Keep your light on it.",
	},
	{
		id = "Blackout",
		name = "Power Cut",
		icon = "🔌",
		seen = 3,
		creatures = {},
		mood = { blackout = true, pay = 1.5 },
		radio = "The power company apologises. Lights will go out yard by yard. Go where the light is.",
		rule = "Dark yards are not safe. Run to a lit one.",
	},
	{
		id = "School",
		name = "School Night",
		icon = "🕛",
		seen = 3,
		creatures = { "Noon" },
		mood = { pay = 1.5 },
		radio = "It is a school night. She will ask one question. She is very patient. She is not kind.",
		rule = "Answer her question and don't walk away.",
	},
	{
		id = "Harvest",
		name = "Harvest Crew",
		icon = "🌾",
		seen = 4,
		creatures = {},
		mood = { crows = "all", crowSpeed = 1.15, pay = 1.6 },
		radio = "All hands in the field tonight. All three pairs of them.",
		rule = "All three scarecrows walk from nine o'clock.",
	},
	{
		id = "BadPage",
		name = "A Bad Page",
		icon = "📕",
		seen = 5,
		creatures = { "Goat", "Doll" },
		mood = { pay = 2 },
		radio = "Two drawings on one page. The children were tired. We're sorry.",
		rule = "The goat AND the doll. Let go when it calls.",
	},
	{
		id = "Recess",
		name = "Recess",
		icon = "🔔",
		seen = 6,
		creatures = { "Noon", "Lantern" },
		mood = { golden = 0.06, pay = 2 },
		radio = "The teacher is in the field. So is the lamp. Class is outside tonight.",
		rule = "Answer the teacher. Mind the lamp.",
	},
} :: { Omen }
-- Cuál toca cada noche lo decide Nights.plan.
Almanac.OmenById = {} :: { [string]: Omen }
for _, omen in Almanac.Omens do
	Almanac.OmenById[omen.id] = omen
end

---------------------------------------------------------------- Las páginas de Ada
-- La primera letra de cada página, en orden, forma WE DREW THE EYE. No lo cambies sin rehacer el código secreto.
Almanac.Pages = {
	"Wind took the barn roof last night. Papa printed that storm in the almanac a week ago. He is never wrong.",
	"Every forecast he prints comes true. I asked him how he knows. He said he doesn't. He writes it first.",
	"Dark is the worst part. Eight houses, eight of us, and all the grown-ups out with the harvest.",
	"Rose broke her red crayon in two and gave me half. We opened tomorrow's page and drew somebody to watch over us.",
	"Eight children, one big eye. Under it we wrote: IF ANYTHING MOVES AT NIGHT, KEEP IT SAFE.",
	"We slept so well. In the morning Rose's bed was empty, and her window was open.",
	"Tom drew scarecrows to guard the field. He forgot to write down who to guard it from.",
	"He wasn't the only one. June drew a goat. Pearl drew a dog. Sam drew his doll. We couldn't stop.",
	"Every drawing did just what we wrote. That's the awful thing. We were little. We wrote it badly.",
	"Every night for sixty years I've watched it work. It isn't angry. It takes what moves because we asked it to.",
	"You live in my old yard now. It couldn't keep you. Only somebody it couldn't keep can finish this book.",
	"Every almanac ends on the last day of December. The last page is blank. Here is my half of the crayon.",
} :: { string }
Almanac.Chapters = { "I. The Forecast", "II. The Drawing", "III. The Others", "IV. The Last Page" }
-- Segunda vuelta: lo que Rose ha ido escribiendo en los márgenes, desde dentro.
Almanac.Margins = {
	"its loud up here but you get used to it",
	"the cows are fine. everybody is fine. we just go round and round",
	"ada still leaves her lamp on for me. i can see it from here",
	"it has my crayon colour. did you notice",
	"it counts us every night. it likes when the number goes up",
	"i only went to the window to say thank you",
	"toms scarecrows cant see us. thats why they look at you",
	"the dog found me! good dog",
	"the hollow one is where we sleep",
	"when it opens its not hunting. its checking on us",
	"you have a rope",
	"dont draw the line yet. not until were all down",
} :: { string }
-- Tercera vuelta: Rose ya está en casa, y escribe ella. La primera letra de cada página forma NOW DRAW A DOOR.
-- Aquí se explica lo que siempre ha estado delante: la voz de la radio es Ada.
Almanac.Third = {
	"nobody told me it was sixty years. ada has grey hair now. she still cuts the crusts off for me.",
	"our radio talks every evening. a lady says what will happen, and then it happens. i know that voice.",
	"when papa died ada took over the almanac. she cant make the nights stop. but she can make them fair.",
	"did you ever wonder why the radio always tells you the rule? thats my sister. she puts one in every night.",
	"rules are how ada says be careful, i love you. she was always like that.",
	"all the others are still up there. they came up to get me, one by one, with ropes. only ada stayed to write.",
	"we slept in the hollow one. it is warm and theres room for everybody. ada drew it. she forgot the door.",
	"after midnight there are eyes in the sky. thats them. wave! they like it when you wave.",
	"dont be cross with the big eye. we told it to keep us safe. nobody ever told it that it could stop.",
	"only what is drawn in the book comes true. you have half a crayon and i have half. thats a whole crayon.",
	"old mother counts us every night and gets it wrong, because were not there. i want her to get to eight.",
	"ready? the last page has to be drawn by somebody who came back. thats you and me.",
} :: { string }
-- Y después de los tres libros, una nota cada noche, de los que han vuelto.
Almanac.Postcards = {
	{ "Sam", "the ground is very flat. i like it" },
	{ "Tom", "I walked all the way to the barn and nobody watched me do it." },
	{ "June", "Biscuit remembered me. She has too many legs now but she remembered me." },
	{ "Pearl", "he sits when you say sit. he just doesnt sit where you want" },
	{ "Walt", "I am lerning to spell. Todays word is FREND." },
	{ "Etta", "i sleep with the light OFF now. nearly off" },
	{ "Rose", "ada fell asleep in her chair. i did the radio. nobody noticed" },
	{ "Ada", "I counted eight at breakfast. Then I counted again, because I could." },
	{ "Sam", "who took my doll. she is not lost she is just out" },
	{ "Tom", "The fourth scarecrow says hello. Don't ask me where." },
	{ "June", "You still jump when the bell rings. So do I." },
	{ "Walt", "If you find a toy with a funy name it is a presant. Dont keep it." },
	{ "Etta", "we wave at the eye when it opens. standing very still" },
	{ "Ada", "It still opens every night. I think it likes to check." },
} :: { { string } }
Almanac.PageCount = 12

-- Lo que dice Rose en tu puerta: de día, cualquier cosa; de noche, lo que ella sabe de esa noche.
Almanac.RoseSays = {
	"can we keep the toilet",
	"your cow is called susan. i asked her",
	"ada says bed at nine. thats exactly when it gets good",
	"i can still hear it going round",
	"i looked up at it. it looked away first",
	"i grew today. measure me",
	"did you wave at them last night",
	"you smell like wind",
} :: { string }
Almanac.RoseTonight = {
	Plain = "ada said nothing tonight. she only says that when shes worried",
	Supper = "thats just junes goat. dont answer. shell sulk and go away",
	Lamps = "ettas lamp leaves good presents. wait till it blinks",
	Fog = "i like fog. its like being inside again",
	Doll = "the doll only wants a turn with everybody",
	Dog = "hes a good dog! just look at his feet, not his eyes",
	Gold = "shhh tonight. really shhh",
	Headcount = "i know how to spell your name. it doesnt",
	Blackout = "when its dark, go where its yellow",
	School = "i drew miss noon. sorry. read all three answers",
	Harvest = "all three are walking. keep turning round",
	BadPage = "two at once! goat first, then the doll",
	Recess = "recess was my favourite. not this one",
} :: { [string]: string }

---------------------------------------------------------------- La casa abandonada
-- Los ocho dibujos originales, uno por cama y en el orden de las camas. Los pinta cada jugador en su pared.
-- creature: lo que salió de ese papel. note: lo que Ada escribió detrás.
export type Sheet = { child: string, creature: string, title: string, note: string }
Almanac.Sheets = {
	{
		child = "Tom",
		creature = "Scarecrow",
		title = "A man made of straw",
		note = "Tom walks in his sleep. He wanted somebody else to do the walking for a while.",
	},
	{
		child = "June",
		creature = "Goat",
		title = "Biscuit",
		note = "Biscuit was our real goat. She had four legs. June got tired.",
	},
	{
		child = "Pearl",
		creature = "Dog",
		title = "Good boy",
		note = "Pearl drew him the night after Rose went, so he could go and find her. He did find her.",
	},
	{
		child = "Sam",
		creature = "Doll",
		title = "Don't let go",
		note = "Sam is four. He thinks if you hold somebody hard enough they have to stay.",
	},
	{
		child = "Walt",
		creature = "Mimic",
		title = "Moor toys",
		note = "There were eight of us and three toys. Walt was only trying to be fair.",
	},
	{
		child = "Etta",
		creature = "Lantern",
		title = "A light for everybody",
		note = "Etta was scared of the dark. Now there is a light in it, and we are scared of the light.",
	},
	{
		child = "Ada",
		creature = "Hollow",
		title = "Somewhere big enough",
		note = "I drew a place with room for all of us. I forgot to draw a door.",
	},
	{
		child = "Rose",
		creature = "Noon",
		title = "School",
		note = "This one wasn't here yesterday. The paper is still wet. It smells like rain.",
	},
} :: { Sheet }
Almanac.SheetBonus = 0.02 -- +2% de dinero para siempre por cada dibujo

-- Ella. Away: lo que tarda en volver a subir. Steps: el aviso. Hurry: cada cajón que abres, sube antes.
Almanac.Mother = {
	First = 24,
	Away = 19,
	Least = 9,
	Sooner = 1.5, -- cada visita de la noche tarda un poco menos que la anterior
	Hurry = 1.4,
	Steps = 5.5,
	Walk = 15,
	Rush = 27, -- más que tú: cuando te ha visto, ya no hay carrera
	Reach = 6,
	Longest = 26,
}
Almanac.Counting = { "One.", "Two.", "Three.", "Four.", "Five.", "Six.", "Seven.", "Eight." }
-- Lo que dice al llegar a la ventana, según cuántos haya contado.
function Almanac.verdict(count: number): string
	if count >= 8 then
		return "Eight. All eight. Goodnight, my loves."
	elseif count == 7 then
		return "Seven. There should be one more."
	end
	return "That isn't everyone."
end

---------------------------------------------------------------- Finales
export type Ending = { id: string, button: string, title: string, lines: { string } }
Almanac.Endings = {
	Close = {
		id = "Close",
		button = "DRAW ITS EYELID SHUT",
		title = "Closed the Eye",
		lines = {
			"You draw one long line across the Eye.",
			"It closes, the way you close a door on a sleeping child.",
			"For the first time in sixty years, there is no wind.",
			"And then, very far up, somebody knocks.",
			"There is writing in the margins now. It wasn't there before.",
		},
	},
	Open = {
		id = "Open",
		button = "PUT THE CRAYON DOWN",
		title = "Kept the Rope",
		lines = {
			"You put the red crayon down.",
			"You pick up the rope.",
			"If it won't let go of them, then neither will you.",
			"The Eye looks at you for a long time. It does not take you.",
			"There is writing in the margins now. It wasn't there before.",
		},
	},
	Rose = {
		id = "Rose",
		button = "PULL",
		title = "Brought Rose Home",
		lines = {
			"You don't draw anything. You throw the rope as high as it goes.",
			"Something small takes hold of the other end.",
			"She weighs almost nothing. She is still eight years old.",
			"She is holding half a red crayon, worn down to the paper. You have the other half.",
			'"Is it morning?" says Rose.',
		},
	},
	Door = {
		id = "Door",
		button = "DRAW A DOOR",
		title = "Drew the Door",
		lines = {
			"You draw it together, with a whole crayon. It's a small door, and a bit crooked. Rose does the handle.",
			"For a while, nothing happens.",
			"Then, very high up, somebody opens it.",
			"They come down one by one, holding on to your rope. Tom. June. Pearl. Walt. Etta. Sam, last, asking for his doll.",
			"In the old house, someone counts to eight. For the first time in sixty years, she doesn't start again.",
			'"Clear until nine," says the radio. "Then wind. Everyone is home. Goodnight." And then, very quietly: "Thank you."',
		},
	},
} :: { [string]: Ending }
Almanac.EndingBonus = 0.15 -- +15% de dinero para siempre por cada final (hay tres: el tuyo, el de Rose y la puerta)
Almanac.Books = 3

-- Qué final se puede escribir ahora mismo.
function Almanac.canEnd(story: { pages: number, edition: number }, id: string): boolean
	if story.pages < Almanac.PageCount then
		return false
	end
	if story.edition == 1 then
		return id == "Close" or id == "Open"
	end
	return (story.edition == 2 and id == "Rose") or (story.edition == 3 and id == "Door")
end
-- Los finales que se pueden elegir ahora mismo, en el orden de los botones.
function Almanac.ready(story: { pages: number, edition: number }): { string }
	local list = {}
	for _, id in { "Close", "Open", "Rose", "Door" } do
		if Almanac.canEnd(story, id) then
			table.insert(list, id)
		end
	end
	return list
end
-- Lo que pone una página, según la vuelta.
function Almanac.page(edition: number, page: number): string
	local book = if edition == 1 then Almanac.Pages elseif edition == 2 then Almanac.Margins else Almanac.Third
	return book[page]
end
-- ¿Sabe ya de quién es la voz de la radio? (cuarta página del tercer libro)
function Almanac.knowsAda(story: { pages: number, edition: number }): boolean
	return story.edition > 3 or (story.edition == 3 and story.pages >= 4)
end

---------------------------------------------------------------- Recuerdos
-- Se consiguen leyendo. Solo se puede llevar uno: cada cual elige cómo jugar.
export type Keepsake = { id: string, name: string, icon: string, pages: number, text: string }
Almanac.Keepsakes = {
	{ id = "Socks", name = "Wool Socks", icon = "🧦", pages = 3, text = "Your rope makes 30% less noise" },
	{
		id = "Glasses",
		name = "Walt's Glasses",
		icon = "👓",
		pages = 6,
		text = "Mimics you carry blink much more often",
	},
	{
		id = "Feather",
		name = "Crow Feather",
		icon = "🪶",
		pages = 9,
		text = "Everything that chases you is 20% slower",
	},
	{ id = "Key", name = "Brass Key", icon = "🗝️", pages = 12, text = "You do night chores twice as fast" },
	{
		id = "Crayon",
		name = "Red Crayon",
		icon = "🖍️",
		pages = 24,
		text = "Both halves. +20% cash while you carry it",
	},
	{
		id = "Door",
		name = "Little Door",
		icon = "🚪",
		pages = 36,
		text = "Once a night, when it takes you, no candle goes out",
	},
} :: { Keepsake }

-- Páginas leídas en total, contando ediciones.
function Almanac.read(story: { pages: number, edition: number }): number
	return (math.min(story.edition, Almanac.Books + 1) - 1) * Almanac.PageCount
		+ (if story.edition > Almanac.Books then 0 else story.pages)
end
function Almanac.hasKeepsake(story: { pages: number, edition: number }, id: string): boolean
	for _, keepsake in Almanac.Keepsakes do
		if keepsake.id == id then
			return Almanac.read(story) >= keepsake.pages
		end
	end
	return false
end

---------------------------------------------------------------- Encargos de medianoche
export type Chore = {
	id: string,
	icon: string,
	name: string,
	place: string, -- clave de Layout.Places
	seconds: number, -- lo que le cuesta a una persona; entre dos, la mitad
	how: string,
	reward: string,
}
-- Cada uno se hace de una manera distinta: correr, saltar, estarse quieto, dar de comer, obedecer, perseguir y llevar.
-- seconds: vueltas, campanadas, segundos u órdenes, según el encargo (ver Chores).
Almanac.Chores = {
	{
		id = "Mill",
		icon = "🌬️",
		name = "TURN THE WINDMILL",
		place = "Mill",
		seconds = 4,
		how = "RUN in circles inside the ring. More people, faster.",
		reward = "The Eye can't hear anyone for 40 seconds",
	},
	{
		id = "Bell",
		icon = "🔔",
		name = "RING THE BARN BELL",
		place = "Barn",
		seconds = 7,
		how = "JUMP to grab the rope. It's loud. That's the point.",
		reward = "Everything that walks goes home for 40 seconds",
	},
	{
		id = "Graves",
		icon = "🕯️",
		name = "LIGHT THE GRAVES",
		place = "Graves",
		seconds = 9,
		how = "Three graves. STAND STILL at each one or the match goes out.",
		reward = "Everyone who helped gets a candle back",
	},
	{
		id = "Well",
		icon = "🪣",
		name = "FEED THE WELL",
		place = "Well",
		seconds = 1,
		how = "BRING it something you pulled out of the storm.",
		reward = "It pays double, and the wind fills with gold",
	},
	{
		id = "Phone",
		icon = "☎️",
		name = "THE PHONE IS RINGING",
		place = "House",
		seconds = 4,
		how = "Pick it up and OBEY. But only when Rose says.",
		reward = "Whoever answers gets paid. And hears it",
	},
	{
		id = "Hen",
		icon = "🐔",
		name = "JUNE'S HEN IS OUT",
		place = "Coop",
		seconds = 1,
		how = "CATCH her. She has to stop to breathe.",
		reward = "She was golden all along. Take her home",
	},
	{
		id = "Letter",
		icon = "✉️",
		name = "TOM WROTE A LETTER",
		place = "Letter",
		seconds = 2,
		how = "CARRY it from the barn to the old house.",
		reward = "Counts as one more pull tonight for whoever carried it",
	},
} :: { Chore }
Almanac.ChoreById = {} :: { [string]: Chore }
for _, chore in Almanac.Chores do
	Almanac.ChoreById[chore.id] = chore
end
Almanac.ChoreTimes = { 78, 180 } -- segundo del ciclo en que toca cada encargo
Almanac.ChoreLength = 62
-- El teléfono juega a "Rose dice". Si no lo dice Rose, no se hace.
Almanac.Orders = {
	{ id = "Jump", text = "JUMP" },
	{ id = "Freeze", text = "DON'T MOVE" },
	{ id = "Spin", text = "TURN ALL THE WAY AROUND" },
} :: { { id: string, text: string } }
Almanac.Letters = {
	'"Dear Mother. It is loud up here. We are fine. Love, Tom."',
	'"Dear Mother. I am not scared of the scarecrows now. They are scared of the Eye too. Love, Tom."',
	'"Dear Mother. Please leave the window open. Love, Tom. PS. Not for the wind. For us."',
	'"Dear Ada. You can stop saying sorry on the radio. Love, Tom."',
	'"Dear whoever carried this. You run funny. Thank you. Love, Tom."',
} :: { string }
Almanac.Phone = {
	'"Hello? Is it morning yet?"',
	'"Tell Ada I\'m not cold."',
	'"There\'s a cow next to me. Her name is Susan now."',
	'"You\'re very loud. I like it. I can tell where you are."',
	'"Don\'t let Sam have the scissors."',
	'"We can see your light from up here."',
	'"The number you have dialled is still in the storm."',
	'"Which one are you? Wave. No. Don\'t wave."',
} :: { string }

---------------------------------------------------------------- Las preguntas de Miss Noon
export type Question = { text: string, answers: { string }, right: number }
-- La respuesta correcta va siempre la primera; el servidor las baraja antes de enviarlas.
-- Un quinto dato dice qué hay que haber conocido (criatura) o cuántas páginas haber leído.
Almanac.Lessons = {
	{ "The Eye opens. What do you do?", "I stand still", "I run home", "I wave" },
	{ "How many scarecrows are on this farm?", "Three", "Four", "There is one behind me" },
	{ "The goat calls your name. What do you do?", "I let go of the rope", "I answer it", "I pull harder", "Goat" },
	{ "What do you do with a doll you find at night?", "Give it to the well", "Take it home", "Name it", "Doll" },
	{ "Which light is safe?", "The one in my yard", "The one that moves", "The one with a gift", "Lantern" },
	{ "What color was the crayon?", "Red", "Blue", "I don't remember", 4 },
	{ "How do you treat a shy dog?", "I don't stare", "I stare", "I run at it", "Dog" },
	{ "It is dark in your yard. Is it safe?", "No", "Yes", "Only on Sundays" },
	{
		"How do you know your friend is real?",
		"The name is spelled right",
		"They are smiling",
		"They walk up to me",
		"Extra",
	},
	{ "Who did nobody draw?", "Mother", "The dog", "The doll", "Mother" },
} :: { { any } }

---------------------------------------------------------------- Números de las criaturas
Almanac.Goat = { Every = 27, Warn = 1.3, Listen = 3.4, Patience = 0.45, Speed = 33, Chase = 5.5, Reach = 6.5 }
Almanac.Lantern = { Lit = 6, Flicker = 0.9, Out = 3, Danger = 14, Take = 7, Patience = 0.35, Move = 14 }
Almanac.Dog =
	{ Sight = 95, Cone = 0.93, Patience = 2, Warn = 0.45, Speed = 36, Chase = 4, Reach = 6.5, Walk = 15, Sit = 11 }
Almanac.Doll = { Hold = 42, Rest = 24, Touch = 8, Well = 13, Back = 4 }
-- Aparece a Near pasos, a tu espalda. Hay que mirarlo Patience segundos (en total) antes de que llegue.
Almanac.Extra = {
	First = 14,
	Every = 22,
	Near = 46,
	Walk = 7.5,
	Sight = 80,
	Cone = 0.95,
	Patience = 1.8,
	Reach = 3.6,
	Stay = 28,
	Meet = 40,
}
Almanac.Noon = { Every = 32, Answer = 16, Leave = 30, Gap = 11 }

return Almanac
