--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)

local WorldMotion = {}
type Animate = (now: number, camera: Vector3, reduced: boolean) -> ()
type Spec =
	{ distance: number, start: (Instance) -> (Animate?, (() -> ())?), skipReduced: boolean? }
type Track = {
	origin: Vector3,
	floor: number,
	distance: number,
	spec: Spec,
	update: Animate?,
	reset: (() -> ())?,
	far: boolean?,
}

local function shimmer(instance: Instance, kind: string): (Animate?, (() -> ())?)
	if not instance:IsA("BasePart") then
		return nil, nil
	end
	local part = instance
	local frame, color, transparency = part.CFrame, part.Color, part.Transparency
	local seed = part.Position.X * 0.159 + part.Position.Z * 0.27
	local borderIndex = instance:GetAttribute("BorderIndex")
	local phase = if typeof(borderIndex) == "number" then (borderIndex - 1) / 8 else 0
	local light = if kind == "lantern" then part:FindFirstChildOfClass("PointLight") else nil
	local brightness = if light then light.Brightness else 0
	local runner: Part?
	local runnerColor = color:Lerp(
		Color3.fromRGB(65, 192, 255),
		if color.R > 0.75 and color.G > 0.75 and color.B > 0.75 then 0.67 else 0.22
	)
	if kind == "border" then
		local streak = Fx.part(
			"FieldLightRunner",
			Vector3.new(part.Size.X * 0.68, 0.21, math.min(part.Size.Z * 0.32, 10)),
			frame,
			runnerColor,
			1
		)
		streak.Parent = part
		runner = streak
	end
	return function(t, _, reduced)
		local p = (t * 0.52 - phase) % 1
		if kind == "lantern" then
			local flicker = 0.51
				+ 0.3 * math.sin(t * 3.4 + seed)
				+ 0.15 * math.sin(t * 10 + seed * 2)
			local amount = if reduced then 0.5 else 1
			part.Color = color:Lerp(Fx.white, 0.39 * flicker * amount)
			part.Transparency = math.clamp(transparency + (1 - flicker) * 0.29 * amount, 0, 1)
			if light then
				light.Brightness = brightness * (1 + (flicker - 0.4) * 0.58 * amount)
			end
		elseif kind == "border" then
			local wave = (math.cos(p * math.pi * 2) * 0.5 + 0.5) ^ 4
			part.Transparency = math.clamp(transparency + 0.34 - wave * 0.34, 0, 1)
			if runner then
				local localPhase = (t + phase * 3.5) % 2.6 / 2.6
				runner.Transparency = if reduced
					then 1
					else 1 - math.sin(localPhase * math.pi) ^ 2 * 0.94
				runner.CFrame = frame
					* CFrame.new(
						0,
						part.Size.Y * 0.5 + 0.075,
						(0.5 - localPhase) * part.Size.Z * 0.98
					)
			end
		elseif kind == "haze" then
			part.Transparency = math.clamp(transparency + math.sin(t * 0.81 + seed) * 0.055, 0, 1)
			part.CFrame = frame
				+ Vector3.new(math.sin(t * 0.24 + seed) * 5.1, math.cos(t * 0.7 + seed) * 2.4, 0)
		else
			local sheen = (math.sin(t * 3.0 + seed) * 0.5 + 0.5) ^ 3
			part.Color = color:Lerp(Fx.white, sheen * 0.57)
		end
	end, function()
		if runner then
			runner:Destroy()
		end
		if part.Parent then
			part.Transparency, part.Color, part.CFrame = transparency, color, frame
		end
		if light and light.Parent then
			light.Brightness = brightness
		end
	end
end

local function rotate(instance: Instance, kind: string): (Animate?, (() -> ())?)
	if not instance:IsA("Model") then
		return nil, nil
	end
	local model = instance
	local frame = model:GetPivot()
	local center = instance:GetAttribute("OrbitCenter")
	local phaseAttribute =
		instance:GetAttribute(if kind == "mirror" then "MirrorIndex" else "OrbitPhase")
	local phase = if typeof(phaseAttribute) == "number" then phaseAttribute else 0
	if kind == "orbit" and typeof(center) ~= "Vector3" then
		return nil, nil
	end
	return function(t, _, reduced)
		if kind == "mirror" then
			local speed = if reduced then 0.37 else 0.7
			model:PivotTo(
				frame
					* CFrame.Angles(
						math.sin(t * speed + phase) * 0.17,
						math.sin(t * speed * 0.7 + phase) * 0.31,
						0
					)
			)
		elseif kind == "orbit" and typeof(center) == "Vector3" then
			local spin = CFrame.Angles(0, math.sin(t * 0.28 + phase) * 0.084, 0)
			local rise = Vector3.yAxis * (2.2 * math.sin(t * 0.51 + phase))
			model:PivotTo(
				CFrame.new(center + rise)
					* spin
					* CFrame.new(-center)
					* frame
					* CFrame.Angles(0, 0, math.sin(t * 0.58 + phase) * 0.24)
			)
		else
			model:PivotTo(frame * CFrame.Angles(0, t * 0.58 % (2 * math.pi), 0))
		end
	end, function()
		if model.Parent then
			model:PivotTo(frame)
		end
	end
end

type BridgeInlay = { part: BasePart, phase: number, original: number, changed: boolean }
local function bridge(instance: Instance): (Animate?, (() -> ())?)
	if not instance:IsA("Model") then
		return nil, nil
	end
	local inlays: { BridgeInlay } = {}
	for _, child in instance:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Current Inlay" then
			local phase = child:GetAttribute("FlowPhase")
			if typeof(phase) == "number" then
				table.insert(
					inlays,
					{ part = child, phase = phase, original = child.Transparency, changed = false }
				)
			end
		end
	end
	return function(t, camera, reduced)
		for _, inlay in inlays do
			local offset = inlay.part.Position - camera
			if offset:Dot(offset) < 145 ^ 2 then
				local angle = (t * (if reduced then 0.29 else 0.49) - inlay.phase * 2.5)
					* math.pi
					* 2
				local pulse = (math.cos(angle) * 0.5 + 0.5) ^ 5
				inlay.part.Transparency = math.clamp(
					inlay.original + 0.32 - pulse * (if reduced then 0.39 else 0.69),
					0,
					1
				)
				inlay.changed = true
			elseif inlay.changed then
				inlay.changed = false
				inlay.part.Transparency = inlay.original
			end
		end
	end, function()
		for _, inlay in inlays do
			if inlay.changed and inlay.part.Parent then
				inlay.part.Transparency = inlay.original
			end
		end
	end
end

local specs: { [string]: Spec } = {
	FxLantern = {
		distance = 112,
		start = function(i)
			return shimmer(i, "lantern")
		end,
	},
	FxBorderLight = {
		distance = 170,
		start = function(i)
			return shimmer(i, "border")
		end,
	},
	FxBoardTrim = {
		distance = 105,
		start = function(i)
			return shimmer(i, "trim")
		end,
	},
	FxNebulaHaze = {
		distance = 165,
		start = function(i)
			return shimmer(i, "haze")
		end,
	},
	FxMirror = {
		distance = 153,
		start = function(i)
			return rotate(i, "mirror")
		end,
	},
	FxOrbitDebris = {
		distance = 138,
		start = function(i)
			return rotate(i, "orbit")
		end,
		skipReduced = true,
	},
	FxAccretion = {
		distance = 178,
		start = function(i)
			return rotate(i, "disk")
		end,
		skipReduced = true,
	},
	FxBridge = { distance = 235, start = bridge },
}

function WorldMotion.start(isReduced: () -> boolean): () -> ()
	local owner = script
	local tracked: { [Instance]: Track } = {}
	local animating: { [Instance]: Track } = {}
	local connections: { RBXScriptConnection } = {}
	local function remove(instance: Instance)
		local item = tracked[instance]
		if item then
			tracked[instance] = nil
			animating[instance] = nil
			if item.reset then
				item.reset()
			end
		end
	end
	for tag, spec in specs do
		local function add(instance: Instance)
			if
				instance:IsA("PVInstance")
				and instance:IsDescendantOf(Workspace)
				and not tracked[instance]
			then
				local origin = instance:GetPivot().Position
				tracked[instance] = {
					origin = origin,
					floor = Motion.floor(origin.Y),
					distance = spec.distance,
					spec = spec,
				}
			end
		end
		table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(add))
		table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(remove))
		for _, instance in CollectionService:GetTagged(tag) do
			add(instance)
		end
	end
	local nextFar, nextScan = 0, 0
	Motion.watch(owner, 60, function(t)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local reduced = isReduced()
		local position = camera.CFrame.Position
		debug.profilebegin("CosmosWorldMotion")
		if t >= nextScan then
			nextScan = t + 0.24
			local character = Players.LocalPlayer.Character
			local root = character and character.PrimaryPart
			local floor = Motion.floor(if root then root.Position.Y else position.Y)
			for instance, item in tracked do
				local offset = position - item.origin
				local squared = offset:Dot(offset)
				local limit = item.distance + (if item.update then 21 else 0)
				item.far = squared > 3600
				local nearby = item.floor == floor
					and squared < limit * limit
					and not (reduced and item.spec.skipReduced)
				if nearby and not item.update then
					item.update, item.reset = item.spec.start(instance)
					if item.update then
						animating[instance] = item
					end
				elseif not nearby and item.reset then
					item.reset()
					item.update, item.reset = nil, nil
					animating[instance] = nil
				end
			end
		end
		local farStep = t >= nextFar
		if farStep then
			local interval = if reduced then 1 / 15 else 1 / 30
			nextFar = t + interval - math.min(t - nextFar, interval * 0.5)
		end
		for _, item in animating do
			local update = item.update
			if update and (farStep or not (item.far or reduced)) then
				update(t, position, reduced)
			end
		end
		debug.profileend()
	end)
	return function()
		Motion.unwatch(owner)
		for _, connection in connections do
			connection:Disconnect()
		end
		for instance in tracked do
			remove(instance)
		end
	end
end

return WorldMotion
