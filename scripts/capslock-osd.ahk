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
Size      := 56       ; icon size (logical pixels)
FontSize  := 27       ; font size (points)
FontName  := "Segoe UI"
Background := "25282E"
OnColor    := "89C2FF"
OffColor   := "B0B5BE"
Alpha      := 235      ; opacity, 0-255
CornerSize := 20      ; rounded corner diameter (logical pixels)
EnableOverlay := true  ; false = polling-only diagnostic (no GUI created)
PersistWhileOn := true ; keep the uppercase indicator visible while Caps Lock is ON
AlertMs    := 800      ; visibility duration for OFF, and for ON when persistence is disabled
PollMs     := 75       ; toggle-state polling interval
OnGlyph    := "A"
OffGlyph   := "a"

; ===== Internal setup =====
if (EnableOverlay) {
    Scale  := A_ScreenDPI / 96
    Pixels := Round(Size * Scale)
    Radius := Round(CornerSize * Scale)

    ; Build the overlay once, without showing or activating it.
    ; Disabled window: cannot receive user keyboard or mouse input.
    ; EX styles: NOACTIVATE (0x08000000), LAYERED (0x80000),
    ; TRANSPARENT (0x20) for mouse click-through.
    Gui, CapsOSD:New, +AlwaysOnTop -Caption +ToolWindow +Disabled +E0x08080020 +HwndCapsHwnd
    Gui, CapsOSD:Margin, 0, 0
    Gui, CapsOSD:Color, %Background%

    ; ON state: uppercase, blue.
    Gui, CapsOSD:Font, s%FontSize% w600 c%OnColor%, %FontName%
    Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOnGlyph, %OnGlyph%

    ; OFF state: lowercase, muted gray.
    Gui, CapsOSD:Font, s%FontSize% w600 c%OffColor%, %FontName%
    Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOffGlyph Hidden, %OffGlyph%

    Gui, CapsOSD:Show, Hide NA w%Size% h%Size%

    ; Round the corners. Windows owns the region after success.
    Rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0
        , "Int", Pixels, "Int", Pixels, "Int", Radius, "Int", Radius, "Ptr")
    if (Rgn && !DllCall("SetWindowRgn", "Ptr", CapsHwnd, "Ptr", Rgn, "Int", 1))
        DllCall("DeleteObject", "Ptr", Rgn)
    DllCall("SetLayeredWindowAttributes", "Ptr", CapsHwnd, "UInt", 0
        , "UChar", Alpha, "UInt", 2)

}

; Observe the toggle state, not the physical key.
PreviousState := GetKeyState("CapsLock", "T")
CurrentState := PreviousState

; Show immediately at startup only if persistence is enabled and Caps Lock is ON.
if (EnableOverlay && PersistWhileOn && CurrentState)
    Gosub, ShowCapsOSD

SetTimer, WatchCapsLock, %PollMs%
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

    ; HWND_TOPMOST; NOSIZE | NOACTIVATE | SHOWWINDOW.
    DllCall("User32\SetWindowPos", "Ptr", CapsHwnd, "Ptr", -1
        , "Int", X, "Int", Y, "Int", 0, "Int", 0, "UInt", 0x51)

    ; ON stays visible when persistence is enabled.
    ; OFF always gets its normal temporary alert.
    if (!PersistWhileOn || !CurrentState)
        SetTimer, HideCapsOSD, % -AlertMs
return

HideCapsOSD:
    Critical
    if (PersistWhileOn && PreviousState)
        return
    ; NOSIZE | NOMOVE | NOZORDER | NOACTIVATE | HIDEWINDOW.
    DllCall("User32\SetWindowPos", "Ptr", CapsHwnd, "Ptr", 0
        , "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x97)
return
