--!strict
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local VipChatController = {}

function VipChatController.init() end

function VipChatController.start()
	TextChatService.OnIncomingMessage = function(
		message: TextChatMessage
	): TextChatMessageProperties?
		local source = message.TextSource
		local sender = if source then Players:GetPlayerByUserId(source.UserId) else nil
		local tag = if sender then sender:GetAttribute("VIPChatTag") else nil
		if typeof(tag) ~= "string" or tag == "" then
			return nil
		end
		local safeTag = tag:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = "<font color='#FFC75A'>"
			.. safeTag
			.. "</font> "
			.. message.PrefixText
		return properties
	end
	script.Destroying:Once(function()
		TextChatService.OnIncomingMessage = nil
	end)
end

return VipChatController
