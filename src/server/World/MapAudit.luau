--!strict
-- Offline checks of the actual builder output. Failures are confined to the test runner.

local Bounds = require(script.Parent.MapBounds)
local Connectivity = require(script.Parent.MapConnectivity)

local Audit = {}
type Box = Bounds.Box
type Feature = { root: Instance, bounds: Box, lift: number? }
type Counts =
	{ parts: number, lights: number, shadowed: number, beams: number, particleRate: number }
local landmarkNames: { [string]: boolean } = {
	Rock = true,
	Cliff = true,
	CrystalTree = true,
	LushTree = true,
	CrystalCluster = true,
	Bench = true,
	Lantern = true,
	Railing = true,
	Fence = true,
	Ruin = true,
	Banner = true,
}
local looseProps: { [string]: boolean } = {
	["Arrival Sign Post"] = true,
	["Crystal Prism"] = true,
	["Crystal Facet"] = true,
	["Porcelain Branch"] = true,
	["Crystal Leaf Facet"] = true,
	["Crystal Leaf Tip"] = true,
	["Pale Root"] = true,
	["Fractured Slate"] = true,
	["Lantern Stem"] = true,
	["Lantern Core"] = true,
	["Lantern Foot"] = true,
	["Lantern Seat"] = true,
	["Lantern Cage"] = true,
	["Lantern Cap"] = true,
	["Lantern Finial"] = true,
	["Pier Shaft"] = true,
	["Pier Base"] = true,
	["Pier Footing"] = true,
	["Weathered Escarpment"] = true,
	["Upturned Ejecta"] = true,
	["Glacial Escarpment"] = true,
}

local function owner(part: Instance, attribute: string): Instance?
	local current: Instance? = part
	while current do
		if current:GetAttribute(attribute) ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function addFeature(features: { Feature }, item: Instance, frame: CFrame, lift: number?)
	local volume = Bounds.group(item, frame, function(part)
		return part.Name == "Lift Approach"
			or part.Name == "Lift Approach Inlay"
			or part.Name == "Court Approach Inlay"
			or part.Name == "Altar Court"
	end)
	table.insert(features, { root = item, bounds = volume, lift = lift })
end

local function featuresIn(world: Instance): { Feature }
	local features: { Feature } = {}
	for _, name in { "Boards", "InfoBoards", "Gates" } do
		local folder = assert(world:FindFirstChild(name), "Missing " .. name)
		for _, item in folder:GetChildren() do
			local panel = if name == "Gates" then item:FindFirstChild("Sign") else item
			if panel and panel:IsA("BasePart") then
				addFeature(features, panel, panel.CFrame)
			end
		end
	end
	local altars = assert(world:FindFirstChild("RuneAltars"), "Missing altar anchors")
	for _, item in world:GetDescendants() do
		local altar = item:GetAttribute("MapAltar")
		local portal = item:GetAttribute("MapFrame")
		local lift = item:GetAttribute("MapLift")
		if typeof(altar) == "string" then
			local anchor = altars:FindFirstChild(altar)
			assert(anchor and anchor:IsA("BasePart"), altar)
			addFeature(features, item, anchor.CFrame)
		elseif typeof(portal) == "CFrame" then
			addFeature(features, item, portal)
		elseif typeof(lift) == "number" then
			addFeature(features, item, CFrame.identity, lift)
		end
	end
	return features
end

local function conflicts(features: { Feature }, failures: { string })
	for index, a in features do
		for other = index + 1, #features do
			local b = features[other]
			if (a.lift == nil or a.lift ~= b.lift) and Bounds.overlaps(a.bounds, b.bounds) then
				table.insert(failures, a.root:GetFullName() .. " overlaps " .. b.root:GetFullName())
			end
		end
	end
end

local function isProp(part: BasePart): boolean
	if looseProps[part.Name] or owner(part, "MapProp") then
		return true
	end
	local parent = part.Parent
	while parent do
		if parent:IsA("Model") and landmarkNames[parent.Name] then
			return true
		end
		parent = parent.Parent
	end
	return false
end

local function walkwayClearance(
	parts: { BasePart },
	features: { Feature },
	failures: { string }
): number
	local props: { { part: BasePart, box: Box } } = {}
	for _, part in parts do
		if isProp(part) then
			table.insert(props, { part = part, box = Bounds.part(part) })
		end
	end
	local count = 0
	for _, part in parts do
		if part:GetAttribute("MapWalkway") ~= true then
			continue
		end
		count += 1
		local lane = {
			frame = part.CFrame * CFrame.new(0, part.Size.Y / 2 + 3.23, 0),
			size = Vector3.new(part.Size.X - 0.65, 6, part.Size.Z - 0.4),
		}
		for _, prop in props do
			if Bounds.overlaps(lane, prop.box) then
				table.insert(
					failures,
					`{prop.part:GetFullName()} at {prop.part.Position} crosses {part:GetFullName()} at {part.Position}`
				)
			end
		end
		for _, feature in features do
			if not feature.lift and Bounds.overlaps(lane, feature.bounds) then
				table.insert(
					failures,
					`{feature.root:GetFullName()} crosses {part:GetFullName()} at {part.Position}`
				)
			end
		end
	end
	return count
end

local function sweep(from: Vector3, to: Vector3, width: number, vertical: boolean): Box
	local mid = from:Lerp(to, 0.5)
	local length = (to - from).Magnitude
	if vertical then
		-- One box encloses every cross-section from the bottom to the top of the beam.
		return { frame = CFrame.new(mid), size = Vector3.new(width, length + 5.5, width) }
	end
	local pose = CFrame.lookAt(mid, Vector3.new(to.X, mid.Y, to.Z))
	return { frame = pose, size = Vector3.new(width, 5.5, length + width) }
end

local function liftClearance(
	world: Instance,
	parts: { BasePart },
	features: { Feature },
	failures: { string }
): number
	local stops = assert(world:FindFirstChild("Lifts"), "Missing lifts")
	assert(#stops:GetChildren() == 4, "Expected two lift shafts and four stops")
	local candidates: { { part: BasePart, box: Box, lift: number? } } = {}
	for _, part in parts do
		if part.Transparency < 1 or part.CanCollide then
			local root = owner(part, "MapLift")
			local lift = if root then root:GetAttribute("MapLift") else nil
			table.insert(candidates, {
				part = part,
				box = Bounds.part(part),
				lift = if typeof(lift) == "number" then lift else nil,
			})
		end
	end
	local count = 0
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
		for _, volume in { sweep(start, finish, 11.4, true), sweep(finish, landing, 6, false) } do
			count += 1
			for _, candidate in candidates do
				if candidate.lift ~= family and Bounds.overlaps(volume, candidate.box) then
					table.insert(
						failures,
						stop.Name .. " sweep hits " .. candidate.part:GetFullName()
					)
				end
			end
		end
	end
	for _, feature in features do
		if feature.lift == nil then
			continue
		end
		for _, candidate in candidates do
			if
				(candidate.part.Name == "Bridge Deck" or candidate.part.Name == "Island Surface")
				and Bounds.overlaps(feature.bounds, candidate.box)
			then
				table.insert(
					failures,
					feature.root:GetFullName() .. " encroaches on " .. candidate.part:GetFullName()
				)
			end
		end
	end
	for _, approach in candidates do
		if approach.part.Name ~= "Lift Approach" then
			continue
		end
		for _, candidate in candidates do
			local part = candidate.part
			local mainPlaza = part:FindFirstAncestor("Arrival Plaza")
			if
				(part.Name == "Bridge Deck" or (part.Name == "Island Surface" and not mainPlaza))
				and Bounds.overlaps(approach.box, candidate.box)
			then
				table.insert(
					failures,
					approach.part:GetFullName() .. " crosses " .. part:GetFullName()
				)
			end
		end
	end
	return count
end

local function collect(world: Instance): ({ BasePart }, Counts)
	local parts: { BasePart } = {}
	local counts = { parts = 0, lights = 0, shadowed = 0, beams = 0, particleRate = 0 }
	for _, item in world:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			counts.parts += 1
		elseif item:IsA("Light") then
			counts.lights += 1
			counts.shadowed += if item.Shadows then 1 else 0
		elseif item:IsA("Beam") and item.Enabled then
			counts.beams += 1
		elseif item:IsA("ParticleEmitter") and item.Enabled then
			counts.particleRate += item.Rate
		end
	end
	return parts, counts
end

local function layoutDetails(world: Instance): (number, number)
	local boards = assert(world:FindFirstChild("Boards"), "Missing boards")
	local altars = assert(world:FindFirstChild("RuneAltars"), "Missing altars")
	assert(boards:FindFirstChild("Achievements"), "Missing the authored Achievements anchor")
	local nearest = math.huge
	for _, name in { "RuneUpgrades", "RuneIndex" } do
		local board = boards:FindFirstChild(name)
		assert(board and board:IsA("BasePart"), name)
		local box = Bounds.group(board, board.CFrame)
		for _, id in { "starter", "advanced" } do
			local altar = altars:FindFirstChild(id)
			assert(altar and altar:IsA("BasePart"), id)
			-- Reserve the full 15-stud court around each altar.
			nearest = math.min(nearest, Bounds.horizontalGap(altar.Position, box) - 15)
		end
	end
	assert(nearest >= 25, `Rune boards are too close to the courts ({nearest} studs)`)

	local geometry = assert(world:FindFirstChild("Geometry"), "Missing geometry")
	local islands = 0
	local portals = 0
	for _, name in { "Floor2", "Floor3" } do
		local floor = assert(geometry:FindFirstChild(name), name)
		for _, site in floor:GetChildren() do
			if site.Name == "Arrival Plaza" or not site:FindFirstChild("Island Silhouette") then
				continue
			end
			local land = assert(site:FindFirstChild("Terraced Landscape"), site.Name)
			local terraces = 0
			for _, item in land:GetChildren() do
				if item.Name == "Terraced Garden" then
					terraces += 1
				end
			end
			assert(terraces >= 4, `Too few landscape terraces in {site.Name}`)
			assert(
				site:FindFirstChild("Processional Route") or site:FindFirstChild("Landing Court"),
				site.Name
			)
			for _, item in site:GetDescendants() do
				local frame = item:GetAttribute("MapFrame")
				if typeof(frame) == "CFrame" then
					assert(frame.UpVector.Y > 0.999, `Tilted tree portal in {site.Name}`)
					assert(
						item:FindFirstChild("Portal Foundation"),
						`Unsupported portal in {site.Name}`
					)
					portals += 1
				end
			end
			islands += 1
		end
	end
	assert(islands == 11 and portals == 7, "Missing upper-floor islands or portals")
	return islands, nearest
end

function Audit.check(world: Instance)
	local parts, counts = collect(world)
	local features = featuresIn(world)
	local failures: { string } = {}
	conflicts(features, failures)
	local paths = walkwayClearance(parts, features, failures)
	local sweeps = liftClearance(world, parts, features, failures)
	local surfaces = Connectivity.check(world, parts, failures)
	local islands, runeClearance = layoutDetails(world)
	print(
		string.format(
			"[Map audit] %d landmarks, %d walkway lanes, %d lift sweeps, %d walkable surfaces; %d parts, %d lights (%d shadowed), %d beams, %.1f particles/s",
			#features,
			paths,
			sweeps,
			surfaces,
			counts.parts,
			counts.lights,
			counts.shadowed,
			counts.beams,
			counts.particleRate
		)
	)
	print(
		string.format(
			"[Map audit] %d upper-floor landscapes; %.1f-stud minimum Rune Sanctum board clearance",
			islands,
			runeClearance
		)
	)
	if counts.parts > 6000 or counts.lights > 40 or counts.shadowed > 4 then
		table.insert(failures, "World exceeds Phase 9 static budget")
	end
	for _, message in failures do
		warn("[Map audit] " .. message)
	end
	assert(#failures == 0, `{#failures} map audit failures`)
end

return Audit
