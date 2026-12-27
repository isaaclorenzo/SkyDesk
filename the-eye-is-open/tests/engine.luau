--!nocheck
-- Motor de Roblox simulado: tiempo virtual, instancias comprobadas contra la API real, red, DataStore y varios
-- clientes en el mismo proceso. No imita la física; sirve para ejecutar TODO el código del juego de verdad.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local FakeRandom = require("./Random")
local API = serde.decode("json", fs.readFile("tests/api.json"))
local Vector3, Vector2, CFrame, Enum = roblox.Vector3, roblox.Vector2, roblox.CFrame, roblox.Enum

local E = { errors = {}, warnings = {}, now = 0, traffic = {}, deferred = true, latency = 0.05, counts = {} }
local EPOCH = 1766700000
E.epoch = EPOCH
local SERVER = { name = "server" }
E.server = SERVER
local current = SERVER -- contexto (servidor o cliente) del hilo en marcha

local function fail(message)
	if #E.errors < 60 then
		table.insert(E.errors, string.format("[%s @%.1fs] %s", current.name, E.now, message))
	end
end

---------------------------------------------------------------- Planificador
local contextOf = setmetatable({}, { __mode = "k" })
local queue = {} -- montículo por hora
local sequence = 0
local function less(a, b)
	return a.t < b.t or (a.t == b.t and a.n < b.n)
end
local function push(t, thread, args)
	sequence += 1
	local entry = { t = t, n = sequence, thread = thread, args = args }
	table.insert(queue, entry)
	local i = #queue
	while i > 1 do
		local p = i // 2
		if not less(queue[i], queue[p]) then break end
		queue[i], queue[p] = queue[p], queue[i]
		i = p
	end
	return entry
end
local function popHeap()
	local top = queue[1]
	local last = table.remove(queue)
	if #queue > 0 then
		queue[1] = last
		local i = 1
		while true do
			local l, r, m = i * 2, i * 2 + 1, i
			if queue[l] and less(queue[l], queue[m]) then m = l end
			if queue[r] and less(queue[r], queue[m]) then m = r end
			if m == i then break end
			queue[i], queue[m] = queue[m], queue[i]
			i = m
		end
	end
	return top
end

local function resume(thread, ...)
	local previous = current
	current = contextOf[thread] or current
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		fail(tostring(err) .. "\n" .. debug.traceback(thread))
	end
	current = previous
end
local function threadFor(fn)
	if type(fn) == "thread" then return fn end
	assert(type(fn) == "function", "se esperaba una función, llegó " .. type(fn))
	local thread = coroutine.create(fn)
	contextOf[thread] = current
	return thread
end
local task = {}
function task.spawn(fn, ...)
	local thread = threadFor(fn)
	resume(thread, ...)
	return thread
end
function task.defer(fn, ...)
	local thread = threadFor(fn)
	push(E.now, thread, table.pack(...))
	return thread
end
function task.delay(seconds, fn, ...)
	local thread = threadFor(fn)
	push(E.now + math.max(0, seconds or 0) + 1e-6, thread, table.pack(...))
	return thread
end
function task.wait(seconds)
	local start = E.now
	push(E.now + math.max(1 / 60, seconds or 0), coroutine.running(), table.pack())
	coroutine.yield()
	return E.now - start
end
function task.cancel(thread)
	for _, entry in queue do
		if entry.thread == thread then entry.thread = nil end
	end
	pcall(coroutine.close, thread)
end
E.task = task

local function drain()
	local guard = 0
	while queue[1] and queue[1].t <= E.now do
		local entry = popHeap()
		if entry.thread and coroutine.status(entry.thread) == "suspended" then
			resume(entry.thread, table.unpack(entry.args, 1, entry.args.n))
		end
		guard += 1
		if guard > 200000 then error("bucle infinito en el planificador") end
	end
end
E.drain = drain

---------------------------------------------------------------- Señales
local Signal = {}
Signal.__index = Signal
Signal.__type = "RBXScriptSignal"
local function newSignal(name)
	return setmetatable({ name = name, list = {} }, Signal)
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect sin función en " .. tostring(self.name))
	local connection = { fn = fn, context = current, Connected = true }
	function connection.Disconnect(c)
		c.Connected = false
		local i = table.find(self.list, c)
		if i then table.remove(self.list, i) end
	end
	table.insert(self.list, connection)
	return connection
end
function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end
function Signal:Wait()
	local thread = coroutine.running()
	self:Once(function(...)
		push(E.now, thread, table.pack(...))
	end)
	return coroutine.yield()
end
local function fire(signal, only, ...)
	for _, connection in table.clone(signal.list) do
		if connection.Connected and (not only or connection.context == only) then
			local previous = current
			current = connection.context
			local thread = coroutine.create(connection.fn)
			contextOf[thread] = current
			if E.deferred then
				push(E.now, thread, table.pack(...))
			else
				resume(thread, ...)
			end
			current = previous
		end
	end
end
E.fire = fire
-- Los eventos de fotograma se ejecutan al momento, no diferidos.
local function fireNow(signal, only, ...)
	local before = E.deferred
	E.deferred = false
	fire(signal, only, ...)
	E.deferred = before
end

---------------------------------------------------------------- Instancias
local memberCache = {}
local function member(class, name)
	local cache = memberCache[class]
	if not cache then
		cache = {}
		memberCache[class] = cache
	end
	local found = cache[name]
	if found == nil then
		found = false
		local c = class
		while c and API[c] do
			if API[c].m[name] then
				found = API[c].m[name]
				break
			end
			c = API[c].s
		end
		cache[name] = found
	end
	return found
end
local function isA(class, target)
	while class and API[class] do
		if class == target then return true end
		class = API[class].s
	end
	return class == target or target == "Instance"
end

local Instance = {}
local Methods = {} -- [clase][método] = función
local RAW = {} -- acceso interno: inst[RAW]
local meta = {}
local function raw(instance)
	return rawget(instance, RAW)
end
E.raw = raw
local function isInstance(value)
	return type(value) == "table" and rawget(value, RAW) ~= nil
end
E.isInstance = isInstance

local realTypeof = typeof
local function typeOf(value)
	if type(value) == "table" then
		if rawget(value, RAW) then return "Instance" end
		local mt = getmetatable(value)
		if type(mt) == "table" and mt.__type then return mt.__type end
		if mt == FakeRandom then return "Random" end
	end
	return realTypeof(value)
end

local templates, defaults = {}, {}
local OVERRIDE = {
	Humanoid = { Health = 100, MaxHealth = 100, WalkSpeed = 16 },
	Camera = { FieldOfView = 70, ViewportSize = Vector2.new(1280, 720) },
	Workspace = { Gravity = 196.2 },
	DataModel = { JobId = "servidor-1", PlaceId = 1, GameId = 1 },
	Player = { DisplayName = "?" },
	GuiObject = { Visible = true }, Players = { MaxPlayers = 8 },
}
local function default(class, name, info)
	local key = class .. "." .. name
	local value = defaults[key]
	if value ~= nil then return value[1] end
	local result
	local c = class
	while c do
		if OVERRIDE[c] and OVERRIDE[c][name] ~= nil then
			result = OVERRIDE[c][name]
			break
		end
		c = API[c] and API[c].s
	end
	if result == nil then
		if templates[class] == nil then
			local ok, inst = pcall(roblox.Instance.new, class)
			templates[class] = ok and inst or false
		end
		if templates[class] then
			local ok, v = pcall(function() return templates[class][name] end)
			if ok and realTypeof(v) ~= "Instance" then result = v end
		end
	end
	if result == nil then
		local category, kind = info[2], info[3]
		if category == "Primitive" then
			result = if kind == "bool" then false elseif kind == "string" then "" else 0
		elseif kind == "Vector3" then result = Vector3.zero
		elseif kind == "CFrame" then result = CFrame.new()
		elseif category == "Enum" then
			local ok, items = pcall(function() return (Enum :: any)[kind]:GetEnumItems() end)
			result = ok and items[1] or nil
		end
	end
	defaults[key] = { result }
	return result
end

local NUMERIC = { int = true, int64 = true, float = true, double = true }
local function checkType(class, name, info, value)
	local category, kind = info[2], info[3]
	local t = typeOf(value)
	local ok
	if category == "Primitive" then
		ok = if NUMERIC[kind] then t == "number" elseif kind == "bool" then t == "boolean" else t == "string" or t == "number"
		if t == "number" and value ~= value then ok = false end
	elseif category == "Enum" then
		ok = t == "EnumItem" and tostring(value.EnumType):find("Enum%.?" .. kind) ~= nil or t == "EnumItem" and string.find(tostring(value.EnumType), kind, 1, true) ~= nil
	elseif category == "Class" then
		ok = value == nil or t == "Instance" and isA(raw(value).class, kind)
	elseif category == "DataType" then
		if kind == "ContentId" or kind == "Content" then ok = t == "string" or t == "Content"
		elseif kind:sub(1, 8) == "Optional" then ok = value == nil or t == kind:sub(9)
		else ok = t == kind end
		if ok and t == "Vector3" and value ~= value then ok = false end
	else ok = true end
	if not ok then
		error(string.format("%s.%s espera %s y recibió %s (%s)", class, name, kind, t, tostring(value)), 3)
	end
end

local changedSignal -- definido abajo
local function setParent(self, parent)
	local r = raw(self)
	if r.destroyed and parent then error("The Parent property of " .. r.props.Name .. " is locked (instancia destruida)", 3) end
	local old = r.parent
	if old == parent then return end
	if parent then
		local p = parent
		while p do
			if p == self then error("circular parent", 3) end
			p = raw(p).parent
		end
	end
	if old then
		local list = raw(old).children
		table.remove(list, table.find(list, self))
		if raw(old).signals.ChildRemoved then fire(raw(old).signals.ChildRemoved, nil, self) end
	end
	r.parent = parent
	if parent then
		table.insert(raw(parent).children, self)
		if raw(parent).signals.ChildAdded then fire(raw(parent).signals.ChildAdded, nil, self) end
	end
	E.treeChanged(self)
end

local signalNames = {}
function meta.__index(self, name)
	local r = rawget(self, RAW)
	if name == "Parent" then return r.parent end
	if name == "Name" then return r.props.Name end
	if name == "ClassName" then return r.class end
	local value = r.props[name]
	if value ~= nil then return value end
	local class = r.class
	if name == "AbsoluteSize" and current.camera then
		return current.camera.ViewportSize - Vector2.new(if current.camera.ViewportSize.Y < 500 then 94 else 0, 36)
	end
	local info = member(class, name)
	if info then
		local kind = info[1]
		if kind == "P" then
			if name == "LocalPlayer" then return current.player end
			if name == "CurrentCamera" then return current.camera end
			if name == "PreferredInput" then return current.input end
			if info[5] then error("Propiedad no accesible: " .. class .. "." .. name, 2) end
			return default(class, name, info)
		elseif kind == "F" then
			if info[3] then error("Método protegido: " .. class .. ":" .. name, 2) end
			if info[2] then E.warnings["Obsoleto: " .. class .. ":" .. name] = true end
			local c = class
			while c do
				local fn = Methods[c] and Methods[c][name]
				if fn then return fn end
				c = API[c] and API[c].s
			end
			if Methods.Instance[name] then return Methods.Instance[name] end
			error("Método sin simular: " .. class .. ":" .. name, 2)
		elseif kind == "E" then
			local signal = r.signals[name]
			if not signal then
				signal = newSignal(name)
				r.signals[name] = signal
			end
			return signal
		else
			return nil
		end
	end
	for _, child in r.children do
		if raw(child).props.Name == name then return child end
	end
	error(string.format("%s is not a valid member of %s \"%s\"", tostring(name), class, r.props.Name), 2)
end
function meta.__newindex(self, name, value)
	local r = rawget(self, RAW)
	if name == "Parent" then
		if value ~= nil and not isInstance(value) then error("Parent no es una instancia", 2) end
		setParent(self, value)
		return
	end
	local info = member(r.class, name)
	if not info then error(string.format("%s is not a valid member of %s \"%s\"", tostring(name), r.class, r.props.Name), 2) end
	if info[1] == "C" then
		r.props[name] = value
		return
	end
	if info[1] ~= "P" then error("No se puede asignar " .. r.class .. "." .. name, 2) end
	if info[4] then error("Solo lectura: " .. r.class .. "." .. name, 2) end
	if info[6] then E.warnings["Obsoleto: " .. r.class .. "." .. name] = true end
	checkType(r.class, name, info, value)
	if info[1] == "P" and (info[3] == "int" or info[3] == "int64") and value ~= math.floor(value) and value == value then
		value = math.floor(value)
	end
	local old = r.props[name]
	r.props[name] = value
	if name == "Position" and isA(r.class, "BasePart") then
		local cf = r.props.CFrame or CFrame.new()
		r.props.CFrame = cf - cf.Position + value
	elseif name == "CFrame" and isA(r.class, "BasePart") then
		r.props.Position = value.Position
	elseif r.class == "WeldConstraint" and r.props.Part0 and r.props.Part1 then
		r.offset = r.props.Part0.CFrame:Inverse() * r.props.Part1.CFrame
	elseif name == "Health" and value <= 0 and r.class == "Humanoid" and (old == nil or old > 0) then
		fire(self.Died, nil)
	end
	if old ~= value and r.changed and r.changed[name] then fire(r.changed[name], nil) end
end
meta.__tostring = function(self) return raw(self).props.Name end

local function create(class, name)
	assert(API[class], "Clase desconocida " .. tostring(class))
	E.counts[class] = (E.counts[class] or 0) + 1
	return setmetatable({ [RAW] = { class = class, props = { Name = name or class }, children = {}, signals = {}, attributes = {}, tags = nil, context = current } }, meta)
end
E.create = create
function Instance.new(class, parent)
	if not API[class] or API[class].nc then error("Unable to create an Instance of type \"" .. tostring(class) .. "\"", 2) end
	if parent then E.warnings["Instance.new con padre"] = true end
	local inst = create(class)
	if parent then inst.Parent = parent end
	return inst
end

local M = {}
Methods.Instance = M
function M:IsA(class) return isA(raw(self).class, class) end
function M:GetChildren() return table.clone(raw(self).children) end
function M:GetDescendants()
	local list = {}
	local function walk(i)
		for _, c in raw(i).children do
			table.insert(list, c)
			walk(c)
		end
	end
	walk(self)
	return list
end
function M:FindFirstChild(name, recursive)
	for _, c in raw(self).children do
		if raw(c).props.Name == name then return c end
	end
	if recursive then
		for _, c in raw(self).children do
			local found = M.FindFirstChild(c, name, true)
			if found then return found end
		end
	end
	return nil
end
function M:FindFirstChildOfClass(class)
	for _, c in raw(self).children do
		if raw(c).class == class then return c end
	end
	return nil
end
function M:FindFirstChildWhichIsA(class, recursive)
	for _, c in raw(self).children do
		if isA(raw(c).class, class) then return c end
		if recursive then
			local found = M.FindFirstChildWhichIsA(c, class, true)
			if found then return found end
		end
	end
	return nil
end
function M:WaitForChild(name, timeout)
	local start = E.now
	while true do
		local found = M.FindFirstChild(self, name)
		if found then return found end
		if timeout and E.now - start >= timeout then return nil end
		if not timeout and E.now - start > 5 then
			fail("Infinite yield possible on " .. raw(self).props.Name .. ":WaitForChild(\"" .. name .. "\")")
			timeout = 1e9
		end
		task.wait(0.05)
	end
end
function M:IsDescendantOf(other)
	local p = raw(self).parent
	while p do
		if p == other then return true end
		p = raw(p).parent
	end
	return false
end
function M:GetFullName()
	local p = raw(self).parent
	return (if p then M.GetFullName(p) .. "." else "") .. raw(self).props.Name
end
function M:Destroy()
	local r = raw(self)
	if r.destroyed then return end
	setParent(self, nil)
	r.destroyed = true
	for _, c in table.clone(r.children) do M.Destroy(c) end
	for _, s in r.signals do s.list = {} end
end
function M:ClearAllChildren()
	for _, c in table.clone(raw(self).children) do M.Destroy(c) end
end
function M:GetAttribute(name) return raw(self).attributes[name] end
local ATTR = { string = true, number = true, boolean = true, Vector3 = true, Vector2 = true, CFrame = true, Color3 = true, UDim2 = true, UDim = true, BrickColor = true, NumberRange = true, ["nil"] = true }
function M:SetAttribute(name, value)
	if not ATTR[typeOf(value)] then error("Attribute de tipo no admitido: " .. typeOf(value), 2) end
	local r = raw(self)
	if r.attributes[name] == value then return end
	r.attributes[name] = value
	if r.attrSignals and r.attrSignals[name] then fire(r.attrSignals[name], nil) end
end
function M:GetAttributeChangedSignal(name)
	local r = raw(self)
	r.attrSignals = r.attrSignals or {}
	r.attrSignals[name] = r.attrSignals[name] or newSignal(name)
	return r.attrSignals[name]
end
function M:GetPropertyChangedSignal(name)
	local r = raw(self)
	if not member(r.class, name) then error("Propiedad inexistente " .. name, 2) end
	r.changed = r.changed or {}
	r.changed[name] = r.changed[name] or newSignal(name)
	return r.changed[name]
end
function M:Clone()
	local map = {}
	local function copy(source)
		local r = raw(source)
		local new = create(r.class, r.props.Name)
		local n = raw(new)
		n.props = table.clone(r.props)
		n.attributes = table.clone(r.attributes)
		n.tags = r.tags and table.clone(r.tags)
		map[source] = new
		for _, c in r.children do
			local child = copy(c)
			raw(child).parent = new
			table.insert(n.children, child)
		end
		return new
	end
	local result = copy(self)
	for _, new in map do
		for key, value in raw(new).props do
			if isInstance(value) and map[value] then raw(new).props[key] = map[value] end
		end
	end
	return result
end
local tagged, tagAdded, tagRemoved = {}, {}, {}
function M:AddTag(tag) end
function M:HasTag(tag) return raw(self).tags ~= nil and raw(self).tags[tag] == true end

-- Entrada y salida del árbol del juego (para CollectionService)
local game
local function inGame(i)
	local p = i
	while p do
		if p == game then return true end
		p = raw(p).parent
	end
	return false
end
function E.treeChanged(root)
	local function walk(i)
		local r = raw(i)
		if r.tags then
			local inside = inGame(i)
			for tag in r.tags do
				tagged[tag] = tagged[tag] or {}
				if inside and not tagged[tag][i] then
					tagged[tag][i] = true
					if tagAdded[tag] then fire(tagAdded[tag], nil, i) end
				elseif not inside and tagged[tag][i] then
					tagged[tag][i] = nil
					if tagRemoved[tag] then fire(tagRemoved[tag], nil, i) end
				end
			end
		end
		for _, c in r.children do walk(c) end
	end
	walk(root)
end

-- Modelos y piezas
Methods.Model = {
	GetPivot = function(self)
		local p = raw(self).props.PrimaryPart
		return p and p.CFrame or CFrame.new()
	end,
	PivotTo = function(self, cf)
		assert(typeOf(cf) == "CFrame", "PivotTo necesita un CFrame")
		local p = raw(self).props.PrimaryPart
		local before = p and p.CFrame or CFrame.new()
		for _, d in M.GetDescendants(self) do
			if isA(raw(d).class, "BasePart") then
				d.CFrame = cf * before:Inverse() * d.CFrame
			end
		end
	end,
	ScaleTo = function(self, scale)
		assert(scale > 0, "ScaleTo debe ser positivo")
		local factor = scale / (raw(self).scale or 1)
		raw(self).scale = scale
		local pivot = Methods.Model.GetPivot(self)
		for _, d in M.GetDescendants(self) do
			local r = raw(d)
			if isA(r.class, "BasePart") then
				d.Size = d.Size * factor
				local rel = pivot:Inverse() * d.CFrame
				d.CFrame = pivot * (rel - rel.Position + rel.Position * factor)
			elseif r.class == "Weld" then
				local c = r.props.C0
				r.props.C0 = c - c.Position + c.Position * factor
			end
		end
	end,
}
Methods.WorldRoot = {
	BulkMoveTo = function(_, parts, frames, mode)
		assert(#parts == #frames, "BulkMoveTo: listas de distinto tamaño")
		for i, part in parts do
			local cf = frames[i]
			local p = cf.Position
			if p.X ~= p.X then error("CFrame con NaN en " .. raw(part).props.Name, 2) end
			raw(part).props.CFrame = cf
			raw(part).props.Position = p
		end
	end,
}
Methods.Workspace = { GetServerTimeNow = function() return EPOCH + E.now end }
Methods.Camera = {
	WorldToViewportPoint = function(self, point)
		local size = self.ViewportSize
		local p = self.CFrame:PointToObjectSpace(point)
		local depth = -p.Z
		local k = size.Y / 2 / math.tan(math.rad(self.FieldOfView / 2))
		local x, y = size.X / 2 + p.X / math.max(depth, 0.01) * k, size.Y / 2 - p.Y / math.max(depth, 0.01) * k
		return Vector3.new(x, y, depth), depth > 0 and x >= 0 and y >= 0 and x <= size.X and y <= size.Y
	end,
}
Methods.Humanoid = {
	ChangeState = function(self, state) assert(typeOf(state) == "EnumItem"); raw(self).state = state end,
	SetStateEnabled = function(_, state, on) assert(typeOf(state) == "EnumItem" and type(on) == "boolean") end,
	GetState = function(self) return raw(self).state or Enum.HumanoidStateType.Running end,
}
-- Las partículas no se dibujan, pero cada tanda se apunta para las capturas (tests/snapshot) y las cuentas.
E.puffs = {}
Methods.ParticleEmitter = {
	Emit = function(self, count)
		count = if count == nil then 16 else count
		assert(type(count) == "number" and count >= 1 and count % 1 == 0, "Emit espera un entero positivo")
		local host = raw(self).parent
		assert(host, "Emit sin padre")
		local from = if raw(host).class == "Attachment" then raw(raw(host).parent).class ~= nil and raw(host).parent.CFrame * host.CFrame else host.CFrame
		E.emitted = (E.emitted or 0) + count
		if #E.puffs > 400 then table.remove(E.puffs, 1) end
		table.insert(E.puffs, { t = E.now, n = count, cf = from, emitter = self, color = self.Color, size = self.Size, speed = self.Speed, context = current })
	end,
	Clear = function() end,
}
Methods.Sound = { Play = function(self) E.sounds = (E.sounds or 0) + 1 end, Stop = function() end }
Methods.Tween = { Play = function(self)
	for key, value in raw(self).goal do raw(self).target[key] = value end
end, Cancel = function() end }

---------------------------------------------------------------- Servicios
game = create("DataModel", "Game")
E.game = game
local shared, perContext = {}, { RunService = true, UserInputService = true, SoundService = true, Lighting = true, StarterGui = true }
Methods.DataModel = { BindToClose = function(_, fn)
	table.insert(E.closers, threadFor and fn)
end }
E.closers = {}
Methods.ServiceProvider = { GetService = function(_, name)
	if not API[name] then error("'" .. tostring(name) .. "' is not a valid Service name", 2) end
	local holder = if perContext[name] then current else shared
	holder.services = holder.services or {}
	local service = holder.services[name]
	if not service then
		service = create(name, name)
		holder.services[name] = service
		if not perContext[name] then
			raw(service).parent = game
			table.insert(raw(game).children, service)
		elseif name == "Lighting" then
			local a = create("Atmosphere")
			a.Parent = service
			local color = create("ColorCorrectionEffect")
			color.Name = "Color"
			color.Parent = service
		end
	end
	return service
end }
local function service(name) return Methods.ServiceProvider.GetService(game, name) end
E.service = service

Methods.RunService = {
	IsServer = function() return current == SERVER end, IsClient = function() return current ~= SERVER end, IsStudio = function() return E.studio == true end,
}
Methods.TweenService = { Create = function(_, target, info, goal)
	assert(isInstance(target) and typeOf(info) == "TweenInfo" and type(goal) == "table", "TweenService:Create mal llamado")
	for key, value in goal do
		local m = member(raw(target).class, key)
		if not m or m[1] ~= "P" then error("Tween: propiedad inexistente " .. raw(target).class .. "." .. key, 2) end
		checkType(raw(target).class, key, m, value)
	end
	local tween = create("Tween")
	raw(tween).goal, raw(tween).target = goal, target
	return tween
end }
Methods.Debris = { AddItem = function(_, item, life)
	assert(isInstance(item))
	task.delay(life or 10, function() M.Destroy(item) end)
end }
Methods.CollectionService = {
	AddTag = function(_, i, tag)
		raw(i).tags = raw(i).tags or {}
		raw(i).tags[tag] = true
		E.treeChanged(i)
	end,
	GetTagged = function(_, tag)
		local list = {}
		for i in tagged[tag] or {} do table.insert(list, i) end
		return list
	end,
	GetInstanceAddedSignal = function(_, tag)
		tagAdded[tag] = tagAdded[tag] or newSignal(tag)
		return tagAdded[tag]
	end,
	GetInstanceRemovedSignal = function(_, tag)
		tagRemoved[tag] = tagRemoved[tag] or newSignal(tag)
		return tagRemoved[tag]
	end,
}
Methods.UserInputService = { GetMouseLocation = function() return current.mouse or Vector2.new(640, 300) end }
Methods.StarterGui = { SetCoreGuiEnabled = function() end }
Methods.SocialService = { PromptGameInvite = function() E.invites = (E.invites or 0) + 1 end,
	GetUpcomingExperienceEventsAsync = function() task.wait(0.3); return { { Id = "1", DisplayTitle = "Volcano Update", HasStarted = false } } end,
	PromptRsvpToEventAsync = function(_, id) assert(type(id) == "string"); E.rsvp = (E.rsvp or 0) + 1 end }
Methods.CaptureService = { CaptureScreenshot = function(_, fn) task.spawn(fn, "rbxtemp://1") end, PromptShareCapture = function() E.shares = (E.shares or 0) + 1 end }
local function analytics(_, player) assert(isInstance(player)); E.analytics = (E.analytics or 0) + 1 end
E.economy = {}
Methods.AnalyticsService = { LogOnboardingFunnelStepEvent = analytics, LogCustomEvent = analytics,
	LogEconomyEvent = function(_, player, flow, currency, amount, balance, kind, sku)
		local key = player.Name .. " " .. sku
		E.economy[key] = (E.economy[key] or 0) + (if tostring(flow):find("Source") then amount else -amount)
	end }
Methods.PolicyService = { GetPolicyInfoForPlayerAsync = function() task.wait(0.2); return { ArePaidRandomItemsRestricted = E.restricted == true } end }
Methods.MarketplaceService = {
	GetProductInfoAsync = function(_, id) task.wait(0.1); return { AssetId = id, PriceInRobux = 149, IsForSale = true } end,
	UserOwnsGamePassAsync = function(_, userId, id) task.wait(0.1); return E.owned ~= nil and E.owned[userId .. ":" .. id] == true end,
	PromptGamePassPurchase = function(self, player, id) fire(self.PromptGamePassPurchaseFinished, nil, player, id, true) end,
	PromptProductPurchase = function(self, player, id)
		E.receipt = (E.receipt or 0) + 1
		local callback = raw(self).props.ProcessReceipt
		local info = { PlayerId = player.UserId, ProductId = id, PurchaseId = "r" .. E.receipt }
		E.lastReceipt = info
		task.spawn(function() info.result = tostring(callback(info)) end)
	end,
}

-- DataStore: memoria persistente entre "servidores", con fallos opcionales
E.storage = {}
E.dataFail = 0
local function plain(value, path)
	local t = typeOf(value)
	if t == "table" then
		local strings, numbers, count = false, false, 0
		local out = {}
		for k, v in value do
			count += 1
			if type(k) == "number" then numbers = true elseif type(k) == "string" then strings = true else error("DataStore: clave no válida en " .. path) end
			out[k] = plain(v, path .. "." .. tostring(k))
		end
		if strings and numbers then error("DataStore: tabla mixta en " .. path) end
		if numbers and count ~= #value then error("DataStore: lista con huecos en " .. path) end
		return out
	elseif t == "number" and (value ~= value or math.abs(value) == math.huge) then error("DataStore: número no válido en " .. path)
	elseif t == "string" or t == "number" or t == "boolean" or t == "nil" then return value end
	error("DataStore: tipo " .. t .. " en " .. path)
end
local function storeFor(name, class)
	E.storage[name] = E.storage[name] or {}
	local s = create(class, name)
	raw(s).store = E.storage[name]
	return s
end
local function dataTurn()
	task.wait(0.15)
	if math.random() < E.dataFail then error("502: API Services rejected request (simulado)") end
end
Methods.GlobalDataStore = {
	UpdateAsync = function(self, key, fn)
		dataTurn()
		local store = raw(self).store
		local result = fn(plain(store[key], "leer"))
		if result ~= nil then store[key] = plain(result, key) end
		return plain(store[key], "leer")
	end,
	SetAsync = function(self, key, value) dataTurn(); assert(type(key) == "string"); raw(self).store[key] = plain(value, key) end,
	GetAsync = function(self, key) dataTurn(); return plain(raw(self).store[key], "leer") end,
}
Methods.OrderedDataStore = { GetSortedAsync = function(self, ascending, size)
	dataTurn()
	local rows = {}
	for k, v in raw(self).store do table.insert(rows, { key = k, value = v }) end
	table.sort(rows, function(a, b) return a.value > b.value end)
	local pages = create("DataStorePages")
	raw(pages).rows = table.move(rows, 1, math.min(size, #rows), 1, {})
	return pages
end }
Methods.Pages = { GetCurrentPage = function(self) return raw(self).rows end }
Methods.DataStoreService = {
	GetDataStore = function(_, name) if E.noApi then error("You must publish this place") end return storeFor(name, "GlobalDataStore") end,
	GetOrderedDataStore = function(_, name) return storeFor(name, "OrderedDataStore") end,
}

---------------------------------------------------------------- Red
local function encode(value, seen)
	-- Copia como lo haría un RemoteEvent y calcula cuánto ocupa.
	local t = typeOf(value)
	if t == "table" then
		if getmetatable(value) then error("Remote: tabla con metatabla") end
		local out, bytes, strings, numbers, count = {}, 2, false, false, 0
		for k, v in value do
			count += 1
			if type(k) == "string" then strings = true; bytes += 2 + #k elseif type(k) == "number" then numbers = true else error("Remote: clave de tipo " .. typeOf(k)) end
			local copy, size = encode(v)
			out[k] = copy
			bytes += size
		end
		if strings and numbers then error("Remote: tabla mixta, Roblox perdería datos") end
		if numbers and count ~= #value then error("Remote: lista con huecos, Roblox perdería datos") end
		return out, bytes
	elseif t == "string" then return value, 2 + #value
	elseif t == "number" then return value, 9
	elseif t == "boolean" or t == "nil" then return value, 2
	elseif t == "Vector3" then return value, 13
	elseif t == "Instance" then return value, 9
	elseif t == "EnumItem" or t == "Color3" or t == "CFrame" then return value, 20 end
	error("Remote: tipo no enviable " .. t)
end
local function packArgs(...)
	local n = select("#", ...)
	local out, total = { n = n }, 0
	for i = 1, n do
		local copy, size = encode((select(i, ...)))
		out[i] = copy
		total += size
	end
	return out, total
end
local function record(key, bytes)
	local t = E.traffic[key] or { n = 0, bytes = 0, max = 0 }
	t.n += 1
	t.bytes += bytes
	t.max = math.max(t.max, bytes)
	E.traffic[key] = t
end
local function deliver(signal, context, args)
	task.delay(E.latency, function()
		if context.gone then return end
		if #signal.list == 0 or not context.booted and context ~= SERVER then
			context.pending = context.pending or {}
			table.insert(context.pending, { signal, args })
			return
		end
		fire(signal, context, table.unpack(args, 1, args.n))
	end)
end
local function makeRemote(unreliable)
	local function toClient(self, player, name, ...)
		assert(current == SERVER, "FireClient desde un cliente")
		assert(isInstance(player) and raw(player).class == "Player", "FireClient sin jugador")
		local args, bytes = packArgs(name, ...)
		record("S>" .. tostring(name), bytes)
		if unreliable and bytes > 1000 then fail("UnreliableRemoteEvent de " .. bytes .. " bytes: Roblox lo descartaría") end
		local context = raw(player).context2
		if context and not context.gone then deliver(self.OnClientEvent, context, args) end
	end
	return {
		FireServer = function(self, name, ...)
			assert(current ~= SERVER, "FireServer desde el servidor")
			local args, bytes = packArgs(name, ...)
			record("C>" .. tostring(name), bytes)
			local player = current.player
			table.insert(args, 1, player)
			args.n += 1
			deliver(self.OnServerEvent, SERVER, args)
		end,
		FireClient = toClient,
		FireAllClients = function(self, name, ...)
			for _, player in Methods.Players.GetPlayers() do toClient(self, player, name, ...) end
		end,
	}
end
Methods.RemoteEvent = makeRemote(false)
Methods.UnreliableRemoteEvent = makeRemote(true)

---------------------------------------------------------------- Jugadores
E.friends = {}
Methods.Players = {
	GetPlayers = function()
		local list = {}
		for _, c in raw(service("Players")).children do
			if raw(c).class == "Player" then table.insert(list, c) end
		end
		return list
	end,
	GetPlayerByUserId = function(_, id)
		if type(id) ~= "number" then error("GetPlayerByUserId espera un número, recibió " .. typeOf(id), 2) end
		for _, p in Methods.Players.GetPlayers() do
			if p.UserId == id then return p end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function(_, id) task.wait(0.05); return "Jugador" .. id end,
}
local function buildCharacter(player)
	local c = create("Model", player.Name)
	local function part(name, size)
		local p = create("Part", name)
		p.Size = size
		p.Parent = c
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1))
	local torso = part("UpperTorso", Vector3.new(2, 1.6, 1))
	part("Head", Vector3.new(1.2, 1.2, 1.2))
	local lower = part("LowerTorso", Vector3.new(2, 0.4, 1))
	local h = create("Humanoid")
	h.Parent = c
	if player.UserId % 2 == 0 then
		for _, info in { { "Root", lower }, { "Waist", torso } } do
			local j = create("Motor6D", info[1])
			j.Part0, j.Part1 = root, info[2]
			j.Parent = info[2]
		end
	else
		for _, info in { { "Root", lower }, { "Waist", torso } } do
			local j = create("AnimationConstraint", info[1])
			j.Parent = info[2]
		end
	end
	c.PrimaryPart = root
	return c
end
Methods.Player = {
	LoadCharacterAsync = function(self)
		assert(current == SERVER, "LoadCharacterAsync desde el cliente")
		if raw(self).props.Character then raw(self).props.Character:Destroy() end
		task.wait(0.05)
		if raw(self).parent == nil then return end
		local c = buildCharacter(self)
		raw(self).props.Character = c
		c.Parent = service("Workspace")
		fire(self.CharacterAdded, nil, c)
	end,
	Kick = function(self, message)
		table.insert(E.kicks, { player = self.Name, message = message })
		E.leave(raw(self).context2)
	end,
	IsFriendsWithAsync = function(self, id) task.wait(0.02); return E.friends[self.UserId .. ":" .. id] == true or E.friends[id .. ":" .. self.UserId] == true end,
	IsInGroupAsync = function() task.wait(0.02); return true end,
	GetJoinData = function(self) return raw(self).joinData or {} end,
}
E.kicks = {}

---------------------------------------------------------------- Entorno de los scripts
local TweenInfo = { new = function(...) return setmetatable({ ... }, { __type = "TweenInfo" }) end }
local fakeOs = { clock = function() return E.now + 1000 end, time = function(t) return if t then os.time(t) else math.floor(EPOCH + E.now) end, date = os.date }
local requireIn
local function environment(context, script)
	return {
		game = game, workspace = service("Workspace"), script = script, task = task, Instance = Instance, Enum = Enum, os = fakeOs, typeof = typeOf,
		Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Color3 = roblox.Color3, UDim2 = roblox.UDim2, UDim = roblox.UDim,
		NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Font = roblox.Font, Content = roblox.Content,
		PhysicalProperties = roblox.PhysicalProperties, TweenInfo = TweenInfo, Random = FakeRandom,
		require = function(module) return requireIn(context, module) end,
		warn = function(...)
			local t = {}
			for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
			local message = context.name .. ": " .. table.concat(t, " ")
			E.warnings[message] = true
		end,
		print = print,
	}
end
local bytecode = {}
local function compile(script, context)
	local r = raw(script)
	return luau.load(bytecode[r.path], { debugName = r.path, environment = environment(context, script), injectGlobals = true })
end
function requireIn(context, module)
	assert(isInstance(module) and raw(module).class == "ModuleScript", "require de algo que no es un ModuleScript")
	context.modules = context.modules or {}
	local cached = context.modules[module]
	if cached == "cargando" then error("Dependencia circular en " .. raw(module).props.Name) end
	if cached == nil then
		context.modules[module] = "cargando"
		cached = compile(module, context)()
		if cached == nil then error("El módulo no devuelve nada: " .. raw(module).props.Name) end
		context.modules[module] = cached
	end
	return cached
end
E.require = requireIn

local function scripts(path, parent)
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			local folder = create("Folder", entry)
			folder.Parent = parent
			scripts(full, folder)
		elseif entry:sub(-5) == ".luau" then
			local base = entry:sub(1, -6)
			local class = "ModuleScript"
			if base:sub(-7) == ".server" then class, base = "Script", base:sub(1, -8)
			elseif base:sub(-7) == ".client" then class, base = "LocalScript", base:sub(1, -8) end
			local s = create(class, base)
			raw(s).path = full
			bytecode[full] = luau.compile(fs.readFile(full), { debugLevel = 2 })
			s.Parent = parent
		end
	end
end

-- Convierte los .rbxm en instancias simuladas
local function import(path)
	local map = {}
	local function convert(source)
		local class = source.ClassName
		local new = create(class, source.Name)
		map[source] = new
		local c = class
		local seen = {}
		while c and API[c] do
			for name, info in API[c].m do
				if info[1] == "P" and not info[4] and not info[5] and not seen[name] and name ~= "Name" and name ~= "Parent" then
					seen[name] = true
					local ok, value = pcall(function() return source[name] end)
					if ok and value ~= nil then raw(new).props[name] = value end
				end
			end
			c = API[c].s
		end
		for key, value in source:GetAttributes() do raw(new).attributes[key] = value end
		for _, child in source:GetChildren() do
			local kid = convert(child)
			raw(kid).parent = new
			table.insert(raw(new).children, kid)
		end
		return new
	end
	local rootInstance = convert(roblox.deserializeModel(fs.readFile(path))[1])
	for _, new in map do
		local props = raw(new).props
		for key, value in props do
			if realTypeof(value) == "Instance" then props[key] = map[value] end
		end
		if props.CFrame then props.Position = props.CFrame.Position end
	end
	return rootInstance
end
E.import = import

---------------------------------------------------------------- Arranque
function E.boot()
	local replicated = service("ReplicatedStorage")
	local sharedFolder = create("Folder", "Shared")
	scripts("src/shared", sharedFolder)
	sharedFolder.Parent = replicated
	for _, name in { "Items", "Launchers", "Monsters" } do import("assets/" .. name .. ".rbxm").Parent = replicated end
	local remotes = create("Folder", "Remotes")
	create("RemoteEvent", "Reliable").Parent = remotes
	create("UnreliableRemoteEvent", "Fast").Parent = remotes
	remotes.Parent = replicated
	import("assets/Map.rbxm").Parent = service("Workspace")
	local server = create("Folder", "Server")
	scripts("src/server", server)
	server.Parent = service("ServerScriptService")
	E.clientSource = create("Folder", "Client")
	scripts("src/client", E.clientSource)
	task.spawn(function() compile(server:FindFirstChild("Main"), SERVER)() end)
end

local clients = {}
E.clients = clients
function E.join(userId, name, options)
	options = options or {}
	local context = { name = name, input = options.input or Enum.PreferredInput.KeyboardAndMouse, joined = E.now }
	local player = create("Player", name)
	local r = raw(player)
	r.props.UserId, r.props.DisplayName = userId, name
	r.context2, r.joinData = context, options.joinData
	context.player = player
	context.camera = create("Camera")
	if options.viewport then raw(context.camera).props.ViewportSize = options.viewport end
	create("PlayerGui").Parent = player
	player.Parent = service("Players")
	table.insert(clients, context)
	fire(service("Players").PlayerAdded, SERVER, player)
	if not options.headless then
		-- El cliente tarda en cargar.
		task.delay(options.load or 1, function()
			if context.gone then return end
			local previous = current
			current = context
			local thread = coroutine.create(function()
				local source = E.clientSource
				compile(source:FindFirstChild("Main"), context)()
				context.booted = true
				for _, item in context.pending or {} do fire(item[1], context, table.unpack(item[2], 1, item[2].n)) end
				context.pending = nil
			end)
			contextOf[thread] = context
			resume(thread)
			current = previous
		end)
	end
	return context
end
function E.leave(context)
	if context.gone then return end
	context.gone = true
	local player = context.player
	fire(service("Players").PlayerRemoving, nil, player)
	task.defer(function()
		if player.Character then player.Character:Destroy() end
		player.Parent = nil
	end)
	table.remove(clients, table.find(clients, context))
end
function E.inside(context, fn, ...)
	local previous = current
	current = context
	local args = table.pack(...)
	local thread = coroutine.create(function() return fn(table.unpack(args, 1, args.n)) end)
	contextOf[thread] = context
	local ok, a, b, c = coroutine.resume(thread)
	if not ok then fail(tostring(a) .. "\n" .. debug.traceback(thread)) end
	current = previous
	return a, b, c
end
local function run(context) return context.services and context.services.RunService end
local function frameEvent(name, dt)
	for _, context in { SERVER, table.unpack(clients) } do
		local r = run(context)
		if r and raw(r).signals[name] then fireNow(raw(r).signals[name], context, dt) end
	end
end
function E.step(dt)
	E.now += dt
	frameEvent("PreRender", dt)
	frameEvent("PreSimulation", dt)
	drain()
	frameEvent("Heartbeat", dt)
	drain()
end
function E.shutdown()
	for _, context in table.clone(clients) do E.leave(context) end
	for _, fn in E.closers do
		local thread = coroutine.create(fn)
		contextOf[thread] = SERVER
		resume(thread)
	end
	for _ = 1, 60 do
		E.now += 0.5
		drain()
	end
end

return E
