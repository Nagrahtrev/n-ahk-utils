RegisterAbletonHotkeys() {
    SafeRegister(keyVar, funcObj) {
        if (keyVar != "") {
            Hotkey keyVar, funcObj
        }
    }

    HotIf(IsAbletonActive)
    try {
        SafeRegister(ShowPluginPopupMenu, AbletonShowPluginPopupMenu)
        SafeRegister(CloseVstWindow, AbletonCloseVstWindow)
        SafeRegister(ClearAutomation, AbletonClearAutomation)
        SafeRegister(SelectAllNExport, AbletonSelectAllNExport)
        SafeRegister(CollectAllNSave, AbletonCollectAllNSave)
        SafeRegister(DuplicateTo8, AbletonDuplicateTo8)
        SafeRegister(SearchVst, AbletonSearchVst)
        SafeRegister(Deactivate, AbletonDeactivate)
        SafeRegister(NonLoopedMidiClip, AbletonNonLoopedMidiClip)
        SafeRegister(CreateXFade, AbletonCreateXFade)
        SafeRegister(NewLaneAutomation, AbletonNewLaneAutomation)
        SafeRegister(AssignTrackColor, AbletonAssignTrackColor)
        SafeRegister(OpenPreferences, AbletonOpenPreferences)
        SafeRegister(LocateSidebarLabel, AbletonLocateSidebarLabel)
        SafeRegister(MidiNoteUp, AbletonMidiNoteUp)
        SafeRegister(MidiNoteDn, AbletonMidiNoteDn)
        SafeRegister(MidiOctaveUp, AbletonMidiOctaveUp)
        SafeRegister(MidiOctaveDn, AbletonMidiOctaveDn)
        SafeRegister(LoopSwitch, AbletonLoopSwitch)
        SafeRegister(RandomNameSampleExporterShortcut, AbletonRandomNameSampleExporterShortcut)
    } finally {
        HotIf()
    }
}
