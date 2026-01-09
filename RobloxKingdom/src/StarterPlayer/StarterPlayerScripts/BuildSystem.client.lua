--[[
    BuildSystem.lua
    Handles client-side placement logic and grid snapping
    Author: Sisyphus
]]

local BuildSystem = {}
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local GRID_SIZE = 4
local PLACEMENT_RANGE = 50

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local isBuilding = false
local currentGhost = nil

-- Utility: Snap position to grid
local function SnapToGrid(position)
    return Vector3.new(
        math.floor(position.X / GRID_SIZE + 0.5) * GRID_SIZE,
        position.Y,
        math.floor(position.Z / GRID_SIZE + 0.5) * GRID_SIZE
    )
end

function BuildSystem:StartPlacement(modelId)
    isBuilding = true
    print("Started placement for: " .. modelId)
    -- Logic to create ghost model would go here
end

function BuildSystem:StopPlacement()
    isBuilding = false
    if currentGhost then
        currentGhost:Destroy()
        currentGhost = nil
    end
end

-- Update loop for ghost movement
RunService.RenderStepped:Connect(function()
    if isBuilding and mouse.Target then
        local targetPos = mouse.Hit.Position
        local snappedPos = SnapToGrid(targetPos)
        -- Update ghost model CFrame to snappedPos
    end
end)

-- Input handling for placement click
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    
    if input.UserInputType == Enum.UserInputType.MouseButton1 and isBuilding then
        -- Fire RemoteEvent to server to place building
        print("Requesting placement at mouse location")
    end
end)

return BuildSystem
