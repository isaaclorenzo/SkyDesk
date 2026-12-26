--!nocheck
-- Comprueba el archivo final: se abre, y contiene todos los scripts (compilables) y modelos.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("TheEyeIsOpen.rbxlx"))
local scripts, parts, bad = 0, 0, 0
for _, d in game:GetDescendants() do
	if d:IsA("BasePart") then parts += 1 end
	if d:IsA("LuaSourceContainer") then
		scripts += 1
		local ok, e = pcall(luau.compile, d.Source)
		if not ok then bad += 1 print("NO COMPILA", d:GetFullName(), e) end
	end
end
for _, path in { "ReplicatedStorage.Shared", "ReplicatedStorage.Items", "ReplicatedStorage.Launchers", "ReplicatedStorage.Monsters", "ServerScriptService.Server", "StarterPlayer.StarterPlayerScripts", "Workspace.Map" } do
	local at = game
	for name in path:gmatch("[^.]+") do at = at and at:FindFirstChild(name) end
	print(if at then "bien" else "FALTA", path, at and #at:GetChildren())
end
print(scripts .. " scripts, " .. bad .. " no compilan, " .. parts .. " piezas")
