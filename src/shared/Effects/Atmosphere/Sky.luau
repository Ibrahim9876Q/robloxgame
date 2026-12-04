--!strict

local Cosmos = require(script.Parent.Parent.Cosmos)
local Fx = require(script.Parent.Parent.Primitives)
local Geometry = require(script.Parent.Parent.Geometry)
local Streams = require(script.Parent.Parent.CosmicStreams)
local Textures = require(script.Parent.Parent.Textures)
local BackdropMeshes = require(script.Parent.BackdropMeshes)
local Meshes = require(script.Parent.Meshes)

local Sky = {}
local AURORA_TRANSPARENCY = 0.89
local SHELL_TRANSPARENCY = 0.965
type Celestial = { part: BasePart, position: Vector3, rotation: CFrame }
type Cloud = {
	anchor: BasePart,
	shell: MeshPart?,
	shellPosition: Vector3?,
	position: Vector3,
	image: ImageLabel,
	rotation: number,
	extra: boolean,
}
type Aurora = {
	mesh: MeshPart?,
	pose: CFrame,
	first: Attachment?,
	last: Attachment?,
	beam: Beam?,
	from: Vector3,
	to: Vector3,
}
export type Scene = {
	root: Folder,
	objects: { Celestial },
	clouds: { Cloud },
	auroras: { Aurora },
	meteors: { Streams.Streak },
	origin: Vector3?,
	reduced: boolean?,
}

local AURORA_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(77, 62, 135)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(77, 133, 128)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(76, 114, 158)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(132, 76, 138)),
})
local AURORA_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.2, 0.95),
	NumberSequenceKeypoint.new(0.5, 0.86),
	NumberSequenceKeypoint.new(0.8, 0.95),
	NumberSequenceKeypoint.new(1, 1),
})
local AURORA_FADE_REDUCED = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0.94),
	NumberSequenceKeypoint.new(1, 1),
})

local function addCelestial(scene: Scene, part: BasePart, position: Vector3, rotation: CFrame)
	scene.objects[#scene.objects + 1] = { part = part, position = position, rotation = rotation }
end

local function haze(
	parent: Instance,
	position: Vector3,
	size: Vector2,
	color: Color3,
	alpha: number,
	rotation: number,
	extra: boolean,
	shellPosition: Vector3?
): Cloud
	local anchor = Fx.pivot("Nebula Cloud", CFrame.new(position), parent)
	local panel = Instance.new("BillboardGui")
	panel.Name = "Nebula Light"
	panel.Size = UDim2.fromScale(size.X, size.Y)
	panel.MaxDistance = 900
	panel.LightInfluence = 0
	panel.Brightness = 1.2
	panel.AlwaysOnTop = false
	panel.Parent = anchor

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageColor3 = color
	image.ImageTransparency = alpha
	image.Rotation = rotation
	Textures.bind(image, "nebula")
	image.Parent = panel
	local shell: MeshPart?
	if shellPosition then
		shell = Meshes.part(
			"nebula_shell",
			parent,
			"Nebula Shell",
			CFrame.new(shellPosition),
			Vector3.new(size.X / 9, size.Y / 8, size.Y / 9),
			color:Lerp(Color3.fromRGB(35, 27, 62), 0.44)
		)
		if shell then
			shell.Transparency = SHELL_TRANSPARENCY
		end
	end
	return {
		anchor = anchor,
		shell = shell,
		shellPosition = shellPosition,
		position = position,
		image = image,
		rotation = rotation,
		extra = extra,
	}
end

local function planet(
	scene: Scene,
	position: Vector3,
	size: number,
	color: Color3,
	ice: Color3,
	tilt: CFrame
)
	task.defer(function()
		local root = scene.root
		if not root.Parent then
			return
		end
		local body, rings = BackdropMeshes.planet(size, color, ice)
		if not root.Parent then
			if body then
				body:Destroy()
			end
			if rings then
				rings:Destroy()
			end
			return
		end
		local pose = CFrame.new((scene.origin or Vector3.zero) + position) * tilt
		if body and rings then
			for _, part in { body, rings } do
				part:PivotTo(pose)
				part.Parent = root
				addCelestial(scene, part, position, tilt)
			end
			return
		end
		local anchor = Fx.pivot("Distant Planet Fallback Mount", pose, root)
		BackdropMeshes.fallbackSphere(anchor, size, color, 0.05)
		local ring = Geometry.circle(
			anchor,
			ColorSequence.new(color:Lerp(ice, 0.43), ice),
			4,
			1,
			size * 0.067,
			0.57
		)
		Geometry.resize(ring, size * 0.77, 0, CFrame.identity)
		local outer = Geometry.circle(anchor, ColorSequence.new(ice), 4, 1, size * 0.022, 0.43)
		Geometry.resize(outer, size * 0.87, 0, CFrame.identity)
		addCelestial(scene, anchor, position, tilt)
	end)
end

local function aurora(parent: Instance, bearing: number, height: number, width: number): Aurora
	local sine, cosine = math.sin(bearing), math.cos(bearing)
	local center = Vector3.new(900 * sine, height, -900 * cosine)
	local right = Vector3.new(cosine, 0, sine)
	local from, to = center - right * (width * 0.5), center + right * (width * 0.5)
	local pose = CFrame.fromMatrix(center, right, Vector3.yAxis)
	local mesh = Meshes.part(
		"aurora_curtain",
		parent,
		"Aurora Curtain",
		pose,
		Vector3.new(width / 4.8, 28, 37),
		Fx.white
	)
	if mesh then
		mesh.Transparency = AURORA_TRANSPARENCY
		return { mesh = mesh, pose = pose, from = from, to = to }
	end

	local anchor = Fx.pivot("Aurora Anchor", CFrame.identity, parent)
	local first = Fx.attach(anchor, from)
	local last = Fx.attach(anchor, to)
	first.CFrame = (pose + (from - center)) * CFrame.Angles(0, 0, 0.18)
	last.CFrame = (pose + (to - center)) * CFrame.Angles(0, 0, 0.26)
	local beam = Fx.beam(first, last, AURORA_COLORS, 3.2, 4.4)
	beam.Name = "Distant Aurora"
	beam.Segments = 20
	beam.Brightness = 0.42
	beam.Transparency = AURORA_FADE
	beam.CurveSize0 = 31
	beam.CurveSize1 = 39
	return { pose = pose, first = first, last = last, beam = beam, from = from, to = to }
end

function Sky.build(parent: Instance): Scene
	local root = Instance.new("Folder")
	root.Name = "Cosmic Backdrop"
	local scene: Scene = { root = root, objects = {}, clouds = {}, auroras = {}, meteors = {} }
	local cloudTones = {
		Color3.fromRGB(142, 108, 220),
		Color3.fromRGB(218, 119, 185),
		Color3.fromRGB(101, 154, 219),
		Color3.fromRGB(228, 151, 136),
	}
	local seed = Random.new(51133)
	for i = 1, 8 do
		local angle = (i - 1) * math.pi / 4
		local pos = Vector3.new(
			math.sin(angle) * 585,
			if i % 2 == 0 then 98 else 68,
			math.cos(angle) * -585
		)
		local hue = cloudTones[(i - 1) % #cloudTones + 1]
		local shellPosition = if i % 2 == 0
			then Vector3.new(pos.X * 1.57, 460, pos.Z * 1.57)
			else nil
		table.insert(
			scene.clouds,
			haze(root, pos, Vector2.new(330, 183), hue, 0.49, i * 29, false, shellPosition)
		)
		table.insert(
			scene.clouds,
			haze(
				root,
				pos + Vector3.new(46, if i % 2 == 0 then -350 else 32, 49),
				Vector2.new(195, 99),
				hue:Lerp(Fx.white, 0.25),
				0.73,
				i * 29 + 26,
				true
			)
		)
		local under = Vector3.new(pos.X * 0.86, -235, pos.Z * 0.86)
		table.insert(
			scene.clouds,
			haze(root, under, Vector2.new(296, 146), hue, 0.61, -i * 25, false)
		)
	end
	for i = 1, 40 do
		local angle = i * math.pi * (3 - math.sqrt(5))
		local altitude = if i % 4 == 0
			then seed:NextNumber(0.08, 0.55)
			else seed:NextNumber(-0.99, 0.04)
		local width = math.sqrt(1 - altitude * altitude)
		local position = Vector3.new(math.sin(angle) * width, altitude, math.cos(angle) * width)
			* 615
		local size = seed:NextNumber(0.52, 1.2)
		local color = cloudTones[(i - 1) % #cloudTones + 1]:Lerp(Fx.white, 0.62)
		local look = CFrame.lookAt(position, Vector3.zero)
		local pose = look * CFrame.Angles(math.pi / 2, 0, i * 0.41)
		local star: BasePart = Meshes.part("star", root, "Compass Star", pose, size * 0.48, color)
			or Cosmos.orb(root, "Sky Star", CFrame.new(position), size, color, 0.34)
		addCelestial(scene, star, position, pose.Rotation)
	end

	planet(
		scene,
		Vector3.new(144, 133, -567),
		40,
		Color3.fromRGB(182, 113, 194),
		Color3.fromRGB(254, 202, 150),
		CFrame.Angles(0.31, 0, 0.4)
	)
	planet(
		scene,
		Vector3.new(-464, 108, 301),
		27,
		Color3.fromRGB(103, 155, 210),
		Color3.fromRGB(153, 242, 225),
		CFrame.Angles(-0.3, 0, -0.25)
	)
	scene.auroras = {
		aurora(root, math.rad(43), 585, 218),
		aurora(root, math.rad(-71), 640, 192),
		aurora(root, math.rad(159), 561, 235),
	}
	local ice = Color3.fromRGB(167, 223, 255)
	scene.meteors = {
		Streams.streak(
			root,
			Vector3.new(-321, 632, -924),
			Vector3.new(163, -48, 22),
			ice,
			21.5,
			8.6,
			2.8,
			20
		),
		Streams.streak(
			root,
			Vector3.new(901, 561, -233),
			Vector3.new(8, -44, 105),
			ice,
			16.4,
			2.1,
			2.25,
			13
		),
		Streams.streak(
			root,
			Vector3.new(-216, 550, 901),
			Vector3.new(-106, -37, 17),
			Color3.fromRGB(255, 203, 146),
			17.7,
			0.2,
			2.6,
			16
		),
		Streams.streak(
			root,
			Vector3.new(-904, 556, 139),
			Vector3.new(14, -42, -122),
			ice,
			19.5,
			4.2,
			2.4,
			14
		),
	}
	root.Parent = parent
	return scene
end

function Sky.step(scene: Scene, time: number, origin: Vector3, reduced: boolean)
	local moved = origin ~= scene.origin
	if moved then
		scene.origin = origin
		for _, item in scene.objects do
			item.part:PivotTo(CFrame.new(origin + item.position) * item.rotation)
		end
	end
	local settingChanged = reduced ~= scene.reduced
	scene.reduced = reduced
	for index, item in scene.clouds do
		if settingChanged and item.extra then
			item.image.Visible = not reduced
		end
		if not reduced or moved or settingChanged then
			local wave = if reduced then 0 else math.sin(time * 0.09 + index)
			local position = origin + item.position + Vector3.new(0, wave * 9, 0)
			item.anchor.Position = position
			item.image.Rotation = item.rotation + 6 * wave
		end
		local shell, shellPosition = item.shell, item.shellPosition
		if shell and shellPosition then
			if settingChanged then
				shell.Transparency = if reduced then 1 else SHELL_TRANSPARENCY
			end
			if moved then
				shell:PivotTo(
					CFrame.lookAt(origin + shellPosition, origin)
						* CFrame.Angles(0.81, 0, math.rad(item.rotation))
				)
			end
		end
	end
	for index, ribbon in scene.auroras do
		local animate = not reduced or moved or settingChanged
		local wave = if reduced then 0 else math.sin(time * 0.052 + index)
		local mesh, first, last, beam = ribbon.mesh, ribbon.first, ribbon.last, ribbon.beam
		if mesh then
			if settingChanged then
				mesh.Transparency = if reduced then 0.94 else AURORA_TRANSPARENCY
			end
			if animate then
				mesh:PivotTo(
					(ribbon.pose + origin + Vector3.yAxis * (2.2 * wave))
						* CFrame.Angles(0, 0.008 * wave, 0.004 * wave)
				)
			end
		elseif first and last and beam then
			if settingChanged then
				beam.Transparency = if reduced then AURORA_FADE_REDUCED else AURORA_FADE
			end
			if animate then
				local offset = origin + Vector3.yAxis * (2.2 * wave)
				first.Position = offset + ribbon.from
				last.Position = offset + ribbon.to
			end
		end
	end
	for _, streak in scene.meteors do
		Streams.stepStreak(streak, origin, time, reduced)
	end
end

return Sky
