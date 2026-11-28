#Requires AutoHotkey v2.0
#SingleInstance force

if !A_IsAdmin {
    try {
        Run("*RunAs " . A_ScriptFullPath)
    }
    ExitApp()
}

OnMessage(0x0201, (*) => PostMessage(0xA1, 2,,, "A"))

Target := 0
TargetProperty := "n-ahk-utils.win-transparency." A_ScriptHwnd
TransGui := 0
OnExit(RestoreOnExit)

MsgBox("1. Activate the target window.`n2. Press [Alt + T] to adjust.", "Window Transparency Tool", "Iconi")

!t:: {
    global Target, TargetProperty, TransGui
    Critical()

    hwnd := WinActive("A")
    if !hwnd || hwnd == A_ScriptHwnd
        return
    try {
        if (WinGetClass(hwnd) == "AutoHotkeyGUI")
            return
    } catch TargetError {
        return
    }

    if Target && hwnd == Target.Hwnd && IsTargetWindow(hwnd) {
        TransGui.Show()
        return
    }

    if (failure := RestoreTargetTransparency()) != "" {
        MsgBox(failure, "Window Transparency Tool", "Icon!")
        return
    }
    if TransGui {
        TransGui.Destroy()
        TransGui := 0
    }

    try {
        activeTitle := WinGetTitle(hwnd)
        originalOpacity := WinGetTransparent(hwnd)
        if (WinGetExStyle(hwnd) & 0x80000) {  ; WS_EX_LAYERED
            ; Accept constant alpha only, not color keys or per-pixel layering.
            flags := 0
            if !IsInteger(originalOpacity)
                || !DllCall("User32\GetLayeredWindowAttributes", "Ptr", hwnd, "Ptr", 0,
                    "Ptr", 0, "UInt*", &flags, "Int") || flags != 2 {  ; LWA_ALPHA
                MsgBox("This window uses unsupported layered transparency.", "Window Transparency Tool", "Icon!")
                return
            }
        }
        if !DllCall("User32\SetPropW", "Ptr", hwnd, "Str", TargetProperty, "Ptr", 1, "Int")
            throw OSError()
    } catch Error as err {
        MsgBox(Format("Could not track window 0x{:X}: {}", hwnd, err.Message), "Window Transparency Tool", "Icon!")
        return
    }

    selected := Target := {Hwnd: hwnd, OriginalOpacity: originalOpacity, Changed: false}
    TransGui := Gui("+AlwaysOnTop -MinimizeBox", "Opacity: " . SubStr(activeTitle, 1, 50))
    TransGui.SetFont("s11", "Segoe UI")
    TransGui.Add("Text",, "Left: 100% | Right: 4%")

    initial := IsInteger(originalOpacity) ? Max(10, originalOpacity) : 255
    mySlider := TransGui.Add("Slider", "Range10-255 w250", 265 - initial)
    mySlider.OnEvent("Change", (s, *) => UpdateOpacity(selected, 265 - s.Value))
    TransGui.OnEvent("Close", (*) => ExitApp())
    TransGui.Show()
}

IsTargetWindow(hwnd) {
    global TargetProperty
    return DllCall("User32\GetPropW", "Ptr", hwnd, "Str", TargetProperty, "Ptr") == 1
}

UpdateOpacity(selected, opacity) {
    global Target
    Critical()
    hwnd := selected.Hwnd
    if Target != selected || !IsTargetWindow(hwnd)
        return

    previouslyChanged := selected.Changed
    selected.Changed := true
    try {
        WinSetTransparent(opacity, hwnd)
    } catch Error as err {
        selected.Changed := previouslyChanged
        if !previouslyChanged && !IsInteger(selected.OriginalOpacity) && IsTargetWindow(hwnd) {
            try selected.Changed := (WinGetExStyle(hwnd) & 0x80000) != 0
        }
        if IsTargetWindow(hwnd)
            TrayTip(Format("Could not adjust window 0x{:X}: {}", hwnd, err.Message), "Window Transparency Tool")
    }
}

RestoreTargetTransparency() {
    global Target, TargetProperty
    if !Target
        return ""

    hwnd := Target.Hwnd
    if IsTargetWindow(hwnd) {
        if Target.Changed {
            try {
                original := Target.OriginalOpacity
                WinSetTransparent(IsInteger(original) ? original : "Off", hwnd)
            } catch Error as err {
                if IsTargetWindow(hwnd)
                    return Format("Could not restore window 0x{:X}: {}", hwnd, err.Message)
            }
        }
        DllCall("User32\RemovePropW", "Ptr", hwnd, "Str", TargetProperty, "Ptr")
    }
    Target := 0
    return ""
}

RestoreOnExit(exitReason, exitCode) {
    if (failure := RestoreTargetTransparency()) != ""
        OutputDebug("Window Transparency Tool (" exitReason "): " failure)
}
