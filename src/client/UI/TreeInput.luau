--!strict
local Players = game:GetService("Players")
local Scope = require(script.Parent.Scope)

local TreeInput = {}

function TreeInput.mount(anchor: BasePart, open: () -> boolean): (Attachment, ProximityPrompt)
	local attachment = Instance.new("Attachment")
	attachment.Name = "AscensionTreeEntry"
	attachment.Position = Vector3.new(0, anchor.Size.Y * 0.5 + 1.5, 0)
	attachment.Parent = anchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenAscensionTree"
	prompt.ObjectText = "Ascension Tree"
	prompt.ActionText = "Open"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.ClickablePrompt = true
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 18
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Enabled = false
	prompt.Parent = attachment

	local scope = Scope.new(attachment)
	scope.add(prompt.Triggered:Connect(function(player)
		if player == Players.LocalPlayer then
			open()
		end
	end))
	return attachment, prompt
end

return TreeInput
