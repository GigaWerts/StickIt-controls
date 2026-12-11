#!/usr/bin/env bash
# ============================================================
#  Stick it to the Man - DualShock 4 controls (Linux/Proton)
#  Installs the fixed mainData and removes the launcher overrides.
# ============================================================
set -u

# Default Heroic paths (change if yours are different)
GAME_DATA="${GAME_DATA:-$HOME/Games/Heroic/StickItToTheMan/StickIt_Data}"
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/Stick it to the Man}"
REG="$PREFIX/user.reg"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/mainData"

msg()  { zenity --info    --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }
warn() { zenity --warning --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }

[ -f "$SRC" ] || { warn "mainData not found at $SRC"; exit 1; }
[ -d "$GAME_DATA" ] || { warn "Game folder not found: $GAME_DATA
Set GAME_DATA (e.g.: GAME_DATA=/path/StickIt_Data ./install-controls.sh)"; exit 1; }

if pgrep -f "StickIt.exe" >/dev/null 2>&1 || pgrep -x wineserver >/dev/null 2>&1; then
    warn "Close the game (and Heroic) before installing."
    exit 1
fi

# 1) backup current mainData
if [ -f "$GAME_DATA/mainData" ]; then
    cp "$GAME_DATA/mainData" "$GAME_DATA/mainData.bak-$(date +%Y%m%d-%H%M%S)"
fi

# 2) install the fixed mainData (and make it read-only)
chmod u+w "$GAME_DATA/mainData" 2>/dev/null || true
cp "$SRC" "$GAME_DATA/mainData"
chmod a-w "$GAME_DATA/mainData"
# reference copy used by the check script
cp "$SRC" "$GAME_DATA/mainData.pronto"
chmod a-w "$GAME_DATA/mainData.pronto"

# 3) remove the "__Input" overrides from the prefix registry
if [ -f "$REG" ] && grep -q '"__Input' "$REG"; then
    cp "$REG" "$REG.bak-controls"
    python3 - "$REG" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="latin-1").read().split("\n")
out = [l for l in lines if not l.lstrip().startswith('"__Input')]
open(p, "w", encoding="latin-1").write("\n".join(out))
PY
    cleaned="launcher overrides removed"
else
    cleaned="no overrides found in the registry"
fi

msg "Done!
- fixed mainData installed in StickIt_Data
- $cleaned

You can start the game from Heroic/the shortcut. If the game updates, run this script again."
