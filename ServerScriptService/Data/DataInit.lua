-- @ScriptType: Script
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.Modules.ProfileStore)

local template =  require(ServerScriptService.Data.Template)
local DataManager = require(ServerScriptService.Data.DataManager)

local function GetStoreName()
	return RunService:IsStudio() and "Test" or "Live"
end

local PlayerStore = ProfileStore.New(GetStoreName(), template)

local function Initialize(player: Player, profile : typeof(PlayerStore:StartSessionAsync()))
	
	local leaderstats = Instance.new("Folder", player)
	leaderstats.Name = "leaderstats"
	
	local Kills = Instance.new("IntValue", leaderstats)
	Kills.Name = "Kills"
	Kills.Value = profile.Data.Kills
	
	
end


local function PlayerAdded(player: Player)
	local profile = PlayerStore:StartSessionAsync("Player_"..player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	
	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile()
		
		profile.OnSessionEnd:Connect(function()
			DataManager.Profiles[player] = nil
			player:Kick("If you're seeing this, something went wrong! Please rejoin.")
		end)
		
		if player.Parent == Players then
			
			DataManager.Profiles[player] = profile
			Initialize(player, profile)
		else
			profile:EndSession()
		end
	else
		player:Kick("Data error occurred. Please rejoin.")
	end
end

for _, player in Players:GetPlayers() do
	task.spawn(PlayerAdded, player)
end

Players.PlayerAdded:Connect(PlayerAdded)

Players.PlayerRemoving:Connect(function(player)
	local profile = DataManager.Profiles[player]
	if not profile then return end
	
	profile:EndSession()
	DataManager.Profiles[player] = nil
end)