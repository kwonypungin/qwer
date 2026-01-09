--[[
    Knit.lua (Mock)
    Minimal implementation for prototype compilation
]]

local Knit = {}
Knit.Services = {}
Knit.Controllers = {}

function Knit.CreateService(def)
    Knit.Services[def.Name] = def
    return def
end

function Knit.CreateController(def)
    Knit.Controllers[def.Name] = def
    return def
end

function Knit.CreateSignal()
    return {
        Fire = function() end,
        Connect = function() end
    }
end

function Knit.Start()
    return {
        andThen = function(self, callback) callback() return self end,
        catch = function() end
    }
end

function Knit.GetService(name)
    return {
        GoldChanged = Knit.CreateSignal()
    }
end

return Knit
