#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#Persistent
; Run as a standalone script. No SendMode, remaps, hooks or input injection.

; ===== User settings =====
; Position: center of the icon, as a percentage of the primary screen.
; X: 0 = left, 50 = center, 100 = right.
; Y: 0 = top, 50 = middle, 100 = bottom.
PositionX := 3
PositionY := 65

; Appearance and timing
Size := 56 ; icon size (logical pixels)
FontSize := 27 ; font size (points)
FontName := "Segoe UI"
Background := "25282E"
OnColor := "89C2FF"
OffColor := "B0B5BE"
Alpha := 235 ; opacity, 0-255
CornerSize := 20 ; rounded corner diameter (logical pixels)
EnableOverlay := true ; false = polling-only diagnostic (no GUI created)
PersistWhileOn := true ; keep the uppercase indicator visible while Caps Lock is ON
ShowOnStartup := false ; true = show persistent ON indicator if Caps Lock is already ON at launch
AlertMs := 800 ; visibility duration for OFF, and for ON when persistence is disabled
PollMs := 75 ; toggle-state polling interval
OnGlyph := "A"
OffGlyph := "a"

; ===== Internal setup =====
CapsHwnd := 0
PreviousState := GetKeyState("CapsLock", "T")
CurrentState := PreviousState

; No GUI is created at startup unless explicitly requested and Caps Lock is ON.
if (EnableOverlay && ShowOnStartup && PersistWhileOn && CurrentState)
    Gosub, ShowCapsOSD

SetTimer, WatchCapsLock, %PollMs%
return

BuildCapsOSD:
    Scale := A_ScreenDPI / 96
    Pixels := Round(Size * Scale)
    Radius := Round(CornerSize * Scale)

    ; Build the overlay on demand, without showing or activating it.
    ; Disabled window: cannot receive user keyboard or mouse input.
    ; EX styles: NOACTIVATE (0x08000000), LAYERED (0x80000),
    ; TRANSPARENT (0x20) for mouse click-through.
    Gui, CapsOSD:New, +AlwaysOnTop -Caption +ToolWindow +Disabled +E0x08080020 +HwndCapsHwnd
    Gui, CapsOSD:Margin, 0, 0
    Gui, CapsOSD:Color, %Background%

    ; ON state: uppercase, blue.
    Gui, CapsOSD:Font, s%FontSize% w600 c%OnColor%, %FontName%
    Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOnGlyph Hidden, %OnGlyph%

    ; OFF state: lowercase, muted gray.
    Gui, CapsOSD:Font, s%FontSize% w600 c%OffColor%, %FontName%
    Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOffGlyph Hidden, %OffGlyph%

    ; Size the window without showing it: NOZORDER | NOACTIVATE | HIDEWINDOW | NOMOVE.
    DllCall("User32\SetWindowPos", "Ptr", CapsHwnd, "Ptr", 0
        , "Int", 0, "Int", 0, "Int", Pixels, "Int", Pixels, "UInt", 0x96)

    ; Round the corners. Windows owns the region after success.
    Rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0
        , "Int", Pixels, "Int", Pixels, "Int", Radius, "Int", Radius, "Ptr")
    if (Rgn && !DllCall("SetWindowRgn", "Ptr", CapsHwnd, "Ptr", Rgn, "Int", 0))
        DllCall("DeleteObject", "Ptr", Rgn)
    DllCall("SetLayeredWindowAttributes", "Ptr", CapsHwnd, "UInt", 0
        , "UChar", Alpha, "UInt", 2)

return

WatchCapsLock:
    Critical
    CurrentState := GetKeyState("CapsLock", "T")
    if (CurrentState = PreviousState)
        return
    PreviousState := CurrentState
    if (EnableOverlay)
        Gosub, ShowCapsOSD
return

ShowCapsOSD:
    if (!CapsHwnd)
        Gosub, BuildCapsOSD

    ; Cancel any pending hide from the previous state.
    SetTimer, HideCapsOSD, Off

    if (CurrentState) {
        GuiControl, CapsOSD:Hide, CapsOffGlyph
        GuiControl, CapsOSD:Show, CapsOnGlyph
    } else {
        GuiControl, CapsOSD:Hide, CapsOnGlyph
        GuiControl, CapsOSD:Show, CapsOffGlyph
    }

    ; Position relative to the primary monitor, with the icon centered
    ; on the requested percentage. Clamp to keep it fully on-screen.
    SysGet, Primary, MonitorPrimary
    SysGet, Screen, Monitor, %Primary%
    X := Round(ScreenLeft + (ScreenRight - ScreenLeft) * PositionX / 100 - Pixels / 2)
    Y := Round(ScreenTop + (ScreenBottom - ScreenTop) * PositionY / 100 - Pixels / 2)
    X := Max(ScreenLeft, Min(X, ScreenRight - Pixels))
    Y := Max(ScreenTop, Min(Y, ScreenBottom - Pixels))

    ; HWND_TOPMOST; NOACTIVATE | SHOWWINDOW. Explicitly size on every show.
    DllCall("User32\SetWindowPos", "Ptr", CapsHwnd, "Ptr", -1
        , "Int", X, "Int", Y, "Int", Pixels, "Int", Pixels, "UInt", 0x50)

    ; ON stays visible when persistence is enabled.
    ; OFF always gets its normal temporary alert.
    if (!PersistWhileOn || !CurrentState)
        SetTimer, HideCapsOSD, % -AlertMs
return

HideCapsOSD:
    Critical
    if (!CapsHwnd || (PersistWhileOn && PreviousState))
        return
    ; NOSIZE | NOMOVE | NOZORDER | NOACTIVATE | HIDEWINDOW.
    DllCall("User32\SetWindowPos", "Ptr", CapsHwnd, "Ptr", 0
        , "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x97)
return
