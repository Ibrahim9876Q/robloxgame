--!strict

local fs = require("@lune/fs")
local process = require("@lune/process")
local r = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")

local workspace = fixture.services.Workspace
local tags = fixture.services.CollectionService
local shared = fixture.services.ReplicatedStorage.Shared
local meshBounds = fixture.load(shared.Mesh.WorldMeshBounds)
local Layout = fixture.load(fixture.worldModules.Layout)
local slots = Layout.boardSlots()
local builder = fixture.load(fixture.systems.WorldBuilder)
builder.init()
builder.start()
local world = assert(workspace:FindFirstChild("World"))
local globals = getfenv()

local function clientModule(path: string, services)
	local source = assert(loadstring(fs.readFile(path), "=" .. path))
	setfenv(
		source,
		setmetatable({
			game = {
				GetService = function(_, service)
					return assert(services[service], service)
				end,
			},
		}, {
			__index = function(_, key)
				return r[key] or globals[key]
			end,
		})
	)
	return source()
end

local audit = clientModule("src/client/Mesh/PlacementAudit.luau", {})
local rows = { "floor,category,sign,asset,x,y,z" }
local seen = {}
local counts: { [string]: number } = {}

local function samePose(a: CFrame, b: CFrame, name: string)
	assert((a.Position - b.Position).Magnitude < 0.002, name .. " position differs")
	assert((a.LookVector - b.LookVector).Magnitude < 0.0001, name .. " facing differs")
	assert((a.UpVector - b.UpVector).Magnitude < 0.0001, name .. " up axis differs")
end

local function proxyPose(anchor, pose: CFrame, key: string)
	assert(anchor:GetAttribute("BakedMesh") == key, anchor:GetFullName())
	samePose(anchor.CFrame * anchor.PivotOffset, pose, anchor:GetFullName())
	local bound = assert(meshBounds[key])
	local scale = anchor.Size / r.Vector3.new(bound[4], bound[5], bound[6])
	local center = pose * r.CFrame.new(r.Vector3.new(bound[1], bound[2], bound[3]) * scale)
	samePose(anchor.CFrame, center, anchor:GetFullName())
end

local feet, terraces = 0, 0
for _, part in world:GetDescendants() do
	if part.Name == "Board Retaining Foot" then
		local plinth = assert(part.Parent)
		local art =
			assert(plinth:FindFirstChild("Baked Board Retaining Foot"), plinth:GetFullName())
		assert(part.Transparency == 1 and part.CanCollide and part.CanQuery)
		proxyPose(
			art,
			part.CFrame * r.CFrame.new(0, part.Size.Y / 2, 0),
			"paths12/board_retaining_foot"
		)
		feet += 1
	elseif part.Name == "District Approach" then
		local walls, meshes = {}, {}
		for _, child in part:GetChildren() do
			if child.Name == "Terrace Retaining Wall" or child.Name == "Terrace Coping" then
				assert(child.Transparency == 1)
				if child.Name == "Terrace Retaining Wall" then
					table.insert(walls, child)
				end
			elseif child:GetAttribute("BakedMesh") == "paths12/terrace_wall" then
				table.insert(meshes, child)
			end
		end
		assert(#walls == #meshes, part:GetFullName())
		for index, wall in walls do
			proxyPose(meshes[index], wall.CFrame * r.CFrame.new(0, 1.31, 0), "paths12/terrace_wall")
			terraces += 1
		end
	end
end
assert(feet > 0 and terraces > 0, "Missing baked retaining feet or terraces")

for _, frame in world:GetDescendants() do
	if frame.Name ~= "BoardFrame" or not frame:IsA("Model") then
		continue
	end
	local face = assert(frame.Parent)
	local parent = assert(face.Parent)
	local site = face:GetAttribute("MapBoard")
	local isGate = type(site) == "string" and site:sub(1, 5) == "Gate/"
	local category = if isGate
		then "gates"
		elseif face.Name == "Lift Destination" then "lifts"
		elseif face.Name == "Altar Name" then "altars"
		elseif site and site:match("^floor%d+$") then "directories"
		elseif parent == world.Boards then "boards"
		elseif parent == world.InfoBoards then "info"
		else "geometry signs"
	local floor = face:GetAttribute("Floor") or math.floor(face.CFrame.Y / 220 + 0.5) + 1
	local facing = face.CFrame
	if site then
		samePose(facing, assert(slots[site]), site)
		assert(not seen[site], "Duplicate board site " .. site)
		seen[site] = true
	end

	local h, d = face.Size.Y / 2, face.Size.Z / 2
	local small = if h < 2.5 then 0.34 else 1
	local roof = facing * r.CFrame.new(0, h + 0.59 * small, d + 0.15 * small)
	local crest = assert(frame:FindFirstChild("District Crest"))
	assert(frame.PrimaryPart == crest, "Nested frame has no replicated primary part")
	proxyPose(assert(frame:FindFirstChild("Swept Crest Arch")), roof, "propkit/board_arch")
	proxyPose(assert(frame:FindFirstChild("Neon Crest Inlay")), roof, "propkit/board_inlay")
	proxyPose(crest, facing * r.CFrame.new(0, h + 3.15 * small, 0), "propkit/board_crest")
	local moving = if isGate then parent else frame
	if isGate then
		assert(moving.PrimaryPart == face, "Gate motion has no sign pivot")
	else
		assert(frame.BoardFace.Value == face, "Separate face cannot follow its floating frame")
	end
	assert(tags:HasTag(moving, "FloatingBoard"))

	local wings = 0
	for _, anchor in frame:GetChildren() do
		if anchor:GetAttribute("BakedMesh") then
			assert(not audit.originIssue(anchor), anchor:GetFullName())
			assert(not audit.boundsIssue(anchor), anchor:GetFullName())
			if anchor.Name == "Carved Side Wing" then
				wings += 1
				local at = facing:PointToObjectSpace(anchor.Position)
				assert(math.abs(at.X) > face.Size.X / 2 and math.abs(at.Y) < h, face:GetFullName())
			end
			local p = anchor.Position
			table.insert(
				rows,
				string.format(
					"%d,%s,%s,%s,%.3f,%.3f,%.3f",
					floor,
					category,
					face:GetFullName(),
					anchor.Name,
					p.X,
					p.Y,
					p.Z
				)
			)
		end
	end
	assert(wings == 2)
	local countKey = string.format("floor %d %s", floor, category)
	counts[countKey] = (counts[countKey] or 0) + 1
end

for site in slots do
	assert(seen[site], "Missing framed layout board " .. site)
end
for floor = 1, 3 do
	assert(
		counts[`floor {floor} gates`]
			and counts[`floor {floor} lifts`]
			and counts[`floor {floor} directories`]
	)
	local directory = assert(world.InfoBoards:FindFirstChild("floor" .. floor))
	local cap = directory:FindFirstChild("Floor Sign")
	if cap then
		samePose(cap.CFrame, directory.CFrame * r.CFrame.new(0, 9.4, 0), cap:GetFullName())
	end
end

-- Simulate the client seeing a tagged gate before its streamed Sign is present.
local gate = assert(world.Gates:FindFirstChild("pale_hollow"))
local sign = assert(gate:FindFirstChild("Sign"))
local arch = assert(sign.BoardFrame:FindFirstChild("Swept Crest Arch"))
local signRest = sign.CFrame
local archRest = arch.CFrame
local motionReads, moves = 0, 0
function gate:GetPivot()
	motionReads += 1
	return if self.PrimaryPart then self.PrimaryPart.CFrame else r.CFrame.identity
end
function gate:PivotTo(target: CFrame)
	moves += 1
	local delta = target * self:GetPivot():Inverse()
	for _, descendant in self:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CFrame = delta * descendant.CFrame
		end
	end
end
local signal = {
	Connect = function()
		return { Disconnect = function() end }
	end,
}
local clientTags = {
	GetTagged = function(_, tag)
		return if tag == "FloatingBoard" then { gate } else {}
	end,
	GetInstanceAddedSignal = function()
		return signal
	end,
	GetInstanceRemovedSignal = function()
		return signal
	end,
}
gate.PrimaryPart, sign.Parent = nil, nil
local motion = clientModule("src/shared/Effects/Atmosphere/TaggedMotion.luau", {
	Workspace = workspace,
	CollectionService = clientTags,
})
local select, update, stop = motion.track()
select(r.Vector3.zero, false)
update(1, false)
assert(motionReads == 0 and moves == 0, "Floating motion captured an empty model pivot")
sign.Parent, gate.PrimaryPart = gate, sign
select(signRest.Position, false)
update(2, false)
assert(moves == 1 and (sign.Position - signRest.Position).Magnitude < 0.5)
samePose(sign.CFrame:ToObjectSpace(arch.CFrame), signRest:ToObjectSpace(archRest), "Bobbing arch")
update(3, true)
samePose(arch.CFrame, archRest, "Reduced Effects arch")
stop()

-- Both the observed field stack and a stray frame away from the origin must warn.
arch.CFrame = r.CFrame.new(0, 5, 0)
assert(audit.originIssue(arch) and audit.boundsIssue(arch))
arch:SetAttribute("BakedAllowOrigin", true)
assert(
	not audit.originIssue(arch) and audit.boundsIssue(arch),
	"Origin allowance hid a detached frame"
)
arch:SetAttribute("BakedAllowOrigin", nil)
arch.CFrame = archRest + r.Vector3.new(100, 0, 0)
assert(not audit.originIssue(arch) and audit.boundsIssue(arch))
arch.CFrame = archRest
local proxy = arch:Clone()
assert(audit.visualIssue(arch, proxy))
proxy.Parent = arch
assert(not audit.visualIssue(arch, proxy))
proxy.CFrame += r.Vector3.new(100, 0, 0)
assert(audit.visualIssue(arch, proxy))
proxy:Destroy()

local categories = {}
for name, count in counts do
	table.insert(categories, `{name}: {count}`)
end
table.sort(categories)
print(table.concat(categories, "\n"))
print(
	`Checked {#rows - 1} baked frame anchors, a late-streamed gate and detached visual diagnostics`
)
if table.find(process.args, "--report") then
	fs.writeDir("build/phase12-agent3")
	fs.writeFile("build/phase12-agent3/frame-placements.csv", table.concat(rows, "\n") .. "\n")
end
