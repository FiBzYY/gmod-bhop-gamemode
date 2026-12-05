local MAP = {}

local teleportPositionsToRemove = {
    Vector(4792, -456, -4489.5),
    Vector(4792, -696, -4489.5),
    Vector(4792, -936, -4489.5),
    Vector(4792, -1176, -4489.5),
    Vector(4792, -1416, -4489.5),
    Vector(-6908, 1648, -1792),
    Vector(-5178, 1648, -1888)
}

local boosters = {
    {
        pos = Vector(-2981.5, -380, 3253.5),
        block = Vector(-2628, -364, 3009),
        name = "sqee_boost_1800",
        axis = 2,
        edge = 672
    },
    {
        pos = Vector(-3580, 4, 3554.5),
        block = Vector(-3564, -364, 3393),
        name = "sqee_boost_1600",
        axis = 1,
        edge = -2528
    }
}

local boosterBlocks = {}

local function FindTrigger(class, pos)
    for _, ent in ipairs(ents.FindByClass(class)) do
        if ent:GetPos() == pos then return ent end
    end
end

local function FixBoosters()
    boosterBlocks = {}

    for _, booster in ipairs(boosters) do
        local push = FindTrigger("trigger_push", booster.pos)
        local block = FindTrigger("trigger_multiple", booster.block)
        if not IsValid(push) or not IsValid(block) then
            ErrorNoHalt("bhop_sqee: missing push or block for " .. booster.name .. "\n")
            continue
        end

        -- The widened pushes overlap, so each block needs its own filter.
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

        -- Extend inward to the opposite block edge, keeping the original Z bounds.
        local mins, maxs = push:GetCollisionBounds()
        maxs[booster.axis] = booster.edge - push:GetPos()[booster.axis]
        push:SetSolid(SOLID_BBOX)
        push:SetCollisionBounds(mins, maxs)
        -- Use this box for trigger touches without adding any Z padding.
        push:UseTriggerBounds(true, 0)
        push:SetNotSolid(true)
        push:SetTrigger(true)

        boosterBlocks[block] = booster.name
    end
end

hook.Add("AcceptInput", "bhop_sqee.Boosters", function(client, input, activator, caller, data)
    if input ~= "AddOutput" or data ~= "targetname activator_boost" then return end
    if not client:IsPlayer() then return end

    local name = boosterBlocks[caller]
    if not name then return end

    -- Keep the map's 0.01 activation and 0.51 reset outputs at their original times.
    client:SetName(name)
    return true
end)

hook.Add("PostCleanupMap", "bhop_sqee.Boosters", FixBoosters)

function MAP:InitPostEntity()
    for _, ent in pairs(ents.FindByClass("trigger_teleport")) do 
        if table.HasValue(teleportPositionsToRemove, ent:GetPos()) then 
            ent:Remove()
        end
    end

    FixBoosters()
end

return MAP
