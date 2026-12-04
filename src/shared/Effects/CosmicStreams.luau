--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Meshes = require(script.Parent.Atmosphere.Meshes)
local Motion = require(script.Parent.Motion)

local Streams = {}

function Streams.feed(from: Vector3, center: Vector3, color: Color3, amount: number, void: boolean)
	if not Cosmos.near(center, 220) or (center - from).Magnitude < 0.1 then
		return
	end
	local anchor =
		Fx.pivot(if void then "VoidAccretion" else "StardustFeed", CFrame.new(center), Workspace)
	local reduced = Motion.isReduced()
	local count = if reduced
		then 2
		else math.clamp(math.floor(3 + math.log10(math.max(1, amount))), 3, 10)
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.45), color)
	local beads: { Part } = table.create(count)
	for i = 1, count do
		local bead = Cosmos.orb(anchor, "Charge", CFrame.new(from), 0.36 + (i % 3) * 0.14, color, 1)
		Cosmos.trail(bead, palette, 0.64, 0.23)
		beads[i] = bead
	end
	local approach = from - center
	local up = Vector3.yAxis
	local side = up:Cross(approach)
	side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
	local forward = side:Cross(Vector3.yAxis)
	local start = os.clock()
	local duration = if reduced then 0.62 else 1.02
	Debris:AddItem(anchor, duration + count * 0.06 + 0.4)
	Motion.watch(anchor, if reduced then 24 else 44, function(t)
		for i, bead in beads do
			local progress = (t - start - (i - 1) * 0.059) / duration
			bead.Transparency = if progress < 0 or progress >= 1 then 1 else 0.08
			if progress >= 0 and progress <= 1 then
				local a = progress * (if void then 9.4 else 4.2) + i * 1.25
				local width = math.sin(progress * math.pi) * (if void then 10 else 4)
				local bend = side * math.sin(a) * width + forward * math.cos(a) * width
				local arc = Vector3.yAxis
					* (math.sin(progress * math.pi) * (if void then 5 else 2 + i * 0.42))
				local position = center + approach * (1 - progress ^ 1.35) + bend + arc
				bead.CFrame = CFrame.new(position)
			end
		end
	end)
end

export type Streak = {
	mesh: MeshPart?,
	anchor: BasePart?,
	direction: Vector3,
	from: Vector3,
	tail: Attachment?,
	core: Beam?,
	glow: Beam?,
	period: number,
	phase: number,
	duration: number,
	length: number,
}

local streakMask = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.68, 0.94),
	NumberSequenceKeypoint.new(0.9, 0.84),
	NumberSequenceKeypoint.new(1, 0.76),
})

function Streams.streak(
	parent: Instance,
	from: Vector3,
	direction: Vector3,
	color: Color3,
	period: number,
	phase: number,
	duration: number,
	length: number
): Streak
	local mesh = Meshes.part(
		"orbit_ribbon",
		parent,
		"Blender Meteor",
		CFrame.lookAlong(from, direction),
		Vector3.new(0.67, 0.58, length / 4.9),
		color
	)
	if mesh then
		mesh.Transparency = 1
		return {
			mesh = mesh,
			from = from,
			direction = direction,
			period = period,
			phase = phase,
			duration = duration,
			length = length,
		}
	end

	local anchor = Fx.pivot("Sky Streak", CFrame.new(from), parent)
	local tail = Fx.attach(anchor, -direction.Unit * length)
	local head = Fx.attach(anchor, Vector3.zero)
	local glow = Fx.beam(tail, head, ColorSequence.new(color), 0, 0.87)
	local core = Fx.beam(tail, head, ColorSequence.new(color, color:Lerp(Fx.white, 0.35)), 0, 0.32)
	for _, beam in { core, glow } do
		beam.Name = "Meteor Tail"
		beam.Transparency = streakMask
		beam.Enabled = false
	end
	glow.Brightness = 0.23
	core.Brightness = 0.7
	return {
		anchor = anchor,
		from = from,
		direction = direction,
		tail = tail,
		core = core,
		glow = glow,
		period = period,
		phase = phase,
		duration = duration,
		length = length,
	}
end

function Streams.stepStreak(streak: Streak, origin: Vector3, time: number, reduced: boolean)
	local age = (time + streak.phase) % streak.period
	local visible = not reduced and age < streak.duration
	local mesh = streak.mesh
	if mesh then
		if visible then
			local progress = age / streak.duration
			local head = origin + streak.from + streak.direction * progress
			mesh:PivotTo(CFrame.lookAlong(head, streak.direction))
			mesh.Transparency = 1 - math.sin(progress * math.pi) ^ 0.72 * 0.36
		elseif mesh.Transparency < 1 then
			mesh.Transparency = 1
		end
		return
	end

	local anchor, tail, core, glow = streak.anchor, streak.tail, streak.core, streak.glow
	if not anchor or not tail or not core or not glow then
		return
	end
	if visible then
		local progress = age / streak.duration
		anchor.Position = origin + streak.from + streak.direction * progress
		tail.Position = -streak.direction.Unit
			* (streak.length * math.sin(progress * math.pi) ^ 0.64)
	end
	if core.Enabled ~= visible then
		core.Enabled = visible
		glow.Enabled = visible
	end
end
return Streams
