--[[-------------------------------------------------------------------------
    Bunny Hop 
        by: ClazStudio edited by fibzy

        file: modules/cl_cheats.lua
        desc: Changing brightness and fog toggles
---------------------------------------------------------------------------]]

local ADD, REMOVE, MATERIAL_FOG_NONE = hook.Add, hook.Remove, MATERIAL_FOG_NONE

-------------------------------------------------
-- Setting Cheats
-------------------------------------------------
local setting_fullbright = CreateClientConVar("bhop_fullbright", "0", false, true, "Full-bright", 0, 1)
local setting_fullbright_toggle = CreateClientConVar("bhop_toggle_fullbright", "0", true, true, "Full-bright mode", 0, 1)
local setting_removeFog = CreateClientConVar("bhop_fog", "0", false, true)
local setting_gammaColors = CreateClientConVar("bhop_gamma_colors", "0", false, true)

-------------------------------------------------
-- Fullbright Toggle
-------------------------------------------------
local FULLBRIGHT_HOOK = "bhop_fullbright"
local FULLBRIGHT_RESET_HOOK = "bhop_fullbright_reset"
local lightingModeChanged = false

local function ResetFullbright(force)
    if not force and not lightingModeChanged then return end

    render.SetLightingMode(0)
    render.SuppressEngineLighting(false)
    lightingModeChanged = false
end

local function RemoveFullbrightHooks()
    REMOVE("PreRender", FULLBRIGHT_HOOK)
    REMOVE("PostRender", FULLBRIGHT_HOOK)
    REMOVE("PreDrawHUD", FULLBRIGHT_HOOK)
    REMOVE("PreDrawEffects", FULLBRIGHT_HOOK)
    REMOVE("PostDrawEffects", FULLBRIGHT_HOOK)
    REMOVE("PreDrawOpaqueRenderables", FULLBRIGHT_HOOK)
    REMOVE("PostDrawTranslucentRenderables", FULLBRIGHT_HOOK)
    REMOVE("SetupWorldFog", FULLBRIGHT_HOOK)
end

local function ApplyFullbright(enabled)
    RemoveFullbrightHooks()
    REMOVE("PreRender", FULLBRIGHT_RESET_HOOK)

    if enabled then
        ADD("PreRender", FULLBRIGHT_HOOK, function()
            render.SuppressEngineLighting(false)
            render.SetLightingMode(1)
            lightingModeChanged = true
        end)

        ADD("PostRender", FULLBRIGHT_HOOK, ResetFullbright)
        ADD("PreDrawHUD", FULLBRIGHT_HOOK, ResetFullbright)
        return
    end

    -- Reset once inside a render hook so map lighting cannot inherit stale state.
    ADD("PreRender", FULLBRIGHT_RESET_HOOK, function()
        ResetFullbright(true)
        REMOVE("PreRender", FULLBRIGHT_RESET_HOOK)
    end)
end

cvars.AddChangeCallback("bhop_fullbright", function(_, _, val)
    ApplyFullbright(tonumber(val) == 1)
end, "bhop_fullbright")

ApplyFullbright(setting_fullbright:GetBool())

-------------------------------------------------
-- Toggle Fullbright Using Flashlight Key
-------------------------------------------------
ADD("PlayerBindPress", "bhop_fullbright", function(client, bind, pressed)
    if bind == "impulse 100" and pressed then 
        if not setting_fullbright_toggle:GetBool() then 
            return
        end

        setting_fullbright:SetBool(not setting_fullbright:GetBool())
        surface.PlaySound("items/flashlight1.wav")
        return true
    end
end)

-------------------------------------------------
-- Fog Removal
-------------------------------------------------
ADD("SetupSkyboxFog", "bhop_fog", function()
    if render.GetRenderTarget() ~= nil then return end
    if not setting_removeFog:GetBool() then return end

    render.FogMode(MATERIAL_FOG_NONE)
    render.FogStart(99999)
    render.FogEnd(99999)
    render.FogMaxDensity(0)

    return true
end)

ADD("RenderScreenspaceEffects", "bhop_fog", function()
    if not setting_removeFog:GetBool() then
        render.FogMode(MATERIAL_FOG_NONE)
    end
end)

-------------------------------------------------
-- No Fog CVar Callback
-------------------------------------------------
cvars.AddChangeCallback("bhop_fog", function(_, _, newVal)
    if not tobool(newVal) then 
        ADD("SetupWorldFog", "bhop_fog", function()
            return true
        end)

        ADD("SetupSkyboxFog", "bhop_fog", function()
            return true
        end)

        ADD("RenderScreenspaceEffects", "bhop_fog", function()
            render.FogMode(MATERIAL_FOG_NONE)
        end)
    else
        REMOVE("SetupWorldFog", "bhop_fog")
        REMOVE("SetupSkyboxFog", "bhop_fog")
        REMOVE("RenderScreenspaceEffects", "bhop_fog")
    end
end)

-------------------------------------------------
-- Networking for Fullbright Toggle
-------------------------------------------------
net.Receive("Bhop_ToggleFullbright", function()
end)

-------------------------------------------------
-- Map Color / Brightness
-------------------------------------------------
local colorSettings = {["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0, ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1, ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0}
concommand.Add("bhop_brightness", function(_, _, args)
    colorSettings["$pp_colour_contrast"] = tonumber(args[1]) or 1
end)

ADD("RenderScreenspaceEffects", "MapBrightness", function()
    if colorSettings["$pp_colour_contrast"] ~= 1 then 
        DrawColorModify(colorSettings)
    end
end)

-------------------------------------------------
-- Disable Post Processing
-------------------------------------------------
ADD("PostProcessPermitted", "DisablePostProcessing", function()
    return false
end)