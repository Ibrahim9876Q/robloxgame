--!strict
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)
local Artwork = require(script.Parent.SkillTreeArtwork)
local Graph = require(script.Parent.SkillTreeGraph)

type Snapshot = Types.ClientState
local rgb = Color3.fromRGB
local scale = UDim2.fromScale

local function build(screen: ScreenGui, state: Snapshot, close: () -> ()): (Frame, (Snapshot) -> ())
	local fill = Gui.frame(screen, "Content", scale(1, 1))
	local root = Gui.frame(fill, "AscensionTree", scale(0.966, 0.97), scale(0.5, 0.5))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local scope = Scope.new(root)
	Kit.text(root, "ASCENSION TREE", {
		size = scale(0.86, 0.063),
		position = scale(0.07, 0.002),
		textSize = 39,
		colors = { rgb(255, 252, 255), rgb(224, 197, 236) },
		stroke = 2,
	})
	local progress = Kit.text(root, "", {
		size = scale(0.7, 0.046),
		position = scale(0.15, 0.066),
		textSize = 19,
		colors = { rgb(228, 202, 245) },
	})
	local graphPanel = Kit.panel(root, {
		size = scale(0.70, 0.76),
		position = scale(0, 0.125),
		border = rgb(91, 62, 115),
		fill = rgb(17, 11, 28),
	})
	graphPanel.BackgroundTransparency = 0.21
	local field = Gui.frame(graphPanel, "Viewport", scale(1, 1))
	local inspector = Gui.frame(root, "Inspector", scale(0.28, 0.55), scale(0.716, 0.125))
	local controls = Gui.frame(root, "ViewControls", scale(0.29, 0.064), scale(1, 0.987))
	controls.AnchorPoint = Vector2.new(1, 1)
	Artwork.exit(fill, close)

	local redraw, camera = Graph.mount(field, inspector)
	if camera then
		for index, action in
			{
				{ label = "-", factor = 1 / 1.25 },
				{ label = "Fit", factor = 1 },
				{ label = "+", factor = 1.25 },
			}
		do
			local button = Kit.tab(controls, {
				label = action.label,
				color = rgb(91, 54, 127),
				onClick = function()
					if action.factor == 1 then
						camera.reset()
					else
						camera.zoom(action.factor)
					end
				end,
			})
			button.Size = scale(0.31, 1)
			button.Position = scale((index - 1) * 0.345, 0)
		end
	end

	local function layout()
		local size = root.AbsoluteSize
		local portrait = size.X < size.Y
		local compact = size.Y < 580
		local top = if compact and not portrait then 0.135 else 0.125
		local bottom = if compact and not portrait then 0.85 else 0.908
		graphPanel.Position = scale(0, top)
		graphPanel.Size =
			scale(if portrait then 1 else 0.69, (if portrait then 0.62 else bottom) - top)
		inspector.Position = if portrait then scale(0, 0.636) else scale(0.706, top)
		inspector.Size = scale(
			if portrait then 1 else 0.294,
			if portrait then 0.272 elseif compact then bottom - top else 0.54
		)
		controls.Size = scale(
			if portrait then 0.63 elseif compact then 0.34 else 0.25,
			if compact and not portrait then 0.10 else 0.065
		)
	end

	local function render(snapshot: Snapshot)
		local ascensions = Graph.ascensions(snapshot.data)
		progress.Text = string.format(
			"%d %s",
			ascensions,
			if ascensions == 1 then "Ascension" else "Ascensions"
		)
		redraw(snapshot)
	end

	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	layout()
	render(state)
	return fill, render
end

return { build = build }
