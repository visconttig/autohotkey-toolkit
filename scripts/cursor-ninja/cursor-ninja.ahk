; Cursor Ninja | AutoHotkey v1.1.33+ | Windows
; v3 experimental: optional 1-pixel hover shield, then park and hide.
; The pad is not click-through while armed; a low-level hook releases it
; before forwarding mouse input. First-event delivery is not guaranteed.
; Disable PowerToys Auto Hide Cursor before use.
; Emergency restore + pause: Ctrl+Alt+Shift+F12.
; Forced termination may require cursor-ninja-restore.ahk or signing out.
#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#Persistent
#InstallMouseHook
SetBatchLines, -1

; ========================== CUSTOM SETTINGS ==========================
IdleMs := 2000       ; Mouse inactivity before parking (milliseconds).
CheckMs := 100       ; Polling interval while visible (milliseconds).
HideAfterPark := true ; false = original parking-only behavior.
HiddenCheckMs := 25  ; Faster polling while invisible (milliseconds).
HoverShield := true  ; Experimental: neutral parking pad under the cursor.
ShieldExe := "Code.exe" ; Only shield this app. Empty = all apps (not recommended initially).
; =====================================================================

Enabled := true
HavePosition := false
CursorsHidden := false ; Also true if only some shapes were replaced.
RestorePending := false
LastX := 0, LastY := 0, LastActivity := A_TickCount
PadHwnd := 0, PadHook := 0, PadCallback := 0
PadArmed := false, PadWakePending := false, PadX := 0, PadY := 0
OnExit("CleanupOnExit")
Menu, Tray, NoStandard ; Avoid the built-in Pause Script (which stops timers).
Menu, Tray, Tip, Cursor Ninja - enabled
Menu, Tray, Add, Enable cursor parking, ToggleParking
Menu, Tray, Check, Enable cursor parking
Menu, Tray, Add, Restore cursor and pause, EmergencyRestore
Menu, Tray, Add, Toggle Zen hover shield, ToggleShield
if (HoverShield && InitPad())
    Menu, Tray, Check, Toggle Zen hover shield
else
    HoverShield := false
Menu, Tray, Add, Exit, QuitNinja
SetTimer, CheckCursor, %CheckMs%
return

CheckCursor:
    Critical
    ; Low-level hook only releases the pad; the timer restores cursor shapes.
    if (PadWakePending) {
        PadWakePending := false
        ReleasePad()
        RestoreCursors()
        HavePosition := false
        LastActivity := A_TickCount
        return
    }
    ; A failed restore must be retried even when automation is paused.
    if (RestorePending) {
        RestoreCursors()
        return
    }
    if (!Enabled)
        return

    VarSetCapacity(pt, 8, 0)
    if !DllCall("User32\GetCursorPos", "Ptr", &pt, "Int") {
        if (CursorsHidden)
            RestoreCursors()
        return
    }
    x := NumGet(pt, 0, "Int"), y := NumGet(pt, 4, "Int")
    now := A_TickCount

    ; Wake on physical mouse activity OR any observed coordinate change,
    ; including Neru's synthetic movement. Do not move the cursor on wake.
    if (CursorsHidden) {
        if (x != LastX || y != LastY || A_TimeIdleMouse < IdleMs || MouseButtonHeld()) {
            RestoreCursors()
            LastX := x, LastY := y, LastActivity := now
        }
        return
    }

    ; Track ALL observed position changes, including Neru's synthetic moves.
    ; Physical clicks and wheel activity are covered by A_TimeIdleMouse.
    if (!HavePosition || x != LastX || y != LastY) {
        HavePosition := true
        LastX := x, LastY := y, LastActivity := now
        return
    }

    ; Do not park during either physical or synthetic button holds.
    if MouseButtonHeld() {
        LastActivity := now
        return
    }
    if (A_TimeIdleMouse < IdleMs || ((now - LastActivity) & 0xFFFFFFFF) < IdleMs)
        return

    ; Use the monitor containing the pointer, not the primary screen.
    hMon := DllCall("User32\MonitorFromPoint", "Int64", NumGet(pt, 0, "Int64")
        , "UInt", 2, "Ptr")
    VarSetCapacity(mi, 40, 0)
    NumPut(40, mi, 0, "UInt")
    if (!hMon || !DllCall("User32\GetMonitorInfoW", "Ptr", hMon, "Ptr", &mi, "Int"))
        return

    top := NumGet(mi, 8, "Int")
    right := NumGet(mi, 12, "Int")
    bottom := NumGet(mi, 16, "Int")
    parkX := right - 1
    parkY := top + Floor((bottom - top) / 2)

    ; Respect applications that confine the cursor (e.g. games).
    VarSetCapacity(clip, 16, 0)
    if !DllCall("User32\GetClipCursor", "Ptr", &clip, "Int")
        return
    if (parkX < NumGet(clip, 0, "Int") || parkX >= NumGet(clip, 8, "Int")
        || parkY < NumGet(clip, 4, "Int") || parkY >= NumGet(clip, 12, "Int"))
        return

    ; Recheck before moving, in case the user or another script just moved it.
    if (MouseButtonHeld() || A_TimeIdleMouse < IdleMs)
        return
    if !DllCall("User32\GetCursorPos", "Ptr", &pt, "Int")
        return
    if (NumGet(pt, 0, "Int") != x || NumGet(pt, 4, "Int") != y)
        return

    ; Put the tiny neutral window at the destination BEFORE moving so VS Code
    ; need not receive the parking mouse move. Only while stealth is enabled.
    if (HideAfterPark && HoverShield)
        ArmPad(parkX, parkY)
    ; Recheck after window setup. Never park over fresh user input.
    if (PadWakePending || MouseButtonHeld() || A_TimeIdleMouse < IdleMs
        || !DllCall("User32\GetCursorPos", "Ptr", &pt, "Int")
        || NumGet(pt, 0, "Int") != x || NumGet(pt, 4, "Int") != y) {
        ReleasePad()
        return
    }

    ; Preserve original parking behavior. If already parked, skip movement.
    if (x != parkX || y != parkY) {
        LastActivity := A_TickCount
        if !DllCall("User32\SetCursorPos", "Int", parkX, "Int", parkY, "Int") {
            ReleasePad()
            return
        }
        LastX := parkX, LastY := parkY
    }

    ; Hide ONLY after reading back the actual parking coordinates.
    if (!HideAfterPark || PadWakePending || !StillParked(parkX, parkY)) {
        ReleasePad()
        return
    }
    if (!HideSystemCursors()) {
        ReleasePad()
        ; Fall back to the working parking-only mode for this run.
        HideAfterPark := false
        Menu, Tray, Tip, Cursor Ninja - parking only (hide failed)
        return
    }
    ; Catch movement that occurred during cursor replacement.
    if (PadWakePending || !StillParked(parkX, parkY)) {
        RestoreCursors()
        HavePosition := false
    }
return

ToggleParking:
    Critical
    Enabled := !Enabled
    HavePosition := false
    if (Enabled) {
        Menu, Tray, Check, Enable cursor parking
        Menu, Tray, Tip, Cursor Ninja - enabled
    } else {
        RestoreCursors()
        Menu, Tray, Uncheck, Enable cursor parking
        Menu, Tray, Tip, Cursor Ninja - paused
    }
return

; Keyboard escape works even when the pointer is completely invisible.
^!+F12::
EmergencyRestore:
    Critical
    Enabled := false
    HavePosition := false
    RestoreCursors(true)
    Menu, Tray, Uncheck, Enable cursor parking
    Menu, Tray, Tip, Cursor Ninja - paused (emergency restore)
return

ToggleShield:
    Critical
    if (HoverShield) {
        HoverShield := false
        ReleasePad()
        RestoreCursors()
        Menu, Tray, Uncheck, Toggle Zen hover shield
    } else if (InitPad()) {
        HoverShield := true
        Menu, Tray, Check, Toggle Zen hover shield
    }
    HavePosition := false
return

QuitNinja:
    ExitApp
return

StillParked(x, y) {
    global IdleMs
    VarSetCapacity(p, 8, 0)
    return (!MouseButtonHeld() && A_TimeIdleMouse >= IdleMs
        && DllCall("User32\GetCursorPos", "Ptr", &p, "Int")
        && NumGet(p, 0, "Int") = x && NumGet(p, 4, "Int") = y)
}

HideSystemCursors() {
    global CursorsHidden, HiddenCheckMs
    ; Microsoft-documented OCR system cursor IDs (not app-owned cursors).
    static ids := [32512, 32513, 32514, 32515, 32516, 32642, 32643
        , 32644, 32645, 32646, 32648, 32649, 32650]
    w := DllCall("User32\GetSystemMetrics", "Int", 13, "Int")
    h := DllCall("User32\GetSystemMetrics", "Int", 14, "Int")
    if (w <= 0 || h <= 0)
        return false
    ; Monochrome bitmap rows are WORD aligned. AND=1, XOR=0 is transparent.
    bytes := ((w + 15) // 16) * 2 * h
    VarSetCapacity(andMask, bytes, 0xFF)
    VarSetCapacity(xorMask, bytes, 0)
    for _, id in ids {
        ; SetSystemCursor consumes the handle; create a fresh one each time.
        hc := DllCall("User32\CreateCursor", "Ptr", 0, "Int", 0, "Int", 0
            , "Int", w, "Int", h, "Ptr", &andMask, "Ptr", &xorMask, "Ptr")
        if (!hc) {
            RestoreCursors()
            return false
        }
        CursorsHidden := true ; Arm cleanup BEFORE the first system change.
        if !DllCall("User32\SetSystemCursor", "Ptr", hc, "UInt", id, "Int") {
            DllCall("User32\DestroyCursor", "Ptr", hc)
            RestoreCursors()
            return false
        }
    }
    SetTimer, CheckCursor, %HiddenCheckMs%
    return true
}

RestoreCursors(force := false) {
    global CursorsHidden, RestorePending, CheckMs
    ReleasePad()
    if (!CursorsHidden && !RestorePending && !force)
        return true
    ; SPI_SETCURSORS = 0x57: reload current configured scheme, no registry write.
    if DllCall("User32\SystemParametersInfoW", "UInt", 0x57, "UInt", 0
        , "Ptr", 0, "UInt", 0, "Int") {
        CursorsHidden := false
        RestorePending := false
        SetTimer, CheckCursor, %CheckMs%
        return true
    }
    RestorePending := true
    SetTimer, CheckCursor, 250 ; retry without repeatedly hammering User32
    return false
}

CleanupOnExit(reason, code) {
    global PadHook, PadHwnd, PadCallback
    ReleasePad()
    RestoreCursors()
    if (PadHook)
        DllCall("User32\UnhookWindowsHookEx", "Ptr", PadHook, "Int")
    ; Keep callback memory valid until process exit, even if unhook fails.
    if (PadHwnd)
        Gui, ParkPad:Destroy
    return 0
}


MouseButtonHeld() {
    for _, button in ["LButton", "RButton", "MButton", "XButton1", "XButton2"] {
        if (GetKeyState(button, "P") || GetKeyState(button))
            return true
    }
    return false
}


; ======================== EXPERIMENTAL HOVER SHIELD ===================
InitPad() {
    global PadHwnd, PadHook, PadCallback
    if (PadHook && PadHwnd)
        return true
    ; WS_EX_NOACTIVATE | WS_EX_LAYERED. Deliberately NOT WS_EX_TRANSPARENT.
    Gui, ParkPad:New, +AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080000 +HwndPadHwnd
    Gui, ParkPad:Color, 000000
    Gui, ParkPad:Show, Hide w1 h1, Cursor Ninja parking pad
    ; Alpha 1/255: zero alpha would be click-through and would not block hover.
    if !DllCall("User32\SetLayeredWindowAttributes", "Ptr", PadHwnd, "UInt", 0
        , "UChar", 1, "UInt", 2, "Int") {
        Gui, ParkPad:Destroy
        PadHwnd := 0
        return false
    }
    OnMessage(0x21, "PadMouseActivate") ; WM_MOUSEACTIVATE
    if (!PadCallback)
        PadCallback := RegisterCallback("PadMouseHook", "Fast", 3)
    if (PadCallback)
        PadHook := DllCall("User32\SetWindowsHookExW", "Int", 14, "Ptr", PadCallback
            , "Ptr", DllCall("Kernel32\GetModuleHandleW", "Ptr", 0, "Ptr")
            , "UInt", 0, "Ptr")
    if (!PadHook) {
        Gui, ParkPad:Destroy
        PadHwnd := 0
        return false
    }
    return true
}

ArmPad(x, y) {
    global PadHwnd, PadHook, PadArmed, PadWakePending, PadX, PadY, ShieldExe
    if (!PadHook || !PadHwnd || PadWakePending)
        return false
    ; Scope to the window actually at the parking coordinates, not just focus.
    VarSetCapacity(p, 8, 0)
    NumPut(x, p, 0, "Int"), NumPut(y, p, 4, "Int")
    target := DllCall("User32\WindowFromPoint", "Int64", NumGet(p, 0, "Int64"), "Ptr")
    if (!target)
        return false
    root := DllCall("User32\GetAncestor", "Ptr", target, "UInt", 2, "Ptr")
    if (!root)
        return false
    WinGet, exe, ProcessName, ahk_id %root%
    if (ShieldExe != "" && exe != ShieldExe)
        return false
    PadX := x, PadY := y, PadArmed := true
    ; HWND_TOPMOST, SWP_SHOWWINDOW | SWP_NOACTIVATE. Exactly one pixel.
    if !DllCall("User32\SetWindowPos", "Ptr", PadHwnd, "Ptr", -1
        , "Int", x, "Int", y, "Int", 1, "Int", 1, "UInt", 0x50, "Int") {
        ReleasePad()
        return false
    }
    ; Fail closed if another window covers the pad, or its size/position is wrong.
    VarSetCapacity(r, 16, 0)
    if (!PadArmed || !DllCall("User32\GetWindowRect", "Ptr", PadHwnd, "Ptr", &r, "Int")
        || NumGet(r, 0, "Int") != x || NumGet(r, 4, "Int") != y
        || NumGet(r, 8, "Int") != x+1 || NumGet(r, 12, "Int") != y+1
        || DllCall("User32\WindowFromPoint", "Int64", NumGet(p, 0, "Int64"), "Ptr") != PadHwnd) {
        ReleasePad()
        return false
    }
    return true
}

ReleasePad() {
    global PadHwnd, PadArmed
    PadArmed := false
    if (PadHwnd)
        DllCall("User32\ShowWindow", "Ptr", PadHwnd, "Int", 0)
}

PadMouseActivate(wParam, lParam, msg, hwnd) {
    global PadHwnd
    if (hwnd = PadHwnd)
        return 3 ; MA_NOACTIVATE, do not request keyboard focus
}

PadMouseHook(nCode, wParam, lParam) {
    global PadArmed, PadWakePending, PadX, PadY, PadHwnd
    ; WH_MOUSE_LL runs before the event is posted to its destination queue.
    ; Never block, replay or inject input. Release for synthetic events too.
    ; Keep this callback short to avoid the Windows low-level hook timeout.
    if (nCode = 0 && PadArmed) {
        if (wParam != 0x200 || NumGet(lParam+0, 0, "Int") != PadX
            || NumGet(lParam+0, 4, "Int") != PadY) {
            PadArmed := false
            PadWakePending := true
            DllCall("User32\ShowWindow", "Ptr", PadHwnd, "Int", 0)
        }
    }
    return DllCall("User32\CallNextHookEx", "Ptr", 0, "Int", nCode
        , "Ptr", wParam, "Ptr", lParam, "Ptr")
}
