--!strict
-- Dónde está cada cosa del mapa. Lo usan el generador del mapa, el servidor y el cliente.
local Config = require(script.Parent.Config)

local Layout = {}

-- Parcela i (1..8): su frente (-Z local) mira al centro del campo.
function Layout.yardCFrame(index: number): CFrame
	local angle = math.rad((index - 1) * 360 / Config.MaxPlayers)
	local pos = Vector3.new(math.sin(angle) * Config.YardRadius, 0, math.cos(angle) * Config.YardRadius)
	return CFrame.lookAt(pos, Vector3.zero)
end

-- 24 huecos: 4 filas de 6, llenando primero la fila de delante.
function Layout.slotOffset(slot: number): Vector3
	local row = (slot - 1) // 6
	local col = (slot - 1) % 6
	return Vector3.new(-22.5 + col * 9, 0, -7 + row * 10.5)
end

Layout.JarOffset = Vector3.new(-14, 0, -20)
Layout.TrainerOffset = Vector3.new(14, 0, -20)
Layout.SpawnOffset = Vector3.new(0, 0, -21)
Layout.GateOffset = Vector3.new(0, 0, -28)

function Layout.inYard(index: number, position: Vector3): boolean
	local p = Layout.yardCFrame(index):PointToObjectSpace(position)
	local half = Config.YardSize / 2 + 2
	return math.abs(p.X) < half and math.abs(p.Z) < half and p.Y < 40
end

-- Punto delante de la parcela donde se planta el tornado durante un rescate.
function Layout.rescuePoint(index: number): Vector3
	return (Layout.yardCFrame(index) * CFrame.new(0, 0, -62)).Position
end

-- Poste del espantapájaros i, entre dos parcelas, mirando al campo.
function Layout.crowPost(index: number): CFrame
	local angle = math.rad(22.5 + (index - 1) * 135)
	local pos = Vector3.new(math.sin(angle) * 146, 0, math.cos(angle) * 146)
	return CFrame.lookAt(pos, Vector3.zero)
end

-- Entre la parcela i-1 y la i, a cierta distancia del centro, mirando al campo.
function Layout.between(index: number, radius: number): CFrame
	local angle = math.rad((index - 0.5) * 45)
	return CFrame.lookAt(Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius), Vector3.zero)
end

-- El recreo: donde jugaban los ocho. En el borde del campo, entre las parcelas 4 y 5.
Layout.Playground = Layout.between(5, 160)
-- La rayuela, casilla por casilla.
Layout.Hopscotch = {}
for i, cell in { { 0, 0 }, { 0, 1 }, { -0.55, 2 }, { 0.55, 2 }, { 0, 3 }, { -0.55, 4 }, { 0.55, 4 }, { 0, 5 } } do
	Layout.Hopscotch[i] = Layout.Playground * CFrame.new(cell[1] * 7, 0, -9 - cell[2] * 4)
end

-- Dónde hay que ponerse para los encargos de medianoche. Las tumbas tienen tres sitios.
Layout.Places = {
	Barn = { Layout.between(2, 206).Position },
	Mill = { Layout.between(3, 212).Position },
	Well = { Layout.between(6, 182).Position },
	House = { Layout.between(7, 212).Position },
	Coop = { Layout.between(4, 184).Position },
	Letter = { Layout.between(2, 206).Position, Layout.between(7, 212).Position }, -- del granero a la casa
	Graves = {
		Layout.between(8, 197).Position,
		(Layout.between(8, 206) * CFrame.new(-20, 0, 0)).Position,
		(Layout.between(8, 206) * CFrame.new(20, 0, 0)).Position,
	},
} :: { [string]: { Vector3 } }
Layout.PlaceReach = 10
Layout.Well = Layout.between(6, 190).Position

-- La casa abandonada por dentro. El desván no cabría en la casa que se ve desde fuera: está debajo de ella, bajo tierra,
-- y se entra y se sale por la puerta. Eje -Z: la ventana redonda. Eje +Z: la escalera, por donde sube Ella.
local HOUSE = Layout.between(7, 236)
Layout.House = {
	Door = (HOUSE * CFrame.new(0, 5, -12)).Position,
	Porch = HOUSE * CFrame.new(0, 3.4, -25),
	Inside = HOUSE.Rotation + HOUSE.Position * Vector3.new(1, 0, 1) + Vector3.new(0, -90, 0),
	Width = 46,
	Height = 24,
	Length = 98,
	Stairs = Vector3.new(0, 0, 43), -- por donde entráis vosotros y por donde sube Ella
	Window = -37, -- hasta dónde llega contando
}
-- Ocho camas, dos filas de cuatro. La última pareja, junto a la ventana, es la de las dos hermanas.
function Layout.bed(index: number): Vector3
	local row, side = (index - 1) // 2, (index - 1) % 2 * 2 - 1
	return Vector3.new(side * 15.5, 0, 30 - row * 20)
end
-- Ocho muebles: seis entre cama y cama, y dos en las esquinas de la ventana.
function Layout.drawer(index: number): Vector3
	local row, side = (index - 1) // 2, (index - 1) % 2 * 2 - 1
	return if row < 3 then Vector3.new(side * 19.4, 0, 20 - row * 20) else Vector3.new(side * 12.5, 0, -45)
end
function Layout.indoors(position: Vector3): boolean
	local p = Layout.House.Inside:PointToObjectSpace(position)
	return math.abs(p.X) < 27 and math.abs(p.Z) < 54 and p.Y > -8 and p.Y < 30
end

-- Los jugadores nuevos aparecen ya en el campo, frente al tornado.
function Layout.firstSpawn(index: number): CFrame
	local yard = Layout.yardCFrame(index)
	local pos = yard:PointToWorldSpace(Vector3.new(0, 4, -95))
	return CFrame.lookAt(pos, Vector3.new(0, 4, 0))
end

return Layout
