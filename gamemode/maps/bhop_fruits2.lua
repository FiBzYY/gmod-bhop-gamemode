local MAP = {}
local sf, sl, tn = string.find, string.lower, tonumber

function MAP:InitPostEntity()
end

function MAP:EntityKeyValue(ent, key, value)
    if ent:GetClass() == "trigger_multiple" then 
		if key == "OnTrigger" then 
			local check = string.match(value, "!activator,AddOutput,basevelocity 0 0 ")
			if check then 
				local new = string.gsub(value, "%d+", function(d)
					d = tn(d)
					if d > 0 then 
						return tostring(d + 80)
					end
				end)
				return new
			end
		end
	end
end

return MAP

--[[
remove:
{
	"classname" "trigger_multiple"
	"hammerid 504409"
}

remove:
{
	"classname" "trigger_multiple"
	"hammerid 504487"
}

remove:
{
	"classname" "trigger_multiple"
	"hammerid 504505"
}

remove:
{
	"classname" "trigger_multiple"
	"hammerid 504523"
}

remove:
{
	"classname" "trigger_multiple"
	"hammerid 483201"
}

remove:
{
	"classname" "trigger_multiple"
	"hammerid 483287"
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "-7360 -4480 5520"
	}
	replace:
	{
		"origin" "-7360 -4480 5444"
	}
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "-8832 -4032.01 6224"
	}
	replace:
	{
		"origin" "-8832 -4032.01 6148"
	}
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "-9600 -5248.01 6928"
	}
	replace:
	{
		"origin" "-9600 -5248.01 6852"
	}
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "-10368 -4096.01 7632"
	}
	replace:
	{
		"origin" "-10368 -4096.01 7556"
	}
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "1280 5760 -11120"
	}
	replace:
	{
		"origin" "1280 5760 -11196"
	}
}

modify:
{
	match:
	{
		"classname" "trigger_multiple"
		"origin" "1280 6848 -6448"
	}
	replace:
	{
		"origin" "1280 6848 -6524"
	}
}

filter:
{
	"classname" "filter_activator_name"
}
--]]