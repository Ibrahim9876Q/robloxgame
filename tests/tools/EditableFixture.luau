--!strict

local r = require("@lune/roblox")
local Fixture = {}

function Fixture.make(new, disabled: boolean)
	local available = 0
	local baked = 0
	local failAfter: number? = nil
	local denied = 0
	local requests = 0
	local assets = {}
	function assets:CreateEditableMesh()
		requests += 1
		if denied > 0 then
			denied -= 1
			return nil
		end
		if disabled or (failAfter and baked >= failAfter) then
			return nil
		end
		available += 1
		assert(available == 1, "More than one EditableMesh allocated at a time")
		local mesh = { vertices = {}, indices = {}, colors = {}, faces = {}, normals = {} }
		function mesh:AddVertex(position)
			table.insert(self.vertices, position)
			return #self.vertices
		end
		function mesh:AddTriangle(a, b, c)
			assert(self.vertices[a] and self.vertices[b] and self.vertices[c])
			table.insert(self.indices, a)
			table.insert(self.indices, b)
			table.insert(self.indices, c)
			return #self.indices / 3
		end
		function mesh:AddColor(color, alpha)
			assert(alpha == 1)
			table.insert(self.colors, color)
			return #self.colors
		end
		function mesh:SetFaceColors(face, ids)
			assert(self.colors[ids[1]] and self.colors[ids[2]] and self.colors[ids[3]])
			self.faces[face] = ids
		end
		function mesh:AddNormal(normal)
			table.insert(self.normals, normal)
			return #self.normals
		end
		function mesh:SetFaceNormals(face, ids)
			assert(face <= #self.indices / 3 and self.normals[ids[1]])
		end
		function mesh:RemoveUnused() end
		function mesh:Destroy()
			available -= 1
		end
		return mesh
	end
	function assets:CreateDataModelContentAsync(mesh)
		assert(#mesh.faces == #mesh.indices / 3, "Uncolored polygon face")
		return "Success", mesh
	end
	function assets:CreateMeshPartAsync(mesh, options)
		assert(available == 0, "EditableMesh must be released after snapshotting")
		assert(options.RenderFidelity == r.Enum.RenderFidelity.Precise)
		local part = new("MeshPart")
		local low, high = r.Vector3.one * math.huge, -r.Vector3.one * math.huge
		for _, vertex in mesh.vertices do
			low, high = low:Min(vertex), high:Max(vertex)
		end
		part.Size = high - low
		part.MeshGeometry = mesh
		part.CollisionFidelity = options.CollisionFidelity
		baked += 1
		return part
	end
	local models = {}
	local function sample(model, point): number?
		local sampler = models[model]
		if not sampler then
			local cells = { {}, {}, {} }
			local width = 23
			for _, part in model:GetChildren() do
				if part.CanCollide then
					assert(part.ClassName == "Part")
					local frame, half = part.CFrame, part.Size / 2
					local grid = cells[part:GetAttribute("Floor")]
					local low, high = r.Vector3.one * math.huge, -r.Vector3.one * math.huge
					for _, x in { -half.X, half.X } do
						for _, y in { -half.Y, half.Y } do
							for _, z in { -half.Z, half.Z } do
								local corner = frame * r.Vector3.new(x, y, z)
								low, high = low:Min(corner), high:Max(corner)
							end
						end
					end
					local box = { frame, half }
					for x = math.floor(low.X / width), math.floor(high.X / width) do
						local row = grid[x] or {}
						grid[x] = row
						for z = math.floor(low.Z / width), math.floor(high.Z / width) do
							local cell = row[z] or {}
							row[z] = cell
							table.insert(cell, box)
						end
					end
				end
			end
			sampler = function(floor, position)
				local row = cells[floor][math.floor(position.X / width)]
				local best = nil
				for _, box in (row and row[math.floor(position.Z / width)]) or {} do
					local frame, half = box[1], box[2]
					local origin = frame:PointToObjectSpace(position)
					local ray = frame:VectorToObjectSpace(r.Vector3.yAxis)
					for axis = 1, 3 do
						local speed = if axis == 1 then ray.X elseif axis == 2 then ray.Y else ray.Z
						if math.abs(speed) < 1e-6 then
							continue
						end
						local at = if axis == 1
							then origin.X
							elseif axis == 2 then origin.Y
							else origin.Z
						local edge = if axis == 1
							then half.X
							elseif axis == 2 then half.Y
							else half.Z
						local distance = (math.sign(speed) * edge - at) / speed
						local hit = origin + ray * distance
						if
							math.abs(hit.X) <= half.X + 0.0001
							and math.abs(hit.Y) <= half.Y + 0.0001
							and math.abs(hit.Z) <= half.Z + 0.0001
						then
							best = math.max(best or -math.huge, position.Y + distance)
						end
					end
				end
				return best
			end
			models[model] = sampler
		end
		local floor = math.clamp(math.round(point.Y / 220) + 1, 1, 3)
		return sampler(floor, point)
	end
	return {
		assets = assets,
		sample = sample,
		stats = function()
			return baked, available, requests
		end,
		failAfter = function(count)
			failAfter = count
		end,
		deny = function(count)
			denied = count
		end,
	}
end

return Fixture
