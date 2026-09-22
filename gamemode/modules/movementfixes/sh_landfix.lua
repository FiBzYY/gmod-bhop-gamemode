--[[-------------------------------------------------------------------------
    Bunny Hop 
        by: fibzy

    file: modules/movementfixes/sh_landfix.lua
    desc: Land Fix ported from CS:S
---------------------------------------------------------------------------]]

local util_TraceHull, FIXED_LANDFIX_VALUE = util.TraceHull, 1.42

-------------------------------------------------
-- CSS Landing Types
-------------------------------------------------
function Movement:CSSLanding(client, data)
    local cssonGround = client:IsOnGround()
    local csswasGround = client.csswasGround
    local origin = data:GetOrigin()
    local crouching = client:Crouching()
    local mode = client.landing_mode
    local vel2d = data:GetVelocity():Length2D()

    if not IsFirstTimePredicted() then return end
    if mode == 0 then return end
    if vel2d == 0 then return end

    local landingTrace

    if not cssonGround then 
        landingTrace = util_TraceHull({
            start = origin,
            endpos = origin - Vector(0, 0, 2),
            mins = client:OBBMins(),
            maxs = client:OBBMaxs(),
            filter = client,
            mask = MASK_PLAYERSOLID
        })
    end

    -- Crouching keep this separate
    if crouching then 
        if landingTrace and landingTrace.Hit then 
            client.cssLandingOffset = origin[3] - landingTrace.HitPos[3]
        end

        client.csswasGround = cssonGround

        if not csswasGround or cssonGround then return end

        if mode == 1 then 
            client.cssJumpState = not client.cssJumpState

            if client.cssJumpState then return end

            origin[3] = origin[3] + (client.cssLandingOffset or 0)
            data:SetOrigin(origin)
        end

        return
    end

    -- Standing CS:S offset
    if landingTrace then 
        if landingTrace.Hit then 
            client.cssLandingOffset = origin[3] - landingTrace.HitPos[3]
        else
            client.cssLandingOffset = nil
        end
    end

    -- Normal CS:S landing
    if mode == 1 and not csswasGround and cssonGround then 
        if client.cssLandingOffset then
            origin[3] = origin[3] + client.cssLandingOffset
            data:SetOrigin(origin)
        end
    end

    -- Haze standing landing
    if mode == 2 then 
        -- Re-arm only when we're properly airborne.
        -- This avoids edge ground flicker reapplying SetOrigin.
        if not cssonGround and landingTrace and not landingTrace.Hit then 
            client.hazeLandingApplied = false
        end

        -- Apply once per actual landing.
        if not csswasGround and cssonGround and not client.hazeLandingApplied then 
            origin[3] = origin[3] + FIXED_LANDFIX_VALUE
            data:SetOrigin(origin)

            client.hazeLandingApplied = true
        end
    end

    client.csswasGround = cssonGround
end