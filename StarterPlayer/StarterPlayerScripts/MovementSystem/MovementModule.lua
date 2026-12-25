-- @ScriptType: ModuleScript
--Disabled Script, this was me testing out some movement abilities. Will have to rewrite later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local module = {}

local BASE_SPEED = 16
local SPRINT_SPEED_MULTI = 1.5
local JUMP_POWER = 50
local GRAVITY_FORCE = -10
local DASH_DURATION = 0.4
local DASH_DISTANCE = 15

local types = {
	Dashing = "Dashing",
	Sprinting = "Sprinting"
}

local cooldowns = {
	Dash = 1.5
}

local lastUsed = {}

local function canUse(player, action)
	local key = player.UserId .. "_" .. action
	local last = lastUsed[key]
	if last and (time() - last) < cooldowns[action] then
		return false
	end
	lastUsed[key] = time()
	return true
end

local function canPerform(player, action)
	local char = player.Character
	if not char then return false end
	
	local stunned = char:GetAttribute("Stunned")
	local blocking = char:GetAttribute("Blocking")
	if stunned or blocking then return false end
	
	return true
end

function module.Dash(player, direction)
	if not player or not canUse(player, "Dash") or not direction then return end
	local char = player.Character
	if not canPerform(player, "Dash") then return end
	
	local hum = char:FindFirstChildOfClass("Humanoid")
	local humrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not humrp then return end
	
	ReplicatedStorage.Remotes.Movement:FireServer(types.Dashing, true)
	
	local dashDir = humrp.CFrame:VectorToWorldSpace(direction)
	dashDir = Vector3.new(dashDir.X, 0, dashDir.Z) 
	if dashDir.Magnitude <= 0 then return end
	dashDir = dashDir.Unit
	
	local elapsed = 0
	local dashSpeed = DASH_DISTANCE / DASH_DURATION
	
	RunService:BindToRenderStep("DashStep_" .. player.UserId, Enum.RenderPriority.Character.Value, function(dt)
		elapsed += dt
		if elapsed > DASH_DURATION then
			RunService:UnbindFromRenderStep("DashStep_" .. player.UserId) --Unbinds it after duration is over
			ReplicatedStorage.Remotes.Movement:FireServer(types.Dashing, nil)
		else 
			local horizontalVelocity = dashDir * DASH_DISTANCE / DASH_DURATION
			local verticalVelocity = GRAVITY_FORCE
			humrp.Velocity = Vector3.new(horizontalVelocity.X, verticalVelocity, horizontalVelocity.Z)
		end
	end)
end

function module.Jump(player : Player)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChild("Humanoid")
	if not hum then return end
	if char:GetAttribute("Sprinting") then return end
	
end

function module.Sprint(player : Player, decision)
	if not player then return end
	
	local char = player.Character
	if not canPerform(player, "Sprinting") then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	
	local blocking = char:GetAttribute("Blocking")
	local stunned = char:GetAttribute("Stunned")
	if blocking or stunned then return end
	
	if decision == "Start" then 
		ReplicatedStorage.Remotes.Movement:FireServer(types.Sprinting, true)
		hum.WalkSpeed = BASE_SPEED * SPRINT_SPEED_MULTI
	else
		ReplicatedStorage.Remotes.Movement:FireServer(types.Sprinting, nil)
		hum.WalkSpeed = BASE_SPEED
	end
end

return module



