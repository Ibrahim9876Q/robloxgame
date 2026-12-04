--!strict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UI = script.Parent.Parent.UI
local Gui = require(UI.Components.Gui)
local Style = require(UI.Kit.Style)
local Controls = require(UI.Kit.Controls)
local Glyphs = require(UI.Kit.Glyphs)
local Rows = require(UI.LeaderboardRows)
local Scope = require(UI.Scope)
local Budget = require(UI.WorldGuiBudget)
local Navigation = require(UI.Navigation)

local Leaderboard = {}
local PAGE_SIZE = 7
local COMPACT_PAGE_SIZE = 3
local ACCENT = Color3.fromRGB(91, 123, 231)

type Peer = {
	entry: Rows.Entry,
	playerSignals: { RBXScriptConnection },
	statsSignals: { RBXScriptConnection },
}

local function disconnect(connections: { RBXScriptConnection })
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function watch(player: Player, localPlayer: Player, changed: () -> ()): Peer
	local peer: Peer = {
		entry = {
			userId = player.UserId,
			name = player.DisplayName,
			classId = player:GetAttribute("Class"),
			essence = "-",
			ascensions = nil,
			isLocal = player == localPlayer,
		},
		playerSignals = {},
		statsSignals = {},
	}
	local function bindStats()
		disconnect(peer.statsSignals)
		local folder = player:FindFirstChild("leaderstats")
		local essenceChild = folder and folder:FindFirstChild("Essence")
		local ascensionsChild = folder and folder:FindFirstChild("Ascensions")
		local essence = if essenceChild and essenceChild:IsA("StringValue")
			then essenceChild
			else nil
		local ascensions = if ascensionsChild and ascensionsChild:IsA("IntValue")
			then ascensionsChild
			else nil
		local function read()
			-- StateService publishes BigNum.format() as a string, including values above 1e308.
			peer.entry.essence = if essence then essence.Value else "-"
			peer.entry.ascensions = if ascensions then ascensions.Value else nil
			changed()
		end
		if folder then
			table.insert(peer.statsSignals, folder.ChildAdded:Connect(bindStats))
			table.insert(peer.statsSignals, folder.ChildRemoved:Connect(bindStats))
		end
		if essence then
			table.insert(peer.statsSignals, essence:GetPropertyChangedSignal("Value"):Connect(read))
		end
		if ascensions then
			table.insert(
				peer.statsSignals,
				ascensions:GetPropertyChangedSignal("Value"):Connect(read)
			)
		end
		read()
	end
	local function childChanged(child: Instance)
		if child.Name == "leaderstats" then
			bindStats()
		end
	end
	table.insert(peer.playerSignals, player.ChildAdded:Connect(childChanged))
	table.insert(peer.playerSignals, player.ChildRemoved:Connect(childChanged))
	table.insert(
		peer.playerSignals,
		player:GetAttributeChangedSignal("Class"):Connect(function()
			peer.entry.classId = player:GetAttribute("Class")
			changed()
		end)
	)
	table.insert(
		peer.playerSignals,
		player:GetPropertyChangedSignal("DisplayName"):Connect(function()
			peer.entry.name = player.DisplayName
			changed()
		end)
	)
	bindStats()
	return peer
end

function Leaderboard.init() end

function Leaderboard.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	local screen, root = Gui.screen(playerGui, "EssenceLeaderboard", 12)
	local scope = Scope.new(screen)
	local panel = Gui.frame(root, "Leaderboard", UDim2.fromOffset(0, 0))
	panel.AnchorPoint = Vector2.new(1, 0)
	local chrome = Gui.frame(panel, "Rows", UDim2.fromScale(1, 1))
	Gui.panelFace(chrome, ACCENT)
	local columns = Gui.frame(chrome, "Columns", UDim2.fromScale(1, 1))
	Gui.panelFace(columns, ACCENT)
	local ascensionsHeading = Rows.headings(columns)
	local rows: { { root: Frame, draw: (Rows.Entry?) -> () } } = {}
	for index = 1, PAGE_SIZE do
		local frame, draw = Rows.new(chrome, index)
		rows[index] = { root = frame, draw = draw }
	end

	local expanded = true
	local compact = false
	local page, pages = 1, 1
	local pageSize = PAGE_SIZE
	local render: () -> ()
	local toggle = Controls.action(
		panel,
		"PLAYERS",
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0, 0),
		ACCENT,
		function()
			expanded = not expanded
			render()
		end,
		21
	)
	toggle.root.Name = "TogglePlayers"
	toggle.label.Size = UDim2.fromScale(0.72, 0.89)
	toggle.label.Position = UDim2.fromScale(0.18, 0.055)
	Glyphs.draw(toggle.root, "stats", UDim2.fromScale(0.14, 0.65), UDim2.fromScale(0.035, 0.175))
	local sparkle = Glyphs.draw(
		toggle.root,
		"sparkle",
		UDim2.fromScale(0.07, 0.44),
		UDim2.fromScale(0.91, 0.28)
	)

	local footer = Gui.frame(chrome, "Pages", UDim2.fromScale(1, 1))
	local pageLabel = Style.text(footer, "", {
		size = UDim2.fromScale(0.55, 1),
		position = UDim2.fromScale(0.225, 0),
		textSize = 15,
	})
	local previous = Controls.action(
		footer,
		"<",
		UDim2.fromScale(0.20, 1),
		UDim2.fromScale(0.015, 0),
		ACCENT,
		function()
			page -= 1
			render()
		end,
		18
	)
	local nextPage = Controls.action(
		footer,
		">",
		UDim2.fromScale(0.20, 1),
		UDim2.fromScale(0.785, 0),
		ACCENT,
		function()
			page += 1
			render()
		end,
		18
	)

	local peers: { [Player]: Peer } = {}
	local entries: { Rows.Entry } = {}
	local pending: thread? = nil
	local suppressed = false
	render = function()
		panel.Visible = not suppressed
		chrome.Visible = expanded
		sparkle.Visible = expanded
		toggle.label.Text = if expanded then "PLAYERS  -" else "PLAYERS  +"

		local view = root.AbsoluteSize
		local width = math.round(
			math.min(
				if compact then 250 else 400,
				view.X * (if view.X < view.Y then 0.80 elseif compact then 0.32 else 0.31)
			)
		)
		local headerHeight = if compact then 38 else 42
		local rowHeight = if compact then 23 else 34
		local edge = if compact then 6 else 9
		local gap = if compact then 3 else 4
		local toggleWidth = if expanded
			then width
			else math.min(width, if compact then 120 else 156)
		panel.Size = UDim2.fromOffset(width, headerHeight)
		panel.Position = UDim2.new(1, -edge, 0, edge)
		toggle.root.Position = UDim2.fromOffset(width - toggleWidth, 0)
		toggle.root.Size = UDim2.fromOffset(toggleWidth, headerHeight)
		if suppressed or not expanded then
			playerGui:SetAttribute("LeaderboardInset", 0)
			return
		end

		table.clear(entries)
		for _, peer in peers do
			table.insert(entries, peer.entry)
		end
		table.sort(entries, function(a, b)
			local aCount, bCount = a.ascensions or -1, b.ascensions or -1
			if aCount ~= bCount then
				return aCount > bCount
			end
			return if a.name == b.name then a.userId < b.userId else a.name < b.name
		end)
		pages = math.max(1, math.ceil(#entries / pageSize))
		page = math.clamp(page, 1, pages)
		local offset = (page - 1) * pageSize
		local y = gap
		columns.Size = UDim2.fromOffset(width - gap * 2, rowHeight - 4)
		columns.Position = UDim2.fromOffset(gap, y)
		y += rowHeight
		for index, row in rows do
			local entry = if index <= pageSize then entries[offset + index] else nil
			row.draw(entry)
			if entry then
				row.root.Size = UDim2.fromOffset(width - gap * 2, rowHeight)
				row.root.Position = UDim2.fromOffset(gap, y)
				y += rowHeight + gap
			end
		end
		footer.Visible = pages > 1
		if pages > 1 then
			footer.Position = UDim2.fromOffset(0, y)
			footer.Size = UDim2.fromOffset(width, rowHeight)
			pageLabel.Text = string.format("%d / %d", page, pages)
			previous.setEnabled(page > 1)
			nextPage.setEnabled(page < pages)
			y += rowHeight + gap
		end
		chrome.Position = UDim2.fromOffset(0, headerHeight + gap)
		chrome.Size = UDim2.fromOffset(width, y)
		panel.Size = UDim2.fromOffset(width, headerHeight + gap + y)
		playerGui:SetAttribute("LeaderboardInset", width + edge + gap)
	end

	local function schedule()
		if pending or not expanded or suppressed then
			return
		end
		pending = task.defer(function()
			pending = nil
			render()
		end)
	end
	local function add(peer: Player)
		if not peers[peer] then
			peers[peer] = watch(peer, player, schedule)
		end
	end
	local function remove(peer: Player)
		local record = peers[peer]
		if record then
			disconnect(record.playerSignals)
			disconnect(record.statsSignals)
			peers[peer] = nil
			schedule()
		end
	end
	local function fit()
		local view = root.AbsoluteSize
		local small = UserInputService.TouchEnabled or view.Y < 560 or view.X < 760
		if small ~= compact then
			compact = small
			ascensionsHeading.Text = if compact then "ASC." else "ASCENSIONS"
			pageSize = if compact then COMPACT_PAGE_SIZE else PAGE_SIZE
			page = 1
			expanded = not compact
		end
		render()
	end

	scope.add(Players.PlayerAdded:Connect(add))
	scope.add(Players.PlayerRemoving:Connect(remove))
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	scope.add(UserInputService.InputBegan:Connect(function(input, handled)
		if
			input.KeyCode == Enum.KeyCode.Tab
			and not handled
			and not UserInputService:GetFocusedTextBox()
			and not suppressed
		then
			expanded = not expanded
			render()
		end
	end))
	scope.add(Navigation.changed:Connect(function(pageId)
		suppressed = pageId ~= nil
		render()
	end))
	scope.onDestroy(function()
		for peer in peers do
			remove(peer)
		end
		if pending then
			task.cancel(pending)
		end
		playerGui:SetAttribute("LeaderboardInset", nil)
	end)
	for _, peer in Players:GetPlayers() do
		add(peer)
	end
	fit()
	Budget.fit(playerGui, player)
end

return Leaderboard
