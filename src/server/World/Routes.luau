--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Paths = require(script.Parent.MapPaths)
local SurfaceArt = require(script.Parent.SurfaceArt)
local Placement = require(game:GetService("ReplicatedStorage").Shared.Mesh.BakedPlacement)

local Routes = {}
local bends: { [string]: number } = {
	rune_sanctum = -12,
	aura_shrine = -12,
	storm_spire = -22,
	starfall_isle = -22,
	twilight_field = -25,
	lunar_crater = -21,
	comet_reach = -20,
	rift = -22,
	astral_field = -21,
	solar_array = -24,
	nebula_drift = -23,
	void_singularity = -22,
	constellation_peak = -24,
}

local function retainingWalls(
	parent: Instance,
	district: Layout.District,
	from: Vector3,
	to: Vector3,
	bend: number
)
	if district.center.Y - from.Y < 5 then
		return
	end
	local lower = Paths.point(from, to, bend, 0.54)
	local upper = Paths.point(from, to, bend, 0.68)
	local across = (upper - lower).Unit:Cross(Vector3.yAxis)
	for _, side in { -1, 1 } do
		local offset = across * (side * 15.5)
		local a, b = lower + offset, upper + offset
		local low = assert(Layout.heightOnFloor(district.floor, a))
		local high = assert(Layout.heightOnFloor(district.floor, b))
		local start = Vector3.new(a.X, low, a.Z)
		local finish = Vector3.new(b.X, high, b.Z)
		local top = CFrame.lookAt(start:Lerp(finish, 0.5), finish)
		local length = (finish - start).Magnitude
		local rock = district.stone:Lerp(Build.charcoal, 0.47)
		local wall = Build.part(
			parent,
			"Terrace Retaining Wall",
			Vector3.new(4.5, 5.5, length),
			top * CFrame.new(0, -1.31, 0),
			Enum.Material.Rock,
			rock
		)
		local coping = Build.part(
			parent,
			"Terrace Coping",
			Vector3.new(5.15, 0.68, length - 0.35),
			top * CFrame.new(0, 1.58, 0),
			Enum.Material.Limestone,
			rock:Lerp(Build.bone, 0.3)
		)
		local options: Placement.Props = {
			name = "Baked Terrace Walls and Coping",
			parent = parent,
			cframe = top,
			scale = Vector3.new(1, 1, length / 16),
			floor = district.floor,
			floorWide = true,
			color = Build.white:Lerp(district.accent, 0.24),
			fallbackShape = "None",
		}
		if Placement.place("paths12/terrace_wall", options) then
			SurfaceArt.hide(wall)
			SurfaceArt.hide(coping)
		end
	end
end

function Routes.sign(ctx: Build.Context, id: Build.ZoneId)
	local gate = Build.model(ctx.gates, id, Enum.ModelStreamingMode.Atomic)
	local site = Layout.boardSites()["Gate/" .. id]
	gate:SetAttribute("ZoneId", id)
	gate:SetAttribute("Floor", site.floor)
	gate.PrimaryPart = Build.placeBoard(gate, "Gate/" .. id, Build.zone(id).accent, "Sign")
end

function Routes.connect(
	ctx: Build.Context,
	parent: Instance,
	district: Layout.District,
	id: Build.ZoneId
)
	local model = Build.model(parent, "District Approach", Enum.ModelStreamingMode.Persistent)
	model:SetAttribute("MapRoute", id)
	local axis = district.frame.LookVector
	local level = Layout.floors[district.floor]
	local center = level.center
	local distance = (district.center - center):Dot(axis)
	local start = if district.floor == 1 then 96 else 49
	local finish = distance - (if district.floor == 1 then 40 else 57)
	model:SetAttribute("RouteStart", center + axis * start)
	model:SetAttribute("RouteEnd", center + axis * finish)
	local bend = bends[id]
	model:SetAttribute("RouteBend", bend)
	local from, to = center + axis * start, center + axis * finish
	Paths.curved(model, district, from, to, if district.floor == 1 then 13 else 14, bend)
	retainingWalls(model, district, from, to, bend)
	Routes.sign(ctx, id)
end

return Routes
