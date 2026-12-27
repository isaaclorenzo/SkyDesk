--!nocheck
-- Los materiales propios: qué imagen usan, cuántos studs mide cada repetición y a qué material de Roblox caen si
-- todavía no has subido las imágenes (assets/textures). Quién lleva cada uno se decide en Skins.luau.
-- { material de Roblox, studs por repetición, dibujo que no se repite, imagen (si no se llama igual) }
return {
	Planks = { "WoodPlanks", 9 },
	Wood = { "Wood", 6 },
	Bark = { "Wood", 7 },
	Leaves = { "LeafyGrass", 13, true },
	Grass = { "Grass", 20, true },
	Earth = { "Ground", 30, true },
	Scales = { "Slate", 5, false, "Earth" },
	Gravel = { "Sand", 16, true, "Gravel" },
	Stone = { "Cobblestone", 9 },
	Rock = { "Slate", 9, true },
	Brick = { "Brick", 9 },
	Shingles = { "RoofShingles", 9 },
	Iron = { "Metal", 7, true },
	Tin = { "Metal", 8 },
	Rust = { "CorrodedMetal", 8, true },
	Burlap = { "Fabric", 3.4 },
	Fur = { "Fabric", 5 },
	Straw = { "Fabric", 5 },
	Plaster = { "Plaster", 11 },
	Paint = { "Plaster", 9, true },
	Paper = { "Cardboard", 6 },
	Rope = { "Fabric", 1.6 },
}
