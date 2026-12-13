# 🥷 Cursor Ninja — Zen Mode 🧘

*The mouse is a wonderful invention. Now kindly get it out of my code editor.*

![Platform: Windows](https://raster.shields.io/badge/platform-Windows-0078D4.png)
![AutoHotkey v1.1.33+](https://raster.shields.io/badge/AutoHotkey-v1.1.33%2B-334455.png)
![Neru friendly](https://raster.shields.io/badge/Neru-friendly-6B7280.png)
![Zen Mode](https://raster.shields.io/badge/Zen-hover%20shield-238636.png)

> **Park. Disappear. Stop hovering. Achieve inner peace.** ✨
>
> A tiny Windows automation utility for keyboard-first humans, Vim enthusiasts, fullscreen addicts, and anyone who has ever been personally offended by a scrollbar appearing for no apparent reason.

## 🎯 What is this sorcery?

**Cursor Ninja** is a standalone AutoHotkey v1.1 script that automatically parks your idle mouse pointer at the right edge of its current monitor, makes standard Windows cursor shapes invisible, and optionally prevents the parked pointer from triggering hover effects in Visual Studio Code.

It wakes up when you use the mouse again. No manual hide/unhide routine, no permanently disabled mouse, and no need to install a whole productivity suite just to make one tiny arrow go away. 🐭

The motivation is simple: in a keyboard-driven workflow, an unused mouse pointer is visual noise. But merely hiding its image doesn't stop Windows from treating it as a pointing device. An invisible cursor can still hover over an editor's minimap, scrollbar, or edge controls. That is precisely the sort of tiny distraction that becomes enormous once you've noticed it. 😤

The final result combines **idle detection, coordinate parking, native Win32 cursor management, and a one-pixel non-activating hover shield**. Yes, an entire engineering effort dedicated to doing almost nothing. Glorious.

## ✨ Features

| Feature | What it does |
| --- | --- |
| 💤 Idle parking | Waits for mouse inactivity, then parks at the rightmost pixel, vertically centered. |
| 🖥️ Monitor-aware | Uses the monitor containing the cursor, including monitors with negative desktop coordinates. |
| 🥷 Stealth mode | Temporarily replaces 13 standard system cursor shapes with transparent ones. |
| 🧘 Zen mode | Optional 1 × 1 pixel hover shield; defaults to `Code.exe` only. |
| ⚡ Wake on activity | Physical mouse activity and observed synthetic coordinate changes restore the cursor. The armed shield also listens for mouse events. |
| 🖱️ Drag protection | Checks physical and logical mouse-button states before parking. |
| 🎮 Cursor confinement | Respects the existing `ClipCursor` rectangle instead of overriding it. |
| ⌨️ Keyboard-first | Typing alone doesn't reset the mouse-idle countdown. |
| 🛟 Recovery | Tray controls, emergency hotkey, normal-exit cleanup, and an independent restore script. |
| 🪶 Standalone | AutoHotkey v1.1 and built-in Windows APIs. No external libraries, service, network access, or configuration files required. |

The three behaviors are independently understandable: parking changes **position**, stealth changes **appearance**, and Zen changes the **window receiving hover input at the parking spot**. None of them turns off the hardware.

## 📦 Requirements and installation

- Windows desktop (developed and personally tested on Windows 11; other Windows versions and environments are not comprehensively tested).
- [AutoHotkey **v1.1.33 or newer in the v1.1 series**](https://www.autohotkey.com/). This is **not** an AutoHotkey v2 script. The syntax police are watching. 👮
- The two `.ahk` files below. Neru, VS Code, PowerToys, and AutoFullScreen Ninja are **not** dependencies.

Keep these files together in your preferred scripts folder:

```text
Cursor-Ninja/
├── cursor-ninja-zen.ahk      # Main utility: parking + stealth + optional shield
├── cursor-ninja-restore.ahk  # Independent emergency recovery
└── README.md                # You are here. Hello! 👋
```

1. Install AutoHotkey v1.1 if you don't already have it.
2. Disable the **Auto Hide Cursor** feature in Microsoft PowerToys and exit other cursor-hiding utilities. Two programs fighting over the same system cursor scheme is not a feature. It's a custody battle.
3. Exit any older Cursor Ninja script (`cursor-ninja.ahk`, `cursor-ninja-stealth.ahk`, etc.). `#SingleInstance Force` handles another instance of the same script, not every differently named cousin in your scripts folder.
4. Double-click [`cursor-ninja-zen.ahk`](./cursor-ninja-zen.ahk). If both AHK generations are installed, launch it with the v1.1 interpreter.
5. Leave the mouse alone for roughly two seconds. Observe the disappearance. Move it again to wake it up. Try a Neru hint click if you use Neru.

> [!IMPORTANT]
> **Memorize `Ctrl+Alt+Shift+F12` before testing stealth.** It restores the configured Windows cursor scheme and pauses Cursor Ninja. The best time to learn your emergency shortcut is not when the mouse has already entered the witness protection program.

### 🚀 Start automatically with Windows

Press `Win+R`, enter `shell:startup`, and create a shortcut to the main `.ahk` script in that folder. If necessary, point the shortcut at the v1.1 interpreter with the script path as its argument.

Do this **after** testing recovery and normal input in your environment. The script does not create startup entries itself, request elevation, or install anything in the background. Remove the shortcut to stop automatic startup.

## 🎮 Controls

The notification-area icon has a deliberately small custom menu. Right-click it to access the following:

| Control | Effect |
| --- | --- |
| **Enable cursor parking** | Checked at startup. Uncheck to disable automation, remove the shield, and restore cursor shapes; check to resume. |
| **Restore cursor and pause** | Forces a cursor-scheme reload and disables automation. |
| **Toggle Zen hover shield** | Turns the one-pixel shield off or on, independently of parking. Turning it off also releases the current pad and restores the cursor. |
| **Exit** | Attempts restoration, removes the pad, unhooks the mouse callback, and closes the script. |
| **`Ctrl+Alt+Shift+F12`** | Global keyboard equivalent of Restore cursor and pause. Your emergency exit from the shadow realm. 🛟 |

To resume after emergency recovery, check **Enable cursor parking** again. The next idle cycle starts from a fresh position sample. There is no automatic return to the pre-parking location on wake; the pointer stays wherever the current input takes it.

The standard AHK tray menu is replaced intentionally: the built-in **Pause Script** command would stop the timer that manages recovery. Here, disabling automation still allows a pending cursor restoration to be retried.

## ⚙️ Custom settings

Everything you are expected to customize lives near the top of `cursor-ninja-zen.ahk`, in the clearly marked `CUSTOM SETTINGS` section. Edit, save, then exit and relaunch the script. No INI file, no hidden registry settings, no archaeological expedition.

```ahk
IdleMs := 2000
CheckMs := 100
HideAfterPark := true
HiddenCheckMs := 25
HoverShield := true
ShieldExe := "Code.exe"
```

| Setting | Default | What you are tuning |
| --- | --- | --- |
| ⚠️ `IdleMs` | `2000` | Mouse-idle threshold in milliseconds. `1000` is brisk; `5000` is patient. Very low values can park during ordinary pauses or Neru selection. |
| ⚠️ `CheckMs` | `100` | Visible-state polling interval, in milliseconds. |
| ⚠️ `HideAfterPark` | `true` | Enables replacement of system cursor shapes. `false` means parking only, with no shield armed. |
| ⚠️ `HiddenCheckMs` | `25` | Requested polling interval while invisible. Actual scheduling depends on Windows and AHK. |
| ⚠️ `HoverShield` | `true` | Enables the experimental Zen hover shield, provided its window and hook initialize successfully. |
| ⚠️ `ShieldExe` | `"Code.exe"` | Process name of the window at the parking point. Use another executable name to target a different app. `""` permits all applications and should be tested cautiously. |

The timer values are requests, not hard real-time guarantees. Windows scheduling, hook delivery, and the time spent calling native APIs all affect responsiveness.

### 🎭 Choose your level of ninja

| Profile | `HideAfterPark` | `HoverShield` | Result |
| --- | --- | --- | --- |
| 🅿️ Parking only | `false` | `false` | Move the idle cursor to the edge. No system cursor replacement or active pad. |
| 🥷 Stealth | `true` | `false` | Park and hide standard system cursors. Underlying apps may still see hover. |
| 🧘 Zen (default) | `true` | `true` | Park, hide, and shield hover at eligible parking points. |

Zen's default `ShieldExe` does **not** restrict parking or cursor invisibility to VS Code. Only the hover shield is app-scoped. Parking and system cursor replacement can affect the rest of your desktop session as well.

> [!TIP]
> Start with the default two-second delay and VS Code-only shield. Broaden the scope only if you actually need it. Global hover shielding is not a personality trait.

## 🔬 How it works

The code follows a small guarded lifecycle: observe, prepare, park, hide, wake, restore. The pad must be prepared **before** movement, but cursor invisibility comes **after** verified parking. Order matters. A surprising amount of computer science is simply doing the right things in the right order and apologizing to Windows when it disagrees.

```mermaid
flowchart TD
    A[Visible / tracking mouse] --> B{Idle threshold reached?}
    B -->|No| A
    B -->|Yes| C{Safe parking destination?}
    C -->|No| A
    C -->|Yes| D[Try optional Zen pad]
    D --> E{Input still idle?}
    E -->|No| F[Release pad]
    F --> A
    E -->|Yes| G[Park at right edge]
    G --> H{Stealth enabled and position verified?}
    H -->|No| F
    H -->|Yes| I[Replace system cursor shapes]
    I -->|Success| J[Invisible / monitor activity]
    I -->|Failure| K[Attempt restore and use parking only]
    K --> A
    J -->|Mouse activity or emergency pause| L[Release pad and restore cursor scheme]
    L -->|Restore failed| M[Retry every 250 ms]
    M --> L
    L -->|Restored and enabled| A
    L -->|Restored and paused| N[Wait for manual resume]
    N -->|Resume| A
```

The diagram is a conceptual overview; `CheckCursor` also performs post-hide checks and handles pending hook wake-ups and restore failures before processing ordinary idle logic.

### 1. 💤 Detect genuine mouse idleness

The timer reads `GetCursorPos` and `A_TimeIdleMouse` (with `#InstallMouseHook`), keeping the most recent observed coordinates and activity timestamp. Parking requires **both** the physical mouse-idle threshold and the observed position-idle threshold to be satisfied.

This distinction matters for keyboard navigation tools: Neru can move the pointer programmatically without necessarily resetting AHK's physical mouse-idle clock. Sampling coordinates catches persistent synthetic position changes, too. Pure keyboard activity is not considered a reason to keep the pointer visible.

`MouseButtonHeld()` checks the physical and logical states of `LButton`, `RButton`, `MButton`, `XButton1`, and `XButton2`. A button hold defers parking. A drag is not the ideal time for your mouse to discover Buddhism. 🧘

### 2. 🅿️ Find a sensible parking spot

`MonitorFromPoint` identifies the display containing the current pointer (or the nearest display if needed). `GetMonitorInfoW` supplies the full monitor rectangle, rather than the primary monitor's dimensions or the work area.

The destination is computed as:

```ahk
parkX := right - 1
parkY := top + Floor((bottom - top) / 2)
```

Why `right - 1`? Monitor rectangles use an exclusive right boundary. The final valid horizontal coordinate is one pixel before that boundary.

Why the right edge? It keeps the parked point away from the **top and bottom** trigger zones of the companion AutoFullScreen Ninja workflow. And, as it turns out, Windows does not provide a convenient little mouse retirement home beyond the desktop boundary.

The pointer remains **on** the desktop, not literally outside the screen. On a multi-monitor setup, it can be parked beside another display rather than at the outermost edge of the entire desktop.

Before moving, the script checks `GetClipCursor`, rechecks the pointer location and physical idle time, and ensures no mouse button is held. It never changes the application's cursor clipping rectangle. It also avoids a redundant `SetCursorPos` when the cursor is already at the destination.

### 3. 🧘 Prepare the Zen hover shield

The brilliant, slightly ridiculous part: **a window exactly one pixel wide and one pixel tall**.

When stealth and the shield are enabled, `ArmPad()` checks `WindowFromPoint` at the intended parking coordinates, finds the root window with `GetAncestor`, and compares its process name with `ShieldExe`. This is a spatial check, **not** a foreground-app check. If another application occupies that pixel, the default VS Code-only shield won't be armed.

The pad is:

- Topmost, captionless, and a tool window.
- Created with `WS_EX_NOACTIVATE` and `WS_EX_LAYERED` (`+E0x08080000`).
- Configured with `-DPIScale`, then positioned at 1 × 1 with native `SetWindowPos`.
- Black with constant alpha **1/255**, or about **0.39% opacity**. Almost invisible, not mathematically invisible.
- Shown using `SWP_SHOWWINDOW | SWP_NOACTIVATE`; its `WM_MOUSEACTIVATE` handler returns `MA_NOACTIVATE` to avoid taking keyboard focus on mouse interaction.
- Deliberately **not** `WS_EX_TRANSPARENT`. A click-through pad would defeat the whole point.

Windows hit-testing for layered windows allows fully transparent pixels to pass input through. A tiny nonzero alpha is the trick that gives the pad a real hit-test surface without making it visually distracting. See Microsoft's [Window Features documentation](https://learn.microsoft.com/en-us/windows/win32/winmsg/window-features#layered-windows).

After showing the pad, the script verifies its exact rectangle and that `WindowFromPoint` actually resolves to the pad. If these checks fail, it removes the pad and continues without shielding. It then rechecks mouse activity before proceeding to the parking movement.

This lets the parked pointer hover over a neutral window instead of VS Code's edge UI. The pad is prepared *before* the pointer jumps, so the parking movement need not first hover over the editor.

One pixel. An entire window. The mouse has its own studio apartment now. 🏠

### 4. 🥷 Make the standard cursor shapes disappear

The script uses `SetCursorPos` to park, then `StillParked()` reads the coordinates back and checks mouse idleness and buttons again. Only then does `HideSystemCursors()` proceed.

`GetSystemMetrics` obtains the standard cursor dimensions. `CreateCursor` constructs a monochrome cursor with an all-ones AND mask and an all-zero XOR mask, using word-aligned bitmap rows. Together those masks leave the underlying screen unchanged.

`SetSystemCursor` replaces each of 13 selected Windows system cursor IDs:

```text
32512, 32513, 32514, 32515, 32516,
32642, 32643, 32644, 32645, 32646, 32648, 32649, 32650
```

These cover common shapes such as the arrow, I-beam, wait cursor, resize cursors, hand and help cursor. This is not a promise that every application-owned cursor will disappear.

A fresh cursor handle is allocated for each replacement because `SetSystemCursor` takes ownership on success. The `CursorsHidden` flag is set before the first attempted replacement so cleanup remains armed even after partial failure. On failure, the script attempts to restore the scheme, releases the pad, and disables stealth for the remainder of that run, falling back to parking only. A final position/activity check catches movement during the replacement sequence.

This temporarily changes the shared system cursor shapes, not merely the cursor drawn by an AHK window. There are no persistent cursor-theme registry writes in the script.

### 5. ⚡ Wake up without a mouse resurrection ceremony

There are two complementary mechanisms:

**Timer:** While hidden, `CheckCursor` requests a faster `HiddenCheckMs` interval. It restores on observed coordinate changes, renewed physical mouse activity, or a held button. This handles movements even when no Zen pad is active.

**Low-level mouse hook:** `InitPad()` registers `WH_MOUSE_LL` via `SetWindowsHookExW`. When the pad is armed, `PadMouseHook()` releases it for a mouse move away from the parking coordinates or a non-move mouse event (such as button or wheel input). It ignores a move event to the exact parking coordinates, so the intended parking movement does not immediately disarm it.

The callback hides the pad, sets `PadWakePending`, and passes the event onward through `CallNextHookEx`. It does **not** intentionally swallow, replay, or inject clicks. The timer handles cursor-scheme restoration outside the callback. Synthetic input is not filtered out by the hook.

This is why the pad is not a mouse trap. It gets out of the way when the user returns. That said, the first event is not guaranteed to be delivered to the underlying app: Windows may already have resolved its target, and a timed-out low-level hook can be removed by Windows. The timer is a recovery path, not a guarantee of perfect input delivery.

### 6. 🛟 Restore the Windows cursor scheme

`RestoreCursors()` releases the pad and calls:

```ahk
DllCall("User32\SystemParametersInfoW", "UInt", 0x57, "UInt", 0
    , "Ptr", 0, "UInt", 0, "Int")
```

`0x57` is `SPI_SETCURSORS`: reload the currently configured system cursor scheme. No profile-update flags are passed. This restores the configured scheme rather than saving and reinstating an exact snapshot of any temporary cursor substitutions made by other tools.

If restoration fails, `RestorePending` remains set and the timer retries at a requested 250 ms interval, even when automation has been disabled. Successful restoration clears the hidden/pending flags and returns to normal polling.

Normal exit uses `OnExit("CleanupOnExit")` to release the pad, attempt restoration, unhook `WH_MOUSE_LL`, and destroy the GUI. A forced process kill, crash, or OS failure is a different story; no in-process cleanup routine is immortal. Keep the recovery script nearby.

## 🛡️ Safety and recovery

> [!WARNING]
> Stealth changes **shared system cursor shapes**. If the process is forcibly terminated while hidden, the cursor can remain invisible. The one-pixel window disappears with its process, but the cursor scheme may need to be reloaded independently.

**Recovery order:**

1. Press **`Ctrl+Alt+Shift+F12`** while Cursor Ninja is running. This forces a scheme reload and pauses automation.
2. If needed, stop Cursor Ninja and any other cursor-hiding utility. Run [`cursor-ninja-restore.ahk`](./cursor-ninja-restore.ahk) using AutoHotkey v1.1. It calls `SPI_SETCURSORS` directly and exits; it does not depend on the main script being alive.
3. If Windows cannot reload the scheme, sign out and back in. If required, first remove or disable the automatic startup shortcut so the script doesn't immediately hide the cursor again.

The independent recovery script displays a warning if Windows reports that the restore call failed. It cannot repair every possible OS, driver, or accessibility-tool issue.

### What the script deliberately does NOT do

- ❌ Disable the physical mouse or its driver.
- ❌ Call `BlockInput`, freeze the cursor with `ClipCursor`, or disable an application window.
- ❌ Deliberately suppress or replay input events in its custom low-level hook.
- ❌ Send synthetic clicks, alter VS Code settings, or turn the mouse into a USB paperweight.
- ❌ Write a permanent cursor scheme to the registry, upload input, or maintain a mouse-event log.

It does **move** the pointer and **temporarily replace** system cursor shapes, so it is not a passive visual overlay. The pad intentionally participates in hit-testing while armed. Those trade-offs are the entire reason it works — and the reason the recovery tools exist.

## 🤝 Plays nicely with the mouseless ecosystem

Cursor Ninja is independent of these tools, but the design comes from using them together:

| Tool | Its job |
| --- | --- |
| 🥷 [Neru](https://github.com/y3owk1n/neru) | Keyboard-driven mouse actions, hints, coordinate grids, scrolling and pointer control. |
| ⌨️ Vimium C | Browser-specific keyboard navigation and DOM-oriented interactions. |
| 🖥️ AutoFullScreen Ninja | Keeps supported windows maximized/fullscreen and responds to intentional physical edge gestures. |
| 🧘 Cursor Ninja | Parks the idle pointer, hides standard cursor shapes, and shields the parking point in VS Code. |

Neru can move the pointer with no physical mouse movement. Coordinate sampling and the armed pad's hook help Cursor Ninja recognize that activity. However, this script does **not** read Neru's active mode, subscribe to its IPC events, or pause while hint labels are visible. A long pause inside a Neru mode may still trigger idle parking. If that matters in your workflow, increase `IdleMs` or pause parking temporarily.

The right-edge midpoint was selected to avoid the top/bottom gestures used by AutoFullScreen Ninja. This is a compatibility design choice, not a formal guarantee that every future gesture rule or application will behave identically.

PowerToys can remain installed for its other utilities. Just keep its Auto Hide Cursor feature off when running Cursor Ninja. We need one ninja in charge of the cursor, not a multiplayer boss battle. ⚔️

## 🧪 Testing and regression checklist

The original user's Windows 11 setup successfully progressed from parking to stealth to Zen; the Zen regression checklist was marked complete. This is personal interactive validation, not an automated cross-platform test suite. Re-run it after changes to the script, monitor layout, Windows settings, or your input tools.

- [ ] Leave the mouse idle for two seconds; confirm parking and invisibility.
- [ ] In VS Code, confirm the unwanted hover bar no longer appears at the parking point.
- [ ] Move the physical mouse; verify the pointer returns without jumping to its old location.
- [ ] Try a click and a wheel event immediately after parking; confirm normal delivery.
- [ ] Perform a Neru hint click and test keyboard-driven pointer movement.
- [ ] Hold and drag with mouse buttons; verify parking is deferred during the hold.
- [ ] Verify AutoFullScreen Ninja remains unaffected during idle parking.
- [ ] Press `Ctrl+Alt+Shift+F12` while hidden; verify restoration and pause.
- [ ] Resume from the tray, then exit normally while hidden; verify cleanup.
- [ ] Test the Zen toggle and a non-VS Code parking target; verify the scope is respected.
- [ ] If using multiple monitors or mixed scaling, test each monitor separately.
- [ ] Keep the recovery script accessible; test its scheme reload with the main script stopped.

The last four checks expand the original eight-item Zen checklist; they are recommended additional verification, not claims of completed testing. Please do not intentionally kill the main process while hidden unless you're prepared to use the recovery procedure.

## 🐛 Troubleshooting

| Symptom | Things to check |
| --- | --- |
| The mouse never parks | Is parking enabled? Has enough time passed without mouse movement? Is an app clipping the pointer away from the destination? Is a mouse button held? |
| Cursor parks but stays visible | Check `HideAfterPark`. The current run may have fallen back after a replacement failure; check the tray tooltip. The application may use a custom cursor. |
| VS Code still reacts to hover | Confirm `HoverShield := true`, the tray checkmark, and that the actual window under the parking point belongs to `Code.exe`. Another overlay, monitor layout or DPI issue can prevent pad verification. VS Code may retain hover state on its own. |
| Other apps still react to hover | Expected by default. Only the shield is scoped to `Code.exe`; change `ShieldExe` cautiously if needed. |
| The first click doesn't reach the app | Move the mouse slightly and try again. The shield may have been the already-resolved input target. If reproducible, turn off Zen shielding and report the issue. |
| Cursor is slow to reappear | Timer scheduling and system cursor replacement can add latency. Check for competing cursor utilities; test with the shield disabled. |
| Cursor parks while choosing a Neru hint | Increase `IdleMs` or pause Cursor Ninja. Neru mode awareness is not implemented. |
| Cursor remains invisible | Emergency shortcut first; then stop conflicting utilities and run `cursor-ninja-restore.ahk`. Sign out if restoration fails. |
| AHK complains about syntax | Make sure the interpreter is **v1.1**, not v2. A language migration is not the debugging adventure we signed up for today. |

There is no persistent diagnostic log in the current implementation. For a bug report, include Windows version, AHK version/bitness, monitor layout and scaling, application/process name, the six custom settings, and a short reproduction sequence. Mention whether parking-only and stealth-only profiles work. Please don't attach unrelated personal information.

## 🏗️ Architecture for curious developers

If you're reviewing the code rather than simply enjoying the absence of a mouse, here's the map:

| Function / label | Responsibility |
| --- | --- |
| `CheckCursor` | Timer-driven lifecycle, physical idle and coordinate checks, monitor geometry, parking, hide/wake logic. |
| `MouseButtonHeld()` | Physical and logical button-state guard. |
| `StillParked()` | Position, idle and held-button verification immediately before/after hiding. |
| `HideSystemCursors()` | Allocate transparent cursor masks and replace selected shared cursor shapes. |
| `RestoreCursors(force := false)` | Release shield, reload cursor scheme, and schedule retry after failure. |
| `InitPad()` | Create the layered tool window and register the low-level mouse hook. |
| `ArmPad(x, y)` | Check target process, show pad without activation, verify geometry and hit-test ownership. |
| `ReleasePad()` | Mark pad unarmed and hide its window. |
| `PadMouseActivate()` | Reject pad activation via `MA_NOACTIVATE`. |
| `PadMouseHook()` | Short native hook callback; release pad on wake events, flag restoration, chain the event. |
| `ToggleParking`, `ToggleShield`, `EmergencyRestore` | User-facing state controls. |
| `CleanupOnExit()` | Best-effort cleanup of system cursor shapes, hook and GUI. |

### State and failure handling

`Enabled` controls parking, `HavePosition` initializes the coordinate tracker, `CursorsHidden` tracks even partial cursor replacement, and `RestorePending` preserves failed recovery work. `PadArmed` and `PadWakePending` separate immediate hook-based pad removal from slower timer-based cursor restoration.

`CheckCursor` and the menu handlers use `Critical` to reduce AHK thread interleaving during state updates. That does not make native calls and external input atomic. The rechecks around the pad, parking, and cursor replacement are explicit defenses against races, not proof that races are impossible.

The engineering principle is **degrade gracefully**: a failed pad initialization disables shielding; a failed pad arm leaves parking and stealth available; a failed hide attempts restoration and drops back to parking only; a failed restore remains pending. Less magic, more state management. The ideal amount of magic in production code is a well-documented `DllCall`. 🪄

### 📚 Native API references

The following official Microsoft documentation explains the mechanisms used in the implementation:

| Topic | Reference |
| --- | --- |
| Cursor geometry and placement | [`GetCursorPos`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getcursorpos), [`SetCursorPos`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setcursorpos), [`GetClipCursor`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getclipcursor) |
| Monitor detection | [`MonitorFromPoint`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-monitorfrompoint), [`GetMonitorInfoW`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getmonitorinfow) |
| Transparent cursor masks and replacement | [`CreateCursor`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-createcursor), [`SetSystemCursor`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setsystemcursor) |
| Cursor scheme recovery | [`SystemParametersInfoW`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow) (`SPI_SETCURSORS`) |
| Layered windows and hit-testing | [Window Features](https://learn.microsoft.com/en-us/windows/win32/winmsg/window-features#layered-windows), [`SetLayeredWindowAttributes`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setlayeredwindowattributes), [`SetWindowPos`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowpos) |
| Non-activating window | [Extended Window Styles](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles), [`WM_MOUSEACTIVATE`](https://learn.microsoft.com/en-us/windows/win32/inputdev/wm-mouseactivate) |
| Low-level mouse hook | [`LowLevelMouseProc`](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelmouseproc), [`SetWindowsHookExW`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowshookexw), [`CallNextHookEx`](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-callnexthookex) |
| AHK idle timing | [AutoHotkey v1 variables](https://www.autohotkey.com/docs/v1/Variables.htm#TimeIdleMouse), [`SetTimer`](https://www.autohotkey.com/docs/v1/lib/SetTimer.htm) |

## 🚧 Known limitations (a.k.a. Windows remains Windows)

- Only the 13 selected system cursor shapes are replaced. Custom app-drawn cursors, games, remote sessions, secure desktops, or unusual cursor rendering can behave differently.
- The system cursor change is shared within the interactive environment. Other cursor tools may compete with it, and restoration reloads the configured scheme, not another tool's transient cursor state.
- A polling timer can miss an extremely brief synthetic move that returns to its original coordinates between samples. The pad hook is an additional signal only when the shield is armed.
- The script does not guarantee delivery of the first click/wheel event after parking. The hook may be removed on timeout, and input routing can race with pad removal. There is no periodic hook-health check in this version.
- The one-pixel pad is nearly transparent but not truly zero-opacity; the nonzero alpha is necessary for its intended hit-testing behavior. It may be detectable under magnification or inspection.
- The monitor-aware implementation has not been validated on every DPI combination, monitor arrangement or app that uses pointer confinement. It does not set an explicit per-monitor DPI awareness context.
- An application may maintain its hover visuals independently of ordinary hit-testing. The shield is not a universal hover-off switch.
- Keyboard use alone does not wake the pointer. That is intentional, but not ideal for everyone. Users who depend on visible cursors for accessibility should prefer parking-only mode or disable the utility.
- Recovery on normal exit is best-effort; forced termination requires independent recovery if the cursor scheme stays hidden.

## 💡 Why build this?

Because tiny frictions add up. A keyboard-first workflow works better when the mouse is available **when needed** and unobtrusive the rest of the time. This project turns a real desktop annoyance into a focused engineering exercise: observe a user interaction, identify the difference between rendering and hit-testing, use documented OS primitives, preserve the existing workflow, and build recovery into every potentially disruptive operation.

For the developer reading this repository: the interesting part isn't that a mouse cursor disappears. It's the boundary between **input, rendering, focus, and application state**, plus the care required to automate that boundary without making the desktop hostile to its owner.

For the recruiter reading this repository: yes, I voluntarily read Windows cursor-mask documentation to remove a scrollbar hover. Imagine what I could do with an actual acceptance criterion. 😉

## 🛣️ Possible future improvements

Ideas, not implemented features: Neru mode-aware idle suppression; optional alternative parking locations; explicit per-monitor DPI context; hook-health monitoring; opt-in diagnostics; and a native AHK v2 port. None is required for the current workflow. Sometimes the best feature is resisting the temptation to add another feature. Especially after BlueStacks. 😅

## ❤️ Contributing

Reproducible bug reports and small, carefully scoped improvements are welcome. Please preserve the parking-before-hide invariant, avoid blocking input, keep cursor restoration independent of ordinary automation state, and test the emergency path after touching the Win32 code.

If you use this with a different app or monitor layout, share the result, including failures. Practical evidence beats theoretical claims of universal compatibility.

## 📜 License

No license terms are specified here because the supplied scripts do not declare a license. The repository maintainer should choose and add a `LICENSE` file before inviting redistribution or reuse under open-source terms.

## 🙏 Credits

Built for a keyboard-first Windows workflow, inspired by the convenience of PowerToys cursor hiding, the flexibility of AutoHotkey, the keyboard navigation of Neru, and the eternal human desire for one less distracting thing on the screen.

Thanks to the maintainers of those tools and the folks documenting the Win32 API. Without them, I would probably still be glaring at the right edge of Visual Studio Code.

---

**May your windows remain fullscreen, your hints stay short, and your mouse enjoy a quiet retirement.** 🥷🧘⌨️

*No mice were harmed in the making of this script. One was given a one-pixel apartment.* 🐭🏠
