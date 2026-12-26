--!strict
-- Pases y productos. Sin cajas sorpresa: todo lo que se vende tiene un resultado fijo y visible.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Sessions = require(script.Parent.Sessions)
local Data = require(script.Parent.Data)
local Storm = require(script.Parent.Storm)

local Shop = {}
type Product = { id: number, name: string, minutes: number?, floor: number?, storm: string? }

local function grant(session: Sessions.Session, product: Product)
	if product.minutes then
		local cash = Sessions.minutes(session, product.minutes, product.floor or 0)
		Sessions.addCash(session, cash, "Robux")
		Sessions.toast(session, "Thank you! +" .. Format.cash(cash), "cash")
	elseif product.storm then
		Storm.summon(product.storm, session.player.DisplayName)
	end
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local session = player and Sessions.get(player)
	if not player or not session or Data.isTemporary(player) and not game:GetService("RunService"):IsStudio() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = session.data.receipts
	if table.find(receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	for _, product in Config.Products :: { [string]: any } do
		if product.id ~= 0 and product.id == info.ProductId then
			grant(session, product)
			table.insert(receipts, info.PurchaseId)
			while #receipts > 60 do
				table.remove(receipts, 1)
			end
			-- Solo se confirma a Roblox cuando la partida está guardada de verdad.
			if Data.save(player) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.loadPlayer(session: Sessions.Session)
	for key, pass in Config.Passes :: { [string]: any } do
		if pass.id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(session.player.UserId, pass.id)
				end)
				if ok and owns then
					session.passes[key] = true
					session.dirty = true
				end
			end)
		end
	end
	-- Invocar una tormenta cambia las probabilidades de variantes: se oculta donde la ley lo pide.
	task.spawn(function()
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(session.player)
		end)
		session.restricted = not ok or policy.ArePaidRandomItemsRestricted == true
		session.dirty = true
	end)
end

function Shop.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: any, passId: number, bought: boolean)
		local session = bought and Sessions.get(player)
		if not session then
			return
		end
		for key, pass in Config.Passes :: { [string]: any } do
			if pass.id == passId then
				session.passes[key] = true
				session.dirty = true
				Sessions.toast(session, pass.name .. " unlocked!", "good")
			end
		end
	end)
	Net.on("buy", function(player: Player, kind: any, key: any)
		local session = Sessions.get(player)
		if not session or type(key) ~= "string" then
			return
		end
		if kind == "pass" then
			local pass = (Config.Passes :: any)[key]
			if pass and pass.id ~= 0 and not session.passes[key] then
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
		elseif kind == "product" then
			local product = (Config.Products :: any)[key]
			if product and product.id ~= 0 and not (product.storm and session.restricted) then
				MarketplaceService:PromptProductPurchase(player, product.id)
			end
		end
	end)
end

return Shop
