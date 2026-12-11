#!/usr/bin/env bash
# ============================================================
#  Stick it to the Man - check/restore controls (Linux/Proton)
#  - ensures WineBus settings (DS4 via SDL/XInput)
#  - removes "__Input" overrides written by the Unity launcher
#  - restores mainData from mainData.pronto
# ============================================================
set -u

GAME_DATA="${GAME_DATA:-$HOME/Games/Heroic/StickItToTheMan/StickIt_Data}"
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/Stick it to the Man}"
REG="$PREFIX/user.reg"
WINE="$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/Proton-CachyOS-latest/files/bin/wine"
WINESERVER="$(dirname "$WINE")/wineserver"

msg()  { zenity --info    --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }
warn() { zenity --warning --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }

if pgrep -f "StickIt.exe" >/dev/null 2>&1 || pgrep -x wineserver >/dev/null 2>&1; then
    warn "Close the game (and Heroic) before checking."
    exit 1
fi

changed=0
notas=""

# 1) WineBus
if [ -x "$WINE" ]; then
    need=0
    q=$(WINEPREFIX="$PREFIX" "$WINE" reg query "HKLM\\System\\CurrentControlSet\\Services\\WineBus" /v "Enable SDL" 2>/dev/null)
    echo "$q" | grep -qiE "0x1$" || need=1
    q=$(WINEPREFIX="$PREFIX" "$WINE" reg query "HKLM\\System\\CurrentControlSet\\Services\\WineBus" /v "DisableInput" 2>/dev/null)
    echo "$q" | grep -qiE "0x1$" || need=1
    q=$(WINEPREFIX="$PREFIX" "$WINE" reg query "HKLM\\System\\CurrentControlSet\\Services\\WineBus\\Devices\\054c/09cc" /v "Hidraw" 2>/dev/null)
    echo "$q" | grep -qiE "0x0$" || need=1
    if [ "$need" = 1 ]; then
        WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus" /v "Enable SDL" /t REG_DWORD /d 1 /f >/dev/null 2>&1
        WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus" /v "DisableInput" /t REG_DWORD /d 1 /f >/dev/null 2>&1
        WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus\\Devices\\054c/09cc" /v "Hidraw" /t REG_DWORD /d 0 /f >/dev/null 2>&1
        WINEPREFIX="$PREFIX" "$WINE" reg delete "HKCU\\Software\\Wine\\DllOverrides" /v "xinput1_3" /f >/dev/null 2>&1
        [ -x "$WINESERVER" ] && "$WINESERVER" -k >/dev/null 2>&1
        changed=1
        notas="WineBus reconfigured"
    fi
fi

# 2) __Input overrides
if [ -f "$REG" ] && grep -q '"__Input' "$REG"; then
    cp "$REG" "$REG.bak-controles"
    python3 - "$REG" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="latin-1").read().split("\n")
out = [l for l in lines if not l.lstrip().startswith('"__Input')]
open(p, "w", encoding="latin-1").write("\n".join(out))
PY
    changed=1
    notas="${notas:+$notas; }__Input overrides removed"
fi

# 3) mainData
if [ -f "$GAME_DATA/mainData.pronto" ] && ! cmp -s "$GAME_DATA/mainData" "$GAME_DATA/mainData.pronto"; then
    chmod u+w "$GAME_DATA/mainData" 2>/dev/null || true
    cp "$GAME_DATA/mainData.pronto" "$GAME_DATA/mainData"
    changed=1
    notas="${notas:+$notas; }mainData restored"
fi
chmod a-w "$GAME_DATA/mainData" 2>/dev/null || true

if [ "$changed" = 1 ]; then
    msg "Controls checked and fixed:
- $notas

You can launch the game."
else
    msg "All good: Wine configured, no registry overrides and mainData intact."
fi
