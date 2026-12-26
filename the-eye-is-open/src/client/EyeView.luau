--!strict
-- El Ojo: enorme, dentro del embudo, y siempre te mira a ti.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local StormMath = require(Shared.StormMath)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)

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
	part.Transparency = 1
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = folder
	return part
end

local open = 0 -- 0 cerrado, 1 abierto del todo
local gaze = Vector2.zero

function EyeView.openness(): number
	return open
end

function EyeView.start()
	folder.Parent = Workspace
	-- De dentro afuera: párpado, blanco, iris, pupila y brillo.
	local lid = ball("Lid", "07070D", false)
	local white = ball("White", "F2E3B8", true)
	local ring = ball("Ring", "7A1408", true)
	local iris = ball("Iris", "FF4A1C", true)
	local pupil = ball("Slit", "050508", false)
	local glint = ball("Glint", "FFFFFF", true)
	local all = { lid, white, ring, iris, pupil, glint }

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
		for _, part in all do
			part.Transparency = if visible then 0 else 1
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
		local offset = CFrame.new(gaze.X * SIZE * 0.35, gaze.Y * SIZE * 0.08 * open, -1.6)
		local height = math.max(0.02, open)
		lid.Size = Vector3.new(SIZE * 1.18, SIZE * (0.12 + 0.62 * height), 9)
		lid.CFrame = face
		white.Size = Vector3.new(SIZE, SIZE * 0.56 * height, 10)
		white.CFrame = face * CFrame.new(0, 0, -1)
		local pupilSize = SIZE * 0.42
		ring.Size = Vector3.new(pupilSize * 1.12, math.min(pupilSize * 1.12, SIZE * 0.55 * height), 7)
		ring.CFrame = face * offset * CFrame.new(0, 0, -3.2)
		iris.Size = Vector3.new(pupilSize, math.min(pupilSize, SIZE * 0.53 * height), 7)
		iris.CFrame = face * offset * CFrame.new(0, 0, -3.7)
		pupil.Size =
			Vector3.new(pupilSize * (0.2 + 0.14 * (1 - open)), math.min(pupilSize * 0.92, SIZE * 0.5 * height), 7)
		pupil.CFrame = face * offset * CFrame.new(0, 0, -4.3)
		glint.Size = Vector3.new(4, 4 * open, 3)
		glint.CFrame = face * offset * CFrame.new(-pupilSize * 0.26, pupilSize * 0.24 * open, -6.4)
	end)
end

return EyeView
