--[[-------------------------------------------------------------------------
	Bunny Hop 
		by: George edted by fibzy

		file: modules/sv_ljstats.lua
		desc: LongJump Stats with and other Types Distance
        DOTO: Recode file without timers and better claculations
---------------------------------------------------------------------------]]

local Vector, MOVETYPE_NOCLIP = Vector, MOVETYPE_NOCLIP
local quickie, around = util.QuickTrace, math.Round
local IN_MOVERIGHT, IN_MOVELEFT, IN_JUMP = IN_MOVERIGHT, IN_MOVELEFT, IN_JUMP
local hook_Add, timer_Simple, fo = hook.Add, timer.Simple, string.format
local ipairs, abs = ipairs, math.abs
local IsValid, landtime = IsValid, 0.3

-----------------------------
-- Types
-----------------------------
local JUMP_LJ = 1
local JUMP_DROP = 2
local JUMP_UP = 3
local JUMP_LADDER = 4
local MAX_STRAFES = 50

local jumptypes = {[JUMP_LJ] = "LongJump", [JUMP_DROP] = "DropJump", [JUMP_UP] = "UpJump", [JUMP_LADDER] = "LadderJump"}

-----------------------------
-- Distance
-----------------------------
local jumpdist = {[JUMP_LJ] = 230, [JUMP_DROP] = 235, [JUMP_UP] = 200, [JUMP_LADDER] = 110}

-----------------------------
-- Cache
-----------------------------
local inbhop, strafes, ducking, lastducking = {}, {}, {}, {}
local didjump, strafenum, strafingright, strafingleft = {}, {}, {}, {}
local speed, lastspeed, newp, oldp = {}, {}, {}, {}
local lastent, lastonground, jumpproblem, jumppos = {}, {}, {}, {}
local tproblem, jumptype, ladder, strafe = {}, {}, {}, {}
local difference = (Core.HullStand[3] - Core.HullDuck[3])
local ba = bit.band

-----------------------------
-- LJ Stats
-----------------------------
hook_Add("SetupMove", "LJStats", function(p, data)
    local b = data:GetButtons()
    local onground = p:IsOnGround()
    local crouch = p:Crouching()

    if p:GetMoveType() == MOVETYPE_NOCLIP then
        LJTop.InvalidRun[p] = true
    end

    if not onground and didjump[p] and not inbhop[p] then
        if crouch then
            ducking[p] = true
        end

        local dontrun = false
        strafe[p] = strafe[p] or {}

        local c = 0
        if ba(b, IN_MOVELEFT) > 0 then c = c + 1 end
        if ba(b, IN_MOVERIGHT) > 0 then c = c + 1 end

        if c == 1 and ((strafenum[p] and strafenum[p] < MAX_STRAFES) or not strafenum[p]) then
            if strafenum[p] and ba(b, IN_MOVELEFT) > 0 and (strafingright[p] or (not strafingright[p] and not strafingleft[p])) then
                strafingright[p] = false
                strafingleft[p] = true
                strafenum[p] = strafenum[p] + 1
                strafe[p][strafenum[p]] = {0, 0}
            elseif strafenum[p] and ba(b, IN_MOVERIGHT) > 0 and (strafingleft[p] or (not strafingright[p] and not strafingleft[p])) then
                strafingright[p] = true
                strafingleft[p] = false
                strafenum[p] = strafenum[p] + 1
                strafe[p][strafenum[p]] = {0, 0}
            end
        elseif strafenum[p] and strafenum[p] == 0 then
            dontrun = true
        end

        if not strafenum[p] then
            dontrun = true
        end

        if not dontrun then
            speed[p] = data:GetVelocity()
            newp[p] = data:GetOrigin()

            if lastspeed[p] then
                local g = speed[p]:Length2D() - lastspeed[p]:Length2D()
                if g > 0 then
                    strafe[p][strafenum[p]][1] = strafe[p][strafenum[p]][1] + 1
                else
                    strafe[p][strafenum[p]][2] = strafe[p][strafenum[p]][2] + 1
                end

                strafe[p][strafenum[p]][3] = speed[p]

                local cp, op = newp[p], oldp[p]
                if lastducking[p] and not crouch then
                    op[3] = op[3] - difference
                elseif not lastducking[p] and crouch then
                    cp[3] = cp[3] - difference
                end

                lastducking[p] = crouch

                if (cp - op):Length2D() > (lastspeed[p]:Length2D() / 100 + 3) then
                    tproblem[p] = true
                end
            end

            oldp[p] = newp[p]
            lastspeed[p] = speed[p]
        elseif strafenum[p] and strafenum[p] ~= 0 then
            strafe[p][strafenum[p]][2] = strafe[p][strafenum[p]][2] + 1
        end
    end

    if p:GetMoveType() == MOVETYPE_LADDER then
        jumptype[p] = JUMP_LADDER
        ladder[p] = true
    else
        if ladder[p] then
            ladder[p] = false
            didjump[p] = true
            inbhop[p] = false
            jumppos[p] = data:GetOrigin()
            timer_Simple(0.2, function()
                jumpproblem[p] = false
                lastent[p] = nil
            end)
        end
    end

    if onground and not lastonground[p] then
        OnLand(p, data:GetOrigin())
    end

    lastonground[p] = onground

    if ba(b, IN_JUMP) > 0 and onground then
        timer_Simple(0.2, function()
            didjump[p] = true
            lastent[p] = nil
        end)
        jumppos[p] = data:GetOrigin()
    end
end)

-----------------------------
-- On Landing
-----------------------------
function OnLand(p, jpos)
    local good, bad, sync, i = 0, 0, 0, 0
    local totalstats = {sync = {}, speed = {}}
    local oldVel = nil

    if LJTop.InvalidRun[p] then
        inbhop[p] = false
        strafe[p] = {}
        strafenum[p] = 0
        jumppos[p] = nil
        strafingleft[p] = false
        strafingright[p] = false
        speed[p] = nil
        lastspeed[p] = nil
        jumpproblem[p] = false
        ducking[p] = false
        jumptype[p] = JUMP_LJ
        oldp[p] = nil
        newp[p] = nil
        tproblem[p] = false
        didjump[p] = false

        return
    end

    for k, v in pairs(strafe[p] or {}) do
        if type(v) == "table" then
            local sync = around((v[1] * 100) / (v[1] + v[2]), 2)
            if sync and sync ~= 0 and sync <= 100 then
                i = i + 1

                local curVel = around((v[3] or Vector(0, 0, 0)):Length2D())
                local diffSpeed = 0

                if oldVel then
                    diffSpeed = curVel - oldVel
                end

                totalstats.sync[i] = sync
                totalstats.speed[i] = curVel
                totalstats.gain = totalstats.gain or {}
                totalstats.gain[i] = diffSpeed

                oldVel = curVel

                good = good + v[1]
                bad = bad + v[2]
            end
        end
    end

    local straf = strafenum[p]
    local validlj = false
    local jt = jumptype[p]
    local dist = 0

    if jumppos[p] then 
        local cz = jpos[3]

        -- Handle slight Z differences
        if abs(cz - jumppos[p][3]) < 1 then 
            cz = jumppos[p][3]
        end

        -- Determine jump type based on Z delta
        if jt and cz < jumppos[p][3] then
            if jt ~= JUMP_LADDER then
                jt = JUMP_DROP
                validlj = true
            else
                validlj = true
                if jumppos[p][3] - cz > 20 then 
                    validlj = false
                end
            end
        elseif jt and cz > jumppos[p][3] then 
            if jt ~= JUMP_LADDER then
                jt = JUMP_UP
                validlj = true
            else
                validlj = true
                if jumppos[p][3] - cz < -20 then 
                    validlj = false
                end
            end
        elseif jt then 
            -- Flat LJ
            validlj = true
        end

        -- Distance calculation --
        dist = (jpos - jumppos[p]):Length2D()
        if jt ~= JUMP_LADDER then 
            dist = dist + 30
        end
    end

    local dj = didjump[p]
    if jumpproblem[p] or tproblem[p] then 
        validlj = false
    end

    -- DOTO: LJ Menu doesnt show all the time. also maybe just a UI problem?
    timer_Simple(landtime, function()
        if IsValid(p) and p:IsOnGround() then 
            inbhop[p] = false
           if dj and straf and straf ~= 0 and jumpdist[jt] and dist > jumpdist[jt] and validlj and good > 0 and bad > 0 then
                sync = (good * 100) / (good + bad)
                local nsync = around(sync * 100)
                local mysqlsync = around(sync, 2)
                p.LJList = p.LJList or {}
                p.LJCount = (p.LJCount or 0) + 1
                local LJCount = p.LJCount

                -- Store full data
                p.LJList[LJCount] = {speed = totalstats.speed, gainPct = totalstats.gain, sync = totalstats.sync}

                -- Will now serialize properly
                LJTop:Track(p, p:GetVelocity(), dist, 0, #totalstats.sync, jumptypes[jt], mysqlsync, LJCount)

                if p.ljen then
                    NETWORK:StartNetworkMessage(p, "LJStats", jumptypes[jt], around(dist, 2), totalstats.sync, totalstats.speed, nsync, totalstats.gain)
                end

                --p:PrintMessage(HUD_PRINTCONSOLE, fo("[%s] %d units", jumptypes[jt], around(dist, 2)))
                --p:PrintMessage(HUD_PRINTCONSOLE, "Strafe   Speed   Sync")

                for k, v in ipairs(totalstats.sync) do 
                   -- p:PrintMessage(HUD_PRINTCONSOLE, fo("%2d        %3d      %d%%", k, totalstats.speed[k], v))
                end

               -- p:PrintMessage(HUD_PRINTCONSOLE, "Total Sync: " .. mysqlsync .. "%")
            end
        end
    end)

    inbhop[p] = true
    strafe[p] = {}
    strafenum[p] = 0
    jumppos[p] = nil
    strafingleft[p] = false
    strafingright[p] = false
    speed[p] = nil
    lastspeed[p] = nil
    jumpproblem[p] = false
    ducking[p] = false

    if not didjump[p] then inbhop[p] = false end

    jumptype[p] = JUMP_LJ
    oldp[p] = nil
    newp[p] = nil
    tproblem[p] = false
    didjump[p] = false
end

-----------------------------
-- LJ PlayerSpawn
-----------------------------
hook_Add("PlayerSpawn", "LJPlayerSpawn", function(p)
    inbhop[p] = false
    strafe[p] = {}
    strafenum[p] = 0
    jumppos[p] = nil
    strafingleft[p] = false
    strafingright[p] = false
    speed[p] = nil
    lastspeed[p] = nil
    jumpproblem[p] = false
    ducking[p] = false
    jumptype[p] = JUMP_LJ
    oldp[p] = nil
    newp[p] = nil
    tproblem[p] = false
    didjump[p] = false
end)