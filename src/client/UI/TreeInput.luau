--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiButton = require(script.Parent.Components.Button)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local TreeTile = require(script.Parent.TreeTile)
local WorldContext = require(script.Parent.WorldContext)

local TreeInput = {}
local HOLD_SECONDS = 0.46
local REACH = 10

function TreeInput.mount(
	tile: TreeTile.Tile,
	part: BasePart,
	id: string,
	name: string,
	getState: () -> TreeTile.NodeState?,
	remote: RemoteEvent,
	notice: (string) -> ()
): ProximityPrompt
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 0, -1.05)
	attachment.Parent = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyUpgrade"
	prompt.ObjectText = name
	prompt.ActionText = "Buy"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.ClickablePrompt = true
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = REACH
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Enabled = false
	prompt.Parent = attachment

	local scope = Scope.new(tile.surface)
	scope.onDestroy(function()
		attachment:Destroy()
	end)
	local nextRequest = 0
	local function purchase(started: number)
		local state = getState()
		local position = WorldContext.position(Players.LocalPlayer)
		local now = os.clock()
		if
			not state
			or not position
			or (position - attachment.WorldPosition).Magnitude > REACH
			or now < nextRequest
		then
			return
		end
		if state.zoneLocked then
			nextRequest = now + 0.8
			notice(state.status)
			return
		end
		if not state.buyable then
			return
		end
		nextRequest = now + 0.18
		local max = now - started >= HOLD_SECONDS
			or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		tile.pop(false, Theme.reduced())
		GuiButton.playClick()
		remote:FireServer(id, if max then "max" else "one")
	end
	local clickStarted: number? = nil
	scope.add(tile.input.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			clickStarted = os.clock()
		end
	end))
	scope.add(tile.input.Activated:Connect(function()
		purchase(clickStarted or os.clock())
		clickStarted = nil
	end))
	local promptStarted: number? = nil
	scope.add(prompt.Triggered:Connect(function(player)
		if player == Players.LocalPlayer then
			local state = getState()
			if state and state.zoneLocked then
				purchase(os.clock())
			else
				promptStarted = os.clock()
			end
		end
	end))
	scope.add(prompt.TriggerEnded:Connect(function(player)
		if player == Players.LocalPlayer and promptStarted then
			purchase(promptStarted)
			promptStarted = nil
		end
	end))
	scope.add(prompt.PromptHidden:Connect(function()
		promptStarted = nil
	end))
	return prompt
end

return TreeInput
