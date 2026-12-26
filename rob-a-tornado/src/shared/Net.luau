--!strict
-- Un solo canal fiable y otro rápido (para la barra de tensión). Los mensajes llevan su nombre delante.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local reliable = remotes:WaitForChild("Reliable") :: RemoteEvent
local fast = remotes:WaitForChild("Fast") :: UnreliableRemoteEvent

local Net = {}
local handlers: { [string]: (...any) -> () } = {}

function Net.on(name: string, fn: (...any) -> ())
	assert(not handlers[name], "Mensaje ya registrado: " .. name)
	handlers[name] = fn
end

if RunService:IsServer() then
	-- Límite por jugador: 40 mensajes por segundo bastan para jugar y frenan los abusos.
	local budget: { [Player]: { t: number, n: number } } = {}
	reliable.OnServerEvent:Connect(function(player: Player, name: any, ...)
		local now = os.clock()
		local b = budget[player]
		if not b or now - b.t > 1 then
			b = { t = now, n = 0 }
			budget[player] = b
		end
		b.n += 1
		if b.n > 40 or type(name) ~= "string" then
			return
		end
		local fn = handlers[name]
		if fn then
			fn(player, ...)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
	end)
else
	local function dispatch(name: string, ...)
		local fn = handlers[name]
		if fn then
			fn(...)
		end
	end
	reliable.OnClientEvent:Connect(dispatch)
	fast.OnClientEvent:Connect(dispatch)
end

function Net.toServer(name: string, ...: any)
	reliable:FireServer(name, ...)
end
function Net.to(player: Player, name: string, ...: any)
	reliable:FireClient(player, name, ...)
end
function Net.all(name: string, ...: any)
	reliable:FireAllClients(name, ...)
end
function Net.fastAll(name: string, ...: any)
	fast:FireAllClients(name, ...)
end

return Net
