--!strict

local PlacementAudit = {}
local ORIGIN_RADIUS = 2
local LEGACY_GATE_ORIGIN = Vector3.new(0, 5, 0)
local MAX_BOUNDS_GAP = 10

local function sizeOnAxes(part: BasePart, axes: CFrame): Vector3
	local rotation = axes:ToObjectSpace(part.CFrame)
	local x, y, z = rotation.RightVector, rotation.UpVector, rotation.LookVector
	local half = part.Size / 2
	return Vector3.new(
		math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z,
		math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z,
		math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z
	)
end

local function beyondBounds(part: BasePart, axes: CFrame, low: Vector3, high: Vector3): boolean
	local center = axes:PointToObjectSpace(part.Position)
	local half = sizeOnAxes(part, axes)
	local gap = (low - (center + half)):Max(center - half - high):Max(Vector3.zero)
	return gap.Magnitude > MAX_BOUNDS_GAP
end

function PlacementAudit.originIssue(anchor: BasePart): string?
	if anchor:GetAttribute("BakedAllowOrigin") == true then
		return nil
	end
	local position = anchor.Position
	if
		position.Magnitude <= ORIGIN_RADIUS
		or (position - LEGACY_GATE_ORIGIN).Magnitude <= ORIGIN_RADIUS
	then
		return "anchor is within 2 studs of the origin"
	end
	return nil
end

function PlacementAudit.boundsIssue(anchor: BasePart): string?
	local parent = anchor.Parent
	while parent and not parent:IsA("Model") and not parent:IsA("BasePart") do
		parent = parent.Parent
	end
	if parent and parent:IsA("Model") and parent.Name == "BoardFrame" then
		parent = parent.Parent
	end
	if parent and parent:IsA("BasePart") then
		-- Board trim is checked against the face, which stays independent of the trim.
		local half = parent.Size / 2
		if beyondBounds(anchor, parent.CFrame, -half, half) then
			return "anchor is far from its board face"
		end
	elseif parent and parent:IsA("Model") then
		-- A model's GetBoundingBox includes the bad anchor and would mask the error.
		local low: Vector3? = nil
		local high: Vector3? = nil
		for _, peer in parent:GetDescendants() do
			if peer:IsA("BasePart") and peer ~= anchor and not peer:IsDescendantOf(anchor) then
				local at = peer.Parent
				while at and at ~= parent and at.Name ~= "Local Baked Visual" do
					at = at.Parent
				end
				if at == parent and peer.Name ~= "Local Baked Visual" then
					local half = sizeOnAxes(peer, CFrame.identity)
					local edgeLow, edgeHigh = peer.Position - half, peer.Position + half
					low = if low then low:Min(edgeLow) else edgeLow
					high = if high then high:Max(edgeHigh) else edgeHigh
				end
			end
		end
		if low and high and beyondBounds(anchor, CFrame.identity, low, high) then
			return "anchor is far from the rest of its parent model"
		end
	end
	return nil
end

function PlacementAudit.visualIssue(anchor: BasePart, visual: BasePart): string?
	local offset = anchor.CFrame:PointToObjectSpace(visual.Position)
	local joint = visual:FindFirstChildOfClass("Weld")
	local gap = if joint
		then (offset - joint.C0.Position).Magnitude
		else (offset:Abs() - anchor.Size / 2):Max(Vector3.zero).Magnitude
	if visual.Parent ~= anchor or gap > ORIGIN_RADIUS then
		return "Local Baked Visual is detached from its anchor"
	end
	return nil
end

return PlacementAudit
