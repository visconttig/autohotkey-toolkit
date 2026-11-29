<div align="center">

# ⚡ AutoHotkey Toolkit

### The Hitchhiker’s Guide to Making Windows Behave

![Windows](https://img.shields.io/badge/Platform-Windows-0078D4?logo=windows&logoColor=white)
![AutoHotkey v1.1](https://img.shields.io/badge/AutoHotkey-v1.1-334455.svg?style=flat&logo=autohotkey&logoColor=white)
![Projects](https://img.shields.io/badge/Projects-9-blueviolet)
![Caffeine](https://img.shields.io/badge/Powered_by-Caffeine-6F4E37)
![Patience](https://img.shields.io/badge/Patience_with_Windows-0%25-red)

**Nine projects. One repository. An unreasonable grudge against repetitive tasks.**

*Because I bought a computer to do things for me, not to spend my life doing things for my computer.*

[Meet the scripts](#-meet-the-usual-suspects) · [Getting started](#-getting-started-the-summoning-ritual) · [Startup](#-operation-anti-chernobyl) · [Documentation](#-the-sacred-texts)

</div>

---

## 🤦 It all started with a perfectly reasonable request...

I wanted my computer to remember my brightness settings.

Windows had other plans.

Then I wanted my headphones to remember their volume. My terminal to remember my directory. My keyboard to navigate text without requiring a diplomatic visit to the mouse. And my apps to know when to go fullscreen.

Apparently, these were unreasonable demands.

So, instead of accepting my fate, I did what any perfectly well-adjusted developer would do: I started writing AutoHotkey scripts. One became two. Two became several repositories. Eventually, even the scripts needed a script to launch the scripts.

And here we are.

Welcome to my little **AHK-powered empire**: a modular collection of Windows automation tools, built to eliminate unnecessary clicks, repetitive keystrokes, and the occasional existential crisis.

## 🧙 Meet the usual suspects

Every project has its own home in this monorepo. Pick the one that solves your particular flavor of Windows-induced suffering, or browse the entire collection.

| Project | What it actually does | Why it exists |
| :--- | :--- | :--- |
| 🧠 [Vim Navigation](scripts/vim-navigation/) | System-wide Vim-style movement, editing, selections, repeat counts, and spacebar navigation. | Your mouse is a digital rodent. Stop negotiating with it. |
| 🥷 [AutoFullScreen Ninja](scripts/auto-fullscreen/) | Toggles fullscreen in supported apps based on mouse inactivity and screen-edge movement. | `F11` should not be a full-time occupation. |
| 💡 [Auto-Brightness-Fixer](scripts/brightness-fixer/) | Sets startup brightness to zero and provides keyboard controls with editor-aware exclusions. | I asked for a desktop, not a controlled thermonuclear sunrise. |
| 🔊 [VolumeGuard](scripts/bluetooth-volume-restorer/) | Detects sudden volume drops, restores a configured level, and uses a cooldown to avoid feedback loops. | Windows and I have irreconcilable differences over what my volume should be. |
| 🕶️ [BlueStacks F.lux Manager](scripts/flux-manager/) | Toggles f.lux according to BlueStacks window focus, with state tracking and best-effort exit cleanup. | Not everything on my screen needs to look like a Cheeto. |
| 💀 [cd Until It Works™](scripts/set-terminal-default-working-directory/) | Sends Hyper Terminal to your chosen project directory and clears the screen once per launch. | I refuse to type the same `cd` command until the heat death of the universe. |
| ⚡ [Global Shortcuts & Reference Scripts](scripts/autohotkey-scripts/) | Launches frequently used applications and websites; also houses reference snippets and experiments. | The Start menu and I are no longer on speaking terms. |
| 👁️ [Show Pressed Keys](scripts/show-pressed-keys/show-pressed-keys.ahk) | Displays pressed keys and combinations in an on-screen overlay when enabled. | “Just press this” is not a particularly helpful tutorial. |
| 🧙‍♂️ [Master Runner](core/master-runner/) | Recursively discovers and launches eligible AHK scripts at logon, skips excluded folders and logs its activity. | Even an automation empire needs someone to wake up the troops. |

> No single script is required to use the others. The Master Runner is an optional launcher, not a mandatory initiation ceremony.

## 🎹 A small taste of the keyboard cult

| Shortcut / trigger | What happens |
| :--- | :--- |
| Double-tap `Esc` or `Ctrl` | Enter Vim-style navigation mode. |
| `h` `j` `k` `l` in Vim mode | Move the cursor without involving the rodent. |
| `5j` in Vim mode | Move down five lines. Behold, arithmetic with consequences. |
| `Ctrl + Shift + I` | Open Everything Search. And **only** Everything Search. We do not discuss The Anki Incident. |
| `Ctrl + Shift + A` | Launch Anki. This time, on purpose. |
| `Ctrl + Shift + R` / `Ctrl + Shift + O` | Open the RAE dictionary / Sioyek PDF reader. |
| `Ctrl + H` / `Ctrl + J` | Raise / lower brightness by 5%, outside the configured editor exclusions. |
| `F11` or `F2` | Manually toggle the automatic fullscreen script, as documented in its README. |
| Focus BlueStacks | Turn f.lux off; leaving BlueStacks toggles it back on, assuming its state is synchronized. |

These are selected examples, not a complete keymap. Some shortcuts depend on the active application or mode; check the [hotkey inventory](docs/HOTKEYS.md) and individual READMEs before combining scripts.

## 🚀 Getting started: the summoning ritual

1. Use **Windows**. If you are already on Windows, my condolences and congratulations on completing step one.
2. Install [AutoHotkey v1.1](https://www.autohotkey.com/). **v1, not v2.** These scripts use the classic syntax; use the v1 interpreter explicitly if both versions are installed.
3. Clone this repository (use the clone URL from GitHub's **Code** menu), or download the ZIP and extract it.
4. Choose a project from the table above. Read its README, review its paths, dependencies and settings, and adjust them to your machine. For audio, choose a comfortable target volume; for f.lux, configure `Alt + End` and start with f.lux enabled.
5. Run the chosen entry-point `.ahk` file using AutoHotkey v1.1. Test it individually before adding it to your startup routine. Some scripts create Startup shortcuts automatically, so review them first.

**Do not recursively execute every `.ahk` file.** This is a toolkit, not a piñata. Libraries, references, and recovery utilities are not ordinary entry points.

## ☢️ Operation Anti-Chernobyl

### Or: How to boot Windows without inadvertently destroying your own automation empire

For my personal setup, [Master Runner](core/master-runner/) is launched by Windows Task Scheduler at logon with elevated privileges. It waits three seconds, scans its configured root directory, skips excluded folders, and records launches in `ahk-launch-log.txt`.

My existing scheduler configuration looks like this:

| When | Task | Purpose |
| :--- | :--- | :--- |
| At logon | `AA_AHK_SafeBoot` | Existing cleanup routine. See the warning below. |
| +30 seconds | `AB_AHK_MasterRunner` | Starts the launcher. |
| Approximately +33 seconds | Master Runner's discovery loop | Begins launching eligible scripts. |

The delay is a head start, not a guarantee that the cleanup task has finished. Both tasks are configured to run in the interactive user session with highest privileges. This is a description of my existing setup, **not** a recommended installation recipe for new users.

> [!CAUTION]
> **Safe Boot is not your average startup script.** The existing utility attempts to terminate `AutoHotkey.exe` processes and delete **all `.lnk` files** in the user and common Windows Startup folders. It may also display a blocking message box. Do not run or schedule it casually. Keep the `---safe boot script---` directory name and the corresponding Master Runner exclusion intact. Review the source and back up your Startup configuration before using it.

If you move the toolkit, update existing scheduled task paths. Keep old copies and unfinished scripts outside the launcher's scan tree (or in excluded directories). The recursive launcher does not distinguish entry points from libraries by itself. For new installations, start with individual scripts rather than importing my scheduler configuration wholesale.

**The first rule of automation: automate the boring stuff, not the apocalypse.**

## 📁 Anatomy of an empire

```text
autohotkey-toolkit/
├── core/
│   └── master-runner/          # Gandalf and the forbidden spell
├── scripts/
│   ├── auto-fullscreen/
│   ├── autohotkey-scripts/     # Global shortcuts & Reference/
│   ├── bluetooth-volume-restorer/
│   ├── brightness-fixer/
│   ├── flux-manager/
│   ├── set-terminal-default-working-directory/
│   ├── show-pressed-keys/
│   └── vim-navigation/
├── docs/                       # For when memory fails us
├── tools/                      # Automation for the automation
├── .gitignore                  # One ignore file to rule them all
└── README.md                   # You are here. Please remain calm.
```

The scripts remain independent projects inside one repository. Their original documentation and relevant project-specific dependencies belong alongside the code. One Git history, one place to maintain everything, and significantly fewer opportunities to push to the wrong repository.

## 📚 The sacred texts

- [Hotkey inventory](docs/HOTKEYS.md) — consult before declaring keyboard civil war.
- [Validation utility](tools/validate.py) — a way to flag potential overlapping hotkeys. Context-dependent duplicates are not necessarily conflicts.

## 🤝 Contributions, credits & licenses

Found a bug? Have a better way to do something? Discovered a new and exciting way Windows can sabotage productivity? Issues and pull requests are welcome.

Some of these projects build on earlier work from the AutoHotkey community. The Vim Navigation README, for example, credits Jongbin Jung, Rich Alesi, and Andrej Mitrovic. Please retain original attribution and consult each project's source headers, documentation and applicable license files before redistributing. This collection does not assert a single blanket license over every imported project.

---

<div align="center">

### 🐬 So long, and thanks for all the hotkeys.

Built with AutoHotkey v1, caffeine, questionable amounts of stubbornness,<br>
and a firm belief that the operating system should work for its user.

**Windows may have the Start menu. We have the keyboard.**

</div>
