local styleID = 15

local styleInfo = {
	name = "backwards",
	shortName = "BW",
	displayName = "Backwards",
	description = "You can only strafe backwards.",
	commands = {"backwards", "bw"}
}

local function norm(angle)
	if angle > 180 then angle = angle - 360 elseif angle < -180 then angle = angle + 360 end

	return angle
end

function styleInfo.restrictInput(fmove, smove, buttons, yaw, velocity)
	if velocity:Length2DSqr() == 0 then return fmove, smove end

	local velocityAngle = velocity:Angle()[2]
	local difference = norm(yaw - (velocityAngle - 180))
	if difference >= 180 then difference = difference - 360 end

	if difference < -90 or difference > 90 then
		return 0, 0
	end

	return fmove, smove
end

return styleID, styleInfo