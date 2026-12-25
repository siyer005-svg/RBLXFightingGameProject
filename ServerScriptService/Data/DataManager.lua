-- @ScriptType: ModuleScript
local DataManager = {}

DataManager.Profiles = {}

function DataManager.UpdateKills(player : Player, amount : number)
	local profile = DataManager.Profiles[player]
	if not profile then return end
	
	profile.Data.Kills += amount
	player.leaderstats.Kills.Value = profile.Data.Kills
end

return DataManager
