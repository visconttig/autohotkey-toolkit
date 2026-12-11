#NoEnv
SendMode Input
SetWorkingDir %A_ScriptDir%

#SingleInstance Force
; UI Access can keep overlays above immersive fullscreen windows.
; Preserve the existing admin fallback when UI Access is not active.
SetBatchLines, -1

; ===== User settings =====
; Position: center of the icon, as a percentage of the primary screen.
; X: 0 = left, 50 = center, 100 = right.
; Y: 0 = top, 50 = middle, 100 = bottom.
PositionX := 20
PositionY := 25

; Appearance and timing
Size := 56 ; icon size (logical pixels)
FontSize := 27 ; font size (points)
FontName := "Segoe UI"
Background := "25282E"
OnColor := "89C2FF"
OffColor := "B0B5BE"
Alpha := 235 ; opacity, 0-255
CornerSize := 20 ; rounded corner diameter (logical pixels)
AlertMs := 800 ; visibility duration
PollMs := 75 ; toggle-state polling interval
OnGlyph := "A"
OffGlyph := "a"

; ===== Internal setup =====
Scale := A_ScreenDPI / 96
Pixels := Round(Size * Scale)
Radius := Round(CornerSize * Scale)

; Build the overlay once, without showing or activating it.
; EX styles: NOACTIVATE (0x08000000), LAYERED (0x80000),
; TRANSPARENT (0x20) for mouse click-through.
Gui, CapsOSD:New, +AlwaysOnTop -Caption +ToolWindow +E0x08080020 +HwndCapsHwnd
Gui, CapsOSD:Margin, 0, 0
Gui, CapsOSD:Color, %Background%

; ON state: uppercase, blue.
Gui, CapsOSD:Font, s%FontSize% w600 c%OnColor%, %FontName%
Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOnGlyph, %OnGlyph%

; OFF state: lowercase, muted gray.
Gui, CapsOSD:Font, s%FontSize% w600 c%OffColor%, %FontName%
Gui, CapsOSD:Add, Text, x0 y0 w%Size% h%Size% Center +0x200 vCapsOffGlyph Hidden, %OffGlyph%

Gui, CapsOSD:Show, Hide w%Size% h%Size%

; Round the corners. Windows owns the region after success.
Rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0
    , "Int", Pixels, "Int", Pixels, "Int", Radius, "Int", Radius, "Ptr")
if (Rgn && !DllCall("SetWindowRgn", "Ptr", CapsHwnd, "Ptr", Rgn, "Int", 1))
    DllCall("DeleteObject", "Ptr", Rgn)
DllCall("SetLayeredWindowAttributes", "Ptr", CapsHwnd, "UInt", 0
    , "UChar", Alpha, "UInt", 2)

; Observe the toggle state, not the physical key.
PreviousState := GetKeyState("CapsLock", "T")
SetTimer, WatchCapsLock, %PollMs%
return

WatchCapsLock:
    Critical
    CurrentState := GetKeyState("CapsLock", "T")
    if (CurrentState = PreviousState)
        return
    PreviousState := CurrentState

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
    DllCall("SetWindowPos", "Ptr", CapsHwnd, "Ptr", -1
        , "Int", X, "Int", Y, "Int", 0, "Int", 0, "UInt", 0x51)

    ; Restart the one-shot hide timer on every transition.
    SetTimer, HideCapsOSD, % -AlertMs
return

HideCapsOSD:
    Gui, CapsOSD:Hide
return
