--!strict
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Milestone = require(script.Parent.Milestone)
local Theme = require(script.Parent.Theme)

local RequirementView = {}

function RequirementView.new(
	parent: Instance,
	requirement: Types.UnlockRequirement,
	accent: Color3,
	world: boolean?
): (Types.ClientState) -> boolean
	local maxText = if world then 100 else 33
	local title = Gui.text(
		parent,
		Milestone.label(requirement),
		UDim2.fromScale(0.92, 0.42),
		UDim2.fromScale(0.04, 0.06),
		maxText,
		true
	)
	title.TextColor3 = Theme.readable(accent)
	local bar =
		ProgressBar.new(parent, UDim2.fromScale(0.92, 0.32), UDim2.fromScale(0.04, 0.57), maxText)
	local lastFraction: number? = nil
	return function(state)
		local fraction, progress, met = Milestone.read(state.data, requirement)
		local nextTitle = if met then "Open" else Milestone.label(requirement)
		if title.Text ~= nextTitle then
			title.Text = nextTitle
		end
		if bar.label.Text ~= progress then
			bar.label.Text = progress
		end
		bar.root.Visible = requirement.kind ~= "free"
		if fraction ~= lastFraction then
			lastFraction = fraction
			bar.set(fraction, accent, Theme.readable(accent), true)
		end
		return met
	end
end

return RequirementView
