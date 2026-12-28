-- Park-Miller: the same numbers in LuaJIT and in the browser, unlike math.random.
local R = {}
R.__index = R

--- Neighbouring seeds (days, turns, numbers of levels) must not give neighbouring first numbers: the seed is mixed first.
function R.new(seed)
	local s = math.floor(tonumber(seed) or 1) % 2147483647
	for _ = 1, 3 do s = (s * 48271 + 11) % 2147483647 end
	return R.at(s)
end
--- The same place of the same row: for copies.
function R.at(s) return setmetatable({ s = s > 0 and s or 1 }, R) end

function R:next()
	self.s = (self.s * 16807) % 2147483647
	return (self.s - 1) / 2147483646
end

function R:range(a, b) return a + (b - a) * self:next() end
function R:int(a, b) return a + math.floor(self:next() * (b - a + 1) * 0.9999999) end
function R:pick(t) return t[self:int(1, #t)] end
function R:chance(p) return self:next() < p end

function R:shuffle(t)
	for i = #t, 2, -1 do
		local j = self:int(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

--- Index from a list of weights.
function R:weighted(w)
	local sum = 0
	for i = 1, #w do sum = sum + w[i] end
	local x = self:range(0, sum)
	for i = 1, #w do x = x - w[i] if x <= 0 then return i end end
	return #w
end

return R
