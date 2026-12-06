#!/usr/bin/env bash
# CursorBeacon installer for Linux, Steam Deck and macOS (Wine/CrossOver/Whisky).
# Finds Dawn of War IV, copies the mod in, and tells Wine to load it.
#   ./install.sh                 install (auto-detect game)
#   ./install.sh /path/to/game   install into a specific folder
#   ./install.sh --uninstall     remove
# Works with bash 3.2 (macOS default).
set -u

EXE="DawnOfWar4.exe"
HERE="$(cd "$(dirname "$0")" && pwd)"          # .../CursorBeacon/files
PKG="$(dirname "$HERE")"                        # .../CursorBeacon
UNINSTALL=0
GAME_ARG=""
for a in "$@"; do
  case "$a" in
    --uninstall|-u) UNINSTALL=1 ;;
    *) GAME_ARG="$a" ;;
  esac
done

c_ok=$'\033[32m'; c_warn=$'\033[33m'; c_err=$'\033[31m'; c_hi=$'\033[36m'; c_0=$'\033[0m'
say()  { printf '  %s\n' "$*"; }
ok()   { printf '  %s%s%s\n' "$c_ok" "$*" "$c_0"; }
warn() { printf '  %s%s%s\n' "$c_warn" "$*" "$c_0"; }
die()  { printf '  %s%s%s\n' "$c_err" "$*" "$c_0"; exit 1; }

echo
printf '  %sCursorBeacon for Dawn of War IV%s\n' "$c_hi" "$c_0"
printf '  %s-------------------------------%s\n' "$c_hi" "$c_0"
if [ "$(uname -s)" = "Darwin" ]; then
  warn "macOS hasn't been tested yet, but it should work the same as on Linux."
  warn "Please report how it goes: https://github.com/barthol0/cursor-beacon-dow4/issues"
fi

# ---------------------------------------------------------------- find game
steam_libraries() {
  local roots=(
    "$HOME/.steam/steam" "$HOME/.steam/root" "$HOME/.local/share/Steam"
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"
    "$HOME/snap/steam/common/.local/share/Steam"
    "$HOME/Library/Application Support/Steam"
  )
  # Steam installed inside Wine bottles / prefixes (macOS CrossOver, Whisky, plain Wine, Lutris)
  local b
  for b in "$HOME/Library/Application Support/CrossOver/Bottles"/*/drive_c \
           "$HOME/Library/Containers/com.isaacmarovitz.Whisky/Bottles"/*/drive_c \
           "$HOME/.wine/drive_c" "$HOME/Games"/*/drive_c "$HOME/Games"/*/*/drive_c \
           "$HOME/.local/share/lutris/prefixes"/*/drive_c; do
    [ -d "$b" ] || continue
    roots+=("$b/Program Files (x86)/Steam" "$b/Program Files/Steam")
  done
  local r vdf
  for r in "${roots[@]}"; do
    [ -d "$r/steamapps" ] || continue
    echo "$r"
    vdf="$r/steamapps/libraryfolders.vdf"
    [ -f "$vdf" ] || continue
    # "path"  "/mnt/games/SteamLibrary"   (Windows paths inside bottles use C:\\...)
    awk -F'"' '$2=="path"{print $4}' "$vdf" | while IFS= read -r p; do
      case "$p" in
        [A-Za-z]:\\*)  # map C:\\foo inside the bottle to its unix path
          local drive; drive=$(printf '%s' "${p%%:*}" | tr 'A-Z' 'a-z')
          local rest="${p#?:}"; rest=$(printf '%s' "$rest" | sed 's#\\\\#/#g; s#\\#/#g')
          local base="${r%%/drive_c/*}"
          echo "$base/drive_$drive$rest" ;;
        *) echo "$p" ;;
      esac
    done
  done
}

find_game() {
  local lib hit
  while IFS= read -r lib; do
    [ -d "$lib/steamapps/common" ] || continue
    hit=$(find "$lib/steamapps/common" -maxdepth 4 -name "$EXE" -type f 2>/dev/null | head -n 1)
    if [ -n "$hit" ]; then dirname "$hit"; return 0; fi
  done < <(steam_libraries | awk '!seen[$0]++')
  return 1
}

resolve_game_dir() {
  local p="$1" hit
  [ -n "$p" ] || return 1
  if [ -f "$p" ] && [ "$(basename "$p")" = "$EXE" ]; then dirname "$p"; return 0; fi
  [ -f "$p/$EXE" ] && { echo "$p"; return 0; }
  hit=$(find "$p" -maxdepth 4 -name "$EXE" -type f 2>/dev/null | head -n 1)
  [ -n "$hit" ] && { dirname "$hit"; return 0; }
  return 1
}

GAME=""
if [ -n "$GAME_ARG" ]; then
  GAME=$(resolve_game_dir "$GAME_ARG") || die "No $EXE found under: $GAME_ARG"
else
  GAME=$(find_game) || {
    warn "Couldn't find Dawn of War IV automatically."
    if [ -t 0 ]; then
      printf '  Paste the game folder path (or drag the folder here) and press Enter:\n  > '
      IFS= read -r ans; ans="${ans%\"}"; ans="${ans#\"}"; ans="${ans%\'}"; ans="${ans#\'}"; ans="${ans% }"
      GAME=$(resolve_game_dir "$ans") || die "No $EXE found there. Nothing changed."
    else
      die "Run again with the game folder:  ./install.sh \"/path/to/Dawn of War IV\""
    fi
  }
fi
say "Game folder: $GAME"

if pgrep -x "$EXE" >/dev/null 2>&1; then
  die "Please close Dawn of War IV first, then run this again."
fi

# ---------------------------------------------------------------- find wine prefix
# Proton: <library>/steamapps/common/<dir>/...  ->  <library>/steamapps/compatdata/<appid>/pfx
# Bottle: .../<prefix>/drive_c/...              ->  .../<prefix>
find_prefix() {
  local pre
  pre=$(printf '%s\n' "$GAME" | sed -n 's#^\(.*\)/drive_[a-z]/.*#\1#p')
  if [ -n "$pre" ] && [ -f "$pre/system.reg" -o -f "$pre/user.reg" ]; then echo "$pre"; return 0; fi
  case "$GAME" in
    */steamapps/common/*)
      local lib="${GAME%%/steamapps/common/*}"
      local rest="${GAME#*/steamapps/common/}"; local dir="${rest%%/*}"
      local acf id
      for acf in "$lib/steamapps"/appmanifest_*.acf; do
        [ -f "$acf" ] || continue
        if awk -F'"' -v d="$dir" '$2=="installdir" && $4==d {f=1} END{exit !f}' "$acf"; then
          id=$(basename "$acf" .acf); id="${id#appmanifest_}"
          echo "$lib/steamapps/compatdata/$id/pfx"; return 0
        fi
      done ;;
  esac
  return 1
}

REG_KEY='[Software\\Wine\\DllOverrides]'

set_override() {   # $1 = user.reg   $2 = add|remove
  local reg="$1" tmp="$1.cursorbeacon.tmp"
  # pass via ENVIRON: awk -v would turn the \\ in the key into \
  SC_KEY="$REG_KEY" SC_MODE="$2" SC_NOW="$(date +%s)" awk '
    BEGIN { key=ENVIRON["SC_KEY"]; mode=ENVIRON["SC_MODE"]; now=ENVIRON["SC_NOW"]
            val="\"version\"=\"native,builtin\""; insec=0; pending=0; found=0 }
    function flush() { if (pending) { print val; pending=0 } }
    {
      if (substr($0,1,1)=="[") {
        flush()
        insec = (index($0, key)==1)
        print
        if (insec) { found=1; if (mode=="add") pending=1 }
        next
      }
      if (pending && $0 ~ /^#time=/) { print; flush(); next }
      flush()
      if (insec && $0 ~ /^"version"=/ && (mode=="add" || $0==val)) next   # replace ours / remove only ours
      print
    }
    END {
      flush()
      if (mode=="add" && !found) { print ""; print key " " now; print val }
    }' "$reg" > "$tmp" && mv "$tmp" "$reg"
}

PFX=$(find_prefix || true)

# ---------------------------------------------------------------- uninstall
if [ "$UNINSTALL" = 1 ]; then
  if [ -f "$GAME/version.dll" ] && grep -q "CursorBeacon" "$GAME/version.dll" 2>/dev/null; then
    rm -f "$GAME/version.dll"
  fi
  rm -rf "$GAME/CursorBeacon"
  if [ -n "$PFX" ] && [ -f "$PFX/user.reg" ]; then set_override "$PFX/user.reg" remove; fi
  ok "Uninstalled."
  exit 0
fi

# ---------------------------------------------------------------- install
if [ -f "$GAME/version.dll" ] && ! grep -q "CursorBeacon" "$GAME/version.dll" 2>/dev/null; then
  die "The game folder already has a version.dll from another mod. Remove it first. Nothing changed."
fi

cp -f "$HERE/version.dll" "$GAME/version.dll" || die "Couldn't copy files (permissions?)."
mkdir -p "$GAME/CursorBeacon"
if [ -f "$GAME/CursorBeacon/CursorBeacon.ini" ]; then
  say "Kept your existing CursorBeacon.ini"
else
  cp "$PKG/CursorBeacon.ini" "$GAME/CursorBeacon/CursorBeacon.ini"
fi
ok "Mod files copied."

# Wine only loads a game-folder version.dll if told to. Do it per game, in the prefix.
LAUNCH_OPT='WINEDLLOVERRIDES="version=n,b" %command%'
if [ -n "$PFX" ] && [ -f "$PFX/user.reg" ]; then
  [ -f "$PFX/user.reg.cursorbeacon-backup" ] || cp "$PFX/user.reg" "$PFX/user.reg.cursorbeacon-backup"
  set_override "$PFX/user.reg" add
  ok "Wine set to load the mod for this game (no launch options needed)."
  echo
  ok "Installed! Start the game as usual."
else
  echo
  warn "Almost done - one extra step, because the game's Wine prefix doesn't exist yet"
  warn "(the game has never been launched) or couldn't be found."
  say  "Either: launch the game once, quit, and run this installer again,"
  say  "or:     Steam > Dawn of War IV > Properties > Launch Options, paste:"
  echo
  printf '      %s%s%s\n' "$c_hi" "$LAUNCH_OPT" "$c_0"
  echo
  say  "(CrossOver/Whisky: add a 'version' = 'native, builtin' DLL override in the bottle's Wine config.)"
fi
echo
say "Settings: $GAME/CursorBeacon/CursorBeacon.ini"
say "Change Color= in that file to any colour you like (e.g. #00FF66), then restart the game."
exit 0
