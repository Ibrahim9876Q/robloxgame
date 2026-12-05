--!strict
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(script.Parent.Parent.Types)
local AuraLayers = require(script.Parent.AuraLayers)
local Cosmos = require(script.Parent.Cosmos)
local FloorTwoRunes = require(script.Parent.FloorTwoRunes)
local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)

local Runes = {}
type RuneEffect = { holder: Part, burst: ParticleEmitter, nextOpen: number, pulse: number }
local active: { [string]: RuneEffect } = {}
local restores: { [Part]: () -> () } = {}

function Runes.stop(holder: Part)
	local restore = restores[holder]
	if restore then
		restores[holder] = nil
		restore()
	end
end

local function fire(
	parent: Attachment,
	color: Color3,
	secondary: Color3,
	rate: number,
	soft: boolean
)
	local flame = AuraLayers.mote(
		parent,
		if soft then "BrazierBloom" else "BrazierFlame",
		if soft then "glow" else "flameFlipbook",
		ColorSequence.new(color:Lerp(Fx.white, 0.16), secondary:Lerp(color, 0.24)),
		rate,
		NumberRange.new(0.45, 0.95),
		NumberRange.new(2.15, 3.7),
		if soft then 4.9 else 3.8
	)
	flame.SpreadAngle = Vector2.new(12, 12)
	flame.Rotation = NumberRange.new(-16, 16)
	flame.RotSpeed = NumberRange.new(-22, 22)
	flame.Brightness = if soft then 0.9 else 1.45
	flame.Acceleration = Vector3.yAxis * 2.6
	if soft then
		flame.Transparency = NumberSequence.new(0.71, 1)
	end
end

type Inlay = { part: BasePart, color: Color3, original: CFrame, role: string }

function Runes.idle(
	anchor: BasePart,
	def: Types.RuneAltarDef,
	reduced: boolean,
	locked: boolean,
	model: Model?
): Part
	local holder = Fx.pivot("RunicResonance", anchor.CFrame, anchor)
	local crystalLocal = Vector3.new(0, 6.1, 5.95)
	local shapes: { Inlay } = {}
	local brazierCount = 0
	if model then
		for _, child in model:GetDescendants() do
			local marked = child:GetAttribute("KitEffect")
			if not child:IsA("BasePart") then
				continue
			end
			local role = marked
			if child.Name == "CrystalFacet" then
				role = "Facet"
			elseif child.Name == "Brazier Embers" then
				role = "Brazier"
			elseif child.Name == "Constellation Glyph" or child.Name == "Resonance Ring" then
				role = "Glyph"
			end
			if typeof(role) ~= "string" then
				continue
			end
			if role == "Crystal" then
				crystalLocal = anchor.CFrame:PointToObjectSpace(child.Position)
			end
			if role == "Brazier" then
				brazierCount += 1
				if not locked then
					local at = anchor.CFrame:PointToObjectSpace(child.Position)
						+ Vector3.yAxis * 0.33
					local socket = Fx.attach(holder, at)
					fire(socket, def.color, def.secondary, if reduced then 4 else 8, false)
					if not reduced then
						fire(socket, def.color, def.secondary, 2, true)
					end
				end
			end
			table.insert(
				shapes,
				{ part = child, color = child.Color, original = child.CFrame, role = role }
			)
		end
	end
	if brazierCount == 0 and not locked then
		for _, sign in { -1, 1 } do
			fire(
				Fx.attach(holder, Vector3.new(sign * 7.75, 8.95, 4.5)),
				def.color,
				def.secondary,
				if reduced then 4 else 8,
				false
			)
		end
	end
	local socket = Fx.attach(holder, crystalLocal)
	local animateVortex = if not locked and anchor:GetAttribute("Floor") == 2
		then FloorTwoRunes.mount(holder, socket, crystalLocal, def.color, def.secondary, reduced)
		else nil
	local palette = ColorSequence.new(def.color:Lerp(Fx.white, 0.64), def.color)
	local burst = AuraLayers.mote(
		socket,
		"RuneOpenSparks",
		"star",
		palette,
		0,
		NumberRange.new(0.35, 0.69),
		NumberRange.new(6, 13),
		0.94
	)
	burst.SpreadAngle = Vector2.new(175, 175)
	burst.Drag = 4
	burst.Acceleration = Vector3.yAxis * -3.6
	local entry = { holder = holder, burst = burst, nextOpen = 0, pulse = 0 }
	if not locked then
		active[def.id] = entry
		local shimmer = AuraLayers.mote(
			socket,
			"CrystalShimmer",
			"glow",
			palette,
			if reduced then 2 else 4,
			NumberRange.new(0.8, 1.4),
			NumberRange.new(0.6, 1.6),
			5.25
		)
		shimmer.Transparency = NumberSequence.new(0.56, 1)
		local motes = AuraLayers.mote(
			Fx.attach(holder, crystalLocal - Vector3.yAxis * 4.2),
			"RisingSparks",
			"star",
			palette,
			if reduced then 3 else 7,
			NumberRange.new(0.8, 1.7),
			NumberRange.new(2.75, 4.4),
			0.63
		)
		motes.SpreadAngle = Vector2.new(35, 35)
		motes.Acceleration = Vector3.yAxis * 1.8
	end

	local field = Sigil.canvas(holder, 20, CFrame.new(0, 0.99, 0))
	local halo = Sigil.image(field, "shockwave", def.color, 0.94, if locked then 0.92 else 0.39, 2)
	local disk = Sigil.image(field, "rune", def.color, 0.76, if locked then 0.93 else 0.46, 3)
	if not locked then
		Sigil.image(field, "glow", def.secondary:Lerp(def.color, 0.5), 0.96, 0.64, 1)
	end

	Motion.watch(holder, if reduced then 15 elseif animateVortex then 30 else 60, function(now)
		local surge = math.clamp((entry.pulse - now) * 2.65, 0, 1)
		local wave = if locked then 0 else 0.5 + 0.5 * math.sin(now * 2.15)
		local lift = if locked or reduced then 0 else math.sin(now * 1.54) * 0.35 + surge * 0.47
		halo.ImageTransparency = if locked then 0.93 else 0.53 - 0.15 * wave - 0.28 * surge
		disk.Rotation = now * (if reduced then 6 else 16) % 360
		socket.Position = crystalLocal + Vector3.yAxis * lift
		if animateVortex then
			animateVortex(now, lift, surge)
		end
		for _, inlay in shapes do
			local bright = if locked
				then inlay.color:Lerp(def.secondary, 0.84)
				else def.color:Lerp(Fx.white, 0.07 + wave * 0.24 + surge * 0.65)
			inlay.part.Color = if inlay.role == "Facet"
				then bright:Lerp(def.secondary, 0.28)
				else bright
			if inlay.role == "Crystal" or inlay.role == "Facet" then
				inlay.part.CFrame = inlay.original + Vector3.yAxis * lift
			end
		end
	end)
	restores[holder] = function()
		if active[def.id] == entry then
			active[def.id] = nil
		end
		for _, inlay in shapes do
			if inlay.part.Parent then
				inlay.part.Color = inlay.color
				inlay.part.CFrame = inlay.original
			end
		end
	end
	holder.Destroying:Once(function()
		Runes.stop(holder)
	end)
	return holder
end

function Runes.open(altarId: Types.RuneAltarId, color: Color3)
	if not RunService:IsClient() then
		return
	end
	local entry = active[altarId]
	local now = os.clock()
	if not entry or now < entry.nextOpen then
		return
	end
	entry.nextOpen = now + 0.25
	entry.pulse = now + 0.37
	entry.burst.Color = ColorSequence.new(color:Lerp(Fx.white, 0.45), color)
	entry.burst:Emit(if Motion.isReduced() then 8 else 23)
end

function Runes.unlock(anchor: BasePart, color: Color3)
	if not RunService:IsClient() or not Cosmos.near(anchor.Position, 144) then
		return
	end
	local pivot = Fx.pivot("AltarUnlock", anchor.CFrame + Vector3.yAxis * 1.1, Workspace)
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.66), color)
	local reduced = Motion.isReduced()
	Cosmos.sparks(pivot, palette, if reduced then 10 else 24, 17, 1.35)
	if not reduced then
		Cosmos.wave(pivot, palette, 1.7, 12.5, 0.72, 0.44)
	end
	Debris:AddItem(pivot, 1.35)
end

return Runes
