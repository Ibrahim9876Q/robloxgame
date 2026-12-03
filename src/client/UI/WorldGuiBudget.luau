--!strict
local RunService = game:GetService("RunService")
local Scope = require(script.Parent.Scope)
local WorldContext = require(script.Parent.WorldContext)

local WorldGuiBudget = {
	ENABLE_RANGE = 120,
	DESTROY_RANGE = 180,
	BOARD_RANGE = 260,
	REFRESH = 0.2,
}

local LIMIT = 3000
local WORLD_LIMIT = 1500 -- Leave space for the active menu, HUD, toasts and effects.
local EFFECT_HEADROOM = 200
local REPLACE_MARGIN = 24
type Allocation = { cost: number, anchor: BasePart, keepVisible: boolean }
local allocations: { [LayerCollector]: Allocation } = {}
local mountedCost = 0
local plateCost = 0
local available = WORLD_LIMIT

local function release(gui: LayerCollector)
	local allocation = allocations[gui]
	if allocation then
		mountedCost -= allocation.cost
		if allocation.keepVisible then
			plateCost -= allocation.cost
		end
		allocations[gui] = nil
	end
end

local function makeRoom(cost: number, cutoff: number, position: Vector3, limit: number): boolean
	local distant: { { gui: LayerCollector, distance: number } } = {}
	local recoverable = 0
	for other, allocation in allocations do
		if allocation.keepVisible then
			continue
		end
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
		release(other.gui)
		other.gui:Destroy()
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
	keepVisible: boolean?
): boolean
	local cost = 1 + #gui:GetDescendants()
	local limit = if keepVisible then math.max(available, plateCost + cost) else available
	if mountedCost + cost > limit then
		local cutoff = if keepVisible
			then -1
			else math.min(
				(anchor.Position - position).Magnitude + REPLACE_MARGIN,
				WorldGuiBudget.ENABLE_RANGE
			)
		if not makeRoom(cost, cutoff, position, limit) then
			return false
		end
	end
	mountedCost += cost
	-- The title plates carry only two labels. Detail yields to them and can be rebuilt later.
	allocations[gui] = { cost = cost, anchor = anchor, keepVisible = keepVisible == true }
	if keepVisible then
		plateCost += cost
	end
	gui.Destroying:Once(function()
		release(gui)
	end)
	gui.Parent = playerGui
	return true
end

function WorldGuiBudget.detach(gui: LayerCollector)
	release(gui)
	gui:Destroy()
end

function WorldGuiBudget.fit(playerGui: PlayerGui, player: Player)
	local screenCost = math.max(0, #playerGui:GetDescendants() - mountedCost)
	available = math.clamp(LIMIT - EFFECT_HEADROOM - screenCost, 0, WORLD_LIMIT)
	local limit = math.max(available, plateCost)
	if mountedCost > limit then
		makeRoom(0, -1, WorldContext.position(player) or Vector3.zero, limit)
	end
end

function WorldGuiBudget.observe(playerGui: PlayerGui, player: Player)
	if not RunService:IsStudio() then
		return
	end
	local scope = Scope.new(playerGui)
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
		local count = #playerGui:GetDescendants()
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
