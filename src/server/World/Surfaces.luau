--!strict

local Workspace = game:GetService("Workspace")

type Surface = {
	part: BasePart,
	plane: CFrame,
	width: number,
	length: number,
	circular: boolean,
	auditName: string?,
}

local Surfaces = {}
local surfaces: { Surface } = {}
local terrain = Workspace.Terrain
local CARVE_BELOW = 5.5
local CARVE_ABOVE = 21
local FOOTPRINT_MARGIN = 5

function Surfaces.reserve(part: BasePart, auditName: string?, circular: boolean?)
	local size = part.Size
	-- Circular floors have their cylinder's local X axis pointing up.
	local plane = if circular
		then CFrame.new(part.Position + Vector3.yAxis * size.X / 2)
		else part.CFrame * CFrame.new(0, size.Y / 2, 0)
	table.insert(surfaces, {
		part = part,
		plane = plane,
		width = if circular then size.Y else size.X,
		length = size.Z,
		circular = circular == true,
		auditName = auditName,
	})
end

function Surfaces.clearTerrain()
	for _, surface in surfaces do
		local frame = surface.plane * CFrame.new(0, (CARVE_ABOVE - CARVE_BELOW) / 2, 0)
		terrain:FillBlock(
			frame,
			Vector3.new(
				surface.width + FOOTPRINT_MARGIN,
				CARVE_ABOVE + CARVE_BELOW,
				surface.length + FOOTPRINT_MARGIN
			),
			Enum.Material.Air
		)
	end
end

local function auditSurface(surface: Surface, params: RaycastParams)
	local name = surface.auditName
	if not name then
		return
	end

	params.FilterDescendantsInstances = { terrain, surface.part }
	local samples = 0
	local buried = 0
	local missing = 0
	local firstBuried: Vector3? = nil
	local deepestCover = 0
	local stride = if surface.circular then 0.42 else 0.47
	for row = -2, 2 do
		for column = -2, 2 do
			local x = column * stride
			local z = row * stride
			if not surface.circular or x * x + z * z < 1 then
				samples += 1
				local expected = surface.plane:PointToWorldSpace(
					Vector3.new(x * surface.width / 2, 0, z * surface.length / 2)
				)
				local result =
					Workspace:Raycast(expected + Vector3.yAxis * 16, -Vector3.yAxis * 20, params)
				if not result then
					missing += 1
				elseif result.Instance == terrain then
					buried += 1
					firstBuried = firstBuried or result.Position
					deepestCover = math.max(deepestCover, result.Position.Y - expected.Y)
				end
			end
		end
	end
	if buried > 0 then
		warn(
			string.format(
				"[WorldBuilder] %s terrain above floor at %d/%d samples (up to %.2f studs, first hit %s)",
				name,
				buried,
				samples,
				deepestCover,
				tostring(firstBuried)
			)
		)
	end
	if missing > 0 then
		warn(
			string.format(
				"[WorldBuilder] %s floor missing at %d/%d samples",
				name,
				missing,
				samples
			)
		)
	end
end

function Surfaces.audit()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	for _, surface in surfaces do
		auditSurface(surface, params)
	end
end

function Surfaces.release()
	table.clear(surfaces)
end

return Surfaces
