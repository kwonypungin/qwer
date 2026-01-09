--[[
    KnitClient.client.lua
    Entry point for client-side Knit framework
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Knit = require(ReplicatedStorage.Common.Knit)

-- Load Controllers
for _, file in ipairs(StarterPlayer.StarterPlayerScripts.Controllers:GetChildren()) do
    if file:IsA("ModuleScript") and file.Name:match("Controller$") then
        require(file)
    end
end

Knit.Start():andThen(function()
    print("🎮 Kingdom Client Started")
    -- Hook for global client events
end):catch(warn)
