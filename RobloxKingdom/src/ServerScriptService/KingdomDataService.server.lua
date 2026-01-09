--[[
    KingdomDataService.lua
    Manages player data using ProfileService pattern (Mock implementation for prototype)
    Author: Sisyphus
]]

local KingdomDataService = {}
local Players = game:GetService("Players")

-- Schema for new players
local PROFILE_TEMPLATE = {
    Gold = 100,
    Gems = 0,
    Prestige = 0,
    KingdomName = "My Kingdom",
    Buildings = {}, -- { {ID="House1", X=10, Z=10, Rot=0} }
    Unlocks = { "Grassland" },
    LastLogin = 0
}

local Profiles = {}

function KingdomDataService:LoadProfile(player)
    print("Loading profile for " .. player.Name)
    -- In production, this would use ProfileService/DataStore2
    if not Profiles[player.UserId] then
        Profiles[player.UserId] = table.clone(PROFILE_TEMPLATE)
    end
    return Profiles[player.UserId]
end

function KingdomDataService:SaveProfile(player)
    print("Saving profile for " .. player.Name)
    -- DataStore Save logic here
end

function KingdomDataService:Get(player, key)
    local profile = Profiles[player.UserId]
    if profile then
        return profile[key]
    end
end

-- Hook into player events
Players.PlayerAdded:Connect(function(player)
    KingdomDataService:LoadProfile(player)
end)

Players.PlayerRemoving:Connect(function(player)
    KingdomDataService:SaveProfile(player)
    Profiles[player.UserId] = nil
end)

return KingdomDataService
