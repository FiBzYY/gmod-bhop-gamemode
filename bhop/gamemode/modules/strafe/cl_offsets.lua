--[[------------------------------------------------------------------------
	Bunny Hop 
        file by: fibzy, sourcespawn code by enimmy

		file: modules/strafe/sh_offsets.lua
		desc: offsets display ported from CS:S

		DOTO: Fix SSJ Display and console dump
---------------------------------------------------------------------------]]

lastOffset, repeatedOffsets, offsetHistory, currentFrame, offsetsMaxFrame = {}, {}, {}, {}, 15
lastMove, lastYaw, cmdNum, keyTick, turnTick, turnDir, strafeCount, sawPress, sawTurn, noPressCache, overlapCache = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}

-----------------------------
-- Offset Process
-----------------------------
function Offset_Process(client, offset, overlap, nopress)
	lastOffset[client] = lastOffset[client] or 0
	repeatedOffsets[client] = repeatedOffsets[client] or 0
	offsetHistory[client] = offsetHistory[client] or {}
	currentFrame[client] = currentFrame[client] or 0

	if lastOffset[client] == offset then 
		repeatedOffsets[client] = repeatedOffsets[client] + 1
	else
		repeatedOffsets[client] = 0
	end

	offsetHistory[client][currentFrame[client]] = offset
	currentFrame[client] = currentFrame[client] + 1

	if currentFrame[client] >= offsetsMaxFrame then currentFrame[client] = 0 end

	client.offset = offset
	client.offsetRepeats = repeatedOffsets[client]
	client.offsetOverlap = overlap
	client.offsetNoPress = nopress
	client.offsetExpire = CurTime() + 0.5

	lastOffset[client] = offset
end

-----------------------------
-- Track Offsets
-----------------------------
function Track:Offsets(client, cmd, data)
	if cmd:TickCount() == 0 then return end 
	if not IsValid(client) or not client:Alive() then return end
	if client:IsOnGround() then return end

	-- SetupMove replays commands during prediction; count each HUD sample once.
	if data then
		local command = cmd:CommandNumber()
		if command == 0 or command <= (client.offsetcommand or 0) then return end
		client.offsetcommand = command
	end

	local vel = data and data:GetSideSpeed() or cmd:GetSideMove()
	local fwd = data and data:GetForwardSpeed() or cmd:GetForwardMove()
	local yaw = data and data:GetMoveAngles()[2] or cmd:GetViewAngles()[2]
	local buttons = data and data:GetButtons() or cmd:GetButtons()
	local overlap = bit.band(buttons, IN_MOVELEFT + IN_MOVERIGHT) == IN_MOVELEFT + IN_MOVERIGHT
		or bit.band(buttons, IN_FORWARD + IN_BACK) == IN_FORWARD + IN_BACK

	lastMove[client] = lastMove[client] or { 0, 0 }
	lastYaw[client] = lastYaw[client] or yaw
	cmdNum[client] = (cmdNum[client] or 0) + 1
	keyTick[client] = keyTick[client] or 0
	turnTick[client] = turnTick[client] or 0
	turnDir[client] = turnDir[client] or 0
	strafeCount[client] = strafeCount[client] or 0
	sawPress[client] = sawPress[client] or false
	sawTurn[client] = sawTurn[client] or false

	if vel * lastMove[client][1] < 0 or fwd * lastMove[client][2] < 0 then 
		keyTick[client] = cmdNum[client]
		strafeCount[client] = strafeCount[client] + 1
		sawPress[client] = true
	end

	local yawDiff = (yaw - lastYaw[client]) % 360
	if yawDiff > 180 then yawDiff = yawDiff - 360 end

	if yawDiff > 0 then
		if turnDir[client] == 1 and cmdNum[client] > 1 then 
			turnTick[client] = cmdNum[client]
			sawTurn[client] = true
		end
		turnDir[client] = 0
	elseif yawDiff < 0 then
		if turnDir[client] == 0 and cmdNum[client] > 1 then 
			turnTick[client] = cmdNum[client]
			sawTurn[client] = true
		end
		turnDir[client] = 1
	end

	if cmdNum[client] - keyTick[client] >= 20 then 
		sawPress[client] = false
	end
	if cmdNum[client] - turnTick[client] >= 20 then 
		sawTurn[client] = false
	end

	overlapCache[client] = overlapCache[client] or false
	noPressCache[client] = noPressCache[client] or false

	if overlap then
		overlapCache[client] = true
	end

	if vel == 0 and fwd == 0 and not overlap then
		noPressCache[client] = true
	end

	if sawPress[client] and sawTurn[client] then 
		local offset = keyTick[client] - turnTick[client]
		Offset_Process(client, offset, overlapCache[client], noPressCache[client])

		overlapCache[client] = false
		noPressCache[client] = false
		sawPress[client] = false
		sawTurn[client] = false
	end

	lastMove[client][1] = vel ~= 0 and vel or lastMove[client][1]
	lastMove[client][2] = fwd ~= 0 and fwd or lastMove[client][2]
	lastYaw[client] = yaw
end