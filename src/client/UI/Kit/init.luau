--!strict
local Style = require(script.Style)
local Window = require(script.Window)
local Buttons = require(script.Buttons)
local Glyphs = require(script.Glyphs)

local Kit = {
	font = Style.font,
	text = Style.text,
	panel = Style.panel,
	divider = Style.divider,
	window = Window.new,
	bigButton = Buttons.bigButton,
	tab = Buttons.tab,
	buyButton = Buttons.buyButton,
	closeButton = Buttons.closeButton,
	hex = Buttons.hex,
	colors = require(script.Palette),
}

function Kit.icon(name: string): string | ((Instance) -> Instance)
	return Glyphs.icon(name)
end

return Kit
