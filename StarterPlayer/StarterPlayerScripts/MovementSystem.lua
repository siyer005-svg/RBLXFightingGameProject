-- @ScriptType: LocalScript
--Disabled Script, this was me testing out some movement abilities. Will have to rewrite later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local module = require(script.MovementModule)

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

player.CharacterAdded:Connect(function(newchar)
	character = newchar
	humanoid = character:FindFirstChildOfClass("Humanoid")
end)

local CurrentState
local activeKeys = {W = false, A = false, S = false, D = false}
local lastPressed = nil

local lastWPressTime = 0

local SPRINT_THRESHOLD = 0.2

humanoid.StateChanged:Connect(function(old, new)
	if old == Enum.HumanoidStateType.Freefall then
		CurrentState = "FreeFall"
	elseif old == Enum.HumanoidStateType.Jumping then
		CurrentState = "Jump"
	elseif old == Enum.HumanoidStateType.Landed then
		CurrentState = "Landed"
	end
end)

local function getDashDirection()
	local vertical = 0
	local horizontal = 0
	
	if activeKeys.W then vertical += 1 end
	if activeKeys.S then vertical -= 1 end
	if activeKeys.A then horizontal -= 1 end
	if activeKeys.D then horizontal += 1 end
	
	if vertical == 0 and (activeKeys.W or activeKeys.S) then
		if lastPressed == "W" then vertical = 1
		elseif lastPressed == "S" then vertical = -1 end
	end
	if horizontal == 0 and (activeKeys.A or activeKeys.D) then
		if lastPressed == "D" then horizontal = 1
		elseif lastPressed == "A" then horizontal = -1 end
	end
	
	local dir = Vector3.new(horizontal, 0, -vertical)
	if dir.Magnitude >0 then 
		return dir.Unit
	end
	return nil
end

local function onInput(actionName, inputState, inputObject)
	if inputState == Enum.UserInputState.Begin then
		if actionName == "Dash" then
			local dashDir = getDashDirection()
			if dashDir then
				module.Dash(player, dashDir)
			end
		elseif actionName == "W" or actionName == "A" or actionName == "S" or actionName == "D" then
			activeKeys[actionName] = true
			lastPressed = actionName
			if actionName == "W" then
				local currentTime = time()
				if currentTime - lastWPressTime <= SPRINT_THRESHOLD then
					module.Sprint(player, "Start")
				end
				lastWPressTime = currentTime
			end
		elseif actionName == "Jump" then
			module.Jump(player)
		end
		
	elseif inputState == Enum.UserInputState.End then
		if actionName == "W" or actionName == "A" or actionName == "S" or actionName == "D" then
			activeKeys[actionName] = false
			
			if actionName == "W" then
				module.Sprint(player, "Stop")
			end
		end
	end
	
	if actionName == "Dash" then
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end

local function bindInputs()
	ContextActionService:BindAction("Dash", onInput, false, Enum.KeyCode.Q)
	
	ContextActionService:BindActionAtPriority("W", onInput, false, Enum.ContextActionPriority.Medium.Value, Enum.KeyCode.W)
	ContextActionService:BindActionAtPriority("A", onInput, false, Enum.ContextActionPriority.Low.Value, Enum.KeyCode.A)
	ContextActionService:BindActionAtPriority("S", onInput, false, Enum.ContextActionPriority.Low.Value, Enum.KeyCode.S)
	ContextActionService:BindActionAtPriority("D", onInput, false, Enum.ContextActionPriority.Low.Value, Enum.KeyCode.D)
	
	ContextActionService:BindActionAtPriority("Jump", onInput, false, Enum.ContextActionPriority.Low.Value, Enum.KeyCode.Space)
end

bindInputs()