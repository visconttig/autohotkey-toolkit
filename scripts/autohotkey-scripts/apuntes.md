Please, help me exclude the execution of this script (actually; of the hotkeys) on this programs:


ahk_exe Code.exe
ahk_exe idea64.exe
ahk_exe pycharm64.exe
; GroupAdd, programs, ahk_exe Hyper.exe
ahk_exe Anki.exe
ahk_exe Everything.exe
ahk_exe brave.exe
; Bluestacks Android Emulator
ahk_exe HD-Player.exe 
; Mumu Android Emulator instance
ahk_exe MuMuNxDevice.exe
; GroupAdd, programs, ahk_exe wnr.exe


Make sure to do it in a way that is _easily maintainable and modifiable_; even for someone that do not have fluency on this scripting language; adding meaningfull comments when needed.

Also; make sure that adding new programs to exclude is easy; using a standard approach that can be replicated.