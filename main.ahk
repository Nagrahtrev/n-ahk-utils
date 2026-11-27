; -------------------------------------------------------------------------------
;                           ==== SCRIPT SETTINGS ====
; -------------------------------------------------------------------------------

#Requires AutoHotkey v2.0
Persistent
SetWorkingDir A_ScriptDir
InstallKeybdHook
#UseHook
#SingleInstance force
#MaxThreadsPerHotkey 2
CoordMode "Mouse", "Window"

#Include config.ahk
#Include *i global-hotkeys.ahk
#Include *i wake-helper.ahk
#Include modules\ableton\ableton.ahk

if(A_IsCompiled) {
    A_TrayMenu.Insert("&Suspend Hotkeys", "List of Keys", keylist)
    A_TrayMenu.Insert("&Suspend Hotkeys", "Documentation", doc)
    A_TrayMenu.Insert("&Suspend Hotkeys")
} else {
    A_TrayMenu.Insert("&Window Spy", "List of Keys", keylist)
    A_TrayMenu.Insert("&Window Spy", "Documentation", doc)
    A_TrayMenu.Insert("&Window Spy")
}

if EnableAbleton
    InitAbleton()

keylist(*) {
    Run "https://www.autohotkey.com/docs/v2/KeyList.htm"
}

doc(*) {
    Run "https://www.autohotkey.com/docs/v2/"
}
