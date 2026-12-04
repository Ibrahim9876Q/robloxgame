--!strict

export type Data = {
	version: number?,
	origin: { number }?,
	quantum: number,
	vertices: { number },
	indices: { number },
	colors: { number },
	vertexColors: { number }?,
	faceColors: { number }?,
	flatShaded: boolean?,
	collidable: boolean?,
	emissive: boolean?,
}

local Format = {}

local function finite(n: number): boolean
	return type(n) == "number" and n > -math.huge and n < math.huge
end

local function integer(n: number): boolean
	return finite(n) and n % 1 == 0
end

local function references(values: { number }, length: number, upper: number)
	assert(#values == length, "Wrong mesh reference count")
	for _, value in values do
		assert(integer(value) and value >= 1 and value <= upper, "Mesh reference out of bounds")
	end
end

function Format.bounds(data: Data): ({ number }, { number })
	assert(data.version == nil or data.version == 1, "Unknown baked mesh version")
	assert(finite(data.quantum) and data.quantum > 0, "Invalid mesh quantum")
	if data.origin then
		assert(#data.origin == 3, "Invalid mesh origin")
		for _, value in data.origin do
			assert(finite(value), "Invalid mesh origin coordinate")
		end
	end

	local vertices, indices, colors = data.vertices, data.indices, data.colors
	assert(#vertices >= 9 and #vertices % 3 == 0, "Invalid mesh vertices")
	assert(#indices >= 3 and #indices % 3 == 0 and #indices <= 15000, "Invalid mesh triangles")
	references(indices, #indices, #vertices / 3)
	local vertexColors, faceColors = data.vertexColors, data.faceColors
	assert((vertexColors == nil) ~= (faceColors == nil), "Baked meshes need one color mapping")
	for _, value in colors do
		assert(integer(value) and value >= 0 and value <= 0xFFFFFF, "Invalid palette color")
	end
	if vertexColors then
		references(vertexColors, #vertices / 3, #colors)
	elseif faceColors then
		references(faceColors, #indices / 3, #colors)
	end

	local low = { math.huge, math.huge, math.huge }
	local high = { -math.huge, -math.huge, -math.huge }
	for i, value in vertices do
		assert(integer(value) and finite(value * data.quantum), "Invalid quantized coordinate")
		local axis = (i - 1) % 3 + 1
		low[axis] = math.min(low[axis], value)
		high[axis] = math.max(high[axis], value)
	end
	for axis = 1, 3 do
		low[axis] *= data.quantum
		high[axis] *= data.quantum
	end
	return low, high
end

function Format.triangleColors(data: Data, i: number): (number, number, number)
	local vertexColors = data.vertexColors
	if vertexColors then
		return vertexColors[data.indices[i]],
			vertexColors[data.indices[i + 1]],
			vertexColors[data.indices[i + 2]]
	end
	local id = assert(data.faceColors)[(i + 2) / 3]
	return id, id, id
end

return Format
