#NoEnv
SendMode Input
SetWorkingDir %A_ScriptDir%
#SingleInstance Force

; Application groups
GroupAdd, IDEs, ahk_exe Code.exe
GroupAdd, IDEs, ahk_exe pycharm64.exe

; Global hotkeys
LControl & RAlt::Alt

; IDE-specific hotkeys
#IfWinActive ahk_group IDEs

F3::
    SendInput ^k
    Sleep 100
    SendInput z
    return

#IfWinActive

; Remaining global hotkeys
CapsLock::BackSpace

$Backspace::
    return