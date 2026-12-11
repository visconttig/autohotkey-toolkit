#Persistent
#SingleInstance Force
#Warn  ; Enable warnings to assist with detecting common errors.
SendMode Input ; Recommended for new scripts due to its superior speed and reliability.

; =====================================================================
; EXCLUDED PROGRAMS
; =====================================================================
; The hotkeys below are disabled only while one of these programs is
; the active (focused) window. The script itself stays running.

; Code editors and IDEs
GroupAdd, ExcludedPrograms, ahk_exe Code.exe
GroupAdd, ExcludedPrograms, ahk_exe idea64.exe
GroupAdd, ExcludedPrograms, ahk_exe pycharm64.exe

; Other applications
GroupAdd, ExcludedPrograms, ahk_exe Anki.exe
GroupAdd, ExcludedPrograms, ahk_exe Everything.exe
;GroupAdd, ExcludedPrograms, ahk_exe brave.exe

; Android emulators
; Using CTRL+SHIFT+L for Live Captions in emulator ⚠️
GroupAdd, ExcludedPrograms, ahk_exe HD-Player.exe     ; BlueStacks
;GroupAdd, ExcludedPrograms, ahk_exe MuMuNxDevice.exe  ; MuMu

; Optional exclusions (remove the leading semicolon to enable)
; GroupAdd, ExcludedPrograms, ahk_exe Hyper.exe
; GroupAdd, ExcludedPrograms, ahk_exe wnr.exe

return ; End of startup setup.

; Run FluentSearch search program
^+i::   ; CTRL+SHIFT+I
    Run, C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Fluent Search\Fluent Search.lnk
;  Explicit return needed for multi-line commands
;  (otherwise Anki would launch every time ⚠️)
return


; =====================================================================
; GLOBAL HOTKEYS (except in excluded programs)
; =====================================================================
; Keep all hotkeys that should respect the exclusion list inside this
; block, before the closing #IfWinNotActive directive.
#IfWinNotActive ahk_group ExcludedPrograms


; Launch Anki
^+a::Run "C:\Users\visco\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Anki.lnk"
; Open Rae
^+r::Run https://dle.rae.es/
; Launch Oxford Learner's Dictionary
^+l::Run "https://www.oxfordlearnersdictionaries.com/"

; Launch PDF reader
^+o::Run "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Sioyek.lnk"


; End of the conditional block. Hotkeys added after this line are global.
#IfWinNotActive
