--!strict

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local MapMesh = require(script.Parent.MapMesh)
local Paths = require(script.Parent.MapPaths)
local WalkSurface = require(script.Parent.MapMesh.WalkSurface)
local Scenery = require(script.Parent.CosmosScenery)
local SurfaceArt = require(script.Parent.SurfaceArt)
local Paving = require(script.Parent.TerrainPaving)
local WorldTerrain = require(script.Parent.WorldTerrain)

local Landscape = {}

local function basin(parent: Instance, floor: number)
	local spec = Layout.basin(floor)
	local bottom = assert(Layout.heightOnFloor(floor, spec.center))
	local bank = math.huge
	for i = 1, 24 do
		local angle = i * math.pi / 12
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle)) * spec.radius
		local height = assert(Layout.heightOnFloor(floor, spec.center + radial))
		bank = math.min(bank, height)
	end
	local surface = math.min(bank - 0.65, bottom + 5.4)
	local water = Build.disc(
		parent,
		"Basin Water",
		Vector3.new(spec.center.X, surface, spec.center.Z),
		spec.radius,
		0.19,
		Enum.Material.Glass,
		spec.color
	)
	water:SetAttribute("MapWater", true)
	water:SetAttribute("MapProp", true)
	local scale = spec.radius / 16
	SurfaceArt.mount(
		parent,
		"basin_water",
		CFrame.new(water.Position + Vector3.yAxis * 0.095),
		Vector3.new(scale, 1, scale),
		spec.color:Lerp(Color3.new(1, 1, 1), 0.60),
		{ water }
	)
end

function Landscape.build(world: Folder)
	local authored = Paving.collect(world)
	local geometry = assert(world:FindFirstChild("Geometry"))
	local cleared = 0
	local mesh, reason = MapMesh.tryBuild(function(_, height, physical)
		local combined = Paving.highest(physical, function(point)
			local floor = math.clamp(math.round(point.Y / 220) + 1, 1, #Layout.floors)
			return height(floor, point.X, point.Z)
		end)
		local failures = {}
		WalkSurface.check(height, physical, failures)
		cleared = Paving.check(authored, combined, failures)
			+ Paving.checkFields(world, combined, failures)
		assert(#failures == 0, table.concat(failures, " | ", 1, math.min(#failures, 4)))
	end)
	local terrain = Workspace.Terrain
	local probe: Paving.Probe
	if mesh then
		-- Set dressing meets the rendered rock surface. The separate contact layer
		-- is checked against it, but may step slightly at physics tile boundaries.
		Layout.useMeshSurface(mesh.height, Layout.heightAt)
		probe = Paving.highest(mesh.physics, Layout.heightAt)
		world:SetAttribute("GroundMode", "Mesh")
		world:SetAttribute("MapTriangles", mesh.triangles)
		world:SetAttribute("MapCollisionTiles", mesh.collisionTiles)
		world:SetAttribute("MapCollisionParts", mesh.collisionParts)
		for _, phase in { "DecodeMs", "PhysicsMs", "ClearanceMs" } do
			world:SetAttribute(phase, mesh.model:GetAttribute(phase))
		end
	else
		world:SetAttribute("GroundMode", "Terrain")
		world:SetAttribute("GroundFallbackReason", reason)
		print(`[WorldBuilder] Cosmic Terrain fallback ({reason})`)
		Paving.grade(authored)
		WorldTerrain.write(world, terrain)
		task.wait()
		probe = Paving.probe()
		WorldTerrain.clear(world, terrain, authored, probe)
	end
	for floor = 1, #Layout.floors do
		local parent = assert(geometry:FindFirstChild("Floor" .. floor))
		Paths.mount(parent, floor)
		local features =
			Build.model(parent, "Landscape Features", Enum.ModelStreamingMode.Persistent)
		basin(features, floor)
	end
	Paving.support(authored, probe)
	Scenery.slots(world)
	local decorStart = os.clock()
	Build.decorate(world)
	world:SetAttribute("DecorBuildMs", math.round((os.clock() - decorStart) * 1000))
	local footings = Paving.collect(world, true)
	if mesh then
		Paving.revealFootings(footings, probe)
		Paving.support(Paving.collect(world, true), probe)
	else
		WorldTerrain.clear(world, terrain, footings, probe)
		Paving.support(Paving.collect(world), probe)
	end
	Scenery.regradeSlots()
	local finished = Paving.collect(world)
	Paving.setSpawnHeights(world, finished, probe)
	if RunService:IsStudio() then
		local failures = {}
		local samples = if mesh
			then cleared + Paving.check(Paving.collect(world, true), probe, failures)
			else Paving.check(finished, probe, failures) + Paving.checkFields(
				world,
				probe,
				failures
			)
		assert(#failures == 0, table.concat(failures, "\n"))
		print(`[WorldBuilder] Ground clearance passed at {samples} paving and field samples`)
	end
	if mesh then
		mesh.model.Parent = geometry
		print(
			`[WorldBuilder] Polygon ground staged with {mesh.triangles} render triangles and {mesh.collisionParts} Parts in {mesh.collisionTiles} collision tiles`
		)
	end
	world:SetAttribute("GroundReady", true)
end

return Landscape
