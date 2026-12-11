# Stick it to the Man — DualShock 4 controls fix

Package with **instructions + files + scripts** to fix the controller on
**Linux (Heroic/Proton)** and **Windows**.

> **Fan-made, non-profit project.** “Stick It to the Man!” was created by
> **Zoink!** (developer) and published by **Ripstone** — all rights reserved to
> their respective owners. This package is not affiliated with or endorsed by
> them. See the **credits and legal notice** at the end of this file
> (or in `CREDITS.md`).

---

## 1. What is wrong (diagnosis)

There are two independent problems that add up:

### 1.1 The Unity launcher writes corrupted overrides
The game is Unity 4.3 and opens a **“Stick It To The Man! Configuration”**
window (the Unity launcher) before starting. When that launcher is used, it
writes values like these into the Windows registry (or the Wine prefix
registry on Linux):

```
__Input Key PosJump        = "[0]"                  ← invalid
__Input Key PosFire        = "joystick 1 button 7"  ← R1 becomes Options
__Input Key PosBrain On    = "joystick 1 button 6"  ← L1 becomes Share
__Input Joystick Axis Horizontal Aim = 2            ← should be 3
__Input Joystick Axis Vertical Aim   = 5            ← should be 4
__Input Joystick Axis Fire Axis      = 4            ← should be 5
```

These values **override the game's `InputManager`** (`StickIt_Data/mainData`)
at runtime. Result: the config file looks correct, but the game uses wrong
values.

**Fix:** delete every `__Input*` value from the registry.

### 1.2 The DualShock 4 is exposed in Sony's native HID order
The game's original `mainData` was made for an **Xbox 360‑style** controller
(DirectInput/XInput order):

| Button | Xbox order |
|---|---|
| A (✕) | 0 |
| B (○) | 1 |
| X (□) | 2 |
| Y (△) | 3 |
| L1 | 4 |
| R1 | 5 |
| Share | 6 |
| Options | 7 |
| triggers | axes 2 (L2) and 5 (R2) |
| right stick | axes 3 and 4 |

But the DS4, through **native HID** (Linux/Wine, and Windows without
DS4Windows/Steam Input), is exposed in Sony's order:

| Button | Native DS4 order |
|---|---|
| □ | 0 |
| ✕ | 1 |
| ○ | 2 |
| △ | 3 |
| L1 | 4 |
| R1 | 5 |
| L2 (digital) | 6 |
| R2 (digital) | 7 |
| Share | 8 |
| Options | 9 |
| L3 / R3 | 10 / 11 |
| PS / touchpad | 12 / 13 |
| right stick | **axes 2 and 5** |
| analog triggers | **axes 3 (L2) and 4 (R2)** |

So with the original `mainData` everything is shuffled (□ jumps, Options does
nothing, the right stick fires the arm, etc.).

**Fix:** use the fixed `mainData` from this package (already mapped for the
DS4 native order, with the launcher disabled).

> If you use **DS4Windows** or **Steam Input** on Windows, the controller is
> emulated as an **Xbox 360** pad — in that case do **not** replace
> `mainData` (the original layout is already correct). Use only
> `clean-registry.ps1`.

---

## 2. Package contents

```
StickIt-controls-EN/
├── README.md                  ← this file
├── CREDITS.md                 ← credits and legal notice
├── controls.txt               ← decoded mapping of the current mainData
├── linux/
│   ├── mainData               ← fixed configuration (native DS4 order)
│   ├── install-controls.sh    ← installs mainData + removes overrides
│   └── check-controls.sh      ← check/restore only (no reinstall)
└── windows/
    ├── mainData               ← same fixed configuration
    ├── install-controls.ps1   ← installs mainData + cleans the registry
    ├── install-controls.bat   ← double-click helper
    ├── clean-registry.ps1     ← removes only the overrides (keeps mainData)
    └── clean-registry.bat     ← double-click helper
```

---

## 3. Linux (Heroic + Proton)

### Install

1. Close the game and Heroic.
2. Run:

```bash
cd StickIt-controls-EN/linux
chmod +x install-controls.sh check-controls.sh
./install-controls.sh
```

The script will:
- back up the current `mainData`;
- copy the fixed `mainData` to
  `~/Games/Heroic/StickItToTheMan/StickIt_Data/mainData` and make it read-only;
- remove the `__Input*` values from
  `~/Games/Heroic/Prefixes/Stick it to the Man/user.reg`.

If your paths are different:

```bash
GAME_DATA="/path/StickIt_Data" PREFIX="/path/prefix" ./install-controls.sh
```

### Quick check after playing

```bash
./check-controls.sh
```

It removes any overrides that came back and restores `mainData` from
`mainData.pronto` (the reference copy created during install).

> **Important:** the Unity configuration launcher is **disabled** in the fixed
> `mainData`. Do not re-enable it — it is what writes the corrupted overrides
> again. To change resolution/fullscreen, edit the
> `Screenmanager Resolution Width/Height` and `Screenmanager Is Fullscreen mode`
> keys in the prefix `user.reg`.

---

## 4. Windows

### 4.1 Find the game folder

The folder contains `StickIt.exe` and the `StickIt_Data` subfolder. Common
locations:

- Epic: `C:\Program Files\Epic Games\StickItToTheMan`
- Steam: `C:\Program Files (x86)\Steam\steamapps\common\Stick it to the Man`

### 4.2 Install (DS4 in plain DirectInput — without DS4Windows/Steam Input)

1. Close the game.
2. **Double-click** `windows\install-controls.bat`
   (or run in PowerShell):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install-controls.ps1 -GameDir "C:\Program Files\Epic Games\StickItToTheMan"
```

The script will:
- back up `mainData` (with date/time);
- copy the fixed `mainData`;
- remove the `__Input*` overrides from
  `HKCU\Software\Zoink Games\Stick It To The Man!`.

### 4.3 If you use DS4Windows or Steam Input (emulated Xbox pad)

Do not replace `mainData`. Just clean the launcher overrides:

- double-click `windows\clean-registry.bat`, or:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\clean-registry.ps1
```

In that case the **game's original (Xbox) layout** applies:
A jump, RB grab, LB mind read, Back map, Start pause.

### 4.4 Roll back to the original

Undo using the backup the installer created before copying
(`StickIt_Data\mainData.bak-YYYYMMDD-HHMMSS`) — or verify/reinstall the game
through Epic/Steam. Then run `clean-registry` if you want a clean registry.

---

## 5. Final mapping (Linux/Wine and Windows DirectInput)

| Action | DS4 button |
|---|---|
| Jump / confirm | **✕** |
| Back | **○** |
| Previous / next sticker | **□** / **○** |
| Map | **△** (and Share) |
| Grab / launch arm | **R1** and **R2** (trigger) |
| Mind read (hold) | **L1** and **L2** (trigger) |
| Pause | **Options** |
| Aim | **right stick** |
| Menu | **left stick** |

Bonus: the fixed `mainData` also disables the Unity configuration launcher
(the window that appeared before the game).

---

## 6. If the game updates

An update may replace `mainData` and bring the launcher back. After updating,
run `install-controls` (Linux) or `install-controls.ps1` (Windows) again.

---

## 7. Backup and rollback

- The installer **always creates a backup** `mainData.bak-YYYYMMDD-HHMMSS`
  before copying (Windows and Linux). Use that file to go back to the previous
  state — or verify/reinstall the game through the store.
- On Linux there is also the reference copy `mainData.pronto` (the good config
  used by the check script).

To roll back everything: restore that backup and delete the `__Input*` values
from the registry (or run `clean-registry`).

---

## 8. Credits and legal notice

**Stick It to the Man!** — © **Zoink!** (developer) / **Ripstone** (publisher).
All rights reserved. Unity is a trademark of Unity Technologies; Steam is a
trademark of Valve; Epic Games Store/Epic Online Services are trademarks of
Epic Games. Characters, art, audio, text, trademarks and all other game content
belong to their respective owners.

**This package** is a **fan-made, non-profit compatibility fix** and is **not
affiliated with, endorsed by or sponsored by** Zoink!, Ripstone, Epic Games,
Valve, Sony Interactive Entertainment or Unity Technologies.

It **does not redistribute game content**, except the `mainData` configuration
file, which is a **modified copy** of a file from the game itself, provided
only as a compatibility patch for people who own a **legitimate copy** of the
game. If you do not own the game, do not use this package. Modifying game files
may be subject to the EULA/terms of service of the store where the game was
purchased — use at your own risk.

Provided **“as is”**, without warranties of any kind. There is no sale,
mandatory donation, advertising or any form of monetization. The scripts in this
package are simple adjustment tools and may be used freely. If any rights
holder wants this package removed, just ask and it will be taken down.
