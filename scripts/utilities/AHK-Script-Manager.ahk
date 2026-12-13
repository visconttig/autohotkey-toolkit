#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
#Persistent
SetBatchLines, -1
SetWinDelay, -1
DetectHiddenWindows, On

; AHK Script Manager | AutoHotkey v1.1 (Unicode, 32/64-bit)
; Change this value to adjust the automatic refresh interval.
RefreshMs := 1500
Rows := []
LastSignature := ""
LastAction := "Select a script to manage it."
Busy := false

; Native Windows controls keep the interface responsive and DPI-aware.
Gui, +Resize +MinSize800x470 +HwndManagerGui
Gui, Color, F4F6FA, FFFFFF
Gui, Margin, 24, 20
Gui, Font, s22 w700 c172B4D, Segoe UI
Gui, Add, Text, x24 y18 w640 h36, AHK Script Manager
Gui, Font, s11 w400 c56657A, Segoe UI
Gui, Add, Text, x25 y59 w720 h25, Monitor and control your running AutoHotkey scripts.

Gui, Font, s12 w600 c172B4D, Segoe UI
Gui, Add, Text, x24 y96 w650 h27 vSummary, Discovering scripts...
Gui, Font, s11 w400 c243247, Segoe UI
Gui, Add, CheckBox, x720 y95 w150 h28 vTopmost gToggleTopmost, Always on top
Gui, Add, Button, x884 y90 w132 h36 vRefreshButton gManualRefresh, Refresh now

Gui, Add, ListView, x24 y136 w992 h306 vScriptList gOnListEvent AltSubmit -Multi -WantF2 NoSortHdr +LV0x10000, Script|Status|PID|AHK version|Full path / title
LV_ModifyCol(1, 190)
LV_ModifyCol(2, 170)
LV_ModifyCol(3, "76 Integer")
LV_ModifyCol(4, 105)
LV_ModifyCol(5, 440)

Gui, Font, s11 w600 c172B4D, Segoe UI
Gui, Add, Text, x24 y455 w992 h25 vSelectedText, No script selected
Gui, Font, s11 w400 c243247, Segoe UI
Gui, Add, Button, x24 y488 w148 h38 vPauseButton gDoPause Disabled, Pause / Resume
Gui, Add, Button, x182 y488 w166 h38 vSuspendButton gDoSuspend Disabled, Suspend / Enable
Gui, Add, Button, x358 y488 w110 h38 vReloadButton gDoReload Disabled, Reload
Gui, Add, Button, x478 y488 w140 h38 vExitButton gDoExit Disabled, Graceful exit
Gui, Add, Button, x628 y488 w140 h38 vKillButton gDoKill Disabled, Force kill

Gui, Font, s10 w400 c56657A, Segoe UI
Gui, Add, Text, x24 y543 w992 h22 vFooter, Auto-refresh enabled.

Gui, Show, w1040 h580, AHK Script Manager
RefreshScripts()
SetTimer, RefreshTick, %RefreshMs%
return

RefreshTick:
ManualRefresh:
    RefreshScripts()
return

ToggleTopmost:
    GuiControlGet, isTopmost,, Topmost
    if (isTopmost)
        Gui, +AlwaysOnTop
    else
        Gui, -AlwaysOnTop
return

OnListEvent:
    if (A_GuiEvent = "I" || A_GuiEvent = "Normal")
        UpdateSelection()
return

DoPause:
    PerformAction("pause")
return
DoSuspend:
    PerformAction("suspend")
return
DoReload:
    PerformAction("reload")
return
DoExit:
    PerformAction("exit")
return
DoKill:
    PerformAction("kill")
return

GuiSize:
    if (A_EventInfo = 1) ; Minimized
        return
    GuiControl, Move, Summary, % "w" . (A_GuiWidth - 345)
    GuiControl, Move, Topmost, % "x" . (A_GuiWidth - 320)
    GuiControl, Move, RefreshButton, % "x" . (A_GuiWidth - 156)
    GuiControl, Move, ScriptList, % "w" . (A_GuiWidth - 48) . " h" . (A_GuiHeight - 274)
    Gui, ListView, ScriptList
    LV_ModifyCol(5, Max(260, A_GuiWidth - 610))
    GuiControl, Move, SelectedText, % "y" . (A_GuiHeight - 125) . " w" . (A_GuiWidth - 48)
    for _, control in ["PauseButton", "SuspendButton", "ReloadButton", "ExitButton", "KillButton"]
        GuiControl, Move, %control%, % "y" . (A_GuiHeight - 92)
    GuiControl, Move, Footer, % "y" . (A_GuiHeight - 37) . " w" . (A_GuiWidth - 48)
return

GuiClose:
    ExitApp
return

; -----------------------------------------------------------------------------
; DISCOVERY AND LIVE STATUS
; -----------------------------------------------------------------------------
RefreshScripts() {
    global Rows, LastSignature, LastAction, Busy, RefreshMs
    if (Busy)
        return
    Critical, On
    Gui, 1:Default
    Gui, ListView, ScriptList
    selected := GetSelectedScript()
    selectedKey := IsObject(selected) ? selected.key : ""

    discovered := []
    byHwnd := {}
    order := ""
    signature := ""
    ready := 0, paused := 0, suspended := 0, unknown := 0

    ; AutoHotkey scripts expose a hidden main window with this class.
    ; No dependency on executable names, tray icons or script locations.
    WinGet, windowList, List, ahk_class AutoHotkey
    Loop, %windowList% {
        hwnd := windowList%A_Index% + 0
        if (hwnd = A_ScriptHwnd)
            continue

        WinGet, pid, PID, ahk_id %hwnd%
        if (!pid || pid = DllCall("GetCurrentProcessId", "UInt"))
            continue
        WinGetTitle, title, ahk_id %hwnd%
        if (title = "")
            title := "Untitled script"

        ; The conventional title is: C:\path\script.ahk - AutoHotkey v1.x
        version := "Unknown"
        path := title
        if (RegExMatch(title, "i)^(.*?) - AutoHotkey v(\S+)$", match)) {
            path := match1
            version := match2
        }
        SplitPath, path, name
        if (name = "")
            name := path

        status := ReadScriptState(hwnd)
        if (!status.known) {
            state := "Unknown"
            unknown++
        } else {
            if (status.paused)
                paused++
            if (status.suspended)
                suspended++
            if (!status.paused && !status.suspended)
                ready++
            if (status.paused && status.suspended)
                state := "Paused + Suspended"
            else if (status.paused)
                state := "Paused"
            else if (status.suspended)
                state := "Suspended"
            else
                state := "Running"
        }

        item := {hwnd: hwnd, pid: pid, name: name, path: path, version: version
            , state: state, key: hwnd . ":" . pid, known: status.known
            , paused: status.paused, suspended: status.suspended}
        byHwnd[hwnd] := item
        ; Stable order by PID avoids reshuffling when scripts change Z order.
        order .= Format("{:010d}", pid) . "|" . hwnd . "`n"
    }
    Sort, order
    Loop, Parse, order, `n, `r
    {
        if (A_LoopField = "")
            continue
        parts := StrSplit(A_LoopField, "|")
        item := byHwnd[parts[2] + 0]
        discovered.Push(item)
        signature .= item.key . "|" . item.path . "|" . item.version . "|" . item.state . "`n"
    }

    ; Avoid needless redraws. Preserve the selection across state changes.
    if (signature != LastSignature) {
        GuiControl, -Redraw, ScriptList
        LV_Delete()
        Rows := discovered
        restore := 0
        for index, item in Rows {
            LV_Add("", item.name, item.state, item.pid, item.version, item.path)
            if (item.key = selectedKey)
                restore := index
        }
        if (restore)
            LV_Modify(restore, "Select Focus Vis")
        GuiControl, +Redraw, ScriptList
        LastSignature := signature
    } else {
        Rows := discovered
    }

    total := Rows.Length()
    GuiControl,, Summary, % total . " scripts   |   " . ready . " ready   |   " . paused . " paused   |   " . suspended . " suspended   |   " . unknown . " unknown"
    FormatTime, stamp,, HH:mm:ss
    GuiControl,, Footer, % "Auto-refresh: " . (RefreshMs / 1000) . "s  |  Last scan: " . stamp . "  |  " . LastAction
    UpdateSelection()
    Critical, Off
}

ReadScriptState(hwnd) {
    unknown := {known: false, paused: false, suspended: false}
    mainMenu := DllCall("user32\GetMenu", "Ptr", hwnd, "Ptr")
    if (!mainMenu)
        return unknown
    fileMenu := DllCall("user32\GetSubMenu", "Ptr", mainMenu, "Int", 0, "Ptr")
    if (!fileMenu)
        return unknown

    ; Ask AHK to synchronize its native menu checkmarks with its real state.
    ; Short bounded timeouts prevent hung scripts from stalling the manager
    ; indefinitely. Menu handles are borrowed; do not close or destroy them.
    entered := TimedMessage(hwnd, 0x211) ; WM_ENTERMENULOOP
    left := TimedMessage(hwnd, 0x212)    ; WM_EXITMENULOOP
    if (!entered || !left)
        return unknown

    p := DllCall("user32\GetMenuState", "Ptr", fileMenu, "UInt", 65403, "UInt", 0, "UInt")
    s := DllCall("user32\GetMenuState", "Ptr", fileMenu, "UInt", 65404, "UInt", 0, "UInt")
    if (p = 0xFFFFFFFF || s = 0xFFFFFFFF)
        return unknown
    return {known: true, paused: !!(p & 8), suspended: !!(s & 8)}
}

TimedMessage(hwnd, msg) {
    result := 0
    return DllCall("user32\SendMessageTimeoutW", "Ptr", hwnd, "UInt", msg
        , "Ptr", 0, "Ptr", 0, "UInt", 3, "UInt", 100, "PtrP", result, "Ptr")
}

; -----------------------------------------------------------------------------
; SELECTION AND ACTIONS
; -----------------------------------------------------------------------------
GetSelectedScript() {
    global Rows
    Gui, 1:Default
    Gui, ListView, ScriptList
    row := LV_GetNext()
    return row && Rows.HasKey(row) ? Rows[row] : ""
}

UpdateSelection() {
    item := GetSelectedScript()
    hasSelection := IsObject(item)
    mode := hasSelection ? "Enable" : "Disable"
    for _, control in ["PauseButton", "SuspendButton", "ReloadButton", "ExitButton", "KillButton"]
        GuiControl, %mode%, %control%

    if (!hasSelection) {
        GuiControl,, SelectedText, No script selected
        GuiControl,, PauseButton, Pause / Resume
        GuiControl,, SuspendButton, Suspend / Enable
        return
    }
    GuiControl,, SelectedText, % item.name . "   |   " . item.state . "   |   PID " . item.pid
    GuiControl,, PauseButton, % (!item.known ? "Pause / Resume" : item.paused ? "Resume script" : "Pause script")
    GuiControl,, SuspendButton, % (!item.known ? "Suspend / Enable" : item.suspended ? "Enable hotkeys" : "Suspend hotkeys")
}

PerformAction(action) {
    global Busy, LastAction
    if (Busy)
        return
    item := GetSelectedScript()
    if (!IsObject(item))
        return
    Busy := true
    Gui, +OwnDialogs
    try {
        if (!IsCurrentTarget(item)) {
            LastAction := "Script no longer exists."
            return
        }
        if (action = "kill") {
            MsgBox, 0x124, Force kill script?, % "Immediately terminate " . item.name . " (PID " . item.pid . ")?`n`nUnsaved data and cleanup routines may be lost."
            IfMsgBox, No
                return
            if (!ForceTerminate(item)) {
                LastAction := "Force kill failed (access denied or script ended)."
                MsgBox, 48, Action failed, %LastAction%
            } else {
                LastAction := "Force kill requested: " . item.name
            }
        } else {
            ; The standard menu commands toggle pause and suspend independently.
            commands := {pause: 65403, suspend: 65404, reload: 65400, exit: 65405}
            ; Re-read state before a named Pause/Resume action. If it changed
            ; since the last scan, refresh rather than performing the opposite.
            if ((action = "pause" || action = "suspend") && item.known) {
                live := ReadScriptState(item.hwnd)
                if (!live.known || (action = "pause" && live.paused != item.paused)
                    || (action = "suspend" && live.suspended != item.suspended)) {
                    LastAction := "State changed or unavailable; select the action again."
                    return
                }
            }
            if (!IsCurrentTarget(item)) {
                LastAction := "Script no longer exists."
                return
            }
            ok := DllCall("user32\PostMessageW", "Ptr", item.hwnd, "UInt", 0x111
                , "Ptr", commands[action], "Ptr", 0, "Int")
            if (!ok) {
                LastAction := "Command blocked. Check administrator permissions."
                MsgBox, 48, Action failed, %LastAction%
            } else {
                LastAction := "Command sent: " . action . " - " . item.name
            }
        }
        ; PostMessage is asynchronous; the next scan reports actual state.
        Sleep, 150
    } finally {
        Busy := false
        RefreshScripts()
    }
}

IsCurrentTarget(item) {
    if (item.hwnd = A_ScriptHwnd || item.pid = DllCall("GetCurrentProcessId", "UInt"))
        return false
    if (!DllCall("user32\IsWindow", "Ptr", item.hwnd))
        return false
    WinGetClass, cls, % "ahk_id " . item.hwnd
    WinGet, pid, PID, % "ahk_id " . item.hwnd
    return (cls = "AutoHotkey" && pid = item.pid)
}

ForceTerminate(item) {
    if (!IsCurrentTarget(item))
        return false
    ; Open a real process handle, then revalidate the target. This is safer
    ; than killing solely by executable name or a potentially stale PID.
    process := DllCall("kernel32\OpenProcess", "UInt", 1, "Int", 0, "UInt", item.pid, "Ptr")
    if (!process)
        return false
    success := false
    if (IsCurrentTarget(item))
        success := DllCall("kernel32\TerminateProcess", "Ptr", process, "UInt", 1, "Int")
    DllCall("kernel32\CloseHandle", "Ptr", process)
    return success
}
