--!strict
-- "¿Y ahora qué?": una sola línea con lo que hay que hacer, y una marca en el mundo que dice dónde.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Format = require(Shared.Format)
local ItemVisual = require(Shared.ItemVisual)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Drawings = require(script.Parent.Drawings)
local Fx = require(script.Parent.Fx)
local Ink = require(script.Parent.Ink)
local Vfx = require(script.Parent.Vfx)
local Spots = require(script.Parent.Spots)
local Theme = require(script.Parent.ui.Theme)

local Tasks = {}
local player = Players.LocalPlayer
local new, text = Theme.new, Theme.text

---------------------------------------------------------------- Marcas en el mundo
type Mark = { part: BasePart, gui: BillboardGui, icon: TextLabel, far: TextLabel, ring: BasePart }
local marks: { Mark } = {}
local function mark(i: number): Mark
	local found = marks[i]
	if found then
		return found
	end
	local function piece(name: string, size: Vector3): BasePart
		return new("Part", {
			Name = name,
			Size = size,
			Transparency = 1,
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
			Parent = Fx.folder,
		})
	end
	local part = piece("TaskMark", Vector3.one)
	local ring = piece("TaskRing", Vector3.new(0.3, 18, 18)) :: any
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Ink.Butter
	local gui = new("BillboardGui", {
		Size = UDim2.fromOffset(120, 70),
		StudsOffsetWorldSpace = Vector3.new(0, 9, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Enabled = false,
		ResetOnSpawn = false,
		Adornee = part,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local icon = text("", 36, { Size = UDim2.new(1, 0, 0, 44), Parent = gui }, 0)
	local far = text("", 17, { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 22), Parent = gui }, 2.5)
	local made: Mark = { part = part, gui = gui, icon = icon, far = far, ring = ring }
	marks[i] = made
	return made
end

local used = 0
local function show(icon: string, at: Vector3, root: BasePart, reach: number, done: boolean?)
	used += 1
	local m = mark(used)
	m.part.CFrame = CFrame.new(at)
	m.gui.Enabled = not done
	m.icon.Text = icon
	m.far.Text = math.floor(((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude) .. " m"
	m.ring.Transparency = if reach > 0 and not done then 0.55 + math.sin(os.clock() * 4) * 0.15 else 1
	if reach > 0 then
		m.ring.Size = Vector3.new(0.3, reach * 2, reach * 2)
		m.ring.CFrame = CFrame.new(at.X, 0.4, at.Z) * CFrame.Angles(0, 0, math.rad(90))
	end
end

---------------------------------------------------------------- La página
local page: Model? = nil
local function drawPage(at: Vector3?)
	if not at then
		if page then
			page:Destroy()
			page = nil
		end
		return
	end
	local model: Model
	if page then
		model = page
	else
		model = Drawings.clone("Page")
		page = model
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("FFF2D0")
		light.Range = 22
		light.Brightness = 1.6
		light.Parent = model.PrimaryPart
		model.Parent = Fx.folder
	end
	local half = model:GetAttribute("BaseOffset") :: number
	local t = os.clock();
	(model.PrimaryPart :: BasePart).CFrame = CFrame.new(at.X, half + 1 + math.sin(t * 1.6) * 0.4, at.Z)
		* CFrame.Angles(0, t * 0.8, 0)
end

---------------------------------------------------------------- La gallina
local hen: Model? = nil
local henBase = 0
-- Por dónde va: el servidor manda cada carrera entera (de dónde a dónde y cuándo) y aquí se dibuja entre medias.
local function drawHen(leg: any?, now: number): Vector3?
	if not leg then
		if hen then
			Vfx.at("Feather", hen:GetPivot().Position, 14)
			hen:Destroy()
			hen = nil
		end
		return nil
	end
	local model: Model
	if hen then
		model = hen
	else
		model = ItemVisual.create("Chicken", nil, 1, 1)
		model.Name = "Hen"
		henBase = model:GetAttribute("Half") :: number
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			end
		end
		(model.PrimaryPart :: BasePart).Anchored = true
		Ink.outline(model)
		hen = model
		model.Parent = Fx.folder
	end
	local t = math.clamp((now - leg.t0) / math.max(0.01, leg.t1 - leg.t0), 0, 1)
	local at = leg.from:Lerp(leg.to, t)
	local running = t < 1
	local hop = if running then math.abs(math.sin(now * 16)) * 1.1 else 0
	-- Parada, picotea: jadea y mira a los lados.
	local nod = if running then -8 else math.sin(now * 7) * 12 - 6
	local way = (leg.to - leg.from) * Vector3.new(1, 0, 1)
	local face = if way.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, way) else CFrame.new()
	local turn = if running then 0 else math.sin(now * 2.3) * 0.7
	(model.PrimaryPart :: BasePart).CFrame = CFrame.new(at.X, henBase + 0.2 + hop, at.Z)
		* face
		* CFrame.Angles(math.rad(nod), turn, 0)
	return at
end

---------------------------------------------------------------- La campana del granero
local ringing = 0
local function bellwork()
	local bell = Workspace:WaitForChild("Map"):WaitForChild("Scenery"):WaitForChild("BarnBell", 30)
	local hub = bell and bell:FindFirstChild("Hub") :: BasePart?
	if not bell or not hub then
		return
	end
	local home = hub.CFrame
	local parts: { BasePart }, rest: { CFrame } = {}, {}
	for _, part in bell:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(rest, home:Inverse() * part.CFrame)
		end
	end
	local frames = table.clone(rest)
	RunService.PreRender:Connect(function(dt)
		if ringing <= 0 then
			return
		end
		ringing = math.max(0, ringing - dt * 0.35)
		local turned = home * CFrame.Angles(math.rad(math.sin(os.clock() * 7) * 46 * ringing), 0, 0)
		for i, offset in rest do
			frames[i] = turned * offset
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

-- ¿Le queda algún dibujo por encontrar en la casa?
local function missing(p: any): boolean
	for _, sheet in Almanac.Sheets do
		if not p.sheets[sheet.child] then
			return true
		end
	end
	return false
end

function Tasks.start()
	local canvas = Theme.canvas("Tasks", 1)
	local strip = new("Frame", {
		Name = "Strip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 116),
		Size = UDim2.fromOffset(600, 52),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.08,
		Visible = false,
		Parent = canvas,
	}, { Theme.corner(12), Theme.stroke(Theme.Ink, 3) })
	local icon = text("", 32, { Size = UDim2.fromOffset(54, 52), Parent = strip }, 0)
	local head = text("", 20, {
		Position = UDim2.fromOffset(56, 4),
		Size = UDim2.new(1, -130, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = strip,
	}, 0)
	local how = text("", 16, {
		Position = UDim2.fromOffset(56, 27),
		Size = UDim2.new(1, -70, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = Color3.fromHex("6E5F4C"),
		Parent = strip,
	}, 0)
	local timer = text("", 21, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 3),
		Size = UDim2.fromOffset(70, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Theme.Red,
		Parent = strip,
	}, 0)
	local bar, setBar =
		Theme.bar(Theme.Green, { Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 5), Parent = strip })
	local shown = ""
	local function say(key: string, i: string, h: string, w: string, time: string, progress: number?)
		strip.Visible = true
		icon.Text, head.Text, how.Text, timer.Text = i, h, w, time
		bar.Visible = progress ~= nil
		setBar(progress or 0)
		if key ~= shown then
			shown = key
			Theme.pop(strip, 0.85)
		end
	end

	Net.on("page", function(at: Vector3?)
		State.page = at
	end)
	Net.on("chore", function(id: string, ends: number, done: { number }, aux: any)
		State.chore = { id = id, ends = ends, done = done, aux = aux }
		Fx.play(if id == "Phone" then "Radio" else "Upgrade", 0.7)
	end)
	Net.on("choreAt", function(done: { number })
		local chore = State.chore
		if chore then
			if chore.id == "Bell" and (done[1] or 0) > (chore.done[1] or 0) then
				ringing = 1
				Fx.play("Goat", 0.62, 0.9)
			end
			chore.done = done
		end
	end)
	Net.on("choreAux", function(aux: any)
		local chore = State.chore
		if chore then
			local before = chore.aux and chore.aux.say
			chore.aux = aux
			if aux.say and aux.say ~= before then
				Fx.play("Radio", 1.3)
			end
		end
	end)
	Net.on("tricked", function()
		Fx.play("Giggle", 1.2)
		State.fire("hint", "☎️ Rose didn't say!")
	end)
	task.spawn(bellwork)
	Net.on("choreEnd", function(id: string, result: string)
		State.chore = nil
		local chore = Almanac.ChoreById[id]
		if chore and result == "done" then
			if id == "Bell" then
				ringing = 1
				Fx.play("Goat", 0.5, 1)
			end
			State.fire("chore", chore)
		end
	end)
	Net.on("doll", function(mine: boolean)
		State.doll = mine
		if mine then
			Fx.play("Giggle")
		end
	end)

	RunService.PreRender:Connect(function()
		local p = State.profile
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		used = 0
		strip.Visible = false
		if p and root and State.storm and not State.indoors then
			local phase = World.phase()
			local now = World.now()
			local chore = State.chore
			local def = chore and Almanac.ChoreById[chore.id]
			local wanted = State.page and not p.pageTonight and phase.ef > 0
			drawPage(if wanted then State.page else nil)
			local aux = chore and chore.aux or {}
			local henNow = drawHen(if phase.ef > 0 then aux.hen else nil, now)
			-- Quien aún no ha sacado nada tiene bastante con la cuerda.
			local learning = p.stats.pulls < 1
			if not learning and phase.ef > 0 then
				if State.doll then
					local doll = Drawings.all.Doll
					local left = if doll then ((doll.part:GetAttribute("Ends") :: number?) or now) - now else 0
					say(
						"doll",
						"🪆",
						"GET RID OF HER!",
						"Touch another player, or run to the well",
						Format.time(math.max(0, left)),
						nil
					)
					show("🪣", Layout.Well, root, Almanac.Doll.Well)
				elseif chore and def then
					local places = Layout.Places[def.place]
					local total = 0
					local name, how = def.name, if now % 8 < 4.5 then def.how else "Reward: " .. def.reward
					for i, place in places do
						total += chore.done[i] or 0
						if def.id == "Hen" then
							continue
						elseif def.id == "Letter" then
							-- Una sola marca: primero dónde está la carta y luego adónde va.
							if (i == 1) == (aux.holder == nil) then
								show(if i == 1 then "✉️" else "🏚️", place, root, Layout.PlaceReach)
							end
							continue
						end
						show(
							def.icon,
							place,
							root,
							Layout.PlaceReach,
							(chore.done[i] or 0) >= def.seconds / #places - 0.01
						)
					end
					if henNow then
						show("🐔", henNow, root, 0)
					end
					if aux.holder == player.UserId then
						name, how =
							"YOU HAVE THE LETTER", "Take it to the old house. If the storm takes you, it blows away"
					elseif aux.holder then
						local friend = Players:GetPlayerByUserId(aux.holder)
						how = (if friend then friend.DisplayName else "Somebody") .. " has it. Keep them alive"
					elseif aux.say and ((root.Position - places[1]) * Vector3.new(1, 0, 1)).Magnitude < 16 then
						name, how = aux.say, "Only do it if ROSE says"
					end
					say(
						def.id .. (aux.say or ""),
						def.icon,
						name,
						how,
						Format.time(math.max(0, chore.ends - now)),
						total / def.seconds
					)
				end
				local hour = State.hour
				if hour and hour.hour.id == "RollCall" and now < hour.ends then
					show("🪣", Layout.Well, root, 26)
				end
				local square = Spots.square()
				if square then
					show("🖍️", square, root, 0)
				end
				if wanted then
					show("📜", State.page :: Vector3, root, 0)
					if not strip.Visible then
						local lead = if p.story.pages == 0 and p.story.edition == 1
							then "The storm dropped a page of the almanac"
							elseif p.story.edition > Almanac.Books then "Somebody left you a note"
							else string.format("You have %d of %d", p.story.pages, Almanac.PageCount)
						say(
							"page",
							"📜",
							if p.story.edition > Almanac.Books then "FIND TONIGHT'S NOTE" else "FIND TONIGHT'S PAGE",
							lead,
							"",
							nil
						)
					end
				elseif not strip.Visible and not p.visited and p.stats.seen >= 1 and not State.tug then
					-- Ya no queda nada que buscar en el campo: la casa está abierta.
					show("🏚️", Layout.House.Door, root, 0)
					say(
						"house",
						"🏚️",
						"THE OLD HOUSE IS OPEN",
						if missing(p)
							then "There's a drawing of theirs in one of the drawers"
							else "She's still counting. Go and see",
						"",
						nil
					)
				end
			end
			if State.bigOne or (State.reading and not aux.say) then
				strip.Visible = false -- ahí va la barra de The Hollow, o lo que estés leyendo
			end
		end
		if not State.chore then
			drawHen(nil, 0)
		end
		for i = used + 1, #marks do
			marks[i].gui.Enabled = false
			marks[i].ring.Transparency = 1
		end
	end)
end

return Tasks
