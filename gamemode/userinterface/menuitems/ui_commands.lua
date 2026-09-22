local PANEL = {}

local function LoadCommand(cmd)
    return function()
        LocalPlayer():ConCommand("say !" .. cmd)
        UI:ToggleMainmenu()
    end
end

function PANEL:Start()
    self:SetTitle("Showing all commands")
    self:InitScrollPanel({"Command", "Description"}, 2, {0, 1})

    self:RequestData("commandslist", {}, function(index, data, allData)
        return {data.commands, data.description}
    end, true)

    self:SetOptionFunction(function(self, index, data)
        if data and data.command then
            LoadCommand(data.command)()
        end
    end)
end

vgui.Register("vgui.listcommands", PANEL, "vgui.scrollbase")