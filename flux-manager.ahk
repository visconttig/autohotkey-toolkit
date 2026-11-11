
; ============================================================
; flux-manager.ahk
;
; Purpose:
;   Automatically disable F.lux while BlueStacks Player
;   is the active window, and restore it when focus is lost.
;
; Requirements:
;   - AutoHotkey v1.1
;   - F.lux enabled by default at system startup
;   - F.lux toggle shortcut: Alt + End
;
; ============================================================

#Persistent
#SingleInstance Force

;================================================
; ; COPY SCRIPT TO StartUp FOLDER FOR AUTORUNNING
; ;put this line near the top of your script:
; FileCreateShortcut, %A_ScriptFullPath%, %A_Startup%\%A_ScriptName%.lnk, %A_ScriptDir% 
; ;=============================================

; ------------------------------------------------------------
; CONFIGURATION
; ------------------------------------------------------------

; BlueStacks Player executable.
blueStacksWindow := "ahk_exe HD-Player.exe"

; How frequently to check the active window (milliseconds).
checkInterval := 500

; ------------------------------------------------------------
; STATE MANAGEMENT
; ------------------------------------------------------------

; We assume F.lux starts enabled.
; Therefore, its disabled state initially is FALSE.
fluxIsDisabled := false

; Start monitoring.
SetTimer, CheckActiveWindow, %checkInterval%

return


; ============================================================
; MONITORING
; ============================================================

CheckActiveWindow:

    ; Check whether BlueStacks currently has window focus.
    blueStacksIsActive := WinActive(blueStacksWindow) ? true : false

    ; --------------------------------------------------------
    ; BLUE STACKS ACTIVE -> DISABLE F.LUX
    ; --------------------------------------------------------

    if (blueStacksIsActive && !fluxIsDisabled)
    {
        SendInput, !{End}
        fluxIsDisabled := true
    }

    ; --------------------------------------------------------
    ; BLUE STACKS INACTIVE -> ENABLE F.LUX
    ; --------------------------------------------------------

    else if (!blueStacksIsActive && fluxIsDisabled)
    {
        SendInput, !{End}
        fluxIsDisabled := false
    }

return


; ============================================================
; CLEANUP
; ============================================================

; If the script exits while F.lux is disabled,
; attempt to restore its enabled state.

OnExit, RestoreFluxOnExit

RestoreFluxOnExit:

    if (fluxIsDisabled)
    {
        SendInput, !{End}
        fluxIsDisabled := false
    }

return
