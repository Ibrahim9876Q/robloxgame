--!strict

local Config = require(script.Parent.Parent.Parent.Config)
local Palette = require(script.Parent.Palette)
local Spatial = require(script.Parent.Spatial)

local Islands = {}

export type Island = {
	id: string,
	center: Vector3,
	radius: number,
	accent: Color3,
	accent2: Color3,
	theme: string,
	arrival: CFrame?,
}

function Islands.same(a: Island, b: Island): boolean
	return a.center == b.center
		and a.radius == b.radius
		and a.accent == b.accent
		and a.accent2 == b.accent2
		and a.theme == b.theme
		and a.arrival == b.arrival
end

function Islands.at(islands: { Island }, position: Vector3, current: Island?): Island?
	local selected: Island? = nil
	local best = math.huge
	for _, island in islands do
		local delta = position - island.center
		local score = Spatial.islandScore(delta.X, delta.Y, delta.Z, island.radius)
		if current and current.id == island.id then
			score -= 0.08
		end
		if score < best then
			best = score
			selected = island
		end
	end
	return selected
end

local function earlier(a: Island, b: Island): boolean
	return a.id < b.id
end

local function read(world: Instance): { Island }
	local byId: { [string]: Island } = {}
	local regions = world:FindFirstChild("Zones")
	local spawns = world:FindFirstChild("Spawns")
	for _, zone in Config.Zones do
		local region = regions and regions:FindFirstChild(zone.id)
		local spawn = spawns and spawns:FindFirstChild(zone.id)
		local center: Vector3
		local radius: number
		if region and region:IsA("BasePart") then
			-- Legacy regions are centered 27 studs above the island datum.
			center = region.Position - Vector3.yAxis * 27
			radius = math.min(region.Size.X, region.Size.Z) * 0.5
		elseif spawn and spawn:IsA("BasePart") then
			center = spawn.Position - Vector3.yAxis * 3
			radius = if zone.island then 90 else 55
		else
			continue
		end
		local companion = if zone.id == "pale_hollow"
			then Palette.petal
			elseif zone.floor == 2 then Palette.honey
			else Color3.fromRGB(156, 171, 255)
		byId[zone.id] = {
			id = zone.id,
			center = center,
			radius = radius,
			accent = zone.accent,
			accent2 = companion,
			theme = zone.id,
			arrival = if spawn and spawn:IsA("BasePart") then spawn.CFrame else nil,
		}
	end

	local published = world:FindFirstChild("Islands")
	if published then
		for _, child in published:GetChildren() do
			local center = child:GetAttribute("Center")
			local radius = child:GetAttribute("Radius")
			if
				typeof(center) ~= "Vector3"
				or typeof(radius) ~= "number"
				or not (radius > 0 and radius < math.huge)
			then
				continue
			end
			local accent = child:GetAttribute("Accent")
			local secondary = child:GetAttribute("Accent2")
			local theme = child:GetAttribute("Theme")
			local floor = child:GetAttribute("Floor")
			local fallback = byId[child.Name]
			byId[child.Name] = {
				id = child.Name,
				center = center,
				radius = radius,
				accent = if typeof(accent) == "Color3"
					then accent
					elseif fallback then fallback.accent
					elseif typeof(floor) == "number" then Palette.floorAccents[floor]
						or Palette.floorAccents[1]
					else Palette.floorAccents[1],
				accent2 = if typeof(secondary) == "Color3"
					then secondary
					elseif fallback then fallback.accent2
					elseif floor == 2 then Palette.honey
					else Palette.petal,
				theme = if typeof(theme) == "string" then theme else child.Name,
				arrival = if fallback then fallback.arrival else nil,
			}
		end
	end
	local islands: { Island } = {}
	for _, island in byId do
		table.insert(islands, island)
	end
	table.sort(islands, earlier)
	return islands
end

local function isLayoutContainer(instance: Instance): boolean
	return instance.Name == "Islands" or instance.Name == "Zones" or instance.Name == "Spawns"
end

function Islands.watch(world: Instance, changed: ({ Island }) -> ()): () -> ()
	local containerConnections: { [Instance]: { RBXScriptConnection } } = {}
	local attributes: { [Instance]: RBXScriptConnection } = {}
	local closed = false
	local queued = false

	local function publish()
		if closed or queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if not closed then
				changed(read(world))
			end
		end)
	end

	local function unwatchAttributes(child: Instance)
		local connection = attributes[child]
		if connection then
			connection:Disconnect()
			attributes[child] = nil
		end
	end

	local function unwatchContainer(container: Instance)
		local connections = containerConnections[container]
		if connections then
			for _, connection in connections do
				connection:Disconnect()
			end
			containerConnections[container] = nil
			for _, child in container:GetChildren() do
				unwatchAttributes(child)
			end
		end
	end

	local function watchContainer(container: Instance)
		if not isLayoutContainer(container) then
			return
		end
		local function add(child: Instance)
			if container.Name == "Islands" then
				attributes[child] = child.AttributeChanged:Connect(publish)
			end
			publish()
		end
		containerConnections[container] = {
			container.ChildAdded:Connect(add),
			container.ChildRemoved:Connect(function(child)
				unwatchAttributes(child)
				publish()
			end),
		}
		for _, child in container:GetChildren() do
			add(child)
		end
		publish()
	end

	local added = world.ChildAdded:Connect(watchContainer)
	local removed = world.ChildRemoved:Connect(function(container)
		if isLayoutContainer(container) then
			unwatchContainer(container)
			publish()
		end
	end)
	for _, container in world:GetChildren() do
		watchContainer(container)
	end
	publish()
	return function()
		closed = true
		added:Disconnect()
		removed:Disconnect()
		for container in containerConnections do
			unwatchContainer(container)
		end
		for child in attributes do
			unwatchAttributes(child)
		end
	end
end

return Islands
