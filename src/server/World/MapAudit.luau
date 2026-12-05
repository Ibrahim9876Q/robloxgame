--!strict
-- Checks the built instance tree. It can also run in the Lune world fixture.

local Workspace = game:GetService("Workspace")
local Bounds = require(script.Parent.MapBounds)
local Connectivity = require(script.Parent.MapConnectivity)
local Layout = require(script.Parent.Layout)
local Scenery = require(script.Parent.CosmosScenery)
local TerrainAudit = require(script.Parent.MapTerrainAudit)

local Audit = {}
type Box = Bounds.Box
type Feature = {
	root: Instance,
	box: Box,
	board: string?,
	lift: number?,
}

local function checkBoards(world: Instance, failures: { string }): { Feature }
	local features: { Feature } = {}
	local found: { [string]: BasePart } = {}
	for _, name in { "Boards", "InfoBoards", "Gates" } do
		local folder = assert(world:FindFirstChild(name), name)
		for _, item in folder:GetChildren() do
			local part = if name == "Gates" then item:FindFirstChild("Sign") else item
			if not part or not part:IsA("BasePart") then
				continue
			end
			local id = part:GetAttribute("MapBoard")
			if id == nil then
				continue
			end
			assert(typeof(id) == "string" and not found[id], "Missing or duplicate board key")
			local frame = Layout.boardSlots()[id]
			if
				(part.Position - frame.Position).Magnitude > 0.01
				or part.CFrame.LookVector:Dot(frame.LookVector) < 0.999
			then
				table.insert(failures, id .. " diverges from its board slot")
			end
			found[id] = part
			local feature: Feature =
				{ root = part, box = Bounds.group(part, part.CFrame), board = id }
			table.insert(features, feature)
		end
	end
	for id in Layout.boardSlots() do
		assert(found[id], "Unbuilt board " .. id)
	end
	for id, view in Layout.boardViews() do
		local board = found[id]
		for _, point in { view.activity, view.approach } do
			local offset = (point - board.Position) * Vector3.new(1, 0, 1)
			if board.CFrame.LookVector:Dot(offset.Unit) < 0.30 then
				table.insert(failures, id .. " must be readable from its activity and approach")
			end
		end
	end
	return features
end

local function addLandmarks(world: Instance, features: { Feature })
	local altars = assert(world:FindFirstChild("RuneAltars"))
	local expectedPortals: { [string]: number } =
		{ LobbyPortal = 2, nebula = 3, solar = 3, void = 3, constellation = 3 }
	for _, item in world:GetDescendants() do
		local altar = item:GetAttribute("MapAltar")
		local portal = item:GetAttribute("MapFrame")
		local lift = item:GetAttribute("MapLift")
		local pose: CFrame? = nil
		if typeof(altar) == "string" then
			local anchor = altars:FindFirstChild(altar)
			assert(anchor and anchor:IsA("BasePart"), altar)
			pose = anchor.CFrame
		elseif typeof(portal) == "CFrame" then
			local id = item:GetAttribute("MapPortal")
			assert(typeof(id) == "string", item:GetFullName())
			local floor = expectedPortals[id]
			assert(floor and item:FindFirstAncestor("Floor" .. floor), item:GetFullName())
			assert(
				portal.UpVector.Y > 0.999 and item:FindFirstChild("Portal Foundation"),
				item:GetFullName()
			)
			pose = portal
			expectedPortals[id] = nil
		elseif typeof(lift) == "number" then
			pose = CFrame.identity
		end
		if pose then
			local box = Bounds.group(item, pose, function(part)
				return part.Name == "Lift Approach"
					or part:GetAttribute("BakedMesh") == "paths12/lift_approach"
					or part.Name == "Court Approach Inlay"
			end)
			table.insert(
				features,
				{ root = item, box = box, lift = if typeof(lift) == "number" then lift else nil }
			)
		end
	end
	assert(next(expectedPortals) == nil, "Missing a tree portal")
end

local function conflicts(features: { Feature }, failures: { string })
	for index, a in features do
		for other = index + 1, #features do
			local b = features[other]
			if a.lift and a.lift == b.lift then
				continue
			end
			local clashes = Bounds.overlaps(a.box, b.box)
			if a.board and b.board and math.abs(a.box.frame.Y - b.box.frame.Y) < 48 then
				clashes = Bounds.overlaps(Bounds.footprint(a.box, 2), Bounds.footprint(b.box, 2))
			end
			if clashes then
				table.insert(
					failures,
					a.root:GetFullName() .. " conflicts with " .. b.root:GetFullName()
				)
			end
		end
	end
end

local function checkLanes(world: Instance, features: { Feature }, failures: { string })
	local geometry = assert(world:FindFirstChild("Geometry"))
	local structure: { { root: BasePart, box: Box } } = {}
	for _, item in geometry:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local name = string.lower(item.Name)
			if
				name:find("pillar", 1, true)
				or name:find("pier", 1, true)
				or name:find("beam", 1, true)
				or name:find("pylon", 1, true)
			then
				table.insert(structure, { root = item, box = Bounds.part(item) })
			end
		end
	end
	for _, feature in features do
		if feature.board then
			for _, obstacle in structure do
				if Bounds.overlaps(feature.box, obstacle.box) then
					table.insert(
						failures,
						feature.root:GetFullName() .. " overlaps " .. obstacle.root:GetFullName()
					)
				end
			end
		end
	end
	for _, part in geometry:GetDescendants() do
		if not part:IsA("BasePart") or part:GetAttribute("MapWalkway") ~= true then
			continue
		end
		local lane: Box = {
			frame = part.CFrame * CFrame.new(0, part.Size.Y / 2 + 3, 0),
			size = Vector3.new(part.Size.X - 0.8, 5.7, math.max(0.07, part.Size.Z - 0.16)),
		}
		for _, feature in features do
			if not feature.lift and Bounds.overlaps(lane, feature.box) then
				table.insert(
					failures,
					feature.root:GetFullName()
						.. " obstructs "
						.. part:GetFullName()
						.. " at "
						.. tostring(part.Position)
				)
			end
		end
		for _, obstacle in structure do
			if Bounds.overlaps(lane, obstacle.box) then
				table.insert(
					failures,
					obstacle.root:GetFullName()
						.. " obstructs "
						.. part:GetFullName()
						.. " at "
						.. tostring(part.Position)
				)
			end
		end
	end
end

local function sweep(from: Vector3, to: Vector3, width: number, vertical: boolean): Box
	local mid = from:Lerp(to, 0.5)
	local length = (to - from).Magnitude
	if vertical then
		return { frame = CFrame.new(mid), size = Vector3.new(width, length + 5.4, width) }
	end
	return { frame = CFrame.lookAt(mid, to), size = Vector3.new(width, 5.4, length + width) }
end

local function checkLifts(world: Instance, parts: { BasePart }, failures: { string })
	local stops = assert(world:FindFirstChild("Lifts"))
	assert(#stops:GetChildren() == 4, "Expected four lift stops")
	for _, stop in stops:GetChildren() do
		local from, to = stop:GetAttribute("From"), stop:GetAttribute("To")
		local source, destination = stop:GetAttribute("FromCFrame"), stop:GetAttribute("ToCFrame")
		assert(
			typeof(from) == "number"
				and typeof(to) == "number"
				and typeof(source) == "CFrame"
				and typeof(destination) == "CFrame",
			stop.Name
		)
		local family = math.min(from, to)
		local start, landing = source.Position, destination.Position
		local finish = Vector3.new(start.X, landing.Y, start.Z)
		for _, volume in { sweep(start, finish, 10.5, true), sweep(finish, landing, 6, false) } do
			for _, part in parts do
				if
					part:GetAttribute("MapMeshChunk") == true
					or (not part.CanCollide and part.Transparency >= 1)
				then
					continue
				end
				local parent: Instance? = part
				while parent and parent:GetAttribute("MapLift") ~= family do
					parent = parent.Parent
				end
				if not parent and Bounds.overlaps(volume, Bounds.part(part)) then
					table.insert(
						failures,
						stop.Name .. " lift sweeps through " .. part:GetFullName()
					)
				end
			end
		end
	end
end

local function checkSlots(world: Instance, features: { Feature }, failures: { string }): number
	local grids = Scenery.reservations(world)
	local claimed: { { floor: number, box: Box } } = {}
	local count = 0
	for _, island in Layout.islands() do
		local slots = Layout.decorSlots(island.id)
		if #slots < 5 then
			table.insert(failures, `Only {#slots} decor slots in {island.id}`)
		end
		local trees = 0
		for _, slot in slots do
			count += 1
			trees += if slot.kind == "tree" then 1 else 0
			local base = slot.cframe.Position
			local height = Layout.heightAt(base)
			local box = { frame = slot.cframe + Vector3.yAxis * slot.size.Y / 2, size = slot.size }
			if
				not height
				or math.abs(base.Y - height) > 0.03
				or not Scenery.clear(grids, island.floor, slot)
			then
				table.insert(
					failures,
					`{island.id} has a blocked or unsupported decor slot at {base}`
				)
			end
			for _, feature in features do
				if Bounds.overlaps(box, feature.box) then
					table.insert(
						failures,
						`{island.id} decor slot at {base} conflicts with {feature.root:GetFullName()}`
					)
				end
			end
			for _, other in claimed do
				if island.floor == other.floor and Bounds.overlaps(box, other.box) then
					table.insert(failures, `Decor slots overlap at {base}`)
				end
			end
			table.insert(claimed, { floor = island.floor, box = box })
		end
		if trees < 2 then
			table.insert(failures, `Only {trees} tree slots in {island.id}`)
		end
	end

	local decor = world:FindFirstChild("Decor")
	if decor then
		local placed, gates = decor:GetAttribute("PlacedSlots"), decor:GetAttribute("DistrictGates")
		print(`[Map audit] Decor filled {placed}/{count} slots and built {gates} entry gates`)
		for _, folder in decor:GetChildren() do
			local trees = 0
			for _, item in folder:GetChildren() do
				local tree = item:GetAttribute("DecorTree") == true
				trees += if tree then 1 else 0
				local pivot = if item:IsA("Model") then item:GetPivot() else CFrame.identity
				local box = Bounds.group(item, pivot)
				for _, feature in features do
					if
						tree
						and feature.board
						and math.abs(feature.box.frame.Y - box.frame.Y) < 45
					then
						if
							Bounds.overlaps(Bounds.footprint(box, 6), Bounds.footprint(feature.box))
						then
							table.insert(
								failures,
								item:GetFullName()
									.. " lacks six studs around "
									.. feature.root:GetFullName()
							)
						end
					elseif Bounds.overlaps(box, feature.box) then
						table.insert(
							failures,
							item:GetFullName() .. " crosses " .. feature.root:GetFullName()
						)
					end
				end
			end
			if trees < 2 then
				table.insert(failures, `Only {trees} placed trees in {folder.Name}`)
			end
		end
	end
	return count
end

function Audit.check(world: Instance)
	local failures: { string } = {}
	local parts: { BasePart } = {}
	local lights, shadowed = 0, 0
	for _, item in world:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			if
				item:GetAttribute("MapSurfaceCollider") == true
				and not (
					item.Anchored
					and item.CanCollide
					and item.CanQuery
					and item.Transparency == 1
				)
			then
				table.insert(failures, item:GetFullName() .. " is not an invisible walk surface")
			end
			if item.Material == Enum.Material.Brick then
				table.insert(failures, item:GetFullName() .. " uses brick")
			end
			if
				item:GetAttribute("MapGround")
				or item.Name == "Fractured Rock Skirt"
				or item.Name == "Deep Stratum"
				or item.Name == "Upturned Ejecta"
			then
				table.insert(failures, item:GetFullName() .. " retains retired landmass geometry")
			end
			local box = Bounds.part(item)
			if item.Position.Y - Bounds.extent(box).Y <= Workspace.FallenPartsDestroyHeight then
				table.insert(failures, item:GetFullName() .. " crosses the kill plane")
			end
		elseif item:IsA("Light") then
			lights += 1
			shadowed += if item.Shadows then 1 else 0
		end
	end
	if #parts > 9000 or lights > 48 or shadowed > 4 then
		table.insert(failures, "World exceeds the Phase 11 static budget")
	end

	local islands = assert(world:FindFirstChild("Islands"), "Missing island metadata")
	for _, entry in Layout.islands() do
		local marker = assert(islands:FindFirstChild(entry.id), entry.id)
		assert(
			marker:GetAttribute("Center") == entry.center
				and marker:GetAttribute("Radius") == entry.radius,
			entry.id
		)
		assert(
			marker:GetAttribute("Floor") == entry.floor
				and marker:GetAttribute("Theme") == entry.theme,
			entry.id
		)
		assert(
			marker:GetAttribute("Accent") == entry.accent
				and marker:GetAttribute("Accent2") == entry.accent2,
			entry.id
		)
	end

	local features = checkBoards(world, failures)
	TerrainAudit.check(world, failures)
	addLandmarks(world, features)
	conflicts(features, failures)
	checkLanes(world, features, failures)
	checkLifts(world, parts, failures)
	local slots = checkSlots(world, features, failures)
	local samples = Connectivity.check(world, parts, failures)
	print(
		`[Map audit] {#parts} parts, {lights} lights ({shadowed} shadowed), {#features} landmarks, {slots} decor slots and {samples} linked ground samples`
	)
	for index = 1, math.min(#failures, 55) do
		warn("[Map audit] " .. failures[index])
	end
	assert(#failures == 0, `{#failures} map audit failures`)
end

return Audit
