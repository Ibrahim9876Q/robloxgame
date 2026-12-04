--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local BoardCards = require(script.Parent.BoardCards)
local BoardPlates = require(script.Parent.BoardPlates)
local Button = require(script.Parent.Components.Button)
local Gui = require(script.Parent.Components.Gui)
local Panel = require(script.Parent.Components.Panel)
local Milestone = require(script.Parent.Milestone)
local Theme = require(script.Parent.Theme)

local WayfindingBoard = {}
type Draw = (Types.ClientState) -> ()
local floorZones: { { Types.ZoneDef } } = {}
local floorColors = {
	Color3.fromRGB(223, 187, 248),
	Color3.fromRGB(255, 192, 97),
	Color3.fromRGB(150, 166, 255),
}
local icons: { [Types.ZoneId]: string } = {
	pale_hollow = "essence",
	rune_sanctum = "runes",
	aura_shrine = "crown",
	storm_spire = "energy",
	starfall_isle = "galaxy",
	twilight_field = "essence",
	lunar_crater = "moonstone",
	comet_reach = "cometShards",
	rift = "aether",
	astral_field = "sparkle",
	solar_array = "solarFlux",
	nebula_drift = "nebulaGas",
	void_singularity = "voidMatter",
	constellation_peak = "sparkle",
}
local directoryDescriptions: { [Types.ZoneId]: string } = {
	pale_hollow = "Collect Essence and Ascend.",
	rune_sanctum = "Open runes in the altar circle.",
	aura_shrine = "Roll titles and collect auras.",
	storm_spire = "Charge Energy on the pad.",
	starfall_isle = "Catch stars. Feed the Core.",
	twilight_field = "Collect richer Essence.",
	lunar_crater = "Mine for Moonstone.",
	comet_reach = "Recover comet shards.",
	rift = "Transcend for Aether.",
	astral_field = "Collect Essence in the sky.",
	solar_array = "Charge Flux in the beam.",
	nebula_drift = "Siphon gas from wisps.",
	void_singularity = "Feed for Void Matter.",
	constellation_peak = "Trace stars for Starlight.",
}

for _, zone in Config.Zones do
	local floor = floorZones[zone.floor]
	if not floor then
		floor = {}
		floorZones[zone.floor] = floor
	end
	table.insert(floor, zone)
end
for _, zones in floorZones do
	table.sort(zones, function(a, b)
		return a.order < b.order
	end)
end
WayfindingBoard.floorCount = #floorZones

function WayfindingBoard.isOpen(zone: Types.ZoneDef, state: Types.ClientState): boolean
	return zone.requirement.kind == "free" or state.data.zones[zone.id] == true
end

local function banner(surface: SurfaceGui, title: string, accent: Color3): Panel.Panel
	return Panel.new(
		surface,
		UDim2.fromScale(0.985, 0.982),
		UDim2.fromScale(0.0075, 0.009),
		title,
		accent,
		nil,
		true
	)
end

local function destination(
	parent: Frame,
	zone: Types.ZoneDef,
	size: UDim2,
	position: UDim2,
	compact: boolean,
	route: boolean?
): (boolean) -> ()
	local card = BoardCards.frame(parent, zone.id, size, position, zone.accent)
	BoardCards.icon(
		card,
		icons[zone.id],
		UDim2.fromScale(0.035, if compact then 0.4 else 0.5),
		UDim2.fromScale(if compact then 0.155 else 0.118, if compact then 0.61 else 0.8),
		zone.accent
	)
	local textX = if compact then 0.216 else 0.174
	local textWidth = if compact then 0.761 else 0.584
	local heading = BoardCards.line(
		card,
		if route then "Floor " .. zone.floor .. " Destination" else zone.name,
		UDim2.fromScale(textWidth, if compact then 0.377 else 0.37),
		UDim2.fromScale(textX, if compact then 0.029 else 0.11),
		if route then 71 else 64,
		true
	)
	heading.Name = "Destination"
	heading.TextColor3 = Theme.readable(zone.accent)
	local description = BoardCards.line(
		card,
		if route then zone.description else directoryDescriptions[zone.id],
		UDim2.fromScale(textWidth, if compact then 0.30 else 0.38),
		UDim2.fromScale(textX, if compact then 0.376 else 0.49),
		if route then 52 else 47,
		false,
		route
	)
	description.Name = "Description"
	local gate = BoardCards.line(
		card,
		Milestone.label(zone.requirement):gsub("^Requires ", ""),
		UDim2.fromScale(if compact then 0.61 else 0.214, if compact then 0.284 else 0.31),
		UDim2.fromScale(if compact then 0.083 else 0.768, if compact then 0.68 else 0.53),
		if compact then 42 else 40,
		true,
		not compact
	)
	gate.Name = "Requirement"
	gate.TextColor3 = Color3.fromRGB(255, 219, 168)
	gate.TextXAlignment = if compact then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center

	local chip = Gui.frame(
		card,
		"StatusChip",
		UDim2.fromScale(if compact then 0.269 else 0.192, if compact then 0.31 else 0.32),
		UDim2.fromScale(if compact then 0.704 else 0.781, if compact then 0.665 else 0.16)
	)
	local fill, rim = Gui.panelFace(chip, Theme.success, Theme.ink, true)
	local status = BoardCards.line(
		chip,
		"",
		UDim2.fromScale(0.9, 0.88),
		UDim2.fromScale(0.05, 0.06),
		if compact then 44 else 48,
		true
	)
	status.TextXAlignment = Enum.TextXAlignment.Center
	local lastOpen: boolean? = nil
	return function(open)
		if lastOpen == open then
			return
		end
		lastOpen = open
		gate.Visible = not open
		if not compact then
			chip.Position = UDim2.fromScale(0.781, if open then 0.34 else 0.16)
		end
		local color = if open then Theme.success else Color3.fromRGB(255, 179, 80)
		fill.Color = ColorSequence.new(Theme.ink:Lerp(color, 0.36), Theme.ink:Lerp(color, 0.14))
		rim.Color = Theme.ink:Lerp(color, 0.64)
		status.TextColor3 = Theme.readable(color)
		status.Text = if open then "OPEN" else "LOCKED"
	end
end

function WayfindingBoard.directory(surface: SurfaceGui, homeFloor: number): Draw
	local panel = banner(surface, "", floorColors[homeFloor])
	local header = panel.root:FindFirstChild("Header")
	if header and header:IsA("Frame") then
		header.Size = UDim2.fromScale(0.967, 0.182)
	end
	panel.body.Position = UDim2.fromScale(0.0195, 0.218)
	panel.body.Size = UDim2.fromScale(0.961, 0.764)
	local buttons: { Button.Button } = {}
	local cardDraws: { (boolean) -> () } = {}
	local current = homeFloor
	local page: Frame? = nil
	local lastState: Types.ClientState? = nil
	local function draw(state: Types.ClientState)
		lastState = state
		for index, zone in floorZones[current] do
			cardDraws[index](WayfindingBoard.isOpen(zone, state))
		end
	end

	local function selectFloor(floor: number)
		if current == floor and page then
			return
		end
		current = floor
		panel.setHeading("FLOOR " .. floor .. " DIRECTORY", floorColors[floor])
		for index, button in buttons do
			button.setAccent(if index == floor then floorColors[index] else Theme.line)
			button.root.Interactable = index ~= floor
			button.root.Selectable = index ~= floor
			button.label.TextColor3 = if index == floor then Theme.text else Theme.muted
		end
		if page then
			page:Destroy()
		end
		table.clear(cardDraws)
		local holder = Gui.frame(
			panel.body,
			"Destinations",
			UDim2.fromScale(0.99, 0.831),
			UDim2.fromScale(0.005, 0.155)
		)
		page = holder
		local zones = floorZones[floor]
		local columns = if #zones > 3 then 2 else 1
		local rows = math.ceil(#zones / columns)
		local xGap, yGap = 0.018, 0.035
		local width = (1 - xGap * (columns - 1)) / columns
		local height = (1 - yGap * (rows - 1)) / rows
		for index, zone in zones do
			local cell = index - 1
			cardDraws[index] = destination(
				holder,
				zone,
				UDim2.fromScale(width, height),
				UDim2.fromScale(
					cell % columns * (width + xGap),
					math.floor(cell / columns) * (height + yGap)
				),
				columns > 1
			)
		end
		if lastState then
			draw(lastState)
		end
	end

	for floor, color in floorColors do
		local button = Button.new(
			panel.body,
			"FLOOR " .. floor,
			UDim2.fromScale(0.318, 0.113),
			UDim2.fromScale(0.006 + (floor - 1) * 0.335, 0.014),
			color,
			function()
				selectFloor(floor)
			end,
			48
		)
		button.root.Name = "Floor" .. floor
		buttons[floor] = button
	end
	selectFloor(homeFloor)
	return draw
end

function WayfindingBoard.route(surface: SurfaceGui, zone: Types.ZoneDef): Draw
	local panel = banner(surface, string.upper(zone.name), zone.accent)
	local body = Gui.frame(panel.body, "Destination", UDim2.fromScale(1, 1))
	local setOpen = destination(
		body,
		zone,
		UDim2.fromScale(0.95, 0.86),
		UDim2.fromScale(0.025, 0.07),
		false,
		true
	)
	local lock = if zone.requirement.kind == "free"
		then nil
		else BoardPlates.locked(panel.body, Milestone.label(zone.requirement))
	return function(state)
		local open = WayfindingBoard.isOpen(zone, state)
		body.Visible = open
		setOpen(open)
		if lock then
			lock.Visible = not open
		end
	end
end

return WayfindingBoard
