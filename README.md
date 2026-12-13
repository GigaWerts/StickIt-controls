# Stick it to the Man — DualShock 4 controls fix

Package with **instructions + files + scripts** to fix the controller on
**Linux (Heroic/Proton)** and **Windows**.

> **Fan-made, non-profit project.** “Stick It to the Man!” was created by
> **Zoink!** (developer) and published by **Ripstone** — all rights reserved to
> their respective owners. This package is not affiliated with or endorsed by
> them. See the **credits and legal notice** at the end of this file
> (or in `CREDITS.md`).

---

## 1. What was wrong (diagnosis)

There were **two independent problems** adding up:

### 1.1 The Unity launcher writes corrupted overrides

The game is **Unity 4.3.2f1** and opens a **“Stick It To The Man!
Configuration”** window (the Unity launcher) before starting. When that
launcher is used, it writes `__Input*` values to the Windows registry (or the
Wine prefix) that **override the game's `InputManager`**
(`StickIt_Data/mainData`) at runtime. The config file looks right, but the game
uses wrong values.

**Fix:** disable the launcher (already disabled in this package's `mainData`)
and **remove all `__Input*` values** from the registry.

### 1.2 Unity reads the pad through XInput — and Wine maps the DS4 wrongly

Unity 4.3 uses **XInput** (`xinput1_3.dll`) to read the controller. The
DualShock 4 declares its axes in Sony's order:

| DS4 HID axis | Physical control |
|---|---|
| X / Y | left stick |
| **Z / Rz** | **right stick** |
| **Rx / Ry** | **triggers L2 / R2** |

Wine's XInput, however, assumes an **Xbox** layout:

| HID usage | Becomes in XInput |
|---|---|
| Z | left trigger (LT) |
| Rz | right trigger (RT) |
| Rx | right stick X (ThumbRX) |
| Ry | right stick Y (ThumbRY) |

So **the right stick landed on the triggers and the triggers landed on the
right stick**. Worse: the trigger resting at ~0.5 made the character “walk by
itself”. That is exactly what happened over Bluetooth only (over USB, Wine used
the native HID descriptor, which Unity read through DirectInput).

**Fix (Linux/Wine):** make Wine expose the DS4 through the **SDL** backend as a
**standard XInput gamepad** (XUSB descriptor: X, Y, Rx, Ry, Z, Rz). This is done
in the **prefix registry** (WineBus), without touching the game:

```
[HKLM\System\CurrentControlSet\Services\WineBus]
"Enable SDL"=dword:00000001
"DisableInput"=dword:00000001

[HKLM\System\CurrentControlSet\Services\WineBus\Devices\054c/09cc]
"Hidraw"=dword:00000000
```

With this, **USB and Bluetooth use the same mapping** (XInput), and the same
`mainData` works for both.

> On Windows this is not needed: Windows exposes the DS4 as XInput when you use
> **DS4Windows** or **Steam Input**; without them, the DS4 shows up as
> DirectInput (a different layout).

---

## 2. Package contents

```
StickIt-controls-EN/
├── README.md                   ← this file
├── CREDITS.md                  ← credits and legal notice
├── controls.txt                ← decoded mapping (XInput and DirectInput)
├── linux/
│   ├── mainData                ← XInput config (recommended)
│   ├── mainData-dinput         ← DirectInput config (alternative)
│   ├── instalar-controles.sh   ← installs mainData + configures WineBus + cleans overrides
│   └── conferir-controles.sh   ← checks/restores everything
└── windows/
    ├── mainData-xinput         ← for DS4Windows/Steam Input (emulated Xbox pad)
    ├── mainData-dinput         ← for DS4 in plain DirectInput (no emulator)
    ├── instalar-controles.ps1  ← installs one layout + cleans overrides
    ├── instalar-xinput.bat     ← shortcut: XInput layout
    ├── instalar-dinput.bat     ← shortcut: DirectInput layout
    ├── limpar-registro.ps1     ← only removes overrides (keeps mainData)
    └── limpar-registro.bat     ← double-click shortcut
```

---

## 3. Linux (Heroic + Proton)

### 3.1 Installation

1. Close the game and Heroic.
2. Run:

```bash
cd StickIt-controls-EN/linux
chmod +x instalar-controles.sh conferir-controles.sh
./instalar-controles.sh
```

The script:
- backs up the current `mainData`;
- copies the XInput `mainData` to
  `~/Games/Heroic/StickItToTheMan/StickIt_Data/mainData` and makes it read-only;
- applies the 3 **WineBus** values in the prefix (DS4 via SDL/XInput);
- removes the `__Input*` values from
  `~/Games/Heroic/Prefixes/Stick it to the Man/user.reg`.

If your paths differ:

```bash
GAME_DATA="/path/StickIt_Data" PREFIX="/path/prefix" ./instalar-controles.sh
```

### 3.2 Apply the Wine settings manually

With the game and Heroic closed (adjust the `wine` path if needed):

```bash
P="$HOME/Games/Heroic/Prefixes/Stick it to the Man"
W="$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/Proton-CachyOS-latest/files/bin/wine"

WINEPREFIX="$P" "$W" reg add "HKLM\System\CurrentControlSet\Services\WineBus" \
    /v "Enable SDL" /t REG_DWORD /d 1 /f
WINEPREFIX="$P" "$W" reg add "HKLM\System\CurrentControlSet\Services\WineBus" \
    /v "DisableInput" /t REG_DWORD /d 1 /f
WINEPREFIX="$P" "$W" reg add "HKLM\System\CurrentControlSet\Services\WineBus\Devices\054c/09cc" \
    /v "Hidraw" /t REG_DWORD /d 0 /f
WINEPREFIX="$P" "$W" reg delete "HKCU\Software\Wine\DllOverrides" /v "xinput1_3" /f
```

> Do **not** disable `xinput1_3` — the game needs it. The settings above keep
> XInput enabled, but with the controller exposed correctly.

### 3.3 Quick check

```bash
./conferir-controles.sh
```

It re-applies the WineBus settings if missing, removes overrides that came
back, and restores `mainData` from `mainData.pronto`.

> **Important:** the Unity launcher is **disabled** in the fixed `mainData`.
> Do not re-enable it — it is what writes the corrupted overrides. To change
> resolution/fullscreen, edit `Screenmanager Resolution Width/Height` and
> `Screenmanager Is Fullscreen mode` in the prefix `user.reg`.

---

## 4. Windows

### 4.1 Find the game folder

The folder contains `StickIt.exe` and the `StickIt_Data` subfolder. Common
locations:

- Epic: `C:\Program Files\Epic Games\StickItToTheMan`
- Steam: `C:\Program Files (x86)\Steam\steamapps\common\Stick it to the Man`

### 4.2 Which `mainData` to use?

| How the DS4 appears on Windows | Layout | File |
|---|---|---|
| **DS4Windows** or **Steam Input** enabled (emulated Xbox pad) | XInput/Xbox | `mainData-xinput` |
| DS4 plugged directly, **no** DS4Windows/Steam Input | DirectInput (Sony) | `mainData-dinput` |

> When in doubt, start with `mainData-xinput` (the common case, especially with
> Steam running). If the right stick does not aim, use `mainData-dinput`.

### 4.3 Installation

1. Close the game.
2. Double-click `windows\instalar-xinput.bat` **or**
   `windows\instalar-dinput.bat`
   (or run PowerShell with the layout):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\instalar-controles.ps1 `
  -GameDir "C:\Program Files\Epic Games\StickItToTheMan" -Layout xinput
```

The script:
- backs up the current `mainData` (with date/time);
- copies the chosen `mainData`;
- removes the `__Input*` overrides from
  `HKCU\Software\Zoink Games\Stick It To The Man!`.

### 4.4 Restore the original

Use the `StickIt_Data\mainData.bak-YYYYMMDD-HHMMSS` backup created by the
installer — or reinstall/verify the game on Epic/Steam. Then run
`limpar-registro` if you want a clean registry.

---

## 5. Final mapping

### 5.1 Linux (Wine with this package's settings) — XInput

| Action | Control |
|---|---|
| Jump / confirm | **✕** |
| Back / cancel | **○** |
| Previous / next sticker | **□** / **○** |
| Map | **△** (and Share) |
| Grab / launch arm | **R1** and **R2** |
| Mind read (hold) | **L1** and **L2** |
| Pause | **Options** |
| Aim | **right stick** |
| Menu | **left stick** |

Internal axes: movement 0/1; aim 3 (horizontal) and 4 (vertical, inverted);
R2 = axis 5; L2 = axis 2. Buttons: ✕=0, ○=1, □=2, △=3, L1=4, R1=5, Share=6,
Options=7.

### 5.2 Windows / Linux without the Wine settings — DirectInput

| Action | Control |
|---|---|
| Jump / confirm | **✕** |
| Back / cancel | **○** |
| Previous / next sticker | **□** / **○** |
| Map | **△** (and Share) |
| Grab / launch arm | **R1** and **R2** |
| Mind read (hold) | **L1** and **L2** |
| Pause | **Options** |
| Aim | **right stick** |
| Menu | **left stick** |

Internal axes: movement 0/1; aim 2 (horizontal) and 5 (vertical, inverted);
R2 = axis 4; L2 = axis 3. Buttons: □=0, ✕=1, ○=2, △=3, L1=4, R1=5, L2=6,
R2=7, Share=8, Options=9.

Bonus: the `mainData` also disables the Unity configuration launcher.

---

## 6. If the game updates

An update may replace `mainData` and bring the launcher back. After updating,
run the installer again. On Linux, also check that the WineBus values are still
applied (`conferir-controles.sh` does that).

---

## 7. Backup and rollback

- The installer **always creates a backup** `mainData.bak-YYYYMMDD-HHMMSS`
  before copying (Windows and Linux). Use it to return to the previous state —
  or reinstall/verify the game from the store.
- On Linux there is also the `mainData.pronto` reference copy used by the check
  script.
- To revert the Wine settings:
  ```bash
  WINEPREFIX="$P" "$W" reg delete "HKLM\System\CurrentControlSet\Services\WineBus\Devices\054c/09cc" /f
  WINEPREFIX="$P" "$W" reg add "HKLM\System\CurrentControlSet\Services\WineBus" /v "Enable SDL" /t REG_DWORD /d 1 /f
  WINEPREFIX="$P" "$W" reg add "HKLM\System\CurrentControlSet\Services\WineBus" /v "DisableInput" /t REG_DWORD /d 0 /f
  ```
  then use `mainData-dinput`.

---

## 8. Credits and legal notice

**Stick It to the Man!** — © **Zoink!** (developer) / **Ripstone** (publisher).
All rights reserved. Unity is a trademark of Unity Technologies; Steam is a
trademark of Valve; Epic Games Store/Epic Online Services are trademarks of
Epic Games; DualShock/PlayStation are trademarks of Sony Interactive
Entertainment. Characters, art, audio, text, trademarks and all other game
content belong to their respective owners.

**This package** is a **fan-made compatibility fix, for non-profit use**, and is
**not affiliated with, endorsed or sponsored by** Zoink!, Ripstone, Epic Games,
Valve, Sony Interactive Entertainment or Unity Technologies.

It does **not redistribute game content**, except the `mainData` configuration
file, which is a **modified copy** of a file that ships with the game, provided
only as a *patch* for people who own a **legitimate copy** of the game. If you do
not own the game, do not use this package. Modifying game files may be subject
to the store's EULA/terms — use at your own risk.

Provided **“as is”**, without warranties of any kind. There is no sale, mandatory
donation, advertising or any form of monetization. If any rights holder wants
this package removed, just ask.

---

## 9. Use of AI

Parts of this package — scripts, documentation and the review of the diagnosis
above — were created, revised or documented with the help of AI tools,
including **OpenCode** (<https://opencode.ai>). Every technical finding was
checked against the real game running on the author's machine; AI assistance
does not replace that verification.
