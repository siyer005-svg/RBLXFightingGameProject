-- @ScriptType: LocalScript
--Disabled Script, this was me testing out some combat abilities. Will have to rewrite later.

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remote = ReplicatedStorage.Remotes.AbilityRemote

local Config = {
	[Enum.KeyCode.E] = "BeamAbility",
	[Enum.KeyCode.R] = "LaunchAbility"
}

local AbilityController = {}
AbilityController.__index = AbilityController

function AbilityController.new()
	return setmetatable({
		Held = {}
	}, AbilityController)
end

function AbilityController:Use(input)
	local abilityName =  Config[input.KeyCode]
	if not abilityName then return end
	if self.Held[input.KeyCode] then return end
	
	self.Held[input.KeyCode] = true
	Remote:FireServer(abilityName)
	print(abilityName)
end

function AbilityController:Init()
	UserInputService.InputBegan:Connect(function(i, gp)
		if gp then return end
		self:Use(i)
	end)
	
	UserInputService.InputEnded:Connect(function(i)
		self.Held[i.KeyCode] = nil
	end)
end

AbilityController.new():Init()