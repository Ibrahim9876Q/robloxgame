--!strict
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local EssenceIdle = {}

local MAX_SPAWN_SWEEPS = 24
local SWEEP_DURATION = 0.34
local SPAWN_WINDOW = 0.48
local activeSweeps = 0

local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Include
groundRay.RespectCanCollide = true
groundRay.IgnoreWater = true
local rayWorld: Instance?

local pulseLife = 1.84
local pulseSize = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1.0),
	NumberSequenceKeypoint.new(0.48, 1.57),
	NumberSequenceKeypoint.new(1, 1.13),
})
local pulseAlpha = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.26, 0.79),
	NumberSequenceKeypoint.new(0.56, 0.65),
	NumberSequenceKeypoint.new(0.82, 0.83),
	NumberSequenceKeypoint.new(1, 1),
})

local function groundGlow(model: Model, detail: BasePart, tint: Color3)
	local world = Workspace:FindFirstChild("World")
	local geometry = world and world:FindFirstChild("Geometry")
	local parent = model.Parent
	if not geometry or not parent then
		return
	end
	if rayWorld ~= geometry then
		rayWorld = geometry
		groundRay.FilterDescendantsInstances = { geometry, Workspace.Terrain }
	end
	-- One projection per detail lifetime. The client controller can bob and rotate the
	-- drop independently, since this plate stays on the actual field surface.
	local hit = Workspace:Raycast(
		model:GetPivot().Position + Vector3.yAxis * 1.4,
		-Vector3.yAxis * 5,
		groundRay
	)
	if not hit or hit.Normal.Y < 0.67 then
		return
	end

	local holder = parent:FindFirstChild("EssenceGroundGlows")
	if not holder then
		local folder = Instance.new("Folder")
		folder.Name = "EssenceGroundGlows"
		folder.Parent = parent
		holder = folder
	end
	local normal = hit.Normal
	local across = normal:Cross(Vector3.zAxis).Unit
	local plate = Fx.part(
		"EssenceGroundGlow",
		Vector3.new(2.65, 0.025, 2.65),
		-- The floor's decorative inlays sit above the collision surface.
		CFrame.fromMatrix(hit.Position + normal * 0.165, across, normal),
		tint,
		1
	)
	plate.Parent = holder
	local surface = Sigil.surface(plate, Enum.NormalId.Top)
	surface.CanvasSize = Vector2.new(64, 64)
	surface.Brightness = 1.25
	surface.MaxDistance = 70
	local disc = Sigil.image(surface, "glow", tint, 1, 0.48, 1)
	disc.Name = "GlowDisc"
	detail.Destroying:Once(function()
		plate:Destroy()
	end)
end

local function spinShine(detail: BasePart, palette: ColorSequence)
	if activeSweeps >= MAX_SPAWN_SWEEPS then
		return
	end
	activeSweeps += 1
	local bottom = Fx.attach(detail, Vector3.zero)
	local top = Fx.attach(detail, Vector3.zero)
	bottom.Name = "SpawnShineOrbit"
	top.Name = "SpawnShineTip"
	bottom.Destroying:Once(function()
		activeSweeps -= 1
	end)
	local sweep = Instance.new("Trail")
	sweep.Name = "SpawnShine"
	sweep.Attachment0 = bottom
	sweep.Attachment1 = top
	sweep.Color = palette
	sweep.FaceCamera = true
	sweep.LightEmission = 0.85
	sweep.LightInfluence = 0
	sweep.Lifetime = 0.105
	sweep.MinLength = 0.045
	sweep.MaxLength = 1.65
	sweep.WidthScale = NumberSequence.new(0.92, 0)
	sweep.Transparency = NumberSequence.new(0.14, 1)
	sweep.Parent = bottom
	Textures.bind(sweep, "ray")

	local born = os.clock()
	local phase = math.random() * math.pi * 2
	Motion.watch(bottom, 36, function(now)
		local progress = (now - born) / SWEEP_DURATION
		if progress >= 1 then
			top:Destroy()
			bottom:Destroy()
			return
		end
		local angle = phase + (1 - (1 - progress) ^ 1.65) * math.pi * 2.15
		local radius = 0.88 + progress * 0.12
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local y = -0.18 + 1.36 * progress
		bottom.Position = Vector3.new(x, y, z)
		top.Position = Vector3.new(x * 0.98, y + 0.33, z * 0.98)
	end)
end

function EssenceIdle.start(
	model: Model,
	detail: BasePart,
	tip: ParticleEmitter,
	tint: Color3,
	palette: ColorSequence,
	born: number,
	firstDetail: boolean
)
	local halo = Fx.particles(
		Fx.attach(detail, Vector3.new(0, 0.47, 0)),
		Fx.soft,
		ColorSequence.new(tint),
		1 / pulseLife,
		NumberRange.new(pulseLife + 0.08),
		NumberRange.new(0),
		pulseSize
	)
	halo.Name = "PulsingHalo"
	halo.LockedToPart = true
	halo.LightEmission = 0.37
	halo.Brightness = 0.72
	halo.Transparency = pulseAlpha
	Textures.bind(halo, "glow")

	local function mount()
		groundGlow(model, detail, tint)
		halo:Emit(1)
		if firstDetail and os.clock() - born <= SPAWN_WINDOW then
			tip:Emit(3)
			spinShine(detail, palette)
		end
	end

	if model:IsDescendantOf(Workspace) then
		mount()
		return
	end
	local ancestry: RBXScriptConnection?
	ancestry = model.AncestryChanged:Connect(function()
		if detail.Parent and model:IsDescendantOf(Workspace) then
			if ancestry then
				ancestry:Disconnect()
				ancestry = nil
			end
			mount()
		end
	end)
	detail.Destroying:Once(function()
		if ancestry then
			ancestry:Disconnect()
		end
	end)
end

return EssenceIdle
