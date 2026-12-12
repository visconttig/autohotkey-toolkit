; Neru v1.64.0 | AutoHotkey v1.1 Unicode | standalone companion
; No PowerShell, no additional libraries, no keyboard hotkeys.
#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#Persistent
SetBatchLines, -1
DetectHiddenWindows, On
CoordMode, Mouse, Screen

; =========================== SETTINGS ======================================
EnvGet, LocalData, LOCALAPPDATA
NeruExe := LocalData "\Programs\neru\neru.exe"
; Override the path above if you installed Neru elsewhere.
if !FileExist(NeruExe)
{
    ; PATH fallback also works for custom installations.
    VarSetCapacity(exeBuffer, 32768 * 2, 0)
    n := DllCall("SearchPathW", "Ptr", 0, "WStr", "neru.exe", "Ptr", 0
        , "UInt", 32768, "Ptr", &exeBuffer, "Ptr", 0, "UInt")
    if (n > 0 && n < 32768)
        NeruExe := StrGet(&exeBuffer, n, "UTF-16")
}
if !FileExist(NeruExe)
{
    MsgBox, 16, Neru indicator, neru.exe not found. Edit NeruExe at the top of this script.
    ExitApp
}

BadgeAnchor := "bottom_left" ; bottom_left | bottom_right | top_left | top_right
BadgeMonitor := 0            ; 0 = primary; otherwise AHK monitor number (1, 2, ...)
BadgeWidth := 180            ; Pixels; badge uses unscaled screen coordinates.
BadgeHeight := 32
BadgeMargin := 14
BadgeFont := "Consolas"
BadgeFontSize := 11
BadgeOpacity := 238          ; 0-255; layered window also permits click-through.
ShowIdle := false            ; True to display IDLE even when Neru is not capturing keys.
ShowOffline := true

; Optional safety net: after a completed hint/grid click, move the pointer
; vertically away from a monitor's top/bottom edge ONLY if it is still there.
; Leave enabled for a fullscreen script that reacts to edge hover. This is not
; a global mouse hook: it does not interfere with ordinary movement or dragging.
ParkAfterEdgeClick := true
EdgeBand := 40               ; Pixels from top/bottom of the actual monitor.
ParkDelay := 100             ; ms; gives native cursor restoration time to finish.
; ============================================================================

WatchProcess := 0, WatchPipe := 0, WatchBuffer := "", RetryAt := 0
CurrentMode := "offline", NeruEnabled := false
Gui, NeruBadge:New, +AlwaysOnTop -Caption +ToolWindow +E0x08080020 -DPIScale +HwndBadgeHwnd
Gui, NeruBadge:Margin, 0, 0
Gui, NeruBadge:Color, 3B4351
Gui, NeruBadge:Font, s%BadgeFontSize% Bold cFFFFFF, %BadgeFont%
Gui, NeruBadge:Add, Text, x0 y0 w%BadgeWidth% h%BadgeHeight% Center +0x200 vBadgeText, -- OFFLINE --
; WS_EX_NOACTIVATE | WS_EX_LAYERED | WS_EX_TRANSPARENT.
WinSet, Transparent, %BadgeOpacity%, ahk_id %BadgeHwnd%
Menu, Tray, Tip, Neru fixed indicator (AHK v1)
Menu, Tray, Add, Restart Neru watch, RestartWatch
Menu, Tray, Add, Toggle edge safety net, TogglePark
if (ParkAfterEdgeClick)
    Menu, Tray, Check, Toggle edge safety net
OnExit("Cleanup")
RenderBadge()
SetTimer, WatchTick, 50
return

; ============================ EVENT LOOP ====================================
WatchTick:
    Critical, 30
    if (!WatchProcess) {
        if (A_TickCount >= RetryAt) {
            if !StartWatch()
                RetryAt := A_TickCount + 2000
        }
        return
    }
    ; Peek before reading: never block the GUI waiting for an event.
    Loop, 16
    {
        available := 0
        if !DllCall("PeekNamedPipe", "Ptr", WatchPipe, "Ptr", 0, "UInt", 0
            , "Ptr", 0, "UIntP", available, "Ptr", 0) {
            GoOffline()
            return
        }
        if (!available)
            break
        size := Min(available, 16384)
        VarSetCapacity(chunk, size + 1, 0)
        got := 0
        if !DllCall("ReadFile", "Ptr", WatchPipe, "Ptr", &chunk, "UInt", size
            , "UIntP", got, "Ptr", 0) {
            GoOffline()
            return
        }
        if (!got)
            break
        ; Only ASCII protocol keys and mode/action tokens are inspected. CP1252
        ; preserves those bytes even if an irrelevant UTF-8 path spans chunks.
        WatchBuffer .= StrGet(&chunk, got, "CP1252")
        while (newline := InStr(WatchBuffer, "`n")) {
            line := RTrim(SubStr(WatchBuffer, 1, newline - 1), "`r")
            WatchBuffer := SubStr(WatchBuffer, newline + 1)
            HandleEvent(line)
        }
        if (StrLen(WatchBuffer) > 1048576) {
            GoOffline()
            return
        }
    }
    ; WAIT_OBJECT_0: process has exited, even if pipe has no data left.
    if (DllCall("WaitForSingleObject", "Ptr", WatchProcess, "UInt", 0, "UInt") = 0)
        GoOffline()
return

RestartWatch:
    GoOffline()
    RetryAt := 0
return

TogglePark:
    ParkAfterEdgeClick := !ParkAfterEdgeClick
    if (ParkAfterEdgeClick)
        Menu, Tray, Check, Toggle edge safety net
    else
        Menu, Tray, Uncheck, Toggle edge safety net
return

ParkOnce:
    ; Never move while a new mode is open or a mouse button is held.
    if (ParkAfterEdgeClick && CurrentMode = "idle" && NeruEnabled)
        ParkCursorFromEdge(EdgeBand)
return

; ============================ WATCH PROCESS =================================
StartWatch() {
    global NeruExe, WatchProcess, WatchPipe, WatchBuffer
    ; SECURITY_ATTRIBUTES with inheritable handles (x86 and x64).
    saSize := A_PtrSize = 8 ? 24 : 12
    VarSetCapacity(sa, saSize, 0)
    NumPut(saSize, sa, 0, "UInt")
    NumPut(1, sa, 2 * A_PtrSize, "Int")
    readPipe := 0, writePipe := 0
    if !DllCall("CreatePipe", "PtrP", readPipe, "PtrP", writePipe, "Ptr", &sa, "UInt", 0)
        return false
    if !DllCall("SetHandleInformation", "Ptr", readPipe, "UInt", 1, "UInt", 0) {
        CloseHandle(readPipe), CloseHandle(writePipe)
        return false
    }
    ; Supply a valid inherited stdin handle, even in a GUI-only AHK process.
    nul := DllCall("CreateFileW", "WStr", "NUL", "UInt", 0x80000000
        , "UInt", 3, "Ptr", &sa, "UInt", 3, "UInt", 0x80, "Ptr", 0, "Ptr")
    if (nul = -1 || !nul) {
        CloseHandle(readPipe), CloseHandle(writePipe)
        return false
    }
    ; STARTUPINFOW: STARTF_USESTDHANDLES, redirect stdout/stderr to pipe.
    siSize := A_PtrSize = 8 ? 104 : 68
    flagOffset := A_PtrSize = 8 ? 60 : 44
    stdinOffset := A_PtrSize = 8 ? 80 : 56
    VarSetCapacity(si, siSize, 0)
    NumPut(siSize, si, 0, "UInt")
    NumPut(0x100, si, flagOffset, "UInt")
    NumPut(nul, si, stdinOffset, "Ptr")
    NumPut(writePipe, si, stdinOffset + A_PtrSize, "Ptr")
    NumPut(writePipe, si, stdinOffset + 2 * A_PtrSize, "Ptr")
    VarSetCapacity(pi, 2 * A_PtrSize + 8, 0)
    cmd := Chr(34) NeruExe Chr(34) " watch --event mode_enter,mode_exit,enable,disable"
    VarSetCapacity(cmdBuf, (StrLen(cmd) + 1) * 2, 0)
    StrPut(cmd, &cmdBuf, "UTF-16")
    ; CREATE_NO_WINDOW: no console flash, no shell, no PowerShell.
    ok := DllCall("CreateProcessW", "WStr", NeruExe, "Ptr", &cmdBuf
        , "Ptr", 0, "Ptr", 0, "Int", 1, "UInt", 0x08000000
        , "Ptr", 0, "Ptr", 0, "Ptr", &si, "Ptr", &pi, "Int")
    CloseHandle(writePipe), CloseHandle(nul)
    if (!ok) {
        CloseHandle(readPipe)
        return false
    }
    WatchProcess := NumGet(pi, 0, "Ptr")
    CloseHandle(NumGet(pi, A_PtrSize, "Ptr"))
    WatchPipe := readPipe, WatchBuffer := ""
    return true
}

StopWatch() {
    global WatchProcess, WatchPipe, WatchBuffer
    if (WatchProcess) {
        ; Only terminate our own CLI watch process, never the Neru daemon.
        if (DllCall("WaitForSingleObject", "Ptr", WatchProcess, "UInt", 0, "UInt") = 258)
            DllCall("TerminateProcess", "Ptr", WatchProcess, "UInt", 0)
        CloseHandle(WatchProcess)
    }
    CloseHandle(WatchPipe)
    WatchProcess := 0, WatchPipe := 0, WatchBuffer := ""
}

CloseHandle(h) {
    if (h && h != -1)
        DllCall("CloseHandle", "Ptr", h)
}

GoOffline() {
    global CurrentMode, NeruEnabled, RetryAt
    StopWatch()
    CurrentMode := "offline", NeruEnabled := false
    RetryAt := A_TickCount + 2000
    SetTimer, ParkOnce, Off
    RenderBadge()
}

; Narrow parser for Neru's documented newline-delimited JSON protocol.
; Does not require a JSON library: only known ASCII fields are consumed.
ReadToken(line, key) {
    pattern := """" key """\s*:\s*""([^""\\]*)"""
    return RegExMatch(line, pattern, m) ? m1 : ""
}

HandleEvent(line) {
    global CurrentMode, NeruEnabled, ParkAfterEdgeClick, ParkDelay
    event := ReadToken(line, "event")
    mode := ReadToken(line, "mode")
    if (event = "snapshot") {
        if (mode = "")
            return
        CurrentMode := mode
        NeruEnabled := !!RegExMatch(line, """enabled""\s*:\s*true\b")
    } else if (event = "mode_enter") {
        if (mode = "")
            return
        CurrentMode := mode
        SetTimer, ParkOnce, Off
    } else if (event = "mode_exit") {
        reason := ReadToken(line, "reason")
        if (reason = "switched")
            return ; next mode_enter follows, avoiding an idle flicker
        CurrentMode := "idle"
        action := ReadToken(line, "action")
        if (ParkAfterEdgeClick && reason = "completed"
            && RegExMatch(mode, "^(hints|grid|recursive_grid|bisect)$")
            && RegExMatch(action, "^(left_click|right_click|middle_click)(,(left_click|right_click|middle_click))*$")) {
            SetTimer, ParkOnce, % -ParkDelay
        }
    } else if (event = "enable") {
        NeruEnabled := true, CurrentMode := "idle"
    } else if (event = "disable") {
        NeruEnabled := false, CurrentMode := "idle"
        SetTimer, ParkOnce, Off
    } else {
        return
    }
    RenderBadge()
}

; ============================= GUI ==========================================
RenderBadge() {
    global CurrentMode, NeruEnabled, ShowIdle, ShowOffline, BadgeAnchor
    global BadgeMonitor, BadgeWidth, BadgeHeight, BadgeMargin, BadgeHwnd, BadgeOpacity
    mode := CurrentMode
    if (mode != "offline" && !NeruEnabled)
        mode := "disabled"
    if ((mode = "idle" && !ShowIdle) || (mode = "offline" && !ShowOffline)) {
        Gui, NeruBadge:Hide
        return
    }
    names := {navigation:"NORMAL", recursive_grid:"RECURSIVE", monitor_select:"MONITOR"}
    colors := {navigation:"245C91", scroll:"286749", vim:"6B4698", idle:"3B4351"
        , offline:"713838", disabled:"713838", pointer:"315D73"}
    name := names.HasKey(mode) ? names[mode] : mode
    StringUpper, name, name
    color := colors.HasKey(mode) ? colors[mode] : "315D73"
    Gui, NeruBadge:Color, %color%
    GuiControl, NeruBadge:, BadgeText, % "-- " name " --"
    SysGet, primary, MonitorPrimary
    SysGet, count, MonitorCount
    monitor := (BadgeMonitor >= 1 && BadgeMonitor <= count) ? BadgeMonitor : primary
    SysGet, area, MonitorWorkArea, %monitor%
    x := InStr(BadgeAnchor, "right") ? areaRight - BadgeWidth - BadgeMargin : areaLeft + BadgeMargin
    y := InStr(BadgeAnchor, "top") ? areaTop + BadgeMargin : areaBottom - BadgeHeight - BadgeMargin
    Gui, NeruBadge:Show, % "NA x" x " y" y " w" BadgeWidth " h" BadgeHeight
    WinSet, Transparent, %BadgeOpacity%, ahk_id %BadgeHwnd%
}

; ============================ EDGE SAFETY ===================================
; Can also be copied into your fullscreen script and called after WinClose.
; Only changes Y, preserving the pointer's horizontal position and monitor.
ParkCursorFromEdge(band := 40) {
    ; Check physical and logical button states so neither a physical nor
    ; a synthesized drag gets interrupted.
    for _, button in ["LButton", "RButton", "MButton"] {
        if (GetKeyState(button, "P") || GetKeyState(button))
            return false
    }
    ; Win32 coordinates for both pointer and monitor, including negative origins.
    VarSetCapacity(pt, 8, 0)
    if !DllCall("GetCursorPos", "Ptr", &pt)
        return false
    x := NumGet(pt, 0, "Int"), y := NumGet(pt, 4, "Int")
    hMon := DllCall("MonitorFromPoint", "Int64", NumGet(pt, 0, "Int64"), "UInt", 2, "Ptr")
    VarSetCapacity(mi, 40, 0), NumPut(40, mi, 0, "UInt")
    if !DllCall("GetMonitorInfoW", "Ptr", hMon, "Ptr", &mi)
        return false
    top := NumGet(mi, 8, "Int"), bottom := NumGet(mi, 16, "Int")
    if (y < top + band || y >= bottom - band) {
        safeY := top + Floor((bottom - top) / 2)
        return !!DllCall("SetCursorPos", "Int", x, "Int", safeY)
    }
    return false
}

Cleanup(exitReason, exitCode) {
    SetTimer, WatchTick, Off
    SetTimer, ParkOnce, Off
    StopWatch()
}
