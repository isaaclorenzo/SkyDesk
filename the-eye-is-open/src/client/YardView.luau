--!strict
-- Carteles sobre los objetos expuestos, el tarro de dinero y la máquina de fuerza; huecos encendidos o apagados.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared.Items)
local ItemVisual = require(Shared.ItemVisual)
local Gear = require(Shared.Gear)
local Layout = require(Shared.Layout)
local Format = require(Shared.Format)
local State = require(script.Parent.State)
local Theme = require(script.Parent.ui.Theme)
local Fx = require(script.Parent.Fx)
local World = require(script.Parent.World)

local YardView = {}
local new, text = Theme.new, Theme.text
local player = Players.LocalPlayer

local function billboard(adornee: BasePart, size: Vector2, offset: number, distance: number): BillboardGui
	return new("BillboardGui", {
		Adornee = adornee,
		Size = UDim2.fromScale(size.X, size.Y),
		StudsOffsetWorldSpace = Vector3.new(0, offset, 0),
		MaxDistance = distance,
		LightInfluence = 0,
		AlwaysOnTop = false,
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

local function scaled(message: string, props: any, outline: number?): TextLabel
	local label = text(message, 20, props, outline or 2)
	label.TextScaled = true
	return label
end

local labels: { [Instance]: BillboardGui } = {}
local function label(model: Instance)
	if not model:IsA("Model") or labels[model] then
		return
	end
	local primary = model.PrimaryPart
	local kind: any = model:GetAttribute("Kind")
	local def = kind and Items.ById[kind]
	if not primary or not def then
		return
	end
	local variant: any = model:GetAttribute("Variant")
	local stars: number = (model:GetAttribute("Stars") :: any) or 0
	local gui = billboard(primary, Vector2.new(8.5, 3), (model:GetAttribute("Half") :: number) + 1.9, 48)
	scaled(
		Items.displayName(kind, if variant ~= "" then variant else nil, model:GetAttribute("SizeTier") :: any),
		{ Size = UDim2.fromScale(1, 0.42), TextColor3 = Items.RarityColor[def.rarity], Parent = gui }
	)
	scaled(Format.cash(model:GetAttribute("Income") :: any) .. "/s", {
		Position = UDim2.fromScale(0, 0.4),
		Size = UDim2.fromScale(1, 0.34),
		TextColor3 = Color3.fromHex("C9DE86"),
		Parent = gui,
	})
	if stars > 0 then
		scaled(
			string.rep("⭐", stars),
			{ Position = UDim2.fromScale(0, 0.72), Size = UDim2.fromScale(1, 0.28), Parent = gui }
		)
	end
	labels[model] = gui
end

local function yards(): Instance?
	local map = Workspace:WaitForChild("Map", 20)
	return map and map:WaitForChild("Yards", 20)
end

local function watchSlots(yard: Instance)
	local pads = yard:WaitForChild("Pads", 20)
	if not pads then
		return
	end
	local function refresh()
		local slots: number = (yard:GetAttribute("Slots") :: any) or 0
		for _, pad in pads:GetChildren() do
			local index: any = pad:GetAttribute("Slot")
			if pad:IsA("BasePart") and index then
				local open = index <= slots
				pad.Transparency = if open then 0 else 0.75
				pad.Color = if open then Color3.fromHex("F0DDB0") else Color3.fromHex("9A9B78")
			end
		end
	end
	yard:GetAttributeChangedSignal("Slots"):Connect(refresh)
	pads.ChildAdded:Connect(refresh)
	refresh()
end

function YardView.start()
	for _, model in CollectionService:GetTagged("YardItem") do
		task.spawn(label, model)
	end
	CollectionService:GetInstanceAddedSignal("YardItem"):Connect(label)
	-- Las colecciones ajenas, más ligeras en el móvil; la tuya, entera.
	local function lighten(model: Instance)
		if World.lite() and model:GetAttribute("Owner") ~= player.UserId then
			ItemVisual.strip(model)
		end
	end
	-- El mapa también tiene adornos de los que un teléfono puede prescindir.
	task.spawn(function()
		local map = Workspace:WaitForChild("Map")
		task.wait(2)
		if World.lite() then
			for _, part in map:GetDescendants() do
				if part.Name == "Detail" then
					part:Destroy()
				end
			end
		end
	end)
	for _, model in CollectionService:GetTagged("YardItem") do
		lighten(model)
	end
	CollectionService:GetInstanceAddedSignal("YardItem"):Connect(lighten)
	CollectionService:GetInstanceRemovedSignal("YardItem"):Connect(function(model)
		if labels[model] then
			labels[model]:Destroy()
			labels[model] = nil
		end
	end)
	task.spawn(function()
		local holder = yards()
		if holder then
			for _, yard in holder:GetChildren() do
				task.spawn(watchSlots, yard)
			end
			holder.ChildAdded:Connect(watchSlots)
		end
	end)

	-- Tarro y máquina de tu parcela
	local jarAnchor: BasePart, trainerAnchor: BasePart
	local jarGui: any, trainerGui: any
	local jarText: any, jarSub: any, trainerText: any, trainerSub: any
	local function anchor(): BasePart
		return new("Part", {
			Size = Vector3.one,
			Transparency = 1,
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			Parent = Fx.folder,
		})
	end
	local built = false
	State.on("profile", function(p)
		if not built then
			built = true
			local yard = Layout.yardCFrame(p.yard)
			jarAnchor, trainerAnchor = anchor(), anchor()
			jarAnchor.CFrame = yard * CFrame.new(Layout.JarOffset + Vector3.new(0, 9, 0))
			trainerAnchor.CFrame = yard * CFrame.new(Layout.TrainerOffset + Vector3.new(0, 11, 0))
			jarGui = billboard(jarAnchor, Vector2.new(13, 4.4), 0, 220)
			jarText = scaled(
				"$0",
				{ Size = UDim2.fromScale(1, 0.6), TextColor3 = Color3.fromHex("C9DE86"), Parent = jarGui },
				3
			)
			jarSub = scaled(
				"STEP HERE TO COLLECT",
				{ Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.3), Parent = jarGui }
			)
			trainerGui = billboard(trainerAnchor, Vector2.new(13, 4.4), 0, 120)
			trainerText = scaled(
				"TUG-O-MATIC",
				{ Size = UDim2.fromScale(1, 0.5), TextColor3 = Color3.fromHex("F2C24A"), Parent = trainerGui },
				3
			)
			trainerSub = scaled(
				"",
				{ Position = UDim2.fromScale(0, 0.55), Size = UDim2.fromScale(1, 0.35), Parent = trainerGui }
			)
		end
		trainerSub.Text =
			string.format("Stand here: +%s 💪/s", Format.short(Gear.Trainers[p.trainer].gain * (1 + 0.5 * p.rank)))
	end)
	RunService.PreRender:Connect(function()
		local p = State.profile
		if built and p then
			jarText.Text = Format.cash(p.jar)
			-- De cerca dejan de crecer para no tapar la pantalla.
			local eye = Workspace.CurrentCamera.CFrame.Position
			for gui, base in { [jarGui] = jarAnchor, [trainerGui] = trainerAnchor } :: { [any]: BasePart } do
				local f = math.min(1, (base.Position - eye).Magnitude / 36)
				gui.Size = UDim2.fromScale(13 * f, 4.4 * f)
			end
			jarSub.Visible = p.jar >= 1
			trainerText.TextColor3 = if player:GetAttribute("Training")
				then Color3.fromHex("C9DE86")
				else Color3.fromHex("F2C24A")
		end
	end)
end

return YardView
