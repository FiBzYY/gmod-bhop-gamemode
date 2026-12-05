--[[------------------------------------------------------------------------
	Bunny Hop
		file by: JetBooms ZS edited by fibzy
		
		file: modules/misc/cl_efficiencies.lua
		desc: Removes useless hooks and postprocess effects for FPS.
---------------------------------------------------------------------------]]

-- Cache
local REMOVE, ADD, pairs = hook.Remove, hook.Add, pairs

local junkHooks = {
	Think = {"DOFThink", "DragNDropThink", "RealFrameTime", "NotificationThink"},
	RenderScreenspaceEffects = {"RenderToyTown", "RenderTexturize", "RenderSunbeams", "RenderSobel", "RenderMotionBlur", "RenderMaterialOverlay", "RenderBokeh", "RenderSharpen", "RenderBloom", "RenderColorModify"},

	DrawOverlay = {"DrawNumberScratch", "DragNDropPaint"},
	RenderScene = {"RenderStereoscopy","RenderSuperDoF"},

	PostDrawEffects = {"RenderWidgets", "RenderHalos"},
	PreDrawEffects = {"PropertiesUpdateEyePos"},

	PostRender = {"RenderFrameBlend"},
	PreRender = {"PreRenderFrameBlend"},
	NeedsDepthPass = {"NeedsDepthPass_Bokeh"},

	PlayerTick = {"TickWidgets"},

	GUIMousePressed = {"SuperDOFMouseDown"},
	GUIMouseReleased = {"SuperDOFMouseUp"},

	PreventScreenClicks = {"SuperDOFPreventClicks"},
	AddToolMenuCategories = {"CreateUtilitiesCategories"},
	PostReloadToolsMenu = {"BuildCleanupUI","BuildUndoUI"}
}

function Core.RemoveUselessHooks()
	for event, names in pairs(junkHooks) do 
		for i = 1, #names do 
			REMOVE(event, names[i])
		end
	end
end