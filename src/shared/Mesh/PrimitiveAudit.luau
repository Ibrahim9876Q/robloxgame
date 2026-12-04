--!strict

local PrimitiveAudit = {}
local PRIMITIVE: { [string]: boolean } = {
	Part = true,
	WedgePart = true,
	CornerWedgePart = true,
	TrussPart = true,
	SpawnLocation = true,
}

local function isHelper(world: Instance, part: BasePart): boolean
	local parent = part.Parent
	if not parent then
		return false
	end
	-- Gameplay and directory SurfaceGuis are attached to these replicated faces.
	local site = part:GetAttribute("MapBoard")
	if typeof(site) == "string" then
		if parent.Parent == world and (parent.Name == "Boards" or parent.Name == "InfoBoards") then
			return true
		end
		local folder = parent.Parent
		if
			part.Name == "Sign"
			and site == "Gate/" .. parent.Name
			and folder
			and folder.Name == "Gates"
			and folder.Parent == world
		then
			return true
		end
	end
	-- These two plaques own their text surface and their surrounding baked frame.
	if part.Name == "Lift Destination" or part.Name == "Altar Name" then
		local lettering = part:FindFirstChild("Lettering")
		local frame = part:FindFirstChild("BoardFrame")
		return lettering ~= nil
			and lettering:IsA("SurfaceGui")
			and frame ~= nil
			and frame:IsA("Model")
	end
	return false
end

function PrimitiveAudit.area(world: Instance, instance: Instance, client: boolean): number?
	if not PRIMITIVE[instance.ClassName] or not instance:IsA("BasePart") then
		return nil
	end
	local transparency = instance.Transparency
	if client then
		transparency += (1 - transparency) * instance.LocalTransparencyModifier
	end
	if transparency >= 0.6 then
		return nil
	end
	local size = instance.Size
	local area = math.max(size.X * size.Y, size.X * size.Z, size.Y * size.Z)
	return if area > 20 and not isHelper(world, instance) then area else nil
end

return PrimitiveAudit
