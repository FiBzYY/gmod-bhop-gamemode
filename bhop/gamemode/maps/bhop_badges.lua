local MAP = {}

local teleportPositionsToRemove = {
    Vector(-9712, 4815.97, 592.5),
    Vector(-12768, 3040, -8151.5),
    Vector(-12768, 1312, -8151.5),
    Vector(-12768, 2464, -8151.5),
    Vector(-12768, 1888, -8151.5),
    Vector(-12768, 736, -8151.5),
    Vector(-12768, 160, -8151.5),
    Vector(-2584.01, 13448, -1167.5),
    Vector(-2752.22, 14216, -1296),
    Vector(-2920.01, 14216, -1255.5),
    Vector(-2920.01, 13448, -1255.5)
}

local boosters = {
    {
        pos = Vector(-2144, 6432, -4832),
        block = Vector(-2144.01, 6496, -4991),
        name = "badges_boost_lower",
        mins = Vector(-2560, 6208, 0),
        maxs = Vector(-2048, 6528, 0)
    },
    {
        pos = Vector(-2400, 6368.02, -4510),
        block = Vector(-2400.05, 6368, -4671),
        name = "badges_boost_upper",
        mins = Vector(-2560, 5664, 0),
        maxs = Vector(-1728, 6528, 0)
    }
}

local boosterBlocks = {}

local function FindTrigger(class, pos)
    for _, ent in ipairs(ents.FindByClass(class)) do
        if ent:GetPos():DistToSqr(pos) < 1 then return ent end
    end
end

local function FixBoosters()
    boosterBlocks = {}

    for _, booster in ipairs(boosters) do
        local push = FindTrigger("trigger_push", booster.pos)
        local block = FindTrigger("trigger_multiple", booster.block)
        if not IsValid(push) or not IsValid(block) then
            ErrorNoHalt("bhop_badges: missing push or block for " .. booster.name .. "\n")
            continue
        end

        -- Each block activates its own push, so widened areas cannot stack boosts.
        local name = booster.name .. "_filter"
        local filter = ents.FindByName(name)[1]
        if not IsValid(filter) then
            filter = ents.Create("filter_activator_name")
            if not IsValid(filter) then continue end

            filter:SetName(name)
            filter:SetKeyValue("filtername", booster.name)
            filter:SetKeyValue("Negated", "0")
            filter:Spawn()
            filter:Activate()
        end

        push:SetKeyValue("filtername", name)
        push:Activate()

        -- Widen toward the next platform in X/Y; retain both original Z bounds.
        local pos = push:GetPos()
        local mins, maxs = push:GetCollisionBounds()
        for axis = 1, 2 do
            mins[axis] = booster.mins[axis] - pos[axis]
            maxs[axis] = booster.maxs[axis] - pos[axis]
        end
        push:SetSolid(SOLID_BBOX)
        push:SetCollisionBounds(mins, maxs)
        push:UseTriggerBounds(true, 0)
        push:SetNotSolid(true)
        push:SetTrigger(true)

        boosterBlocks[block] = booster.name
    end
end

hook.Add("AcceptInput", "bhop_badges.Boosters", function(client, input, activator, caller, data)
    if input ~= "AddOutput" or data ~= "targetname activator_boost" then return end
    if not client:IsPlayer() then return end

    local name = boosterBlocks[caller]
    if not name then return end

    -- Only replace the activation name; the map keeps its 0.01/0.51 timings.
    client:SetName(name)
    return true
end)

hook.Add("PostCleanupMap", "bhop_badges.Boosters", FixBoosters)

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end

    FixBoosters()
end

return MAP
