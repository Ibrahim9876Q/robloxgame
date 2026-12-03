--!strict
-- Big numbers for incremental values that pass 1e308.
-- Representation: { m = mantissa, e = exponent } meaning m * 10^e, with |m| in [1, 10) or m = 0.
-- Values are plain tables, so they save to DataStores and cross remotes unchanged.
-- All functions are pure and never mutate their arguments.

local Types = require(script.Parent.Parent.Types)

export type BigNum = Types.BigNum

local BigNum = {}

local MAX_DIGITS = 17 -- beyond this exponent gap, the smaller operand is negligible

local function make(m: number, e: number): BigNum
	if m == 0 or m ~= m then
		return { m = 0, e = 0 }
	end
	if m == math.huge or m == -math.huge then
		-- clamp absurd overflow from number input to a very large finite value
		return { m = if m > 0 then 9.99 else -9.99, e = 1e300 }
	end
	local sign = if m < 0 then -1 else 1
	local a = math.abs(m)
	local shift = math.floor(math.log10(a))
	a /= 10 ^ shift
	e += shift
	-- floating point can land just outside [1, 10)
	if a >= 10 then
		a /= 10
		e += 1
	elseif a < 1 then
		a *= 10
		e -= 1
	end
	return { m = sign * a, e = e }
end

function BigNum.new(n: number): BigNum
	return make(n, 0)
end

function BigNum.fromParts(m: number, e: number): BigNum
	return make(m, e)
end

-- Accepts a number or a BigNum-shaped table (e.g. one decoded from a remote).
function BigNum.from(x: number | BigNum): BigNum
	if type(x) == "number" then
		return make(x, 0)
	end
	local t = x :: BigNum
	return make(tonumber(t.m) or 0, tonumber(t.e) or 0)
end

function BigNum.zero(): BigNum
	return { m = 0, e = 0 }
end

function BigNum.one(): BigNum
	return { m = 1, e = 0 }
end

function BigNum.isZero(a: BigNum): boolean
	return a.m == 0
end

function BigNum.isNegative(a: BigNum): boolean
	return a.m < 0
end

function BigNum.neg(a: BigNum): BigNum
	return { m = -a.m, e = a.e }
end

function BigNum.abs(a: BigNum): BigNum
	return { m = math.abs(a.m), e = a.e }
end

function BigNum.add(a: BigNum, b: BigNum): BigNum
	if a.m == 0 then
		return { m = b.m, e = b.e }
	end
	if b.m == 0 then
		return { m = a.m, e = a.e }
	end
	local diff = a.e - b.e
	if diff > MAX_DIGITS then
		return { m = a.m, e = a.e }
	elseif diff < -MAX_DIGITS then
		return { m = b.m, e = b.e }
	end
	if diff >= 0 then
		return make(a.m + b.m * 10 ^ -diff, a.e)
	else
		return make(a.m * 10 ^ diff + b.m, b.e)
	end
end

function BigNum.sub(a: BigNum, b: BigNum): BigNum
	return BigNum.add(a, BigNum.neg(b))
end

function BigNum.mul(a: BigNum, b: BigNum): BigNum
	if a.m == 0 or b.m == 0 then
		return BigNum.zero()
	end
	return make(a.m * b.m, a.e + b.e)
end

function BigNum.mulNum(a: BigNum, n: number): BigNum
	return BigNum.mul(a, make(n, 0))
end

function BigNum.div(a: BigNum, b: BigNum): BigNum
	assert(b.m ~= 0, "BigNum.div by zero")
	if a.m == 0 then
		return BigNum.zero()
	end
	return make(a.m / b.m, a.e - b.e)
end

function BigNum.divNum(a: BigNum, n: number): BigNum
	return BigNum.div(a, make(n, 0))
end

-- log10 of a positive BigNum (returns -math.huge for zero).
function BigNum.log10(a: BigNum): number
	if a.m <= 0 then
		return -math.huge
	end
	return math.log10(a.m) + a.e
end

-- a^p for a >= 0 and any real p.
function BigNum.pow(a: BigNum, p: number): BigNum
	if a.m == 0 then
		return if p == 0 then BigNum.one() else BigNum.zero()
	end
	assert(a.m > 0, "BigNum.pow of a negative base")
	local l = BigNum.log10(a) * p
	local e = math.floor(l)
	return make(10 ^ (l - e), e)
end

-- base^p where base is a plain number (cost curves: growth^level).
function BigNum.powNum(base: number, p: number): BigNum
	return BigNum.pow(make(base, 0), p)
end

function BigNum.compare(a: BigNum, b: BigNum): number
	local sa = if a.m > 0 then 1 elseif a.m < 0 then -1 else 0
	local sb = if b.m > 0 then 1 elseif b.m < 0 then -1 else 0
	if sa ~= sb then
		return if sa < sb then -1 else 1
	end
	if sa == 0 then
		return 0
	end
	local result
	if a.e ~= b.e then
		result = if a.e < b.e then -1 else 1
	elseif a.m ~= b.m then
		result = if math.abs(a.m) < math.abs(b.m) then -1 else 1
	else
		return 0
	end
	return if sa < 0 then -result else result
end

function BigNum.lt(a: BigNum, b: BigNum): boolean
	return BigNum.compare(a, b) < 0
end

function BigNum.lte(a: BigNum, b: BigNum): boolean
	return BigNum.compare(a, b) <= 0
end

function BigNum.gt(a: BigNum, b: BigNum): boolean
	return BigNum.compare(a, b) > 0
end

function BigNum.gte(a: BigNum, b: BigNum): boolean
	return BigNum.compare(a, b) >= 0
end

function BigNum.eq(a: BigNum, b: BigNum): boolean
	return BigNum.compare(a, b) == 0
end

function BigNum.max(a: BigNum, b: BigNum): BigNum
	return if BigNum.gte(a, b) then a else b
end

function BigNum.min(a: BigNum, b: BigNum): BigNum
	return if BigNum.lte(a, b) then a else b
end

function BigNum.floor(a: BigNum): BigNum
	if a.e >= 16 or a.m == 0 then
		return { m = a.m, e = a.e }
	end
	if a.e < 0 then
		return if a.m < 0 then BigNum.new(-1) else BigNum.zero()
	end
	return make(math.floor(a.m * 10 ^ a.e), 0)
end

-- Plain number (math.huge if too large). Use only for small values like levels or seconds.
function BigNum.toNumber(a: BigNum): number
	if a.m == 0 then
		return 0
	end
	if a.e > 308 then
		return if a.m > 0 then math.huge else -math.huge
	end
	return a.m * 10 ^ a.e
end

-- ---------- formatting ----------

local SUFFIXES = {
	"K",
	"M",
	"B",
	"T",
	"Qd",
	"Qn",
	"Sx",
	"Sp",
	"Oc",
	"No", -- 1e3 .. 1e30
	"De",
	"UDe",
	"DDe",
	"TDe",
	"QdDe",
	"QnDe",
	"SxDe",
	"SpDe",
	"OcDe",
	"NoDe", -- 1e33 .. 1e60
	"Vg",
	"UVg",
	"DVg",
	"TVg",
	"QdVg",
	"QnVg",
	"SxVg",
	"SpVg",
	"OcVg",
	"NoVg", -- 1e63 .. 1e90
}

local function trimDecimals(n: number, decimals: number): string
	local s = string.format("%." .. decimals .. "f", n)
	if string.find(s, "%.") then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	return s
end

local function withCommas(n: number): string
	-- round (not floor): float noise like 999998.9999 must show as 999,999
	local s = string.format("%.0f", math.floor(n + 0.5))
	local formatted = s
	while true do
		local replaced, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = replaced
		if count == 0 then
			break
		end
	end
	return formatted
end

-- Human-readable: 12.5, 343,638, 4.56M, 21.5UDe, then 2.83e277.
function BigNum.format(x: BigNum | number): string
	local a = if type(x) == "number" then make(x, 0) else x :: BigNum
	if a.m == 0 then
		return "0"
	end
	if a.m < 0 then
		return "-" .. BigNum.format(BigNum.neg(a))
	end
	if a.e < 3 then
		return trimDecimals(a.m * 10 ^ a.e, if a.e < 0 then 3 else 2)
	end
	if a.e < 6 then
		return withCommas(a.m * 10 ^ a.e)
	end
	local group = math.floor(a.e / 3)
	if group <= #SUFFIXES then
		local scaled = a.m * 10 ^ (a.e - group * 3)
		if scaled >= 999.995 and group < #SUFFIXES then
			scaled /= 1000
			group += 1
		end
		return trimDecimals(scaled, 2) .. SUFFIXES[group]
	end
	-- 9.9999e403 must read 1e404, not 10e403
	if a.m >= 9.995 then
		return "1e" .. tostring(a.e + 1)
	end
	return trimDecimals(a.m, 2) .. "e" .. tostring(a.e)
end

return BigNum
