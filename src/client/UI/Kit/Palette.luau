--!strict
-- Refs 01, 03, 06, 10, 14: swatches use the rich mid-stop of each gradient.
-- Pink (235, 26, 112), sky (43, 167, 237), yellow (236, 204, 53),
-- purple (161, 57, 206), aqua silver (129, 171, 176).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local rgb = Color3.fromRGB
local palette: { [string]: Color3 } = {
	white = rgb(255, 255, 255),
	black = rgb(11, 8, 10),
	gold = rgb(244, 194, 62),
	shop = rgb(235, 26, 112),
	runes = rgb(43, 167, 237),
	titles = rgb(226, 115, 48),
	stats = rgb(236, 204, 53),
	tree = rgb(161, 57, 206),
	classes = rgb(205, 43, 75),
	teleport = rgb(37, 186, 179),
	settings = rgb(129, 171, 176),
	galaxy = rgb(108, 134, 244),
	upgrades = rgb(139, 75, 217),
	starter = rgb(36, 145, 238),
	advanced = rgb(202, 39, 43),
	prime = rgb(100, 209, 40),
	ancient = rgb(233, 183, 42),
	celestial = rgb(152, 55, 239),
	common = rgb(104, 224, 69),
	uncommon = rgb(120, 242, 161),
	rare = rgb(46, 164, 237),
	epic = rgb(167, 103, 234),
	legendary = rgb(249, 214, 62),
	mythic = rgb(243, 102, 167),
	divine = rgb(164, 223, 249),
	exotic = rgb(78, 241, 199),
	secret = rgb(255, 111, 55),
	runeLuck = rgb(122, 243, 64),
	runeBulk = rgb(246, 102, 211),
	runeSpeed = rgb(90, 213, 236),
	runeClone = rgb(255, 101, 108),
	titleLuck = rgb(245, 250, 255),
	rps = rgb(75, 164, 248),
	spawnSpeed = rgb(124, 242, 94),
	comboWindow = rgb(250, 179, 61),
	tickSpeed = rgb(248, 221, 111),
	token = rgb(255, 174, 41),
	tokens = rgb(255, 174, 41),
	robux = rgb(255, 255, 255),
	success = rgb(117, 232, 78),
	error = rgb(241, 64, 73),
	info = rgb(115, 202, 246),
}
for _, currency in Config.Currencies do
	palette[currency.id] = currency.color
end
palette.essence = rgb(153, 67, 241)

return table.freeze(palette)
