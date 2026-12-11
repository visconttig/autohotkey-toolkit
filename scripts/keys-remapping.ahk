#NoEnv
SendMode Input
SetWorkingDir %A_ScriptDir%
#SingleInstance Force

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

;–––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––
; Double-tap Shift to **toggle CapsLock**
;–––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––
~Shift Up::
    ; only trigger if the *previous* Up was also Shift Up
    ; and happened under 500 ms ago, with no other modifiers
    if (A_PriorHotkey = "~Shift Up"
        && A_TimeSincePriorHotkey < 500
        && !GetKeyState("Ctrl","P")
        && !GetKeyState("Alt","P")
        && !GetKeyState("LWin","P")
        && !GetKeyState("RWin","P"))
        {
            ;IsCapsLockOn := GetKeyState("CapsLock", "T")
            IsCapsLockOn := GetCapsLockState()
            if(IsCapsLockOn != 0){
                SetCapsLockState, Off
            } else {
                SetCapsLockState, On
            }
         } 
        
        Return
        ; }}}


        GetCapsLockState(){
            return GetKeyState("CapsLock", "T")
        }



