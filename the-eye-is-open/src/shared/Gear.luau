--!strict
-- Lanzadores (alcance), entrenador (fuerza pasiva), huecos y rangos.

export type Launcher = { id: string, name: string, range: number, grip: number, cost: number, color: Color3 }

local Gear = {}

Gear.Launchers = {
	{ id = "Plunger", name = "Rusty Plunger", range = 48, grip = 0, cost = 0, color = Color3.fromHex("B9783F") },
	{ id = "Slingshot", name = "Slingshot Hook", range = 66, grip = 0.03, cost = 60, color = Color3.fromHex("D9A668") },
	{ id = "Rod", name = "Storm Rod", range = 84, grip = 0.06, cost = 600, color = Color3.fromHex("5CC6FF") },
	{ id = "Harpoon", name = "Harpoon Gun", range = 110, grip = 0.09, cost = 5500, color = Color3.fromHex("C3CCD9") },
	{ id = "Winch", name = "Tow Winch", range = 132, grip = 0.12, cost = 48000, color = Color3.fromHex("FF8A2A") },
	{ id = "Claw", name = "Crane Claw", range = 160, grip = 0.15, cost = 420000, color = Color3.fromHex("FFCF33") },
	{
		id = "Magnet",
		name = "Magnet Cannon",
		range = 186,
		grip = 0.18,
		cost = 4200000,
		color = Color3.fromHex("F2413C"),
	},
	{
		id = "Plasma",
		name = "Plasma Grabber",
		range = 214,
		grip = 0.21,
		cost = 45000000,
		color = Color3.fromHex("9BE33B"),
	},
	{
		id = "Gravity",
		name = "Gravity Grabber",
		range = 242,
		grip = 0.24,
		cost = 500000000,
		color = Color3.fromHex("8F56F0"),
	},
	{
		id = "BlackHole",
		name = "Black Hole Hook",
		range = 285,
		grip = 0.28,
		cost = 6000000000,
		color = Color3.fromHex("FF7AF0"),
	},
} :: { Launcher }

-- Tug-O-Matic: la plataforma de tu parcela que te da fuerza mientras estás encima.
export type Trainer = { gain: number, cost: number }
Gear.Trainers = {
	{ gain = 0.1, cost = 0 },
	{ gain = 0.4, cost = 400 },
	{ gain = 1.5, cost = 6000 },
	{ gain = 6, cost = 80000 },
	{ gain = 24, cost = 1800000 },
	{ gain = 90, cost = 40000000 },
	{ gain = 320, cost = 900000000 },
} :: { Trainer }

-- Coste de cada hueco nuevo en la parcela.
function Gear.slotCost(currentSlots: number, startSlots: number): number
	return math.floor(150 * 3.1 ^ (currentSlots - startSlots))
end

-- Rango de tormenta (renacer).
function Gear.rankCost(rank: number): number
	return 8000000 * 14 ^ rank
end
function Gear.rankLauncher(rank: number): number
	return math.min(#Gear.Launchers, 6 + rank)
end
-- Fuerza con la que empiezas cada rango.
function Gear.startPower(rank: number): number
	return 10 * 4 ^ math.min(rank, 6)
end
function Gear.keepOnRankUp(rank: number): number
	return math.min(8, 3 + rank)
end

return Gear
