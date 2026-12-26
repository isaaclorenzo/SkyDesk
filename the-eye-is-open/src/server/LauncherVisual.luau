--!strict
-- Monta el lanzador en el hombro del personaje, para que todos vean lo lejos que has llegado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gear = require(Shared.Gear)
local Sessions = require(script.Parent.Sessions)

local LauncherVisual = {}

function LauncherVisual.apply(session: Sessions.Session)
	local character = session.player.Character
	local torso = character
		and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not character or not torso then
		return
	end
	local old = character:FindFirstChild("Launcher")
	if old then
		old:Destroy()
	end
	local template = ReplicatedStorage:WaitForChild("Launchers")
		:FindFirstChild(Gear.Launchers[session.data.launcher].id)
	if not template then
		return
	end
	local model = template:Clone() :: Model
	local primary = model.PrimaryPart :: BasePart
	primary.Anchored = false
	model.Name = "Launcher"
	model:PivotTo(torso.CFrame * CFrame.new(torso.Size.X / 2 + 0.45, torso.Size.Y / 2 + 0.35, -0.3))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = primary
	weld.Parent = primary
	model.Parent = character
end

return LauncherVisual
