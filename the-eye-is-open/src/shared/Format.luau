--!strict
local Format = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }

function Format.short(n: number): string
	if n < 1000 then
		if n < 10 and n % 1 >= 0.05 then
			return string.format("%.1f", n)
		end
		return tostring(math.floor(n + 1e-6))
	end
	local i = math.min(#SUFFIX, math.floor(math.log10(n) / 3 + 1e-9) + 1)
	local v = n / 1000 ^ (i - 1)
	local text = if v >= 100
		then string.format("%d", math.floor(v))
		elseif v >= 10 then string.format("%.1f", math.floor(v * 10) / 10)
		else string.format("%.2f", math.floor(v * 100) / 100)
	if string.find(text, "%.") then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text .. SUFFIX[i]
end

function Format.cash(n: number): string
	return "$" .. Format.short(n)
end

function Format.time(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Format
