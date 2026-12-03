--!strict
-- Ref 21 fills the entire Rarities anchor, including the area used by the
-- shared world's opaque heading. See RaritiesBoard for the visual measurements.
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local RaritiesBoard = require(script.Parent.RaritiesBoard)
local Scope = require(script.Parent.Scope)

local RarityView = {}

local function revealScenery(surface: SurfaceGui)
	local anchor = surface.Adornee
	if not anchor or not anchor:IsA("BasePart") then
		return
	end
	local previous = anchor.LocalTransparencyModifier
	local scope = Scope.new(surface)
	local function refresh()
		anchor.LocalTransparencyModifier = if surface.Parent and surface.Enabled
			then 1
			else previous
	end
	scope.add(surface:GetPropertyChangedSignal("Parent"):Connect(refresh))
	scope.add(surface:GetPropertyChangedSignal("Enabled"):Connect(refresh))
	scope.onDestroy(function()
		anchor.LocalTransparencyModifier = previous
	end)
	refresh()
end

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
		-- Keep the existing board mount and its zone requirement handling.
		-- The glass sits outside Display so it also frames the locked state.
		for _, name in { "Penumbra", "Shadow", "Plate", "Header" } do
			local piece = shell:FindFirstChild(name)
			if piece and piece:IsA("Frame") then
				piece:Destroy()
			end
		end
		body.Size = UDim2.fromScale(1, 1)
		body.Position = UDim2.fromScale(0, 0)
		body.ZIndex = 2
		revealScenery(surface)
		return RaritiesBoard.new(display, shell)
	end
	return RaritiesBoard.new(display)
end

return RarityView
