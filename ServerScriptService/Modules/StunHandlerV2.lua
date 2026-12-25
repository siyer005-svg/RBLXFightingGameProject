-- @ScriptType: ModuleScript
-- Credits to ApprenticeOfMadara

--[[
	Very simple to use stun module:
	Simply send a humanoid object and the amount of seconds you want the stun to last for to the function
	
	Example:
		local StunHandler = require(path.to.module)
		
		StunHandler.Stun(humanoid, 5)	-->>	stuns for 5 seconds
		
	The function saves the current speed and jump power of the humanoid before setting them to 0
	Once the specified duration passes, it will reset the speed and jump power back to what was stored
	
	If the function tries to stun an already stunned humanoid, it will compare the duration sent with the time left
	from the previous stun
	If there is less time left, the stun duration will update to the new one
	
	An attribute with the name "Stunned" is added to the humanoid's parent (character) and set to true whilst
	the humanoid is stunned
	It is set to false again once the stun wears off
	
	Note: The function does not yield whilst the humanoid has been stunned
]]

--//Private variables & functions
local heartbeat = game:GetService("RunService").Heartbeat

local Stunned = {}

local clock = os.clock
local isChecking = false
local checkConnection
local currentTime
local stunnedHumanoids
local stunAnim = "rbxassetid://80240998755232"

local function playStunAnimation(humanoid, data)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	-- Load once per humanoid and reuse
	if not data.track then
		local anim = Instance.new("Animation")
		anim.AnimationId = stunAnim
		data.track = animator:LoadAnimation(anim)
		data.track.Priority = Enum.AnimationPriority.Action4
		data.track.Looped = false
	end

	-- Cut off any attack animation that's still playing
	for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
		if playing ~= data.track
			and playing.Priority.Value >= Enum.AnimationPriority.Action.Value then
			playing:Stop(0.05)
		end
	end

	data.track:Stop(0)   -- restart if already playing, so every hit visibly reacts
	data.track:Play(0.05)
end

local function stopStunAnimation(data)
	if data.track then
		data.track:Stop(0.15)
	end
end

local function stunChecker()
	currentTime = clock()
	stunnedHumanoids = 0
	
	for humanoid, data in pairs(Stunned) do
		if not data.stunned then continue end
		
		if currentTime >= data.duration then
			data.stunned = false
			stopStunAnimation(data)

			data.changedConn:Disconnect()
			data.changedConn = nil

			if humanoid:IsDescendantOf(workspace) then
				humanoid.WalkSpeed = data.speed
				humanoid.JumpPower = data.jumpPower
				humanoid.JumpHeight = data.jumpHeight

				humanoid.Parent:SetAttribute("Stunned", false)
			end
		end
		
		stunnedHumanoids += 1
		-- print(string.format("waiting: %f", data.duration - currentTime))
	end
	
	if stunnedHumanoids == 0 then
		checkConnection:Disconnect()
		isChecking = false
	end
end


--//Stun Handler
return {Stun = function (humanoid, duration)
	if humanoid.Health <= 0 then return end
	
	if not Stunned[humanoid] then
		Stunned[humanoid] = {}
	end

	local data = Stunned[humanoid]
	currentTime = clock()
	
	if not data.stunned then -- not stunned
		data.stunned = true
		data.duration = currentTime + duration
		data.speed = humanoid.WalkSpeed
		data.jumpPower = humanoid.JumpPower
		data.jumpHeight = humanoid.JumpHeight
		
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
		humanoid.Parent:SetAttribute("Stunned", true)
		
	elseif data.duration - currentTime < duration then -- update duration if less time left
		data.duration = currentTime + duration
	end
	
	playStunAnimation(humanoid, data)
	
	if not data.changedConn then
		data.changedConn = humanoid.Changed:Connect(function()
			humanoid.WalkSpeed = 0
			humanoid.JumpPower = 0
			humanoid.JumpHeight = 0
		end)
	end
	
	if not data.diedConn then
		data.diedConn = humanoid.AncestryChanged:Connect(function()
			data.diedConn:Disconnect()
			
			if data.changedConn then data.changedConn:Disconnect() end
			
			Stunned[humanoid] = nil
		end)
	end
	
	if not isChecking then
		isChecking = true
		checkConnection = heartbeat:Connect(stunChecker)
	end
end}
