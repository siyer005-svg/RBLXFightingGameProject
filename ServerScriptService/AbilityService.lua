-- @ScriptType: Script
--Disabled Script, this was me testing out some combat abilities. Will have to rewrite later.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local ts = game:GetService("TweenService")


local Remote = ReplicatedStorage.Remotes.AbilityRemote

local Config = {
	BeamAbility = {
		Cooldown = 3,
		Damage = 10, 
		Range = 50,
		Width = 8, 
		Height = 8,
	},
	
	LaunchAbility = {
		Cooldown = 3,
		Damage = 20, 
		Range = 10,
		Width = 8, 
		Height = 8,
	},
	
}

local AbilityService = {}
AbilityService.__index = AbilityService

function AbilityService.new()
	return setmetatable({
		Cooldowns = {}
	}, AbilityService)
end

function AbilityService:applyHighlight(model)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.new(1, 0.13333, 0.13333)
	highlight.OutlineColor = Color3.new(1, 0.180392, 0.180392)
	highlight.FillTransparency = .4
	highlight.OutlineTransparency = 0
	highlight.Adornee =  model
	highlight.Parent = model

	local sound = ReplicatedStorage.SFX.HitSFX:Clone()
	sound.Parent = model.Head
	sound:Play()
	Debris:AddItem(sound, 3)


	local tween = ts:Create(
		highlight,
		TweenInfo.new(.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{FillTransparency = 1, OutlineTransparency = 1}
	)
	tween:Play()
	Debris:AddItem(highlight, .6)
end

function AbilityService:CanUse(player, abilityName)
	local ability = Config[abilityName]
	if not ability then return end
	
	self.Cooldowns[player] = self.Cooldowns[player] or {}
	
	local lastUse = self.Cooldowns[player][abilityName] or 0
	if os.clock() - lastUse < ability.Cooldown then
		return false
	end
	
	self.Cooldowns[player][abilityName] = os.clock()
	return true
end

function AbilityService:Use(player, abilityName)
	local ability = Config[abilityName]
	if not ability then return end
	
	if not self:CanUse(player, abilityName) then return end
	
	local char = player.Character
	local root = char:FindFirstChild("HumanoidRootPart")
	
	local boxSize = Vector3.new(ability.Width, ability.Height, ability.Range)
	local boxCframe = root.CFrame*CFrame.new(0,0,-ability.Range/2)
	
	local param = OverlapParams.new()
	param.FilterType = Enum.RaycastFilterType.Exclude
	param.FilterDescendantsInstances = {char}
	
	local parts = workspace:GetPartBoundsInBox(boxCframe, boxSize, param)
	local hit = {}
	
	for _, part in parts do
		local model = part:FindFirstAncestorWhichIsA("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		
		if humanoid and humanoid.Health > 0 and not hit[humanoid] then
			hit[humanoid] = true
			humanoid:TakeDamage(ability.Damage)
			self:applyHighlight(model)
		end
	end
end

function AbilityService:Init()
	Remote.OnServerEvent:Connect(function(player, abilityName)
		self:Use(player, abilityName)
	end)
	
	Players.PlayerRemoving:Connect(function(player)
		self.Cooldowns[player] = nil
	end)
end

AbilityService.new():Init()