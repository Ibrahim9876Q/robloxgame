--!strict
local Theme = require(script.Parent.Parent.Theme)
local Gui = require(script.Parent.Gui)
local Button = require(script.Parent.Button)
local Scope = require(script.Parent.Parent.Scope)
local Icons = require(script.Parent.Parent.Icons)
local Style = require(script.Parent.Parent.Kit.Style)
local Glyphs = require(script.Parent.Parent.Kit.Glyphs)

local Panel = {}
export type Panel = {
	root: Frame,
	body: Frame,
	setHeading: (string, Color3, string?) -> (),
}

function Panel.new(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	title: string,
	accent: Color3,
	close: (() -> ())?,
	world: boolean?
): Panel
	local root = Gui.slab(parent, "Panel", size, position, accent)
	local header = Gui.frame(
		root,
		"Header",
		UDim2.fromScale(0.967, if world then 0.205 else 0.17),
		UDim2.fromScale(0.0165, 0.022)
	)
	local gradient, stripes = Style.ribbon(header, accent)
	local stroke = Gui.stroke(header, Theme.ink, 4)
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	if not close then
		local sparkle =
			Glyphs.draw(header, "sparkle", UDim2.fromScale(0.07, 0.55), UDim2.fromScale(0.98, 0.5))
		sparkle.AnchorPoint = Vector2.new(1, 0.5)
	end
	local heading = Gui.left(
		Gui.text(
			header,
			title,
			UDim2.fromScale(if close then 0.76 else 0.86, if world then 0.87 else 0.80),
			UDim2.fromScale(0.036, if world then 0.065 else 0.10),
			if world then 96 else Theme.typeSize.heading,
			true
		)
	)
	if world then
		heading.TextXAlignment = Enum.TextXAlignment.Center
		heading.TextWrapped = false
		heading.TextScaled = true
	end
	local lettering = Gui.gradient(heading, Theme.text, Theme.text, 88)
	if close then
		local exit = Button.new(
			header,
			"",
			UDim2.fromScale(0.125, 0.70),
			UDim2.fromScale(0.85, 0.13),
			Theme.error,
			close,
			35
		)
		exit.root.Name = "Close"
		Icons.new(
			exit.face,
			"close",
			UDim2.fromScale(0.85, 0.73),
			UDim2.fromScale(0.075, 0.135),
			Theme.text
		)
	end
	local body = Gui.frame(
		root,
		"Body",
		UDim2.fromScale(0.961, if world then 0.743 else 0.77),
		UDim2.fromScale(0.0195, if world then 0.237 else 0.209)
	)

	local badge: Icons.Icon? = nil
	local function setHeading(text: string, tint: Color3, icon: string?)
		heading.Text = text
		local color = Theme.vivid(tint)
		stroke.Color = Theme.ink:Lerp(color, 0.22)
		gradient.Color = if world
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, color:Lerp(Theme.ink, 0.34)),
				ColorSequenceKeypoint.new(0.48, color:Lerp(Theme.ink, 0.56)),
				ColorSequenceKeypoint.new(0.53, color:Lerp(Theme.ink, 0.76)),
				ColorSequenceKeypoint.new(1, color:Lerp(Theme.ink, 0.51)),
			})
			else Style.ribbonColors(color)
		stripes.BackgroundColor3 = color:Lerp(Theme.ink, 0.49)
		lettering.Color = ColorSequence.new(Theme.text, color:Lerp(Theme.text, 0.83))
		if badge then
			badge.root:Destroy()
			badge = nil
		end
		if icon then
			badge = Icons.new(
				header,
				icon,
				UDim2.fromScale(0.11, 0.72),
				UDim2.fromScale(0.025, 0.14),
				Theme.text
			)
		end
		heading.Position =
			UDim2.fromScale(if icon then 0.14 else 0.036, if world then 0.065 else 0.10)
		heading.Size = UDim2.fromScale(
			if icon then 0.68 elseif close then 0.76 else 0.86,
			if world then 0.87 else 0.80
		)
	end

	setHeading(title, accent)
	return { root = root, body = body, setHeading = setHeading }
end

export type Window = {
	panel: Panel,
	setOpen: (boolean, boolean, (() -> ())?) -> (),
}

function Panel.window(parent: Frame, close: () -> ()): Window
	local shade = Instance.new("TextButton")
	shade.Name = "Dismiss"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.Selectable = false
	shade.Modal = true
	shade.BackgroundColor3 = Theme.ink
	shade.BackgroundTransparency = 1
	shade.Size = UDim2.fromScale(1, 1)
	shade.Parent = parent

	local scaleRoot =
		Gui.frame(parent, "WindowScale", UDim2.fromOffset(820, 570), UDim2.fromScale(0.5, 0.5))
	scaleRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	scaleRoot.ZIndex = 2
	local viewportScale = Gui.scale(scaleRoot)
	local panel = Panel.new(
		scaleRoot,
		UDim2.fromScale(0.975, 0.96),
		UDim2.fromScale(0.0125, 0.017),
		"",
		Theme.rare,
		close
	)
	panel.root.Active = true
	local zoom = Gui.scale(panel.root)
	local scope = Scope.new(parent)
	local motion: Tween? = nil
	local fade: Tween? = nil
	local zoomTween: Tween? = nil
	local completion: RBXScriptConnection? = nil
	local aspect = Gui.aspect(scaleRoot, 820 / 570)
	local restPosition = UDim2.fromScale(0.0125, 0.017)
	local slidePosition = UDim2.fromScale(0.0125, 0.065)

	local function resize()
		local view = parent.AbsoluteSize
		local portrait = view.X < view.Y
		local w, h =
			if portrait then 532 else 820,
			if portrait then 650 elseif view.Y < 460 then 470 else 570
		aspect.AspectRatio = w / h
		scaleRoot.Size = UDim2.fromOffset(w, h)
		viewportScale.Scale = math.max(0.1, math.min((view.X - 20) / w, (view.Y - 20) / h, 1.18))
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.add(shade.Activated:Connect(close))
	local function cancel()
		if completion then
			completion:Disconnect()
			completion = nil
		end
		if motion then
			motion:Cancel()
		end
		if fade then
			fade:Cancel()
		end
		if zoomTween then
			zoomTween:Cancel()
		end
	end
	scope.onDestroy(cancel)
	resize()
	parent.Visible = false

	local function setOpen(open: boolean, reduced: boolean, afterClose: (() -> ())?)
		cancel()
		if open then
			parent.Visible = true
			shade.BackgroundTransparency = if reduced then 0.37 else 1
			zoom.Scale = if reduced then 1 else 0.96
			panel.root.Position = if reduced then restPosition else slidePosition
			if not reduced then
				motion = Theme.tween(panel.root, Theme.soft, { Position = restPosition })
				fade = Theme.tween(shade, Theme.soft, { BackgroundTransparency = 0.37 })
				zoomTween = Theme.tween(zoom, Theme.pop, { Scale = 1 })
			end
			return
		end

		local function hide()
			parent.Visible = false
			if afterClose then
				afterClose()
			end
		end
		if reduced then
			hide()
		else
			motion = Theme.tween(panel.root, Theme.quick, { Position = slidePosition })
			fade = Theme.tween(shade, Theme.quick, { BackgroundTransparency = 1 })
			local exit = Theme.tween(zoom, Theme.quick, { Scale = 0.94 })
			zoomTween = exit
			completion = exit.Completed:Once(hide)
		end
	end

	return { panel = panel, setOpen = setOpen }
end

return Panel
