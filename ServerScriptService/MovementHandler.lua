-- @ScriptType: Script
--Disabled Script, this was me testing out some movement abilities. Will have to rewrite later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")



local cooldowns = {
	Dash = 1.5
}

ReplicatedStorage.Remotes.Movement.OnServerEvent:Connect(function(player, message, value)
	local character = player.Character
	if not character then return end
	
	local ALLOWED = { Dashing = true, Sprinting = true }
	if not ALLOWED[message] then return end
	
	character:SetAttribute(message, value)
end)