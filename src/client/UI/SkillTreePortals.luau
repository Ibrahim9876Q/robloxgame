--!strict
-- Ref 19 at 1920×1080: the rotating red flare spans ~350 px across the
-- portal opening, with a ~105 px dark core. Two counter-rotating texture
-- layers, hot RGB(255,79,97) and burgundy RGB(108,21,99), reproduce the
-- moving swirl inside the fixed RGB(242,14,73) rim. The art uses existing textures.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Motion = require(Shared.Effects.Motion)
local Textures = require(Shared.Effects.Textures)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Scope = require(script.Parent.Scope)
local WorldContext = require(script.Parent.WorldContext)

local Portal = {}
type Effect = {
	pivot: BasePart,
	gui: SurfaceGui,
	motion: { Tween },
	reduced: boolean,
}

local function layer(
	parent: SurfaceGui,
	name: string,
	key: Textures.Key,
	diameter: number,
	color: Color3,
	fade: number
): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(diameter, diameter)
	image.BackgroundTransparency = 1
	image.ImageColor3 = color
	image.ImageTransparency = fade
	image.Parent = parent
	Textures.bind(image, key)
	return image
end

local function mount(pivot: BasePart, reduced: boolean): Effect
	local gui = Instance.new("SurfaceGui")
	gui.Name = "UpgradeTreeVortex"
	gui.Face = Enum.NormalId.Front
	gui.Adornee = pivot
	gui.LightInfluence = 0
	gui.Brightness = 1.65
	gui.CanvasSize = Vector2.new(384, 384)
	gui.MaxDistance = 145
	gui.Parent = pivot
	local hot = layer(gui, "Outer Flare", "vortex", 0.97, Color3.fromRGB(255, 79, 97), 0.05)
	local well = layer(gui, "Gravitational Well", "galaxy", 0.79, Color3.fromRGB(108, 21, 99), 0.18)
	local rotations: { Tween } = {}
	if not reduced then
		table.insert(
			rotations,
			TweenService:Create(
				hot,
				TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = 360 }
			)
		)
		table.insert(
			rotations,
			TweenService:Create(
				well,
				TweenInfo.new(12, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = -360 }
			)
		)
		for _, motion in rotations do
			motion:Play()
		end
	end
	return { pivot = pivot, gui = gui, motion = rotations, reduced = reduced }
end

local function destroy(effect: Effect)
	for _, motion in effect.motion do
		motion:Cancel()
		motion:Destroy()
	end
	effect.gui:Destroy()
end

local function contains(volume: BasePart, position: Vector3): boolean
	local offset = volume.CFrame:PointToObjectSpace(position)
	local half = volume.Size * 0.5
	return math.abs(offset.X) <= half.X
		and math.abs(offset.Y) <= half.Y
		and math.abs(offset.Z) <= half.Z
end

function Portal.start(owner: Instance, treeIds: { string }, open: (string?) -> boolean)
	local player = Players.LocalPlayer
	local scope = Scope.new(owner)
	local portalIds = table.clone(treeIds)
	table.insert(portalIds, "LobbyPortal")
	local effect: Effect? = nil
	local inside: BasePart? = nil

	scope.onDestroy(function()
		Motion.unwatch(owner)
		if effect then
			destroy(effect)
			effect = nil
		end
	end)

	Motion.watch(owner, 12, function()
		local state = StateController.get()
		local position = WorldContext.position(player)
		local camera = Workspace.CurrentCamera
		local courts = WorldContext.folder("Trees")
		local cameraPosition = if camera then camera.CFrame.Position else nil
		local floor = if position then Motion.floor(position.Y) else nil
		local entry: BasePart? = nil
		local entryTree: string? = nil
		local closest: BasePart? = nil
		local best = math.huge

		if courts and floor then
			for _, id in portalIds do
				local court = courts:FindFirstChild(id)
				local volume = if court then court:FindFirstChild("PortalEntrance") else nil
				if
					not volume
					or not volume:IsA("BasePart")
					or Motion.floor(volume.Position.Y) ~= floor
				then
					continue
				end
				if position and contains(volume, position) then
					entry, entryTree = volume, id
				end
				local pivot = volume:FindFirstChild("PortalVortex")
				if not (pivot and pivot:IsA("BasePart") and cameraPosition) then
					continue
				end
				local offset = pivot.Position - cameraPosition
				local distance = offset:Dot(offset)
				local limit = if effect and effect.pivot == pivot then 144 else 120
				if distance <= limit * limit and distance < best then
					closest, best = pivot, distance
				end
			end
		end

		local reduced = state ~= nil and state.data.settings.reducedEffects
		if effect and (effect.pivot ~= closest or effect.reduced ~= reduced) then
			destroy(effect)
			effect = nil
		end
		if not effect and closest then
			effect = mount(closest, reduced)
		end
		if entry == nil then
			inside = nil
		elseif
			entry ~= inside
			and entryTree
			and state
			and open(if entryTree == "LobbyPortal" then nil else entryTree)
		then
			inside = entry
		end
	end)
end

return Portal
