--!strict

local PackedMesh = {}

function PackedMesh.decode(bytes: buffer)
	local length = buffer.len(bytes)
	assert(length >= 20 and buffer.readu32(bytes, 0) == 0x314D3342, "Invalid baked mesh header")
	local quantum = buffer.readf64(bytes, 4)
	local vertexCount = buffer.readu16(bytes, 12)
	local triangleCount = buffer.readu16(bytes, 14)
	local paletteCount = buffer.readu16(bytes, 16)
	local flags = buffer.readu8(bytes, 18)
	local byVertex = bit32.btest(flags, 1)
	local shadeCount = if byVertex then vertexCount else triangleCount
	local stride = if paletteCount > 255 then 2 else 1
	assert(
		length == 20 + 6 * (vertexCount + triangleCount) + 3 * paletteCount + stride * shadeCount,
		"Invalid baked mesh length"
	)
	local vertices: { number } = table.create(vertexCount * 3)
	local indices: { number } = table.create(triangleCount * 3)
	local colors: { number } = table.create(paletteCount)
	local shades: { number } = table.create(shadeCount)
	local offset = 20
	for i = 1, vertexCount * 3 do
		vertices[i] = buffer.readi16(bytes, offset)
		offset += 2
	end
	for i = 1, triangleCount * 3 do
		indices[i] = buffer.readu16(bytes, offset)
		offset += 2
	end
	for i = 1, paletteCount do
		colors[i] = buffer.readu8(bytes, offset) * 65536
			+ buffer.readu8(bytes, offset + 1) * 256
			+ buffer.readu8(bytes, offset + 2)
		offset += 3
	end
	for i = 1, shadeCount do
		shades[i] = if stride == 2
			then buffer.readu16(bytes, offset)
			else buffer.readu8(bytes, offset)
		offset += stride
	end
	return {
		quantum = quantum,
		vertices = vertices,
		indices = indices,
		colors = colors,
		vertexColors = if byVertex then shades else nil,
		faceColors = if byVertex then nil else shades,
		flatShaded = bit32.btest(flags, 2),
	}
end

return PackedMesh
