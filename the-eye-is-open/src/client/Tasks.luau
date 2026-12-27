--!strict
-- "¿Y ahora qué?": una sola línea con lo que hay que hacer, y una marca en el mundo que dice dónde.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Almanac = require(Shared.Almanac)
local Format = require(Shared.Format)
local Layout = require(Shared.Layout)
local Net = require(Shared.Net)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local Drawings = require(script.Parent.Drawings)
local Fx = require(script.Parent.Fx)
local Ink = require(script.Parent.Ink)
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
	Net.on("chore", function(id: string, ends: number, done: { number })
		State.chore = { id = id, ends = ends, done = done }
		Fx.play(if id == "Phone" then "Radio" else "Upgrade", 0.7)
	end)
	Net.on("choreAt", function(done: { number })
		if State.chore then
			State.chore.done = done
		end
	end)
	Net.on("choreEnd", function(id: string, result: string)
		State.chore = nil
		local chore = Almanac.ChoreById[id]
		if chore and result == "done" then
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
					for i, place in places do
						total += chore.done[i] or 0
						show(
							def.icon,
							place,
							root,
							Layout.PlaceReach,
							(chore.done[i] or 0) >= def.seconds / #places - 0.01
						)
					end
					say(
						def.id,
						def.icon,
						def.name,
						if now % 8 < 4.5 then def.how else "Reward: " .. def.reward,
						Format.time(math.max(0, chore.ends - now)),
						total / def.seconds
					)
				end
				local hour = State.hour
				if hour and hour.hour.id == "RollCall" and now < hour.ends then
					show("🪣", Layout.Well, root, 26)
				end
				if wanted then
					show("📜", State.page :: Vector3, root, 0)
					if not strip.Visible then
						local lead = if p.story.pages == 0 and p.story.edition == 1
							then "The storm dropped a page of the almanac"
							else string.format("You have %d of %d", p.story.pages, Almanac.PageCount)
						say("page", "📜", "FIND TONIGHT'S PAGE", lead, "", nil)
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
			if State.bigOne or State.reading then
				strip.Visible = false -- ahí va la barra de The Hollow, o lo que estés leyendo
			end
		end
		for i = used + 1, #marks do
			marks[i].gui.Enabled = false
			marks[i].ring.Transparency = 1
		end
	end)
end

return Tasks
