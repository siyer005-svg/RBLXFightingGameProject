-- @ScriptType: LocalScript
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = game.Players.LocalPlayer
local CombatClient = {} --Metatable
CombatClient.__index = CombatClient 

local Config = { --Combat configs
	ComboLength = 4,
	TimeBetweenHits = .5,
	EndCooldown = 1.5,
	HitDelay = .3,
	ComboDuration = 1, 
	BlockEndCooldown = 1,
	BlockResetTime = .3,
	WalkSpeed = 16,
	AnimationIDs ={
		"rbxassetid://102076142124104",
		"rbxassetid://119339600446846",
		"rbxassetid://128606916532122",
		"rbxassetid://122792026922585"
	},
	BlockAnimation = "rbxassetid://134866576113220"
}

function CombatClient.new(playerobj: Player)
	local self = setmetatable({}, CombatClient)  -- Creates object of class CombatClient
	self.Player = playerobj
	self.Remote = ReplicatedStorage.Remotes.CombatRemote
	self.Character = player.Character or player.CharacterAdded:Wait()
	self.CanAttack = true
	self.ComboRunning = false
	self.CanBlock = true
	self.Blocking = false
	self.Humanoid = nil
	self.ComboIndex = 0
	self.LastAttackTime = 0
	self.LastBlockTime = 0
	self:bindCharacter(self.Character)
	playerobj.CharacterAdded:Connect(function(char)
		self:bindCharacter(char)
	end)
	self:bindInput()
	return self
end



function CombatClient:bindCharacter(character)
	self.Character = character
	self.Humanoid = character:WaitForChild('Humanoid')
	local animator = self.Humanoid:WaitForChild('Animator')
	self.Animator = animator
	self:loadAnimations()
	
	character:GetAttributeChangedSignal("Stunned"):Connect(function()
		if character:GetAttribute("Stunned") then
			self:StopBlocking()
			self.ComboIndex = 0
			for _, track in pairs(self.AttackTracks) do
				track:Stop()
			end
		end
	end)
end

function CombatClient:loadAnimations()
	self.AttackTracks = {}
	for i,v in Config.AnimationIDs do
		local anim = Instance.new("Animation")
		anim.AnimationId = v
		self.AttackTracks[i] = self.Animator:LoadAnimation(anim)  --Preload anims, put them into table
	end
	
	local blockAnim = Instance.new("Animation")
	blockAnim.AnimationId = Config.BlockAnimation
	self.BlockTrack = self.Animator:LoadAnimation(blockAnim)
end

function CombatClient:bindInput()
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			self:StartCombo()
		elseif input.KeyCode == Enum.KeyCode.F then
			self:Block()
		end
	end)
	
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F then
			self:StopBlocking()
			
		end
	end)
end

function CombatClient:isStunned()
	return self.Character and self.Character:GetAttribute("Stunned") == true
end

function CombatClient:StartCombo()
	if not self.CanAttack or self.ComboRunning then return end --If can't attack (Stunned) or mid-combo, return
	if not self.Character or not self.Humanoid or self.Humanoid.Health <= 0 then return end --If not player or dead, return
	if self.Blocking then return end --If blocking, return
	if self:isStunned() then return end  --If stunned, return
	
	local now = tick()
	if self.ComboIndex > 0 and now - self.LastAttackTime < Config.TimeBetweenHits then return end
	if now-self.LastAttackTime > Config.ComboDuration then 
		self.ComboIndex = 0
	end
	
	if self.ComboIndex < Config.ComboLength then
		self.ComboIndex += 1
	else
		return
	end
	
	self.LastAttackTime = now
	
	
	local index = self.ComboIndex
	local track = self.AttackTracks[index]
	
	if track then
		track.Priority = Enum.AnimationPriority.Action4
		track:Play()
	end
	
	task.delay(Config.HitDelay, function()
		if self:isStunned() then return end
		self.Remote:FireServer("Hit",index)
	end)
	
	if self.ComboIndex == Config.ComboLength then
		self.CanAttack = false
		self.Humanoid.WalkSpeed = Config.WalkSpeed * 0.5
		task.delay(Config.EndCooldown, function()
			self.ComboIndex = 0
			self.CanAttack = true
			self.Humanoid.WalkSpeed = Config.WalkSpeed
		end)
	end
end

function CombatClient:Block()
	if not self.Character or not self.Humanoid or self.Humanoid.Health <= 0 then return end	
	if self:isStunned() then return end
	if not self.CanBlock or not self.CanAttack then return end
	if self.Blocking then return end

	local now = tick()
	if now - self.LastAttackTime < Config.TimeBetweenHits then return end
	if now - self.LastBlockTime < Config.BlockResetTime then return end
	
	self.LastBlockTime = now
	
	local track = self.BlockTrack
	if track then
		track.Priority = Enum.AnimationPriority.Action4
		track:Play()
	end
	
	self.Blocking = true
	self.Remote:FireServer("Block", true)
	
end

function CombatClient:StopBlocking()
	if not self.Blocking then return end
	
	local track = self.BlockTrack
	if track then
		track:Stop()
	end
	
	self.Blocking = false
	self.Remote:FireServer("Block", false)
end


local controller = CombatClient.new(player)  --Initialize metatable