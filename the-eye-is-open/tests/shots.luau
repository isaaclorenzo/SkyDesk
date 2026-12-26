--!nocheck
-- Juega y hace capturas en momentos clave. Uso: lune run tests/shots <carpeta>
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local E = require("./engine")
local Bot = require("./bot")
local Snapshot = require("./snapshot")
local Vector2, Vector3, CFrame = roblox.Vector2, roblox.Vector3, roblox.CFrame
local out = process.args[1]
E.boot()
local function server(name) return E.require(E.server, E.service("ServerScriptService"):FindFirstChild("Server"):FindFirstChild(name)) end
local Sessions, Storm, Yards = server("Sessions"), server("Storm"), server("Yards")
E.step(0.05)
local bots = {}
local function join(id, name, o)
	local b = Bot.new(E.join(id, name, o), o)
	table.insert(bots, b)
	return b
end
local pc = join(101, "Ana", { ui = false })
local phone = join(102, "Beto", { input = roblox.Enum.PreferredInput.Touch, viewport = Vector2.new(844, 390) })
join(103, "Caro", {}) join(104, "Dani", { suicidal = true })
local taken = {}
local function shot(b, name)
	if taken[name] then return end
	taken[name] = true
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", Snapshot.take(b.c, name)))
	print("captura", name, math.floor(E.now))
end
local function client(b, m) return b:client(m) end
local limit = tonumber(process.args[2]) or 345
while E.now < limit do
	E.step(1 / 20)
	for _, b in bots do b:step(1 / 20) end
	local st = client(pc, "State")
	local s = Sessions.get(pc.c.player)
	if E.now > 4 then shot(pc, "01_inicio") shot(phone, "01_inicio_movil") end
	if st.target and not st.tug and E.now > 12 then shot(pc, "02_objetivo") end
	if st.tug and st.tug.progress > 0.35 and st.tug.tension > 0.5 then shot(pc, "03_tiron") end
	local ps = client(phone, "State")
	if ps.tug and ps.tug.tension > 0.7 then shot(phone, "03_tiron_movil") end
	if s and #s.carry > 0 then
		pc.carryT = pc.carryT or E.now
		if E.now - pc.carryT > 0.3 then shot(pc, "04_captura") end
		if E.now - pc.carryT > 3.4 then shot(pc, "05_llevar") end
	end
	if st.flying then pc.flyT = pc.flyT or E.now if E.now - pc.flyT > 1.4 then shot(pc, "06_vuelo") end end
	if E.now > 200 and Storm.rescueUser ~= 0 then shot(pc, "07_rescate") end
	if Storm.bigOne and E.now > 266.5 and not taken["08_bigone"] and not client(pc, "State").flying then shot(pc, "08_bigone") shot(phone, "08_bigone_movil") end
	if E.now > 328 then shot(pc, "09_lluvia") end
end
-- Parcela llena y ventanas
for _, b in { pc, phone } do E.inside(b.c, function() if not b:click("Popups", "SWAP WITH") then b:click("Popups", "SELL THE NEW ONE") end end) end
E.studio = true
local s = Sessions.get(pc.c.player)
for _, id in { "Cow", "Rex", "Toilet", "Shark", "TornadoJr", "HotDog", "Duck", "Fridge" } do
	E.inside(E.server, function() if #s.data.items >= s.data.slots then s.data.slots += 1 end Yards.add(s, { k = id, v = if id == "Cow" then "Golden" elseif id == "Rex" then "Cosmic" else nil, s = if id == "Duck" then 3 else 1, r = if id == "Cow" then 3 else 0 }) Sessions.discover(s, { k = id }) end)
end
for _ = 1, 30 do E.step(1 / 20) end
local Layout = pc:shared("Layout")
local yard = Layout.yardCFrame(s.yard)
local root = pc.c.player.Character:FindFirstChild("HumanoidRootPart")
root.CFrame = yard * CFrame.new(0, 3.5, -18) * CFrame.Angles(0, math.pi, 0)
pc.c.camera.CFrame = CFrame.lookAt((yard * CFrame.new(26, 26, -44)).Position, (yard * CFrame.new(0, 2, 2)).Position)
for _ = 1, 60 do E.step(1 / 20) end
shot(pc, "10_parcela")
for _, name in { "Gear", "Yard", "Album", "Rewards", "Rank", "Shop" } do
	for _, b in { pc, phone } do
		E.inside(b.c, function() client(b, "ui/Panels").open(name) end)
	end
	for _ = 1, 4 do E.step(1 / 20) end
	shot(pc, "2_" .. name)
	if name == "Yard" or name == "Gear" then shot(phone, "2_" .. name .. "_movil") end
end
for _, e in E.errors do print(e) end
