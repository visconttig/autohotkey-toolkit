#SingleInstance Force

GroupAdd, programs, ahk_exe Code.exe
GroupAdd, programs, ahk_exe idea64.exe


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

; Same as Vim Up
;^k::     <===== Conflicting with ClickUp.com search command
^u::
    ChangeBrightness(brightness += 5)
    return

; Same as Vim Down
^j::
    ChangeBrightness(brightness -= 5)
    return


#IfWinNotActive ahk_group programs
^b::
ChangeBrightness(0)
return

^+b::
ChangeBrightness(100)
return
