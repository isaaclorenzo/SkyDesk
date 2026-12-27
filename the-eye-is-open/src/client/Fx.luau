--!strict
-- Sonidos, sacudidas de cámara y partículas.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local State = require(script.Parent.State)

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

---------------------------------------------------------------- Confeti de piezas
local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = Workspace
Fx.folder = folder

function Fx.burst(position: Vector3, color: Color3, count: number, power: number?)
	for _ = 1, count do
		local part = Instance.new("Part")
		part.Size = Vector3.one * (0.4 + math.random() * 0.7)
		part.Color = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.5)
		part.Material = Enum.Material.Neon
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Position = position
		part.Parent = folder
		local angle = math.random() * math.pi * 2
		part.AssemblyLinearVelocity = Vector3.new(math.cos(angle), 1 + math.random(), math.sin(angle)) * (power or 28)
		part.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random()) * 20
		Debris:AddItem(part, 0.9 + math.random() * 0.5)
	end
end

-- Rayo en zigzag de arriba abajo.
function Fx.bolt(target: Vector3)
	local from = target + Vector3.new(math.random(-25, 25), 130, math.random(-25, 25))
	local last = from
	for i = 1, 7 do
		local point = from:Lerp(target, i / 7)
		if i < 7 then
			point += Vector3.new(math.random(-9, 9), 0, math.random(-9, 9))
		end
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromHex("FFF9B0")
		part.Size = Vector3.new(0.9, 0.9, (point - last).Magnitude)
		part.CFrame = CFrame.lookAt((point + last) / 2, point)
		part.Parent = folder
		Debris:AddItem(part, 0.22)
		last = point
	end
end

return Fx
