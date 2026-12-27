--!strict
-- Apuntar, lanzar el gancho, tirar y soltar. Un solo botón en móvil, ratón o mando.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Gear = require(Shared.Gear)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Vfx = require(script.Parent.Vfx)

local Hook = {}
local player = Players.LocalPlayer
local holding = false
local lastHook = 0

local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.75
highlight.OutlineTransparency = 0
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
highlight.Enabled = false
highlight.Parent = Fx.folder

local function rootPart(who: Player): BasePart?
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

---------------------------------------------------------------- Puntería
-- "easy" | "good" | "hard" | "heavy"
function Hook.difficulty(weight: number): string
	local ratio = (State.profile and State.profile.power or 10) / weight
	return if ratio >= 2.5 then "easy" elseif ratio >= 1 then "good" elseif ratio >= 0.4 then "hard" else "heavy"
end

local function pointer(): Vector2
	local camera = Workspace.CurrentCamera
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		return UserInputService:GetMouseLocation()
	end
	return camera.ViewportSize * Vector2.new(0.5, 0.42)
end

local function pick(point: Vector2, maxPixels: number, onlyReachable: boolean): (any, number)
	local camera = Workspace.CurrentCamera
	local root = rootPart(player)
	local profile = State.profile
	if not root or not profile then
		return nil, 0
	end
	local range = Gear.Launchers[profile.launcher].range
	local now = World.now()
	local full = (player:GetAttribute("Carrying") or 0) >= profile.carryCap
	local best, bestScore = nil, math.huge
	for _, entity in World.entities do
		local rec = entity.rec
		if rec.ground or os.clock() - entity.born < 1 then
			continue
		end
		if rec.reserved and rec.reserved ~= player.UserId and now < rec.reservedUntil then
			continue
		end
		if full and not rec.boss and not rec.rescue and not rec.tug then
			continue
		end
		local distance = (entity.position - root.Position).Magnitude
		local reachable = rec.boss and distance < 180 or distance <= range
		if onlyReachable and not reachable then
			continue
		end
		local screen, visible = camera:WorldToViewportPoint(entity.position)
		if not visible then
			continue
		end
		local pixels = (Vector2.new(screen.X, screen.Y) - point).Magnitude
		if pixels > maxPixels then
			continue
		end
		-- Prefiere lo que está cerca del puntero; a igualdad, lo valioso que sí puedes arrancar.
		local score = pixels
		local level = Hook.difficulty(rec.weight)
		if rec.boss then
			score -= maxPixels * 0.9
		elseif rec.rescue == player.UserId or rec.reserved == player.UserId then
			score -= maxPixels * 0.5
		elseif level == "heavy" then
			score += maxPixels * 0.35
		end
		if score < bestScore then
			best, bestScore = entity, score
		end
	end
	return best, bestScore
end

function Hook.updateTarget()
	if State.tug or State.flying or State.indoors then
		State.target = nil
	else
		local camera = Workspace.CurrentCamera
		local mouse = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		State.target = pick(pointer(), camera.ViewportSize.Y * (if mouse then 0.22 else 0.45), true)
	end
	local target = State.target
	if target then
		highlight.Adornee = target.model
		World.single(target.model)
		local level = Hook.difficulty(target.rec.weight)
		highlight.OutlineColor = if level == "heavy"
			then Color3.fromHex("7E6299")
			elseif level == "hard" then Color3.fromHex("F2B632")
			else Color3.fromHex("FFF4DA")
		highlight.FillColor = World.rarityColor(target.rec.k)
		highlight.Enabled = true
	else
		highlight.Enabled = false
		World.single(nil)
	end
end

---------------------------------------------------------------- Cuerdas
type Rope = {
	beam: Beam,
	a0: Attachment,
	a1: Attachment,
	anchor: BasePart,
	born: number,
	itemId: number,
	who: Player,
	tension: number,
	pulling: boolean,
	hit: boolean,
	spit: number,
}
local ropes: { [Player]: Rope } = {}

local function dropRope(who: Player)
	local rope = ropes[who]
	if rope then
		rope.a0:Destroy()
		rope.anchor:Destroy()
		ropes[who] = nil
	end
end

local function makeRope(who: Player, itemId: number)
	dropRope(who)
	local root = rootPart(who)
	if not root then
		return
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(1.2, 1.3, -0.8)
	a0.Parent = root
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.one * 2
	anchor.Shape = Enum.PartType.Ball
	anchor.Material = Enum.Material.Neon
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Color = if who:GetAttribute("VIP") then Color3.fromHex("FFD23F") else Color3.fromHex("F2F6FA")
	anchor.CFrame = root.CFrame
	anchor.Parent = Fx.folder
	local a1 = Instance.new("Attachment")
	a1.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 0.6
	beam.Width1 = 0.9
	beam.FaceCamera = true
	beam.Segments = 12
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(0)
	local braid = Vfx.image("Rope")
	if braid then
		beam.Texture = braid
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 1.6
	end
	beam.Parent = anchor
	ropes[who] = {
		beam = beam,
		a0 = a0,
		a1 = a1,
		anchor = anchor,
		born = os.clock(),
		itemId = itemId,
		who = who,
		tension = 0,
		pulling = true,
		hit = false,
		spit = 0,
	}
	Vfx.at("Puff", root.CFrame * Vector3.new(1.2, 1.3, -3), 3, { scale = 0.5 })
end

local COOL, HOT = Color3.fromHex("F2F6FA"), Color3.fromHex("FF3B30")
local function drawRopes()
	for who, rope in ropes do
		local entity = World.entities[rope.itemId]
		local root = rootPart(who)
		if not entity or not root then
			dropRope(who)
			continue
		end
		local f = math.clamp((os.clock() - rope.born) / 0.22, 0, 1)
		local from = root.Position
		rope.anchor.CFrame = CFrame.new(from:Lerp(entity.position, f))
		if f >= 1 and not rope.hit then
			-- El gancho muerde
			rope.hit = true
			Vfx.at("Spark", entity.position, 8, { scale = 1.3 })
			Vfx.at("Ring", entity.position, 1, { scale = 0.8, up = from - entity.position })
		end
		if rope.pulling and rope.tension > 0.6 and os.clock() - rope.spit > 0.09 then
			-- A punto de romperse: escupe chispas por las dos puntas
			rope.spit = os.clock()
			local hot = Color3.fromHex("F2C24A"):Lerp(HOT, math.floor((rope.tension - 0.6) * 10) / 4)
			Vfx.at("Spark", entity.position, 2, { color = hot, scale = 0.8 + rope.tension })
			Vfx.at("Spark", rope.a0.WorldPosition, 1, { color = hot, scale = 0.35 })
		end
		local base = if who:GetAttribute("VIP") then Color3.fromHex("FFD23F") else COOL
		rope.beam.Color = ColorSequence.new(base:Lerp(HOT, rope.tension ^ 1.5))
		-- La cuerda cuelga cuando no tiras y vibra cuando está a punto de romperse.
		local sag = if rope.pulling then 0 else math.min(18, (entity.position - from).Magnitude * 0.12)
		local shiver = if rope.pulling then math.sin(os.clock() * 60) * rope.tension * 2 else 0
		rope.beam.CurveSize0 = -sag + shiver
		rope.beam.CurveSize1 = sag - shiver
	end
end

---------------------------------------------------------------- Entrada
function Hook.press(tapPoint: Vector2?)
	holding = true
	if State.flying then
		State.fire("grabPressed")
		return
	end
	if State.tug then
		Net.toServer("pull", true)
		return
	end
	if os.clock() - lastHook < 0.35 then
		return
	end
	local target = State.target
	if tapPoint then
		target = pick(tapPoint, 120, true) or nil
	end
	if target then
		lastHook = os.clock()
		Net.toServer("hook", target.rec.id)
		Fx.play("Hook")
	elseif not tapPoint then
		lastHook = os.clock()
		local far = pick(pointer(), 260, false)
		if far then
			State.fire("hint", "Too far! Get closer or upgrade your GEAR")
		end
	end
end

function Hook.release()
	holding = false
	if State.tug then
		Net.toServer("pull", false)
	end
end

function Hook.letGo()
	if State.tug then
		Net.toServer("letgo")
	end
end

function Hook.isHolding(): boolean
	return holding
end

local function isPull(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.KeyCode == Enum.KeyCode.E
		or input.KeyCode == Enum.KeyCode.ButtonR2
end

function Hook.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if isPull(input) then
			Hook.press(nil)
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			Hook.letGo()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPull(input) and holding then
			Hook.release()
		end
	end)
	-- En móvil también vale tocar el objeto directamente.
	UserInputService.TouchTap:Connect(function(positions, processed)
		if not processed and positions[1] and not State.tug and not State.flying then
			Hook.press(positions[1])
			holding = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		if holding then
			Hook.release()
		end
	end)

	Net.on("hooked", function(itemId: number, userId: number, ownerId: number, ratio: number)
		local who = Players:GetPlayerByUserId(userId)
		local entity = World.entities[itemId]
		if not who or not entity then
			return
		end
		makeRope(who, itemId)
		local rec = entity.rec
		rec.tug = rec.tug or { progress = 0, puller = Players:GetPlayerByUserId(ownerId) or who, pulling = true }
		if who == player then
			State.tug = {
				id = itemId,
				owner = ownerId == userId,
				boss = rec.boss,
				tension = 0,
				progress = 0,
				gust = 0,
				pulling = true,
				rec = rec,
				ratio = ratio,
				started = os.clock(),
			}
			State.fire("tugStart", State.tug)
			if not holding then
				Net.toServer("pull", false)
			end
		elseif State.tug and State.tug.id == itemId and not rec.boss then
			State.fire("hint", who.DisplayName .. " is helping you! TEAM PULL!")
		end
	end)
	Net.on("tugs", function(list)
		for _, row in list do
			local entity = World.entities[row[1]]
			if entity and entity.rec.tug then
				entity.rec.tug.progress = row[2]
				entity.rec.tug.pulling = false
				for _, p in row[3] do
					local who = Players:GetPlayerByUserId(p[1])
					local rope = who and ropes[who]
					if rope then
						rope.tension = p[2] / 100
						rope.pulling = p[3]
					end
					if p[3] then
						entity.rec.tug.pulling = true
					end
					local mine = State.tug
					if who == player and mine and mine.id == row[1] then
						mine.tension = p[2] / 100
						mine.pulling = p[3]
						mine.gust = p[4]
						mine.progress = row[2]
						mine.ratio = row[4]
						mine.helpers = #row[3] - 1
					end
				end
			end
		end
	end)
	local function clearMine(itemId: number)
		if State.tug and State.tug.id == itemId then
			State.tug = nil
			State.fire("tugStop")
		end
	end
	Net.on("unhook", function(itemId: number, userId: number)
		local who = Players:GetPlayerByUserId(userId)
		if who then
			dropRope(who)
			if who == player then
				clearMine(itemId)
			end
		end
	end)
	Net.on("tugEnd", function(itemId: number, _result: string)
		for who, rope in ropes do
			if rope.itemId == itemId then
				dropRope(who)
			end
		end
		local entity = World.entities[itemId]
		if entity then
			entity.rec.tug = nil
		end
		clearMine(itemId)
	end)
	Net.on("snap", function(itemId: number, userId: number)
		local entity = World.entities[itemId]
		if userId == player.UserId then
			Fx.play("Snap")
			Fx.shake(1)
			State.fire("snapped")
		end
		if entity then
			Vfx.blot(entity.position, 1.2, HOT)
			Vfx.at("Scrap", entity.position, 6)
		end
	end)
	Net.on("miss", function(text: string)
		State.fire("hint", text)
	end)
	Net.on("perfect", function(streak: number)
		Fx.play("Perfect", 1 + math.min(8, streak) * 0.07)
		local tug = State.tug
		local entity = tug and World.entities[tug.id]
		if entity then
			local size = 1 + math.min(8, streak) * 0.12
			Vfx.at("Spark", entity.position, 10, { scale = size * 1.2, color = Color3.fromHex("FFE58A") })
			Vfx.at("Ring", entity.position, 1, {
				scale = size * 0.9,
				color = Color3.fromHex("F2C24A"),
				up = Workspace.CurrentCamera.CFrame.Position - entity.position,
			})
		end
		State.fire("perfect", streak)
	end)
	Players.PlayerRemoving:Connect(dropRope)

	local reelClock = 0
	RunService.PreRender:Connect(function(dt)
		Hook.updateTarget()
		drawRopes()
		local tug = State.tug
		if tug and tug.pulling then
			reelClock += dt * (4 + tug.progress * 10)
			if reelClock > 1 then
				reelClock = 0
				Fx.play("Reel", 0.9 + tug.progress * 0.8 + tug.tension * 0.3)
			end
		end
	end)
end

return Hook
