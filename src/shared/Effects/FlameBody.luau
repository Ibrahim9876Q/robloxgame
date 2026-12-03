--!strict
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Primitives)
local Types = require(script.Parent.Parent.Types)

local FlameBody = {}

-- Underlying mesh for the free Creator Store Droplet (listing 111698098433861).
local droplet = Content.fromUri("rbxassetid://133947454247437")
local template: MeshPart?
local loading = false
local rimSize = Vector3.new(1.32, 2.49, 1.38)
local coreSize = Vector3.new(0.8, 1.73, 0.84)
local lean = CFrame.Angles(-0.045, 0, -0.105)

export type Body = { shell: BasePart, inner: BasePart, fallbackTip: BasePart? }

function FlameBody.prepare()
	if loading or not RunService:IsClient() then
		return
	end
	loading = true
	task.defer(function()
		local ok, mesh = pcall(function()
			return AssetService:CreateMeshPartAsync(droplet, {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
		end)
		if ok and mesh then
			mesh.Anchored = true
			mesh.CastShadow = false
			mesh.CanCollide = false
			mesh.CanTouch = false
			mesh.CanQuery = false
			mesh.TextureID = ""
			template = mesh
		end
	end)
end

local function geometry(
	base: MeshPart?,
	name: string,
	size: Vector3,
	frame: CFrame,
	color: Color3,
	material: Enum.Material,
	alpha: number
): BasePart
	if base then
		local part = base:Clone()
		part.Name = name
		part.Size = size
		part.CFrame = frame
		part.Material = material
		part.Color = color
		part.Transparency = alpha
		return part
	end
	local part = Fx.part(name, size, frame, color, alpha)
	part.Shape = Enum.PartType.Ball
	part.Material = material
	return part
end

function FlameBody.applyColors(body: Body, def: Types.EssenceTierDef, rainbow: Color3?)
	local tier = def.index
	local tint = rainbow or def.color
	local shell = tint:Lerp(Color3.new(), 0.31)
	local core = tint:Lerp(Fx.white, 0.38)
	if tier == 1 then
		shell = def.accent:Lerp(Color3.fromRGB(123, 115, 202), 0.6)
		core = Color3.fromRGB(225, 235, 255)
	elseif tier == 8 then
		shell = def.color:Lerp(Color3.fromRGB(9, 67, 104), 0.26)
		core = def.accent
	elseif tier == 9 and not rainbow then
		shell = Color3.fromRGB(131, 99, 230)
		core = Color3.fromRGB(187, 241, 255)
	end
	body.shell.Color = shell
	body.inner.Color = core
	if body.fallbackTip then
		body.fallbackTip.Color = shell
	end
end

function FlameBody.create(model: Model, def: Types.EssenceTierDef): Body
	FlameBody.prepare()
	local base = template
	local form = CFrame.new(0, 0.57, 0) * lean
	local shell = geometry(
		base,
		"FlameRim",
		if base then rimSize else Vector3.new(1.32, 1.32, 1.38),
		if base then form else CFrame.new(0, 0.02, 0),
		def.accent,
		Enum.Material.Neon,
		if def.index == 8 then 0.7 else 0.43
	)
	local inner = geometry(
		base,
		"BrightCore",
		if base then coreSize else Vector3.new(0.79, 1.32, 0.84),
		CFrame.new(-0.034, if base then 0.29 else 0.07, 0.02) * lean,
		def.color,
		if def.index == 8 then Enum.Material.SmoothPlastic else Enum.Material.Neon,
		0.03
	)
	shell.PivotOffset = shell.CFrame:Inverse()
	shell.Parent = model
	inner.Parent = model
	model.PrimaryPart = shell
	local fallbackTip: BasePart?
	if not base then
		local tip = geometry(
			nil,
			"FlameTip",
			Vector3.new(0.69, 1.87, 0.7),
			CFrame.new(0.085, 0.76, 0) * lean,
			def.accent,
			Enum.Material.Neon,
			0.32
		)
		tip.Parent = model
		fallbackTip = tip
	end
	local body = { shell = shell, inner = inner, fallbackTip = fallbackTip }
	FlameBody.applyColors(body, def, nil)
	return body
end

return FlameBody
