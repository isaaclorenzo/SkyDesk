--!strict
-- Muñeco de trapo compatible con los avatares nuevos (AnimationConstraint) y los antiguos (Motor6D).
local Ragdoll = {}

local function limits(socket: BallSocketConstraint)
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true
	socket.UpperAngle = 65
	socket.TwistLowerAngle = -45
	socket.TwistUpperAngle = 45
end

function Ragdoll.set(character: Model, enabled: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	character:SetAttribute("Ragdoll", enabled)
	for _, joint in character:GetDescendants() do
		if joint.Name == "Root" or joint.Name == "RootJoint" then
			continue -- la cadera sigue unida a la raíz para que el cuerpo no se separe
		end
		if joint:IsA("AnimationConstraint") then
			-- Los avatares nuevos ya traen BallSocketConstraint: basta con soltar la animación.
			joint.Enabled = not enabled
		elseif joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
			local part0, part1 = joint.Part0 :: BasePart, joint.Part1 :: BasePart
			local socket = joint:FindFirstChild("RagdollSocket") :: BallSocketConstraint?
			if enabled and not socket then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Name, a1.Name = "RagdollA0", "RagdollA1"
				a0.CFrame, a1.CFrame = joint.C0, joint.C1
				a0.Parent, a1.Parent = part0, part1
				local new = Instance.new("BallSocketConstraint")
				new.Name = "RagdollSocket"
				new.Attachment0, new.Attachment1 = a0, a1
				limits(new)
				new.Parent = joint
			elseif not enabled and socket then
				if socket.Attachment0 then
					socket.Attachment0:Destroy()
				end
				if socket.Attachment1 then
					socket.Attachment1:Destroy()
				end
				socket:Destroy()
			end
			joint.Enabled = not enabled
		end
	end
	humanoid.AutoRotate = not enabled
end

return Ragdoll
