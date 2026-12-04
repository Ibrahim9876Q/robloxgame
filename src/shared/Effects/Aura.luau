--!strict
local RunService = game:GetService("RunService")

local Types = require(script.Parent.Parent.Types)
local Air = require(script.Parent.AuraAir)
local Ascendant = require(script.Parent.AuraAscendant)
local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)
local Presets = require(script.Parent.AuraPresets)
local RarestAura = require(script.Parent.RarestAura)
local Shapes = require(script.Parent.AuraShapes)
local Spectacle = require(script.Parent.AuraSpectacle)
local Textures = require(script.Parent.Textures)

local Aura = {}

local auraHeights: { [string]: number } = {
	emberheart = 8.2,
	frostveil = 9.5,
	stormborn = 12.2,
	duskweaver = 9.7,
	solaris = 16.8,
	voidtouched = 12.25,
	starforged = 9.2,
	eclipse = 9,
	celestial_crown = 10.85,
	primordial = 22.5,
}

local function overhead(
	anchor: Attachment,
	title: Types.TitleDef,
	reduced: boolean,
	altitude: number
)
	local order = title.order
	local gui = Instance.new("BillboardGui")
	gui.Name = "AuraTitle"
	gui.Adornee = anchor
	gui.Size = UDim2.fromScale(4.6 + order * 0.25, 0.76 + order * 0.044)
	gui.MaxDistance = 90 + order * 3
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.StudsOffsetWorldSpace = Vector3.new(0, altitude, 0)

	local name = Instance.new("TextLabel")
	name.Name = "Title"
	name.Size = UDim2.fromScale(1, 0.7)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBlack
	name.Text = title.name
	name.TextColor3 = Fx.white
	name.TextScaled = true
	name.Parent = gui
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16 + order
	limit.Parent = name
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = Color3.fromRGB(12, 8, 19)
	stroke.Thickness = 2.8
	stroke.Transparency = 0.1
	stroke.Parent = name

	local accent = if title.id == "eclipse" then Color3.fromRGB(255, 185, 93) else title.secondary
	local gradient =
		Fx.gradient(name, title.primary:Lerp(Fx.white, 0.25), accent:Lerp(Fx.white, 0.37))
	if order == 14 or order == 15 then
		gradient.Color = Fx.rainbow
	end
	gradient.Rotation = -12
	if not reduced then
		gradient.Offset = Vector2.new(-0.48, 0)
		Fx.tween(
			gradient,
			TweenInfo.new(2.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{
				Offset = Vector2.new(0.48, 0),
				Rotation = 21,
			}
		)
	end
	if order >= 8 then
		local trim = Instance.new("Frame")
		trim.Name = "RarityGlint"
		trim.AnchorPoint = Vector2.new(0.5, 0)
		trim.Position = UDim2.fromScale(0.5, 0.67)
		trim.Size = UDim2.fromScale(0.58, 0.025)
		trim.BackgroundColor3 = Fx.white
		trim.BorderSizePixel = 0
		local sheen = Fx.gradient(trim, title.primary, title.secondary)
		sheen.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		trim.Parent = gui
	end

	local odds = Instance.new("TextLabel")
	odds.Name = "Odds"
	odds.Position = UDim2.fromScale(0, 0.72)
	odds.Size = UDim2.fromScale(1, 0.28)
	odds.BackgroundTransparency = 1
	odds.Font = Enum.Font.GothamBold
	odds.Text = Fx.odds(title.chance)
	odds.TextColor3 = title.primary:Lerp(Fx.white, 0.57)
	odds.TextStrokeColor3 = stroke.Color
	odds.TextStrokeTransparency = 0.12
	odds.TextScaled = true
	odds.Parent = gui
	gui.Parent = anchor
end

local function layerPalette(title: Types.TitleDef, layer: Presets.Layer): ColorSequence
	if layer.tint == "rainbow" then
		return Fx.rainbow
	elseif layer.tint == "primary" then
		return ColorSequence.new(title.primary)
	elseif layer.tint == "secondary" then
		return ColorSequence.new(title.secondary)
	end
	return ColorSequence.new(title.primary, title.secondary)
end

local function mountLayer(
	pivot: BasePart,
	title: Types.TitleDef,
	layer: Presets.Layer,
	height: number,
	index: number,
	reduced: boolean,
	steps: { (number) -> () }
)
	local rate = if reduced then math.max(2, math.floor(layer.rate * 0.38)) else layer.rate
	local y = layer.height * height / 5.2
	local attachment = Fx.attach(pivot, Vector3.new(0, y, 0))
	local emitter = Fx.particles(
		pivot,
		layer.texture,
		layerPalette(title, layer),
		rate,
		NumberRange.new(layer.lifetime * 0.62, layer.lifetime),
		NumberRange.new(layer.speed * 0.5, layer.speed),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, layer.size * 0.52),
			NumberSequenceKeypoint.new(0.32, layer.size),
			NumberSequenceKeypoint.new(1, layer.size * (if layer.dim then 1.48 else 0.15)),
		})
	)
	emitter.Parent = attachment
	if title.order >= 6 and layer.texture == Fx.spark then
		Textures.bind(emitter, "star")
	end
	emitter.Acceleration = Vector3.new(0, layer.lift, 0)
	emitter.SpreadAngle = Vector2.new(layer.spread, layer.spread)
	emitter.EmissionDirection = layer.direction or Enum.NormalId.Top
	if layer.streak then
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Rotation = NumberRange.new(0)
	end
	if layer.dim then
		emitter.LightEmission = if title.id == "wanderer" then 0.45 else 0.34
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.32, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	local sweep = layer.sweep
	if sweep and not reduced then
		local speed = (if title.id == "voidtouched" then -1 else 1) * (1.65 + index * 0.46)
		table.insert(steps, function(t)
			local angle = t * speed + index * 2.13
			local radius = if title.id == "voidtouched"
				then sweep * (0.65 + 0.3 * math.sin(t * 3))
				else sweep
			attachment.Position = Vector3.new(
				math.cos(angle) * radius,
				y + 0.24 * math.sin(angle * 1.75),
				math.sin(angle) * radius
			)
		end)
	end
	if (title.order >= 10 or title.id == "duskweaver") and layer.dim then
		Air.clearNearCamera(emitter, attachment, steps, 3.3 + layer.size * 0.5)
	end
end

local function noop() end

local function footOffset(root: BasePart, humanoid: Humanoid?): number
	local hips = if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
		then humanoid.HipHeight
		else 2
	return root.Size.Y * 0.5 + hips
end

local function render(character: Model, titleId: string, distant: boolean): () -> ()
	local title = Fx.title(titleId)
	local layers = Presets[titleId]
	local ascendant = Ascendant.style(titleId)
	if not RunService:IsClient() or not title or (not layers and not ascendant) then
		return noop
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return noop
	end

	local foot = footOffset(root, character:FindFirstChildOfClass("Humanoid"))
	local head = character:FindFirstChild("Head")
	local top = if head and head:IsA("BasePart")
		then root.CFrame:PointToObjectSpace(head.Position).Y + head.Size.Y * 0.5
		else 2.5
	local height = math.max(foot + top, 3.5)
	local reduced = Motion.isReduced()
	local simplified = reduced or distant
	local folder = Instance.new("Folder")
	folder.Name = "EssenceAura"
	folder.Parent = character
	local pivot = Fx.pivot("AuraOrigin", root.CFrame * CFrame.new(0, -foot, 0), folder)
	Fx.weld(pivot, root)
	local scale = Ascendant.scale(height)
	local authoredHeight = if ascendant then ascendant.altitude * scale else auraHeights[titleId]
	local altitude = if simplified
		then height + 0.92
		else math.max(height + 0.92, authoredHeight or 0)
	overhead(Fx.attach(pivot, Vector3.zero), title, simplified, altitude)

	local steps: { (number) -> () } = {}
	if ascendant then
		Ascendant.build(pivot, title, ascendant, steps, scale, simplified)
	elseif title.order >= 10 then
		local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		RarestAura.build(
			pivot,
			root,
			if chest and chest:IsA("BasePart") then chest else root,
			title,
			steps,
			simplified
		)
	elseif layers then
		for i, layer in layers do
			if i == 1 or not simplified then
				mountLayer(pivot, title, layer, height, i, simplified, steps)
			end
		end
		if not reduced then
			Spectacle.build(pivot, title, steps, distant)
		end
	end
	if not simplified then
		if title.order < 10 then
			Shapes.build(pivot, title, height, steps)
		end
		if title.order >= 5 then
			local color = if title.id == "voidtouched" then title.secondary else title.primary
			local softLight = title.order >= 10 or title.id == "duskweaver"
			local center = Fx.attach(
				pivot,
				Vector3.new(0, if title.id == "voidtouched" then 6.8 else height * 0.3, 0)
			)
			local light = Fx.light(
				center,
				color,
				if softLight then 12.5 else 8 + title.order * 1.05,
				if softLight then 0.92 else 0.75 + title.order * 0.11
			)
			if title.order >= 8 then
				local brightness = if softLight then 0.87 else 0.63 + title.order * 0.093
				local pulse = if softLight then 0.21 else 0.45
				table.insert(steps, function(t)
					light.Brightness = brightness
						+ pulse * math.sin(t * (if title.id == "stormborn" then 21 else 2.1))
				end)
			end
		end
		if title.order >= 9 then
			local rim = Instance.new("Highlight")
			rim.Name = "AuraRim"
			rim.Adornee = character
			rim.DepthMode = Enum.HighlightDepthMode.Occluded
			rim.FillColor = title.primary
			rim.FillTransparency = 0.92
			rim.OutlineColor = if title.id == "eclipse" then title.primary else title.secondary
			rim.OutlineTransparency = if title.order >= 13 then 0.29 else 0.61
			rim.Parent = folder
		end
	end

	if #steps > 0 then
		local start = os.clock()
		Motion.watch(folder, if ascendant then 30 else 60, function(now)
			for _, step in steps do
				step(now - start)
			end
		end, root)
	end

	local cleaned = false
	return function()
		if not cleaned then
			cleaned = true
			folder:Destroy()
		end
	end
end

function Aura.apply(character: Model, titleId: string): () -> ()
	return render(character, titleId, false)
end

function Aura.applyDistant(character: Model, titleId: string): () -> ()
	return render(character, titleId, true)
end

-- Use the title's signature particle layer around the ankles. The primary slot
-- owns the overhead title, lights and large-scale effects.
function Aura.applySecondary(character: Model, root: BasePart, titleId: string): Attachment?
	local title = Fx.title(titleId)
	local layers = Presets[titleId]
	local layer = if layers then layers[1] else Ascendant.secondary(titleId)
	if not RunService:IsClient() or Motion.isReduced() or not title or not layer then
		return nil
	end

	local foot = footOffset(root, character:FindFirstChildOfClass("Humanoid"))
	local height = math.clamp(layer.height * 0.25, 0.16, 0.85)
	local mount = Fx.attach(root, Vector3.new(0, -foot + height, 0))
	mount.Name = "SecondaryTitleAura"
	mount:SetAttribute("TitleId", titleId)
	local emitter = Fx.particles(
		mount,
		layer.texture,
		layerPalette(title, layer),
		math.clamp(math.round(layer.rate * 0.3), 2, 8),
		NumberRange.new(layer.lifetime * 0.35, layer.lifetime * 0.58),
		NumberRange.new(layer.speed * 0.22, layer.speed * 0.44),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, layer.size * 0.32),
			NumberSequenceKeypoint.new(0.27, layer.size * 0.62),
			NumberSequenceKeypoint.new(1, layer.size * 0.20),
		})
	)
	emitter.Brightness = 0.8
	emitter.LightEmission = 0.4
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.LockedToPart = true
	local spread = math.min(layer.spread, 75)
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.24, if layer.dim then 0.67 else 0.42),
		NumberSequenceKeypoint.new(0.7, 0.74),
		NumberSequenceKeypoint.new(1, 1),
	})
	if title.order >= 6 and layer.texture == Fx.spark then
		Textures.bind(emitter, "star")
	end
	return mount
end

return Aura
