--!strict
local TweenService = game:GetService("TweenService")

local BlenderVfx = require(script.Parent.BlenderVfx)

local RollBurstMesh = {}

local function transform(piece: BlenderVfx.Piece, frame: CFrame, scale: number): CFrame
	return frame * CFrame.new(-piece.pivotOffset * scale)
end

local function fly(
	piece: BlenderVfx.Piece,
	view: ViewportFrame,
	color: Color3,
	from: CFrame,
	to: CFrame,
	startScale: number,
	endScale: number,
	duration: number
)
	local part = piece.part
	part.Color = color
	part.Size = (piece.size * startScale):Max(Vector3.one * 0.05)
	part.CFrame = transform(piece, from, startScale)
	part.Parent = view
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quart), {
		CFrame = transform(piece, to, endScale),
		Size = (piece.size * endScale):Max(Vector3.one * 0.05),
		Transparency = 1,
	}):Play()
end

function RollBurstMesh.play(
	parent: GuiObject,
	color: Color3,
	rank: number,
	duration: number
): boolean
	local waveReady = BlenderVfx.ready("shockwave")
	local shardReady = BlenderVfx.ready("burst_shard")
	if not (waveReady and shardReady) then
		return false
	end
	local wave = BlenderVfx.clone("shockwave")
	if not wave then
		return false
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "RuneImpactMeshes"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(224, 218, 242)
	view.LightColor = Color3.fromRGB(255, 246, 234)
	view.LightDirection = Vector3.new(-0.4, -0.85, -0.3)
	view.ZIndex = parent.ZIndex + 1
	local camera = Instance.new("Camera")
	camera.FieldOfView = 43
	camera.CFrame = CFrame.new(0, 0, 8)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	local facing = CFrame.Angles(-math.pi / 2, 0, 0.11)
	local radius = 1.49 + 0.151 * rank
	fly(
		wave,
		view,
		color,
		facing,
		facing * CFrame.Angles(0, 0.25, 0),
		0.39,
		radius,
		duration * 0.81
	)
	local hot = color:Lerp(Color3.new(1, 1, 1), 0.64)
	local count = 5 + math.floor(rank * 0.83)
	for i = 1, count do
		local shard = BlenderVfx.clone("burst_shard")
		if shard then
			local angle = (i - 1) * math.pi * 2 / count + math.sin(i * 7.2) * 0.148
			local rotation = CFrame.Angles(0.25 * math.sin(i), 0, angle - math.pi / 2)
			local vector = Vector3.new(math.cos(angle), math.sin(angle), 0)
			local reach = radius * (0.62 + (i % 3) * 0.17)
			fly(
				shard,
				view,
				if i % 3 == 0 then color else hot,
				CFrame.new(vector * 0.25) * rotation,
				CFrame.new(vector * reach) * rotation * CFrame.Angles(0, 0.48, 0.22),
				0.31 + rank * 0.023,
				0.17,
				duration * (0.75 + (i % 3) * 0.064)
			)
		end
	end
	return true
end

return RollBurstMesh
