; AutoFullScreen Ninja - BlueStacks native maximize + F11 (AHK v1.1.33+).
; Regular-app controller preserved verbatim from native-probe.
; BlueStacks uses its calibrated native Maximize button, then F11 for both fullscreen transitions.
; No sidebar click, WinMaximize or resize for BlueStacks.
; Ctrl+Alt+F9: hover and learn Maximize in normal state.
; Ctrl+Alt+F6: enable/disable BlueStacks-only automation.
; Calibration persists in an INI; no automatic actions until armed.
#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#Persistent
#InstallMouseHook
#InstallKeybdHook
SetBatchLines, -1
CoordMode, Mouse, Screen
Process, Priority,, B

;================================================
; SETTINGS
;================================================
IdleMs := 1000 ; Mouse idle time before entering fullscreen.
Margin := 45 ; Top/bottom edge band, in screen-coordinate pixels.
EdgeDwellMs := 300 ; Physical mouse intent must remain at the edge this long.
CheckIntervalMs := 100 ; Sample window/edge state; faster than the old 350 ms.
RawFreshMs := 250 ; Only recent device motion can arm the exit.
EntryGraceMs := 0 ; Optional extra delay after intentional physical edge use.
; 0 = normal IdleMs applies as soon as you leave the edge.
ToggleCooldownMs := 1200 ; Do not repeatedly send F11 while an app is transitioning.
FullTolerancePx := 2 ; Allow small differences in window/monitor dimensions.
RequireDeviceHandle := true ; Reject device-less packets; safer for synthetic input.
; Some precision touchpads may need false (see README).

;================================================
; BLUESTACKS 5 PROFILE (does not affect other apps)
;================================================
BlueLogPath := A_ScriptDir "\auto-fullscreen-bluestacks.log"
BlueIni := A_ScriptDir "\auto-fullscreen-bluestacks.ini"
BlueStableMs := 750 ; Require stable native state before dispatch/confirmation.
BlueTransitionMs := 5000 ; Deadline for confirming a native transition.
BlueEntryRetryDelayMs := 1000 ; One guarded retry after an ignored entry request.
; Startup-readiness experiment: only the first fullscreen entry of a newly
; observed player window waits. Maximization and later idle cycles do not.
; Set to 0 to restore the previous startup timing.
BlueFirstEntryDelayMs := 10000 ; MUST BE KEEPED !!! Shorter delays make the automation fail ⚠️

;================================================
; WINDOW GROUPS
;================================================
GroupAdd, programs, ahk_exe chrome.exe
GroupAdd, programs, ahk_exe Code.exe
GroupAdd, programs, ahk_exe idea64.exe
GroupAdd, programs, ahk_exe pycharm64.exe
; GroupAdd, programs, ahk_exe Hyper.exe
GroupAdd, programs, ahk_exe Postman.exe
GroupAdd, programs, ahk_exe Figma.exe
GroupAdd, programs, ahk_exe Anki.exe
GroupAdd, programs, ahk_exe Everything.exe
GroupAdd, programs, ahk_exe brave.exe
; Bluestacks Android Emulator
GroupAdd, programs, ahk_exe HD-Player.exe
; Mumu Android Emulator instance
GroupAdd, programs, ahk_exe MuMuNxDevice.exe
; Xodo PDF reader
GroupAdd, programs, ahk_exe ApplicationFrameHost.exe
; GroupAdd, programs, ahk_exe wnr.exe

;;; Note to myself:
; Making everything go full-screen sounds like freedom, but ends in chaos.
; Keep a whitelist or use a smart filter — your sanity will thank you 😄

;================================================
; INITIALIZATION
;================================================
AutomationPaused := false
ActiveHwnd := 0
RawSerial := 0, SeenRawSerial := 0
RawTick := 0, RawX := 0, RawY := 0, RawHwnd := 0
EdgeMonitor := 0, EdgeSide := 0, EdgeArmedAt := -1
EntryBlockedUntil := 0, NextToggleAt := 0
WindowedEdgeMonitor := 0, WindowedEdgeSide := 0
BlueStates := {}, BlueFocusHwnd := 0, BlueKey := ""
BluePoints := {}, BlueEnabled := false
BlueLoadPoints()
RawPhysicalX := 0, RawPhysicalY := 0
BlueRawSerial := 0, BlueRawTick := 0, BlueRawX := 0, BlueRawY := 0, BlueRawHwnd := 0

; RIDEV_INPUTSINK registers device events even while our script is in background.
; No RIDEV_NOLEGACY: normal mouse input continues to reach all applications.
OnMessage(0x00FF, "OnRawMouse")
RawInputReady := RegisterRawMouse()
if (!RawInputReady) {
    ; Fail closed: never fall back to the old coordinate-jump exit condition.
    TrayTip, AutoFullScreen Ninja, Raw mouse registration failed. Automatic edge exit is disabled., 8, 2
}
Menu, Tray, Tip, AutoFullScreen Ninja (Neru-friendly)
Menu, Tray, Add, Pause / resume automation, TogglePauseMenu
Menu, Tray, Add, BlueStacks: open diagnostic log, BlueLogMenu
Menu, Tray, Add, BlueStacks: enable / disable native automation, BlueToggleMenu
BlueLog("=== Native-control automation started (startup readiness test); enabled=" BlueEnabled
    . " | first entry delay=" BlueFirstEntryDelayMs "ms ===")
SetTimer, Check, %CheckIntervalMs%
return

;================================================
; MAIN STATE MACHINE
;================================================
Check:
    CheckFullscreen()
return

CheckFullscreen() {
    global AutomationPaused, ActiveHwnd, RawInputReady, RawSerial, SeenRawSerial
    global RawTick, RawX, RawY, RawHwnd, RawFreshMs, EdgeDwellMs, Margin
    global EdgeMonitor, EdgeSide, EdgeArmedAt, EntryBlockedUntil, EntryGraceMs
    global NextToggleAt, ToggleCooldownMs, IdleMs
    global WindowedEdgeMonitor, WindowedEdgeSide

    global BlueFocusHwnd, BlueKey

    hwnd := WinActive("ahk_group programs")
    if (hwnd) {
        WinGet, exe, ProcessName, ahk_id %hwnd%
        if (exe = "HD-Player.exe") {
            ; Never call the generic maximize/F11 controller for BlueStacks.
            if (ActiveHwnd) {
                ActiveHwnd := 0
                ResetWindowedEdge()
                ResetEdgeIntent()
            }
            BlueCheck(hwnd)
            return
        }
    }
    if (BlueFocusHwnd) {
        BlueLoseFocus()
        SeenRawSerial := RawSerial
    }
    if (AutomationPaused)
        return
    if (!hwnd) {
        ActiveHwnd := 0
        ResetWindowedEdge()
        ResetEdgeIntent()
        SeenRawSerial := RawSerial
        return
    }
    now := TickMs()
    if (hwnd != ActiveHwnd) {
        ActiveHwnd := hwnd
        ResetEdgeIntent()
        SeenRawSerial := RawSerial ; Never carry a previous window's intent over.
        ResetWindowedEdge()
        EntryBlockedUntil := 0, NextToggleAt := 0
        ; Preserve your maximize-on-focus behavior, without disturbing fullscreen.
        if (GetWindowMonitor(hwnd, mon, ml, mt, mr, mb)
            && !IsFullscreen(hwnd, ml, mt, mr, mb))
            WinMaximize, ahk_id %hwnd%
        return
    }

    ; Consume only new raw movement; snapshot before using it. Ordinary cursor
    ; coordinate changes alone are never enough to trigger fullscreen exit.
    serial := RawSerial
    rawNew := serial != SeenRawSerial
    rawTime := RawTick, rx := RawX, ry := RawY, rawWin := RawHwnd
    SeenRawSerial := serial

    if (!GetWindowMonitor(hwnd, mon, ml, mt, mr, mb)) {
        ResetWindowedEdge()
        ResetEdgeIntent()
        return
    }
    MouseGetPos, x, y
    side := GetEdgeSide(x, y, ml, mt, mr, mb)
    full := IsFullscreen(hwnd, ml, mt, mr, mb)

    ; Avoid changing fullscreen while modifiers are held or a mouse drag is active.
    if (ModifiersDown() || GetKeyState("LButton", "P")
        || GetKeyState("RButton", "P") || GetKeyState("MButton", "P")) {
        ResetEdgeIntent()
        return
    }

    ; Same device-intent test for both entering and leaving fullscreen.
    physicalEdge := side && RawInputReady && rawNew && rawWin = hwnd
        && now - rawTime <= RawFreshMs
        && GetEdgeSide(rx, ry, ml, mt, mr, mb) = side

    if (!full) {
        ResetEdgeIntent()
        ; An intentional physical visit to the edge keeps windowed controls
        ; available until the pointer leaves that edge. Neru's synthetic
        ; cursor jumps alone never start this hold or the optional grace.
        if (WindowedEdgeSide && (mon != WindowedEdgeMonitor || side != WindowedEdgeSide)) {
            ResetWindowedEdge()
            EntryBlockedUntil := now + EntryGraceMs
        }
        if (physicalEdge) {
            WindowedEdgeMonitor := mon
            WindowedEdgeSide := side
        }
        if (WindowedEdgeSide)
            return

        ; Mouse idle is physical with #InstallMouseHook. No additional delay
        ; is imposed for a synthetic edge click or lingering synthetic cursor.
        if (now >= EntryBlockedUntil && now >= NextToggleAt && A_TimeIdleMouse >= IdleMs)
            ToggleFullscreen(hwnd)
        return
    }

    ; Clear any stale entry hold once fullscreen is reached. A successful
    ; intentional edge exit below seeds a fresh hold for the windowed state.
    ; During the transition cooldown retain that hold until F11 takes effect.
    if (now >= NextToggleAt)
        ResetWindowedEdge()

    if (!side || !RawInputReady || now < NextToggleAt) {
        ResetEdgeIntent()
        return
    }
    if (mon != EdgeMonitor || side != EdgeSide) {
        ResetEdgeIntent()
        EdgeMonitor := mon, EdgeSide := side
    }

    ; Arm only from a recent device movement in this very edge band, with the
    ; same foreground window. A keyboard-generated jump does not arm anything.
    if (EdgeArmedAt < 0 && physicalEdge)
        EdgeArmedAt := now

    if (EdgeArmedAt >= 0 && now - EdgeArmedAt >= EdgeDwellMs) {
        ; Recheck current position immediately before sending F11.
        MouseGetPos, finalX, finalY
        if (GetEdgeSide(finalX, finalY, ml, mt, mr, mb) = side && ToggleFullscreen(hwnd)) {
            WindowedEdgeMonitor := mon
            WindowedEdgeSide := side
        }
        ResetEdgeIntent()
    }
}

ToggleFullscreen(hwnd) {
    global AutomationPaused, NextToggleAt, ToggleCooldownMs
    if (AutomationPaused || !WinActive("ahk_id " hwnd) || ModifiersDown())
        return
    if (GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
        || GetKeyState("MButton", "P"))
        return
    NextToggleAt := TickMs() + ToggleCooldownMs
    ; Hook-based F11 hotkeys below do not react to this script's own SendInput.
    SendInput, {F11}
    return true
}

ResetEdgeIntent() {
    global EdgeMonitor, EdgeSide, EdgeArmedAt
    EdgeMonitor := 0, EdgeSide := 0, EdgeArmedAt := -1
}

ResetWindowedEdge() {
    global WindowedEdgeMonitor, WindowedEdgeSide
    WindowedEdgeMonitor := 0, WindowedEdgeSide := 0
}

ModifiersDown() {
    return GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
        || GetKeyState("Shift", "P") || GetKeyState("LWin", "P")
        || GetKeyState("RWin", "P")
}

TickMs() {
    return DllCall("GetTickCount64", "Int64")
}

;================================================
; RAW INPUT: DEVICE MOVEMENT, NOT CURSOR TELEPORTS
;================================================
RegisterRawMouse() {
    ; RAWINPUTDEVICE: USHORT page, USHORT usage, DWORD flags, HWND target.
    size := 8 + A_PtrSize
    VarSetCapacity(rid, size, 0)
    NumPut(1, rid, 0, "UShort") ; HID_USAGE_PAGE_GENERIC
    NumPut(2, rid, 2, "UShort") ; HID_USAGE_GENERIC_MOUSE
    NumPut(0x100, rid, 4, "UInt") ; RIDEV_INPUTSINK
    NumPut(A_ScriptHwnd, rid, 8, "Ptr")
    return DllCall("RegisterRawInputDevices", "Ptr", &rid, "UInt", 1, "UInt", size, "Int")
}

OnRawMouse(wParam, lParam, msg, hwnd) {
    global RequireDeviceHandle, RawSerial, RawTick, RawX, RawY, RawHwnd
    global RawPhysicalX, RawPhysicalY
    global BlueRawSerial, BlueRawTick, BlueRawX, BlueRawY, BlueRawHwnd
    ; RAWINPUTHEADER = DWORD type + DWORD size + HANDLE device + WPARAM.
    headerSize := 8 + 2 * A_PtrSize
    ; RAWMOUSE is 24 bytes on both x86 and x64. Read a single packet.
    size := headerSize + 24
    VarSetCapacity(raw, size, 0)
    got := DllCall("GetRawInputData", "Ptr", lParam, "UInt", 0x10000003
        , "Ptr", &raw, "UIntP", size, "UInt", headerSize, "UInt")
    if (got < headerSize + 24 || got = 0xFFFFFFFF || NumGet(raw, 0, "UInt") != 0)
        return
    device := NumGet(raw, 8, "Ptr")
    dx := NumGet(raw, headerSize + 12, "Int")
    dy := NumGet(raw, headerSize + 16, "Int")
    if (!dx && !dy)
        return ; A click or wheel packet alone is not pointer movement.
    VarSetCapacity(pt, 8, 0)
    if !DllCall("GetCursorPos", "Ptr", &pt)
        return
    ; Commit serial last; it identifies a complete new sample.
    px := NumGet(pt, 0, "Int"), py := NumGet(pt, 4, "Int")
    ; BlueStacks compares DWM bounds in physical pixels (including mixed DPI).
    if DllCall("GetPhysicalCursorPos", "Ptr", &pt)
        physX := NumGet(pt, 0, "Int"), physY := NumGet(pt, 4, "Int")
    else
        physX := px, physY := py
    foreground := DllCall("GetForegroundWindow", "Ptr"), stamp := TickMs()
    ; BlueStacks alone accepts device-less RAWMOUSE movement (precision touchpads).
    ; Generic consumers still receive exactly the previously accepted packets.
    BlueRawX := physX, BlueRawY := physY, BlueRawHwnd := foreground, BlueRawTick := stamp
    BlueRawSerial += 1
    if (RequireDeviceHandle && !device)
        return
    RawX := px, RawY := py, RawPhysicalX := physX, RawPhysicalY := physY
    RawHwnd := foreground, RawTick := stamp
    RawSerial += 1
    ; Return blank so AHK can perform normal window-message processing.
    return
}

;================================================
; MONITOR GEOMETRY
;================================================
GetWindowMonitor(hwnd, ByRef mon, ByRef left, ByRef top, ByRef right, ByRef bottom) {
    ; Use the monitor containing most of the active window, not just primary.
    mon := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
    if (!mon)
        return false
    VarSetCapacity(mi, 40, 0)
    NumPut(40, mi, 0, "UInt")
    if !DllCall("GetMonitorInfoW", "Ptr", mon, "Ptr", &mi)
        return false
    left := NumGet(mi, 4, "Int"), top := NumGet(mi, 8, "Int")
    right := NumGet(mi, 12, "Int"), bottom := NumGet(mi, 16, "Int")
    return true
}

GetEdgeSide(x, y, left, top, right, bottom) {
    global Margin
    if (x < left || x >= right || y < top || y >= bottom)
        return 0
    if (y < top + Margin)
        return -1 ; Top edge.
    if (y >= bottom - Margin)
        return 1 ; Bottom edge.
    return 0
}

IsFullscreen(hwnd, left, top, right, bottom) {
    global FullTolerancePx
    WinGetPos, wx, wy, ww, wh, ahk_id %hwnd%
    ; Same geometry-based idea as your original, now with actual monitor bounds.
    return (ww > 0 && wh > 0 && Abs(wx - left) <= FullTolerancePx
        && Abs(wy - top) <= FullTolerancePx
        && Abs(wx + ww - right) <= FullTolerancePx
        && Abs(wy + wh - bottom) <= FullTolerancePx)
}

;================================================
; BLUESTACKS: NATIVE CONTROL STATE MACHINE
; Observed on this installation:
; 0x96030000 = normal, 0x97030000 = native maximized,
; 0x96000000 = native fullscreen. Both latter states cover the monitor.
; Never use WinMaximize/SetWindowPos on this custom Qt window.
;================================================
BlueCheck(hwnd) {
    global BlueFocusHwnd, BlueStates, BlueEnabled, BluePoints, AutomationPaused
    global BlueRawSerial, BlueRawTick, BlueRawX, BlueRawY, BlueRawHwnd, RawInputReady
    global RawFreshMs, EdgeDwellMs, IdleMs, BlueStableMs, BlueTransitionMs, BlueEntryRetryDelayMs
    global BlueFirstEntryDelayMs
    p := BlueRead(hwnd)
    if !IsObject(p) {
        ; Missing samples cannot establish an unchanged source state.
        if BlueStates.HasKey(hwnd) {
            s := BlueStates[hwnd]
            if (s.pending = "full")
                s.entryUnchanged := false
            if (s.retrySignature != "") {
                s.retrySignature := "", s.blocked := true
                BlueLog("Entry retry cancelled: window state unavailable")
            }
        }
        return
    }
    now := TickMs()
    if (!BlueStates.HasKey(hwnd) || BlueStates[hwnd].pid != p.pid) {
        BlueStates[hwnd] := {pid:p.pid, signature:"", stableAt:now, seen:BlueRawSerial
            , edge:0, edgeAt:0, edgeMon:0, pending:"", deadline:0, blocked:false
            , settle:now, reason:"", entrySource:"", entryUnchanged:false
            , retryUsed:false, retrySignature:"", firstSeen:now, firstFullSeen:false}
        BlueLog("New player hwnd=" Format("0x{:X}",hwnd) " pid=" p.pid
            . "; first-entry startup guard=" BlueFirstEntryDelayMs "ms")
    }
    s := BlueStates[hwnd]
    if (BlueFocusHwnd != hwnd) {
        if (BlueFocusHwnd)
            BlueLoseFocus()
        BlueFocusHwnd := hwnd
        s.seen := BlueRawSerial, s.edge := 0, s.edgeAt := 0, s.edgeMon := 0
        s.stableAt := now
    }
    sig := p.state "|" p.style "|" p.l "," p.t "," p.r "," p.b "|" p.mon
    if (s.signature != sig) {
        ; Any observed change during entry invalidates the automatic retry.
        if (s.pending = "full")
            s.entryUnchanged := false
        if (s.retrySignature != "" && sig != s.retrySignature) {
            s.retrySignature := ""
            if (p.state != "full") {
                s.blocked := true
                BlueLog("Entry retry cancelled: source state changed")
            } else {
                s.blocked := false, s.retryUsed := false
                BlueLog("Native fullscreen observed before scheduled retry; no F11")
            }
        }
        s.signature := sig, s.stableAt := now, s.reason := ""
        BlueLog("OBSERVED " p.state " " BlueDescribe(p))
    }
    serial := BlueRawSerial
    fresh := serial != s.seen && RawInputReady && BlueRawHwnd = hwnd
        && now - BlueRawTick <= RawFreshMs
    s.seen := serial
    if BluePhysicalCursor(mx, my) {
        side := GetEdgeSide(mx, my, p.ml, p.mt, p.mr, p.mb)
        if (!side || side != s.edge || p.mon != s.edgeMon) {
            if (s.edge)
                BlueLog("physical edge released")
            s.edge := 0, s.edgeAt := 0, s.edgeMon := 0
        }
        if (side && fresh && !s.edge
            && GetEdgeSide(BlueRawX, BlueRawY, p.ml, p.mt, p.mr, p.mb) = side) {
            s.edge := side, s.edgeAt := now, s.edgeMon := p.mon
            BlueLog("physical edge armed side=" side " state=" p.state)
        }
    }
    if (AutomationPaused || !BlueEnabled)
        return BlueReason(s, "paused or native-control calibration not armed")
    if (s.pending != "") {
        if (p.state = s.pending && now - s.stableAt >= BlueStableMs) {
            BlueLog("CONFIRMED " s.pending " " BlueDescribe(p))
            if (s.pending = "full") {
                s.retryUsed := false
                s.firstFullSeen := true
            }
            s.pending := "", s.blocked := false, s.reason := ""
            s.entrySource := "", s.entryUnchanged := false
        } else if (now >= s.deadline) {
            ; Retry entry only if every observed sample stayed at the exact
            ; verified maximized signature. Never retry an exit or a changed
            ; / ambiguous state. The retry itself must pass all normal guards.
            if (s.pending = "full" && p.state = "max" && s.entryUnchanged
                && s.signature = s.entrySource && !s.retryUsed
                && now - s.stableAt >= BlueStableMs) {
                s.retryUsed := true, s.retrySignature := s.signature
                s.pending := "", s.blocked := false
                s.settle := now + BlueEntryRetryDelayMs, s.reason := ""
                BlueLog("Entry F11 ignored; verified max unchanged; scheduling ONE guarded ControlSend retry")
            } else {
                BlueLog("FAILED transition to " s.pending "; observed " p.state "; no repeat")
                s.pending := "", s.blocked := true
            }
            s.entrySource := "", s.entryUnchanged := false
        } else
            return BlueReason(s, "waiting for native transition to " s.pending)
    }
    if (s.blocked)
        return BlueReason(s, "transition failed; Ctrl+Alt+F6 twice to rearm, or manual F11")
    if (now < s.settle || now - s.stableAt < BlueStableMs)
        return BlueReason(s, "waiting for stable native state")
    if BlueInputBusy()
        return BlueReason(s, "modifier or mouse button held")
    if (p.state = "full") {
        ; A stable, independently verified native fullscreen state also
        ; completes the startup test if the user entered it manually.
        s.firstFullSeen := true
        if (s.edge && now - s.edgeAt >= EdgeDwellMs) {
            ; Exit only from the exact observed native-fullscreen signature.
            if BlueToggleNativeFullscreen(hwnd, "full") {
                s.pending := "max", s.deadline := TickMs() + BlueTransitionMs
                s.reason := ""
            }
        } else
            BlueReason(s, "native fullscreen; waiting for physical edge")
        return
    }
    if (p.state = "unknown")
        return BlueReason(s, "unrecognized window state; no action")
    if (p.state = "normal") {
        ; No resizing/fake maximization. Use only the learned native button.
        ; A genuine normal state may be maximized even during an edge hold.
        if (A_TimeIdleMouse < IdleMs)
            return BlueReason(s, "waiting for mouse idle before native maximize")
        if BlueClickControl(hwnd, "max", "normal") {
            s.pending := "max", s.deadline := TickMs() + BlueTransitionMs
            s.reason := ""
        } else
            s.blocked := true
        return
    }
    if (p.state = "max") {
        if (s.edge)
            return BlueReason(s, "physical edge held; keep maximized")
        if (A_TimeIdleMouse < IdleMs)
            return BlueReason(s, "maximized; waiting for mouse idle")
        ; Delay only the first entry, not maximization, physical edge exit,
        ; or later re-entry. Time is measured from first observation, not
        ; from the actual process launch (which may have occurred earlier).
        if (!s.firstFullSeen && now - s.firstSeen < BlueFirstEntryDelayMs)
            return BlueReason(s, "first fullscreen entry: waiting for startup readiness guard")
        ; Recheck native maximization immediately before F11.
        ; No sidebar click or cursor movement is needed for fullscreen.
        retry := s.retrySignature != ""
        if (retry)
            BlueLog("Dispatching one guarded entry retry via ControlSend")
        s.retrySignature := ""
        if BlueToggleNativeFullscreen(hwnd, "max", retry ? "control" : "event") {
            s.pending := "full", s.deadline := TickMs() + BlueTransitionMs
            s.entrySource := s.signature, s.entryUnchanged := true
            s.reason := ""
        } else
            s.blocked := true
    }
}

BlueLoseFocus() {
    global BlueFocusHwnd, BlueKey, BlueStates
    if (BlueFocusHwnd && BlueStates.HasKey(BlueFocusHwnd)) {
        s := BlueStates[BlueFocusHwnd]
        if (s.pending = "full")
            s.entryUnchanged := false
        if (s.retrySignature != "") {
            s.retrySignature := "", s.blocked := true
            BlueLog("Entry retry cancelled: BlueStacks lost focus")
        }
    }
    BlueFocusHwnd := 0, BlueKey := ""
}

BlueReason(s, reason) {
    if (s.reason != reason) {
        s.reason := reason
        BlueLog("controller: " reason)
    }
}

BlueRead(hwnd) {
    ; Read all coordinates in the same physical-pixel DPI context as the probe.
    oldDpi := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
    try {
        if (!DllCall("IsWindowVisible", "Ptr", hwnd) || DllCall("IsIconic", "Ptr", hwnd))
            return ""
        WinGetClass, cls, ahk_id %hwnd%
        WinGet, exe, ProcessName, ahk_id %hwnd%
        WinGet, pid, PID, ahk_id %hwnd%
        WinGet, style, Style, ahk_id %hwnd%
        if (exe != "HD-Player.exe" || !RegExMatch(cls, "^Qt[0-9]+QWindowIcon$")
            || DllCall("GetWindow", "Ptr", hwnd, "UInt", 4, "Ptr"))
            return ""
        VarSetCapacity(rect, 16, 0)
        if (DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", &rect, "UInt", 16, "Int") != 0)
            return ""
        p := {hwnd:hwnd, pid:pid, cls:cls, style:style+0, state:"unknown"
            , l:NumGet(rect,0,"Int"), t:NumGet(rect,4,"Int"), r:NumGet(rect,8,"Int"), b:NumGet(rect,12,"Int")}
        p.w := p.r-p.l, p.h := p.b-p.t
        if (p.w <= 0 || p.h <= 0)
            return ""
        p.zoom := DllCall("IsZoomed", "Ptr", hwnd, "Int")
        p.dpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
        VarSetCapacity(wp,44,0), NumPut(44,wp,0,"UInt")
        if !DllCall("GetWindowPlacement", "Ptr", hwnd, "Ptr", &wp)
            return ""
        p.show := NumGet(wp,8,"UInt")
        mon := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
        VarSetCapacity(mi,40,0), NumPut(40,mi,0,"UInt")
        if (!mon || !DllCall("GetMonitorInfoW", "Ptr", mon, "Ptr", &mi))
            return ""
        p.mon := mon, p.ml := NumGet(mi,4,"Int"), p.mt := NumGet(mi,8,"Int")
        p.mr := NumGet(mi,12,"Int"), p.mb := NumGet(mi,16,"Int")
        p.wl := NumGet(mi,20,"Int"), p.wt := NumGet(mi,24,"Int")
        p.wr := NumGet(mi,28,"Int"), p.wb := NumGet(mi,32,"Int")
        VarSetCapacity(client,16,0), VarSetCapacity(a,8,0), VarSetCapacity(b,8,0)
        if !DllCall("GetClientRect", "Ptr", hwnd, "Ptr", &client)
            return ""
        NumPut(NumGet(client,8,"Int"),b,0,"Int"), NumPut(NumGet(client,12,"Int"),b,4,"Int")
        if (!DllCall("ClientToScreen","Ptr",hwnd,"Ptr",&a) || !DllCall("ClientToScreen","Ptr",hwnd,"Ptr",&b))
            return ""
        p.cl := NumGet(a,0,"Int"), p.ct := NumGet(a,4,"Int")
        p.cr := NumGet(b,0,"Int"), p.cb := NumGet(b,4,"Int")
        ; The relevant bits are WS_MAXIMIZE, WS_MINIMIZEBOX and WS_MAXIMIZEBOX.
        ; Exact observed style signatures plus bounds; never equate size with mode.
        bits := p.style & 0x01030000
        if (bits = 0x01030000 && p.zoom && p.show = 3
            && BlueCovers(p,p.wl,p.wt,p.wr,p.wb))
            p.state := "max"
        else if (bits = 0 && !p.zoom && p.show = 1
            && BlueCovers(p,p.ml,p.mt,p.mr,p.mb))
            p.state := "full"
        else if (bits = 0x00030000 && !p.zoom && p.show = 1)
            p.state := "normal"
        return p
    } finally {
        if (oldDpi)
            DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", oldDpi, "Ptr")
    }
}

BlueCovers(p,l,t,r,b) {
    ; Both visible frame AND actual client must cover the intended rectangle.
    ; 2 physical pixels tolerance, matching the successful probe's coordinates.
    return Abs(p.l-l)<=2 && Abs(p.t-t)<=2 && Abs(p.r-r)<=2 && Abs(p.b-b)<=2
        && Abs(p.cl-l)<=2 && Abs(p.ct-t)<=2 && Abs(p.cr-r)<=2 && Abs(p.cb-b)<=2
}

BlueDescribe(p) {
    return "hwnd=" Format("0x{:X}",p.hwnd) " style=" Format("0x{:08X}",p.style & 0xFFFFFFFF)
        . " zoom=" p.zoom " showCmd=" p.show " frame=" p.l "," p.t "," p.r "," p.b
        . " client=" p.cl "," p.ct "," p.cr "," p.cb " dpi=" p.dpi
}

BluePhysicalCursor(ByRef x, ByRef y) {
    VarSetCapacity(pt,8,0)
    if !DllCall("GetPhysicalCursorPos", "Ptr", &pt)
        return false
    x := NumGet(pt,0,"Int"), y := NumGet(pt,4,"Int")
    return true
}

BluePointOnWindow(hwnd,x,y) {
    ; Reject a covered/off-screen point: never click another application.
    packed := ((y & 0xFFFFFFFF) << 32) | (x & 0xFFFFFFFF)
    h := DllCall("WindowFromPoint", "Int64", packed, "Ptr")
    return h && DllCall("GetAncestor", "Ptr", h, "UInt", 2, "Ptr") = hwnd
}

BlueInputBusy() {
    return ModifiersDown() || GetKeyState("LButton","P")
        || GetKeyState("RButton","P") || GetKeyState("MButton","P")
}

BlueClickControl(hwnd, action, required) {
    global BluePoints, BlueEnabled, AutomationPaused, BlueRawSerial
    ; Calibration is specific to frame size and DPI. No blind clicking when
    ; window layout changes, even if it is the same executable.
    Critical, On
    oldDpi := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
    try {
        p := BlueRead(hwnd)
        if (!BlueEnabled || AutomationPaused || !WinActive("ahk_id " hwnd) || BlueInputBusy()
            || !IsObject(p) || p.state != required || !BluePoints.HasKey(action))
            return false
        c := ""
        for _, point in BluePoints[action] {
            if (p.dpi = point.dpi && Abs(p.w-point.w)<=2 && Abs(p.h-point.h)<=2) {
                c := point
                break
            }
        }
        if !IsObject(c) {
            BlueLog("REFUSED native " action ": layout differs from calibration; " BlueDescribe(p))
            return false
        }
        x := p.r-c.right, y := p.t+c.top
        if (x<p.l || x>=p.r || y<p.t || y>=p.b || !BluePointOnWindow(hwnd,x,y)) {
            BlueLog("REFUSED native " action ": learned button is not visible on main window")
            return false
        }
        if !BluePhysicalCursor(ox,oy)
            return false
        serial := BlueRawSerial
        if !DllCall("SetPhysicalCursorPos", "Int",x,"Int",y)
            return false
        ; Synthetic input does not count as a physical edge gesture. Check
        ; focus and hit target again immediately before the button press.
        Sleep, 30
        latest := BlueRead(hwnd)
        if (!WinActive("ahk_id " hwnd) || !BluePointOnWindow(hwnd,x,y) || BlueInputBusy()
            || !BluePhysicalCursor(cx,cy) || cx!=x || cy!=y || !IsObject(latest)
            || latest.state != required || latest.l!=p.l || latest.t!=p.t
            || latest.r!=p.r || latest.b!=p.b || latest.dpi!=p.dpi) {
            if (BluePhysicalCursor(cx,cy) && cx=x && cy=y)
                DllCall("SetPhysicalCursorPos", "Int",ox,"Int",oy)
            return false
        }
        BlueLog("NATIVE CLICK " action " at " x "," y " from " required)
        DllCall("mouse_event", "UInt",2,"UInt",0,"UInt",0,"UInt",0,"UPtr",0)
        Sleep, 25
        DllCall("mouse_event", "UInt",4,"UInt",0,"UInt",0,"UInt",0,"UPtr",0)
        Sleep, 30
        ; Restore the pointer only if it has not already moved elsewhere.
        if (BlueRawSerial = serial && BluePhysicalCursor(cx,cy) && cx=x && cy=y)
            DllCall("SetPhysicalCursorPos", "Int",ox,"Int",oy)
        return true
    } finally {
        if (oldDpi)
            DllCall("User32\SetThreadDpiAwarenessContext", "Ptr",oldDpi,"Ptr")
        Critical, Off
    }
}

BlueToggleNativeFullscreen(hwnd, required, method := "event") {
    global BlueEnabled, AutomationPaused
    ; F11 is a native toggle. Require the expected source state and let
    ; BlueCheck confirm the opposite state before another automatic toggle.
    if (required != "max" && required != "full")
        return false
    Critical, On
    try {
        p := BlueRead(hwnd)
        if (!BlueEnabled || AutomationPaused || !IsObject(p) || p.state != required
            || !WinActive("ahk_id " hwnd) || BlueInputBusy())
            return false
        target := required = "max" ? "full" : "max"
        ; Only the guarded entry retry uses a different delivery route.
        if (method != "event" && !(method = "control" && required = "max"))
            return false
        BlueLog("NATIVE F11 " required " -> " target " method=" method " " BlueDescribe(p)
            . " | " BlueKeyboardFocus(hwnd))
        ; Recheck after logging, immediately before dispatch.
        p := BlueRead(hwnd)
        if (!BlueEnabled || AutomationPaused || !IsObject(p) || p.state != required
            || !WinActive("ahk_id " hwnd) || BlueInputBusy())
            return false
        SendLevel, 0
        SetKeyDelay, 10, 45
        if (method = "control") {
            ; Deliver to the verified Qt main window, not whichever child
            ; control has focus. No activation, cursor motion or extra toggle.
            ControlSend, ahk_parent, {F11}, ahk_id %hwnd%
            failed := ErrorLevel
            BlueLog("ControlSend F11 dispatch ErrorLevel=" failed
                . " (delivery is not confirmation of fullscreen)")
            return !failed
        }
        SendEvent, {F11}
        return true
    } finally {
        Critical, Off
    }
}

; Read-only Win32 keyboard-focus diagnostics. Qt's internal widget focus
; may not be exposed as a separate HWND. Never change focus here.
BlueKeyboardFocus(hwnd) {
    tid := DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "Ptr", 0, "UInt")
    size := 8 + 6*A_PtrSize + 16
    VarSetCapacity(info, size, 0), NumPut(size, info, 0, "UInt")
    if (!tid || !DllCall("GetGUIThreadInfo", "UInt", tid, "Ptr", &info, "Int"))
        return "keyboard focus unavailable"
    active := NumGet(info, 8, "Ptr"), focus := NumGet(info, 8+A_PtrSize, "Ptr")
    flags := NumGet(info, 4, "UInt")
    cls := ""
    if (focus)
        WinGetClass, cls, ahk_id %focus%
    return "active=" Format("0x{:X}",active) " focus=" Format("0x{:X}",focus)
        . " focusClass=" cls " guiFlags=" Format("0x{:X}",flags)
}

; --- One-time native button calibration (saved across script restarts) ---
#If WinActive("ahk_exe HD-Player.exe")
    ^!F9::
        BlueCapture("max", "normal")
    return
    ^!F6::
        BlueToggleEnabled()
    return
#If

BlueCapture(action, required) {
    global BlueEnabled, BluePoints, BlueIni, BlueStates
    hwnd := WinActive("ahk_exe HD-Player.exe")
    p := BlueRead(hwnd)
    if (!IsObject(p) || p.state != required || !BluePhysicalCursor(x,y)) {
        TrayTip, AutoFullScreen Ninja, % "Capture refused: expected " required " state.", 4, 2
        return
    }
    oldDpi := DllCall("User32\SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
    try {
        if (x<p.l || x>=p.r || y<p.t || y>=p.b || !BluePointOnWindow(hwnd,x,y)) {
            TrayTip, AutoFullScreen Ninja, Hover the actual BlueStacks control first., 4, 2
            return
        }
    } finally {
        if (oldDpi)
            DllCall("User32\SetThreadDpiAwarenessContext", "Ptr",oldDpi,"Ptr")
    }
    ; Disarm until the user explicitly enables shortcut automation after capture.
    BlueEnabled := false
    IniWrite, 0, %BlueIni%, NativeControls, ShortcutEnabled
    c := {right:p.r-x, top:y-p.t, w:p.w, h:p.h, dpi:p.dpi}
    if !BluePoints.HasKey(action)
        BluePoints[action] := {}
    layout := c.w "x" c.h "_" c.dpi
    BluePoints[action][layout] := c
    value := c.right "," c.top "," c.w "," c.h "," c.dpi
    section := "Native_" action
    IniWrite, %value%, %BlueIni%, %section%, %layout%
    BlueLog("LEARNED native " action " " value " " BlueDescribe(p))
    TrayTip, AutoFullScreen Ninja, % "Saved " action " button. Automation remains off until Ctrl+Alt+F6.", 4, 1
}

BlueLoadPoints() {
    global BlueIni, BluePoints, BlueEnabled
    count := 0
    BlueLog("INI load: " BlueIni " | exists=" (FileExist(BlueIni) ? 1 : 0))
    for _, key in ["max"] {
        section := "Native_" key
        IniRead, entries, %BlueIni%, %section%
        Loop, Parse, entries, `n, `r
        {
            line := Trim(A_LoopField, " `t`r")
            if RegExMatch(line,"^([0-9]+x[0-9]+_[0-9]+)=([0-9]+),([0-9]+),([0-9]+),([0-9]+),([0-9]+)$",m) {
                if !BluePoints.HasKey(key)
                    BluePoints[key] := {}
                BluePoints[key][m1] := {right:m2+0,top:m3+0,w:m4+0,h:m5+0,dpi:m6+0}
                count += 1
            }
        }
    }
    ; Reuse Maximize calibration, but require explicit opt-in for F11 entry.
    IniRead, enabled, %BlueIni%, NativeControls, ShortcutEnabled, 0
    BlueEnabled := enabled=1 && BluePoints.HasKey("max")
    BlueLog("INI load: ShortcutEnabled=" enabled " | valid max profiles=" count " | effective enabled=" BlueEnabled)
}

BlueToggleEnabled() {
    global BlueEnabled, BluePoints, BlueIni, BlueStates
    if (!BlueEnabled && !BluePoints.HasKey("max")) {
        TrayTip, AutoFullScreen Ninja, Learn the native Maximize button with Ctrl+Alt+F9 first., 5, 2
        return
    }
    BlueEnabled := !BlueEnabled
    for _, s in BlueStates {
        s.blocked := false, s.pending := "", s.settle := TickMs()+1000
        s.entrySource := "", s.entryUnchanged := false
        s.retryUsed := false, s.retrySignature := "", s.reason := ""
    }
    value := BlueEnabled ? 1 : 0
    IniWrite, %value%, %BlueIni%, NativeControls, ShortcutEnabled
    writeFailed := ErrorLevel
    IniRead, saved, %BlueIni%, NativeControls, ShortcutEnabled, MISSING
    BlueLog("BlueStacks native automation enabled=" value " | saved=" saved " | write error=" writeFailed)
    if (writeFailed || saved != value) {
        TrayTip, AutoFullScreen Ninja, Could not save BlueStacks preference. Check INI file permissions., 5, 2
        return
    }
    TrayTip, AutoFullScreen Ninja, % "BlueStacks native automation " (BlueEnabled ? "enabled" : "disabled"), 3, 1
}

BlueManualF11(hwnd) {
    global BlueStates
    if BlueStates.HasKey(hwnd) {
        s := BlueStates[hwnd]
        s.blocked := false, s.pending := "", s.settle := TickMs()+1200
        s.entrySource := "", s.entryUnchanged := false
        s.retryUsed := false, s.retrySignature := "", s.reason := ""
    }
    BlueLog("Manual F11 passed through; observe resulting state | " BlueKeyboardFocus(hwnd))
}

BlueLog(message) {
    global BlueLogPath
    FormatTime, stamp,, yyyy-MM-dd HH:mm:ss
    FileAppend, % stamp " " A_MSec " | " message "`r`n", %BlueLogPath%, UTF-8
}

BlueLogMenu:
    if FileExist(BlueLogPath)
        Run, notepad.exe "%BlueLogPath%"
    else
        TrayTip, AutoFullScreen Ninja, No BlueStacks diagnostic log yet., 3, 1
return

BlueToggleMenu:
    BlueToggleEnabled()
return

;================================================
; MANUAL OVERRIDES - PRESERVE YOUR ORIGINAL SHORTCUTS
;================================================
; F11 keeps the original global pause behavior outside BlueStacks.
; In BlueStacks it is a native manual toggle, with a temporary local settle.
; It does not permanently disable physical-edge handling.
~$F11::
    hwnd := WinActive("ahk_exe HD-Player.exe")
    if (hwnd) {
        BlueManualF11(hwnd)
        return
    }
    Gosub, TogglePauseMenu
return
$+F11::
TogglePauseMenu:
    AutomationPaused := !AutomationPaused
    ResetWindowedEdge()
    EntryBlockedUntil := 0
    ResetEdgeIntent()
    SeenRawSerial := RawSerial
    if (AutomationPaused) {
        Menu, Tray, Check, Pause / resume automation
        Menu, Tray, Tip, AutoFullScreen Ninja (paused)
    } else {
        ; Keep the current window state; wait briefly for a manual F11 transition.
        NextToggleAt := TickMs() + ToggleCooldownMs
        Menu, Tray, Uncheck, Pause / resume automation
        Menu, Tray, Tip, AutoFullScreen Ninja (Neru-friendly)
    }
return
