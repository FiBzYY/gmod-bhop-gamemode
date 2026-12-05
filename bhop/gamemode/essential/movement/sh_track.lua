--[[----------------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: essential/movement/sh_track.lua
		desc: The file that handles movement tracking.
--------------------------------------------------------------------------------------]]

local Iv, Vector, vector_origin = IsValid, Vector, Vector(0, 0, 0)
local bn, ba = bit.bnot, bit.band

-----------------------------
-- Top Speed
-----------------------------
function Movement:TopSpeed(client, data, velocity2d)
	if client.running then 
		local top = client.topspeed or 0

		-- update if faster
		if velocity2d > top then 
			client.topspeed = velocity2d
		end
	end
end

------------------------------------------------------
--  Track Crouch boosting 
------------------------------------------------------
function Movement:TrackCrouchBoost(client)
    if client:IsBot() then return end

    local onGround = ba(client:GetFlags(), FL_ONGROUND) > 0
    local crouching = client:Crouching()

    client.crouchBoost = false
    client.normalCrouch = false

    if not onGround and not crouching and client.wasCrouching and client.crouchgroundticks == 1 then
        client.crouchBoost = true
        client.crouchboosts = (client.crouchboosts or 0) + 1

        local rec = BOT.Recording[client]
        if rec and client.lastLandingFrame then
            rec[12][client.lastLandingFrame] = 1
        end
    elseif crouching then 
        client.normalCrouch = true
    end

    -- Both crouch movement paths can update groundFrames during the same tick.
    client.crouchgroundticks = onGround and (client.crouchgroundticks or 0) + 1 or 0
    client.wasGround = onGround
    client.wasCrouching = crouching
end

-----------------------------
-- Restart Speed Fix
-----------------------------
function Movement:RestartFix(client, data)
    if not Iv(client) then return end
    if not client.resetTicks then return end

    data:SetVelocity(vector_origin)
    client.resetTicks = client.resetTicks - 1

    if client.resetTicks <= 0 then 
        client.resetTicks = nil
    end
end

-----------------------------
-- Track Zone Ticks
-----------------------------
function Movement:TrackZoneTicks(client)
	local touching, onGround = client.TouchingTrigger, client:IsOnGround()

	if touching and not client.wasTouchingTrigger then 
		local ticks = client.groundTicks or 0
		client.badStart = ticks >= 2
	end

	client.wasTouchingTrigger = touching
	client.groundTicks = client.groundTicks or 0
	client.airTicks = client.airTicks or 0

	if onGround then 
		client.groundTicks = client.groundTicks + 1
		client.airTicks = 0
		client.hasLandedInStart = true
	else 
		client.groundTicks = 0
		client.airTicks = client.airTicks + 1
	end
end