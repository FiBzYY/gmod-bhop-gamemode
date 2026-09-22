local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:EntityKeyValue(ent, key, value)
    if key == "noise1" and value == "FuncTrackChange.Blocking" then 
        return "None (Silent)"
    end
end

return MAP