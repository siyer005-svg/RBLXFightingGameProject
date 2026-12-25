-- @ScriptType: Script
local repstorage = game:GetService("ReplicatedStorage")
local ts = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

local CombatRemote = repstorage.Remotes:WaitForChild("CombatRemote")
local StunHandler = require(game.ServerScriptService.Modules:FindFirstChild("StunHandlerV2"))

local CombatServer = {}
CombatServer.__index = CombatServer

local Config = { --Combat configs
	HitboxSize = Vector3.new(9,9,6),
	HitboxOffset = CFrame.new(0,0,-2.5),
	DamagePerHit = {8,8,8,10},
	HighlightFadeTime = .4,
	HighlightLifetime = .6,
	
	KnockbackSpeed = 35,
	KnockbackMultiplier = {1, 1, 1, 1.8},
	KnockbackUpward = 0,
	KnockbackDuration = .25,
	
	BlockDMGReduction = 0.75,
	MaxBlockHealth = 8,
	BlockResetTime = 1,
	BlockStunTime = 2,
	BlockSpeedMultiplier = .5,
	NormalWalkSpeed = 16
}

function CombatServer.new(remote)
	local self = setmetatable({}, CombatServer)
	CombatRemote.OnServerEvent:Connect(function(player, action, value)
		if action == "Hit" then
			if typeof(value) ~= "number" then return end
			self:performHit(player, value)
		elseif action == "Block" then
			if typeof(value) ~= "boolean" then return end
			self:setBlocking(player, value)
		end
	end)
end

function CombatServer:performHit(player, hitindex)
	local character = player.Character
	local root = character:WaitForChild("HumanoidRootPart")
	local hum = character:WaitForChild("Humanoid")
	
	if hum.Health <= 0 or character:GetAttribute("Stunned") or character:GetAttribute("Blocking") then return end
	
	local centercframe = root.CFrame * Config.HitboxOffset
	local OverlapParams = OverlapParams.new()
	OverlapParams.FilterType = Enum.RaycastFilterType.Exclude
	OverlapParams.FilterDescendantsInstances = {character}
	
	local parts = workspace:GetPartBoundsInBox(centercframe, Config.HitboxSize, OverlapParams)
	if not parts or #parts == 0 then return end
	
	local damage = Config.DamagePerHit[hitindex] or Config.DamagePerHit[#Config.DamagePerHit]
	
	local hitHumanoids = {}
	
	for _,part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model ~= character then
			local targethum = model:FindFirstChildWhichIsA("Humanoid")
			if targethum and targethum.Health >0 and not hitHumanoids[targethum] then
				hitHumanoids[targethum] = true
				
				local targetRoot = model:FindFirstChild("HumanoidRootPart")
				local toAttacker = (root.Position - targetRoot.Position) * Vector3.new(1, 0, 1)
				local facingAttacker = toAttacker.Magnitude > 0 and targetRoot.CFrame.LookVector:Dot(toAttacker.Unit) > 0
				
				local blocked = Players:GetPlayerFromCharacter(model) ~= nil and model:GetAttribute("Blocking") and facingAttacker
				if blocked then
					targethum:TakeDamage(damage * (1-Config.BlockDMGReduction))
					self:blockHit(model, targethum)
					
				else
					StunHandler.Stun(targethum, .6)
					targethum:TakeDamage(damage)
					self:applyKnockback(model, root, hitindex)
				end
				
				self:applyHighlight(model)
				self:applyKnockback(model, root, hitindex)
			end
		end
	end
end

function CombatServer:setBlocking(player : Player, state)  -- Sets states for blocking
	local character = player.Character
	local hum = character and character:FindFirstChildWhichIsA("Humanoid")
	if not hum or hum.Health <=0 then return end
	
	if state then -- Blocking
		if character:GetAttribute("Stunned") then return end
		if character:GetAttribute("BlockHealth") == nil then
			character:SetAttribute("BlockHealth", Config.MaxBlockHealth)
			
		end
	end
	character:SetAttribute("Blocking", state)
	self:setBlockSlow(character, hum, state)
end

function CombatServer:setBlockSlow(character, humanoid, on)
	if on then 
		humanoid.WalkSpeed = Config.NormalWalkSpeed * Config.BlockSpeedMultiplier
	else
		humanoid.WalkSpeed = Config.NormalWalkSpeed
	end
end

function CombatServer:blockHit(character, humanoid)
	local blockHealth = (character:GetAttribute("BlockHealth") or Config.MaxBlockHealth) - 1
	character:SetAttribute("BlockHealth", blockHealth)
	
	if blockHealth <=0 then
		character:SetAttribute("Blocking", false)
		self:setBlockSlow(character, humanoid, false)
		character:SetAttribute("BlockHealth", Config.MaxBlockHealth)
		StunHandler.Stun(humanoid, Config.BlockStunTime)
		return
	end
	
	local now = os.clock()
	character:SetAttribute("BlockLastHit", now)
	task.delay(Config.BlockResetTime, function()
		if character.Parent and character:GetAttribute("BlockLastHit") == now then
			character:SetAttribute("BlockHealth", Config.MaxBlockHealth)
		end
	end)
end

function CombatServer:applyHighlight(model)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.new(1, 0.13333, 0.13333)
	highlight.OutlineColor = Color3.new(1, 0.180392, 0.180392)
	highlight.FillTransparency = .4
	highlight.OutlineTransparency = 0
	highlight.Adornee =  model
	highlight.Parent = model
	
	local sound = repstorage.SFX.HitSFX:Clone()
	sound.Parent = model.Head
	sound:Play()
	Debris:AddItem(sound, 3)
	
	
	local tween = ts:Create(
		highlight,
		TweenInfo.new(Config.HighlightFadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{FillTransparency = 1, OutlineTransparency = 1}
	)
	tween:Play()
	Debris:AddItem(highlight, Config.HighlightLifetime)
end

function CombatServer:applyKnockback(targetModel, attackerRoot, hitindex)
	local targetRoot = targetModel:FindFirstChild("HumanoidRootPart")
	if not targetRoot then return end

	-- Flatten the attacker's facing direction onto the horizontal plane
	local look = attackerRoot.CFrame.LookVector
	local direction = (targetRoot.Position - attackerRoot.Position) * Vector3.new(1,0,1)
	if direction.Magnitude < 0.01 then return end
	direction = direction.Unit

	local strength = Config.KnockbackSpeed * (Config.KnockbackMultiplier[hitindex] or 1)
	local velocity = direction * strength + Vector3.new(0, Config.KnockbackUpward, 0)

	-- Remove any existing knockback so hits don't stack
	local old = targetRoot:FindFirstChild("KnockbackVelocity")
	if old then old:Destroy() end
	local oldAtt = targetRoot:FindFirstChild("KnockbackAttachment")
	if oldAtt then oldAtt:Destroy() end

	local attachment = Instance.new("Attachment")
	attachment.Name = "KnockbackAttachment"
	attachment.Parent = targetRoot

	local lv = Instance.new("LinearVelocity")
	lv.Name = "KnockbackVelocity"
	lv.Attachment0 = attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = velocity
	lv.MaxForce = math.huge
	lv.Parent = targetRoot

	-- Fade the push out so it doesn't stop abruptly
	ts:Create(lv, TweenInfo.new(Config.KnockbackDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		VectorVelocity = Vector3.zero,
	}):Play()

	Debris:AddItem(lv, Config.KnockbackDuration)
	Debris:AddItem(attachment, Config.KnockbackDuration)
end



local server = CombatServer.new(CombatRemote)