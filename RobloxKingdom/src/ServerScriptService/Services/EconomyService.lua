--[[
    EconomyService.lua
    Manages player currency securely using Knit
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Common.Knit)

local EconomyService = Knit.CreateService {
    Name = "EconomyService",
    Client = {
        GoldChanged = Knit.CreateSignal(), -- Signal for UI updates
    },
}

-- In-memory cache (Production should use ProfileService)
local playerGold = {}

function EconomyService:AddGold(player, amount)
    assert(type(amount) == "number" and amount > 0, "Invalid amount")
    
    local current = playerGold[player] or 0
    playerGold[player] = current + amount
    
    -- Notify client securely
    self.Client.GoldChanged:Fire(player, playerGold[player])
    print(string.format("💰 %s earned %d Gold (Total: %d)", player.Name, amount, playerGold[player]))
end

function EconomyService:GetGold(player)
    return playerGold[player] or 0
end

function EconomyService.Client:GetGold(player)
    return self.Server:GetGold(player)
end

function EconomyService:KnitStart()
    print("EconomyService Initialized")
end

return EconomyService
