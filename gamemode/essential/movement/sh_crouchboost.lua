--[[----------------------------------------------------------------------------------
	Bunny Hop 
		by: justa (www.steamcommunity.com/id/just_adam) edited by fibzy

		file: essential/sh_crouchboost.lua
		desc: Crouch boosting movement that handles crouch pop up.
		Covers 7.20 CB if needed.
--------------------------------------------------------------------------------------]]

local DuckSpeedValue, UnDuckSpeedValue, groundtickstiming = Core.DuckSpeed, Core.UnDuckSpeed, Core.TicksOnGround

-----------------------------------------------------
-- Set Duck Speeds 
-----------------------------------------------------
function Movement:SetDuckSpeeds(client, duck, unduck)
	client:SetDuckSpeed(duck)
	client:SetUnDuckSpeed(unduck)
end

------------------------------------------------------
--  New Crouch boosting 
------------------------------------------------------
function Movement:CrouchBoost(client, onGround, ApplyAutoHop, wantsJump)
	-- Wants to jump
    if ApplyAutoHop then 
        client.groundFrames = 0
        self:SetDuckSpeeds(client, 0, 0)
    end

	-- Is Grounded?
    if onGround then 
        client.groundFrames = (client.groundFrames or 0) + 1 
        if client.groundFrames > groundtickstiming then 
            self:SetDuckSpeeds(client, DuckSpeedValue, UnDuckSpeedValue)
        else 
            self:SetDuckSpeeds(client, 0, 0)
        end
    elseif not wantsJump then 
        client.groundFrames = 0
        self:SetDuckSpeeds(client, 0, 0)
    end
end

------------------------------------------------------
--  Old Crouch boosting
------------------------------------------------------
function Movement:OldCrouchBoost(client, onGround)
	if onGround and not client.groundFrames then 
		client.groundFrames = 0
	elseif onGround and client.groundFrames then 
		client.groundFrames = client.groundFrames + 1
		if client.groundFrames > 12 then 
			self:SetDuckSpeeds(client, DuckSpeedValue, UnDuckSpeedValue)
		end
	elseif not onGround then 
		client.groundFrames = 0
		self:SetDuckSpeeds(client, 0, 0)
	end
end