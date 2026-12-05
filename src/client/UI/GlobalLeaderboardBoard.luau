--!strict

local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Rules = require(Shared.GlobalLeaderboard)
local BigNum = require(Shared.Util.BigNum)
local Gui = require(script.Parent.Components.Gui)
local Controls = require(script.Parent.Kit.Controls)
local Style = require(script.Parent.Kit.Style)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

local GlobalLeaderboardBoard = {}
local PAGE_SIZE = 7
local YELLOW = Color3.fromRGB(255, 225, 151)
local DIM = Color3.fromRGB(57, 64, 86)

type Tab = { mode: Rules.Mode, caption: string }
type Spec = { title: string, tabs: { Tab } }
type Slot = { frame: Frame, rank: TextLabel, name: TextLabel, score: TextLabel }

local SPECS: { [Rules.Board]: Spec } = {
	Playtime = {
		title = "GLOBAL PLAYTIME",
		tabs = { { mode = "Daily", caption = "DAILY" }, { mode = "Overall", caption = "OVERALL" } },
	},
	Progress = {
		title = "GLOBAL PROGRESS",
		tabs = {
			{ mode = "Ascensions", caption = "MOST ASCENSIONS" },
			{ mode = "Rebirths", caption = "MOST REBIRTHS" },
		},
	},
	Spending = { title = "ROBUX SPENT", tabs = { { mode = "Robux", caption = "ROBUX" } } },
}

local function text(
	parent: Frame,
	caption: string,
	size: Vector2,
	position: Vector2,
	max: number,
	align: Enum.TextXAlignment?
): TextLabel
	return Style.text(parent, caption, {
		size = UDim2.fromScale(size.X, size.Y),
		position = UDim2.fromScale(position.X, position.Y),
		textSize = max,
		align = align,
	})
end

local function scoreText(mode: Rules.Mode, score: number): string
	if mode == "Daily" or mode == "Overall" then
		local hours = math.floor(score / 3600)
		local minutes = math.floor(score / 60) % 60
		local seconds = score % 60
		if hours > 0 then
			return `{hours}h {minutes}m`
		end
		return `{minutes}m {seconds}s`
	end
	return BigNum.format(BigNum.new(score))
end

local function makeRows(panel: Frame, accent: Color3): { Slot }
	local rows: { Slot } = {}
	for index = 1, PAGE_SIZE do
		local slot = Gui.frame(
			panel,
			"RankRow",
			UDim2.fromScale(0.94, 0.073),
			UDim2.fromScale(0.03, 0.253 + (index - 1) * 0.078)
		)
		slot.BackgroundColor3 = Theme.ink:Lerp(accent, if index % 2 == 0 then 0.15 else 0.25)
		slot.BackgroundTransparency = 0.06
		local rank = text(slot, "", Vector2.new(0.135, 0.9), Vector2.new(0.01, 0.05), 37)
		local name = text(
			slot,
			"",
			Vector2.new(0.565, 0.9),
			Vector2.new(0.16, 0.05),
			38,
			Enum.TextXAlignment.Left
		)
		local score = text(
			slot,
			"",
			Vector2.new(0.25, 0.9),
			Vector2.new(0.72, 0.05),
			36,
			Enum.TextXAlignment.Right
		)
		table.insert(rows, { frame = slot, rank = rank, name = name, score = score })
	end
	return rows
end

function GlobalLeaderboardBoard.build(
	anchor: BasePart,
	category: Rules.Board,
	accent: Color3,
	player: Player,
	sources: { [Rules.Mode]: StringValue }
): (SurfaceGui, () -> ())
	local surface = Instance.new("SurfaceGui")
	surface.Name = category .. " Global Leaderboard"
	surface.Adornee = anchor
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(1050, 670)
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.Active = true
	surface.LightInfluence = 0
	surface.MaxDistance = 300
	local scope = Scope.new(surface)
	local panel = Gui.frame(surface, "Rankings", UDim2.fromScale(1, 1))
	Gui.panelFace(panel, accent, Theme.ink)
	local spec = SPECS[category]
	local header =
		Gui.frame(panel, "Header", UDim2.fromScale(0.97, 0.114), UDim2.fromScale(0.015, 0.014))
	Style.ribbon(header, accent)
	text(header, spec.title, Vector2.new(0.95, 0.9), Vector2.new(0.025, 0.05), 64)
	if category == "Spending" then
		text(panel, "DEVELOPER PRODUCTS", Vector2.new(0.94, 0.09), Vector2.new(0.03, 0.142), 38)
	end

	local mode: Rules.Mode = spec.tabs[1].mode
	local page = 1
	local feeds: { [Rules.Mode]: Rules.Feed } = {}
	local render: () -> ()
	local tabs: { [Rules.Mode]: Controls.Action } = {}
	for index, tab in spec.tabs do
		if #spec.tabs > 1 then
			tabs[tab.mode] = Controls.action(
				panel,
				tab.caption,
				UDim2.fromScale(0.46, 0.091),
				UDim2.fromScale(0.03 + (index - 1) * 0.48, 0.141),
				accent,
				function()
					if mode ~= tab.mode then
						mode, page = tab.mode, 1
						render()
					end
				end,
				39
			)
		end
	end
	local timer = text(panel, "", Vector2.new(0.92, 0.09), Vector2.new(0.04, 0.795), 34)
	local personal = text(
		panel,
		"",
		Vector2.new(0.53, 0.091),
		Vector2.new(0.031, 0.88),
		36,
		Enum.TextXAlignment.Left
	)
	personal.TextColor3 = Theme.readable(accent)
	local pageLabel = text(panel, "", Vector2.new(0.16, 0.092), Vector2.new(0.682, 0.88), 34)
	local previous = Controls.action(
		panel,
		"<",
		UDim2.fromScale(0.115, 0.086),
		UDim2.fromScale(0.565, 0.882),
		accent,
		function()
			page -= 1
			render()
		end,
		51
	)
	local following = Controls.action(
		panel,
		">",
		UDim2.fromScale(0.115, 0.086),
		UDim2.fromScale(0.851, 0.882),
		accent,
		function()
			page += 1
			render()
		end,
		51
	)
	local slots = makeRows(panel, accent)
	local empty = text(panel, "", Vector2.new(0.9, 0.17), Vector2.new(0.05, 0.40), 48)

	local function tick()
		local now = workspace:GetServerTimeNow()
		local day = Rules.day(now)
		timer.Visible = mode == "Daily"
		if timer.Visible then
			local left = (day + 1) * Rules.SECONDS_PER_DAY - math.floor(now)
			timer.Text = string.format(
				"RESETS IN %02d:%02d:%02d UTC",
				math.floor(left / 3600),
				math.floor(left / 60) % 60,
				left % 60
			)
		end
		local packed = player:GetAttribute(Rules.RANK_PREFIX .. mode)
		local rank: number?, score: number?, rankDay: number?
		if type(packed) == "string" then
			local values = string.split(packed, "|")
			rank, score, rankDay = tonumber(values[1]), tonumber(values[2]), tonumber(values[3])
		end
		personal.Text = if rank
				and score
				and (mode ~= "Daily" or rankDay == day)
			then `YOUR RANK #{rank}  |  {scoreText(mode, score)}`
			else "YOUR RANK -"
	end

	local visibleDay = Rules.day(workspace:GetServerTimeNow())
	render = function()
		local feed = feeds[mode]
		local valid = feed
			and (mode ~= "Daily" or feed.resetAt == (visibleDay + 1) * Rules.SECONDS_PER_DAY)
		local rows = if valid then feed.rows else {}
		local pages = math.max(1, math.ceil(#rows / PAGE_SIZE))
		page = math.clamp(page, 1, pages)
		pageLabel.Text = `{page} / {pages}`
		previous.setEnabled(page > 1)
		following.setEnabled(page < pages)
		for candidate, button in tabs do
			button.setColor(if candidate == mode then accent else DIM)
		end

		empty.Visible = #rows == 0
		empty.Text = if valid then "No ranked players yet" else "Loading rankings..."
		for index, slot in slots do
			local row = rows[(page - 1) * PAGE_SIZE + index]
			slot.frame.Visible = row ~= nil
			if row then
				local own = row.userId == player.UserId
				slot.rank.Text = `#{row.rank}`
				slot.rank.TextColor3 = if row.rank <= 3 then YELLOW else Theme.text
				slot.name.Text = (if own then "YOU  /  " else "") .. row.username
				slot.name.TextColor3 = if own then Theme.readable(accent) else Theme.text
				slot.score.Text = scoreText(mode, row.score)
			end
		end
		tick()
	end

	for _, tab in spec.tabs do
		local source = sources[tab.mode]
		local function update()
			if source.Value ~= "" then
				local ok, feed = pcall(HttpService.JSONDecode, HttpService, source.Value)
				if ok and type(feed) == "table" then
					feeds[tab.mode] = feed :: Rules.Feed
				end
			end
			if mode == tab.mode then
				render()
			end
		end
		scope.add(source.Changed:Connect(update))
		scope.add(player:GetAttributeChangedSignal(Rules.RANK_PREFIX .. tab.mode):Connect(tick))
		update()
	end
	render()
	return surface,
		function()
			local day = Rules.day(workspace:GetServerTimeNow())
			if day ~= visibleDay then
				visibleDay = day
				render()
			else
				tick()
			end
		end
end

return GlobalLeaderboardBoard
