#Persistent
#SingleInstance Force
#Warn  ; Enable warnings to assist with detecting common errors.
SendMode Input ; Recommended for new scripts due to its superior speed and reliability.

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
GroupAdd, ExcludedPrograms, ahk_exe Anki.exe
GroupAdd, ExcludedPrograms, ahk_exe Everything.exe
;GroupAdd, ExcludedPrograms, ahk_exe brave.exe

; Android emulators
;GroupAdd, ExcludedPrograms, ahk_exe HD-Player.exe     ; BlueStacks
;GroupAdd, ExcludedPrograms, ahk_exe MuMuNxDevice.exe  ; MuMu

; Optional exclusions (remove the leading semicolon to enable)
; GroupAdd, ExcludedPrograms, ahk_exe Hyper.exe
; GroupAdd, ExcludedPrograms, ahk_exe wnr.exe

return ; End of startup setup.

; =====================================================================
; GLOBAL HOTKEYS (except in excluded programs)
; =====================================================================
; Keep all hotkeys that should respect the exclusion list inside this
; block, before the closing #IfWinNotActive directive.
#IfWinNotActive ahk_group ExcludedPrograms

;^+i::Run "C:\Users\visco\MEGASync\_Ebooks\_Reference\IntelliJIDEA_Shortcuts.pdf"
;^+o::Run "C:\Users\visco\MEGASync\_Ebooks\_Reference\Visual-Studio-Code-Shortcuts.pdf"

; Launch Anki
^+a::Run "C:\Users\visco\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Anki.lnk"
; Open Rae
^+r::Run https://dle.rae.es/

; Launch Xodo PDF reader
;^+x::Run "C:\Users\visco\OneDrive\Documentos\PDF Reader by Xodo - Shortcut.lnk"

; End of the conditional block. Hotkeys added after this line are global.
#IfWinNotActive
