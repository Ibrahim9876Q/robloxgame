--!strict

local Bounds = require(script.Parent.MapBounds)
local Layout = require(script.Parent.Layout)
local Coverage = require(script.Parent.LayoutCoverage)
local MonumentClearance = require(script.Parent.MonumentClearance)

local Scenery = {}
type Box = Bounds.Box
type Grid = Bounds.Grid
local GAP = 6.2
local GROVE = Vector3.new(30, 26, 28)
local HERO = Vector3.new(25, 29, 25)

local sizes: { [Layout.SlotKind]: Vector3 } = {
	tree = Vector3.new(15, 22, 15),
	prop = Vector3.new(8, 9, 7),
	lantern = Vector3.new(4, 7, 4),
	cluster = Vector3.new(10, 7, 9),
}

local function floorOf(position: Vector3): number
	return math.clamp(math.floor(position.Y / 220 + 0.5) + 1, 1, #Layout.floors)
end

function Scenery.reservations(world: Instance): { Grid }
	local grids: { Grid } = { {}, {}, {} }
	local function reserve(floor: number, box: Box, gap: number)
		Bounds.reserve(grids[floor], Bounds.footprint(box, gap))
	end
	for _, site in Layout.boardSites() do
		-- Include the frame, fixed plinth and the standing area in front of each face.
		reserve(
			site.floor,
			{ frame = site.foot * CFrame.new(0, 0, -5), size = Vector3.new(site.width + 5, 3, 17) },
			GAP
		)
	end
	for _, name in { "Fields", "Pads", "RuneAltars", "Spawns", "Lifts", "Trees" } do
		for _, child in assert(world:FindFirstChild(name), name):GetChildren() do
			if child:IsA("BasePart") then
				if name == "Trees" then
					-- Tile 0,0 is at the front corner row of the grid.
					local frame = child.CFrame * CFrame.new(0, 0, -36)
					reserve(floorOf(frame.Position), { frame = frame, size = child.Size }, GAP)
				else
					if name == "RuneAltars" then
						reserve(
							floorOf(child.Position),
							{ frame = child.CFrame, size = Vector3.new(36, 4, 33) },
							GAP
						)
					elseif name == "Spawns" then
						reserve(
							floorOf(child.Position),
							{ frame = child.CFrame, size = Vector3.new(11, 4, 11) },
							GAP
						)
					else
						reserve(floorOf(child.Position), Bounds.part(child), GAP)
					end
				end
			end
		end
	end
	for _, part in assert(world:FindFirstChild("Geometry")):GetDescendants() do
		if
			not part:IsA("BasePart")
			or (part.Transparency >= 1 and part:GetAttribute("MapSurfaceCollider") ~= true and part:GetAttribute(
				"MapWater"
			) ~= true and part:GetAttribute("MapTrailSign") ~= true)
			or part:GetAttribute("MapMeshChunk") == true
		then
			continue
		end
		local floor = floorOf(part.Position)
		local y = Layout.heightOnFloor(floor, part.Position)
		if y and math.abs(part.Position.Y - y) <= 28 then
			reserve(floor, Bounds.part(part), if part:GetAttribute("MapWalkway") then GAP else 2.1)
		end
	end
	local monument = MonumentClearance.reservation(world)
	if monument then
		reserve(1, monument, 0)
	end
	return grids
end

local function slotBox(frame: CFrame, size: Vector3): Box
	return Bounds.footprint({ frame = frame, size = size })
end

function Scenery.clear(grids: { Grid }, floor: number, slot: Layout.Slot): boolean
	return not Bounds.occupied(grids[floor], slotBox(slot.cframe, slot.size))
end

function Scenery.regradeSlots()
	for _, island in Layout.islands() do
		local slots: { Layout.Slot } = {}
		for _, slot in Layout.decorSlots(island.id) do
			local frame = slot.cframe
			local y = assert(Layout.heightOnFloor(island.floor, frame.Position))
			local adjusted = table.clone(slot)
			adjusted.cframe = frame + Vector3.yAxis * (y - frame.Y)
			table.insert(slots, table.freeze(adjusted))
		end
		Layout.setDecorSlots(island.id, slots)
	end
end

function Scenery.slots(world: Instance)
	local grids = Scenery.reservations(world)
	local all: { [string]: { Layout.Slot } } = {}
	for _, island in Layout.islands() do
		all[island.id] = {}
	end
	for floor = 1, #Layout.floors do
		local districts: { Layout.Island } = {}
		for _, island in Layout.islands() do
			if island.floor == floor then
				table.insert(districts, island)
			end
		end
		Coverage.bankSlots(grids, floor, all, districts)
	end
	for _, island in Layout.islands() do
		local district = Layout.district(island.id)
		local floor = island.floor
		local spots = all[island.id]
		local treeCount = 0
		local function offer(
			x: number,
			z: number,
			kind: Layout.SlotKind,
			style: string?,
			size: Vector3?
		): boolean
			local extent = size or sizes[kind]
			local point = district.frame * Vector3.new(x, 0, z)
			local toward = if island.id == "pale_hollow"
				then -Vector3.zAxis
				else -district.frame.LookVector
			local frame = Coverage.frame(floor, point, toward, extent)
			if not frame then
				return false
			end
			local slot: Layout.Slot = { cframe = frame, size = extent, kind = kind, style = style }
			if Scenery.clear(grids, floor, slot) then
				table.insert(spots, table.freeze(slot))
				Bounds.reserve(grids[floor], Bounds.footprint(slotBox(frame, extent), 3))
				treeCount += if kind == "tree" then 1 else 0
				return true
			end
			return false
		end

		if island.id == "pale_hollow" then
			offer(-39, 109, "prop", "gate", Vector3.new(20, 12, 4))
			offer(39, 109, "prop", "gate", Vector3.new(20, 12, 4))
			for _, grove in
				{
					Vector2.new(-37, 141),
					Vector2.new(-70, 122),
					Vector2.new(64, 145),
					Vector2.new(28, 155),
					Vector2.new(-62, 107),
					Vector2.new(83, 124),
				}
			do
				if offer(grove.X, grove.Y, "cluster", "grove", GROVE) then
					break
				end
			end
			offer(63, 119, "tree", "hero", HERO)
			offer(127, -55, "cluster", "ruin", Vector3.new(20, 17, 11))
			for _, side in { -1, 1 } do
				offer(side * 16, 57, "lantern")
				offer(side * 36, 61, "tree", nil, Vector3.new(13, 19, 13))
				offer(side * 28, 66, "prop", "mushroom")
				offer(side * 19, -56, "lantern")
				offer(side * 52, -88, "tree", nil, Vector3.new(13, 19, 13))
				offer(side * 11, -81, "prop", "wall")
			end
			for _, z in { 63, 108, 130, -78, -101 } do
				for _, x in { -52, -29, 29, 52 } do
					offer(x, z, "tree")
					offer(x + 8, z + 7, "lantern")
				end
			end
			for _, z in { -112, -85, -59, -30, 1, 30, 57, 85, 112, 143, 169, 195, 218 } do
				for i, x in { -136, -116, -96, 96, 116, 141 } do
					local kind: Layout.SlotKind = if i % 3 == 0
						then "cluster"
						elseif i % 2 == 0 then "tree"
						else "prop"
					offer(x + z % 8, z + i % 4 * 3, kind)
				end
			end
		elseif island.id == "twilight_field" or island.id == "hub_3" then
			if island.id == "twilight_field" then
				for _, point in
					{
						Vector2.new(-102, 19),
						Vector2.new(102, 28),
						Vector2.new(-103, -14),
						Vector2.new(95, 66),
						Vector2.new(102, -26),
					}
				do
					offer(point.X, point.Y, "tree")
				end
			end
			for _, grove in
				{
					Vector2.new(21, 66),
					Vector2.new(-73, -8),
					Vector2.new(-74, 12),
					Vector2.new(75, 28),
				}
			do
				if offer(grove.X, grove.Y, "cluster", "grove", GROVE) then
					break
				end
			end
			offer(50, -9, "tree", "hero", HERO)
			offer(-48, -45, "cluster", "mushroom_ring", Vector3.new(16, 8, 16))
			for row, z in { -81, -55, -26, 0, 26, 55, 81 } do
				for i, x in { -81, -55, -27, 0, 27, 55, 81 } do
					local kind: Layout.SlotKind = if (row + i) % 4 == 0
						then "tree"
						elseif (row + i) % 3 == 0 then "lantern"
						else "cluster"
					offer(x + 4 * (row % 2), z, kind)
				end
			end
		else
			local gateZ = if floor == 1
				then 43
				elseif island.id == "constellation_peak" then 91
				else 71
			local gate = Vector3.new(20, 12, 4)
			if not offer(-24, gateZ, "prop", "gate", gate) then
				for _, candidate in
					{
						Vector2.new(-30, 102),
						Vector2.new(31, 103),
						Vector2.new(-33, 87),
						Vector2.new(33, 109),
						Vector2.new(-36, 116),
						Vector2.new(42, 68),
					}
				do
					if offer(candidate.X, candidate.Y, "prop", "gate", gate) then
						break
					end
				end
			end
			for i = 0, 43 do
				local angle = i * 2.399963 + 0.45
				local radius = district.radius * (0.62 + i % 5 * 0.09)
				local x, z = math.cos(angle) * radius, math.sin(angle) * radius
				if offer(x, z, "cluster", "grove", GROVE) or offer(x, z, "tree", "hero", HERO) then
					break
				end
			end
			for _, point in { Vector2.new(25, -42), Vector2.new(-34, -57), Vector2.new(42, 52) } do
				if offer(point.X, point.Y, "cluster", "crag", Vector3.new(20, 18, 16)) then
					break
				end
			end
			-- Give the canopy a chance to claim clear ground before arranging smaller props.
			-- Constellation needs another candidate after the model footing and obstacle checks.
			local treeTarget = if island.id == "constellation_peak" then 4 else 3
			for i = 0, 55 do
				if treeCount >= treeTarget then
					break
				end
				local angle = i * 2.399963
				local radius = district.radius * (0.62 + (i % 7) * 0.065)
				offer(
					math.cos(angle) * radius,
					math.sin(angle) * radius,
					"tree",
					nil,
					Vector3.new(13, 19, 13)
				)
			end
			for _, z in { 53, 32, 9, -15, -39 } do
				for _, x in { -18, 18 } do
					offer(x, z, "lantern")
				end
			end
			for _, z in { 39, 12, -23, -50 } do
				offer(20, z, "tree")
				offer(-48, z - 9, "cluster")
			end
			for index = 1, 30 do
				if #spots >= 12 then
					break
				end
				local angle = index * 2.399963
				local radius = district.radius * (0.53 + (index % 5) * 0.15)
				local size = Vector3.new(17, 12, 15)
				local style = if index % 3 == 0 then "mushroom_ring" else "crag"
				offer(math.cos(angle) * radius, math.sin(angle) * radius, "cluster", style, size)
			end
		end
	end
	Coverage.fill(grids, all)
	for id, spots in all do
		Layout.setDecorSlots(id, spots)
	end
end

return Scenery
