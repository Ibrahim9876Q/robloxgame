--!strict
local RunService = game:GetService("RunService")
local Scope = require(script.Parent.Scope)
local WorldContext = require(script.Parent.WorldContext)

local WorldGuiBudget = {
	ENABLE_RANGE = 120,
	DESTROY_RANGE = 180,
	INTERACTION_RANGE = 72,
	REFRESH = 0.2,
}

local LIMIT = 3000
local WORLD_LIMIT = 1500 -- Leave space for the active menu, HUD, toasts and effects.
local EFFECT_HEADROOM = 200
local REPLACE_MARGIN = 24
type Allocation = {
	cost: number,
	anchor: BasePart,
	originalQuery: boolean?,
	destroying: RBXScriptConnection,
}
local allocations: { [LayerCollector]: Allocation } = {}
local mountedCost = 0
local available = WORLD_LIMIT

local function release(gui: LayerCollector)
	local allocation = allocations[gui]
	if allocation then
		mountedCost -= allocation.cost
		allocations[gui] = nil
		allocation.destroying:Disconnect()
		if allocation.originalQuery ~= nil and allocation.anchor.Parent then
			allocation.anchor.CanQuery = allocation.originalQuery
		end
	end
end

function WorldGuiBudget.park(gui: LayerCollector, anchor: BasePart)
	release(gui)
	gui.Parent = anchor
	if gui:IsA("SurfaceGui") then
		gui.Active = false
	end
end

local function makeRoom(cost: number, cutoff: number, position: Vector3, limit: number): boolean
	local distant: { { gui: LayerCollector, distance: number } } = {}
	local recoverable = 0
	for other, allocation in allocations do
		local origin = allocation.anchor
		local distance = if origin:IsDescendantOf(workspace)
			then (origin.Position - position).Magnitude
			else math.huge
		if distance > cutoff then
			table.insert(distant, { gui = other, distance = distance })
			recoverable += allocation.cost
		end
	end
	if mountedCost + cost - recoverable > limit then
		return false
	end
	table.sort(distant, function(a, b)
		return a.distance > b.distance
	end)
	for _, other in distant do
		local allocation = allocations[other.gui]
		if allocation.originalQuery ~= nil then
			WorldGuiBudget.park(other.gui, allocation.anchor)
		else
			WorldGuiBudget.detach(other.gui)
		end
		if mountedCost + cost <= limit then
			break
		end
	end
	return true
end

function WorldGuiBudget.attach(
	gui: LayerCollector,
	playerGui: PlayerGui,
	anchor: BasePart,
	position: Vector3,
	resident: boolean?
): boolean
	local cost = 1 + #gui:GetDescendants()
	if mountedCost + cost > available then
		local cutoff = math.min(
			(anchor.Position - position).Magnitude + REPLACE_MARGIN,
			WorldGuiBudget.ENABLE_RANGE
		)
		if not makeRoom(cost, cutoff, position, available) then
			return false
		end
	end
	mountedCost += cost
	allocations[gui] = {
		cost = cost,
		anchor = anchor,
		originalQuery = if resident then anchor.CanQuery else nil,
		destroying = gui.Destroying:Once(function()
			release(gui)
		end),
	}
	if resident and gui:IsA("SurfaceGui") then
		anchor.CanQuery = true
		gui.Active = true
	end
	gui.Parent = playerGui
	return true
end

function WorldGuiBudget.detach(gui: LayerCollector)
	release(gui)
	gui:Destroy()
end

function WorldGuiBudget.fit(playerGui: PlayerGui, player: Player): number
	-- Some boards add rows as their data arrives, after the initial attachment.
	for gui, allocation in allocations do
		if gui.Parent == playerGui then
			local cost = 1 + #gui:GetDescendants()
			mountedCost += cost - allocation.cost
			allocation.cost = cost
		else
			release(gui)
		end
	end
	local count = #playerGui:GetDescendants()
	local screenCost = math.max(0, count - mountedCost)
	available = math.clamp(LIMIT - EFFECT_HEADROOM - screenCost, 0, WORLD_LIMIT)
	if mountedCost > available then
		local before = mountedCost
		makeRoom(0, -1, WorldContext.position(player) or Vector3.zero, available)
		count -= before - mountedCost
	end
	return count
end

function WorldGuiBudget.observe(playerGui: PlayerGui, player: Player)
	local scope = Scope.new(playerGui)
	local studio = RunService:IsStudio()
	local peaks: { [number]: number } = {}
	local elapsed = 0
	local peak = 0
	local overBudget = false
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 1 then
			return
		end
		elapsed = 0
		local count = WorldGuiBudget.fit(playerGui, player)
		if not studio then
			return
		end
		local position = WorldContext.position(player)
		local zone = if position then WorldContext.zoneAt(position) else nil
		local over = count > LIMIT
		playerGui:SetAttribute("Phase9GuiCount", count)
		if count > peak then
			peak = count
			playerGui:SetAttribute("Phase9GuiPeak", peak)
		end
		if zone and count > (peaks[zone.floor] or 0) then
			peaks[zone.floor] = count
			playerGui:SetAttribute("Phase9GuiFloor" .. zone.floor .. "Peak", count)
		end
		if over and not overBudget then
			warn(string.format("[Phase 9 GUI] %d PlayerGui descendants, budget %d", count, LIMIT))
		end
		overBudget = over
	end))
end

return WorldGuiBudget
