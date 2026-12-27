--!strict
-- Lo que hay que tocar en dos de las sorpresas de la una: estrellas colgadas en el aire y las casillas de la rayuela.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Ink = require(script.Parent.Ink)
local Vfx = require(script.Parent.Vfx)

local Spots = {}
type Star = { core: BasePart, arms: { BasePart }, at: Vector3, turn: number }
local stars: { [number]: Star } = {}
local square: BasePart? = nil
local ends = 0

local function piece(name: string, size: Vector3, color: Color3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = Fx.folder
	return part
end

-- Una estrella como las que dibuja un niño: tres palos cruzados.
local function star(at: Vector3): Star
	local core = piece("Star", Vector3.new(0.9, 0.9, 0.5), Ink.Butter)
	local light = Instance.new("PointLight")
	light.Color = Ink.Butter
	light.Range = 14
	light.Brightness = 1.4
	light.Parent = core
	local arms = {}
	for i = 1, 3 do
		arms[i] = piece("StarArm", Vector3.new(0.5, 3.6, 0.3), Ink.Butter)
	end
	return { core = core, arms = arms, at = at, turn = at.X }
end
local function drop(i: number)
	local one = stars[i]
	if one then
		one.core:Destroy()
		for _, arm in one.arms do
			arm:Destroy()
		end
		stars[i] = nil
	end
end

local function clear()
	for i in stars do
		drop(i)
	end
	if square then
		square:Destroy()
		square = nil
	end
end

local function nextSquare(done: number)
	local cell = Layout.Hopscotch[done + 1]
	if not cell then
		if square then
			square:Destroy()
			square = nil
		end
		return
	end
	local part = square or piece("Hop", Vector3.new(3.8, 0.24, 3.8), Ink.Butter)
	part.CFrame = cell + Vector3.new(0, 0.42, 0)
	square = part
end

-- La casilla que toca, para la marca de Tasks.
function Spots.square(): Vector3?
	return if square then square.Position * Vector3.new(1, 0, 1) else nil
end

function Spots.start()
	State.on("hour", function(id: string, untilWhen: number, list: { { i: number, at: Vector3 } })
		clear()
		ends = untilWhen
		if id == "Float" then
			for _, one in list do
				stars[one.i] = star(one.at)
			end
		elseif id == "Hopscotch" then
			nextSquare(0)
		end
	end)
	Net.on("star", function(i: number)
		local one = stars[i]
		if one then
			Vfx.at("Glint", one.at, 16)
			drop(i)
		end
	end)
	Net.on("hopped", function(done: number)
		-- Cada casilla suena un poco más aguda. La octava, no.
		Fx.play(if done == 8 then "Stir" else "Tally", if done == 8 then 1.4 else 0.8 + done * 0.12)
		nextSquare(done)
	end)
	RunService.PreRender:Connect(function()
		if ends == 0 then
			return
		end
		local now = World.now()
		if now >= ends then
			ends = 0
			clear()
			return
		end
		for _, one in stars do
			local at = CFrame.new(one.at + Vector3.new(0, math.sin(now * 1.7 + one.turn) * 0.8, 0))
				* CFrame.Angles(0, now * 1.3 + one.turn, 0)
			one.core.CFrame = at
			for i, arm in one.arms do
				arm.CFrame = at * CFrame.Angles(0, 0, math.rad(60 * i))
			end
		end
		if square then
			square.Transparency = 0.35 + math.sin(now * 6) * 0.25
		end
	end)
end

return Spots
