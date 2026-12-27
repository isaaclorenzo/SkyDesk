--!strict
-- Fórmulas de dinero y fuerza, en un solo sitio.
local Items = require(script.Parent.Items)
local Config = require(script.Parent.Config)
local Horror = require(script.Parent.Horror)
local Almanac = require(script.Parent.Almanac)

local Economy = {}

function Economy.itemIncome(item: any): number
	local def = Items.ById[item.k]
	if not def then
		return 0
	end
	local value = def.income * Items.Sizes[item.s or 1].income
	if item.v and Items.Variants[item.v] then
		value *= Items.Variants[item.v].mult
	end
	return value * (1 + 0.25 * (item.r or 0))
end

function Economy.itemWeight(item: any): number
	local def = Items.ById[item.k]
	return def.weight * Items.Sizes[item.s or 1].weight
end

function Economy.sellValue(item: any): number
	return math.floor(Economy.itemIncome(item) * 40)
end

-- Fuerza que ganas al arrancar algo.
function Economy.powerGain(weight: number, power: number, rank: number): number
	-- Las cosas muy por debajo de tu nivel enseñan menos.
	local ease = math.clamp(weight / power * 2.5, 0.05, 1)
	return math.max(0.2, weight * 0.09 * ease) * (1 + 0.5 * rank)
end

export type MultInfo = {
	rank: number,
	index: number,
	friends: number,
	double: boolean,
	vip: boolean,
	streak: number?,
	endings: number?,
	crayon: boolean?,
	sheets: number?, -- dibujos encontrados en la casa
}
function Economy.cashMult(info: MultInfo): number
	local mult = 1 + 0.5 * info.rank
	mult *= 1 + Economy.indexBonus(info.index)
	mult *= 1 + math.min(Config.MaxFriendBonus, info.friends * Config.FriendBonus)
	mult *= Horror.streakMult(info.streak or 0)
	mult *= 1 + Almanac.EndingBonus * (info.endings or 0)
	mult *= 1 + Almanac.SheetBonus * (info.sheets or 0)
	if info.crayon then
		mult *= 1.2
	end
	if info.vip then
		mult *= 1.25
	end
	if info.double then
		mult *= 2
	end
	return mult
end

-- Cada 5 descubrimientos del álbum dan +4% de dinero.
function Economy.indexBonus(discovered: number): number
	return math.floor(discovered / 5) * 0.04
end

return Economy
