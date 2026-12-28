--!strict
-- Espantapájaros: solo se mueven cuando no los miras. De día sonríen en su poste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Horror = require(Shared.Horror)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Storm = require(script.Parent.Storm)
local Night = require(script.Parent.Night)
local Flights = require(script.Parent.Flights)
local Eye = require(script.Parent.Eye)
local Story = require(script.Parent.Story)

export type Crow = {
	model: Model,
	root: BasePart,
	post: CFrame,
	half: number,
	position: Vector3,
	restUntil: number,
	target: Player?,
}

local Scarecrows = {}
local crows: { Crow } = {}
Scarecrows.crows = crows
local FLAT = Vector3.new(1, 0, 1)

local function put(crow: Crow, cf: CFrame)
	crow.position = cf.Position
	crow.root.CFrame = cf * CFrame.new(0, crow.half, 0)
end

local function goHome(crow: Crow, rest: number)
	put(crow, crow.post)
	crow.restUntil = Storm.now() + rest
	crow.target = nil
end

local function sees(session: Sessions.Session, crow: Crow, now: number): boolean
	local look = session.look
	if not look or now - look.t > 1.5 then
		return false
	end
	return Horror.sees(look.eye, look.dir, crow.position + Vector3.new(0, 5, 0))
end

local function eligible(session: Sessions.Session, now: number): BasePart?
	local root = Sessions.root(session)
	if
		not root
		or session.flight
		or now < session.flightImmune
		or session.data.stats.pulls < Config.SafeCatches
		or Night.safe(root.Position)
	then
		return nil
	end
	return root
end

local function hunt(crow: Crow, now: number, dt: number)
	local target: Sessions.Session?, targetRoot: BasePart?, best = nil, nil, Horror.CrowSight
	for _, session in Sessions.all do
		local root = eligible(session, now)
		if root then
			local distance = ((root.Position - crow.position) * FLAT).Magnitude
			if distance < best then
				target, targetRoot, best = session, root, distance
			end
		end
	end
	local before = crow.target
	crow.target = if target then (target :: Sessions.Session).player else nil
	if crow.target ~= before then
		crow.model:SetAttribute("Target", if target then (target :: Sessions.Session).player.UserId else 0)
	end
	if not target or not targetRoot then
		return
	end
	local prey = (targetRoot :: BasePart).Position
	-- Lo para la mirada de su presa, y la de cualquiera que esté cerca de él.
	for _, session in Sessions.all do
		local root = Sessions.root(session)
		local close = session == target or (root ~= nil and (root.Position - crow.position).Magnitude < 50)
		if close and sees(session, crow, now) then
			return
		end
	end
	local flat = (prey - crow.position) * FLAT
	if flat.Magnitude < Horror.CrowReach then
		goHome(crow, if Horror.learned("Restless", Storm.danger) then 9 else 25)
		Flights.begin(target, "scarecrow")
		return
	end
	if flat.Magnitude < 60 then
		Story.meet(target, "Scarecrow")
	end
	local speed = Horror.crowSpeed(Storm.ef, Storm.heat)
		* (Storm.mood.crowSpeed or 1)
		* (if Sessions.carries(target, "Feather") then 0.8 else 1)
	local goal = crow.position + flat.Unit * math.min(flat.Magnitude, speed * dt)
	if not Night.safe(goal + Vector3.new(0, 3, 0)) then
		put(crow, CFrame.lookAt(goal, Vector3.new(prey.X, goal.Y, prey.Z)))
	end
end

function Scarecrows.step(dt: number)
	local now = Storm.now()
	local mood = Storm.mood
	local awake = if Storm.ef == 0 or mood.crows == "none"
		then 0
		elseif mood.crows == "all" then Horror.CrowPosts
		else Horror.crows(Storm.ef, Sessions.countPlayers(), Storm.heat)
	if Storm.bigOne then
		-- Todo lo que anda se esconde de The Hollow: en ese momento solo hay una regla, tirar juntos.
		for _, crow in crows do
			if crow.position ~= crow.post.Position then
				goHome(crow, 0)
				crow.model:SetAttribute("Target", 0)
			end
			crow.restUntil = now + 6
		end
		return
	end
	for i, crow in crows do
		if i > awake then
			if crow.position ~= crow.post.Position then
				goHome(crow, 0)
				crow.model:SetAttribute("Target", 0)
			end
		elseif Eye.state == "asleep" and now >= crow.restUntil then
			-- Cuando el Ojo mira, hasta ellos se quedan quietos.
			hunt(crow, now, dt)
		end
	end
end

-- La campana del granero los manda a su poste.
function Scarecrows.banish(seconds: number)
	for _, crow in crows do
		goHome(crow, seconds)
		crow.model:SetAttribute("Target", 0)
	end
end

local function valid(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 5000
end

function Scarecrows.start()
	local folder = Instance.new("Folder")
	folder.Name = "Monsters"
	folder.Parent = Workspace
	-- En cada poste, uno distinto.
	local templates = ReplicatedStorage:WaitForChild("Monsters")
	for i = 1, Horror.CrowPosts do
		local kind = if i > 1 and templates:FindFirstChild("Scarecrow" .. i) then "Scarecrow" .. i else "Scarecrow"
		local model = templates:WaitForChild(kind):Clone() :: Model
		model:SetAttribute("Kind", kind)
		model.Name = "Scarecrow" .. i
		model:SetAttribute("Target", 0)
		local root = model.PrimaryPart :: BasePart
		root.Anchored = true
		local crow: Crow = {
			model = model,
			root = root,
			post = Layout.crowPost(i),
			half = model:GetAttribute("BaseOffset") :: number,
			position = Vector3.zero,
			restUntil = 0,
			target = nil,
		}
		put(crow, crow.post)
		model.Parent = folder
		table.insert(crows, crow)
	end
	-- Cada cliente cuenta unas veces por segundo hacia dónde mira su cámara.
	Net.on("look", function(player: Player, eye: any, dir: any)
		local session = Sessions.get(player)
		if session and valid(eye) and valid(dir) and dir.Magnitude > 0.5 then
			local root = Sessions.root(session)
			if root and (root.Position - eye).Magnitude < 120 then
				session.look = { eye = eye, dir = dir.Unit, t = Storm.now() }
			end
		end
	end)
end

return Scarecrows
