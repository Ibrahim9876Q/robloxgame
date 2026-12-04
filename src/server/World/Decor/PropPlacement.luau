--!strict

local Bounds = require(script.Parent.Parent.MapBounds)
local BakedProps = require(script.Parent.BakedProps)
local Clusters = require(script.Parent.Clusters)
local Fallback = require(script.Parent.Fallback)
local Fixtures = require(script.Parent.Fixtures)
local Geometry = require(script.Parent.Geometry)
local Placement = require(script.Parent.Placement)
local Relics = require(script.Parent.Relics)
local Themes = require(script.Parent.Themes)
local Trees = require(script.Parent.Trees)

local PropPlacement = {}
type Slot = Fallback.Slot
type Builder = (Model, CFrame, Themes.Theme) -> ()

local builders: { [string]: Builder } = {
	gate = Fixtures.gate,
	lantern = Fixtures.lantern,
	fence = Fixtures.fence,
	wall = Fixtures.wall,
	stairs = Fixtures.stairs,
	bench = Fixtures.bench,
	crate = Fixtures.crate,
	barrels = Fixtures.barrels,
	banner = Fixtures.banner,
	mushroom = Relics.mushroom,
	rune = Relics.rune,
	orb = Relics.orb,
	statue = Relics.statue,
	glyph = Relics.glyph,
	crag = Clusters.crag,
	ruin = Clusters.ruin,
	mushroom_ring = Clusters.mushroomRing,
	monument = Clusters.monument,
	hero_statue = Clusters.heroStatue,
	pool = Clusters.pool,
	waterfall = Clusters.waterfall,
}
local clusterScales: { [string]: number } = { crag = 1.33, monument = 2.10, hero_statue = 1.22 }

local function buildProp(kind: string, frame: CFrame, theme: Themes.Theme, scale: number): Model
	local model = Geometry.model(theme.name .. " " .. kind:sub(1, 1):upper() .. kind:sub(2), frame)
	model:SetAttribute("MapProp", true)
	model:SetAttribute("DecorStyle", kind)
	if not BakedProps.build(kind, model, frame, theme) then
		builders[kind](model, frame, theme)
	end
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model
end

local function partCount(model: Model): number
	local total = 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			total += 1
		end
	end
	return total
end

function PropPlacement.place(
	parent: Instance,
	slot: Slot,
	style: string,
	theme: Themes.Theme,
	heightAt: Placement.Height,
	index: Placement.Index,
	capacity: number,
	withHero: boolean?
): (number, boolean)
	if capacity < 1 or slot.size.X <= 0 or slot.size.Z <= 0 then
		return 0, false
	end
	local frame = Placement.groundFrame(
		slot.cframe,
		heightAt,
		math.clamp(math.min(slot.size.X, slot.size.Z) * 0.19, 1.5, 4.2)
	)
	if not frame then
		return 0, false
	end
	local profile: Trees.Profile? = if style == "hero"
		then "hero"
		elseif style == "tree" then "garden"
		else nil
	local desired = if profile == "hero" then 2.55 else 1.10
	local scale = if profile
		then math.min(
			desired,
			slot.size.X / 12,
			slot.size.Z / 12,
			if slot.size.Y > 0 then slot.size.Y / 14.5 else desired
		)
		else clusterScales[style] or 1
	local tries = if style == "gate" then 2 else 3
	local landmark = profile == "hero" or style == "hero_statue"
	for attempt = 1, tries do
		local model = if profile
			then Trees.make(frame, theme.name, scale, theme, profile)
			elseif style == "grove" then Clusters.grove(
				frame,
				slot.size,
				theme,
				heightAt,
				scale,
				withHero == true
			)
			else buildProp(style, frame, theme, scale)
		if not model then
			scale *= 0.79
			continue
		end
		local box = Bounds.group(model, frame)
		local fit = Placement.fitRatio(box, frame, slot.size)
		local envelope = Placement.volume(
			box,
			if style == "banner" then 0.45 else 0,
			0,
			if style == "orb" then 0.65 else 0
		)
		if
			fit >= 1
			and (not landmark or Placement.landmarkHeight(box, frame.Position))
			and (style == "grove" or Placement.supported(
				box,
				frame,
				heightAt,
				if style == "glyph" then 0.2 elseif style == "crag" then 1.36 else 0.76
			))
			and (style == "grove" or Placement.footingsSupported(model, heightAt))
			and not Placement.blocked(index, envelope)
		then
			local count = partCount(model)
			if count <= capacity then
				if landmark then
					model:SetAttribute("DistrictLandmark", true)
				end
				model.Parent = parent
				Placement.insert(
					index,
					Placement.volume(
						box,
						if style == "banner" then 0.97 else 0.52,
						0,
						if style == "orb" then 0.65 else 0
					)
				)
				return count, landmark or model:GetAttribute("GroveHero") == true
			end
		end
		model:Destroy()
		if style == "gate" then
			if fit < 0.93 or attempt == 2 then
				break
			end
			scale *= 0.93
		else
			scale *= if fit < 1 then fit * 0.98 else 0.77
		end
	end
	return 0, false
end

function PropPlacement.supports(style: string): boolean
	return builders[style] ~= nil or style == "grove"
end

return PropPlacement
