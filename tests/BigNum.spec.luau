--!strict
-- Run with: lune run tests/BigNum.spec.luau
-- Loads BigNum with a stub Types module so it runs outside Roblox.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local source = fs.readFile("src/shared/Util/BigNum.luau")
source = string.gsub(source, 'local Types = require%(script%.Parent%.Parent%.Types%)', "local Types = nil")
local BigNum = luau.load(source, { debugName = "BigNum" })()

local failures = 0
local function check(name: string, got: any, want: any)
	if got ~= want then
		failures += 1
		print(`FAIL {name}: got {got}, want {want}`)
	end
end

local B = BigNum
check("format 0", B.format(B.zero()), "0")
check("format 12.5", B.format(B.new(12.5)), "12.5")
check("format 343638", B.format(B.new(343638)), "343,638")
check("format 4.56M", B.format(B.new(4.56e6)), "4.56M")
check("format 1K boundary", B.format(B.new(999999)), "999,999")
check("format 1e9", B.format(B.new(1e9)), "1B")
check("format 9.9999e403 rounds up", B.format(B.fromParts(9.9999, 403)), "1e404")
check("format 2.83e277", B.format(B.fromParts(2.83, 277)), "2.83e277")
check("format big", B.format(B.fromParts(2.83, 277)), "2.83e277")
check("add", B.format(B.add(B.new(1500), B.new(500))), "2,000")
check("add tiny ignored", B.eq(B.add(B.fromParts(1, 100), B.new(1)), B.fromParts(1, 100)), true)
check("sub", B.format(B.sub(B.new(1e6), B.new(1))), "999,999")
check("mul", B.format(B.mul(B.fromParts(2, 150), B.fromParts(3, 150))), "6e300")
check("mul past 1e308", B.mul(B.fromParts(5, 200), B.fromParts(5, 200)).e, 401)
check("div", B.toNumber(B.div(B.new(10), B.new(4))), 2.5)
check("pow", B.format(B.powNum(2, 10)), "1,024")
check("pow huge", B.pow(B.new(10), 1000).e, 1000)
check("compare", B.compare(B.new(5), B.new(7)), -1)
check("compare neg", B.compare(B.new(-5), B.new(3)), -1)
check("compare exps", B.gt(B.fromParts(1, 300), B.fromParts(9.9, 299)), true)
check("floor", B.toNumber(B.floor(B.new(12.9))), 12)
check("log10", B.log10(B.new(1000)), 3)
check("from table", B.format(B.from({ m = 25, e = 2 })), "2,500")
check("rollover 999.999K", B.format(B.new(999999999)), "1B")

if failures == 0 then
	print("BigNum: all tests passed")
else
	error(`BigNum: {failures} failures`)
end
