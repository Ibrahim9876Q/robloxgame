--!strict

local ServerStorage = game:GetService("ServerStorage")

local ModelKit = {}
local landmarkParts = 0
local sceneryParts = 0
local LANDMARK_ALLOWANCE = 680
local SCENERY_ALLOWANCE = 1100
local landmarks = { RuneAltar = true, RollPad = true, LiftFrame = true, RingPortal = true }

-- Kit pivots are at the base of a prop, with the approach facing its Front.
-- The caller owns parenting and can tint the cloned geometry before publishing it.
function ModelKit.place(
	name: string,
	frame: CFrame,
	scale: number?,
	keepPart: ((BasePart) -> boolean)?
): Model?
	local kit = ServerStorage:FindFirstChild("Models")
	local source = kit and kit:FindFirstChild(name)
	if not source or not source:IsA("Model") or not source.Archivable then
		return nil
	end

	local model = source:Clone()
	local count = 0
	local omitted: { BasePart } = {}
	for _, child in model:GetDescendants() do
		if
			child:IsA("LuaSourceContainer")
			or child:IsA("Light")
			or child:IsA("ParticleEmitter")
			or child:IsA("Beam")
			or child:IsA("Trail")
		then
			child:Destroy()
		elseif child:IsA("BasePart") then
			if keepPart and not keepPart(child) then
				table.insert(omitted, child)
				continue
			end
			count += 1
			child.Anchored = true
			child.CanCollide = false
			child.CanQuery = false
			child.CanTouch = false
			child.CastShadow = false
		end
	end
	local landmark = landmarks[name] == true
	local allowed = if landmark
		then landmarkParts + count <= LANDMARK_ALLOWANCE
		else sceneryParts + count <= SCENERY_ALLOWANCE
	if count == 0 or not allowed then
		model:Destroy()
		return nil
	end
	if landmark then
		landmarkParts += count
	else
		sceneryParts += count
	end
	if scale then
		model:ScaleTo(scale)
	end
	model:PivotTo(frame)
	-- Keep the authored pivot through ScaleTo and PivotTo, even when the caller omits it.
	for _, part in omitted do
		part:Destroy()
	end
	return model
end

function ModelKit.tint(model: Model, primary: Color3, secondary: Color3)
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			local tint = child:GetAttribute("KitAccent")
			if
				tint == "Secondary"
				or child.Name == "DialTick"
				or child.Name == "CrystalFacet"
				or child.Name == "PedestalWell"
			then
				child.Color = secondary
			elseif tint ~= nil or child.Material == Enum.Material.Neon then
				child.Color = primary
			end
		end
	end
end

return ModelKit
