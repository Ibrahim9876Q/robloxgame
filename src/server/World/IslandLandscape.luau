--!strict
local Bounds = require(script.Parent.MapBounds)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local ModelKit = require(script.Parent.ModelKit)

local Landscape = {}
type Box = Bounds.Box
type Candidate = { point: Vector3, gap: number }

local function occupied(ctx: Build.Context, island: Ground.Island): { Box }
	local boxes: { Box } = {}
	local origin = island.frame.Position
	local containers: { Instance } =
		{ island.geometry, ctx.boards, ctx.infoBoards, ctx.gates, ctx.fields }
	for _, parent in containers do
		for _, item in parent:GetDescendants() do
			if
				not item:IsA("BasePart")
				or item.Name == "Island Surface"
				or item.Name == "Arrival Edge Rim"
				or item.Name == "Island Arrival Inlay"
			then
				continue
			end
			local box = Bounds.part(item)
			local half = Bounds.extent(box)
			local p = box.frame.Position - origin
			if
				p.Y + half.Y > 0.05
				and p.Y - half.Y < 24
				and Vector2.new(p.X, p.Z).Magnitude < island.radius + half.Magnitude
			then
				table.insert(boxes, box)
			end
		end
	end
	return boxes
end

local function kitProp(parent: Instance, name: string, pose: CFrame, scale: number, accent: Color3)
	local counts: { [string]: number } = {}
	local model = ModelKit.place(name, pose, scale, function(part)
		local key = part.Name
		local index = (counts[key] or 0) + 1
		counts[key] = index
		if key == "Canopy" or key == "Shard" or key == "CrystalBud" then
			return index % 2 == 1
		end
		return key == "Trunk"
			or key == "Branch"
			or key == "Crown"
			or key == "Bed"
			or key == "RockFace"
			or key == "Mast"
			or key == "Cloth"
			or key == "Crosspiece"
	end)
	if model then
		model:SetAttribute("MapProp", true)
		ModelKit.tint(model, accent, accent:Lerp(Build.bone, 0.48))
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and (item.Name == "Canopy" or item.Name == "Cloth") then
				item.Color = item.Color:Lerp(accent, 0.52)
			end
		end
		model.Parent = parent
		return
	end

	local group = Build.folder(parent, name)
	group:SetAttribute("MapProp", true)
	local size = scale * (if name == "LushTree" then 9 else 7)
	Build.wedge(
		group,
		"Weathered Tor",
		Vector3.new(size * 0.64, size, size * 0.69),
		pose * CFrame.new(0, size * 0.43, 0),
		Enum.Material.Slate,
		accent:Lerp(Build.charcoal, 0.57)
	)
	Build.wedge(
		group,
		"Tor Crystal",
		Vector3.new(size * 0.24, size * 0.82, size * 0.29),
		pose * CFrame.new(size * 0.23, size * 0.54, 0) * CFrame.Angles(0.1, 0.5, 0.25),
		Enum.Material.Glacier,
		accent:Lerp(Build.bone, 0.46)
	)
end

local function terrace(
	parent: Instance,
	island: Ground.Island,
	point: Vector3,
	radius: number,
	index: number
)
	local towardsHub = (island.frame.Position - point) * Vector3.new(1, 0, 1)
	local pose = CFrame.lookAt(
		point,
		point + (if towardsHub.Magnitude > 0.01 then towardsHub else island.frame.LookVector)
	)
	-- Stepped ledges frame the paved circulation routes. A shallow first riser lets players
	-- reach the higher cap and its lookout on foot.
	local cap = if index == 1 then 1.65 else 0.84
	local tint = island.stone:Lerp(island.accent, 0.24 + (index % 3) * 0.09)
	local base = Build.part(
		parent,
		"Weathered Garden Step",
		Vector3.new(radius * 1.48, 0.94, radius * 0.87),
		pose * CFrame.new(0, 0.24, 0),
		Enum.Material.Slate,
		tint:Lerp(Build.charcoal, 0.26),
		true
	)
	base.CastShadow = false
	local crown = Build.part(
		parent,
		"Terraced Garden",
		Vector3.new(radius * 1.19, cap, radius * 0.67),
		pose * CFrame.new(0, cap / 2 + 0.34, radius * 0.04),
		Enum.Material.Limestone,
		tint,
		true
	)
	crown.CastShadow = false
	if index == 1 then
		local stair = Build.part(
			parent,
			"Lookout Step",
			Vector3.new(radius * 0.49, 1.34, radius * 0.18),
			pose * CFrame.new(0, 0.67, -radius * 0.37),
			Enum.Material.Slate,
			tint,
			true
		)
		stair.CastShadow = false
	end
	local lip = Build.wedge(
		parent,
		"Layered Rim Rock",
		Vector3.new(radius * 0.76, radius * 0.42, radius * 0.45),
		pose
			* CFrame.new(radius * 0.12, radius * 0.19, radius * 0.31)
			* CFrame.Angles(0, math.pi, 0),
		Enum.Material.Rock,
		tint:Lerp(Build.black, 0.39)
	)
	lip:SetAttribute("MapProp", true)
	return pose * CFrame.new(-radius * 0.21, cap + 0.34, radius * 0.04)
end

function Landscape.build(ctx: Build.Context, island: Ground.Island, id: string, floor: number)
	local parent =
		Build.model(island.geometry, "Terraced Landscape", Enum.ModelStreamingMode.Persistent)
	local boxes = occupied(ctx, island)
	local candidates: { Candidate } = {}
	local pitch = if island.radius > 100 then 13 else 10
	local limit = math.floor(island.radius / pitch)
	for row = -limit, limit do
		for column = -limit, limit do
			local x = (column + (row % 2) * 0.5) * pitch
			local z = row * pitch
			local gap = island.radius - math.sqrt(x * x + z * z) - 2
			if gap < 6 then
				continue
			end
			local point = Ground.at(island, x, 0, z)
			for _, box in boxes do
				gap = math.min(gap, Bounds.horizontalGap(point, box) - 1.1)
				if gap < 4 then
					break
				end
			end
			if gap >= 4 then
				table.insert(candidates, { point = point, gap = gap })
			end
		end
	end

	local large = island.radius >= 100
	local hero = if id == "rift" or id == "solar_array"
		then "Cliff"
		elseif
			id == "twilight_field"
			or id == "starfall_isle"
			or id == "astral_field"
		then "LushTree"
		else "CrystalTree"
	for index = 1, if large then 12 else 8 do
		local best: Candidate? = nil
		for _, candidate in candidates do
			if candidate.gap >= 4 and (not best or candidate.gap > best.gap) then
				best = candidate
			end
		end
		if not best then
			break
		end
		local point = best.point
		local radius = math.min(best.gap, if index <= 3 then 21 else 14)
		local pose = if index <= (if large then 6 else 5)
			then terrace(parent, island, point, radius, index)
			else CFrame.new(point)
		local kind = if index <= 2
			then hero
			elseif index % 3 == 0 then "CrystalCluster"
			elseif floor == 2 and index % 2 == 0 then "LushTree"
			else "Rock"
		local scale = math.clamp(radius / 10, 0.63, if index == 1 then 1.65 else 1.22)
		kitProp(parent, kind, pose, scale, island.accent)
		if index == 1 then
			kitProp(parent, "Banner", pose * CFrame.new(radius * 0.57, 0, 0), 0.95, island.accent)
		end
		for _, candidate in candidates do
			candidate.gap =
				math.min(candidate.gap, (candidate.point - point).Magnitude - radius - 1.1)
		end
	end
end

return Landscape
