#!/usr/bin/env bash
# ============================================================
#  Stick it to the Man - DualShock 4 controls (Linux/Proton)
#  Installs the XInput mainData, configures WineBus and removes
#  the Unity launcher overrides.
# ============================================================
set -u

GAME_DATA="${GAME_DATA:-$HOME/Games/Heroic/StickItToTheMan/StickIt_Data}"
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/Stick it to the Man}"
REG="$PREFIX/user.reg"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/mainData"
WINE="$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic/tools/proton/Proton-CachyOS-latest/files/bin/wine"
WINESERVER="$(dirname "$WINE")/wineserver"

msg()  { zenity --info    --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }
warn() { zenity --warning --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }

[ -f "$SRC" ] || { warn "mainData not found in $SRC"; exit 1; }
[ -d "$GAME_DATA" ] || { warn "Game folder not found: $GAME_DATA
Set GAME_DATA (e.g. GAME_DATA=/path/StickIt_Data ./install-controls.sh)"; exit 1; }

if pgrep -f "StickIt.exe" >/dev/null 2>&1 || pgrep -x wineserver >/dev/null 2>&1; then
    warn "Close the game (and Heroic) before installing."
    exit 1
fi

# 1) backup current mainData
if [ -f "$GAME_DATA/mainData" ]; then
    cp "$GAME_DATA/mainData" "$GAME_DATA/mainData.bak-$(date +%Y%m%d-%H%M%S)"
fi

# 2) install fixed mainData (XInput), read-only
chmod u+w "$GAME_DATA/mainData" 2>/dev/null || true
cp "$SRC" "$GAME_DATA/mainData"
chmod a-w "$GAME_DATA/mainData"
cp "$SRC" "$GAME_DATA/mainData.pronto"
chmod a-w "$GAME_DATA/mainData.pronto"

# 3) WineBus: DS4 exposed as XInput gamepad (SDL)
wine_ok=0
if [ -x "$WINE" ]; then
    WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus" \
        /v "Enable SDL" /t REG_DWORD /d 1 /f >/dev/null 2>&1
    WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus" \
        /v "DisableInput" /t REG_DWORD /d 1 /f >/dev/null 2>&1
    WINEPREFIX="$PREFIX" "$WINE" reg add "HKLM\\System\\CurrentControlSet\\Services\\WineBus\\Devices\\054c/09cc" \
        /v "Hidraw" /t REG_DWORD /d 0 /f >/dev/null 2>&1
    WINEPREFIX="$PREFIX" "$WINE" reg delete "HKCU\\Software\\Wine\\DllOverrides" /v "xinput1_3" /f >/dev/null 2>&1
    [ -x "$WINESERVER" ] && "$WINESERVER" -k >/dev/null 2>&1
    wine_ok=1
fi

# 4) remove "__Input" launcher overrides
if [ -f "$REG" ] && grep -q '"__Input' "$REG"; then
    cp "$REG" "$REG.bak-controles"
    python3 - "$REG" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="latin-1").read().split("\n")
out = [l for l in lines if not l.lstrip().startswith('"__Input')]
open(p, "w", encoding="latin-1").write("\n".join(out))
PY
    limpo="launcher overrides removed"
else
    limpo="no overrides found in registry"
fi

if [ "$wine_ok" = 1 ]; then
    wine_msg="WineBus configured (DualShock via SDL/XInput)"
else
    wine_msg="WARNING: wine not found at $WINE - apply the WineBus values manually (see README)"
fi

msg "Done!
- mainData (XInput) installed in StickIt_Data
- $wine_msg
- $limpo

You can launch the game from Heroic. If the game updates, run this script again."
