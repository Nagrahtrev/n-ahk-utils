#SuspendExempt
#MaxThreadsPerHotkey 1
RShift & F9:: {
    try {
        Run "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\AutoHotkey Window Spy.lnk"
    } finally {
        KeyWait "F9"
    }
}

RShift & F10:: {
    Pause(-1)
    KeyWait("F10")
}

RShift & F11:: {
    KeyWait "F11"
    Reload
}

RShift & F12:: {
    ResetCapsLayerState()
    Suspend
    KeyWait "F12"
}
#SuspendExempt False

SetNumLockState "AlwaysOn"

^#!+NumpadSub:: {
    ResetCapsLayerState()
    Send "{LCtrl Up}{RCtrl Up}{LAlt Up}{RAlt Up}{LShift Up}{RShift Up}{LWin Up}{RWin Up}{CapsLock Up}"
    SoundBeep(1000, 150)
    SoundBeep(2000, 300)
    Msgbox "Modifier keys have been reset!"
    KeyWait "NumpadSub"
}
#MaxThreadsPerHotkey 2

; -------------------------------------------------------------------------------
;                        ==== CAPSLOCK AS MODIFIER ====
; -------------------------------------------------------------------------------

global EnableCapsToggle := true

capsDown := false
capsLayerUsed := false
OnExit(ResetCapsLayerState)

if (!EnableCapsToggle) {
    SetCapsLockState "AlwaysOff"
}

*CapsLock:: {
    global capsDown
    if !capsDown {
        capsDown := true
    }
}

*CapsLock Up:: {
    global capsDown, capsLayerUsed
    static lastTapRelease := 0

    capsDown := false
    validTap := EnableCapsToggle && !capsLayerUsed && A_PriorKey = "CapsLock"
    capsLayerUsed := false
    if !validTap {
        lastTapRelease := 0
        return
    }

    releasedAt := A_TickCount
    if (lastTapRelease && releasedAt - lastTapRelease < 250) {
        lastTapRelease := 0
        SetCapsLockState !GetKeyState("CapsLock", "T")
        SoundBeep(1500, 200)
        Sleep -1
        ShowCapsLockTooltip()
    } else {
        lastTapRelease := releasedAt
    }
}

#HotIf capsDown

Up:: {
    global capsLayerUsed := true
    Send "{Volume_Up}"
}

Down:: {
    global capsLayerUsed := true
    Send "{Volume_Down}"
}

#MaxThreadsPerHotkey 1
d:: {
    global capsLayerUsed := true
    Send "#d"
    KeyWait "d"
}

s:: {    ;; PixPin, take screenshots
    global capsLayerUsed := true
    Send "{F23}"
    KeyWait "s"
}

t:: {    ;; PowerToys, always on top
    global capsLayerUsed := true
    Send "^#t"
    KeyWait "t"
}

p:: {    ;; Keepass, auto-type
    global capsLayerUsed := true
    Send "^+{F9}"
    KeyWait "p"
}

[:: {    ;; Keepass, auto-type password
    global capsLayerUsed := true
    Send "^+{F10}"
    KeyWait "["
}

k:: {
    global capsLayerUsed := true
    try {
        Run "C:\Program Files\KeePass\KeePass.exe"
    } finally {
        KeyWait "k"
    }
}

b:: {
    global capsLayerUsed := true
    try {
        Run "powercfg.cpl"
    } finally {
        KeyWait "b"
    }
}

n:: {
    global capsLayerUsed := true
    try {
        Run "C:\Program Files\Notepad3\Notepad3.exe"
    } finally {
        KeyWait "n"
    }
}

Left:: {
    global capsLayerUsed := true
    Send "{Media_Prev}"
    KeyWait "Left"
}

Right:: {
    global capsLayerUsed := true
    Send "{Media_Next}"
    KeyWait "Right"
}

Space:: {
    global capsLayerUsed := true
    Send "{Media_Play_Pause}"
    KeyWait "Space"
}

Home:: {
    global capsLayerUsed := true
    try {
        Run "G:\000_Gadgets\MultiMonitorTool\Toggle-Primary-Monitor.bat"
    } finally {
        KeyWait "Home"
    }
}

End:: {
    global capsLayerUsed := true
    try {
        Run "G:\000_Gadgets\MultiMonitorTool\Toggle-Secondary-Monitor.bat"
    } finally {
        KeyWait "End"
    }
}

q:: {    ;; Sonarworks
    global capsLayerUsed := true
    try {
        soundIDWin := "SoundID Reference ahk_exe SoundID Reference.exe"
        hwnd := RunOrActivate("C:\Program Files\Sonarworks\SoundID Reference\Systemwide\SoundID Reference.exe", soundIDWin)
        if !hwnd
            return

        Sleep 300
        if !WinActive(hwnd)
            return

        Send "{Space}"
        Sleep 200
        WinHide(hwnd)
    } catch TargetError {
        return
    } finally {
        KeyWait "q"
    }
}

e:: {
    global capsLayerUsed := true
    RunOrActivate("C:\Program Files\OneCommander\OneCommander.exe", "ahk_exe OneCommander.exe")
    KeyWait "e"
}

c:: {
    global capsLayerUsed := true
    RunOrActivate("C:\Program Files\Google\Chrome\Application\chrome.exe", "ahk_exe chrome.exe")
    KeyWait "c"
}

f:: {
    global capsLayerUsed := true
    RunOrActivate("C:\Program Files\Everything\Everything.exe", "ahk_exe Everything.exe")
    KeyWait "f"
}

w:: {
    global capsLayerUsed := true
    try {
        targetHwnd := WinExist("A")
        if !targetHwnd {
            return
        }

        winClass := WinGetClass(targetHwnd)
        if (winClass = "WorkerW" || winClass = "Shell_TrayWnd" || winClass = "Progman") {
            return
        }

        previousCritical := Critical("On")
        previousMouseMode := A_CoordModeMouse
        previousWinDelay := A_WinDelay
        previousDpi := 0
        try {
            previousDpi := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
            if !previousDpi
                throw OSError()

            CoordMode("Mouse", "Screen")
            SetWinDelay(-1)
            MouseGetPos(&mouseX, &mouseY)

            monitorCount := MonitorGetCount()
            targetMonitor := MonitorGetPrimary()

            Loop monitorCount {
                MonitorGet(A_Index, &Left, &Top, &Right, &Bottom)
                if (mouseX >= Left && mouseX < Right && mouseY >= Top && mouseY < Bottom) {
                    targetMonitor := A_Index
                    break
                }
            }

            MonitorGetWorkArea(targetMonitor, &WL, &WT, &WR, &WB)
            workW := WR - WL
            workH := WB - WT

            centerPoint := ((WT + workH // 2) << 32) | ((WL + workW // 2) & 0xFFFFFFFF)
            targetDisplay := DllCall("User32\MonitorFromPoint", "Int64", centerPoint, "UInt", 1, "Ptr")
            wasMaximized := WinGetMinMax(targetHwnd) = 1
            if wasMaximized
                WinRestore(targetHwnd)

            try {
                windowDisplay := DllCall("User32\MonitorFromWindow", "Ptr", targetHwnd, "UInt", 2, "Ptr")
                if (windowDisplay != targetDisplay)
                    WinMove(WL, WT,,, targetHwnd)

                WinGetPos(,, &winW, &winH, targetHwnd)
                if (winW > workW || winH > workH) {
                    WinMove(WL, WT, Min(winW, workW), Min(winH, workH), targetHwnd)
                    WinGetPos(,, &winW, &winH, targetHwnd)
                }

                newX := WL + Max(0, (workW - winW) // 2)
                newY := WT + Max(0, (workH - winH) // 2)
                WinMove(newX, newY,,, targetHwnd)
            } finally {
                if wasMaximized && WinExist(targetHwnd)
                    WinMaximize(targetHwnd)
            }
        } finally {
            if previousDpi
                DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", previousDpi, "Ptr")
            CoordMode("Mouse", previousMouseMode)
            SetWinDelay(previousWinDelay)
            Critical(previousCritical)
        }
    } finally {
        KeyWait "w"
    }
}

#MaxThreadsPerHotkey 2
#HotIf

; -------------------------------------------------------------------------------
;                               ==== FUNCTIONS ====
; -------------------------------------------------------------------------------

ResetCapsLayerState(*) {
    global capsDown, capsLayerUsed
    capsDown := false
    capsLayerUsed := false
}

ShowCapsLockTooltip() {
    stateText := GetKeyState("CapsLock", "T") ? "ON" : "OFF"
    ToolTip("CapsLock: " stateText, , , 2)
    SetTimer(HideCapsLockTooltip, -1500)
}

HideCapsLockTooltip() {
    ToolTip(, , , 2)
}

RunOrActivate(Target, WinTitle) {
    try {
        hwnd := WinExist(WinTitle)
        if !hwnd {
            Run(Target)
            hwnd := WinWait(WinTitle, , 3)
            if !hwnd
                return 0
        }

        WinActivate(hwnd)
        return WinWaitActive(hwnd, , 1)
    } catch {
        return 0
    }
}

PasteText(text) {
    prevCritical := Critical("On")
    savedClip := ""
    clipModified := false
    expectedSeq := 0

    try {
        savedClip := ClipboardAll()
        A_Clipboard := ""
        clipModified := true
        expectedSeq := DllCall("User32\GetClipboardSequenceNumber", "UInt")

        A_Clipboard := text
        expectedSeq := DllCall("User32\GetClipboardSequenceNumber", "UInt")

        if !ClipWait(1)
            return

        if (DllCall("User32\GetClipboardSequenceNumber", "UInt") != expectedSeq)
            return

        SendEvent "^v"
        Sleep 500
    } finally {
        try {
            if (clipModified && DllCall("User32\GetClipboardSequenceNumber", "UInt") = expectedSeq)
                A_Clipboard := savedClip
        } finally {
            savedClip := ""
            Critical(prevCritical)
        }
    }
}

; -------------------------------------------------------------------------------
;                             ==== HOTSTRINGS ====
; -------------------------------------------------------------------------------

#Hotstring EndChars `s
#Include *i hotstrings.ahk

::\d::
{
    PasteText(FormatTime(,"yyMMdd") "_")
}
