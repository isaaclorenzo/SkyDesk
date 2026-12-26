--!strict
-- Marcadores mundiales en el mapa: mejor ingreso y racha más larga de noches.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Sessions = require(script.Parent.Sessions)

local Boards = {}
local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then name else "Player"
	end
	return names[userId]
end

local function fill(boardName: string, rows: { { key: string, value: number } }, format: (number) -> string)
	local map = Workspace:FindFirstChild("Map")
	local board = map and map:FindFirstChild(boardName, true)
	local list = board and board:FindFirstChild("List", true)
	if not list then
		return
	end
	for i = 1, 10 do
		local label = list:FindFirstChild("Row" .. i) :: TextLabel?
		local row = rows[i]
		if label then
			label.Text = if row
				then string.format("%d. %s  %s", i, nameOf(tonumber(row.key) or 0), format(row.value))
				else ""
		end
	end
end

local function update(
	storeName: string,
	boardName: string,
	value: (Sessions.Session) -> number,
	format: (number) -> string
)
	local ok, err = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(Config.DataStoreName .. storeName)
		for player, session in Sessions.all do
			local v = math.floor(value(session))
			if v > 0 then
				store:SetAsync(tostring(player.UserId), v)
			end
		end
		fill(boardName, store:GetSortedAsync(false, 10):GetCurrentPage(), format)
	end)
	if not ok then
		warn("[Boards]", err)
	end
end

function Boards.start()
	task.spawn(function()
		while true do
			task.wait(15)
			update("_income", "BoardIncome", function(s)
				s.data.stats.best = math.max(s.data.stats.best, Sessions.income(s))
				return s.data.stats.best
			end, function(v)
				return Format.cash(v) .. "/s"
			end)
			update("_streak", "BoardStreak", function(s)
				return s.data.stats.bestStreak
			end, function(v)
				return v .. (if v == 1 then " night" else " nights")
			end)
			task.wait(105)
		end
	end)
end

return Boards
