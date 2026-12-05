--[[------------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: modules/misc/cl_disableanimation.lua
        desc: disables animation to improve fps.
---------------------------------------------------------------------------]]

local setting_disable_anims = CreateClientConVar("bhop_disable_anims", "1", true, false)

local IdleActivity = ACT_HL2MP_IDLE
local MainStand = ACT_MP_STAND_IDLE

local IdleActivityTranslate = {
    [ACT_MP_STAND_IDLE] = IdleActivity,
    [ACT_MP_WALK] = IdleActivity + 1,
    [ACT_MP_RUN] = IdleActivity + 2,
    [ACT_MP_CROUCH_IDLE] = IdleActivity + 3,
    [ACT_MP_CROUCHWALK] = IdleActivity + 4,
    [ACT_MP_ATTACK_STAND_PRIMARYFIRE] = IdleActivity + 5,
    [ACT_MP_ATTACK_CROUCH_PRIMARYFIRE] = IdleActivity + 5,
    [ACT_MP_RELOAD_STAND] = IdleActivity + 6,
    [ACT_MP_RELOAD_CROUCH] = IdleActivity + 6,
    [ACT_MP_JUMP] = ACT_HL2MP_JUMP_SLAM,
    [ACT_MP_SWIM] = IdleActivity + 9,
    [ACT_LAND] = ACT_LAND
}

function GM:TranslateActivity(ply, act)
    if not isnumber(act) then 
        act = ACT_MP_STAND_IDLE
    end

    local newact = ply:TranslateWeaponActivity(act)
    if setting_disable_anims:GetBool() then 
        if act == newact then
            return IdleActivityTranslate[act] or IdleActivity
        end

        return newact
    end

    if act == newact then 
        return IdleActivityTranslate[act]
    end

    return newact
end

function GM:CalcMainActivity(ply, vel)
    if setting_disable_anims:GetBool() then 
        return MainStand, -1
    end

    return self.BaseClass.CalcMainActivity(self, ply, vel)
end