--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BakedTrees = require(script.Parent.BakedTrees)
local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local Trees = {}
export type Profile = "garden" | "hero" | "sapling"
type SwirlOptions = {
	radius: number?,
	height: number?,
	offset: Vector3?,
	speed: number?,
	ribbons: number?,
	distance: number?,
}
type SwirlModule = { attach: (BasePart, Color3, SwirlOptions?) -> (() -> ())? }
local variants = {
	{ height = 0.80, spread = 1.10, bend = 1.05, lift = 0.22 },
	{ height = 0.99, spread = 0.78, bend = 0.84, lift = 1.43 },
	{ height = 1.13, spread = 0.96, bend = 1.24, lift = 0.74 },
	{ height = 1.25, spread = 1.08, bend = 1.60, lift = 1.04 },
}

local swirl: SwirlModule? = nil
local effects = ReplicatedStorage.Shared:FindFirstChild("Effects")
local swirlModule = effects and effects:FindFirstChild("Swirl")
if swirlModule and swirlModule:IsA("ModuleScript") then
	local ok, result = pcall(require, swirlModule)
	if ok and type(result) == "table" and type(result.attach) == "function" then
		swirl = result :: SwirlModule
	else
		warn("[Decor] Swirl module failed to load; using tree motes")
	end
end

local function attachFallback(
	trunk: BasePart,
	model: Model,
	frame: CFrame,
	scale: number,
	color: Color3
)
	for index = 1, 2 do
		local angle = index * 2.35
		local center = frame:PointToWorldSpace(Vector3.new(0, 2.8 + index * 1.6, 0) * scale)
		local offset = Vector3.new(math.cos(angle) * 2.05, 0, math.sin(angle) * 2.05) * scale
		local mote = Geometry.part(
			model,
			"Swirl Mote",
			Vector3.one * (0.24 * scale),
			CFrame.new(center + offset),
			Enum.Material.Neon,
			color,
			Enum.PartType.Ball
		)
		local top = Instance.new("Attachment")
		top.Position = Vector3.yAxis * (0.08 * scale)
		top.Parent = mote
		local bottom = Instance.new("Attachment")
		bottom.Position = -top.Position
		bottom.Parent = mote
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.48))
		trail.Transparency = NumberSequence.new(0.26, 1)
		trail.Lifetime, trail.MinLength, trail.FaceCamera = 0.8, 0.04, true
		trail.Enabled = false
		trail.Parent = mote
		mote:SetAttribute("OrbitCenter", center)
		CollectionService:AddTag(mote, "DecorTreeMote")
	end
	trunk:SetAttribute("DecorFallbackSwirl", true)
end

local function attachSwirl(
	trunk: BasePart,
	model: Model,
	frame: CFrame,
	center: Vector3,
	color: Color3,
	scale: number,
	spread: number,
	height: number,
	bend: number,
	hero: boolean
)
	if not swirl then
		attachFallback(trunk, model, frame, scale, color)
		return
	end
	local cleanup = swirl.attach(trunk, color, {
		radius = (if hero then 2.72 else 2.18) * spread,
		height = 7.15 * height,
		offset = trunk.CFrame:PointToObjectSpace(center),
		speed = 0.48 + 0.055 * (bend - 0.8),
		distance = if hero then 202 else 148,
	})
	if cleanup then
		model.Destroying:Once(cleanup)
	end
end

function Trees.make(
	frame: CFrame,
	themeId: string,
	size: number?,
	themeOverride: Themes.Theme?,
	profile: Profile?
): Model
	local theme = themeOverride or Themes.get(themeId)
	local rng = Random.new(Geometry.seed(frame.Position))
	local variantIndex = math.floor(rng:NextNumber(0, #variants)) + 1
	local hero, sapling = profile == "hero", profile == "sapling"
	local detailed = hero and swirl ~= nil
	local variant = variants[if hero then math.max(3, variantIndex) else variantIndex]
	local scale = (size or 1) * rng:NextNumber(0.92, 1.08)
	local height = scale * variant.height * (if hero then 1.14 else 1)
	local spread = scale * variant.spread
	local bend = variant.bend
	local pose = frame * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local model = Geometry.model(
		theme.name .. (if hero then " Hero Tree" elseif sapling then " Sapling" else " Tree"),
		pose
	)
	model:SetAttribute("MapProp", true)
	model:SetAttribute("DecorTree", true)
	model:SetAttribute("TreeProfile", profile or "garden")
	model:SetAttribute("TreeVariant", table.find(variants, variant))
	local meshTrunk =
		BakedTrees.make(model, pose, theme, scale, rng:NextInteger(1, 3), hero, sapling)
	if meshTrunk then
		attachSwirl(
			meshTrunk,
			model,
			pose,
			pose:PointToWorldSpace(Vector3.yAxis * (4.10 * scale)),
			theme.glow,
			scale,
			scale,
			scale,
			bend,
			hero
		)
		return model
	end
	local function point(x: number, y: number, z: number): Vector3
		return pose:PointToWorldSpace(Vector3.new(x * spread, y * height, z * spread))
	end
	local pos0, pos1 = point(0, -0.22, 0), point(0.26 * bend, 2.95, 0.12)
	local pos2, pos3 = point(-0.55 * bend, 5.55, 0.08), point(0.54 * bend, 8.36, -0.31)
	local wood = if theme.canopy == "crystal" then Enum.Material.Slate else Enum.Material.Wood
	local trunkEnd = pos1 + Vector3.yAxis * (0.27 * scale)
	local trunkUp = (trunkEnd - pos0).Unit
	local trunkBack = pose.RightVector:Cross(trunkUp).Unit
	local trunkFrame =
		CFrame.fromMatrix(pos0:Lerp(trunkEnd, 0.5), trunkUp:Cross(trunkBack), trunkUp, trunkBack)
	local trunk = Geometry.part(
		model,
		"Rooted Trunk",
		Vector3.new(1.52 * scale, (trunkEnd - pos0).Magnitude, 1.43 * scale),
		trunkFrame,
		wood,
		theme.bark
	)
	Geometry.footing(trunk)
	Geometry.stroke(
		model,
		"Trunk Bend",
		pos1,
		if detailed then pos2 + Vector3.yAxis * (0.24 * scale) else pos3,
		1.31 * scale,
		1.19 * scale,
		wood,
		theme.bark,
		true
	)
	if detailed then
		Geometry.stroke(
			model,
			"Canopy Stem",
			pos2,
			pos3,
			0.98 * scale,
			0.9 * scale,
			wood,
			theme.bark,
			true
		)
	end
	for _, side in { -1, 1 } do
		if sapling and side == 1 then
			continue
		end
		if detailed or side == -1 then
			Geometry.stroke(
				model,
				"Root",
				point(0, 0.83, 0),
				point(side * 2.12, 0.05, side * 0.87),
				0.74 * scale,
				0.54 * scale,
				wood,
				theme.bark,
				true
			)
		end
		local branch =
			point(side * (2.74 + side * 0.32), 7.8 + variant.lift * side * 0.7, side * 1.03)
		local lamp = branch - pose.UpVector * ((if hero then 1.14 else 0.46) * height)
		if hero and side == -1 then
			Geometry.stroke(
				model,
				"Branch",
				pos1:Lerp(pos2, if side < 0 then 0.7 else 1),
				branch,
				0.7 * scale,
				0.69 * scale,
				wood,
				theme.bark,
				true
			)
		end
		if hero then
			Geometry.stroke(
				model,
				"Lantern Cord",
				branch,
				lamp,
				0.1 * scale,
				0.1 * scale,
				wood,
				theme.bark
			)
		end
		Geometry.part(
			model,
			if hero then "Hanging Lantern" else "Luminous Fruit",
			(if hero then Vector3.new(0.74, 1.18, 0.74) else Vector3.new(0.67, 1.11, 0.67)) * scale,
			CFrame.new(lamp) * pose.Rotation * CFrame.Angles(0, math.pi / 4, side * 0.09),
			Enum.Material.Neon,
			if side < 0 then theme.glow else theme.glow:Lerp(theme.tip, 0.32),
			if hero then Enum.PartType.Block else Enum.PartType.Ball
		)
	end
	local crystal = theme.canopy == "crystal" or theme.canopy == "spire"
	for index = -1, 1 do
		if sapling and index == 1 then
			continue
		end
		local middle = index == 0
		local canopyHeight = if middle
			then 9.56 + variant.lift * 0.32
			else 8.21 + index * variant.lift * 0.67
		local canopyCenter =
			point(index * (2.49 + variant.lift * 0.2) + 0.34 * bend, canopyHeight, index * 1.14)
		local material = if crystal then Enum.Material.Glacier else Enum.Material.SmoothPlastic
		local shape = if crystal then Enum.PartType.Wedge else Enum.PartType.Ball
		local canopySize = if theme.canopy == "blossom"
			then Vector3.new(6.55, 4.16, 6.2)
			elseif theme.canopy == "fan" then Vector3.new(6.65, 3.38, 6.05)
			elseif theme.canopy == "spire" then Vector3.new(4.1, 6.8, 5.1)
			else Vector3.new(5.31, 5.9, 5.8)
		local crown = Geometry.part(
			model,
			if crystal then "Faceted Crown" else "Canopy",
			canopySize
				* Vector3.new(spread, height, spread)
				* (if middle then 1.12 else 1 - index * 0.075),
			CFrame.new(canopyCenter)
				* pose.Rotation
				* CFrame.Angles(
					0.13 * index,
					index * 0.72 + rng:NextNumber(-0.27, 0.27),
					index * (if crystal then 0.34 else 0.15)
				),
			material,
			theme.leaf:Lerp(theme.tip, if middle then 0.69 else 0.23 + index * 0.12),
			shape
		)
		if middle and hero then
			local crest = crown.CFrame
				* CFrame.new(0.07 * crown.Size.X, crown.Size.Y * 0.43, -crown.Size.Z * 0.04)
			Geometry.part(
				model,
				"Glowing Crown",
				crown.Size * Vector3.new(0.55, 0.31, 0.46),
				crest,
				Enum.Material.Neon,
				theme.leaf:Lerp(theme.glow, 0.37),
				shape
			)
		end
	end
	attachSwirl(trunk, model, pose, point(0, 4.3, 0), theme.glow, scale, spread, height, bend, hero)
	return model
end

return Trees
