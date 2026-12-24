#!/usr/bin/env bash
# CursorBeacon installer for Linux, Steam Deck and macOS (Wine/CrossOver/Whisky).
# Made by barthol0 - https://bartholo.io - MIT License.
# Finds Dawn of War IV, copies the mod in, and tells Wine to load it.
# Two editions:
#   standalone  version.dll + CursorBeacon/CursorBeacon.ini in the game folder
#   mcm         BepInEx/plugins/CursorBeacon/ (needs the BepInEx IL2CPP pack + DoW4 MCM)
# The main zip carries both (files/version.dll, and files/mcm/BepInEx/...) and asks which one;
# the MCM zip carries only the MCM edition (CursorBeacon.MCM.dll next to files/).
# Installing one edition removes the other.
#   ./install.sh                 install (auto-detect game, ask which edition)
#   ./install.sh /path/to/game   install into a specific folder
#   ./install.sh --standalone    install the standalone edition without asking
#   ./install.sh --mcm           install the MCM edition without asking
#   ./install.sh --uninstall     remove whichever edition is installed
# Works with bash 3.2 (macOS default).
set -u

EXE="DawnOfWar4.exe"
HERE="$(cd "$(dirname "$0")" && pwd)"          # .../CursorBeacon/files
PKG="$(dirname "$HERE")"                        # .../CursorBeacon
UNINSTALL=0
GAME_ARG=""
EDITION=""
for a in "$@"; do
  case "$a" in
    --uninstall|-u) UNINSTALL=1 ;;
    --standalone)   EDITION=standalone ;;
    --mcm)          EDITION=mcm ;;
    --edition=*)    EDITION="${a#--edition=}" ;;
    *) GAME_ARG="$a" ;;
  esac
done

# What this package can install.
# MCM_SRC is a folder holding the MCM edition in its game-folder layout:
#   BepInEx/plugins/CursorBeacon/ (plugin) and BepInEx/patchers/CursorBeacon/ (updater).
STD_DLL=""; MCM_SRC=""
[ -f "$HERE/version.dll" ] && STD_DLL="$HERE/version.dll"
if [ -f "$PKG/CursorBeacon.MCM.dll" ]; then                              # MCM zip
  MCM_SRC="$(cd "$PKG/../../.." && pwd)"
elif [ -f "$HERE/mcm/BepInEx/plugins/CursorBeacon/CursorBeacon.MCM.dll" ]; then   # main zip
  MCM_SRC="$HERE/mcm"
fi

c_ok=$'\033[32m'; c_warn=$'\033[33m'; c_err=$'\033[31m'; c_hi=$'\033[36m'; c_0=$'\033[0m'
say()  { printf '  %s\n' "$*"; }
ok()   { printf '  %s%s%s\n' "$c_ok" "$*" "$c_0"; }
warn() { printf '  %s%s%s\n' "$c_warn" "$*" "$c_0"; }
die()  { printf '  %s%s%s\n' "$c_err" "$*" "$c_0"; exit 1; }

echo
printf '  %sCursorBeacon for Dawn of War IV%s\n' "$c_hi" "$c_0"
printf '  %s-------------------------------%s\n' "$c_hi" "$c_0"
printf '  by barthol0 - https://bartholo.io\n'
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
  local libs lib hit acf dir
  libs=$(steam_libraries | awk '!seen[$0]++')
  # Fast: Steam's small appmanifest files name the game's folder, so only that folder is searched.
  while IFS= read -r lib; do
    [ -n "$lib" ] || continue
    for acf in "$lib/steamapps"/appmanifest_*.acf; do
      [ -f "$acf" ] || continue
      grep -qiE '"name"[[:space:]]+"[^"]*Dawn of War (IV|4)' "$acf" || continue
      dir=$(awk -F'"' '$2=="installdir"{print $4; exit}' "$acf")
      [ -n "$dir" ] && [ -d "$lib/steamapps/common/$dir" ] || continue
      hit=$(find "$lib/steamapps/common/$dir" -maxdepth 3 -name "$EXE" -type f 2>/dev/null | head -n 1)
      if [ -n "$hit" ]; then dirname "$hit"; return 0; fi
    done
  done <<< "$libs"
  # Slow fallback: search every game folder.
  while IFS= read -r lib; do
    [ -d "$lib/steamapps/common" ] || continue
    hit=$(find "$lib/steamapps/common" -maxdepth 4 -name "$EXE" -type f 2>/dev/null | head -n 1)
    if [ -n "$hit" ]; then dirname "$hit"; return 0; fi
  done <<< "$libs"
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

set_override() {   # $1 = user.reg   $2 = add|remove   $3 = dll name (default version)
  local reg="$1" tmp="$1.cursorbeacon.tmp"
  # pass via ENVIRON: awk -v would turn the \\ in the key into \
  SC_KEY="$REG_KEY" SC_MODE="$2" SC_DLL="${3:-version}" SC_NOW="$(date +%s)" awk '
    BEGIN { key=ENVIRON["SC_KEY"]; mode=ENVIRON["SC_MODE"]; now=ENVIRON["SC_NOW"]; dll=ENVIRON["SC_DLL"]
            val="\"" dll "\"=\"native,builtin\""; insec=0; pending=0; found=0 }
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
      if (insec && index($0, "\"" dll "\"=")==1 && (mode=="add" || $0==val)) next   # replace ours / remove only ours
      print
    }
    END {
      flush()
      if (mode=="add" && !found) { print ""; print key " " now; print val }
    }' "$reg" > "$tmp" && mv "$tmp" "$reg"
}

PFX=$(find_prefix || true)
REG="${PFX:+$PFX/user.reg}"
[ -n "$REG" ] && [ ! -f "$REG" ] && REG=""
PLUGIN_DIR="$GAME/BepInEx/plugins/CursorBeacon"
PATCHER_DIR="$GAME/BepInEx/patchers/CursorBeacon"     # the MCM edition's auto-updater

backup_reg() { [ -f "$REG.cursorbeacon-backup" ] || cp "$REG" "$REG.cursorbeacon-backup"; }
has_bepinex() { [ -f "$GAME/winhttp.dll" ] && [ -d "$GAME/BepInEx/core" ]; }
ours_dll() { [ -f "$GAME/version.dll" ] && grep -q "CursorBeacon" "$GAME/version.dll" 2>/dev/null; }

remove_standalone() {   # keeps CursorBeacon/CursorBeacon.ini when $1 = keep-ini
  local had=0
  if ours_dll; then rm -f "$GAME/version.dll"; had=1; fi
  if [ "${1:-}" = keep-ini ]; then rm -f "$GAME/CursorBeacon/CursorBeacon.log"
  else rm -rf "$GAME/CursorBeacon"; fi
  # Full uninstall: always drop our override. Switching editions: only if the dll was ours.
  if [ -n "$REG" ] && { [ "$had" = 1 ] || [ "${1:-}" != keep-ini ]; }; then
    set_override "$REG" remove version
  fi
  return $((1 - had))
}

remove_mcm() {
  # Leaves the winhttp override alone: BepInEx and its other mods need it.
  [ -d "$PLUGIN_DIR" ] || [ -d "$PATCHER_DIR" ] || return 1
  rm -rf "$PLUGIN_DIR" "$PATCHER_DIR"
}

# ---------------------------------------------------------------- uninstall
if [ "$UNINSTALL" = 1 ]; then
  remove_standalone && say "Removed the standalone edition."
  remove_mcm && say "Removed the MCM edition. (Its settings stay in BepInEx/config/com.barthol0.cursorbeacon.cfg.)"
  ok "Uninstalled."
  exit 0
fi

# ---------------------------------------------------------------- pick edition
if has_bepinex; then BEPINEX=1; else BEPINEX=0; fi
if [ -z "$EDITION" ]; then
  if   [ -z "$MCM_SRC" ]; then EDITION=standalone
  elif [ -z "$STD_DLL" ]; then EDITION=mcm
  elif [ "$BEPINEX" = 0 ]; then
    # MCM can't work without BepInEx, so there's nothing to ask.
    EDITION=standalone
    say "BepInEx isn't installed, so installing the standalone edition."
    say "(For in-game settings later: install BepInEx + DoW4 MCM, then run this again.)"
  elif [ -t 0 ]; then
    echo
    say "BepInEx found. Which edition do you want?"
    say "  1) Standalone - settings in CursorBeacon.ini, restart the game after a change."
    say "  2) MCM        - settings in the game (MODS > CursorBeacon), applied live,"
    say "                  updates itself. Needs DoW4 MCM."
    # One key, no Enter needed; MCM by itself after 10 seconds.
    printf '  Press 1 or 2 (MCM in 10 s): '
    IFS= read -r -s -n 1 -t 10 ans || ans=""
    case "$ans" in
      1|s|S) EDITION=standalone ;;
      2|m|M|"") EDITION=mcm ;;
      *) echo; die "Not 1 or 2. Nothing changed." ;;
    esac
    echo "$( [ "$EDITION" = mcm ] && echo 2 || echo 1)"
  else
    EDITION=mcm
    say "No terminal to ask in: installing the MCM edition (pass --standalone or --mcm to choose)."
  fi
fi
case "$EDITION" in
  standalone) [ -n "$STD_DLL" ] || die "This package has no standalone edition. Get CursorBeacon-DoW4-vX.Y.Z.zip." ;;
  mcm)        [ -n "$MCM_SRC" ] || die "This package has no MCM edition. Get CursorBeacon-DoW4-MCM-vX.Y.Z.zip." ;;
  *)          die "Unknown edition '$EDITION' (use standalone or mcm). Nothing changed." ;;
esac
echo
printf '  %sInstalling the %s edition%s\n' "$c_hi" "$( [ "$EDITION" = mcm ] && echo MCM || echo standalone)" "$c_0"

# ---------------------------------------------------------------- MCM edition
if [ "$EDITION" = mcm ]; then
  if [ "$BEPINEX" = 0 ]; then
    warn "BepInEx isn't installed in this game folder."
    say  "The MCM edition is a BepInEx plugin. Install the Dawn of War IV BepInEx IL2CPP"
    say  "pack (6.0.0-be.793) and DoW4 MCM first, start the game once, then run this again:"
    say  "  https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32"
    [ -n "$STD_DLL" ] && say "Or run this again and choose the standalone edition, which needs nothing."
    die  "Nothing changed."
  fi

  # Already extracted straight into the game folder? Then the files are in place.
  if [ "$(cd "$MCM_SRC" && pwd -P)" != "$(cd "$GAME" && pwd -P)" ]; then
    for d in plugins/CursorBeacon patchers/CursorBeacon; do
      [ -d "$MCM_SRC/BepInEx/$d" ] || continue
      mkdir -p "$GAME/BepInEx/$d" && cp -Rf "$MCM_SRC/BepInEx/$d/." "$GAME/BepInEx/$d/" \
        || die "Couldn't copy files (permissions?)."
    done
  fi
  ok "Plugin copied to BepInEx/plugins/CursorBeacon, auto-updater to BepInEx/patchers/CursorBeacon."
  if remove_standalone keep-ini; then
    say "Removed the standalone edition (your CursorBeacon.ini is kept, in case you switch back)."
  fi

  # Proton/Wine only loads BepInEx's winhttp.dll from the game folder if told to.
  LAUNCH_OPT='WINEDLLOVERRIDES="winhttp=n,b" %command%'
  if [ -n "$REG" ]; then
    backup_reg
    set_override "$REG" add winhttp
    ok "Wine set to load BepInEx for this game (no launch options needed)."
    echo
    ok "Installed! Start the game, open MODS in the main menu and pick CursorBeacon."
  else
    echo
    warn "One extra step: the game's Wine prefix doesn't exist yet or couldn't be found."
    say  "If BepInEx already loads (its console or BepInEx/LogOutput.log appears), you're done."
    say  "Otherwise: Steam > Dawn of War IV > Properties > Launch Options, paste:"
    echo
    printf '      %s%s%s\n' "$c_hi" "$LAUNCH_OPT" "$c_0"
    echo
    say  "(CrossOver/Whisky: add a 'winhttp' = 'native, builtin' DLL override in the bottle's Wine config.)"
  fi
  echo
  say "Settings: MODS > CursorBeacon in the game (needs DoW4 MCM),"
  say "or BepInEx/config/com.barthol0.cursorbeacon.cfg"
  exit 0
fi

# ---------------------------------------------------------------- standalone edition
if [ -f "$GAME/version.dll" ] && ! ours_dll; then
  die "The game folder already has a version.dll from another mod. Remove it first. Nothing changed."
fi

cp -f "$STD_DLL" "$GAME/version.dll" || die "Couldn't copy files (permissions?)."
mkdir -p "$GAME/CursorBeacon"
if [ -f "$GAME/CursorBeacon/CursorBeacon.ini" ]; then
  say "Kept your existing CursorBeacon.ini"
else
  cp "$PKG/CursorBeacon.ini" "$GAME/CursorBeacon/CursorBeacon.ini"
fi
ok "Mod files copied."
remove_mcm && say "Removed the MCM edition (BepInEx/plugins and patchers/CursorBeacon)."

# Wine only loads a game-folder version.dll if told to. Do it per game, in the prefix.
LAUNCH_OPT='WINEDLLOVERRIDES="version=n,b" %command%'
if [ -n "$REG" ]; then
  backup_reg
  set_override "$REG" add version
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
