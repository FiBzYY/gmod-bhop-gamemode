--[[-------------------------------------------------------------------------
		by: Gravious edited by fibzy

		file: sh_multi_hops.lua
		desc: Multi BHops and doors falling down to fast
        DOTO: Some way to not make them fall and to really just teleport
---------------------------------------------------------------------------]]
local timer_Simple, tostring, IsValid, tonumber = timer.Simple, tostring, IsValid, tonumber
local sf, sl, tn = string.find, string.lower, tonumber

local Boosters = { ["bhop_challenge2"] = 1, ["bhop_ytt_space"] = 1.1, ["bhop_dan"] = 1.5 }

function Core:MPHops(client)
    if not IsValid(client) then return end
    if game.GetMap() == "bhop_badges" then return end

    local ent = client:GetGroundEntity()
    if not IsValid(ent) then return end

    if tn(ent:GetNWInt("Platform", 0)) ~= 0 then 
        local boostMultiplier = (Boosters[game.GetMap()] or 1.3)
        local boostDelay = 0.02

        if ent:GetClass() == "func_door" or ent:GetClass() == "func_button" then 
            if ent.BHSp and ent.BHSp > 100 then 
                timer_Simple(boostDelay, function()
                    if IsValid(client) then 
                        local vel = client:GetVelocity()
						client:SetVelocity(Vector(0, 0, ent.BHSp * (Boosters[game.GetMap()] or 1.3)))
                    end
                end)
            elseif (ent:GetClass() == "func_door" or ent:GetClass() == "func_button") then
                timer_Simple(0.2, function() if IsValid(ent) then ent:SetOwner(client) end end)
                timer_Simple(0.9, function() if IsValid(ent) then ent:SetOwner() end end) -- disable block = fall
            end
        end
    end
end