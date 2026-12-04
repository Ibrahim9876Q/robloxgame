--!strict
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Codec = require("../../src/shared/Mesh/PackedMesh")
local Format = require("../../src/shared/Mesh/MeshFormat")
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function decodeBase64(encoded: string): string
	local chunks = {}
	local function sextet(index: number): number
		local char = encoded:sub(index, index)
		return if char == "=" then 0 else assert(alphabet:find(char, 1, true)) - 1
	end
	for i = 1, #encoded, 4 do
		local a, b, c, d = sextet(i), sextet(i + 1), sextet(i + 2), sextet(i + 3)
		chunks[#chunks + 1] = string.char(a * 4 + math.floor(b / 16))
			.. (if encoded:sub(i + 2, i + 2) == "="
				then ""
				else string.char(b % 16 * 16 + math.floor(c / 4)))
			.. (if encoded:sub(i + 3, i + 3) == "=" then "" else string.char(c % 4 * 64 + d))
	end
	return table.concat(chunks)
end

local function unzip(encoded: string): buffer
	local compressed = decodeBase64(encoded)
	local frame = buffer.fromstring(compressed)
	assert(bit32.band(buffer.readu8(frame, 4), 0xE0) == 0xA0, "Expected a known-size Zstd segment")
	local size = buffer.readu32(frame, 5)
	local decoded = buffer.fromstring(serde.decompress("zstd", compressed))
	assert(buffer.len(decoded) == size and size <= 256 * 1024)
	return decoded
end

local function equal(left: { number }?, right: { number }?)
	if not left or not right then
		assert(left == right)
		return
	end
	assert(#left == #right)
	for i, value in left do
		assert(right[i] == value)
	end
end

local mesh = "src/shared/Mesh"
local bounds = require("../../src/shared/Mesh/WorldMeshBounds")
local sourceDirectories: { [string]: string } = {
	map = "src/server/World/MapMesh/Data",
	trees = "assets/vfx-src/trees/mesh-data/trees",
	propkit = "assets/vfx-src/trees/mesh-data/propkit",
	paths12 = "assets/vfx-src/paths12/mesh-data",
	props12 = "assets/vfx-src/props12/mesh-data",
}
local count, originalCount = 0, 0
for group, source in sourceDirectories do
	local packedDirectory = mesh .. "/WorldData/" .. group
	local phase12 = group == "paths12" or group == "props12"
	if phase12 and not fs.isDir(source) and not fs.isDir(packedDirectory) then
		continue
	end
	for _, file in fs.readDir(packedDirectory) do
		local name = assert(file:match("^(.*)%.luau$"))
		local packed = assert(loadstring(fs.readFile(packedDirectory .. "/" .. file)))()
		local decoded = Codec.decode(unzip(packed))
		local baked = assert(loadstring(fs.readFile(source .. "/" .. file)))()
		assert(decoded.quantum == baked.quantum and decoded.flatShaded == (group == "map"))
		equal(decoded.vertices, baked.vertices)
		equal(decoded.indices, baked.indices)
		equal(decoded.colors, baked.colors)
		equal(decoded.vertexColors, baked.vertexColors)
		equal(decoded.faceColors, baked.faceColors)
		local lo, hi = Format.bounds(decoded)
		local placement = assert(bounds[group .. "/" .. name])
		for axis = 1, 3 do
			assert(math.abs((lo[axis] + hi[axis]) / 2 - placement[axis]) < 0.00001)
			assert(math.abs(hi[axis] - lo[axis] - placement[axis + 3]) < 0.00001)
			assert(placement[axis + 6] == (if baked.origin then baked.origin[axis] else 0))
		end
		count += 1
		if not phase12 then
			originalCount += 1
		end
	end
	if phase12 then
		for _, file in fs.readDir(source) do
			if file:match("^[%w_]+%.luau$") then
				assert(fs.isFile(packedDirectory .. "/" .. file), "Missing packed module " .. file)
			end
		end
	end
end

local function bytes(path: string): number
	local total = 0
	for _, filename in fs.readDir(path) do
		local child = path .. "/" .. filename
		total += if fs.isDir(child) then bytes(child) else #fs.readFile(child)
	end
	return total
end
local size = bytes(mesh)
-- Round 2 adds the upper-floor landmarks and structural kit to the replicated source.
local sourceLimit = 2_125_000
assert(
	originalCount == 60 and size <= sourceLimit,
	string.format("Packed mesh budget exceeded: %d assets, %d bytes", count, size)
)
assert(not pcall(Codec.decode, buffer.create(19)), "Malformed container was accepted")

local name = "floor1_surface01"
local source = assert(loadstring(fs.readFile("src/client/Mesh/Presentation.luau"), "=Presentation"))
local packed = assert(loadstring(fs.readFile(mesh .. "/WorldData/map/" .. name .. ".luau")))()
local module = {
	IsA = function(_, className: string)
		return className == "ModuleScript"
	end,
}
local folder = {
	FindFirstChild = function(_, key: string)
		return if key == name then module else nil
	end,
}
local world = {
	FindFirstChild = function(_, key: string)
		return if key == "map" then folder else nil
	end,
}
local seen, released = nil, false
local template = {}
local fakeBuilder = {
	part = function(data, options)
		assert(
			options.name == "map/" .. name and options.priority == "map" and not options.canCollide
		)
		Format.bounds(data)
		seen = data
		return template
	end,
	release = function(data)
		assert(data == seen)
		released = true
	end,
}
local services = {
	CollectionService = {},
	ReplicatedStorage = {
		Shared = { Mesh = { BakedMesh = fakeBuilder, PackedMesh = Codec, WorldData = world } },
	},
	EncodingService = {
		Base64Decode = function(_, input: buffer)
			return buffer.fromstring(decodeBase64(buffer.tostring(input)))
		end,
		GetDecompressedBufferSize = function(_, input: buffer, algorithm: string)
			assert(algorithm == "zstd")
			return buffer.readu32(input, 5)
		end,
		DecompressBuffer = function(_, input: buffer, algorithm: string)
			return buffer.fromstring(serde.decompress(algorithm, buffer.tostring(input)))
		end,
	},
}
local globals = getfenv()
setfenv(
	source,
	setmetatable({
		game = {
			GetService = function(_, service)
				return assert(services[service])
			end,
		},
		Enum = { CompressionAlgorithm = { Zstd = "zstd" } },
		Color3 = {
			new = function()
				return {}
			end,
		},
		require = function(request)
			return if request == module then packed else request
		end,
	}, { __index = globals })
)
local renderer = source()
assert(renderer.load("map/" .. name) == template and released)
assert(renderer.load("map/unknown_chunk") == nil)

print(
	string.format(
		"Packed mesh round trip: %d assets matched, %d replicated source bytes",
		count,
		size
	)
)
