#SingleInstance Force

; =====================================================================
; EXCLUDED PROGRAMS
; =====================================================================
; The hotkeys below are disabled only while one of these programs is
; the active (focused) window. The script itself stays running.
;
; To exclude another program, add a line using this format:
; GroupAdd, ExcludedPrograms, ahk_exe ProgramName.exe
;
; To remove an exclusion temporarily, put a semicolon (;) at the start
; of its line. Save this file and reload the script after any changes.
; Use Window Spy (from the AutoHotkey tray menu) to find the ahk_exe name.

; Code editors and IDEs
GroupAdd, ExcludedPrograms, ahk_exe Code.exe
GroupAdd, ExcludedPrograms, ahk_exe idea64.exe
GroupAdd, ExcludedPrograms, ahk_exe pycharm64.exe

; Other applications
;GroupAdd, ExcludedPrograms, ahk_exe Anki.exe
;GroupAdd, ExcludedPrograms, ahk_exe Everything.exe
;GroupAdd, ExcludedPrograms, ahk_exe brave.exe

; Android emulators
GroupAdd, ExcludedPrograms, ahk_exe HD-Player.exe     ; BlueStacks
GroupAdd, ExcludedPrograms, ahk_exe MuMuNxDevice.exe  ; MuMu

; Optional exclusions (remove the leading semicolon to enable)
; GroupAdd, ExcludedPrograms, ahk_exe Hyper.exe
; GroupAdd, ExcludedPrograms, ahk_exe wnr.exe


;================================================
; COPY SCRIPT TO StartUp FOLDER FOR AUTORUNNING
; ;put this line near the top of your script:
; FileCreateShortcut, %A_ScriptFullPath%, %A_Startup%\%A_ScriptName%.lnk, %A_ScriptDir%
; ;=============================================

;================================================
; EXTERNAL MONITOR (DELL P2014H)
; Controlled through DDC/CI using ControlMyMonitor.
;
; ControlMyMonitor.exe must be placed in the same
; folder as this AHK script.
;
; The Dell uses VCP Code 10 for brightness.
; Monitor Device Name:
; "\\.\DISPLAY1\Monitor0"
;
; IMPORTANT:
; ChangeBrightness() controls BOTH the notebook
; display and the Dell monitor with the same value.
;================================================
global brightness := 0
ChangeBrightness(brightness)
Sleep, 100
return

ChangeBrightness(value, timeout = 1 )
{
    if ( value >= 100 )
        {
            value := 100
        }
        else if ( value <= 0 )
            {
                value := 0
            }

            global brightness := value

            For property in ComObjGet( "winmgmts:\\.\root\WMI" ).ExecQuery( "SELECT * FROM WmiMonitorBrightnessMethods" )
                property.WmiSetBrightness( timeout, value )

            ;================================================
            ; Set the Dell P2014H brightness via DDC/CI.
            ;
            ; ControlMyMonitor uses VCP Code 10 for
            ; monitor brightness (0-100).
            ;
            ; Run asynchronously so the hotkey remains
            ; responsive. The notebook and Dell commands
            ; are issued immediately one after the other.
            ;================================================
            Run, "%A_ScriptDir%\ControlMyMonitor.exe" /SetValue "\\.\DISPLAY1\Monitor0" 10 %value%,, Hide
}


; =====================================================================
; GLOBAL HOTKEYS (except in excluded programs)
; =====================================================================
; Keep all hotkeys that should respect the exclusion list inside this
; block, before the closing #IfWinNotActive directive.
#IfWinNotActive ahk_group ExcludedPrograms

; Same as Vim Up
;^k::     <===== Conflicting with ClickUp.com search command
^u::
    ChangeBrightness(brightness += 5)
    return

; Same as Vim Down
^j::
    ChangeBrightness(brightness -= 5)
    return


^b::
ChangeBrightness(0)
return

^+b::
ChangeBrightness(100)
return

; End of the conditional block. Hotkeys added after this line are global.
#IfWinNotActive