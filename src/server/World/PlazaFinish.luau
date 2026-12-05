--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local SurfaceArt = require(script.Parent.SurfaceArt)

local PlazaFinish = {}
local SLATE = Color3.fromRGB(29, 36, 52)

function PlazaFinish.deck(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: Vector3,
	accent: Color3,
	asset: string?
): Part
	local deck =
		Build.part(parent, name, size, frame, Enum.Material.Slate, SLATE:Lerp(accent, 0.08), true)
	local key = asset or (if name == "Lift Approach" then "lift_approach" else "court")
	local scale = if key == "court"
		then size / Vector3.new(48, 1.1, 22)
		elseif key == "arrival_plaza_2" then Vector3.new(size.X / 74.4, 1, 1)
		else nil
	SurfaceArt.mount(
		parent,
		key,
		frame * CFrame.new(0, size.Y / 2, 0),
		scale,
		Color3.new(1, 1, 1):Lerp(accent, if key == "court" then 0.18 else 0.06),
		{ deck }
	)
	return deck
end

function PlazaFinish.court(
	parent: Instance,
	name: string,
	foot: CFrame,
	width: number,
	depth: number,
	accent: Color3
): Part
	local court = PlazaFinish.deck(
		parent,
		name,
		foot * CFrame.new(0, -0.34, 0),
		Vector3.new(width, 1.1, depth),
		accent,
		if name == "Spawn Plaza" then "spawn_plaza" else nil
	)
	court:SetAttribute("MapCourt", true)
	return court
end

function PlazaFinish.boardCourt(
	parent: Instance,
	name: string,
	width: number,
	depth: number,
	accent: Color3
)
	local site = Layout.boardSites()[name]
	PlazaFinish.court(
		parent,
		name .. " Plaza",
		site.foot * CFrame.new(0, 0, -depth / 2 + 3),
		width,
		depth,
		accent
	)
end

function PlazaFinish.promenade(parent: Instance, origin: Vector3, accent: Color3, floor: number)
	local center =
		CFrame.new(origin + (if floor == 2 then Vector3.new(0, 0, 65) else Vector3.new(2, 0, 6)))
	local base = PlazaFinish.deck(
		parent,
		"Arrival Plaza Foundation",
		center * CFrame.new(0, -0.48, 0),
		Vector3.new(if floor == 2 then 128 else 74.4, 1.3, 56.4),
		accent,
		"arrival_plaza_" .. floor
	)
	base:SetAttribute("MapCourt", true)
end

return PlazaFinish
