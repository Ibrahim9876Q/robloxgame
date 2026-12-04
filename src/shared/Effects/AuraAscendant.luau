--!strict
local Assets = require(script.Parent.Parent.Config.Assets)
local Types = require(script.Parent.Parent.Types)
local AuraLayers = require(script.Parent.AuraLayers)
local BlenderVfx = require(script.Parent.BlenderVfx)
local Fx = require(script.Parent.Primitives)
local Presets = require(script.Parent.AuraPresets)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local AuraAscendant = {}

type Step = (number) -> ()
type Piece = {
	asset: BlenderVfx.Asset,
	offset: Vector3,
	tilt: Vector3,
	axis: Vector3,
	speed: number,
	sway: number?,
	breathe: number?,
}
type Style = {
	hero: Piece,
	detail: Piece,
	altitude: number,
	seal: Textures.Key,
	sealSize: number,
	sheet: string?,
	rate: number,
	particleHeight: number,
	particleSize: number?,
	texture: string?,
	falling: boolean?,
}

local styles: { [string]: Style } = {
	nebula_sovereign = {
		hero = {
			asset = "title_nebula_sovereign_hero",
			offset = Vector3.new(0, 2.85, 0),
			tilt = Vector3.new(0.28, 0, 0.10),
			axis = Vector3.yAxis,
			speed = -0.29,
		},
		detail = {
			asset = "title_nebula_sovereign_detail",
			offset = Vector3.new(0, 2.85, 0),
			tilt = Vector3.new(0.26, 0.13, 0.10),
			axis = Vector3.yAxis,
			speed = 0.68,
		},
		altitude = 7.9,
		seal = "galaxy",
		sealSize = 9.3,
		sheet = Assets.Flipbooks.sparkle.core,
		rate = 8,
		particleHeight = 1.15,
	},
	starfall_oracle = {
		hero = {
			asset = "title_starfall_oracle_hero",
			offset = Vector3.new(0, 5.25, -2.60),
			tilt = Vector3.new(0.04, 0, -0.02),
			axis = Vector3.zAxis,
			speed = 0.21,
		},
		detail = {
			asset = "title_starfall_oracle_detail",
			offset = Vector3.new(0, 4, 0),
			tilt = Vector3.new(0, 0.18, 0),
			axis = Vector3.yAxis,
			speed = -0.51,
		},
		altitude = 11.05,
		seal = "rune",
		sealSize = 10.4,
		sheet = Assets.Flipbooks.star.core,
		rate = 10,
		particleHeight = 7.6,
		falling = true,
	},
	event_horizon = {
		hero = {
			asset = "title_event_horizon_hero",
			offset = Vector3.new(0, 5.5, -3.05),
			tilt = Vector3.new(0.26, -0.20, 0.18),
			axis = Vector3.yAxis,
			speed = -0.43,
			sway = 0.38,
		},
		detail = {
			asset = "title_event_horizon_detail",
			offset = Vector3.new(0, 5.5, -3.05),
			tilt = Vector3.zero,
			axis = Vector3.yAxis,
			speed = 0.05,
		},
		altitude = 10.6,
		seal = "vortex",
		sealSize = 11.3,
		sheet = Assets.Flipbooks.orb.core,
		rate = 12,
		particleHeight = 0.9,
	},
	quasar_heart = {
		hero = {
			asset = "title_quasar_heart_hero",
			offset = Vector3.new(0, 5.65, -2.21),
			tilt = Vector3.new(0.07, 0, 0),
			axis = Vector3.yAxis,
			speed = 0.74,
			sway = 0.44,
			breathe = 0.06,
		},
		detail = {
			asset = "title_quasar_heart_detail",
			offset = Vector3.new(0, 5.65, -2.21),
			tilt = Vector3.new(0.77, 0.12, -0.34),
			axis = Vector3.yAxis,
			speed = 1.37,
		},
		altitude = 11.8,
		seal = "galaxy",
		sealSize = 12.6,
		sheet = Assets.Flipbooks.crackle.rim,
		rate = 14,
		particleHeight = 3.8,
	},
	chrono_rift = {
		hero = {
			asset = "title_chrono_rift_hero",
			offset = Vector3.new(0, 6.35, -3),
			tilt = Vector3.new(0.11, 0.01, 0.14),
			axis = Vector3.zAxis,
			speed = -0.27,
		},
		detail = {
			asset = "title_chrono_rift_detail",
			offset = Vector3.new(0, 6.35, -2.85),
			tilt = Vector3.new(-0.10, 0.58, -0.15),
			axis = Vector3.zAxis,
			speed = 0.56,
		},
		altitude = 13.75,
		seal = "rune",
		sealSize = 13.4,
		sheet = Assets.Flipbooks.rune.core,
		rate = 16,
		particleHeight = 2.5,
	},
	genesis = {
		hero = {
			asset = "title_genesis_hero",
			offset = Vector3.new(0, 0.36, 0),
			tilt = Vector3.new(0, -0.27, 0),
			axis = Vector3.yAxis,
			speed = 0.44,
			breathe = 0.11,
		},
		detail = {
			asset = "title_genesis_detail",
			offset = Vector3.new(0, 5.05, 0),
			tilt = Vector3.new(0, 0.31, 0),
			axis = Vector3.yAxis,
			speed = -0.35,
			breathe = 0.08,
		},
		altitude = 13.2,
		seal = "shockwave",
		sealSize = 15,
		sheet = Assets.Flipbooks.shockwave.body,
		rate = 14,
		particleHeight = 0.75,
		particleSize = 0.95,
		texture = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	},
	the_absolute = {
		hero = {
			asset = "title_the_absolute_hero",
			offset = Vector3.new(0, 8.65, -3.5),
			tilt = Vector3.new(0.13, 0.06, -0.03),
			axis = Vector3.zAxis,
			speed = 0.18,
		},
		detail = {
			asset = "title_the_absolute_detail",
			offset = Vector3.new(0, 8.65, -3.82),
			tilt = Vector3.new(0.12, 0.02, -0.19),
			axis = Vector3.zAxis,
			speed = -0.34,
			breathe = 0.12,
		},
		altitude = 19.3,
		seal = "rune",
		sealSize = 16.3,
		sheet = Assets.Flipbooks.star.core,
		rate = 18,
		particleHeight = 4.2,
	},
}

local secondary: Presets.Layer = {
	texture = Fx.spark,
	height = 0.9,
	rate = 16,
	lifetime = 1.2,
	speed = 2.25,
	size = 0.36,
	spread = 69,
	lift = 0.1,
}

function AuraAscendant.scale(height: number): number
	return math.clamp(height / 5.2, 0.84, 1.23)
end

function AuraAscendant.style(titleId: string): Style?
	return styles[titleId]
end

function AuraAscendant.secondary(titleId: string): Presets.Layer?
	return if styles[titleId] then secondary else nil
end

local function animate(mesh: BlenderVfx.Piece, spec: Piece, pivot: BasePart, scale: number): Step
	local base = CFrame.new(spec.offset * scale)
		* CFrame.Angles(spec.tilt.X, spec.tilt.Y, spec.tilt.Z)
	local lastScale = scale
	BlenderVfx.resize(mesh, Vector3.one * scale)
	local function update(t: number)
		local phase = t * spec.speed
		local angle = if spec.sway then spec.sway * math.sin(phase) else phase
		if spec.breathe then
			local amplitude = 1 + spec.breathe * math.sin(t * 1.9)
			local size = scale * amplitude
			if math.abs(size - lastScale) > 0.009 then
				BlenderVfx.resize(mesh, Vector3.one * size)
				lastScale = size
			end
		end
		mesh.part:PivotTo(pivot.CFrame * base * CFrame.fromAxisAngle(spec.axis, angle))
	end
	update(0)
	mesh.part.Parent = pivot
	return update
end

local function mountMeshes(pivot: BasePart, style: Style, scale: number): Step?
	local heroReady = BlenderVfx.ready(style.hero.asset)
	local detailReady = BlenderVfx.ready(style.detail.asset)
	if not heroReady or not detailReady then
		return nil
	end
	local hero, detail = BlenderVfx.clone(style.hero.asset), BlenderVfx.clone(style.detail.asset)
	if not hero or not detail then
		if hero then
			hero.part:Destroy()
		end
		if detail then
			detail.part:Destroy()
		end
		return nil
	end
	local updateHero = animate(hero, style.hero, pivot, scale)
	local updateDetail = animate(detail, style.detail, pivot, scale)
	return function(t)
		updateHero(t)
		updateDetail(t)
	end
end

function AuraAscendant.build(
	pivot: BasePart,
	title: Types.TitleDef,
	style: Style,
	steps: { Step },
	scale: number,
	simple: boolean
)
	local diameter = style.sealSize * scale * (if simple then 0.63 else 1)
	local canvas = Sigil.canvas(pivot, diameter, CFrame.new(0, 0.14, 0))
	canvas.MaxDistance = 85
	local seal =
		Sigil.image(canvas, style.seal, title.primary, 0.97, if simple then 0.47 else 0.33, 2)
	if simple then
		return
	end

	local haze = Sigil.image(canvas, "glow", title.secondary, 0.88, 0.76, 1)
	Sigil.spin(seal, 14)
	local elevated = Fx.attach(pivot, Vector3.new(0, style.particleHeight * scale, 0))
	local mote = AuraLayers.mote(
		elevated,
		"AscendantMotes",
		"star",
		ColorSequence.new(title.primary:Lerp(Fx.white, 0.36), title.secondary),
		style.rate,
		NumberRange.new(0.62, 1.24),
		if style.falling then NumberRange.new(6.2, 9.7) else NumberRange.new(1.5, 5.4),
		style.particleSize or 0.32,
		{ id = style.sheet, fallback = style.texture or Fx.spark }
	)
	mote.SpreadAngle = Vector2.new(40, 40)
	mote.EmissionDirection = if style.falling then Enum.NormalId.Bottom else Enum.NormalId.Top

	local update = mountMeshes(pivot, style, scale)
	if not update then
		local connection: RBXScriptConnection
		connection = BlenderVfx.loaded:Connect(function(asset: string)
			if
				update
				or not pivot:IsDescendantOf(game)
				or (asset ~= style.hero.asset and asset ~= style.detail.asset)
			then
				return
			end
			update = mountMeshes(pivot, style, scale)
			if update then
				connection:Disconnect()
			end
		end)
		pivot.Destroying:Once(function()
			connection:Disconnect()
		end)
	end
	table.insert(steps, function(t)
		haze.ImageTransparency = 0.76 + 0.07 * math.sin(t * 1.5)
		if update then
			update(t)
		end
	end)
end

return AuraAscendant
