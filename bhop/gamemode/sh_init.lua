--[[-------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: sh_init.lua
		desc: load gamemode files in their listed order and realm. 
---------------------------------------------------------------------------]]

local include, AddCSLuaFile = include, AddCSLuaFile

local setting_debug_cvar = CreateClientConVar("bhop_debug", "1", true, false, "Shows gamemode debug prints.")
local setting_debug = GetConVar("bhop_debug")
local blue = Color(100, 180, 255)
local gamemodeDir = engine.ActiveGamemode() .. "/gamemode/"
local loaded = {}

GM.ModuleDir = gamemodeDir .. "modules/"

local function Loaded(file, realm, ...)
    if setting_debug:GetBool() then
        MsgC(blue, "Bunny Hop", color_white, " | Loaded " .. realm .. " module file " .. file .. "\n")
    end

    return ...
end

function includeCS(file)
    if SERVER then AddCSLuaFile(file) end
    return include(file)
end

LoadFile = {
    ["cl_"] = function(file)
        if SERVER then
            AddCSLuaFile(file)
        else
            return Loaded(file, "client", include(file))
        end
    end,
    ["sv_"] = function(file)
        if SERVER then
            return Loaded(file, "server", include(file))
        end
    end,
    ["sh_"] = function(file)
        return Loaded(file, "shared", includeCS(file))
    end
}

-- UI files use their own prefix; unprefixed files supply their realm explicitly.
LoadFile["ui_"] = LoadFile["cl_"]

local function Load(file, realm)
    local prefix = realm or string.sub(string.GetFileFromFilename(file), 1, 3)
    loaded[file] = true
    return LoadFile[prefix](gamemodeDir .. file)
end

-- Dependencies first, then the remaining files by name. Do not scan subfolders.
local function LoadFolder(directory, first)
    directory = directory .. "/"

    for _, name in ipairs(first or {}) do
        if not loaded[directory .. name] then Load(directory .. name) end
    end

    local files = file.Find(gamemodeDir .. directory .. "*.lua", "LUA", "nameasc")
    for _, name in ipairs(files or {}) do
        local prefix = string.sub(name, 1, 3)
        if LoadFile[prefix] and string.sub(name, 4) ~= "loader.lua" and not loaded[directory .. name] then
            Load(directory .. name)
        end
    end
end

function LoadModulesFromFolder(directory, first)
    LoadFolder("modules/" .. directory, first)
end

return Load, LoadFolder