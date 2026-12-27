--!strict
-- El vuelo: subes en espiral, puedes coger algo al vuelo y el tornado te escupe hacia tu parcela.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StormMath = require(Shared.StormMath)
local Layout = require(Shared.Layout)
local Almanac = require(Shared.Almanac)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)

local Flight = {}
local player = Players.LocalPlayer
local info: { t0: number, a0: number, ef: number, from: CFrame, thrown: boolean, grabbed: boolean }? = nil
Flight.candidate = nil :: World.Entity?

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function zoom(fov: number, seconds: number)
	TweenService:Create(Workspace.CurrentCamera, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { FieldOfView = fov })
		:Play()
end

-- Lanzamiento en parábola que cae delante de tu parcela.
local function throwHome(root: BasePart)
	local target = Layout.yardCFrame(State.profile.yard):PointToWorldSpace(Vector3.new(0, 3, -44))
	local seconds = 2
	local delta = target - root.Position
	local flat = Vector3.new(delta.X, 0, delta.Z) / seconds
	root.AssemblyLinearVelocity = flat + Vector3.new(0, delta.Y / seconds + Workspace.Gravity * seconds / 2, 0)
	root.AssemblyAngularVelocity = Vector3.new(6, 3, 5)
end

local trail = 0
local function step()
	local flight = info
	if not flight then
		return
	end
	local humanoid, root = parts()
	if not humanoid or not root then
		return
	end
	local t = World.now() - flight.t0
	if t < StormMath.FlightSpin then
		local goal = World.center() + StormMath.flightOffset(t, flight.a0, flight.ef)
		local spin = CFrame.Angles(t * 5, t * 7, t * 3)
		local blend = StormMath.smooth(t / 0.4)
		root.CFrame = CFrame.new(flight.from.Position:Lerp(goal, blend)) * spin
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		if os.clock() - trail > 0.12 then
			trail = os.clock()
			Vfx.at("Scrap", root.Position, 2, { scale = 1.2 })
			Vfx.at("Puff", root.Position, 1, { color = Vfx.Dust })
		end
		-- Lo más valioso que puedes coger ahora mismo
		local best: World.Entity?, bestWeight = nil, 0
		if State.canGrab and not flight.grabbed then
			for _, entity in World.entities do
				local rec = entity.rec
				if
					not rec.ground
					and not rec.tug
					and not rec.boss
					and not rec.rescue
					and rec.weight <= State.profile.power * 2
				then
					if (entity.position - root.Position).Magnitude < 45 and rec.weight > bestWeight then
						best, bestWeight = entity, rec.weight
					end
				end
			end
		end
		Flight.candidate = best
	elseif not flight.thrown then
		flight.thrown = true
		Flight.candidate = nil
		throwHome(root)
		Fx.play("Yank", 1.3)
		Vfx.at("Puff", root.Position, 10, { scale = 2 })
		Vfx.at("Scrap", root.Position, 12, { scale = 1.4 })
		zoom(70, 1)
	end
end

function Flight.start()
	Net.on("flight", function(userId: number, t0: number, a0: number, ef: number, reason: string, canGrab: boolean)
		if userId ~= player.UserId then
			local who = Players:GetPlayerByUserId(userId)
			if who then
				State.fire(
					"hint",
					(
						if reason == "eye"
							then "👁️ It saw "
							elseif reason == "scarecrow" then "🌾 The scarecrow got "
							elseif Almanac.Alias[reason] then Almanac.ById[Almanac.Alias[reason]].icon
								.. " "
								.. Almanac.ById[Almanac.Alias[reason]].name
								.. " took "
							else "🌪️ The storm took "
					) .. who.DisplayName
				)
			end
			return
		end
		local humanoid, root = parts()
		if not humanoid or not root then
			return
		end
		info = { t0 = t0, a0 = a0, ef = ef, from = root.CFrame, thrown = false, grabbed = false }
		State.flying = true
		State.canGrab = canGrab
		State.flightStart = os.clock()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		Fx.play("Yank")
		Fx.shake(2)
		Vfx.thud(root.Position - Vector3.new(0, 2.8, 0), 1.6)
		zoom(95, 0.5)
		State.fire("flight", reason)
	end)
	Net.on("landed", function(userId: number)
		if userId ~= player.UserId then
			return
		end
		info = nil
		State.flying = false
		Flight.candidate = nil
		local humanoid, root = parts()
		if humanoid and root then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			root.AssemblyAngularVelocity = Vector3.zero
			Vfx.thud(root.Position - Vector3.new(0, 2.8, 0), 1.3, Vfx.Dust)
			Vfx.at("Leaf", root.Position, 6)
		end
		Fx.shake(1.2)
		Workspace.CurrentCamera.FieldOfView = 70
		State.fire("landed")
	end)
	State.on("grabPressed", function()
		local flight = info
		local candidate = Flight.candidate
		if flight and candidate and not flight.grabbed then
			flight.grabbed = true
			Net.toServer("grab", candidate.rec.id)
			Fx.play("Hook")
		end
	end)
	player.CharacterAdded:Connect(function()
		info = nil
		State.flying = false
		State.tug = nil
		Workspace.CurrentCamera.FieldOfView = 70
	end)
	RunService.PreSimulation:Connect(step)
end

return Flight
