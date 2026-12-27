--!strict
-- Sonidos, sacudidas de cámara y partículas.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local State = require(script.Parent.State)
local Vfx = require(script.Parent.Vfx)

local Fx = {}

-- Sonidos incluidos en Roblox, por si aún no has subido los tuyos: { archivo, tono, volumen }
local BUILTIN: { [string]: { any } } = {
	Hook = { "rbxasset://sounds/Rubber band sling shot.wav", 1, 0.5 },
	Reel = { "rbxasset://sounds/clickfast.wav", 1.4, 0.25 },
	Perfect = { "rbxasset://sounds/electronicpingshort.wav", 1.5, 0.6 },
	Snap = { "rbxasset://sounds/snap.mp3", 0.9, 0.8 },
	Cash = { "rbxasset://sounds/electronicpingshort.wav", 1.15, 0.5 },
	Catch = { "rbxasset://sounds/bass.wav", 1.3, 0.6 },
	RareCatch = { "rbxasset://sounds/victory.wav", 1, 0.6 },
	Upgrade = { "rbxasset://sounds/victory.wav", 1.25, 0.5 },
	Thunder = { "rbxasset://sounds/collide.wav", 0.35, 0.9 },
	Yank = { "rbxasset://sounds/Rocket whoosh 01.wav", 0.9, 0.7 },
	Click = { "rbxasset://sounds/switch.wav", 1.2, 0.3 },
	Stir = { "rbxasset://sounds/bass.wav", 0.35, 0.9 },
	Open = { "rbxasset://sounds/collide.wav", 0.2, 1 },
	Scare = { "rbxasset://sounds/collide.wav", 1.7, 1 },
	LightsOut = { "rbxasset://sounds/switch.wav", 0.5, 0.9 },
	Dawn = { "rbxasset://sounds/victory.wav", 0.85, 0.5 },
	Radio = { "rbxasset://sounds/clickfast.wav", 0.6, 0.4 },
	Page = { "rbxasset://sounds/electronicpingshort.wav", 0.8, 0.5 },
	Goat = { "rbxasset://sounds/electronicpingshort.wav", 0.45, 0.9 },
	Growl = { "rbxasset://sounds/bass.wav", 0.5, 0.9 },
	Creak = { "rbxasset://sounds/switch.wav", 0.35, 0.8 },
	Stair = { "rbxasset://sounds/collide.wav", 0.5, 0.8 },
	Tally = { "rbxasset://sounds/electronicpingshort.wav", 0.6, 0.45 },
	Giggle = { "rbxasset://sounds/electronicpingshort.wav", 2, 0.5 },
}

local sfx = Instance.new("SoundGroup")
sfx.Name = "Effects"
sfx.Parent = SoundService
local music = Instance.new("SoundGroup")
music.Name = "Music"
music.Volume = 0.5
music.Parent = SoundService

local function make(name: string): Sound?
	local id = (Config.Sounds :: any)[name]
	local builtin = BUILTIN[name]
	if id == 0 and not builtin then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	if id ~= 0 then
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = 0.6
	else
		sound.SoundId = builtin[1]
		sound.PlaybackSpeed = builtin[2]
		sound.Volume = builtin[3]
	end
	sound.SoundGroup = sfx
	return sound
end

local bank: { [string]: Sound } = {}
function Fx.play(name: string, pitch: number?, volume: number?)
	if not bank[name] then
		local new = make(name)
		if not new then
			return
		end
		new.Parent = SoundService
		new:SetAttribute("Pitch", new.PlaybackSpeed)
		new:SetAttribute("Vol", new.Volume)
		bank[name] = new
	end
	local sound = bank[name]
	sound.PlaybackSpeed = (sound:GetAttribute("Pitch") :: number) * (pitch or 1)
	sound.Volume = (sound:GetAttribute("Vol") :: number) * (volume or 1)
	sound:Play()
end

-- Bucles (música, viento, sirena): solo suenan si has puesto tu propio audio.
local loops: { [string]: Sound } = {}
-- pitch: la misma música, a la mitad de velocidad, deja de ser alegre.
function Fx.loop(name: string, volume: number, pitch: number?, fast: number?)
	local id = (Config.Sounds :: any)[name]
	if id == 0 then
		return
	end
	local sound = loops[name]
	if not sound then
		local new = Instance.new("Sound")
		new.Name = name
		new.SoundId = "rbxassetid://" .. id
		new.Looped = true
		new.Volume = 0
		new.SoundGroup = if name == "Music" then music else sfx
		new.Parent = SoundService
		new:Play()
		loops[name] = new
		sound = new
	end
	sound.Volume += (volume - sound.Volume) * (fast or 0.1)
	if pitch then
		sound.PlaybackSpeed += (pitch - sound.PlaybackSpeed) * 0.03
	end
end

function Fx.applySettings()
	local settings = State.profile and State.profile.settings
	if settings then
		music.Volume = if settings.music then 0.5 else 0
		sfx.Volume = if settings.sfx then 1 else 0
	end
end

---------------------------------------------------------------- Sacudida
local shake = 0
local constant = 0
function Fx.shake(amount: number)
	shake = math.min(2.5, math.max(shake, amount))
end
function Fx.rumble(amount: number)
	constant = amount
end
RunService.Heartbeat:Connect(function(dt)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local total = shake + constant
		if total > 0.005 then
			local t = os.clock() * 26
			humanoid.CameraOffset = Vector3.new(math.noise(t, 1), math.noise(t, 2), math.noise(t, 3)) * total
		elseif humanoid.CameraOffset ~= Vector3.zero then
			humanoid.CameraOffset = Vector3.zero
		end
	end
	shake = math.max(0, shake - dt * 2.6)
end)

---------------------------------------------------------------- Explosiones
local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = Workspace
Fx.folder = folder

-- Un golpe de luz que se apaga solo.
function Fx.flash(position: Vector3, color: Color3, range: number, seconds: number)
	local part = Instance.new("Part")
	part.Name = "Flash"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Position = position
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 6
	light.Parent = part
	part.Parent = folder
	TweenService
		:Create(light, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 })
		:Play()
	Debris:AddItem(part, seconds + 0.1)
end

local function strand(from: Vector3, to: Vector3, joints: number, wander: number, width: number)
	local last = from
	for i = 1, joints do
		local point = from:Lerp(to, i / joints)
		if i < joints then
			point += Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * wander
		end
		-- Trazo de papel con contorno de tinta, como el resto del dibujo
		for layer = 1, 2 do
			local part = Instance.new("Part")
			part.Name = "Bolt"
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = if layer == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			part.Color = if layer == 1 then Color3.fromHex("FFF9D0") else Vfx.Ink
			local thick = width * (1 - i / joints * 0.4)
			part.Size =
				Vector3.new(if layer == 1 then thick else thick * 2, thick * 0.5, (point - last).Magnitude * 1.03)
			-- El contorno va siempre detrás de la luz, vista desde la cámara.
			local middle = (point + last) / 2
			part.CFrame = CFrame.lookAt(middle, point, middle - Workspace.CurrentCamera.CFrame.Position)
				* CFrame.new(0, if layer == 1 then 0 else thick * 0.5, 0)
			part.Parent = folder
			Debris:AddItem(part, 0.12 + layer * 0.08)
		end
		last = point
	end
end

-- Rayo en zigzag, con dos ramas que no llegan a ninguna parte.
function Fx.bolt(target: Vector3)
	local from = target + Vector3.new(math.random(-25, 25), 130, math.random(-25, 25))
	strand(from, target, 12, 5.5, 0.8)
	for i = 1, 2 do
		local fork = from:Lerp(target, 0.25 + i * 0.22)
		strand(fork, fork + Vector3.new(math.random(-34, 34), -26, math.random(-34, 34)), 5, 3.5, 0.4)
	end
	Fx.flash(target, Color3.fromHex("FFF3C0"), 60, 0.35)
	Vfx.at("Spark", target, 16, { scale = 1.6, color = Color3.fromHex("FFF1A8") })
	Vfx.at("Smoke", target, 4, { scale = 1.4, color = Color3.fromHex("6E655C") })
end

return Fx
