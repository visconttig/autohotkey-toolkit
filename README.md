# 🕶️ BlueStacks F.lux Manager

**Automatically give your eyes a break from F.lux while BlueStacks Player is in focus.**  
Because sometimes you're watching IPTV, sometimes you're taking vocabulary notes, and sometimes Windows just needs one tiny script to keep the lighting situation civilized.

> **The deal:** When BlueStacks Player becomes the active window, this AutoHotkey script sends F.lux's `Alt + End` shortcut to turn F.lux off. When BlueStacks loses focus, it sends the shortcut again to turn F.lux back on.

No mouse clicking. No remembering to toggle F.lux. No repeatedly hammering the shortcut like it owes you money.

---

## ✨ Features

- 🎯 **Focus-aware:** reacts to whether BlueStacks is the active window—not merely whether its process is running.
- 🔁 **Transition-based:** sends the shortcut only when the desired state changes.
- 🧠 **Multitasking-friendly:** switching between BlueStacks, VS Code, a browser, or another app automatically restores F.lux.
- 📺 **Great for passive viewing:** BlueStacks can stay focused while you're watching IPTV; you don't need to interact with it.
- 🪶 **Lightweight:** checks the active window every 500 milliseconds.
- 🧯 **Exit cleanup:** attempts to re-enable F.lux if the script exits while it believes F.lux is disabled.
- 🛠️ **Easy to configure:** the target executable and polling interval are clearly separated from the monitoring logic.

## 🧩 Why does this exist?

F.lux adjusts display color temperature to reduce blue light exposure, which is useful for general desktop use. But some apps—such as media players, games, and Android emulators—may look better with the display's normal color profile.

The annoying part is context switching:

1. Open BlueStacks.
2. Remember to disable F.lux.
3. Switch to your notes or browser.
4. Remember to enable F.lux again.
5. Forget step 4.
6. Wonder why your desktop looks like it has been marinated in orange juice.

This script automates that tiny workflow.

It does **not** detect whether BlueStacks is playing a video, whether you're interacting with it, or whether a particular app is open inside the emulator. It simply checks whether a window belonging to `HD-Player.exe` is currently active.

## ⚙️ Requirements

- 🪟 Windows
- [AutoHotkey v1.1](https://www.autohotkey.com/) — this script uses **v1 syntax** and is not an AutoHotkey v2 script.
- [f.lux](https://justgetflux.com/) installed and running.
- F.lux configured with the keyboard shortcut **`Alt + End`** to toggle its effect.
- BlueStacks Player, whose detected executable is `HD-Player.exe`.

> **Keyboard note:** You do not need a physical End key. AutoHotkey can synthesize it with `{End}` when sending `!{End}` (`!` means Alt). Whether F.lux receives the shortcut still depends on its hotkey configuration and Windows/input conditions.

## 🚀 Getting started

### 1. Install AutoHotkey v1.1

Install AutoHotkey **v1.1**. If you already have AutoHotkey v2 installed, make sure this script is launched with the v1.1 interpreter.

### 2. Configure F.lux

Open F.lux and configure its toggle shortcut to:

```text
Alt + End
```

Test the shortcut using an available way to send it, or temporarily use an on-screen keyboard if your physical keyboard has no End key.

**Important:** The script assumes F.lux is enabled when the script starts. Make sure that assumption is true.

### 3. Save the script

Save the code below as:

```text
BlueStacks_Flux_Manager.ahk
```

### 4. Run it

Double-click the `.ahk` file, or launch it using the AutoHotkey v1.1 interpreter.

The script runs quietly in the background. To stop it, use the AutoHotkey tray icon's **Exit** option.

---


## 🧠 How it works

### 1. It identifies the BlueStacks window

```autohotkey
blueStacksWindow := "ahk_exe HD-Player.exe"
```

The script uses AutoHotkey's `WinActive()` function to check whether the active window belongs to the `HD-Player.exe` process.

That means:

- BlueStacks focused → match.
- BlueStacks running in the background → no match.
- BlueStacks minimized → no match.
- Another application focused → no match.

### 2. It checks every 500 milliseconds

```autohotkey
SetTimer, CheckActiveWindow, %checkInterval%
```

The timer periodically runs the monitoring routine. This is polling: the script checks the current active window at regular intervals rather than subscribing to a Windows focus-change event.

A 500 ms interval is a practical balance between responsiveness and simplicity. The actual response can be delayed by roughly one polling interval, plus normal Windows scheduling and input-delivery time.

### 3. It remembers the state it expects F.lux to be in

```autohotkey
fluxIsDisabled := false
```

This variable is the script's state tracker:

- `false` means the script believes F.lux is enabled.
- `true` means the script believes F.lux is disabled.

The script starts with `false` because it assumes F.lux is enabled.

### 4. It toggles only when necessary

```autohotkey
if (blueStacksIsActive && !fluxIsDisabled)
```

If BlueStacks is active and F.lux is believed to be enabled, the script sends the shortcut once and updates its state tracker.

When focus leaves BlueStacks:

```autohotkey
else if (!blueStacksIsActive && fluxIsDisabled)
```

It sends the shortcut once more and updates the tracker.

If the active window doesn't change, neither condition triggers a shortcut. So the timer can keep checking without repeatedly toggling F.lux.

### 5. It attempts cleanup on exit

```autohotkey
OnExit, RestoreFluxOnExit
```

If the script exits while its state tracker says F.lux is disabled, the exit routine sends the toggle shortcut once to restore the expected enabled state.

This is best-effort cleanup, not a guarantee: it depends on F.lux still running, its shortcut still being configured, and Windows accepting the simulated input.

---

## 🔄 Expected behavior

| Situation | Expected F.lux state | Shortcut sent? |
|---|---|---|
| Script starts (F.lux already enabled) | Enabled | No |
| BlueStacks becomes active | Disabled | `Alt + End` |
| BlueStacks stays active | Disabled | No |
| Switch to VS Code | Enabled | `Alt + End` |
| Switch to a browser | Enabled | No |
| Return to BlueStacks | Disabled | `Alt + End` |
| Exit script while F.lux is disabled | Enabled (attempted) | `Alt + End` |

## 🧪 Testing checklist

- [ ] Confirm F.lux is enabled before starting the script.
- [ ] Start the script.
- [ ] Focus the BlueStacks Player window and confirm F.lux turns off.
- [ ] Leave BlueStacks focused for at least a minute; confirm F.lux does not keep toggling.
- [ ] Switch to another application and confirm F.lux turns back on.
- [ ] Switch between several applications and confirm the behavior remains consistent.
- [ ] Return to BlueStacks and confirm F.lux turns off again.
- [ ] Exit the script while BlueStacks is focused and confirm it attempts to restore F.lux.

## ⚠️ Known limitations

This script intentionally keeps things simple. A few details are important:

1. **The state is assumed, not detected.** `fluxIsDisabled` records what the script expects to be true. It does not query F.lux for its actual state.
2. **Avoid manual toggling while the script runs.** If you manually toggle F.lux, the script's internal state can become out of sync. The next automatic toggle may then produce the opposite of the desired result.
3. **The startup assumption matters.** Start the script only when F.lux is enabled. If F.lux starts disabled, the first transition can invert the wrong state.
4. **The exit handler is best-effort.** A forced termination, system crash, power loss, or an unavailable F.lux hotkey can prevent cleanup.
5. **The shortcut must remain available.** If another application intercepts `Alt + End`, or F.lux's shortcut changes, the script may not work as expected.
6. **Focus is the only signal.** The script does not inspect BlueStacks content, playback state, or user interaction.

## 🛠️ Configuration

The two most useful settings are at the top of the script:

```autohotkey
; BlueStacks Player executable.
blueStacksWindow := "ahk_exe HD-Player.exe"

; How frequently to check the active window (milliseconds).
checkInterval := 500
```

If BlueStacks changes its executable name, update `blueStacksWindow` to match the new process.

If you want a different polling interval, change `checkInterval`. Lower values can make transitions feel faster, but cause more frequent checks. Higher values reduce check frequency but can make switching feel slower.

## 🗺️ Possible future improvements

The current version is intentionally small and beginner-friendly. Potential next steps:

- 🔌 Replace the toggle shortcut with a direct F.lux enable/disable mechanism, if a reliable supported control method is available.
- 🔍 Detect or reconcile F.lux's actual state instead of relying on an assumption.
- 🧰 Add a small configuration section for multiple target applications.
- 🪟 Add optional tray notifications or a debug mode.
- 🧪 Add more robust handling for script reloads and unexpected shutdowns.

The biggest upgrade would be replacing the blind toggle with an explicit state-setting mechanism. Until then, the script's state assumption is the trade-off that keeps this version simple.

---

## 🤝 Contributing

Suggestions, bug reports, and improvements are welcome. If you find a way to make the script more reliable without turning it into a 900-line framework, that's especially welcome.


---

<p align="center">
  <strong>Made for multitaskers and people who refuse to manually toggle one more thing. 🧡</strong>
</p>
