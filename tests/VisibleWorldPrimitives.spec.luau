--!strict

local process = require("@lune/process")
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")

local reportOnly = table.find(process.args, "--report") ~= nil
local builder = fixture.load(fixture.systems.WorldBuilder)
local audit = fixture.load(fixture.services.ReplicatedStorage.Shared.Mesh.PrimitiveAudit)

local sampleWorld = r.Instance.new("Folder")
local part = r.Instance.new("Part")
part.Name = "Unbaked wall"
part.Size = r.Vector3.new(0.2, 5, 4)
part.Position = r.Vector3.new(4, 5, 6)
part.Transparency = 0
part.LocalTransparencyModifier = 0
part.Parent = sampleWorld
assert(audit.area(sampleWorld, part, false) == nil, "20 square studs is allowed")
part.Size = r.Vector3.new(0.2, 6, 4)
assert(audit.area(sampleWorld, part, false) == 24, "A vertical wall must be audited")
part.Transparency = 0.6
assert(not audit.area(sampleWorld, part, false), "0.6 is outside the visibility cutoff")
part.Transparency = 0.5
part.LocalTransparencyModifier = 0.3
assert(audit.area(sampleWorld, part, false) and not audit.area(sampleWorld, part, true))
part.LocalTransparencyModifier = 0
local surface = r.Instance.new("SurfaceGui")
surface.Parent = part
assert(audit.area(sampleWorld, part, true), "An arbitrary GUI cannot exempt an art primitive")

local boards = r.Instance.new("Folder")
boards.Name, boards.Parent = "Boards", sampleWorld
local face = part:Clone()
face.Name, face.Parent = "Gameplay Board", boards
face:SetAttribute("MapBoard", "Gameplay Board")
assert(not audit.area(sampleWorld, face, true), "A mapped board face is an allowed helper")

local warnings, now = {}, 0
local source = assert(loadstring(fs.readFile("src/client/Mesh/PrimitiveWarnings.luau")))
setfenv(
	source,
	setmetatable({
		game = {
			GetService = function()
				return { Shared = { Mesh = { PrimitiveAudit = audit } } }
			end,
		},
		require = function(module)
			return module
		end,
		os = {
			clock = function()
				return now
			end,
		},
		warn = function(message)
			table.insert(warnings, message)
		end,
	}, { __index = getfenv() })
)
local scan = source().watch(sampleWorld)
scan()
now += 10
scan()
assert(
	#warnings == 1 and warnings[1]:find("Unbaked wall", 1, true),
	"Expected one warning for the same primitive"
)

builder.init()
builder.start()
local world = assert(fixture.services.Workspace.World)
assert(
	world:GetAttribute("GroundMode") == "Mesh",
	"Audit requires the normal playable polygon world"
)

local groups = {}
local total = 0
for _, instance in world:GetDescendants() do
	local area = audit.area(world, instance, false)
	if area then
		local floor = math.clamp(math.floor(instance.Position.Y / 220 + 0.5) + 1, 1, 3)
		local path = string.format(
			"Floor %d | %s [%s/%s]",
			floor,
			instance:GetFullName(),
			instance.ClassName,
			instance.Material.Name
		)
		groups[path] = (groups[path] or 0) + 1
		total += 1
	end
end

local lines = {}
for path, count in groups do
	table.insert(lines, string.format("%s x%d", path, count))
end
table.sort(lines)
for _, line in lines do
	print(line)
end
print(string.format("Visible primitive audit: %d parts in %d groups", total, #lines))
if not reportOnly then
	assert(
		total == 0,
		"Visible world primitives found. Replace with Blender meshes or hide the colliders."
	)
end
