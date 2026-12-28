--!strict
-- Guía sin pantallas de tutorial: una flecha y una frase según lo que toque hacer ahora.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.Gear)
local Layout = require(Shared.Layout)
local StormMath = require(Shared.StormMath)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Hook = require(script.Parent.Hook)
local Fx = require(script.Parent.Fx)
local Theme = require(script.Parent.ui.Theme)

local Guide = {}
local player = Players.LocalPlayer

function Guide.start()
	local new = Theme.new
	local rootFrame = Theme.canvas("Guide", 0)
	local banner = Theme.text("", 34, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 170),
		Size = UDim2.fromOffset(900, 44),
		Visible = false,
		Parent = rootFrame,
	}, 4)
	banner.TextColor3 = Theme.Yellow

	-- Flecha en el suelo desde el jugador hasta el destino
	local target = new("Part", {
		Name = "GuideTarget",
		Size = Vector3.one,
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Parent = Fx.folder,
	})
	local a1 = new("Attachment", { Parent = target })
	local beam = new("Beam", {
		Attachment1 = a1,
		Width0 = 2.6,
		Width1 = 2.6,
		FaceCamera = false,
		Segments = 1,
		LightInfluence = 0,
		LightEmission = 0.4,
		Color = ColorSequence.new(Theme.Yellow),
		Transparency = NumberSequence.new(0.35),
		Enabled = false,
		Parent = target,
	})
	local ring = new("Part", {
		Name = "GuideRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 11, 11),
		Material = Enum.Material.Neon,
		Color = Theme.Yellow,
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Parent = Fx.folder,
	})
	local a0: Attachment? = nil

	-- Radar de tormenta: marca lo mejor que puedes arrancar ahora mismo
	local radar = new("BillboardGui", {
		Size = UDim2.fromOffset(120, 60),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local radarText = Theme.text("📡", 26, { Size = UDim2.fromScale(1, 1), Parent = radar }, 3)

	local function point(goal: Vector3?, message: string?, root: BasePart)
		if message then
			banner.Text = message
			banner.Visible = true
		else
			banner.Visible = false
		end
		if goal then
			if not a0 or a0.Parent ~= root then
				if a0 then
					a0:Destroy()
				end
				-- Girada para que la flecha quede tumbada en el suelo
				a0 = new(
					"Attachment",
					{ CFrame = CFrame.new(0, -2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Parent = root }
				)
			end
			a1.CFrame = CFrame.Angles(0, 0, math.rad(90))
			target.CFrame = CFrame.new(goal.X, 0.5, goal.Z)
			beam.Attachment0 = a0
			beam.Enabled = true
			ring.CFrame = CFrame.new(goal.X, 0.35, goal.Z) * CFrame.Angles(0, 0, math.rad(90))
			ring.Transparency = 0.5 + math.sin(os.clock() * 5) * 0.2
		else
			beam.Enabled = false
			ring.Transparency = 1
		end
	end

	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		if clock < 0.1 then
			return
		end
		clock = 0
		local p = State.profile
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not p or not root or not State.storm then
			return
		end
		local phase = World.phase()
		local yard = Layout.yardCFrame(p.yard)
		if State.flying or State.indoors then
			point(nil, nil, root)
		elseif ((player:GetAttribute("Carrying") :: any) or 0) > 0 and not State.tug then
			point(
				yard:PointToWorldSpace(Vector3.new(0, 0, -22)),
				if p.stats.pulls <= 3 then "TAKE IT TO YOUR YARD!" else nil,
				root
			)
		elseif State.tug then
			point(nil, if p.stats.pulls < 1 then "HOLD TO PULL IT OUT!" else nil, root)
		elseif p.stats.pulls == 0 then
			local loot: any = nil
			if phase.ef == 0 then
				local nearest = 1e9
				for _, entity in World.entities do
					local rec = entity.rec
					if rec.ground and rec.weight <= p.power * 2.5 then
						local distance = (rec.ground - root.Position).Magnitude
						if distance < nearest then
							loot, nearest = entity, distance
						end
					end
				end
			end
			if loot then
				point(loot.rec.ground, "GRAB IT!", root)
			elseif phase.ef == 0 then
				point(nil, "NIGHT IS COMING. GET READY!", root)
			elseif State.target then
				point(nil, "HOOK IT!", root)
			else
				-- Hasta el borde del viento, sin meterle dentro del embudo.
				local center = World.center()
				local away = (root.Position - center) * Vector3.new(1, 0, 1)
				local edge = StormMath.captureRadius(phase.ef) + 14
				point(
					center + (if away.Magnitude > 1 then away.Unit else Vector3.xAxis) * math.min(edge, away.Magnitude),
					"GET CLOSER TO THE STORM!",
					root
				)
			end
		elseif State.reading then
			point(nil, nil, root) -- de uno en uno: primero la ficha, luego el consejo
		elseif p.launcher == 1 and p.cash >= Gear.Launchers[2].cost then
			point(nil, "OPEN 🛠️ GEAR AND UPGRADE YOUR LAUNCHER!", root)
		elseif p.launcher == 1 and p.jar + p.cash >= Gear.Launchers[2].cost and #p.items > 0 then
			point(yard:PointToWorldSpace(Layout.JarOffset), "COLLECT YOUR CASH!", root)
		else
			point(nil, nil, root)
		end

		-- Radar (pase) y flecha de rescate para el dueño
		local mark: any = nil
		local tag = "📡"
		for _, entity in World.entities do
			if entity.rec.rescue == player.UserId then
				mark, tag = entity, "⭐ RESCUE!"
				break
			end
		end
		if not mark and p.passes.StormRadar and not State.tug and phase.ef > 0 then
			local best = 0
			local range = Gear.Launchers[p.launcher].range
			for _, entity in World.entities do
				local rec = entity.rec
				if
					not rec.ground
					and not rec.boss
					and not rec.rescue
					and not rec.tug
					and rec.h < range
					and Hook.difficulty(rec.weight) ~= "heavy"
					and rec.weight > best
				then
					mark, best = entity, rec.weight
				end
			end
		end
		radar.Enabled = mark ~= nil and not State.indoors
		if mark then
			radar.Adornee = mark.root
			radarText.Text = tag
		end
	end)
	player.CharacterAdded:Connect(function()
		a0 = nil
	end)
end

return Guide
