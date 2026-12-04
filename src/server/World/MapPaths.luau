--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Layout = require(script.Parent.Layout)

local Paths = {}
local AXIS = Vector3.yAxis
local STARDUST = Color3.fromRGB(174, 153, 169)

local function deck(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	width: number,
	stone: Color3,
	accent: Color3,
	name: string,
	step: boolean?,
	trim: number?
)
	local delta = to - from
	local length = delta.Magnitude
	if length < 0.05 then
		return
	end
	local pose = CFrame.lookAt(from:Lerp(to, 0.5), to)
	local part = Build.part(
		parent,
		name,
		Vector3.new(width, 1.7, length),
		pose * CFrame.new(0, -0.85, 0),
		if step then Enum.Material.Brick else Enum.Material.Sandstone,
		stone,
		true
	)
	part.CastShadow = false
	part:SetAttribute("MapWalkway", true)
	if step then
		return
	end
	for _, side in { -1, 1 } do
		if trim and trim ~= side and trim ~= 0 then
			continue
		end
		local x = side * (width / 2 - 0.52)
		Build.part(
			parent,
			"Path Edge Inlay",
			Vector3.new(0.24, 0.075, length - 0.04),
			pose * CFrame.new(x, 0.055, 0),
			Enum.Material.Neon,
			accent
		)
	end
end

function Paths.point(from: Vector3, to: Vector3, bend: number, progress: number): Vector3
	local side = (to - from).Unit:Cross(AXIS)
	local curve = math.sin(math.pi * progress) ^ 2
	return from:Lerp(to, progress) + side * (bend * curve)
end

local function height(floor: number, position: Vector3, side: Vector3): number
	local center = assert(Layout.heightOnFloor(floor, position), "Path center off ground")
	local left = Layout.heightOnFloor(floor, position + side) or center
	local right = Layout.heightOnFloor(floor, position - side) or center
	return math.max(center, left, right)
end

local function ribbons(
	parent: Instance,
	floor: number,
	from: Vector3,
	to: Vector3,
	bend: number,
	width: number,
	stone: Color3,
	accent: Color3,
	label: string
)
	local count = math.max(1, math.ceil((to - from).Magnitude / (if bend == 0 then 23 else 12)))
	local function station(t: number): Vector3
		local p = Paths.point(from, to, bend, t)
		local before = Paths.point(from, to, bend, math.max(0, t - 0.005))
		local after = Paths.point(from, to, bend, math.min(1, t + 0.005))
		local side = (after - before).Unit:Cross(AXIS) * width / 2
		local y = height(floor, p, side)
		return Vector3.new(p.X, y + 0.25, p.Z)
	end
	local points: { Vector3 } = { station(0) }
	local function sample(left: number, right: number, a: Vector3, b: Vector3, split: number)
		if split > 0 then
			local t = (left + right) / 2
			local middle = station(t)
			if math.abs(middle.Y - (a.Y + b.Y) / 2) > 0.2 then
				sample(left, t, a, middle, split - 1)
				sample(t, right, middle, b, split - 1)
				return
			end
		end
		table.insert(points, b)
	end
	local previous = points[1]
	for index = 1, count do
		local finish = station(index / count)
		sample((index - 1) / count, index / count, previous, finish, if bend == 0 then 2 else 1)
		previous = finish
	end
	for index = 2, #points do
		-- A shallow joint separates adjacent slabs around the turn.
		local a = points[index - 1] + AXIS * (((index - 1) % 2) * 0.043)
		local b = points[index] + AXIS * ((index % 2) * 0.043)
		local delta = b - a
		local run = Vector2.new(delta.X, delta.Z).Magnitude
		local rise = delta.Y
		local color = stone:Lerp(Color3.fromRGB(226, 197, 203), (index % 3) * 0.072)
		if math.abs(rise) / run > 0.27 then
			local treads = math.ceil(math.abs(rise) / 0.70)
			for step = 1, treads do
				local start = a:Lerp(b, (step - 1) / treads)
				local finish = a:Lerp(b, step / treads)
				local y = math.max(start.Y, finish.Y)
				deck(
					parent,
					Vector3.new(start.X, y, start.Z),
					Vector3.new(finish.X, y, finish.Z),
					width,
					color,
					accent,
					"Terrace Stair",
					true
				)
			end
		else
			-- Stagger the inlaid edge where it curves alongside terrain.
			local trim = if bend == 0
					or index == 2
					or index == #points
				then 0
				else (index % 2) * 2 - 1
			deck(parent, a, b, width, color, accent, label, false, trim)
		end
	end
end

function Paths.pave(
	island: Ground.Island,
	parent: Instance,
	from: Vector2,
	to: Vector2,
	width: number
)
	local start = Ground.at(island, from.X, 0, from.Y)
	local finish = Ground.at(island, to.X, 0, to.Y)
	local floor = math.clamp(math.floor(start.Y / 220 + 0.5) + 1, 1, #Layout.floors)
	-- Stay tangent to the short connecting approach at the district entrance.
	ribbons(
		parent,
		floor,
		start,
		finish,
		0,
		width,
		STARDUST:Lerp(island.stone, 0.3),
		island.accent,
		"District Paving"
	)
end

function Paths.curved(
	parent: Instance,
	district: Layout.District,
	from: Vector3,
	to: Vector3,
	width: number,
	bend: number
)
	ribbons(
		parent,
		district.floor,
		from,
		to,
		bend,
		width,
		STARDUST:Lerp(district.stone, 0.36),
		district.accent,
		"Curved Causeway"
	)
end

return Paths
