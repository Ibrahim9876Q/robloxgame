--!strict
local Gui = require(script.Parent.Components.Gui)
local Theme = require(script.Parent.Theme)

type Shape = {
	x: number,
	y: number,
	width: number,
	height: number,
	rotation: number?,
	radius: number?,
	style: ("ring" | "shine")?,
}

local function piece(
	x: number,
	y: number,
	width: number,
	height: number,
	rotation: number?,
	radius: number?,
	style: ("ring" | "shine")?
): Shape
	return {
		x = x,
		y = y,
		width = width,
		height = height,
		rotation = rotation,
		radius = radius,
		style = style,
	}
end

local function gem(x: number, y: number, size: number, shine: boolean?): Shape
	return piece(x, y, size, size, 45, 0.13, if shine then "shine" else nil)
end

local function glow(x: number, y: number, width: number, height: number): Shape
	return piece(x, y, width, height, 0, 0.5, "shine")
end

local essence = {
	piece(0.46, 0.58, 0.54, 0.55, 0, 0.50),
	piece(0.57, 0.44, 0.48, 0.48, 45, 0.18),
	glow(0.49, 0.65, 0.24, 0.25),
	gem(0.82, 0.19, 0.12, true),
}

local diamond: { Shape } = {
	gem(0.50, 0.50, 0.55),
	piece(0.46, 0.43, 0.25, 0.05, -45, 0.3, "shine"),
	gem(0.81, 0.22, 0.11, true),
}

local cluster = {
	gem(0.43, 0.54, 0.43),
	gem(0.73, 0.34, 0.22, true),
	gem(0.74, 0.72, 0.15),
	gem(0.21, 0.20, 0.15, true),
}

local bolt = {
	piece(0.49, 0.34, 0.21, 0.51, 35, 0.10),
	piece(0.54, 0.49, 0.46, 0.16, -9, 0.13, "shine"),
	piece(0.57, 0.64, 0.21, 0.50, 35, 0.10),
}

local star = {
	piece(0.50, 0.50, 0.65, 0.67, 0, 0.50, "ring"),
	gem(0.50, 0.50, 0.28, true),
	glow(0.50, 0.50, 0.14, 0.61),
	glow(0.50, 0.50, 0.61, 0.14),
	gem(0.83, 0.17, 0.14, true),
}

local crown = {
	piece(0.50, 0.63, 0.68, 0.26, 0, 0.23),
	piece(0.24, 0.48, 0.15, 0.37, -18, 0.20),
	piece(0.76, 0.48, 0.15, 0.37, 18, 0.20),
	piece(0.50, 0.40, 0.17, 0.41, 0, 0.24),
	gem(0.50, 0.22, 0.16, true),
	gem(0.50, 0.63, 0.12, true),
}

local arrow = {
	piece(0.50, 0.59, 0.20, 0.50, 0, 0.18),
	piece(0.39, 0.37, 0.18, 0.37, 45, 0.20),
	piece(0.61, 0.37, 0.18, 0.37, -45, 0.20),
	glow(0.50, 0.67, 0.07, 0.16),
}

local bars = {
	piece(0.27, 0.66, 0.17, 0.31, 0, 0.20),
	piece(0.50, 0.56, 0.17, 0.51, 0, 0.20),
	piece(0.73, 0.45, 0.17, 0.73, 0, 0.20, "shine"),
}

local gear = {
	piece(0.50, 0.50, 0.61, 0.61, 0, 0.50, "ring"),
	piece(0.50, 0.50, 0.77, 0.13, 0, 0.20),
	piece(0.50, 0.50, 0.77, 0.13, 45, 0.20),
	piece(0.50, 0.50, 0.77, 0.13, 90, 0.20),
	piece(0.50, 0.50, 0.77, 0.13, 135, 0.20),
	glow(0.50, 0.50, 0.31, 0.31),
}

local lock = {
	piece(0.50, 0.37, 0.38, 0.39, 0, 0.50, "ring"),
	piece(0.50, 0.61, 0.62, 0.41, 0, 0.19),
	glow(0.50, 0.60, 0.13, 0.19),
}

local sparkle = {
	gem(0.5, 0.5, 0.24, true),
	glow(0.5, 0.5, 0.73, 0.13),
	glow(0.5, 0.5, 0.13, 0.73),
	gem(0.82, 0.20, 0.14),
}

local cross = {
	piece(0.5, 0.5, 0.67, 0.16, 45, 0.26, "shine"),
	piece(0.5, 0.5, 0.67, 0.16, -45, 0.26, "shine"),
}

local check = {
	piece(0.37, 0.60, 0.15, 0.35, -48, 0.26),
	piece(0.59, 0.49, 0.15, 0.56, 44, 0.26, "shine"),
}

local alert = {
	glow(0.50, 0.39, 0.18, 0.43),
	glow(0.50, 0.74, 0.18, 0.18),
}

local range = {
	piece(0.50, 0.50, 0.71, 0.71, 0, 0.50, "ring"),
	glow(0.50, 0.50, 0.20, 0.20),
	piece(0.50, 0.17, 0.09, 0.22, 0, 0.20),
	piece(0.50, 0.83, 0.09, 0.22, 0, 0.20),
	piece(0.17, 0.50, 0.22, 0.09, 0, 0.20),
	piece(0.83, 0.50, 0.22, 0.09, 0, 0.20),
}

local speed = {
	piece(0.54, 0.33, 0.57, 0.12, 0, 0.32, "shine"),
	piece(0.48, 0.50, 0.62, 0.12, 0, 0.32),
	piece(0.40, 0.67, 0.54, 0.12, 0, 0.32),
	gem(0.76, 0.50, 0.23, true),
}

local clock = {
	piece(0.50, 0.53, 0.69, 0.69, 0, 0.50, "ring"),
	piece(0.50, 0.38, 0.10, 0.31, 0, 0.27, "shine"),
	piece(0.59, 0.53, 0.27, 0.10, 0, 0.27),
	glow(0.50, 0.14, 0.23, 0.12),
}

local stacks = {
	piece(0.50, 0.71, 0.70, 0.14, 0, 0.20),
	piece(0.50, 0.51, 0.60, 0.14, 0, 0.20),
	piece(0.50, 0.31, 0.47, 0.14, 0, 0.20, "shine"),
}

local shield = {
	piece(0.50, 0.40, 0.56, 0.42, 0, 0.22),
	gem(0.50, 0.58, 0.40),
	gem(0.50, 0.46, 0.18, true),
}

local magnet = {
	piece(0.50, 0.59, 0.57, 0.51, 0, 0.50, "ring"),
	piece(0.28, 0.38, 0.13, 0.36, 0, 0.20),
	piece(0.72, 0.38, 0.13, 0.36, 0, 0.20),
	glow(0.28, 0.22, 0.17, 0.15),
	glow(0.72, 0.22, 0.17, 0.15),
}

local moon = {
	piece(0.46, 0.51, 0.66, 0.66, 0, 0.5, "ring"),
	piece(0.34, 0.54, 0.21, 0.45, 21, 0.5),
	glow(0.44, 0.38, 0.13, 0.13),
	gem(0.79, 0.24, 0.14, true),
}

local nebula = {
	piece(0.50, 0.50, 0.80, 0.37, -30, 0.50, "ring"),
	piece(0.49, 0.51, 0.78, 0.32, 29, 0.50, "ring"),
	gem(0.50, 0.50, 0.23, true),
	gem(0.25, 0.64, 0.16),
	gem(0.76, 0.41, 0.14),
}

local comet = {
	piece(0.45, 0.45, 0.74, 0.09, 43, 0.5),
	piece(0.32, 0.49, 0.52, 0.055, 43, 0.5, "shine"),
	gem(0.68, 0.65, 0.29, true),
}

local sun: { Shape } = { glow(0.5, 0.5, 0.38, 0.38) }
for index = 0, 7 do
	local angle = index * math.pi / 4
	table.insert(
		sun,
		piece(
			0.5 + 0.38 * math.cos(angle),
			0.5 + 0.38 * math.sin(angle),
			0.16,
			0.065,
			math.deg(angle),
			0.5
		)
	)
end

local singularity = {
	piece(0.50, 0.50, 0.83, 0.29, -28, 0.50, "ring"),
	piece(0.50, 0.50, 0.53, 0.53, 0, 0.50, "ring"),
	glow(0.50, 0.50, 0.16, 0.16),
}

local constellation = {
	piece(0.36, 0.52, 0.38, 0.07, -55, 0.5),
	piece(0.64, 0.45, 0.36, 0.07, 44, 0.5),
	gem(0.25, 0.68, 0.18),
	gem(0.48, 0.33, 0.25, true),
	gem(0.77, 0.57, 0.16),
	gem(0.78, 0.23, 0.11, true),
}

local quasar = {
	piece(0.50, 0.50, 0.38, 0.38, 0, 0.50, "ring"),
	piece(0.50, 0.50, 0.73, 0.11, -35, 0.50, "shine"),
	gem(0.50, 0.50, 0.21, true),
	gem(0.80, 0.29, 0.14),
	gem(0.20, 0.71, 0.14),
}

local shapes: { [string]: { Shape } } = {
	essence = essence,
	shards = diamond,
	energy = bolt,
	runeDust = cluster,
	aether = star,
	stardust = sparkle,
	moonstone = moon,
	nebulaGas = nebula,
	cometShards = comet,
	solarFlux = sun,
	voidMatter = singularity,
	starlight = constellation,
	quasarCores = quasar,
	upgrades = arrow,
	runes = cluster,
	titles = crown,
	stats = bars,
	settings = gear,
	classes = shield,
	galaxy = {
		piece(0.5, 0.5, 0.86, 0.39, -34, 0.5, "ring"),
		gem(0.5, 0.5, 0.29, true),
		glow(0.78, 0.32, 0.17, 0.17),
		gem(0.24, 0.72, 0.12),
	},
	plus = { glow(0.5, 0.5, 0.66, 0.13), glow(0.5, 0.5, 0.13, 0.66) },
	minus = { glow(0.5, 0.5, 0.66, 0.13) },
	locked = lock,
	close = cross,
	success = check,
	info = alert,
	error = alert,
	rare = sparkle,

	ess_value = essence,
	ess_spawn = clock,
	ess_bulk = cluster,
	ess_capacity = stacks,
	ess_range = range,
	ess_speed = speed,
	asc_essence = essence,
	asc_shards = diamond,
	asc_magnet = magnet,
	asc_keepspawn = shield,
	asc_range = range,
	asc_runespeed = speed,
	en_gain = bolt,
	en_essence = essence,
	en_runebulk = cluster,
	en_luck = sparkle,
	rn_luck = sparkle,
	rn_bulk = stacks,
	rn_speed = clock,
	rn_dust = cluster,
	tr_keepess = shield,
	tr_essence = essence,
	tr_shards = diamond,
	tr_luck = crown,
	tr_aether = star,
	tr_autoasc = arrow,
}

local Icons = {}
export type Icon = { root: Frame, setColor: (Color3) -> () }

function Icons.new(
	parent: Instance,
	key: string,
	size: UDim2,
	position: UDim2,
	accent: Color3
): Icon
	local root = Gui.frame(parent, "Icon_" .. key, size, position)
	Gui.square(root)
	local solids: { Frame } = {}
	local highlights: { Frame } = {}
	local rings: { UIStroke } = {}
	for _, shape in shapes[key] or diamond do
		local frame = Gui.frame(
			root,
			"Shape",
			UDim2.fromScale(shape.width, shape.height),
			UDim2.fromScale(shape.x, shape.y)
		)
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Rotation = shape.rotation or 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape.radius or 0.2, 0)
		corner.Parent = frame
		if shape.style == "ring" then
			table.insert(rings, Gui.stroke(frame, accent, 3.5))
		elseif shape.style == "shine" then
			table.insert(highlights, frame)
			frame.BackgroundTransparency = 0
		else
			table.insert(solids, frame)
			frame.BackgroundTransparency = 0
		end
	end
	local last: Color3? = nil
	local function setColor(tint: Color3)
		if last == tint then
			return
		end
		last = tint
		for _, part in solids do
			part.BackgroundColor3 = tint
		end
		for _, part in highlights do
			part.BackgroundColor3 = tint:Lerp(Theme.text, 0.76)
		end
		for _, ring in rings do
			ring.Color = tint
		end
	end
	setColor(accent)
	return { root = root, setColor = setColor }
end

return Icons
