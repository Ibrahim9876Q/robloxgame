--!strict

local BlenderVfx = require(script.Parent.BlenderVfx)
local Fx = require(script.Parent.Primitives)

local MoonOre = {}
local rock = Color3.fromRGB(99, 89, 137)
local vein = Color3.fromRGB(205, 169, 255)

-- The anchor can be a terrain marker or a moving carry rig. Its owner controls lifetime.
function MoonOre.mount(anchor: BasePart, offset: CFrame, scale: number)
	local art = Instance.new("Folder")
	art.Name = "MoonOreArt"
	art.Parent = anchor

	local function place(part: BasePart, pivot: CFrame)
		part:PivotTo(anchor.CFrame * offset * pivot)
		Fx.weld(part, anchor)
		part.Parent = art
	end

	local function showMesh(): boolean
		local piece = BlenderVfx.clone("moon_ore")
		if not piece then
			return false
		end
		BlenderVfx.resize(piece, Vector3.one * scale)
		piece.part.Name = "Faceted Moon Ore"
		place(piece.part, CFrame.identity)
		return true
	end

	if showMesh() then
		return
	end

	-- A readable pickup during mesh hydration or on clients without EditableMesh.
	local nugget =
		Fx.part("Ore Silhouette", Vector3.new(2.4, 0.91, 1.65) * scale, CFrame.identity, rock, 0)
	nugget.Material = Enum.Material.Slate
	nugget.Shape = Enum.PartType.Ball
	place(nugget, CFrame.new(0, scale * 0.43, 0))
	local crystal = Fx.part("Ore Vein", Vector3.one * (0.63 * scale), CFrame.identity, vein, 0)
	place(crystal, CFrame.new(0.17 * scale, 0.90 * scale, 0) * CFrame.Angles(0.31, 0.66, 0.61))

	local loaded: RBXScriptConnection
	loaded = BlenderVfx.loaded:Connect(function(id: string)
		if id == "moon_ore" then
			loaded:Disconnect()
			if art.Parent and showMesh() then
				nugget:Destroy()
				crystal:Destroy()
			end
		end
	end)
	art.Destroying:Once(function()
		loaded:Disconnect()
	end)
end

return MoonOre
