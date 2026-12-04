--!strict
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Parent.Config.Assets)
local BlenderVfx = require(script.Parent.BlenderVfx)
local Flipbook = require(script.Parent.Flipbook)
local Motion = require(script.Parent.Motion)

local Swirl = {}
local tag = "Phase11Swirl"
local turn = math.pi * 2
local maxVisible = 12
local joints = 5
local stepAngle = turn * 0.77 / (joints - 1)
local white = Color3.new(1, 1, 1)
local registration: { [BasePart]: {} } = {}
setmetatable(registration, { __mode = "k" })

export type Options = {
	radius: number?,
	height: number?,
	offset: Vector3?,
	speed: number?,
	ribbons: number?,
	distance: number?,
}

function Swirl.attach(part: BasePart, color: Color3, opts: Options?): () -> ()
	local options: Options = opts or {}
	local token = {}
	if registration[part] then
		CollectionService:RemoveTag(part, tag)
	end
	registration[part] = token
	part:SetAttribute("SwirlColor", color)
	part:SetAttribute("SwirlRadius", options.radius)
	part:SetAttribute("SwirlHeight", options.height)
	part:SetAttribute("SwirlOffset", options.offset)
	part:SetAttribute("SwirlSpeed", options.speed)
	part:SetAttribute("SwirlRibbons", options.ribbons)
	part:SetAttribute("SwirlDistance", options.distance)
	CollectionService:AddTag(part, tag)
	return function()
		if registration[part] == token then
			registration[part] = nil
			CollectionService:RemoveTag(part, tag)
		end
	end
end

type Ribbon = { Attachment }
type Entry = {
	part: BasePart,
	color: Color3,
	radius: number,
	height: number,
	offset: Vector3,
	speed: number,
	count: number,
	distance: number,
	seed: number,
	squared: number,
	ribbons: { Ribbon }?,
	meshes: { BlenderVfx.Piece }?,
	mote: Attachment?,
}

local function numeric(
	part: BasePart,
	attribute: string,
	default: number,
	min: number,
	max: number
): number
	local value = part:GetAttribute(attribute)
	local number = if typeof(value) == "number" and value == value then value else default
	return math.clamp(number, min, max)
end

local function describe(part: BasePart): Entry
	local color = part:GetAttribute("SwirlColor")
	local offset = part:GetAttribute("SwirlOffset")
	return {
		part = part,
		color = if typeof(color) == "Color3" then color else white,
		radius = numeric(
			part,
			"SwirlRadius",
			math.max(part.Size.X, part.Size.Z) * 0.72 + 0.6,
			0.6,
			24
		),
		height = numeric(part, "SwirlHeight", part.Size.Y * 0.82, 1, 50),
		offset = if typeof(offset) == "Vector3" then offset else Vector3.zero,
		speed = numeric(part, "SwirlSpeed", 0.53, -3, 3),
		count = math.floor(numeric(part, "SwirlRibbons", 2, 2, 3)),
		distance = numeric(part, "SwirlDistance", 155, 15, 250),
		seed = (part.Position.X * 0.73 + part.Position.Z * 0.31) % turn,
		squared = 0,
	}
end

local function draw(entry: Entry, now: number, reduced: boolean)
	local angle = entry.seed + (if reduced then 0 else now * entry.speed)
	local meshes = entry.meshes
	if meshes then
		for i, mesh in meshes do
			local phase = angle + (i - 1) * turn / entry.count
			local lift = math.sin(phase) * entry.height * 0.045 + (i - 1) * entry.height * 0.04
			mesh.part:PivotTo(
				entry.part.CFrame
					* CFrame.new(entry.offset + Vector3.yAxis * lift)
					* CFrame.Angles(0, -phase, 0)
			)
		end
		local mote = entry.mote
		if mote then
			local phase = angle + stepAngle
			local radius = entry.radius * 1.0175
			mote.Position = entry.offset
				+ Vector3.new(
					math.cos(phase) * radius,
					entry.height * (-0.225 + 0.045 * math.sin(angle)),
					math.sin(phase) * radius
				)
		end
		return
	end
	local ribbons = entry.ribbons
	if not ribbons then
		return
	end
	for i, ribbon in ribbons do
		local phase = angle + (i - 1) * turn / entry.count
		local radius = entry.radius * (if i % 2 == 0 then 1.13 else 1)
		local rise = entry.height * (if i == 2 then 0.76 else 0.9)
		local lift = math.sin(phase) * entry.height * 0.045 + (i - 1) * entry.height * 0.04
		for j, point in ribbon do
			local t = (j - 1) / (joints - 1)
			local a = phase + (j - 1) * stepAngle
			local cosine, sine = math.cos(a), math.sin(a)
			local r = radius * (1.08 - 0.25 * t)
			local origin = entry.offset + Vector3.new(cosine * r, (t - 0.5) * rise + lift, sine * r)
			local taper = -radius * 0.25 / (stepAngle * (joints - 1))
			local tangent = Vector3.new(
				-sine * r + cosine * taper,
				rise / (stepAngle * (joints - 1)),
				cosine * r + sine * taper
			).Unit
			local binormal = tangent:Cross(Vector3.yAxis).Unit
			point.CFrame = CFrame.fromMatrix(origin, tangent, binormal:Cross(tangent), binormal)
		end
	end
end

local function buildLegacy(entry: Entry, reduced: boolean): Attachment
	local ribbons: { Ribbon } = {}
	entry.ribbons = ribbons
	for i = 1, if reduced then 1 else entry.count do
		local ribbon: Ribbon = {}
		ribbons[i] = ribbon
		for j = 1, joints do
			local point = Instance.new("Attachment")
			point.Name = "TreeSwirl"
			point.Parent = entry.part
			ribbon[j] = point
		end
		local hot = entry.color:Lerp(white, if i == 2 then 0.72 else 0.37)
		local width = math.clamp(entry.radius * 0.105, 0.12, 0.55)
			* (if reduced then 0.69 elseif i == 2 then 0.58 else 1)
		for j = 1, joints - 1 do
			local beam = Instance.new("Beam")
			local from, to = (j - 1) / (joints - 1), j / (joints - 1)
			beam.Name = "SwirlRibbon"
			beam.Attachment0, beam.Attachment1 = ribbon[j], ribbon[j + 1]
			beam.Color = ColorSequence.new(entry.color:Lerp(hot, from), entry.color:Lerp(hot, to))
			beam.FaceCamera = true
			beam.Segments = 6
			beam.Width0 = width * math.sin(math.pi * from) ^ 1.25
			beam.Width1 = width * math.sin(math.pi * to) ^ 1.25
			beam.CurveSize0 = entry.radius * 0.39 + entry.height * 0.034
			beam.CurveSize1 = beam.CurveSize0
			beam.Transparency = NumberSequence.new(
				0.84 - math.sin(math.pi * from) * (if reduced then 0.18 else 0.42),
				0.84 - math.sin(math.pi * to) * (if reduced then 0.18 else 0.42)
			)
			beam.LightEmission = 0.87
			beam.LightInfluence = 0
			beam.Parent = ribbon[j]
		end
	end
	return ribbons[1][2]
end

local function build(entry: Entry, now: number, reduced: boolean)
	local source = BlenderVfx.clone("tree_ribbon")
	local emitterParent: Attachment
	if source then
		local meshes = { source }
		for i = 2, if reduced then 1 else entry.count do
			local mesh = BlenderVfx.clone("tree_ribbon")
			if mesh then
				meshes[i] = mesh
			end
		end
		entry.meshes = meshes
		for i, mesh in meshes do
			local radius = entry.radius * (if i % 2 == 0 then 1.13 else 1)
			local rise = entry.height * (if i == 2 then 0.76 else 0.9)
			BlenderVfx.resize(mesh, Vector3.new(radius, rise, radius))
			mesh.part.Color = entry.color:Lerp(white, if i == 2 then 0.44 else 0.19)
			mesh.part.Transparency = if reduced then 0.71 elseif i == 2 then 0.55 else 0.36
			mesh.part.Name = "TreeSwirlMesh"
			mesh.part.Parent = entry.part
		end
		emitterParent = Instance.new("Attachment")
		emitterParent.Name = "TreeSwirlMotes"
		emitterParent.Parent = entry.part
		entry.mote = emitterParent
	else
		emitterParent = buildLegacy(entry, reduced)
	end
	draw(entry, now, reduced)
	if not reduced then
		Flipbook.emitter(emitterParent, Assets.Flipbooks.star.core, {
			name = "SwirlMotes",
			color = ColorSequence.new(entry.color:Lerp(white, 0.76), entry.color),
			width = NumberSequence.new(0.55, 0.17),
			rate = 2,
			lifetime = NumberRange.new(1.15, 1.85),
			speed = NumberRange.new(0.55, 1.18),
			spreadAngle = Vector2.new(13, 13),
			acceleration = Vector3.new(0, 0.47, 0),
			rotation = NumberRange.new(-45, 45),
			rotSpeed = NumberRange.new(-20, 20),
			startRandom = true,
		})
	end
end

local function clear(entry: Entry)
	local meshes, mote = entry.meshes, entry.mote
	if meshes then
		entry.meshes = nil
		for _, mesh in meshes do
			mesh.part:Destroy()
		end
	end
	if mote then
		entry.mote = nil
		mote:Destroy()
	end
	local ribbons = entry.ribbons
	if ribbons then
		entry.ribbons = nil
		for _, ribbon in ribbons do
			for _, point in ribbon do
				point:Destroy()
			end
		end
	end
end

local function nearer(a: Entry, b: Entry): boolean
	return a.squared < b.squared
end

function Swirl.start(): () -> ()
	if not RunService:IsClient() then
		return function() end
	end
	local entries: { [BasePart]: Entry } = {}
	local active: { [Entry]: boolean } = {}
	local nearby: { Entry } = {}
	local function add(instance: Instance)
		if instance:IsA("BasePart") and not entries[instance] then
			entries[instance] = describe(instance)
		end
	end
	local function remove(instance: Instance)
		if instance:IsA("BasePart") then
			local entry = entries[instance]
			if entry then
				entries[instance] = nil
				active[entry] = nil
				clear(entry)
			end
		end
	end
	local added = CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	local removed = CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end

	local wasReduced = false
	local function scan(now: number)
		local camera = Workspace.CurrentCamera
		local reduced = Motion.isReduced()
		if wasReduced ~= reduced then
			for entry in active do
				clear(entry)
			end
		end
		wasReduced = reduced
		table.clear(nearby)
		for entry in active do
			active[entry] = false
		end
		if camera then
			local position = camera.CFrame.Position
			for part, entry in entries do
				local delta = part.CFrame:PointToWorldSpace(entry.offset) - position
				local squared = delta:Dot(delta)
				local drawn = entry.ribbons ~= nil or entry.meshes ~= nil
				local limit = math.min(250, entry.distance + (if drawn then 12 else 0))
				if squared < limit * limit and part:IsDescendantOf(Workspace) then
					entry.squared = squared * (if drawn then 0.91 else 1)
					table.insert(nearby, entry)
				end
			end
		end
		table.sort(nearby, nearer)
		for i = 1, math.min(#nearby, maxVisible) do
			active[nearby[i]] = true
		end
		local ready = #nearby > 0 and BlenderVfx.ready("tree_ribbon")
		for entry, visible in active do
			if not visible then
				clear(entry)
				active[entry] = nil
			elseif not entry.meshes and (not entry.ribbons or ready) then
				clear(entry)
				build(entry, now, reduced)
			end
		end
	end
	-- Keep instance creation and LOD scans off the shared render loop.
	local running = true
	local scanner = task.spawn(function()
		while running do
			scan(os.clock())
			task.wait(0.25)
		end
	end)
	Motion.watch(script, 24, function(now)
		if not Motion.isReduced() then
			for entry in active do
				draw(entry, now, false)
			end
		end
	end)
	return function()
		if not running then
			return
		end
		running = false
		task.cancel(scanner)
		added:Disconnect()
		removed:Disconnect()
		Motion.unwatch(script)
		for part in entries do
			remove(part)
		end
	end
end

return Swirl
