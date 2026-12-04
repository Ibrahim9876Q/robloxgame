--!strict

local Build = require(script.Parent.Build)
local SurfaceArt = require(script.Parent.SurfaceArt)

local FieldPaving = {}
local PHASE = math.pi / 8

function FieldPaving.build(parent: Instance, center: Vector3, width: number)
	local pitch = width / 6
	for row = 0, 5 do
		for column = 0, 5 do
			local x = (column - 2.5) * pitch
			local z = (row - 2.5) * pitch
			if math.abs(x) + math.abs(z) <= width * 0.72 then
				local tile = Build.part(
					parent,
					"Honed Plot Tile",
					Vector3.new(pitch - 0.17, 0.11, pitch - 0.17),
					CFrame.new(center + Vector3.new(x, -0.01, z)),
					Enum.Material.Slate,
					Build.slate
				)
				tile.CanQuery = true
				SurfaceArt.hide(tile)
			end
		end
	end

	-- EssenceService reads the eight curb planes to inset the spawn polygon.
	-- They are markers and must never intercept a drop's downward ray.
	local radius = (width / 2 - 1.24) / math.cos(PHASE)
	Build.ring(
		parent,
		"Basalt Curb",
		center + Vector3.yAxis * 0.17,
		radius + 0.35,
		8,
		2.75,
		0.59,
		Enum.Material.Basalt,
		Build.slate,
		PHASE
	)
	for _, part in parent:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Basalt Curb" then
			SurfaceArt.hide(part)
		end
	end
end

return FieldPaving
