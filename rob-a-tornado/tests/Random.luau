--!nocheck
-- Sustituto de Random de Roblox (los números no son idénticos, la distribución sí).
local Random = {}
Random.__index = Random
function Random.new(seed)
	local s = math.floor((seed or math.random(1, 2 ^ 30))) % 2147483647
	if s <= 0 then s += 2147483646 end
	local self = setmetatable({ s = s }, Random)
	for _ = 1, 3 do self:_next() end
	return self
end
function Random:_next()
	self.s = (self.s * 48271) % 2147483647
	return (self.s - 1) / 2147483646
end
function Random:NextNumber(a, b)
	local r = self:_next()
	return if a then a + (b - a) * r else r
end
function Random:NextInteger(a, b)
	return a + math.min(b - a, math.floor(self:_next() * (b - a + 1)))
end
return Random
