local PANEL = {}

local function LoadCommand(cmd)
    return function()
        LocalPlayer():ConCommand("say !" .. cmd)
        UI:ToggleMainmenu()
    end
end

function PANEL:Start()
    self:SetTitle(L("menu_commands_title"))
    self:InitScrollPanel({L("menu_command"), L("menu_description")}, 2, {0, 1})

    local styles = {}
    for _, style in pairs(TIMER.StyleInfo) do
        for _, alias in ipairs(style.commands) do
            styles[alias] = style.displayName
        end
    end

    self:RequestData("commandslist", {}, function(index, data, allData)
        local key = "menu_command_" .. data.command
        local description = L(key)
        local style = styles[data.command]

        if style and data.description == "Switch to style " .. style then
            description = L("menu_command_style", nil, {style = style})
        elseif description == key then
            description = data.description
        end

        return {data.commands, description}
    end, true)

    self:SetOptionFunction(function(self, index, data)
        if data and data.command then
            LoadCommand(data.command)()
        end
    end)
end

vgui.Register("vgui.listcommands", PANEL, "vgui.scrollbase")