#Persistent
#SingleInstance Force
#Warn
SendMode Input

; =====================================================================
; WINDOW GROUPS
; =====================================================================

; Code editors and IDEs
GroupAdd, ExcludedPrograms, ahk_exe Code.exe
GroupAdd, ExcludedPrograms, ahk_exe idea64.exe
GroupAdd, ExcludedPrograms, ahk_exe pycharm64.exe

; Other applications
GroupAdd, ExcludedPrograms, ahk_exe Anki.exe
GroupAdd, ExcludedPrograms, ahk_exe Everything.exe

; Android emulators belong to both groups.
for _, exe in ["HD-Player.exe", "MuMuNxDevice.exe"] {
    GroupAdd, AndroidEmulators, ahk_exe %exe%
    GroupAdd, ExcludedPrograms, ahk_exe %exe%
}

return ; End of startup setup.

; =====================================================================
; GLOBAL HOTKEYS
; =====================================================================

; Launch Fluent Search
^+i::Run, C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Fluent Search\Fluent Search.lnk


; =====================================================================
; ANDROID EMULATOR HOTKEYS
; =====================================================================

#IfWinActive ahk_group AndroidEmulators

; Toggle Windows Live Captions
^+l::
    if (captionHwnd := WinExist("ahk_exe LiveCaptions.exe"))
        WinClose, ahk_id %captionHwnd%
    else
        SendInput, #^l
return

#IfWinActive

; =====================================================================
; GLOBAL HOTKEYS (except in excluded programs)
; =====================================================================

#IfWinNotActive ahk_group ExcludedPrograms

; Launch Anki
^+a::Run, C:\Users\visco\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Anki.lnk

; Launch Oxford Learner's Dictionary (fallback)
^+l::Run, https://www.oxfordlearnersdictionaries.com/

; Open RAE
^+r::Run, https://dle.rae.es/

; Launch PDF reader
^+o::Run, C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Sioyek.lnk

#IfWinNotActive

