#!/usr/bin/env bash
# Indiana Jones and the Infernal Machine (Steam, App ID 904540) - Proton fix
# Patches Resource/Indy3D.exe and adjusts the Proton prefix.
#
# Usage:  ./indy-proton-fix.sh [options]
#   --game DIR          Game folder (default: standard Steam library)
#   --prefix DIR        Proton prefix (default: <library>/steamapps/compatdata/904540/pfx)
#   --resolution WxH    Set the game resolution (default: 1600x1200, "keep" = leave as is)
#   --desktop WxH       Optional: set up a Wine virtual desktop (normally not needed)
#   --no-desktop        Remove an existing Wine virtual desktop
#   --patch-only        Only patch the EXE, don't touch the prefix
#   --restore           Restore the original EXE and remove the virtual desktop
#   -h, --help          This help
set -euo pipefail

APPID=904540
GAME_DIR="$HOME/.local/share/Steam/steamapps/common/Indiana Jones and the Infernal Machine"
PREFIX=""
RESOLUTION="1600x1200"
DESKTOP=""
NO_DESKTOP=0
PATCH_ONLY=0
RESTORE=0

usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --game) GAME_DIR="$2"; shift 2 ;;
    --prefix) PREFIX="$2"; shift 2 ;;
    --resolution) RESOLUTION="$2"; shift 2 ;;
    --desktop) DESKTOP="$2"; shift 2 ;;
    --no-desktop) NO_DESKTOP=1; shift ;;
    --patch-only) PATCH_ONLY=1; shift ;;
    --restore) RESTORE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

command -v python3 >/dev/null || { echo "ERROR: python3 is required." >&2; exit 1; }

EXE="$GAME_DIR/Resource/Indy3D.exe"
[ -f "$EXE" ] || { echo "ERROR: $EXE not found. Pass the game folder with --game." >&2; exit 1; }
if [ -z "$PREFIX" ]; then
  PREFIX="$(cd "$GAME_DIR/../.." && pwd)/compatdata/$APPID/pfx"
fi

if ps -eo args | grep -iE 'wineserver|indy3d\.exe|jones3d\.exe' | grep -v grep >/dev/null; then
  echo "ERROR: The game or Wine is still running. Close the game and launcher and wait a moment." >&2
  exit 1
fi

# ---------------------------------------------------------------- Restore
if [ "$RESTORE" = 1 ]; then
  if [ -f "$EXE.orig" ]; then
    cp -f "$EXE.orig" "$EXE"; echo "Original EXE restored."
  else
    echo "No backup $EXE.orig found, EXE left unchanged."
  fi
  NO_DESKTOP=1; RESOLUTION=keep
  [ -d "$PREFIX" ] || exit 0
fi

# ---------------------------------------------------------------- Patch EXE
if [ "$RESTORE" = 0 ]; then
python3 -I - "$EXE" <<'PYEOF'
import sys, hashlib, shutil, os
exe = sys.argv[1]
ORIG_SHA1 = "0e44449756d07923aa113d8a85891964cc49321b"
# (file offset, original bytes, new bytes, description)
PATCHES = [
    (0x004349, "43", "47", "Save dialog: SWP_NOZORDER (mouse works, Wine bug 50968)"),
    (0x0052ec, "43", "47", "Load dialog: SWP_NOZORDER (mouse works, Wine bug 50968)"),
    (0x0b9470, "5052ff5650", "5931c09090", "Reactivation: no repeated SetCooperativeLevel (black screen)"),
    (0x0bbba0, "a1c4b3", "31c0c3", "Dialog: no FlipToGDISurface"),
    (0x0bbc2b, "25", "b8", "Dialog: report DDCAPS2_CANRENDERWINDOWED"),
    (0x0bbc50, "a1c8b35d0056", "b801000000c3", "Dialog: don't attach/detach a clipper"),
]
data = bytearray(open(exe, "rb").read())
sha = hashlib.sha1(data).hexdigest()
orig = exe + ".orig"
if not os.path.exists(orig):
    if sha != ORIG_SHA1:
        # Partly patched? Only accept if every spot has the original or the patched bytes.
        for off, o, n, _ in PATCHES:
            cur = data[off:off+len(bytes.fromhex(o))].hex()
            if cur not in (o, n):
                sys.exit(f"ERROR: Unknown Indy3D.exe (SHA1 {sha}). Aborted, nothing changed.")
        print("Note: EXE is already (partly) patched, no backup of the original created.")
    else:
        shutil.copy2(exe, orig); print(f"Backup created: {orig}")
changed = 0
for off, o, n, desc in PATCHES:
    ob, nb = bytes.fromhex(o), bytes.fromhex(n)
    cur = bytes(data[off:off+len(ob)])
    if cur == nb:
        print(f"  [already]  0x{off:06x}  {desc}")
    elif cur == ob:
        data[off:off+len(ob)] = nb; changed += 1
        print(f"  [patched] 0x{off:06x}  {desc}")
    else:
        sys.exit(f"ERROR: Unexpected bytes at 0x{off:06x} ({cur.hex()}). Aborted, nothing written.")
if changed:
    open(exe, "r+b").write(data)
print(f"Indy3D.exe: {changed} patch(es) applied.")
PYEOF
fi

[ "$PATCH_ONLY" = 1 ] && { echo "Done (EXE only)."; exit 0; }
[ -f "$PREFIX/user.reg" ] && [ -f "$PREFIX/system.reg" ] || {
  echo "WARNING: Prefix $PREFIX not found. Start the game once through Steam, then run this script again." >&2
  exit 0; }

# ---------------------------------------------------------------- Registry
TS=$(date +%Y%m%d-%H%M%S)
cp "$PREFIX/user.reg" "$PREFIX/user.reg.bak-indyfix-$TS"
cp "$PREFIX/system.reg" "$PREFIX/system.reg.bak-indyfix-$TS"
echo "Registry backed up (*.bak-indyfix-$TS)."

python3 -I - "$PREFIX" "$RESOLUTION" "${DESKTOP:-none}" "$NO_DESKTOP" <<'PYEOF'
import sys, re, time
prefix, res, desk, no_desk = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4] == "1"
now = int(time.time())

def load(p): return open(p, encoding="latin1").read()
def save(p, t): open(p, "w", encoding="latin1").write(t)

def remove_section(t, name):
    pat = r'\n\[' + re.escape(name) + r'\][^\n]*\n(?:[^\[\n][^\n]*\n)*'
    return re.sub(pat, '\n', t, flags=re.I)

def set_section(t, name, values):
    t = remove_section(t, name)
    body = "".join(f'"{k}"={v}\n' for k, v in values.items())
    return t.rstrip("\n") + f"\n\n[{name}] {now}\n{body}"

# --- Virtual desktop (user.reg)
u = f"{prefix}/user.reg"; t = load(u)
if no_desk:
    t = remove_section(t, r"Software\\Wine\\Explorer\\Desktops")
    t = remove_section(t, r"Software\\Wine\\Explorer")
    print("Virtual desktop: removed")
elif desk == "none":
    pass
else:
    if not re.fullmatch(r"\d+x\d+", desk): sys.exit(f"ERROR: invalid desktop size {desk}")
    t = set_section(t, r"Software\\Wine\\Explorer", {"Desktop": '"Default"'})
    t = set_section(t, r"Software\\Wine\\Explorer\\Desktops", {"Default": f'"{desk}"'})
    print(f"Virtual desktop: {desk}")
save(u, t)

# --- Game resolution (system.reg)
if res != "keep":
    if not re.fullmatch(r"\d+x\d+", res): sys.exit(f"ERROR: invalid resolution {res}")
    w, h = map(int, res.split("x"))
    s = f"{prefix}/system.reg"; t = load(s)
    key = r"[Software\\Wow6432Node\\lucasarts entertainment company llc\\Indiana Jones and the Infernal Machine\\v1.0]"
    i = t.lower().find(key.lower())
    if i < 0:
        print("WARNING: The game's registry key is missing. Start the game once, then run this script again.")
    else:
        e = t.find("\n\n", i); e = len(t) if e < 0 else e
        sec = t[i:e]
        for k, v in (("Width", w), ("Height", h)):
            line = f'"{k}"=dword:{v:08x}'
            sec, n = re.subn(rf'^"{k}"=dword:[0-9a-fA-F]{{8}}$', line, sec, flags=re.M)
            if n == 0: sec += "\n" + line
        sec = re.sub(r'^"InWindow"=dword:[0-9a-fA-F]{8}\n?', "", sec, flags=re.M)
        save(s, t[:i] + sec + t[e:])
        print(f"Game resolution: {w}x{h}")
PYEOF

echo "Done. Start the game through Steam."
