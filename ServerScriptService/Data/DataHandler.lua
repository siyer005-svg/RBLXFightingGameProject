-- @ScriptType: Script
local Players = game:GetService("Players")

local function onPlayerAdded(player: Player)
	for _, v in script.PlayerValues:GetChildren() do
		v:Clone().Parent = player
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)