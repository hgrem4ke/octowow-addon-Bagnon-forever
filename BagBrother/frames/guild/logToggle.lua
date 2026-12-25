--[[
	A guild log toggle widgets.
	All Rights Reserved
--]]

local ADDON, Addon = (...):match('[^_]+'), _G[(...):match('[^_]+')]
local Toggle = Addon.Tipped:NewClass('LogToggle', 'CheckButton', true)
Toggle.Set = {
	function(f) return Toggle(f, 'Interface\\Icons\\INV_Crate_03', GUILD_BANK_LOG, 1) end,
	function(f) return Toggle(f, 'Interface\\Icons\\INV_Misc_Coin_01', GUILD_BANK_MONEY_LOG, 2) end
}


--[[ Class ]]--

function Toggle:New(parent, icon, title, id)
	local b = self:Super(Toggle):New(parent)
	b:RegisterFrameSignal('LOG_SELECTED', 'OnLogSelected')
	b.Icon:SetTexture(icon)
	b.title, b.id = title, id
	return b
end

function Toggle:OnLogSelected(logID)
	self:SetChecked(logID == self.id)
end

function Toggle:OnClick()
	self:SendFrameSignal('LOG_SELECTED', self:GetChecked() and self.id)
end

function Toggle:OnEnter()
	self:ShowTooltip(self.title)
end
