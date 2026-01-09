--[[
    InteractionController.lua
    Handles "Juice" and feedback for player interactions
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Common.Knit)

local InteractionController = Knit.CreateController { Name = "InteractionController" }

function InteractionController:KnitStart()
    local EconomyService = Knit.GetService("EconomyService")
    
    EconomyService.GoldChanged:Connect(function(newAmount)
        self:PlayCoinSound()
        self:ShowConfetti()
        print("UI Update: Gold is now " .. newAmount)
    end)
end

function InteractionController:PlayCoinSound()
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxassetid://12345678" -- Placeholder ID
    sound.Parent = workspace
    sound.PlayOnRemove = true
    sound:Destroy()
end

function InteractionController:ShowConfetti()
    -- Logic to spawn particle emitter on screen
    print("🎉 CONFETTI EXPLOSION 🎉")
end

return InteractionController
