--!nocheck
-- De qué está hecho cada color de cada modelo. Lo que no aparece (ojos, plástico, porcelana, goma) se queda liso:
-- el contraste entre lo rugoso y lo liso es lo que hace que los ojos salten. "*" vale para el resto del modelo.
local function skin(groups)
	local out = {}
	for tex, colors in groups do
		for color in colors:gmatch("%S+") do
			out[color] = tex
		end
	end
	return out
end

local WOOD = "wood 8A5733 7A4A28 9A6238 5F371C 6B4A2E 4B3828 6B4426 7A4C28 8A5A2C brown 6E4326"
local IRON = "steel grey dark 7B8494 AEB8C6 E3E9F0 8E97A6 444B5C 5E6675 2A2A35 D5DAE0"
local STRAW = "D9B44A B98F35"

local launcher = {
	Wood = "wood 8A5733 brown",
	Iron = "steel 7B8494 8E97A6 E3E9F0 444B5C 5E6675 D5DAE0 B9BEC8 2A2A35",
	Paint = "3F6B8C orange yellow E09A10 D47A35 teal 26407F F4F6F8 5A3AA8 purple",
	Rope = "D9B27C cream",
	Bark = "1E1E28 3A2A5C",
}
local S = {
	------------------------------------------------ Lo que roba el tornado
	Gnome = { Burlap = "blue 2465D6 C62A2A red", Fur = "white F2F0EA", Wood = "6E4326 8A5733" },
	Mailbox = { Wood = WOOD, Paint = "D92F2C red B92222 FF6A60 yellow", Paper = "cream FFD9DE" },
	Cart = { Iron = IRON, Leaves = "2F8F45", Paper = "orange" },
	Chicken = { Fur = "white EDE4D0 D9CBB0 FBF6EA" },
	Cow = { Fur = "white black F2EDE4", Bark = "E8D7B0" },
	Fridge = { Paint = "8FE0BE A8F0D0", Paper = "yellow pink" },
	Trampoline = { Iron = IRON, Paint = "1F5FC9 blue", Burlap = "8FC0FF 23233A 3A3A5C" },
	Vending = { Paint = "D92F2C white 8E1B1B", Iron = "steel dark" },
	Piano = { Wood = WOOD, Paper = "cream" },
	Outhouse = { Planks = "A06A38", Wood = WOOD .. " D9A668 C9965A", Shingles = "2C6B3E 2F7D47 235734" },
	HotDog = { Paper = "C98744 DDA05A" },
	Tractor = { Paint = "green 2C8A47 yellow", Iron = "dark 444B5C" },
	PhoneBooth = { Paint = "red D92F2C 9E1D1D" },
	Sofa = { Burlap = "6A38C9 purple 8245E6 7A3FDB A87BFF BC97FF yellow FF8FC4", Wood = WOOD },
	IceCreamTruck = { Paint = "FFF3DC FF79B8", Burlap = "E83E9C D9A668", Iron = "steel" },
	Bus = { Paint = "FFC21F FFE07A FFB000", Iron = "E3E9F0 dark" },
	Shark = { Paper = "3F78BD F4F8FB 5B95D9 3466A6" },
	PoliceCar = { Paint = "20202C F4F6F8", Iron = "steel dark" },
	Balloon = { Burlap = "D92F2C yellow red orange E06E18 B08A5A", Straw = "D9A668 B9783F", Wood = "8A5733" },
	Helicopter = { Paint = "8CD92E 5FAF22 2C8A47 3A4152", Iron = "steel dark" },
	Rex = { Scales = "2F9E4A 2C8A47 3FBF5A 4FD06C C8EE8A A9D96A", Bark = "orange" },
	PirateShip = {
		Planks = "9A6238 7A4A28",
		Wood = "6B4426 D9A668 8A5733",
		Burlap = "D93A34 F7ECD0 black",
		Rope = "cream",
	},
	Rocket = { Paint = "F4F6F8 D5DAE0 red D92F2C", Iron = "444B5C 2A2A35 steel 8E97A6" },
	Moai = { Rock = "7F888D 9AA3A8 A9B2B7 B4BDC2 8A9398", Leaves = "4E9A3A 5FB548", Straw = "8A5733" },
	Submarine = { Paint = "FF9A2A E0701A yellow E09A10", Iron = "steel dark" },
	FerrisWheel = {
		Paint = "26407F C22A7E magenta F4F6F8 yellow red sky lime orange purple pink teal",
		Iron = "D5DAE0",
		Burlap = "F7ECD0",
	},
	UFO = { Iron = "AEB8C6 D9E0EA 8E97A6 5E6675", Scales = "5FAF22 lime 8CD92E" },
	Moon = { Plaster = "F4EBC8 FFF8E0 D3C595", Burlap = "2F7DF6 8FC0FF", Fur = "F4F6F8" },
	Castle = {
		Stone = "B9A7E8 9C88D6 CBBDF2",
		Shingles = "magenta 8F56F0 C22A7E",
		Planks = "8A5733",
		Leaves = "3FAE55 54C467",
	},
	Throne = { Burlap = "7A3FDB C22A7E C62A2A", Iron = "gold E09A10 FFE07A" },
	Volcano = { Rock = "5E4039 6B4A44 7A564E 4F3530" },
	------------------------------------------------ Espantapájaros y dibujos
	Scarecrow = {
		Burlap = "5A2E2A 4A2422 6B3A33 9C7A4F 8F6E46 A98659 6E5234 3B2C22 33261D 7D7352 6B1F1A",
		Rope = "C2A878 B39764 8A6236",
		Wood = "4B3828 3E2F22 8C7350",
		Earth = "3A2E24",
		Straw = STRAW,
		Fur = "14141C",
	},
	Scarecrow2 = {
		Bark = "3A2C22 4A382B 54402F 2C2119 4B3828 4E5A2A",
		Burlap = "221C2C 2C2439 1A1522",
		Earth = "3A2E24",
		Straw = STRAW,
		Plaster = "C4611A D9701F A84F14",
	},
	Scarecrow3 = {
		Burlap = "4A4136 3E372E 564B3D",
		Fur = "2A2420 352D27 2E2722",
		Plaster = "D8CBB0 B9A988 E4D9C2",
		Bark = "3A322A 1E1916",
		Rope = "7D6B4C",
		Rust = "8A4B24 7D7F82 8A6A2E",
		Wood = "4B3828",
		Earth = "3A2E24",
	},
	Goat = { Fur = "D9CBAA B7A683 C7B890 8C7355", Bark = "3A2E24" },
	Lantern = { Bark = "4A3D33", Iron = "2A2420 3B3028", Earth = "3A2E24 4B3828 5A4632" },
	Dog = { Fur = "1D1815 2A221D 3B3028" },
	Doll = { Burlap = "E4D3AE 6E7F8C 5F6F7C F2E6C9 F2B632", Straw = "8A5A2C 9C6A36" },
	Noon = { Burlap = "E9DFC6 CDBC94 DDD1B4 BBA67C", Wood = "C79A3C", Straw = "D9B44A 5A4632", Paper = "F3EAD2" },
	Extra = { Paper = "F6EFDC E9DFC6" },
	Rose = { Paper = "F6EFDC E9DFC6" },
	LittleDoor = { Wood = "8A5733 6B4A2E" },
	Page = { Paper = "FBF3DC E4D3AE" },
	------------------------------------------------ La granja
	Ground = { Grass = "6CC551 8FD16A", Earth = "D9BC74 CDAA60 BF9A53 B08B48" },
	BellFrame = { Wood = "6B4A2E 4B3828", Shingles = "4A4650", Rock = "7F888D" },
	Coop = { Planks = "B23A30 8E2B24", Wood = "4B3828 8A7C62", Shingles = "4A4650 57525E" },
	Telephone = { Wood = "6B4A2E 4B3828" },
	SwingSet = { Wood = "6B4A2E 4B3828" },
	Swing = { Wood = "8A5733", Rope = "C2A878" },
	Remains = {
		Wood = "6B4A2E 4B3828 8A7C62 7D6B4C",
		Rust = "8A4B24",
		Shingles = "4A4650 57525E",
		Rock = "8F8B7E 7D7A6E",
		Burlap = "5A2E2A 3A3A5C",
	},
	Hills = { Grass = "58B24A 4BA244" },
	Base = {
		Gravel = "F0E2C0 E5CF9C",
		Iron = "2A2A35",
		Wood = "6B4A2E 4B3828 white red orange yellow lime teal sky purple pink",
	},
	Rules = { Wood = "6B4A2E 4B3828", Paper = "E9D3A0", Fur = "14141C", Iron = "7D7F82" },
	SignHolder = { Planks = "red orange yellow lime teal sky purple pink", Wood = "white" },
	Jar = { Iron = "D9A018 gold E09A10", Leaves = "3FAE55", Paper = "FFF3DC 9BE33B 54C467" },
	Trainer = { Iron = "D92F2C 8E97A6 444B5C steel 2A2A35", Burlap = "C62A2A B92222" },
	Tree = { Bark = "7A4E2E 6B4426", Leaves = "349A4A 54C467 3FAE55 6BD37C" },
	DeadTree = { Bark = "4B4048 3B3239" },
	Barn = {
		Planks = "B23A30 8E2B24",
		Wood = "E9E2D0 7D6B4C 4B3828",
		Stone = "6E6A66",
		Shingles = "4A4650 57525E",
		Straw = "D9B44A",
		Rope = "C2A878",
		Rust = "7D7F82 2A2A35",
		Fur = "14141C",
	},
	Silo = {
		Tin = "B9BEC8 4A4650",
		Rust = "7B8494 8A4B24",
		Paint = "9E3A2E 6E2A24",
		Iron = "444B5C",
		Planks = "7D6B4C",
		Fur = "14141C",
	},
	Windmill = {
		Stone = "7F888D",
		Plaster = "D9CDB4 CDC0A6",
		Wood = "7D6B4C 4B3828",
		Shingles = "3E5C7A 2C4258",
		Leaves = "5E8C3E",
	},
	Blades = { Wood = "4B3828 6E2A24", Burlap = "D8CBB0 C6B795" },
	WaterTower = {
		Planks = "8A6A48 4B3828",
		Wood = "6E655C 4F4841",
		Iron = "444B5C 5E6064",
		Shingles = "4A4650 57525E",
		Rust = "8A4B24",
		Stone = "7F888D",
		Fur = "14141C",
	},
	House = {
		Planks = "8C8577 7E776A 6B5A3E",
		Stone = "5E5A55",
		Shingles = "4A4650 57525E",
		Wood = "C9C0AC 7D6B4C 5A2E2A 6B4426 4B3828",
		Brick = "7A4A42 5E3832",
		Fur = "14141C",
	},
	Room = {
		Planks = "8C8577 7E776A 6B5A3E",
		Wood = "4B3828 5A2E2A 6E3B34",
		Burlap = "9C8E72 8A7C62 4A4650 6E655C",
		Iron = "2A2A35",
	},
	Nursery = {
		Wood = WOOD,
		Iron = "4A4640",
		Burlap = "yellow D9A02E E4D9C2 82B8C6 B4D3B4",
		Fur = "F2E6C9",
		Paint = "4C7CA8 35466B 5B8DB8",
		Straw = "C79A3C A87D2C",
		Shingles = "4A4650",
		Plaster = "A79F8E",
		Paper = "F6EFDC",
	},
	Wreck = { Rust = "8A4B24 7A5A3A 5E6064 444B5C 3A2A22", Straw = "8C7A4A 8FA04A", Fur = "14141C" },
	Well = {
		Rock = "6E7479 8A9398 7F888D",
		Wood = "4B3828 6B4A2E 7D6B4C",
		Shingles = "4A4650 57525E",
		Rope = "C2A878",
		Iron = "2A2A35",
	},
	Graves = { Rock = "7F888D 6E7479", Wood = "4B3828", Earth = "6B5A3E 3A2E24", Iron = "2A2A35", Fur = "14141C" },
	EmptyPost = { Wood = "4B3828", Rope = "C2A878", Straw = STRAW, Burlap = "3B2C22", Fur = "14141C" },
	Corn = { Straw = "8E9A3C 6FA03A 7FB544 93A443" },
	Hay = { Straw = "E3BE5A D9AE3E C4982F A87F24 D9B44A", Rope = "8A6236" },
	BoardIncome = { Wood = "white", Paint = "purple", Iron = "gold" },
	BoardStreak = { Wood = "white", Paint = "blue", Iron = "gold" },
}
for _, name in { "Plunger", "Slingshot", "Rod", "Harpoon", "Winch", "Claw", "Magnet", "Plasma", "Gravity", "BlackHole" } do
	S[name] = launcher
end

local out = {}
for name, groups in S do
	out[name] = skin(groups)
end
return out
