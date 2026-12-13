#NoEnv
SendMode Input
SetWorkingDir %A_ScriptDir%
#SingleInstance Force
#InstallKeybdHook
#InstallMouseHook

; Application groups
GroupAdd, IDEs, ahk_exe Code.exe
GroupAdd, IDEs, ahk_exe pycharm64.exe


; IDE-specific hotkeys
#IfWinActive ahk_group IDEs

F3::
    SendInput ^k
    Sleep 100
    SendInput z
    return

#IfWinActive





; Remap Mayus (Lock-key) to Backspace
CapsLock::BackSpace
; Remap bakcspace 
$Backspace::
    return

; Double-tap either Shift key to toggle CapsLock.
; A tap must be short and must not be part of a combination.
~*LShift::
    ShiftTap("LShift", true)
    return

~*RShift::
    ShiftTap("RShift", true)
    return

~*LShift Up::
    ShiftTap("LShift", false)
    return

~*RShift Up::
    ShiftTap("RShift", false)
    return

ShiftTap(key, isDown) {
    static pressedKey := "", downAt := 0, valid := false
    static lastTapAt := 0, lastTapKey := ""
    static maxHold := 250, doubleTapWindow := 500

    Critical
    now := A_TickCount
    prior := A_PriorKey
    otherShift := (key = "LShift" ? "RShift" : "LShift")

    if (isDown) {
        ; Ignore repeated down events while the same key is held.
        if (pressedKey = key)
            return

        ; Overlapping Shift presses are not taps.
        if (pressedKey != "") {
            valid := false
            lastTapAt := 0
            return
        }

        ; An intervening physical key breaks the double-tap sequence.
        if (prior != lastTapKey)
            lastTapAt := 0

        pressedKey := key
        downAt := now
        valid := !GetKeyState("Ctrl", "P")
              && !GetKeyState("Alt", "P")
              && !GetKeyState("LWin", "P")
              && !GetKeyState("RWin", "P")
              && !GetKeyState(otherShift, "P")
        return
    }

    if (pressedKey != key)
        return

    pressedKey := ""

    ; Reject holds, shortcuts and mouse combinations.
    if (!valid || now - downAt > maxHold || prior != key
        || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P")
        || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")
        || GetKeyState(otherShift, "P")) {
        lastTapAt := 0
        return
    }

    if (lastTapAt && now - lastTapAt < doubleTapWindow) {
        SetCapsLockState, % (GetCapsLockState() ? "Off" : "On")
        lastTapAt := 0
    } else {
        lastTapAt := now
        lastTapKey := key
    }
}

GetCapsLockState() {
    return GetKeyState("CapsLock", "T")
}
