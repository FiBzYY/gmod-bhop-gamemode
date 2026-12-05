--[[------------------------------------------------------------------------
	Bunny Hop 
		file by: fibzy

		file: modules/path/sh_path.lua
		desc: Bot path initialization
---------------------------------------------------------------------------]]

PATH = PATH or {}

PATH.clientenabled = PATH.clientenabled or {}
PATH.clientstyle = PATH.clientstyle or {}
PATH.clientmode = PATH.clientmode or {}
PATH.clientrecord = PATH.clientrecord or {}
PATH.clienttype = PATH.clienttype or {}
PATH.pathenabled = PATH.pathenabled or {}
PATH.markerenabled = PATH.markerenabled or {}
PATH.clientmarkersize = PATH.clientmarkersize or {}

PATH.enabled = false
PATH.record = true
PATH.style = 1
PATH.mode = 1

PATH.showPATH = true
PATH.showJumps = true
PATH.jumpsAhead = 5

PATH.showCrouching = true
PATH.showCrouchBoost = true
PATH.showJumpCancel = true

PATH.type = 1
PATH.size = 1
PATH.colour = 4

PATH.markersize = 6
PATH.markercolour = 7
PATH.drawtype = 1

PATH.DrawTypes = { "Box", "Circle" }
PATH.Types = { "Landings", "Full Trail" }

PATH.crouchColour = Color(128, 0, 128)
PATH.crouchBoostColour = Color(255, 0, 0)
PATH.jumpCancelColour = Color(255, 255, 0)

PATH.Colours = {
    [0] = {"Random", Color(0, 0, 0)},
    {"White", Color(255, 255, 255)},
    {"Black", Color(0, 0, 0)},
    {"Blue", Color(0, 0, 255)},
    {"Light Blue", Color(173, 216, 230)},
    {"Brown", Color(165, 42, 42)},
    {"Cyan", Color(0, 255, 255)},
    {"Green", Color(0, 255, 0)},
    {"Dark Green", Color(0, 100, 0)},
    {"Red", Color(255, 0, 0)},
    {"Orange", Color(255, 165, 0)},
    {"Yellow", Color(255, 255, 0)},
    {"Pink", Color(255, 192, 203)},
    {"Light Pink", Color(255, 182, 193)},
    {"Purple", Color(128, 0, 128)}
}

PATH.markerColours = {
    [0] = {"Random", Color(0, 0, 0)},
    {"White", Color(255, 255, 255)},
    {"Black", Color(0, 0, 0)},
    {"Blue", Color(0, 0, 255)},
    {"Light Blue", Color(173, 216, 230)},
    {"Brown", Color(165, 42, 42)},
    {"Cyan", Color(0, 255, 255)},
    {"Green", Color(0, 255, 0)},
    {"Dark Green", Color(0, 100, 0)},
    {"Red", Color(255, 0, 0)},
    {"Orange", Color(255, 165, 0)},
    {"Yellow", Color(255, 255, 0)},
    {"Pink", Color(255, 192, 203)},
    {"Light Pink", Color(255, 182, 193)},
    {"Purple", Color(128, 0, 128)}
}