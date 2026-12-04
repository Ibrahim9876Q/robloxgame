--!strict
local Gui = require(script.Parent.Components.Gui)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Theme = require(script.Parent.Theme)

local BoardPlates = {}
local amber = Color3.fromRGB(255, 196, 108)

function BoardPlates.locked(parent: Frame, requirement: string): (Frame, TextLabel)
	local plate = Gui.frame(parent, "LockedPlate", UDim2.fromScale(1, 1))
	local fill =
		Gui.frame(plate, "LockCard", UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07))
	Gui.panelFace(fill, amber, Theme.ink, true)
	Glyphs.draw(fill, "locked", UDim2.fromScale(0.15, 0.27), UDim2.fromScale(0.425, 0.09), amber)
	local title =
		Gui.text(fill, "LOCKED", UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.05, 0.39), 86, true)
	title.TextColor3 = Theme.readable(amber)
	local hint = Gui.text(
		fill,
		requirement,
		UDim2.fromScale(0.94, 0.22),
		UDim2.fromScale(0.03, 0.69),
		56,
		true
	)
	hint.Name = "Requirement"
	return plate, hint
end

return BoardPlates
