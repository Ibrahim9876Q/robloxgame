--!strict
-- Ref 21 fills the entire Rarities anchor, including the area used by the
-- shared world's opaque heading. See RaritiesBoard for the visual measurements.
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local RaritiesBoard = require(script.Parent.RaritiesBoard)

local RarityView = {}

function RarityView.new(display: Frame): (Types.ClientState) -> ()
	local body = display.Parent
	local shell = body and body.Parent
	local surface = shell and shell.Parent
	if
		body
		and body:IsA("Frame")
		and body.Name == "Body"
		and shell
		and shell:IsA("Frame")
		and shell.Name == "Panel"
		and surface
		and surface:IsA("SurfaceGui")
	then
		-- The rarity backdrop also frames the locked state.
		for _, name in { "Plate", "Header" } do
			local piece = shell:FindFirstChild(name)
			if piece and piece:IsA("Frame") then
				piece:Destroy()
			end
		end
		body.Size = UDim2.fromScale(1, 1)
		body.Position = UDim2.fromScale(0, 0)
		body.ZIndex = 2
		return RaritiesBoard.new(display, shell)
	end
	return RaritiesBoard.new(display)
end

return RarityView
