--!strict
-- Guardado con bloqueo de sesión: dos servidores nunca escriben la misma partida a la vez.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Nights = require(Shared.Nights)
local Items = require(Shared.Items)

export type Profile = {
	v: number,
	cash: number,
	jar: number,
	power: number,
	launcher: number,
	trainer: number,
	slots: number,
	rank: number,
	streak: number, -- noches seguidas sin quedarte sin velas
	items: { Items.Owned },
	nextUid: number,
	index: { [string]: boolean },
	stats: { [string]: number },
	quests: { day: number, progress: { number }, claimed: { boolean } },
	gifts: { day: number, seconds: number, claimed: number },
	daily: { day: number, count: number },
	codes: { [string]: boolean },
	receipts: { string },
	flags: { [string]: boolean },
	settings: { [string]: boolean },
	-- Almanaque: páginas de esta edición, criaturas conocidas, final escrito y recuerdo que llevas.
	story: { pages: number, edition: number, ending: string, keepsake: string },
	met: { [string]: boolean },
	sheets: { [string]: boolean }, -- dibujos encontrados en la casa, por el nombre de quien lo hizo
	nights: Nights.Book, -- qué noches ha vivido, para no repetirlas
	lastSeen: number,
}

local Data = {}

local LOCK_SECONDS = 600
local AUTOSAVE = 120
local JOB = if game.JobId ~= "" then game.JobId else "studio"

local store: any = nil
local loaded: { [Player]: { profile: Profile, temporary: boolean, saving: boolean } } = {}

local function template(): Profile
	return {
		v = 1,
		cash = 0,
		jar = 0,
		power = 10,
		launcher = 1,
		trainer = 1,
		slots = Config.StartSlots,
		rank = 0,
		streak = 0,
		items = {},
		nextUid = 1,
		index = {},
		stats = {
			pulls = 0,
			rescues = 0,
			bigones = 0,
			flights = 0,
			assists = 0,
			playtime = 0,
			best = 0,
			nights = 0,
			bestStreak = 0,
			danger = 1, -- lo difícil que será su próxima noche
			wakes = 0,
			fooled = 0,
			spotted = 0,
			seen = 0,
			chores = 0,
			drawers = 0,
			eights = 0, -- veces que ha estado en la casa cuando salió la cuenta
		},
		quests = { day = 0, progress = { 0, 0, 0 }, claimed = { false, false, false } },
		gifts = { day = 0, seconds = 0, claimed = 0 },
		daily = { day = 0, count = 0 },
		codes = {},
		receipts = {},
		flags = {},
		settings = { music = true, sfx = true, scares = true },
		story = { pages = 0, edition = 1, ending = "", keepsake = "" },
		met = {},
		sheets = {},
		nights = Nights.blank(),
		lastSeen = 0,
	}
end

-- Completa las partidas antiguas con los campos nuevos.
local function reconcile(target: any, base: any)
	for key, value in base do
		if target[key] == nil then
			target[key] = if type(value) == "table" then table.clone(value) else value
		elseif type(value) == "table" and type(target[key]) == "table" then
			reconcile(target[key], value)
		end
	end
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

local function getStore(): any
	if store == nil then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(Config.DataStoreName)
		end)
		store = if ok then result else false
		if not ok then
			warn("[Data] Sin acceso a DataStore:", result)
		end
	end
	return store
end

function Data.load(player: Player): Profile?
	local ds = getStore()
	local lastError: any = "sin DataStore"
	if ds then
		for attempt = 1, 6 do
			local locked = false
			local ok, result = pcall(function()
				return ds:UpdateAsync(key(player), function(old: any)
					old = old or {}
					local lock = old.lock
					locked = lock ~= nil and lock.job ~= JOB and os.time() - lock.t < LOCK_SECONDS and attempt < 6
					if locked then
						return nil
					end
					old.data = old.data or template()
					old.lock = { job = JOB, t = os.time() }
					return old
				end)
			end)
			if player.Parent == nil then
				-- Se fue mientras cargaba: suelta el bloqueo.
				if ok and not locked then
					pcall(function()
						ds:UpdateAsync(key(player), function(old: any)
							if old and old.lock and old.lock.job == JOB then
								old.lock = nil
							end
							return old
						end)
					end)
				end
				return nil
			end
			if ok and not locked and result then
				local profile = result.data
				reconcile(profile, template())
				loaded[player] = { profile = profile, temporary = false, saving = false }
				return profile
			end
			lastError = if locked then "la partida sigue abierta en otro servidor" else result
			if not ok and RunService:IsStudio() then
				break
			end
			task.wait(if locked then 5 else attempt * 1.5)
		end
	end
	if RunService:IsStudio() then
		warn("[Data] Partida temporal, no se guardará (activa Studio Access to API Services):", lastError)
		local profile = template()
		loaded[player] = { profile = profile, temporary = true, saving = false }
		return profile
	end
	warn("[Data] No se pudo cargar a", player.UserId, lastError)
	player:Kick("Your save could not be loaded, so we stopped here to protect it. Please rejoin in a minute!")
	return nil
end

function Data.save(player: Player, release: boolean?): boolean
	local entry = loaded[player]
	if not entry then
		return true
	end
	if entry.temporary then
		if release then
			loaded[player] = nil
		end
		return true
	end
	while entry.saving do
		task.wait(0.1)
	end
	entry.saving = true
	entry.profile.lastSeen = os.time()
	local lost = false
	local success = false
	for attempt = 1, if release then 4 else 2 do
		local ok, err = pcall(function()
			getStore():UpdateAsync(key(player), function(old: any)
				old = old or {}
				if old.lock and old.lock.job ~= JOB then
					lost = true
					return nil
				end
				old.data = entry.profile
				old.lock = if release then nil else { job = JOB, t = os.time() }
				return old
			end)
		end)
		if ok then
			success = not lost
			break
		end
		warn("[Data] Fallo al guardar:", err)
		task.wait(attempt)
	end
	entry.saving = false
	if release then
		loaded[player] = nil
	elseif lost then
		loaded[player] = nil
		player:Kick("Your game was opened on another server.")
	end
	return success
end

function Data.isTemporary(player: Player): boolean
	return loaded[player] ~= nil and loaded[player].temporary
end

-- beforeSave(player, leaving) se llama justo antes de cada guardado.
function Data.start(beforeSave: (Player, boolean) -> ())
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in table.clone(loaded) do
				beforeSave(player, false)
				task.spawn(function()
					Data.save(player)
				end)
				task.wait(0.5)
			end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in table.clone(loaded) do
			pending += 1
			task.spawn(function()
				beforeSave(player, true)
				Data.save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		beforeSave(player, true)
		Data.save(player, true)
	end)
end

return Data
