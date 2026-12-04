--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config)
local Assets = require(script.Parent.Parent.Config.Assets)
local Types = require(script.Parent.Parent.Types)
local AuraLayers = require(script.Parent.AuraLayers)
local BlenderVfx = require(script.Parent.BlenderVfx)
local ClassAuraMeshes = require(script.Parent.ClassAuraMeshes)
local ClassAuraShapes = require(script.Parent.ClassAuraShapes)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local ClassAura = {}
local classes: { [string]: Types.ClassDef } = {}
for _, class in Config.Classes do
	classes[class.id] = class
end

type Style = {
	seal: Textures.Key,
	radius: number,
	lobes: number,
	orbitHeight: number,
	spin: number,
	tilt: number,
	lightning: boolean?,
}
local styles: { [string]: Style } = {
	wanderer = {
		seal = "shockwave",
		radius = 2.6,
		lobes = 1,
		orbitHeight = 1.7,
		spin = 0.7,
		tilt = 0.2,
	},
	demon = {
		seal = "vortex",
		radius = 3.3,
		lobes = 3,
		orbitHeight = 0.47,
		spin = -2.5,
		tilt = 0.2,
	},
	arcanist = {
		seal = "rune",
		radius = 3.9,
		lobes = 3,
		orbitHeight = 4.7,
		spin = 0.65,
		tilt = 0.1,
	},
	celestial = {
		seal = "galaxy",
		radius = 3.9,
		lobes = 2,
		orbitHeight = 4.6,
		spin = 0.8,
		tilt = 0.55,
	},
	prism = {
		seal = "shockwave",
		radius = 3.3,
		lobes = 2,
		orbitHeight = 2.2,
		spin = 2.1,
		tilt = 0.82,
		lightning = true,
	},
	solar = {
		seal = "rune",
		radius = 4.7,
		lobes = 4,
		orbitHeight = 1.22,
		spin = 1.24,
		tilt = 0.46,
	},
}

local sheets = Assets.Flipbooks
local haze: AuraLayers.Sheet = { id = sheets.orb.glow, fallback = Fx.soft }
local bodyStyles: { [string]: AuraLayers.BodyStyle } = {
	wanderer = {
		plasma = { id = sheets.smoke.body, fallback = Fx.smoke, mode = "OneShot" },
		haze = { id = sheets.smoke.glow, fallback = Fx.smoke, mode = "OneShot" },
		spin = NumberRange.new(-30, 30),
		drift = NumberRange.new(0.75, 1.4),
		brightness = 0.72,
	},
	demon = {
		plasma = { id = sheets.wisp.rim, fallback = Fx.fire },
		haze = { id = sheets.smoke.glow, fallback = Fx.smoke, mode = "OneShot" },
		spin = NumberRange.new(-45, 20),
		drift = NumberRange.new(1.9, 3.1),
		brightness = 1.35,
	},
	arcanist = {
		plasma = { id = sheets.rune.body, fallback = Fx.spark },
		haze = haze,
		spin = NumberRange.new(-30, 48),
		drift = NumberRange.new(0.7, 1.45),
		brightness = 1.1,
	},
	celestial = {
		plasma = { id = sheets.spiral.body, fallback = Fx.smoke },
		haze = haze,
		spin = NumberRange.new(-40, 16),
		drift = NumberRange.new(0.66, 1.5),
		brightness = 1.28,
	},
	prism = {
		plasma = { id = sheets.orb.body, fallback = Fx.spark },
		haze = haze,
		spin = NumberRange.new(-60, 60),
		drift = NumberRange.new(1.6, 2.4),
		brightness = 1.55,
	},
	solar = {
		plasma = { id = sheets.wisp.body, fallback = Fx.fire },
		haze = { id = sheets.wisp.glow, fallback = Fx.soft },
		spin = NumberRange.new(-22, 22),
		drift = NumberRange.new(2.1, 3.7),
		brightness = 1.65,
	},
}

local function buildLayers(
	pivot: BasePart,
	root: BasePart,
	chest: BasePart,
	class: Types.ClassDef,
	player: Player?,
	full: boolean,
	blender: boolean
): (number, number) -> ()
	local id = class.id
	local style = styles[id] or styles.wanderer
	local body = AuraLayers.volume(pivot, root, "PlasmaVolume", Vector3.new(2.6, 2.3, 2.35))
	local mantle = AuraLayers.volume(pivot, chest, "MantleVolume", Vector3.new(1.95, 1.6, 1.5))
	local palette = ColorSequence.new(class.primary, class.secondary)
	local ground = if id == "arcanist" then class.secondary else class.primary
	local groundPalette = ColorSequence.new(ground, class.secondary)
	local intensity = if full then (if id == "wanderer" then 0.65 else 1) else 0.34
	local bodyStyle = bodyStyles[id] or bodyStyles.wanderer
	local bodyPalette = if id == "prism" then ClassAuraShapes.prismSpectrum else palette
	local layers = AuraLayers.body(body, mantle, bodyPalette, bodyStyle, intensity, full)
	local canvas = Sigil.canvas(pivot, style.radius * 2.65, CFrame.new(0, 0.18, 0))
	local plate = canvas.Parent
	assert(plate and plate:IsA("BasePart"), "Sigil surface requires a plate")
	local seal = Sigil.image(canvas, style.seal, ground, 0.86, if full then 0.26 else 0.48, 2)
	local bloom = Sigil.image(canvas, "glow", class.primary, 0.92, 0.66, 1)
	local arcs: { Geometry.Circle } = {}
	local inlay = Geometry.circle(pivot, groundPalette, 4, if full then 0.74 else 0.92, 0.12, 0.76)
	table.insert(arcs, inlay)

	if full then
		local ripple = AuraLayers.floor(pivot, groundPalette, style.radius * 1.38, 5, true)
		table.insert(layers, { emitter = ripple, size = style.radius * 1.38 })
		local streakPalette = if id == "prism" then ClassAuraShapes.prismSpectrum else palette
		for _ = 1, if blender then 0 else style.lobes do
			local arc = Geometry.circle(
				pivot,
				streakPalette,
				if id == "arcanist" then 4 else 2,
				0.62,
				0.2,
				0.78
			)
			for _, beam in arc.beams do
				Textures.bind(beam, "ray")
				beam.TextureSpeed = 0.35
			end
			table.insert(arcs, arc)
		end
		if style.lightning then
			local large = AuraLayers.lightning(body, bodyPalette, 4.7, 12, true)
			local small = AuraLayers.lightning(mantle, bodyPalette, 2.65, 9, true)
			table.insert(layers, { emitter = large, size = 4.7 })
			table.insert(layers, { emitter = small, size = 2.65 })
		end
	end

	local core: Part?
	local coreRim: Part?
	local falling: Attachment?
	if full and id == "celestial" then
		if not blender then
			core = Cosmos.orb(pivot, "ClassCore", pivot.CFrame, 1.5, class.primary, 0.04)
			coreRim = Cosmos.orb(pivot, "CoreCorona", pivot.CFrame, 1.8, class.primary, 0.53)
		end
		local rain = Fx.attach(pivot, Vector3.yAxis * 6)
		falling = rain
		local stars = AuraLayers.mote(
			rain,
			"StarRain",
			"star",
			palette,
			8,
			NumberRange.new(0.65, 1.1),
			NumberRange.new(4, 6),
			0.65,
			{ id = sheets.star.core, fallback = Fx.spark }
		)
		stars.EmissionDirection = Enum.NormalId.Bottom
		stars.SpreadAngle = Vector2.new(36, 36)
		table.insert(layers, { emitter = stars, size = 0.65 })
	end
	local updatePrism = if full
			and not blender
			and id == "prism"
		then ClassAuraShapes.prism(pivot)
		else nil
	local updateRunes = if full
			and not blender
			and id == "arcanist"
		then ClassAuraShapes.runes(pivot, class.secondary)
		else nil
	local updateSolar = if full and id == "solar"
		then AuraLayers.solarFlare(pivot, class.primary, class.secondary)
		else nil

	local drawnScale, lastTier = -1, -1
	local bloomLift = 0
	return function(t, scale)
		local raw = if player then player:GetAttribute("EssenceTier") else nil
		local index = if typeof(raw) == "number" then raw else 1
		if index ~= lastTier then
			lastTier = index
			local tier = Config.EssenceTiers[index] or Config.EssenceTiers[1]
			-- Essence touches the diffuse bloom and sparse sparks. The body and rings carry the class palette.
			bloomLift = (tier.index - 1) * 0.008
			local highlight = class.primary:Lerp(tier.accent, 0.12)
			local sparks = ColorSequence.new(highlight, class.secondary)
			bloom.ImageColor3 = highlight
			for _, layer in layers do
				local emitter = layer.emitter
				if emitter.Name == "IonStreaks" or emitter.Name == "StarRain" then
					emitter.Color = sparks
					emitter.Brightness = 1.4 + (tier.index - 1) * 0.025
				end
			end
		end
		if math.abs(drawnScale - scale) > 0.025 then
			drawnScale = scale
			plate.Size =
				Vector3.new(style.radius * 2.65 * scale, 0.025, style.radius * 2.65 * scale)
			for _, layer in layers do
				local size = layer.size * scale
				layer.emitter.Size = NumberSequence.new(size * 0.77, size * 0.18)
			end
			body.Size = Vector3.new(2.6, 2.3, 2.35) * math.sqrt(scale)
			mantle.Size = Vector3.new(1.95, 1.6, 1.5) * math.sqrt(scale)
		end
		seal.Rotation = t * style.spin * 12 % 360
		bloom.ImageTransparency = 0.65 + 0.11 * math.sin(t * 2.3) - bloomLift
		inlay.width = 0.13 * scale
		Geometry.resize(inlay, style.radius * scale, t * 0.39, CFrame.new(0, 0.19, 0))
		for i = 2, #arcs do
			local angle = t * style.spin + i * 2.1
			local height = style.orbitHeight + (i - 2) * (if id == "arcanist" then 1.17 else 0.52)
			local spread = if id == "arcanist"
				then 0.81 - (i - 2) * 0.13
				else 0.83 + (i - 2) * 0.105
			local plane = CFrame.new(0, height * scale, 0)
				* CFrame.Angles(
					style.tilt * math.sin(angle * 0.53),
					0,
					style.tilt * math.cos(angle * 0.67)
				)
			arcs[i].width = (
				if id == "solar" or id == "demon" then 0.27 elseif id == "prism" then 0.21 else 0.14
			) * scale
			Geometry.resize(
				arcs[i],
				style.radius * scale * spread,
				if i % 2 == 0 then angle else -angle,
				plane
			)
		end
		if core and coreRim then
			local at = pivot.CFrame
				* CFrame.new(0, (style.orbitHeight + 1.3) * scale + 0.18 * math.sin(t * 2.3), 0)
			core.CFrame, coreRim.CFrame = at, at
			core.Size, coreRim.Size = Vector3.one * 1.08 * scale, Vector3.one * 1.37 * scale
		end
		if falling then
			falling.Position = Vector3.new(2.6 * math.sin(t), 5.6, 2.6 * math.cos(t)) * scale
		end
		if updatePrism then
			updatePrism(t, scale)
		end
		if updateRunes then
			updateRunes(t, scale)
		end
		if updateSolar then
			updateSolar(t, scale)
		end
	end
end

type Mode = "full" | "layered" | "distant"

local function build(
	character: Model,
	classId: string,
	getPower: () -> number,
	mode: Mode
): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not RunService:IsClient() or not root or not root:IsA("BasePart") then
		return function() end
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local chest = if torso and torso:IsA("BasePart") then torso else root
	local class = classes[classId] or Config.Classes[1]
	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local foot = root.Size.Y * 0.5
		+ (
			if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
				then humanoid.HipHeight
				else 2
		)
	local old = character:FindFirstChild("CosmosClassAura")
	if old then
		old:Destroy()
	end
	local pivot =
		Fx.pivot("CosmosClassAura", CFrame.new(root.Position - Vector3.yAxis * foot), character)
	local full = mode == "full" and not Motion.isReduced()
	local useMesh = mode ~= "distant" and not Motion.isReduced()
	local geometry = Fx.pivot("ClassAuraGeometry", pivot.CFrame, pivot)
	local authored = if useMesh
		then ClassAuraMeshes.apply(geometry, class.id, class.primary, full)
		else nil
	local function layers(): (number, number) -> ()
		return if class.id == "abyssal"
			then ClassAuraShapes.abyssal(geometry, root, class.primary, full and authored == nil)
			else buildLayers(geometry, root, chest, class, player, full, authored ~= nil)
	end
	local update = layers()
	local connection: RBXScriptConnection?
	if useMesh and not authored then
		connection = BlenderVfx.loaded:Connect(function(asset: string)
			if not geometry.Parent or not ClassAuraMeshes.uses(class.id, asset) then
				return
			end
			local staging = Fx.pivot("ClassAuraGeometry", pivot.CFrame, pivot)
			local mesh = ClassAuraMeshes.apply(staging, class.id, class.primary, full)
			if not mesh then
				staging:Destroy()
				return
			end
			geometry:Destroy()
			geometry, authored = staging, mesh
			update = layers()
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end)
		pivot.Destroying:Once(function()
			if connection then
				connection:Disconnect()
			end
		end)
	end
	local scale = Config.Space.AURA_MIN_SCALE
	Motion.watch(pivot, if full then 60 else 30, function(t, dt)
		pivot.CFrame = CFrame.new(root.Position - Vector3.yAxis * foot)
		geometry.CFrame = pivot.CFrame
		local power = math.clamp(getPower(), 0, 1)
		local goal = Config.Space.AURA_MIN_SCALE
			+ (Config.Space.AURA_MAX_SCALE - Config.Space.AURA_MIN_SCALE) * power
		if mode == "distant" then
			goal = math.min(goal, 1.25)
		end
		scale += (goal - scale) * (1 - math.exp(-7 * dt))
		update(t, scale)
		if authored then
			authored(t, scale)
		end
	end)
	return function()
		pivot:Destroy()
	end
end

function ClassAura.apply(character: Model, classId: string, getPower: () -> number): () -> ()
	return build(character, classId, getPower, "full")
end

function ClassAura.applyLayers(
	character: Model,
	classId: string,
	getPower: () -> number,
	distant: boolean
): () -> ()
	return build(character, classId, getPower, if distant then "distant" else "layered")
end

return ClassAura
