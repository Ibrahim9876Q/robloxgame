--!strict
local RunService = game:GetService("RunService")

local Mesh = script.Parent.Parent.Mesh
local BakedMesh = require(Mesh.BakedMesh)
local vfx = Mesh.Data.vfx

local BlenderVfx = {}
export type Asset =
	"demon"
	| "celestial"
	| "celestial_planet"
	| "abyssal_disk"
	| "abyssal_core"
	| "prism"
	| "solar"
	| "arcanist"
	| "wanderer"
	| "tree_ribbon"
	| "shockwave"
	| "burst_shard"
export type Piece = { part: MeshPart, size: Vector3, pivotOffset: Vector3 }

local load: { [Asset]: () -> BakedMesh.Data } = {
	demon = function()
		return require(vfx.demon)
	end,
	celestial = function()
		return require(vfx.celestial)
	end,
	celestial_planet = function()
		return require(vfx.celestial_planet)
	end,
	abyssal_disk = function()
		return require(vfx.abyssal_disk)
	end,
	abyssal_core = function()
		return require(vfx.abyssal_core)
	end,
	prism = function()
		return require(vfx.prism)
	end,
	solar = function()
		return require(vfx.solar)
	end,
	arcanist = function()
		return require(vfx.arcanist)
	end,
	wanderer = function()
		return require(vfx.wanderer)
	end,
	tree_ribbon = function()
		return require(vfx.tree_ribbon)
	end,
	shockwave = function()
		return require(vfx.shockwave)
	end,
	burst_shard = function()
		return require(vfx.burst_shard)
	end,
}

local templates: { [Asset]: MeshPart? } = {}
local attempted: { [Asset]: boolean } = {}
local loaded = Instance.new("BindableEvent")
BlenderVfx.loaded = loaded.Event

function BlenderVfx.ready(asset: Asset): boolean
	if not attempted[asset] and RunService:IsClient() then
		attempted[asset] = true
		task.defer(function()
			if not BakedMesh.available() then
				loaded:Fire(asset)
				return
			end
			local props: BakedMesh.Props = { name = asset, doubleSided = true }
			local part = BakedMesh.part(load[asset](), props)
			if part then
				templates[asset] = part
			end
			loaded:Fire(asset)
		end)
	end
	return templates[asset] ~= nil
end

function BlenderVfx.clone(asset: Asset): Piece?
	if not BlenderVfx.ready(asset) then
		return nil
	end
	local reference = templates[asset]
	if not reference then
		return nil
	end
	local part = reference:Clone()
	return { part = part, size = part.Size, pivotOffset = part.PivotOffset.Position }
end

function BlenderVfx.resize(piece: Piece, scale: Vector3)
	local size = piece.size * scale
	piece.part.Size = size:Max(Vector3.one * 0.05)
	piece.part.PivotOffset = CFrame.new(piece.pivotOffset * scale)
end

return BlenderVfx
