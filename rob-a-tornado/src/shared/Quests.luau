--!strict
-- Misiones diarias: cada día tocan 3, las mismas para todos.
export type Quest = { id: string, text: string, goal: number, minutes: number }
local Quests = {}

Quests.Pool = {
	{ id = "pull", text = "Pull 15 things out of the storm", goal = 15, minutes = 12 },
	{ id = "pull", text = "Pull 30 things out of the storm", goal = 30, minutes = 22 },
	{ id = "perfect", text = "Do 20 PERFECT releases", goal = 20, minutes = 14 },
	{ id = "assist", text = "Help other players pull 3 times", goal = 3, minutes = 15 },
	{ id = "bigone", text = "Help take down THE BIG ONE", goal = 1, minutes = 20 },
	{ id = "flight", text = "Get sucked into the tornado 3 times", goal = 3, minutes = 10 },
	{ id = "grab", text = "Grab something while flying", goal = 1, minutes = 18 },
	{ id = "variant", text = "Catch 3 special variants", goal = 3, minutes = 18 },
	{ id = "rescue", text = "Rescue an item in your yard", goal = 1, minutes = 15 },
	{ id = "rain", text = "Pick up 3 things during Debris Rain", goal = 3, minutes = 12 },
	{ id = "giant", text = "Catch something Giant", goal = 1, minutes = 16 },
} :: { Quest }

function Quests.day(now: number): number
	return math.floor(now / 86400)
end

function Quests.forDay(day: number): { Quest }
	local rng = Random.new(day * 104729 + 7)
	local picked: { Quest }, used = {}, {}
	while #picked < 3 do
		local quest = Quests.Pool[rng:NextInteger(1, #Quests.Pool)]
		if not used[quest.id] then
			used[quest.id] = true
			table.insert(picked, quest)
		end
	end
	return picked
end

-- Regalos por tiempo de juego en el día (minutos -> minutos de ingresos).
Quests.Gifts = {
	{ at = 5, minutes = 5, floor = 120 },
	{ at = 12, minutes = 8, floor = 600 },
	{ at = 25, minutes = 15, floor = 3000 },
	{ at = 45, minutes = 25, floor = 12000 },
	{ at = 75, minutes = 45, floor = 50000 },
}

-- Premio diario. No se pierde la racha por faltar: simplemente avanza un día cada vez que vuelves.
Quests.Daily = {
	{ minutes = 10, floor = 300 },
	{ minutes = 15, floor = 800 },
	{ minutes = 20, floor = 2000, item = { k = "Cow", v = "Golden", s = 1 } },
	{ minutes = 25, floor = 5000 },
	{ minutes = 35, floor = 12000 },
	{ minutes = 45, floor = 30000 },
	{ minutes = 60, floor = 80000, item = { k = "Duck", v = "Cosmic", s = 3 } },
} :: { { minutes: number, floor: number, item: { k: string, v: string?, s: number }? } }

return Quests
