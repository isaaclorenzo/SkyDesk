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

-- Los jugadores nuevos aparecen ya en el campo, frente al tornado.
function Layout.firstSpawn(index: number): CFrame
	local yard = Layout.yardCFrame(index)
	local pos = yard:PointToWorldSpace(Vector3.new(0, 4, -95))
	return CFrame.lookAt(pos, Vector3.new(0, 4, 0))
end

return Layout
