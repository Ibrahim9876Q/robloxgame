--!strict

local Shared = game:GetService("ReplicatedStorage").Shared
local Placement = require(Shared.Mesh.BakedPlacement)
local Collision = require(script.CollisionParts)
local Data = require(script.MeshData)

local MapMesh = {}
export type Result = {
	model: Model,
	height: Data.Height,
	physics: Collision.Probe,
	triangles: number,
	collisionTiles: number,
	collisionParts: number,
}
export type Validate = (Model, Data.Height, Collision.Probe) -> ()

local function read(folder: Instance): ({ Data.Chunk }, number)
	local modules = folder:GetChildren()
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	local chunks: { Data.Chunk } = {}
	local present = {}
	local triangles = 0
	for _, module in modules do
		local floor = module.Name:match("^floor([123])_[%w_]+$")
		if not floor or not module:IsA("ModuleScript") then
			continue
		end
		local loaded, definition = pcall(require, module)
		assert(loaded, tostring(definition))
		local chunk = Data.decode(module.Name, definition)
		assert(chunk.floor == tonumber(floor), module.Name .. " points to the wrong floor")
		triangles += #chunk.indices / 3
		assert(triangles <= Data.totalLimit, "MapMesh triangle budget exceeded")
		table.insert(chunks, chunk)
		if chunk.collidable then
			present[chunk.floor] = true
		end
	end
	assert(present[1] and present[2] and present[3], "Blender data is missing a walkable floor")
	return chunks, triangles
end

function MapMesh.tryBuild(validate: Validate): (Result?, string?)
	local folder = script:FindFirstChild("Data")
	local physicsFolder = script:FindFirstChild("Collision")
	if not folder or not physicsFolder then
		return nil, "No polygon data"
	end
	local model = Instance.new("Model")
	model.Name = "MapMesh"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local ok, result = pcall(function(): Result
		local decodeStart = os.clock()
		local chunks, triangles = read(folder)
		local height = Data.heightSampler(chunks)
		model:SetAttribute("DecodeMs", math.round((os.clock() - decodeStart) * 1000))

		local physicsStart = os.clock()
		local collision = Collision.build(physicsFolder, model)
		model:SetAttribute("PhysicsMs", math.round((os.clock() - physicsStart) * 1000))
		local clearanceStart = os.clock()
		validate(model, height, collision.heightAt)
		model:SetAttribute("ClearanceMs", math.round((os.clock() - clearanceStart) * 1000))

		for _, chunk in chunks do
			local options: Placement.Props = {
				name = chunk.name,
				parent = model,
				floor = chunk.floor,
			}
			local anchor = assert(
				Placement.place("map/" .. chunk.name, options),
				"could not place map visual " .. chunk.name
			)
			anchor:SetAttribute("MapMeshChunk", true)
			anchor:SetAttribute("Floor", chunk.floor)
			anchor:SetAttribute("Triangles", #chunk.indices / 3)
		end
		return {
			model = model,
			height = height,
			physics = collision.heightAt,
			triangles = triangles,
			collisionTiles = collision.tiles,
			collisionParts = collision.parts,
		}
	end)
	if not ok then
		model:Destroy()
		return nil, tostring(result)
	end
	return result, nil
end

return MapMesh
