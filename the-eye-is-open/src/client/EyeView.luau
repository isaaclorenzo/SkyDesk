--!strict
-- El Ojo: enorme, dentro del embudo, y siempre te mira a ti.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local StormMath = require(Shared.StormMath)
local EyeShape = require(Shared.EyeShape)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)

local EyeView = {}
local player = Players.LocalPlayer
local HEIGHT = 80
local SIZE = 62

local folder = Instance.new("Folder")
folder.Name = "Eye"

local function ball(name: string, color: string, neon: boolean): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Color = Color3.fromHex(color)
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Transparency = 0
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = folder
	return part
end

local open = 0 -- 0 cerrado, 1 abierto del todo
local gaze = Vector2.zero
local shown = false

function EyeView.openness(): number
	return open
end

function EyeView.start()
	folder.Parent = Workspace
	local parts: { [string]: BasePart } = {}
	local order: { BasePart } = {}
	local frames: { CFrame } = {}
	local count = 0
	local function put(name: string, size: Vector3, cf: CFrame)
		local part = parts[name]
		if not part then
			local kind = name:match("^%a+") :: string
			local look = EyeShape.Look[kind]
			part = ball(kind, look[1], look[2])
			parts[name] = part
		end
		-- El tamaño solo se toca cuando cambia de verdad: casi siempre, solo al parpadear.
		if (part.Size - size).Magnitude > 0.03 then
			part.Size = size
		end
		count += 1
		order[count], frames[count] = part, cf
	end

	Net.on("noise", function(value: number)
		State.eye.noise = value
	end)
	Net.on("eye", function(state: string, ends: number, culprit: number)
		local eye = State.eye
		eye.state, eye.ends, eye.culprit = state, ends, culprit
		if state == "stirring" then
			Fx.play("Stir")
		elseif state == "open" then
			Fx.play("Open")
			Fx.shake(1.2)
			-- El párpado salta: tinta roja y una onda que barre el campo.
			local center = World.center()
			local toward = (Workspace.CurrentCamera.CFrame.Position - center) * Vector3.new(1, 0, 1)
			local front = center + (if toward.Magnitude > 1 then toward.Unit else Vector3.zAxis) * 30
			Vfx.at("Drops", front + Vector3.new(0, HEIGHT, 0), 26, { scale = 5, color = Vfx.Red })
			Vfx.at("Splash", front + Vector3.new(0, HEIGHT, 0), 3, { scale = 6, color = Vfx.Red })
			Vfx.at("Ring", center + Vector3.new(0, 1, 0), 1, { scale = 16, color = Vfx.Red })
			local camera = Workspace.CurrentCamera
			if not State.flying then
				camera.FieldOfView = 64
				TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { FieldOfView = 70 }):Play()
			end
		else
			eye.noise = 0
		end
		State.fire("eye", state, culprit)
	end)

	-- Mientras está abierto, llora.
	local duct = Instance.new("Part")
	duct.Name = "Tears"
	duct.Size = Vector3.new(SIZE * 0.6, 2, 3)
	duct.Transparency = 1
	duct.Anchored = true
	duct.CanCollide = false
	duct.CanTouch = false
	duct.CanQuery = false
	duct.Parent = folder
	local tears = Vfx.hold("Tear", duct, 9)
	Vfx.power(tears, 0)

	RunService.PreRender:Connect(function(dt)
		local storm = State.storm
		if not storm then
			return
		end
		local eye = State.eye
		local now = World.now()
		local phase = World.phase()
		local goal = 0
		if phase.ef > 0 then
			if eye.state == "open" then
				goal = 1
			elseif eye.state == "stirring" then
				goal = 0.16 + math.noise(now * 3, 4) * 0.1
			else
				-- Con el ruido alto entreabre el párpado: se ve venir.
				goal = math.max(0, eye.noise - 0.6) * 0.3
			end
		end
		open += (goal - open) * math.min(1, dt * (if eye.state == "open" then 14 else 6))
		local visible = open > 0.015
		Vfx.power(tears, if open > 0.7 then 1 else 0)
		if visible ~= shown then
			shown = visible
			for _, part in parts do
				part.Transparency = if visible then 0 else 1
			end
		end
		if not visible then
			return
		end
		local camera = Workspace.CurrentCamera.CFrame
		local center = World.center() + StormMath.sway(now, HEIGHT)
		local flat = (camera.Position - center) * Vector3.new(1, 0, 1)
		local toward = if flat.Magnitude > 1 then flat.Unit else Vector3.zAxis
		local base = center + toward * (StormMath.funnelRadius(HEIGHT, phase.ef) + 9) + Vector3.new(0, HEIGHT, 0)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local face = CFrame.lookAt(base, camera.Position)
		-- La pupila persigue al jugador, con pequeños saltos como los de un ojo de verdad.
		local aim = if root then face:PointToObjectSpace(root.Position).Unit else Vector3.new(0, 0, -1)
		local jitter = Vector2.new(math.noise(math.floor(now * 2.5), 1), math.noise(math.floor(now * 2.5), 9)) * 0.05
		gaze = gaze:Lerp(
			Vector2.new(math.clamp(aim.X, -0.5, 0.5), math.clamp(aim.Y, -0.5, 0.5)) * 0.7 + jitter,
			math.min(1, dt * 12)
		)
		duct.CFrame = face * CFrame.new(0, -SIZE * 0.24, -4)
		count = 0
		EyeShape.draw(put, face, SIZE, open, gaze.X * 0.35, gaze.Y * 0.08, now)
		Workspace:BulkMoveTo(order, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return EyeView
