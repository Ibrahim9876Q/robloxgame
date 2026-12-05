--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local FloorAccess = require(Shared.FloorAccess)
local Net = require(Shared.Net)

local SCAN_INTERVAL = 0.06
local DENIAL_INTERVAL = 4
local DURATION = 2
local CENTER_TIME = 0.16
local EXIT_TIME = 0.32

type Stop = {
	trigger: BasePart,
	from: number,
	to: number,
	source: CFrame,
	arrival: CFrame,
	exit: CFrame,
}
type Ride = {
	stop: Stop,
	root: BasePart,
	humanoid: Humanoid,
	start: CFrame,
	shaftEnd: CFrame,
	elapsed: number,
}

local rides: { [Player]: Ride } = {}
local FloorLift = {}

function FloorLift.isRiding(player: Player): boolean
	return rides[player] ~= nil
end

local function stopFrom(trigger: Instance): Stop?
	if not trigger:IsA("BasePart") then
		return nil
	end
	local from, to = trigger:GetAttribute("From"), trigger:GetAttribute("To")
	local source, arrival, exit =
		trigger:GetAttribute("FromCFrame"),
		trigger:GetAttribute("ToCFrame"),
		trigger:GetAttribute("ReturnCFrame")
	if
		typeof(from) == "number"
		and typeof(to) == "number"
		and math.abs(to - from) == 1
		and typeof(source) == "CFrame"
		and typeof(arrival) == "CFrame"
		and typeof(exit) == "CFrame"
	then
		return {
			trigger = trigger,
			from = from,
			to = to,
			source = source,
			arrival = arrival,
			exit = exit,
		}
	end
	return nil
end

local function contains(trigger: BasePart, position: Vector3): boolean
	local point = trigger.CFrame:PointToObjectSpace(position)
	local half = trigger.Size / 2
	return math.abs(point.X) <= half.X
		and math.abs(point.Y) <= half.Y
		and math.abs(point.Z) <= half.Z
end

local function move(root: BasePart, frame: CFrame)
	root.CFrame = frame
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function ease(from: CFrame, to: CFrame, fraction: number): CFrame
	return from:Lerp(
		to,
		TweenService:GetValue(fraction, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	)
end

local function pose(ride: Ride): CFrame
	local elapsed, stop = ride.elapsed, ride.stop
	local exitStart = DURATION - EXIT_TIME
	if elapsed < CENTER_TIME then
		return ease(ride.start, stop.source, elapsed / CENTER_TIME)
	elseif elapsed < exitStart then
		return ease(stop.source, ride.shaftEnd, (elapsed - CENTER_TIME) / (exitStart - CENTER_TIME))
	end
	return ease(ride.shaftEnd, stop.arrival, (elapsed - exitStart) / EXIT_TIME)
end

local function finish(player: Player, ride: Ride)
	rides[player] = nil
	if ride.root.Parent then
		ride.root.Anchored = false
	end
end

function FloorLift.init() end

function FloorLift.start()
	local state = require(script.Parent.StateService)
	local folder = workspace:WaitForChild("World"):WaitForChild("Lifts")
	local stops: { Stop } = {}
	for _, trigger in folder:GetChildren() do
		local stop = stopFrom(trigger)
		if stop then
			table.insert(stops, stop)
		end
	end

	local notify = Net.event("Notify")
	local deniedAt: { [Player]: number } = {}
	local function scan()
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if rides[player] then
				continue
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				not root
				or not root:IsA("BasePart")
				or root.Anchored
				or not humanoid
				or humanoid.Health <= 0
			then
				continue
			end
			for _, stop in stops do
				if not contains(stop.trigger, root.Position) then
					continue
				end
				if stop.to > stop.from then
					local data = state.get(player)
					local locked = if data
						then FloorAccess.lockedFloor(data.zones, stop.to)
						else nil
					if not data or locked then
						move(root, stop.exit)
						if now - (deniedAt[player] or -math.huge) >= DENIAL_INTERVAL then
							deniedAt[player] = now
							local text = if locked
								then `Floor {stop.to} is locked. {locked.requirement.label}.`
								else "Your progress is still loading."
							notify:FireClient(player, { text = text, kind = "info" })
						end
						break
					end
				end
				root.Anchored = true
				rides[player] = {
					stop = stop,
					root = root,
					humanoid = humanoid,
					start = root.CFrame,
					shaftEnd = CFrame.new(stop.source.X, stop.arrival.Y, stop.source.Z)
						* stop.arrival.Rotation,
					elapsed = 0,
				}
				break
			end
		end
	end

	local elapsed = 0
	local updates = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= SCAN_INTERVAL then
			elapsed %= SCAN_INTERVAL
			scan()
		end
		for player, ride in rides do
			if ride.humanoid.Health <= 0 or ride.root.Parent ~= player.Character then
				finish(player, ride)
				continue
			end
			ride.elapsed = math.min(ride.elapsed + dt, DURATION)
			move(ride.root, pose(ride))
			if ride.elapsed >= DURATION then
				finish(player, ride)
			end
		end
	end)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		local ride = rides[player]
		if ride then
			finish(player, ride)
		end
		deniedAt[player] = nil
	end)
	script.Destroying:Once(function()
		updates:Disconnect()
		leaving:Disconnect()
		for player, ride in rides do
			finish(player, ride)
		end
		table.clear(deniedAt)
	end)
end

return FloorLift
