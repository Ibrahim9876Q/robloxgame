--!strict
-- Run from the repository root. Give production modules their usual Roblox script tree in Lune.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Types = require("../src/shared/Types")

local function load(path: string, scriptTree: { [string]: unknown }): unknown
	return luau.load(fs.readFile("src/shared/" .. path .. ".luau"), {
		debugName = path,
		environment = {
			script = scriptTree,
			Color3 = roblox.Color3,
			Vector2 = roblox.Vector2,
			require = function(module: unknown)
				return module
			end,
		},
	})()
end

local configTree: { [string]: unknown } = { Parent = { Types = Types } }
for _, name in
	{
		"Achievements",
		"Classes",
		"Currencies",
		"EssenceTiers",
		"Fields",
		"Rebirth",
		"RuneAltars",
		"RuneMilestones",
		"Runes",
		"ScreenShake",
		"Shop",
		"Space",
		"Titles",
		"Trees",
		"Upgrades",
		"Zones",
	}
do
	configTree[name] = load("Config/" .. name, { Parent = { Parent = { Types = Types } } })
end
local config = load("Config/init", configTree) :: typeof(require("../src/shared/Config/init"))
local achievements = configTree.Achievements
local shop = configTree.Shop
local configModule = (table.clone(config) :: unknown) :: { [string]: unknown }
configModule.Achievements = achievements
configModule.ScreenShake = configTree.ScreenShake
configModule.Shop = shop
local bigNum =
	load("Util/BigNum", { Parent = { Parent = { Types = Types } } }) :: typeof(require("../src/shared/Util/BigNum"))
local sharedTree: { [string]: unknown } =
	{ Types = Types, Config = configModule, Util = { BigNum = bigNum } }
local scriptTree = { Parent = sharedTree }
for _, name in { "ProgressionFormulas", "RuneFormulas", "TitleRanks", "ReceiptHistory" } do
	sharedTree[name] = load(name, scriptTree)
end
local stats = load("Stats", scriptTree) :: typeof(require("../src/shared/Stats"))
sharedTree.Stats = stats
local formulas = load("Formulas", scriptTree) :: typeof(require("../src/shared/Formulas"))
sharedTree.Formulas = formulas

return {
	Config = config,
	Achievements = achievements :: typeof(require("../src/shared/Config/Achievements")),
	Shop = shop :: typeof(require("../src/shared/Config/Shop")),
	BigNum = bigNum,
	Formulas = formulas,
	Stats = stats,
	TitleRanks = sharedTree.TitleRanks :: typeof(require("../src/shared/TitleRanks")),
	ReceiptHistory = sharedTree.ReceiptHistory :: typeof(require("../src/shared/ReceiptHistory")),
	ProfileSchema = load("ProfileSchema", scriptTree) :: typeof(require("../src/shared/ProfileSchema")),
	TreePurchase = load("TreePurchase", scriptTree) :: typeof(require("../src/shared/TreePurchase")),
}
