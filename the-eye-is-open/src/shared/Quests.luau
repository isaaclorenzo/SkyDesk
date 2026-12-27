--!strict
-- Misiones diarias: cada día tocan 3, las mismas para todos.
export type Quest = { id: string, text: string, goal: number, minutes: number }
local Quests = {}

Quests.Pool = {
	{ id = "pull", text = "Pull 15 things out of the storm", goal = 15, minutes = 4 },
	{ id = "pull", text = "Pull 30 things out of the storm", goal = 30, minutes = 8 },
	{ id = "perfect", text = "Do 20 PERFECT releases", goal = 20, minutes = 5 },
	{ id = "assist", text = "Help other players pull 3 times", goal = 3, minutes = 5 },
	{ id = "bigone", text = "Help take down THE HOLLOW", goal = 1, minutes = 7 },
	{ id = "still", text = "Stand still while the EYE is open 5 times", goal = 5, minutes = 5 },
	{ id = "night", text = "Survive 1 night with a candle lit", goal = 1, minutes = 6 },
	{ id = "mimic", text = "Spot a MIMIC and drop it", goal = 1, minutes = 6 },
	{ id = "grab", text = "Steal something while the storm carries you", goal = 1, minutes = 6 },
	{ id = "variant", text = "Catch 3 special variants", goal = 3, minutes = 6 },
	{ id = "rescue", text = "Rescue an item in your yard", goal = 1, minutes = 5 },
	{ id = "rain", text = "Pick up 3 things at dawn", goal = 3, minutes = 4 },
	{ id = "chore", text = "Finish 2 night chores", goal = 2, minutes = 6 },
	{ id = "page", text = "Find an almanac page", goal = 1, minutes = 5 },
	{ id = "drawer", text = "Search 6 drawers in the old house", goal = 6, minutes = 5 },
	{ id = "giant", text = "Catch something Giant", goal = 1, minutes = 6 },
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
	{ at = 5, minutes = 3, floor = 60 },
	{ at = 12, minutes = 4, floor = 300 },
	{ at = 25, minutes = 6, floor = 1500 },
	{ at = 45, minutes = 10, floor = 6000 },
	{ at = 75, minutes = 15, floor = 25000 },
}

-- Premio diario. No se pierde la racha por faltar: simplemente avanza un día cada vez que vuelves.
Quests.Daily = {
	{ minutes = 5, floor = 150 },
	{ minutes = 7, floor = 400 },
	{ minutes = 9, floor = 1000, item = { k = "Cow", v = "Golden", s = 1 } },
	{ minutes = 12, floor = 2500 },
	{ minutes = 15, floor = 6000 },
	{ minutes = 20, floor = 15000 },
	{ minutes = 30, floor = 40000, item = { k = "Duck", v = "Cosmic", s = 3 } },
} :: { { minutes: number, floor: number, item: { k: string, v: string?, s: number }? } }

return Quests
