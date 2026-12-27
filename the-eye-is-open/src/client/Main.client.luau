--!strict
-- Arranque del cliente.
local StarterGui = game:GetService("StarterGui")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Client = script.Parent
local State = require(Client.State)
local Fx = require(Client.Fx)
local World = require(Client.World)
local Hook = require(Client.Hook)
local Flight = require(Client.Flight)
local YardView = require(Client.YardView)
local Guide = require(Client.Guide)
local Night = require(Client.Night)
local EyeView = require(Client.EyeView)
local Scares = require(Client.Scares)
local Hud = require(Client.ui.Hud)
local Panels = require(Client.ui.Panels)
local Popups = require(Client.ui.Popups)
local Drawings = require(Client.Drawings)
local Tasks = require(Client.Tasks)
local Spots = require(Client.Spots)
local Vibe = require(Client.Vibe)
local Air = require(Client.Air)
local Attic = require(Client.Attic)
local Book = require(Client.ui.Book)

Net.on("profile", function(profile)
	State.profile = profile
	Fx.applySettings()
	State.fire("profile", profile)
end)
Net.on("tick", function(jar: number, power: number, seconds: number)
	local p = State.profile
	if p then
		p.jar, p.power, p.gifts.seconds = jar, power, seconds
	end
end)
State.on("settings", Fx.applySettings)

-- La mochila de Roblox no se usa y ocupa sitio en móvil.
task.spawn(function()
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

-- Empieza con la cámara alejada: el tornado tiene que caber en pantalla.
task.spawn(function()
	local player = game:GetService("Players").LocalPlayer
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	player.CameraMinZoomDistance = 24
	task.wait(0.5)
	player.CameraMinZoomDistance = 8
end)

World.start()
Hud.start(Panels.open)
Panels.start()
Popups.start()
Hook.start()
Flight.start()
YardView.start()
Guide.start()
Night.start()
EyeView.start()
Scares.start()
Drawings.start()
Tasks.start()
Spots.start()
Vibe.start()
Air.start()
Attic.start()
Book.start()
Net.toServer("ready")
