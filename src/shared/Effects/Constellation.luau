--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local Constellation = {}
type State = "idle" | "next" | "done"
type Trace = { points: { Vector3 }, last: { Vector3 } }
local byBoard = setmetatable({} :: { [Instance]: Trace }, { __mode = "k" })
local padState = setmetatable({} :: { [BasePart]: State }, { __mode = "k" })
local nextColor = Color3.fromRGB(255, 211, 106)
local doneColor = Color3.fromRGB(154, 211, 255)

local function surface(pad: BasePart): Vector3
	local size = pad.Size * 0.5
	local frame = pad.CFrame
	local y = math.abs(frame.RightVector.Y) * size.X
		+ math.abs(frame.UpVector.Y) * size.Y
		+ math.abs(frame.LookVector.Y) * size.Z
	return pad.Position + Vector3.yAxis * (y + 0.15)
end

local function draw(
	from: Vector3,
	to: Vector3,
	color: ColorSequence,
	pivot: BasePart,
	duration: number
)
	local a = Fx.attach(pivot, from - pivot.Position)
	local b = Fx.attach(pivot, from - pivot.Position)
	local beam = Fx.beam(a, b, color, 0.35, 0.22)
	beam.Transparency = NumberSequence.new(0.07, 0.23)
	beam.Segments = 1
	Fx.tween(
		b,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = to - pivot.Position }
	)
end

function Constellation.pad(pad: BasePart, state: State)
	local previous = padState[pad]
	local old = pad:FindFirstChild("ConstellationGlyph")
	if previous == state and (state == "idle" or old) then
		return
	end
	padState[pad] = state
	if old then
		old:Destroy()
	end
	pad.Color = if state == "done"
		then doneColor
		elseif state == "next" then nextColor
		else Color3.fromRGB(70, 80, 110)
	local position = surface(pad)
	local parent = pad.Parent
	if parent then
		local trace = byBoard[parent]
		if not trace then
			trace = { points = {}, last = {} }
			byBoard[parent] = trace
		end
		if state == "done" and not table.find(trace.points, position) then
			table.insert(trace.points, position)
			trace.last = table.clone(trace.points)
		elseif previous == "done" and state == "idle" then
			table.clear(trace.points)
		end
	end
	if state == "idle" then
		return
	end
	local pivot = Fx.pivot("ConstellationGlyph", CFrame.new(position), pad)
	local palette = ColorSequence.new(pad.Color, Fx.white)
	local radius = math.max(pad.Size.X, pad.Size.Y, pad.Size.Z) * 0.48
	local ring = Geometry.circle(
		pivot,
		palette,
		if state == "next" then 6 else 4,
		if state == "next" then 0.54 else 1,
		0.17,
		0.88
	)
	if state == "next" then
		local light = Fx.light(pivot, pad.Color, 13, 1.5)
		local quiet: boolean? = nil
		Motion.watch(pivot, 19, function(t)
			local reduced = Motion.isReduced() or not Cosmos.near(position, 130)
			if reduced then
				if not quiet then
					Geometry.resize(ring, radius, 0, CFrame.identity)
					light.Enabled = false
				end
				quiet = true
				return
			end
			if quiet then
				light.Enabled = true
			end
			quiet = false
			Geometry.resize(
				ring,
				radius * (1.04 + 0.12 * math.sin(t * 4)),
				-t * 1.2,
				CFrame.identity
			)
			light.Brightness = 1.1 + 0.72 * math.sin(t * 4)
		end)
	else
		Geometry.resize(ring, radius, 0, CFrame.identity)
	end
	if state == "done" and previous == "next" and Cosmos.near(position, 110) then
		local trace = if parent then byBoard[parent] else nil
		local points = if trace then trace.points else nil
		if points and #points > 1 then
			draw(points[#points - 1], position, palette, pivot, 0.24)
		end
		Cosmos.sparks(pivot, palette, 12, 8, 0.66)
	end
end

function Constellation.complete(center: Vector3, color: Color3)
	if not Cosmos.near(center, 180) then
		return
	end
	local palette = ColorSequence.new(color, color:Lerp(Fx.white, 0.7))
	local pivot =
		Fx.pivot("ConstellationTraced", CFrame.new(center + Vector3.yAxis * 0.28), Workspace)
	Debris:AddItem(pivot, 2.3)
	Cosmos.wave(pivot, palette, 1, 19, 0.9, 0.46)
	Cosmos.sparks(pivot, palette, 42, 21, 1.12)
	local world = Workspace:FindFirstChild("World")
	local board = world and world:FindFirstChild("Constellation")
	local trace = if board then byBoard[board] else nil
	local points = if trace and #trace.last >= 2 then trace.last else nil
	if trace then
		table.clear(trace.points)
	end
	if Motion.isReduced() then
		return
	end
	if points then
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			task.delay((i - 2) * 0.11, function()
				if pivot.Parent then
					draw(a + Vector3.yAxis * 0.3, b + Vector3.yAxis * 0.3, palette, pivot, 0.2)
				end
			end)
		end
	end
	local crown = Geometry.circle(pivot, palette, 4, 0.64, 0.2, 0.85)
	Motion.watch(pivot, 24, function(t)
		Geometry.resize(crown, 6, t * 0.8, CFrame.new(0, 2, 0) * CFrame.Angles(0.25, 0, -0.2))
	end)
end

return Constellation
