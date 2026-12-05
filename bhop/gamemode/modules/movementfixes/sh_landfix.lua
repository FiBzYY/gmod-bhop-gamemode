--[[-----------------------------------------------------------------------
    Bunny Hop 
        file by: fibzy

        file: modules/movementfixes/sh_landfix.lua
        desc: Land Fix ported from CS:S
---------------------------------------------------------------------------]]

local util_TraceHull, FIXED_LANDFIX_VALUE = util.TraceHull, 1.42
local min, floor, abs = math.min, math.floor, math.abs
local MIN_STANDABLE_ZNRM = Movement.MinStandableZNrm

-- Player DT Float 1/2, Bool 2..6 and Int 2 belong to landing prediction.
local LAND_OFFSET, LAND_HEIGHT, LAND_MODE = 1, 2, 2
local LAND_GROUND, LAND_JUMP, LAND_APPLIED, LAND_CROUCH, LAND_SKIP = 2, 3, 4, 5, 6

function Movement:GetLandingState(client)
    return {
        grounded = client:GetDTBool(LAND_GROUND),
        offset = client:GetDTFloat(LAND_OFFSET),
        jump = client:GetDTBool(LAND_JUMP),
        applied = client:GetDTBool(LAND_APPLIED),
        height = client:GetDTFloat(LAND_HEIGHT),
        crouched = client:GetDTBool(LAND_CROUCH),
        mode = client:GetDTInt(LAND_MODE)
    }
end

function Movement:SetLandingState(client, state)
    client:SetDTBool(LAND_GROUND, state and state.grounded or false)
    client:SetDTFloat(LAND_OFFSET, state and state.offset or 0)
    client:SetDTBool(LAND_JUMP, state and state.jump or false)
    client:SetDTBool(LAND_APPLIED, state and state.applied or false)
    client:SetDTFloat(LAND_HEIGHT, state and state.height or 0)
    client:SetDTBool(LAND_CROUCH, state and state.crouched or false)
    client:SetDTInt(LAND_MODE, state and state.mode or client.landing_mode or 0)

    -- A reset can happen inside movement when a map trigger teleports us.
    client:SetDTBool(LAND_SKIP, true)
end

local function TraceGround(client, origin)
    local trace = util_TraceHull({
        start = origin,
        endpos = Vector(origin[1], origin[2], origin[3] - 2),
        mins = client:OBBMins(),
        maxs = client:OBBMaxs(),
        filter = client,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })

    if not trace.Hit or trace.StartSolid or trace.AllSolid or trace.HitNormal[3] < MIN_STANDABLE_ZNRM then return end
    return trace
end

local function SetLandingOrigin(client, data, height)
    local origin = data:GetOrigin()

    if abs(height - origin[3]) <= 0.0001 then return true end

    local target = Vector(origin[1], origin[2], height)
    local trace = util_TraceHull({
        start = origin,
        endpos = target,
        mins = client:OBBMins(),
        maxs = client:OBBMaxs(),
        filter = client,
        mask = MASK_PLAYERSOLID,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })

    if trace.StartSolid or trace.AllSolid or trace.Hit then return false end
    data:SetOrigin(target)
    return true
end

-------------------------------------------------
-- CSS Landing Types
-------------------------------------------------
function Movement:CSSLanding(client, data, teleported)
    local mode = client.landing_mode or 0
    if client:GetDTInt(LAND_MODE) ~= mode then
        self:SetLandingState(client)
    end

    local skip = teleported or client:IsBot() or not client:Alive() or client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 or (mode ~= 1 and mode ~= 2)
    client:SetDTBool(LAND_SKIP, skip)

    if skip then
        if not teleported then
            client:SetDTFloat(LAND_HEIGHT, 0)
            client:SetDTFloat(LAND_OFFSET, 0)
            client:SetDTBool(LAND_APPLIED, false)
        end
        return
    end

    -- Haze runs on the command after landing, once Source has processed the
    -- floor's trigger contacts. Lifting in FinishMove can miss thin boosters.
    if mode == 2 then
        self:FinishCSSLanding(client, data, true)
    end

    -- Capture the command's starting ground state before Source moves or ducks.
    local onGround = client:IsOnGround()
    client:SetDTBool(LAND_GROUND, onGround)

    if not onGround then
        local origin = data:GetOrigin()
        local trace = TraceGround(client, origin)
        local falling = data:GetVelocity()[3] <= 0

        client:SetDTFloat(LAND_OFFSET, trace and falling and origin[3] - trace.HitPos[3] or 0)
        client:SetDTBool(LAND_CROUCH, client:Crouching())

        -- Re-arm only after leaving the ground probe, not a ground-flag flicker.
        if not trace then client:SetDTBool(LAND_APPLIED, false) end
    end
end

-- CS:S runs after movement; Haze consumes that ground transition next SetupMove.
function Movement:FinishCSSLanding(client, data, beforeMove)
    if client:GetDTBool(LAND_SKIP) then return end
    if client:GetMoveType() ~= MOVETYPE_WALK or client:WaterLevel() > 1 then return end

    local mode = client:GetDTInt(LAND_MODE)
    if mode ~= 1 and mode ~= 2 then return end
    if (mode == 2) ~= (beforeMove == true) then return end

    local onGround = client:IsOnGround()
    local wasGround = client:GetDTBool(LAND_GROUND)
    local crouching = client:Crouching()
    local sameHull = crouching == client:GetDTBool(LAND_CROUCH)

    if not onGround then
        client:SetDTFloat(LAND_HEIGHT, 0)

        -- Keep the existing alternating crouch takeoff behaviour, but consume it
        -- on the actual takeoff and never reuse a standing-hull trace after ducking.
        if mode == 1 and crouching and wasGround and data:KeyDown(IN_JUMP) then
            local jump = not client:GetDTBool(LAND_JUMP)
            client:SetDTBool(LAND_JUMP, jump)

            local offset = client:GetDTFloat(LAND_OFFSET)
            if not jump and sameHull and offset > 0 then
                SetLandingOrigin(client, data, data:GetOrigin()[3] + offset)
            end
        end

        return
    end

    local landed = not wasGround
    local height = client:GetDTFloat(LAND_HEIGHT)

    client:SetDTFloat(LAND_HEIGHT, 0)

    -- Crouched landings retain their separate takeoff behaviour.
    if crouching then return end

    local ground = client:GetGroundEntity()
    if IsValid(ground) and ground:GetVelocity()[3] ~= 0 then return end

    if landed then
        -- Both modes consume one correction per landing. The offset can briefly
        -- drop ground contact while sliding, which must not apply it again.
        if client:GetDTBool(LAND_APPLIED) then return end
        client:SetDTBool(LAND_APPLIED, true)

        if mode == 2 then
            height = FIXED_LANDFIX_VALUE
        else
            height = sameHull and client:GetDTFloat(LAND_OFFSET) or 0
        end
    elseif data:GetVelocity():Length2DSqr() >= 1 or data:GetForwardSpeed() ~= 0 or data:GetSideSpeed() ~= 0 then
        -- Walking gives the engine ownership of floor snapping again.
        return
    end

    if height <= 0 then return end

    local trace = TraceGround(client, data:GetOrigin())
    if not trace then return end

    local floorZ = trace.HitPos[3]
    local target = height

    if mode == 2 then
        -- Haze targets a total gap, including its fractional-floor correction.
        target = target - min(floorZ - floor(floorZ), 0.03125)
    end

    -- Assign an absolute floor-relative height; never accumulate another offset.
    if SetLandingOrigin(client, data, floorZ + target) then
        client:SetDTFloat(LAND_HEIGHT, height)
    end
end