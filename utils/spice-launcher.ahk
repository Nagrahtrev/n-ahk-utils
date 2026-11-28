#Requires AutoHotkey v2.0
#SingleInstance Ignore

iidx := {Name: "IIDX", Dir: "F:\KONAMI\IIDX\contents", Rate: 44100,
    Window: "ahk_class beatmania IIDX 32 Pinky Crush main"}
sdvx := {Name: "SDVX", Dir: "F:\KONAMI\SDVX\contents", Rate: 48000,
    Window: "ahk_class SOUND VOLTEX EXCEED GEAR - Main Screen"}
audioDevice := "Analog Out 1/2"
gameBuffer := 16
cplPath := "C:\Program Files\Black Lion Audio\USB Audio Device Driver\x64\BlackLionUsbAudioCpl.exe"

; 改用猫网了
; IIDX: F:\KONAMI\IIDX\asphyxia-core\asphyxia-core-x64.exe
; SDVX: F:\KONAMI\SDVX\asphyxia-core\asphyxia-core-x64.exe
; GroupAdd "console", "ahk_exe asphyxia-core-x64.exe"
; Run(asphyxiaPath)

GroupAdd "console", "ahk_exe WindowsTerminal.exe"
GroupAdd "console", "ahk_class ConsoleWindowClass"

ShowGameSelector(iidx, sdvx)

ShowGameSelector(iidx, sdvx) {
    selector := Gui(, "Spice Launcher")
    selector.AddText("Center w170", "Select Game")
    selector.AddButton("xm w80", "IIDX").OnEvent("Click", StartGame.Bind(iidx, selector))
    selector.AddButton("x+10 yp w80", "SDVX").OnEvent("Click", StartGame.Bind(sdvx, selector))
    selector.OnEvent("Escape", (*) => ExitApp())
    selector.OnEvent("Close", (*) => ExitApp())
    selector.Show("AutoSize Center")
}

StartGame(game, selector, *) {
    static started := false
    if started
        return
    started := true
    selector.Destroy()
    try LaunchGame(game)
    catch Error as err
        MsgBox("启动器意外停止，请检查当前音频设置:`n" err.Message,
            "Spice Launcher", "Iconx")
    ExitApp()
}

LaunchGame(game) {
    global iidx, sdvx, audioDevice, gameBuffer
    if ProcessExist("spice64.exe") || WinExist(iidx.Window) || WinExist(sdvx.Window) {
        MsgBox("Spice 或游戏窗口已在运行。", "Spice Launcher", "Icon!")
        return
    }

    original := 0
    audioAttempted := false
    try {
        consoleId := GetDefaultPlaybackId()
        gameDevice := FindPlaybackDevice(audioDevice)
        savedDevice := consoleId = gameDevice.Id ? gameDevice : FindPlaybackDevice(consoleId, true)
        panel := OpenDriverPanel()
        try {
            original := {Device: savedDevice, Rate: ReadDriverValue(panel, 2), Buffer: ReadDriverValue(panel, 3)}
            audioAttempted := true
            SetDefaultPlayback(gameDevice)
            SetDriverState(panel, {Rate: game.Rate, Buffer: gameBuffer})
        } finally {
            WinClose(panel)
        }
        HideSoundID()

        if game.Name = "IIDX" && !ProcessExist("Magpie.exe") {
            Run("C:\Program Files\Magpie\Magpie.exe")
            if magpie := WinWait("ahk_exe Magpie.exe", , 5)
                WinClose(magpie)
        }
    } catch Error as err {
        if audioAttempted
            RestoreAudio(original)
        MsgBox("游戏启动准备失败：`n" err.Message, "Spice Launcher", "Iconx")
        return
    }

    try Run(game.Dir "\spice64.exe", game.Dir, , &spicePid)
    catch Error as err {
        HandleStartFailure(original, "无法启动 Spice：`n" err.Message)
        return
    }

    loop {
        result := WaitForGameWindow(game.Window, spicePid)
        if IsObject(result)
            break
        if result = -1 {
            HandleStartFailure(original, "游戏窗口出现前 Spice 已退出。")
            return
        }
        if MsgBox("等待 30 秒后游戏窗口仍未出现，是否继续等待？", "Spice Launcher", "YesNo Default1 Icon?") = "No" {
            return
        }
    }

    window := result.Hwnd
    windowPid := result.Pid
    postStartError := ""
    try {
        if WinWait("ahk_group console", , 10) {
            for terminal in WinGetList("ahk_group console")
                try WinMinimize(terminal)
        }
        Sleep 2000
        if game.Name = "SDVX" {
            SetSdvxEnglishLayout(game.Window, window, windowPid)
        } else if WinExist(window) {
            WinActivate(window)
            if WinWaitActive(window, , 10)
                SendEvent("!{F11}")
        }
    } catch Error as err {
        postStartError := err.Message
    }

    ProcessWaitClose(windowPid)
    if windowPid != spicePid
        ProcessWaitClose(spicePid)
    while remainingPid := ProcessExist("spice64.exe")
        ProcessWaitClose(remainingPid)
    RestoreAudio(original)
    if postStartError != ""
        MsgBox("游戏窗口设置未完成：`n" postStartError, "Spice Launcher", "Icon!")
}

SetSdvxEnglishLayout(mainCriteria, initialHwnd, windowPid) {
    mainCriteria .= " ahk_pid " windowPid
    GroupAdd "sdvxImeWindows", mainCriteria
    GroupAdd "sdvxImeWindows", "ahk_class SOUND VOLTEX EXCEED GEAR - Sub Screen ahk_pid " windowPid
    activeCriteria := "ahk_group sdvxImeWindows"

    activeHwnd := WinActive(activeCriteria)
    if !activeHwnd {
        if currentHwnd := WinExist(activeCriteria) {
            try WinActivate(currentHwnd)
            catch TargetError {
                ;;;;;;
            }
        }
        activeHwnd := WinWaitActive(activeCriteria, , 10)
    }

    if activeHwnd && WinActive(activeHwnd) {
        PostMessage(0x50, 0, 0x4090409, , activeHwnd)
        return
    }

    foreground := WinActive("A")
    currentHwnd := WinExist(mainCriteria)
    title := winClass := processName := pid := "<unavailable>"
    if foreground {
        try title := WinGetTitle(foreground)
        try winClass := WinGetClass(foreground)
        try processName := WinGetProcessName(foreground)
        try pid := WinGetPID(foreground)
    }
    throw Error(Format("游戏窗口未能成为或保持前台窗口，未发送键盘布局切换请求。"
        . "`nInitial SDVX HWND: 0x{:X}`nCurrent matching HWND: 0x{:X}`nForeground HWND: 0x{:X}"
        . "`nForeground title: {}`nForeground class: {}`nForeground process: {}`nForeground PID: {}",
        initialHwnd, currentHwnd, foreground, title, winClass, processName, pid))
}

WaitForGameWindow(windowCriteria, spicePid) {
    deadline := A_TickCount + 30000
    loop {
        if hwnd := WinExist(windowCriteria) {
            try return {Hwnd: hwnd, Pid: WinGetPID(hwnd)}
        }
        if !ProcessExist(spicePid) && !ProcessExist("spice64.exe")
            return -1
        remaining := deadline - A_TickCount
        if remaining <= 0
            return 0
        Sleep Min(remaining, 100)
    }
}

HandleStartFailure(original, message) {
    if MsgBox(message "`n`n是否恢复启动前的音频设置？",
        "Spice Launcher", "YesNo Default2 Icon!") = "Yes"
        RestoreAudio(original)
}

HideSoundID() {
    if hwnd := WinWait("ahk_exe SoundID Reference.exe", , 5) {
        try WinHide(hwnd)
    }
}

OpenDriverPanel() {
    global cplPath
    try {
        Run(cplPath)
        if panel := WinWait("ahk_exe BlackLionUsbAudioCpl.exe", , 5) {
            WinActivate(panel)
            Sleep 100
            return panel
        }
        throw Error("窗口在 5 秒内未出现。")
    } catch Error as err {
        throw Error("Black Lion Audio control panel: " err.Message)
    }
}

DriverCombo(panel, tab) {
    tabControl := "SysTabControl321"
    if ControlGetIndex(tabControl, panel) != tab
        ControlChooseIndex(tab, tabControl, panel)
    if ControlGetIndex(tabControl, panel) != tab
        throw Error("无法选择驱动程序选项卡 " tab ".")
    combo := ControlGetHwnd("ComboBox1", panel)
    if !ControlGetVisible(combo)
        throw Error("驱动程序选项卡 " tab " 上的 ComboBox1 不可见。")
    return combo
}

DriverValue(label, tab) {
    if !RegExMatch(Trim(label), "i)^(\d+(?:[.,]\d+)?)\s*(kHz|Hz|samples?)?$", &parts)
        return 0
    value := Number(StrReplace(parts[1], ",", "."))
    unit := StrLower(parts[2])
    if tab = 2 {
        if unit = "khz"
            value *= 1000
        else if unit != "hz" && unit != ""
            return 0
        if value < 1000
            return 0
    } else if unit != "" && unit != "sample" && unit != "samples"
        return 0
    return value > 0 && value = Round(value) ? Round(value) : 0
}

ReadDriverValue(panel, tab) {
    field := tab = 2 ? "Sample rate" : "Buffer size"
    try {
        choice := ControlGetChoice(DriverCombo(panel, tab))
        if value := DriverValue(choice, tab)
            return value
        throw Error("无法识别选中项 [" choice "].")
    } catch Error as err {
        throw Error(field ": " err.Message)
    }
}

SetDriverValue(panel, tab, wanted) {
    combo := DriverCombo(panel, tab)
    if DriverValue(ControlGetChoice(combo), tab) = wanted
        return
    index := 0
    options := ""
    for n, label in ControlGetItems(combo) {
        options .= " [" label "]"
        if DriverValue(label, tab) = wanted {
            if index
                throw Error("多个选项匹配 " wanted ".")
            index := n
        }
    }
    if !index
        throw Error("没有选项匹配 " wanted "。可用选项：" options)
    ControlChooseIndex(index, combo)
    Sleep (tab = 2 ? 200 : 500)
}

SetDriverState(panel, state, faults := 0) {
    fields := [{Tab: 2, Name: "Sample rate", Value: state.Rate, Unit: "Hz"},
               {Tab: 3, Name: "Buffer size", Value: state.Buffer, Unit: "samples"}]
    for field in fields {
        try SetDriverValue(panel, field.Tab, field.Value)
        catch Error as err {
            message := field.Name " (" field.Value " " field.Unit "): " err.Message
            if !faults
                throw Error(message)
            faults.Push(message)
        }
    }
    for field in fields {
        try {
            actual := ReadDriverValue(panel, field.Tab)
            if actual != field.Value
                throw Error(field.Name ": expected " field.Value " " field.Unit ", read " actual ".")
        } catch Error as err {
            if !faults
                throw err
            faults.Push(err.Message)
        }
    }
}

RestoreAudio(original) {
    faults := []
    try {
        panel := OpenDriverPanel()
        try SetDriverState(panel, original, faults)
        finally WinClose(panel)
    } catch Error as err {
        faults.Push("Driver (" original.Rate " Hz / " original.Buffer " samples): " err.Message)
    }
    try SetDefaultPlayback(original.Device, 5000)
    catch Error as err
        faults.Push("Default playback (" original.Device.Name "): " err.Message)
    try HideSoundID()
    catch Error as err
        faults.Push("SoundID window: " err.Message)
    if faults.Length {
        message := "音频状态未能完全恢复：`n"
        for fault in faults
            message .= "`n" fault
        MsgBox(message, "Spice Launcher", "Icon!")
    }
}

GetAudioEnumerator() {
    static enumerator := ComObject("{BCDE0395-E52F-467C-8E3D-C4579291692E}",
        "{A95664D2-9614-4F35-A746-DE8DB63617E6}")
    return enumerator
}

GetDefaultPlaybackId(allowMissing := false) {
    device := ComValue(13, 0)

    try ComCall(4, GetAudioEnumerator(), "Int", 0, "Int", 0, "Ptr*", device)
    catch Error as err {
        if allowMissing && err is OSError && (err.Number & 0xFFFFFFFF) = 0x80070490
            return ""
        throw Error("无法读取 Console 默认播放端点：" err.Message)
    }
    return ReadEndpointId(device)
}

ReadEndpointId(device) {
    id := 0
    ComCall(5, device, "Ptr*", &id)
    try return StrGet(id, "UTF-16")
    finally DllCall("ole32\CoTaskMemFree", "Ptr", id)
}

ReadEndpointProperty(store, formatId, propertyId) {
    key := Buffer(20)
    value := Buffer(24, 0)
    DllCall("ole32\CLSIDFromString", "WStr", formatId, "Ptr", key, "HRESULT")
    NumPut("UInt", propertyId, key, 16)
    try {
        ComCall(5, store, "Ptr", key, "Ptr", value)
        return NumGet(value, "UShort") = 31 ? StrGet(NumGet(value, 8, "Ptr"), "UTF-16") : ""
    } finally {
        DllCall("ole32\PropVariantClear", "Ptr", value)
    }
}

FindPlaybackDevice(match, byId := false, allowMissing := false) {
    devices := ComValue(13, 0)
    ComCall(3, GetAudioEnumerator(), "Int", 2, "UInt", 1, "Ptr*", devices)
    count := 0
    ComCall(3, devices, "UInt*", &count)
    entries := []
    found := 0
    loop count {
        device := ComValue(13, 0)
        ComCall(4, devices, "UInt", A_Index - 1, "Ptr*", device)
        store := ComValue(13, 0)
        ComCall(4, device, "UInt", 0, "Ptr*", store)
        fullName := ReadEndpointProperty(store, "{A45C254E-DF1C-4EFD-8020-67D146A850E0}", 14)
        interfaceName := ReadEndpointProperty(store, "{026E516E-B814-414B-83CD-856D6FEF4822}", 2)
        name := fullName
        if interfaceName != "" {
            suffix := " (" interfaceName ")"
            if SubStr(fullName, -StrLen(suffix)) = suffix
                name := SubStr(fullName, 1, StrLen(fullName) - StrLen(suffix))
        }
        id := ReadEndpointId(device)
        entry := {Id: id, Name: name, FullName: fullName}
        entries.Push(entry)
        if (byId ? id = match : name = match || fullName = match) {
            endpoint := ComObjQuery(device, "{1BE09788-6894-4089-8586-9A2A6C265AC5}")
            flow := -1
            ComCall(3, endpoint, "Int*", &flow)
            if flow = 0 {
                if found
                    throw Error("播放端点名称不唯一：" match)
                found := entry
            }
        }
    }
    if !found {
        if allowMissing
            return 0
        throw Error("无法识别活动的播放端点：" match)
    }
    if found.Name = "" || InStr(found.Name, '"')
        throw Error("不支持的播放端点名称：" found.FullName)
    for entry in entries {
        if entry.Id != found.Id && (entry.Name = found.Name || entry.FullName = found.Name)
            throw Error("NirCmd 的端点名称不唯一：" found.Name)
    }
    return found
}

SetDefaultPlayback(device, waitMs := 0) {
    deadline := A_TickCount + waitMs
    loop {
        if GetDefaultPlaybackId(waitMs > 0) = device.Id
            return
        selected := FindPlaybackDevice(device.Id, true, waitMs > 0)
        if selected
            break
        remaining := deadline - A_TickCount
        if remaining <= 0
            throw Error("无法识别活动的播放端点：" device.Id "（已等待最多 5 秒）。")
        Sleep Min(remaining, 200)
    }
    exitCode := RunWait('"C:\Windows\nircmd.exe" setdefaultsounddevice "' selected.Name '" 0', , "Hide")
    if exitCode != 0
        throw Error("选择 " selected.Name " 时，NirCmd 退出码为 " exitCode "。")
    if GetDefaultPlaybackId() != device.Id
        throw Error("Console 默认播放设备未切换为 " selected.Name ".")
}
