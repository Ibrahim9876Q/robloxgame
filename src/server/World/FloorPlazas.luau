--!strict

local BakedPlacement = require(game:GetService("ReplicatedStorage").Shared.Mesh.BakedPlacement)
local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local PlazaFinish = require(script.Parent.PlazaFinish)
local Props = require(script.Parent.Props)
local TreePortal = require(script.Parent.TreePortal)
local Visuals = require(script.Parent.PropVisuals)

local FloorPlazas = {}
type Floor = Layout.Floor
FloorPlazas.levels = Layout.floors

local function floorDirectory(ctx: Build.Context, floor: Floor, index: number)
	Build.placeBoard(ctx.infoBoards, "floor" .. index, floor.color)
end

function FloorPlazas.build(ctx: Build.Context, geometry: Folder, index: number, floor: Floor)
	floorDirectory(ctx, floor, index)
	if index == 1 then
		return
	end
	local court = Build.model(geometry, "Arrival Court", Enum.ModelStreamingMode.Persistent)
	PlazaFinish.promenade(court, floor.center, floor.color, index)
	if index == 2 then
		local board = Layout.boardSites().floor2
		PlazaFinish.court(
			court,
			"Directory Forecourt",
			board.foot * CFrame.new(0, 0.24, -3),
			31,
			13,
			floor.color
		)
		for _, side in { -1, 1 } do
			Props.lantern(
				court,
				board.foot * Vector3.new(side * 13.5, 0.24, -1.5),
				floor.color,
				true
			)
			local bench: BakedPlacement.Props = {
				parent = court,
				cframe = board.foot * CFrame.new(side * 18, 0.2, -1),
				name = "Directory Bench",
				fallbackShape = "None",
			}
			BakedPlacement.place("propkit/bench", bench)
		end
	end
end

function FloorPlazas.treePortal(geometry: Folder, trees: Model)
	local base = FloorPlazas.levels[2].center + Vector3.new(-36, 0.19, 78)
	local anchor = Build.anchor(trees, "LobbyPortal", Vector3.one, CFrame.new(base))
	anchor:SetAttribute("Floor", 2)
	TreePortal.build(geometry, anchor, CFrame.lookAt(base, base - Vector3.zAxis))
end
local function terminal(
	geometry: Instance,
	base: Vector3,
	toward: Vector3,
	color: Color3,
	text: string,
	lift: number
): Vector3
	local terminalModel = Build.model(geometry, "Lift Terminal", Enum.ModelStreamingMode.Persistent)
	terminalModel:SetAttribute("MapLift", lift)
	geometry = terminalModel
	local front = CFrame.lookAt(base, base + toward)
	Visuals.place(geometry, "lift_portal", front, {
		name = "Lift Portal Ring",
		fallbackShape = "RingZ",
		fallbackColor = Build.charcoal,
	})
	Visuals.place(geometry, "lift_portal_inlay", front, {
		name = "Lift Portal Engraving",
		material = Enum.Material.Neon,
		color = color,
		fallbackShape = "RingZ",
	})

	local railGroup = "Lift Guards " .. lift .. " " .. base.Y
	Visuals.place(geometry, "lift_guard", front, {
		name = "Carved Shaft Guards",
		fallbackShape = "None",
		fallbackGroup = railGroup,
	})
	Visuals.place(geometry, "lift_guard_inlay", front, {
		name = "Shaft Guard Engraving",
		material = Enum.Material.Neon,
		color = color,
		fallbackShape = "None",
	})
	-- Leave the inward edge open. The trigger starts before the shaft cutout.
	for _, side in { -1, 1 } do
		local guard = Build.part(
			geometry,
			"Shaft Guard",
			Vector3.new(0.65, 3.1, 15.9),
			front * CFrame.new(side * 7.6, 1.45, 0.06),
			Enum.Material.Basalt,
			Build.slate,
			true
		)
		Visuals.failureFallback(guard, railGroup)
	end
	local back = Build.part(
		geometry,
		"Shaft Back Guard",
		Vector3.new(15.6, 3.1, 0.65),
		front * CFrame.new(0, 1.45, 7.6),
		Enum.Material.Basalt,
		Build.slate,
		true
	)
	Visuals.failureFallback(back, railGroup)
	local threshold = PlazaFinish.deck(
		geometry,
		"Lift Approach",
		front * CFrame.new(0, -0.49, -13.5),
		Vector3.new(14, 1.35, 12),
		color
	)
	threshold:SetAttribute("MapWalkway", true)
	Visuals.place(geometry, "lift_threshold_inlay", front * CFrame.new(0, 0.15, 0), {
		name = "Lift Threshold",
		material = Enum.Material.Neon,
		color = color,
		fallbackShape = "RingY",
	})
	Build.sign(geometry, "Lift Destination", front * CFrame.new(0, 17, 0.3), 14, 2.4, text, color)
	return toward
end

local function stop(
	ctx: Build.Context,
	base: Vector3,
	destination: Vector3,
	from: number,
	to: number,
	sourceInward: Vector3,
	destinationInward: Vector3
)
	local height = Vector3.yAxis * 3.8
	local trigger = Build.anchor(
		ctx.lifts,
		string.format("Floor%dTo%d", from, to),
		Vector3.new(11, 8, 16),
		CFrame.lookAt(base + Vector3.yAxis * 4.15, base + Vector3.yAxis * 4.15 + sourceInward)
	)
	trigger:SetAttribute("From", from)
	trigger:SetAttribute("To", to)
	trigger:SetAttribute("Floor", from)
	trigger:SetAttribute("FromCFrame", CFrame.lookAt(base + height, base + height - sourceInward))
	local exit = base + sourceInward * 14 + height
	trigger:SetAttribute("ReturnCFrame", CFrame.lookAt(exit, exit + sourceInward))
	-- Clear the paired trigger on arrival so a held movement input cannot loop between floors.
	local landing = destination + destinationInward * 14 + height
	local facing = if from == 1 and to == 2
		then Vector3.new(0, landing.Y, -8)
		else landing + destinationInward
	trigger:SetAttribute("ToCFrame", CFrame.lookAt(landing, facing))
end

function FloorPlazas.lift(
	ctx: Build.Context,
	floorGeometry: { Folder },
	from: number,
	_previousX: number,
	_previousZ: number
)
	local to = from + 1
	local lower = FloorPlazas.levels[from]
	local upper = FloorPlazas.levels[to]
	local site = Layout.liftSites[from]
	local base = Vector3.new(site.X, lower.center.Y, site.Y)
	local destination = Vector3.new(site.X, upper.center.Y, site.Y)
	local lowerInward = terminal(
		floorGeometry[from],
		base,
		Layout.liftInward[from],
		upper.color,
		"Floor " .. to .. " ↑",
		from
	)
	local upperInward = terminal(
		floorGeometry[to],
		destination,
		Layout.liftInward[from],
		lower.color,
		"Floor " .. from .. " ↓",
		from
	)
	stop(ctx, base, destination, from, to, lowerInward, upperInward)
	stop(ctx, destination, base, to, from, upperInward, lowerInward)

	local shaftModel =
		Build.model(floorGeometry[from], "Lift Shaft", Enum.ModelStreamingMode.Persistent)
	shaftModel:SetAttribute("MapLift", from)
	local midpoint = base:Lerp(destination, 0.5)
	local height = destination.Y - base.Y
	local across = Layout.liftInward[from]:Cross(Vector3.yAxis)
	-- Culling follows the player's current floor. Both floors need the full shaft
	-- while the player is travelling, even though only one set hydrates at a time.
	for _, floor in { from, to } do
		Visuals.place(shaftModel, "lift_column_beam", CFrame.new(midpoint), {
			name = "Lift Column",
			floor = floor,
			scale = Vector3.new(4.6, height, 4.6),
			material = Enum.Material.Neon,
			color = upper.color,
			transparency = 0.89,
			fallbackShape = "CylinderY",
		})
		for _, side in { -1, 1 } do
			Visuals.place(
				shaftModel,
				"lift_column_beam",
				CFrame.new(midpoint + across * (side * 5.15)),
				{
					name = "Lift Guide",
					floor = floor,
					scale = Vector3.new(0.09, height, 0.09),
					material = Enum.Material.Neon,
					color = upper.color,
					transparency = 0.30,
				}
			)
		end
	end
end

return FloorPlazas
