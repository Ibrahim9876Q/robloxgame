--!strict
-- No dedicated Settings reference. Scaled from refs 10–11: body inset
-- ~14 px at 1080p, ~76 px rows with a 10 px gap, near-black RGB (12,10,14),
-- 1–2 px muted teal border, 3 px corners. Toggle buttons ~130×36 px.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Gui = require(script.Parent.Components.Gui)
local MenuView = require(script.Parent.MenuView)

local Settings = {}
type Setting = "autoRoll" | "reducedEffects" | "hideOtherAuras" | "autoAscend"
local function add(
	parent: Instance,
	key: Setting,
	caption: string,
	order: number
): (boolean, boolean) -> ()
	local row = Kit.panel(parent, {
		size = UDim2.fromScale(1, 0.187),
		position = UDim2.fromScale(0, 0),
		border = Kit.colors.settings,
	})
	row.LayoutOrder = order
	Kit.text(row, caption, {
		size = UDim2.fromScale(0.69, 0.74),
		position = UDim2.fromScale(0.036, 0.13),
		textSize = 23,
		align = Enum.TextXAlignment.Left,
	})
	local on = false
	local toggle = Controls.action(
		row,
		"OFF",
		UDim2.fromScale(0.19, 0.58),
		UDim2.fromScale(0.78, 0.21),
		Kit.colors.advanced,
		function()
			Net.event("SetSetting"):FireServer(key, not on)
		end
	)
	return function(value, enabled)
		on = value
		toggle.setEnabled(enabled)
		toggle.setColor(if value then Kit.colors.prime else Kit.colors.advanced)
		toggle.label.Text = if not enabled then "LOCKED" elseif value then "ON" else "OFF"
		if key == "autoAscend" then
			row.Visible = enabled
		end
	end
end

function Settings.new(parent: Frame): (Types.ClientState) -> ()
	local contents =
		Gui.frame(parent, "Settings", UDim2.fromScale(0.965, 0.92), UDim2.fromScale(0.0175, 0.04))
	local list = Gui.list(contents, 0)
	list.Padding = UDim.new(0.025, 0)
	local autoRoll = add(contents, "autoRoll", "Auto Roll", 1)
	local reduced = add(contents, "reducedEffects", "Reduced Effects", 2)
	local hide = add(contents, "hideOtherAuras", "Hide Other Auras", 3)
	local autoAscend = add(contents, "autoAscend", "Auto Ascend", 4)
	return function(state)
		local flags = state.data.settings
		autoRoll(flags.autoRoll, state.data.zones.aura_shrine == true)
		reduced(flags.reducedEffects, true)
		hide(flags.hideOtherAuras, true)
		autoAscend(flags.autoAscend, state.stats.autoAscendUnlocked)
	end
end

local menu = MenuView.new("Settings", "settings", Kit.colors.settings, Settings.new)
Settings.open = menu.open
Settings.close = menu.close

return Settings
