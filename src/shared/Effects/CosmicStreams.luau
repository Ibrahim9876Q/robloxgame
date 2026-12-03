--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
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

return Streams
