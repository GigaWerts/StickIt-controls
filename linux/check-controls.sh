#!/usr/bin/env bash
# ============================================================
#  Stick it to the Man - check/restore controls (Linux/Proton)
#  - removes "__Input" overrides written by the Unity launcher
#  - restores mainData from mainData.pronto (if it differs)
# ============================================================
set -u

GAME_DATA="${GAME_DATA:-$HOME/Games/Heroic/StickItToTheMan/StickIt_Data}"
PREFIX="${PREFIX:-$HOME/Games/Heroic/Prefixes/Stick it to the Man}"
REG="$PREFIX/user.reg"

msg()  { zenity --info    --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }
warn() { zenity --warning --title="Stick it to the Man" --text="$1" 2>/dev/null || echo "$1"; }

if pgrep -f "StickIt.exe" >/dev/null 2>&1 || pgrep -x wineserver >/dev/null 2>&1; then
    warn "Close the game (and Heroic) before checking."
    exit 1
fi

changed=0

if [ -f "$REG" ] && grep -q '"__Input' "$REG"; then
    cp "$REG" "$REG.bak-controls"
    python3 - "$REG" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="latin-1").read().split("\n")
out = [l for l in lines if not l.lstrip().startswith('"__Input')]
open(p, "w", encoding="latin-1").write("\n".join(out))
PY
    changed=1
fi

if [ -f "$GAME_DATA/mainData.pronto" ] && ! cmp -s "$GAME_DATA/mainData" "$GAME_DATA/mainData.pronto"; then
    chmod u+w "$GAME_DATA/mainData" 2>/dev/null || true
    cp "$GAME_DATA/mainData.pronto" "$GAME_DATA/mainData"
    changed=1
fi
chmod a-w "$GAME_DATA/mainData" 2>/dev/null || true

if [ "$changed" = 1 ]; then
    msg "Controls checked/restored. You can start the game."
else
    msg "All good: no overrides in the registry and mainData is intact."
fi
