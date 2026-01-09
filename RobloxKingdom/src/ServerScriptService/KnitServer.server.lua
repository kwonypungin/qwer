--[[
    KnitServer.server.lua
    Entry point for server-side Knit framework
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Mock loading Knit (In production, use actual module)
local Knit = require(ReplicatedStorage.Common.Knit)

-- Load Services
for _, file in ipairs(ServerScriptService.Services:GetChildren()) do
    if file:IsA("ModuleScript") and file.Name:match("Service$") then
        require(file)
    end
end

Knit.Start():andThen(function()
    print("🏰 Kingdom Server Started")
    -- Hook for global server events
end):catch(warn)
