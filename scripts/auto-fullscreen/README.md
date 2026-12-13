# 🖥️ AutoFullScreen Ninja 🥷

_A sneaky little AHK script that toggles fullscreen based on your mouse habits. It started as a few lines of automation. Then BlueStacks happened._

![Platform](https://img.shields.io/badge/platform-Windows%2010%20%2F%2011-0078D4)
![AutoHotkey](https://raster.shields.io/badge/AutoHotkey-v1.1.33%2B-334455.png)
![BlueStacks](https://img.shields.io/badge/BlueStacks%205-native%20controls-238636)

> **You chill. It fullscreens.** ✨
>
> Real mouse near an edge? Your controls come back. Keyboard-driven cursor teleportation? Nothing happens. Android emulator with opinions about window management? We have a plan for that now, too.

## 📚 Contents

- [What is this sorcery?](#-what-is-this-sorcery)
- [Supported applications](#-supported-applications)
- [How it works](#-how-it-works)
- [Installation](#-installation)
- [Keyboard shortcuts](#-keyboard-shortcuts)
- [BlueStacks 5: the boss fight](#-bluestacks-5-the-boss-fight)
- [Settings](#-settings)
- [Portable configuration and logs](#-portable-configuration-and-logs)
- [Troubleshooting](#-troubleshooting)
- [Architecture and maintenance](#-architecture-and-maintenance)
- [Known limitations](#-known-limitations)
- [Contributions and kudos](#-contributions-and-kudos)

## ✨ What is this sorcery?

AutoFullScreen Ninja is a Windows desktop automation script built with **AutoHotkey v1.1** for people who like their applications fullscreen, their desktops clean, and their hands on the keyboard. 🧘

It maximizes supported applications on focus, enters fullscreen when the physical mouse becomes idle, and brings back window controls when you intentionally move the mouse into the top or bottom edge of the screen. No more fumbling with `F11` like it's a secret handshake.

It also plays nicely with keyboard-driven navigation tools such as Neru. Those tools often move the cursor programmatically, and the original script treated every cursor jump as a request to leave fullscreen. A productivity tool interrupting another productivity tool: truly a modern tragedy. 🎭

### 🎯 Features at a glance

- **Automatic fullscreen:** a one-second mouse-idle threshold, with state and input guards.
- **Maximize on focus:** supported regular windows don't have to float around like lost desktop islands. 🏝️
- **Intentional edge gestures:** a 45-pixel band at the top and bottom, with a 300 ms dwell.
- **Physical input awareness:** Windows Raw Input distinguishes device movement from ordinary synthetic cursor jumps.
- **Multi-monitor awareness:** edge and fullscreen checks use the active window's monitor, not a hard-coded primary screen.
- **Native BlueStacks controller:** learned Maximize button, verified window states, native F11, startup grace period and bounded recovery.
- **Persistent, portable calibration:** an INI file beside the script. No ritual after every reboot. 📦
- **Safety interlocks:** no blind emulator toggling, no endless retry loops and no switching while a modifier or mouse button is physically held.

## 🧰 Supported applications

The current `programs` group is an explicit allowlist. The Ninja is sneaky, not indiscriminate. 🥷

| Application | Executable | Controller |
| --- | --- | --- |
| 🌐 Google Chrome | `chrome.exe` | Generic |
| 🦁 Brave | `brave.exe` | Generic |
| 💻 Visual Studio Code | `Code.exe` | Generic |
| 🛠️ IntelliJ IDEA | `idea64.exe` | Generic |
| 🐍 PyCharm | `pycharm64.exe` | Generic |
| 🚀 Postman | `Postman.exe` | Generic |
| 🎨 Figma | `Figma.exe` | Generic |
| 🧠 Anki | `Anki.exe` | Generic |
| 🔎 Everything (file search) | `Everything.exe` | Generic |
| 🎮 BlueStacks 5 App Player | `HD-Player.exe` | Dedicated native controller |
| 📱 MuMu Player | `MuMuNxDevice.exe` | Generic |
| 📄 Xodo / hosted Windows apps | `ApplicationFrameHost.exe` | Generic; broad process match |

Want to add an app? Find its process name with AutoHotkey's **Window Spy**, then add it to the `WINDOW GROUPS` section:

```ahk
GroupAdd, programs, ahk_exe YourApp.exe
```

The generic controller assumes the app understands `F11` as a fullscreen toggle. Test it manually first. Not every window wants to become a ninja. 🪟

## 🧠 How it works

### 1. Regular apps: the short story

1. The timer checks the foreground window approximately every **100 ms**.
2. On focus, a supported app is maximized unless it already covers its monitor according to the fullscreen heuristic.
3. Once the mouse has been idle for **1,000 ms**, the script can send `F11` to enter fullscreen.
4. Actual mouse-device movement into the top or bottom **45 px** band arms an edge gesture. Remaining there for **300 ms** triggers fullscreen exit, provided the window and input guards still pass.
5. While an intentional edge hold is active, the window stays out of fullscreen. Move away and let the mouse become idle again to resume fullscreen.

```mermaid
flowchart TD
    A[Supported foreground window] --> B[Maximize if needed]
    B --> C[Wait for physical mouse idle]
    C --> D[Send F11]
    D --> E[Fullscreen]
    E --> F[Physical motion into top or bottom edge]
    F --> G[300 ms edge dwell]
    G --> H[Send F11 and keep controls accessible]
    H --> I[Pointer leaves edge]
    I --> C
```

The diagram shows the intended generic flow, not a promise that every application's F11 behavior or rendering will be identical. The generic controller uses window/monitor geometry, whereas BlueStacks uses its own state classifier.

### 2. Neru compatibility: a mouse is not always a mouse 🐭

A keyboard-driven hint selection can teleport the pointer, click a target, and restore the pointer before you've even blinked. None of that should be mistaken for an intentional trip to the edge.

The script registers for Windows `WM_INPUT` (`RIDEV_INPUTSINK`) and samples actual `RAWMOUSE` movement packets. To arm an edge gesture, the packet must be recent (within `RawFreshMs`), associated with the same foreground window, and located in the same edge band as the current cursor. The timer then checks the dwell and rechecks position before toggling.

The AHK mouse hook also enables the physical mouse idle measurement (`A_TimeIdleMouse`). Keyboard activity by itself is not the mouse-idle clock, although held modifiers and mouse buttons prevent transitions.

Ordinary synthetic pointer motion alone does not arm an edge exit. This is an input-source filter, not magical hardware authentication: virtual mouse drivers and unusual devices can behave differently. If Raw Input registration fails, the script disables automatic physical edge exit rather than falling back to cursor-coordinate guesses. 🚧

## 🚀 Installation

### 🔧 Prerequisites

- Windows 10/11; developed and exercised on Windows 11.
- [AutoHotkey **v1.1.33+**](https://www.autohotkey.com/) — **not v2**. The script explicitly declares its v1 requirement. v1 is a legacy runtime; a v2 port would be a separate project.
- A writable directory for the script and its BlueStacks configuration/log files.
- Neru is optional; BlueStacks is optional. An urge to automate everything is strongly encouraged. 🤓

### 📦 Setup

1. Download or clone the project and locate the main `.ahk` file. The examples below use `auto-fullscreen-neru-bluestacks.ahk`; use the actual filename in your checkout.
2. Run it using AutoHotkey v1.1. A tray icon appears; regular-app automation is ready to go.
3. If you use BlueStacks, complete the [one-time calibration](#-one-time-calibration).
4. If upgrading, exit every older instance first. `#SingleInstance Force` is not a universal exorcism for scripts with different filenames. 👻

### 🔁 Start automatically with Windows (optional)

The current script does **not** install its own startup shortcut. Press `Win+R`, enter `shell:startup`, and create a shortcut to the script there. If needed, point the shortcut at the AutoHotkey v1 executable and pass the script's full path as an argument.

Update an existing shortcut when renaming or replacing the script, and avoid launching duplicate versions from Startup and a task scheduler. Keep the INI beside the active script so its calibration follows it into the next session.

## ⌨️ Keyboard shortcuts

| Shortcut | Context | Action |
| --- | --- | --- |
| `F11` | Outside BlueStacks | Passes through to the application and toggles the global automation pause |
| `Shift+F11` | Global | Pause/resume automation without forwarding an ordinary F11 |
| `F11` | BlueStacks | Native manual fullscreen toggle; clears the local transition lock and allows a short settling period |
| `Ctrl+Alt+F9` | BlueStacks, normal window | Learn native Maximize button; disables BlueStacks automation until explicitly re-enabled |
| `Ctrl+Alt+F6` | BlueStacks | Enable/disable BlueStacks automation and persist the preference; clears local pending/blocked transitions |

The system tray also provides **Pause / resume automation**, **BlueStacks: open diagnostic log**, and **BlueStacks: enable / disable native automation**.

`F2` is **not bound**. It enjoyed a brief but entirely fictional career in an earlier README. 🫡

## 🎮 BlueStacks 5: the boss fight

> It was supposed to be a fullscreen toggle. It became a lesson in Win32, Qt, synthetic input, state machines, persistence, timing and humility. 🚧

BlueStacks draws its own Qt interface and maintains internal window state. During development, Windows-level maximization could make the window look maximized and even report `IsZoomed() = 1`, while the emulator's subsequent fullscreen transition would expose the desktop or restore a tiny window in the corner. Repeated toggles could make the whole thing oscillate.

The solution was to **use the emulator's own Maximize button**, verify the resulting state, and only then invoke its native `F11` shortcut. A separate, empirically tuned startup delay gives BlueStacks time to accept the first fullscreen command.

### 🧩 The state machine

These are the signatures observed on the development machine (1600 × 900 monitor, 96 DPI). The values are diagnostic examples, not hard-coded screen dimensions.

| State | Example Win32 style | `IsZoomed` | `showCmd` | Geometry |
| --- | --- | --- | --- | --- |
| Normal (`normal`) | `0x96030000` | 0 | 1 | May be smaller than monitor |
| Native maximized (`max`) | `0x97030000` | 1 | 3 | Frame and client cover work area |
| Native fullscreen (`full`) | `0x96000000` | 0 | 1 | Frame and client cover monitor |
| Unknown | Other / inconsistent | — | — | No automatic transition |

The detector tests the relevant style bits (`0x01030000` mask), `IsZoomed`, `GetWindowPlacement`, DWM visible frame and client geometry. It also checks the player executable, Qt main-window class, visibility and ownership. **A 1600 × 900 window alone is not proof of native fullscreen.**

```mermaid
flowchart TD
    N[Normal window] -->|Learned native Maximize click| M[Verify native maximization]
    M --> W[First entry only: startup guard and mouse idle]
    W -->|F11| F[Verify native fullscreen]
    F -->|Physical edge dwell: F11| X[Verify native maximized state]
    X --> H[Keep maximized while edge held]
    H -->|Edge released and mouse idle| F
```

Every automatic toggle must start from the expected native state. Pending transitions must settle before another is sent. Unexpected or unrecognized states do not authorize a blind F11. BlueStacks never goes through the generic `WinMaximize` / fullscreen handler.

### 🎯 One-time calibration

No sidebar dependency, no fullscreen-button calibration, no hard-coded screen coordinates. Just teach the Ninja where one button lives.

1. Exit older AutoFullScreen scripts and run the current one.
2. Launch BlueStacks in its **ordinary, non-maximized** windowed state. Arrange its interface as you intend to use it (including your preferred sidebar visibility).
3. Hover the cursor over **BlueStacks' own Maximize button** in its title bar. Do **not** click it yet.
4. Press **`Ctrl+Alt+F9`**. A notification confirms the saved profile; automation is intentionally disarmed after capture.
5. Move the pointer away from the edge, then press **`Ctrl+Alt+F6`** once to enable automation.
6. Let the script maximize BlueStacks and enter fullscreen automatically. Allow the initial startup guard to finish; don't manually press F11 during this verification.
7. Physically move to the top or bottom edge for the dwell period, confirm that BlueStacks returns to maximized, then move away and let it re-enter fullscreen.

The native Maximize click temporarily moves the pointer to the learned button, checks the window and hit target, and restores the previous pointer position if no movement was detected in the meantime. Fullscreen entry and exit use F11, with no need to keep the sidebar open. 😌

### ⏱️ The famous ten seconds

We eventually found that BlueStacks could ignore synthetic F11 immediately after launch even when correctly maximized. It would work later, after manual intervention, and the safety lock made this look like a forgotten INI preference. The logs proved otherwise.

A **60-second first-entry delay** confirmed startup timing was a useful workaround. After tuning, **10 seconds** was the shortest delay the maintainer found reliably usable on their setup. 🎉

```ahk
; Only the first fullscreen entry of a newly observed BlueStacks window.
BlueFirstEntryDelayMs := 10000
```

> The original startup-test build shipped with `60000` for diagnosis. If you are using that build, change only this value to `10000` to match the tested everyday configuration.

- The delay starts when a valid new player window is first observed by the controller (not necessarily when the process actually launched).
- Native maximization is not held back by this startup guard; it still waits for ordinary state/input checks and mouse idle.
- Once the first stable native fullscreen state is confirmed, later edge exits and fullscreen re-entries do **not** wait ten seconds again. The normal one-second idle threshold applies, subject to the usual guards.
- A new player window/process, or a script restart that loses its in-memory history, starts a new first-entry check.
- Ten seconds is a tested local minimum, not a universal BlueStacks guarantee. On slower machines or cold boots, use `15000`, `30000`, or the previously successful `60000` if necessary.

### 🛡️ Safety and recovery

The startup-test lineage sends F11 using `SendEvent` (10 ms key delay, 45 ms keypress duration). If an entry goes unconfirmed after the transition timeout, **one** delayed `ControlSend` retry is allowed only when the verified maximized source signature remained unchanged in all available observations and focus was not lost. The retry must pass the usual source-state and input guards. No retry is issued for a failed exit or ambiguous state.

If the retry fails, or the native button cannot be activated safely, the player controller blocks further automatic transitions rather than repeatedly toggling. This is a temporary runtime lock, **not** a change to the saved enabled preference. A manual F11 or disabling and re-enabling BlueStacks automation clears that lock. The lock may also disappear with a new window/process.

## ⚙️ Settings

All tuning values are near the top of the `.ahk` file. Times are in milliseconds, because apparently seconds weren't dramatic enough. ⏳

### Global / generic controller

| Variable | Value | Purpose |
| --- | ---: | --- |
| `IdleMs` | `1000` | Physical mouse idle threshold before entry |
| `Margin` | `45` | Top/bottom edge band in screen-coordinate pixels |
| `EdgeDwellMs` | `300` | Intentional edge dwell before fullscreen exit |
| `CheckIntervalMs` | `100` | Timer sampling interval |
| `RawFreshMs` | `250` | Maximum age of a raw device event used to arm an edge |
| `EntryGraceMs` | `0` | Optional extra generic delay after leaving a windowed edge |
| `ToggleCooldownMs` | `1200` | Generic fullscreen transition cooldown |
| `FullTolerancePx` | `2` | Generic window/monitor rectangle tolerance |
| `RequireDeviceHandle` | `true` | Generic controller rejects device-less Raw Input packets |

The old 10-second generic `EntryGraceMs` is no longer the default. **Do not confuse it with the BlueStacks startup guard.** Increasing it would affect ordinary apps after windowed edge use, not fix BlueStacks startup.

### BlueStacks-specific controller

| Variable | Value | Purpose |
| --- | ---: | --- |
| `BlueFirstEntryDelayMs` | `10000` | Recommended tested configuration; startup-test source originally `60000` |
| `BlueStableMs` | `750` | Stable observed native state before dispatch / confirmation |
| `BlueTransitionMs` | `5000` | Time allowed for a native transition to be confirmed |
| `BlueEntryRetryDelayMs` | `1000` | Delay before the single guarded entry retry |
| `BlueLogPath` | `A_ScriptDir` + log filename | Append-only diagnostic log |
| `BlueIni` | `A_ScriptDir` + INI filename | Persistent calibration and opt-in |

BlueStacks also uses `IdleMs`, `Margin`, `EdgeDwellMs`, `RawFreshMs` and the timer interval. It samples physical screen coordinates, permits device-less raw movement packets for its own controller (e.g. precision touchpads), and has a fixed two-pixel frame/client coverage tolerance in `BlueCovers()`.

These are thresholds, not guaranteed end-to-end latencies. Focus, state stability, held modifiers/buttons, transition confirmation and fresh physical movement can legitimately postpone an action.

## 📦 Portable configuration and logs

The current source stores both sidecar files beside the script:

```ahk
BlueLogPath := A_ScriptDir "\auto-fullscreen-bluestacks.log"
BlueIni := A_ScriptDir "\auto-fullscreen-bluestacks.ini"
```

```text
auto-fullscreen/
├── README.md
├── auto-fullscreen-neru-bluestacks.ahk  # example main script filename
├── auto-fullscreen-bluestacks.ini       # generated; local calibration
└── auto-fullscreen-bluestacks.log       # generated; diagnostic history
```

### 🗺️ What is in the INI?

```ini
[NativeControls]
ShortcutEnabled=1

[Native_max]
1542x900_96=84,12,1542,900,96
```

The example profile has the following format:

```text
WIDTHxHEIGHT_DPI=rightOffset,topOffset,width,height,dpi
```

`rightOffset` is the horizontal distance from the frame's right edge to the learned point; `topOffset` is the distance from its top. The script reconstructs the point using the current frame and verifies that the point is still on the intended main window. Profiles are selected by window size (within two pixels) and DPI, so multiple layouts can be learned. This is position calibration, **not** automatic semantic recognition of a Maximize button.

`ShortcutEnabled=1` enables BlueStacks automation **only if at least one valid Maximize profile is loaded**. Capture writes `ShortcutEnabled=0`; `Ctrl+Alt+F6` writes the new preference and checks read-back. You should not need to recalibrate or enable it on each launch.

### 🔄 Migrating from older builds

Back up the **script and INI together**. The log is not required for automation to work. If the directory is read-only or cloud syncing interferes, use a writable local folder and check the startup log before assuming the script forgot something.

For a public repository, consider adding these entries to `.gitignore`:

```gitignore
auto-fullscreen-bluestacks.ini
auto-fullscreen-bluestacks.log
```

Calibration is machine-specific. Logs can expose local paths, timestamps, window handles, DPI and process IDs. Review/redact them before sharing publicly. The script appends diagnostics locally; there is no log rotation in the current build. 🧹

## 🐛 Troubleshooting

### Start with the log, not another rewrite 🔍

Use the tray action **BlueStacks: open diagnostic log**, or open `auto-fullscreen-bluestacks.log` next to the running script. Look at the latest startup marker; the log may include older runs and older versions.

Healthy startup should look roughly like this (handles and times omitted):

```text
INI load: ... | exists=1
INI load: ShortcutEnabled=1 | valid max profiles=1 | effective enabled=1
New player ...; first-entry startup guard=10000ms
OBSERVED normal ... style=0x96030000
NATIVE CLICK max ... from normal
CONFIRMED max ... style=0x97030000
controller: first fullscreen entry: waiting for startup readiness guard
NATIVE F11 max -> full method=event ...
CONFIRMED full ... style=0x96000000
physical edge armed side=-1 state=full
NATIVE F11 full -> max method=event ...
CONFIRMED max ... style=0x97030000
physical edge released
NATIVE F11 max -> full method=event ...
CONFIRMED full ... style=0x96000000
```

The `first-entry startup guard` message may be absent when the guard has already elapsed. `OBSERVED` reports a sample; `CONFIRMED` indicates the controller accepted the stable transition. `side=-1` is the top edge; `side=1` is the bottom edge.

| Symptom | What to check / do |
| --- | --- |
| Regular apps never enter fullscreen | Check the global tray pause, allowlist and native F11 support. `F11` outside BlueStacks also toggles the global pause. |
| Edge gestures do nothing | Check Raw Input registration, the active app and the top/bottom band. Use physical mouse movement and dwell, not just a Neru jump. For generic precision-touchpad issues, test `RequireDeviceHandle := false` (less strict filtering). |
| BlueStacks starts with `enabled=0` | Check `INI load`, exact path, existence, valid profile count and saved `ShortcutEnabled`. Enable once with `Ctrl+Alt+F6` after successful calibration. |
| `layout differs from calibration` | Learn the Maximize button again for the actual normal window size and DPI; a changed sidebar/layout may also require fresh calibration. |
| Tiny corner window / desktop visible behind emulator | Do not substitute Windows `WinMaximize` or force a resize. Verify native Maximize and F11 manually with automation off; restore a usable normal window and recalibrate if needed. |
| `waiting for startup readiness guard` | Expected on the first entry. Check `BlueFirstEntryDelayMs` and wait for it to expire with the mouse idle. |
| First F11 ignored / `FAILED transition to full` | Increase the first-entry delay, restart BlueStacks and test before any manual F11. If already blocked, use manual F11 or toggle BlueStacks automation off/on. This is not necessarily an INI problem. |
| `physical edge held; keep maximized` | Intentional! Move the real mouse away from the edge, then allow the idle timer to run. |
| `modifier or mouse button held` | Release modifiers or mouse buttons; the script avoids switching during a drag or shortcut chord. |
| `unrecognized window state; no action` | The emulator does not match a known native signature. Record the log; do not loosen the checks blindly. |
| Duplicate toggles / flicker | Exit older AHK versions, inspect startup shortcuts, and ensure only one fullscreen controller is running. |

If the first-entry failure remains even at a longer delay, try manual F11 after the failure and record whether it succeeds. The original investigation found that simulated F11 often worked after the first physical F11. Disabling gamepad detection did not resolve the issue on the development machine; the startup guard did. The exact internal BlueStacks readiness mechanism remains unknown.

### ♻️ Clean recalibration (only if needed)

1. Close BlueStacks and exit the AHK script.
2. Rename the INI to `.ini.bak` and, optionally, the log to `.log.bak`.
3. Start the script, then BlueStacks. Confirm `exists=0`, no valid profiles, and `effective enabled=0`.
4. Repeat the [one-time calibration](#-one-time-calibration), then enable with `Ctrl+Alt+F6`.
5. Verify the first entry, top and bottom edges, and subsequent re-entry. Restart the emulator and then the script (or Windows) to verify persistence.

A clean calibration won't magically fix an emulator that isn't ready to accept F11. We tested that too. 🫠

## 🏗️ Architecture and maintenance

The code deliberately separates two state machines instead of teaching the generic controller every peculiar thing one emulator does.

| Section / function | Responsibility |
| --- | --- |
| Settings / `GroupAdd` | Timing, thresholds and application allowlist |
| `CheckFullscreen()` | Foreground dispatch, generic focus maximization and edge/idle state machine |
| `RegisterRawMouse()` / `OnRawMouse()` | Device input registration and event snapshots; separate generic and BlueStacks streams |
| `GetWindowMonitor()` / `GetEdgeSide()` / `IsFullscreen()` | Generic monitor and geometry checks |
| `BlueCheck()` / `BlueLoseFocus()` | Per-window/PID emulator state, pending transitions, startup guard, edge intent and failure locks |
| `BlueRead()` / `BlueCovers()` | DPI-aware native classification using Win32/DWM data |
| `BlueClickControl()` | Calibrated native Maximize click with focus, hit-target and cursor checks |
| `BlueToggleNativeFullscreen()` | State-checked F11 delivery and guarded fallback |
| `BlueCapture()` / `BlueLoadPoints()` / `BlueToggleEnabled()` | Capture, persistent profiles and opt-in |
| `BlueManualF11()` / `BlueLog()` | Manual recovery and local diagnostic trace |

### 🧪 Before changing anything

The hard-earned invariants:

- Keep generic and BlueStacks behaviors isolated; don't rewrite the regular-app controller to fix an emulator bug.
- Native maximize **then verify** before entering BlueStacks fullscreen. Never use geometry alone, forced resize or an unchecked toggle as a substitute.
- Preserve first-entry startup timing separately from regular re-entry timing. Preserve bounded retries, the fail-closed checks, and local vs persistent enable states.
- Retain the raw physical-input requirement; never turn every cursor teleport into an edge gesture.
- Keep calibration portable and reject unfamiliar layouts instead of guessing a click target.

Regression checklist for changes:

- [ ] Regular app: focus/maximize, idle entry, physical top and bottom edge exit, re-entry.
- [ ] Neru or another synthetic-pointer tool: near-edge hint clicks don't trigger unwanted exit.
- [ ] BlueStacks: first launch maximizes natively, then enters fullscreen without manual F11.
- [ ] BlueStacks: edge hold preserves maximized controls; leaving the edge permits re-entry.
- [ ] BlueStacks: repeated close/reopen and full Windows reboot, with existing INI and no rearming.
- [ ] BlueStacks: no sidebar requirement; verify learned button for current layout/DPI.
- [ ] Pause/resume, manual F11, and local failure recovery behave as documented.
- [ ] Verify multiple monitors, scaling and unusual input devices if your change affects geometry or Raw Input.

### 📜 A brief history of the boss fight

| Chapter | What we learned |
| --- | --- |
| The humble F11 script | Mouse idle + edge movement is a delightful little productivity trick. |
| Enter Neru | Physical intent matters more than cursor coordinates. Raw Input replaced jump-distance guesses. |
| The tiny square of doom | A window looking big is not the same as a correctly maximized native emulator window. |
| The native-control probe | Manual Maximize → fullscreen → exit revealed distinct Qt/Win32 state signatures. |
| Native Maximize + F11 | Respecting BlueStacks' own window management fixed the fullscreen cycle without an open sidebar. |
| The mysterious reboot failure | Persistence was working; ignored early F11 commands activated the safety lock. |
| The ten-second truce | A startup-only grace period made the automation survive relaunches, while ordinary re-entry remained fast. |

What began as a small script now has real input handling, per-window state, persistent configuration, instrumentation and defensive transitions. Sometimes the most productive line of code is the one that says **not yet**. 🥷

## 🚧 Known limitations

- Generic fullscreen detection is geometry-based. Apps with unusual borderless/maximized behavior or nonstandard F11 shortcuts may not work as expected.
- BlueStacks support is based on observed BlueStacks 5 Qt window behavior. A future version, UI layout, shortcut reassignment, monitor change or DPI change may require calibration or a classifier update.
- Calibration validates window hit targets and geometry, not the semantic identity of the button. If controls move inside an otherwise identical frame, recalibrate before enabling.
- Native maximization uses a real synthetic click and may briefly move the cursor. Fullscreen toggles do not require pointer movement. The script cannot guarantee that another input utility never interferes.
- Raw Input reduces false triggers from synthetic jumps, but virtual devices and unusual drivers can emit device-like events. BlueStacks's relaxed device-handle rule is deliberately scoped to the emulator.
- Elevated target applications, noninteractive desktops, missing Win32 APIs, or restricted input injection can cause actions to fail. Run the script in the normal interactive Windows session; avoid unnecessary elevation.
- The ten-second startup setting is verified on the maintainer's setup, not on every machine, emulator version or cold boot. There is no automated Windows integration test suite in the supplied source.
- If your cat actually moves the mouse, the Ninja will correctly interpret that as physical input. The cat is now part of QA. 🐈

## 🙌 Contributions and kudos

Feel free to fork, modify, report bugs or suggest improvements. Include the AHK and BlueStacks versions, monitor/DPI setup, exact reproduction steps and a redacted diagnostic log for emulator issues. A before/after recording is especially useful for distinguishing window geometry from native fullscreen behavior.

This project is an exercise in making the computer adapt to the user rather than the other way around — and in remembering that simple UX often hides surprisingly interesting engineering. 🛠️

Useful references: [AutoHotkey v1 documentation](https://www.autohotkey.com/docs/v1/), [Windows Raw Input](https://learn.microsoft.com/en-us/windows/win32/inputdev/raw-input), [Win32 window styles](https://learn.microsoft.com/en-us/windows/win32/winmsg/window-styles), and the [BlueStacks Help Center](https://support.bluestacks.com/).

---

**Happy full-screening. May your windows be maximized, your cursor be intentional, and your emulators be ready before you press F11.** 🖥️🥷✨
