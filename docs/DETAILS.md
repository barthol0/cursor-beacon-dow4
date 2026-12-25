# CursorBeacon in detail

The longer explanations behind the [README](../README.md): how the installer chooses, everything on
the in-game menu, how automatic updates work, and how the mod works inside.

## Which zip is which

| You use | Standalone | MCM edition |
| --- | --- | --- |
| **The installer** (Windows, Linux, Steam Deck, macOS) | `CursorBeacon-DoW4-vX.Y.Z.zip` (both editions) | same zip |
| **Vortex** (or extracting by hand) | `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` | `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` |
| **BepInEx by hand, with auto-updates** | | `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` |

The Vortex zips follow the Dawn of War IV Vortex extension's layout and leave out the
self-updater and the installer scripts: Vortex installs and updates them. The same two files are
on [Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48).

## The installer

`CursorBeacon-DoW4-vX.Y.Z.zip` contains both editions. Its installer picks for you when there's only
one real choice: without BepInEx in the game folder it installs the standalone edition straight
away. With BepInEx it asks once: press **1** (standalone) or **2** (MCM), no Enter needed, and it
continues with MCM by itself after 10 seconds. The window closes by itself after a successful
install. Run it again and pick the other one to switch: installing one edition removes the
other, and your `CursorBeacon.ini` is kept in case you switch back. To skip the question:

```bash
bash CursorBeacon/files/install.sh --standalone    # or --mcm
```

```powershell
powershell -ExecutionPolicy Bypass -File CursorBeacon\files\install.ps1 -Edition mcm   # or standalone
```

## MCM edition

1. Install the Dawn of War IV BepInEx IL2CPP pack (BepInEx 6.0.0-be.793) and
   [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32).
2. Install CursorBeacon's MCM edition, one of:
   - **The installer** from `CursorBeacon-DoW4-vX.Y.Z.zip`: choose
     **2) MCM**.
   - **Vortex:** `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip`.
   - **By hand, with auto-updates:** close the game and extract
     `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` into the folder with `DawnOfWar4.exe`, which gives
     `BepInEx/plugins/CursorBeacon/` and `BepInEx/patchers/CursorBeacon/` (the updater).
   - **Linux / Steam Deck / macOS:** extract the zip anywhere, open
     `BepInEx/plugins/CursorBeacon/` and double-click `Install - Linux & Steam Deck.desktop` (or
     `Install - macOS.command`), or run:
     ```bash
     bash BepInEx/plugins/CursorBeacon/files/install.sh
     ```
     It finds the game, checks BepInEx is there, copies the plugin in, and sets the
     `winhttp` DLL override that Proton/Wine needs to load BepInEx, so you don't need
     `WINEDLLOVERRIDES="winhttp=n,b" %command%` in the launch options. Uninstall with the
     `Uninstall` launcher next to it, which leaves BepInEx's override in place for your other mods.
3. Start the game, open **MODS** from the main menu and pick **CursorBeacon**. Changes apply
   right away.

The MCM page has an in-game **colour editor** that works like the
[web editor](https://barthol0.github.io/cursor-beacon-dow4/#preview):

- **Presets:** 20 buttons, the same presets as the web editor's dropdown, each setting colour, size and outline
  in one click: Mod default, Cyan + magenta, Big green, White + black edge, Yellow + black edge, Cyan + yellow edge, Magenta + white edge, Red + white edge, Orange + black edge, Pink + black edge, Lime with no outline, Huge cyan, Blue + white edge, Blue + gold edge, Red + gold edge, Yellow + magenta edge, White + red edge, Dark + white edge, Big lime + black edge, Huge yellow.
- **Colour swatch:** the colour names the mod knows, as a dropdown.
- **Colour mixer:** Hue, Saturation and Brightness sliders, the colour picker. The Hue slider
  has clickable stops at Red, Yellow, Green, Cyan, Blue and Magenta.
- **Colour:** the `#RRGGBB` value, so you can paste a colour from the web editor.

All of them stay in step, and the cursor changes as you go. The outline colour has the same
hex field and swatches.

- **Preview panel:** MCM can't draw colours, so CursorBeacon shows a small panel in the
  top-right corner of the game while you edit: your current cursor recoloured on a dark and a
  light background, swatches for the colour and the outline with their `#RRGGBB` values, and
  the size. **Preview panel** chooses when: *WhileEditing* (a few seconds after each change, the
  default), *Always* or *Off*. The **Show preview** button shows it for 15 seconds, and **Hide preview** hides it
  until your next change, even when set to *Always*. It's
  click-through and only shows while the game is the active window.
- **Open web editor:** opens the [web editor](https://barthol0.github.io/cursor-beacon-dow4/#preview)
  in your browser with your in-game settings already filled in, to try them on game scenes or
  pick from more colours. Paste a `#RRGGBB` from it back into **Colour**.

Without MCM, the same settings are in `BepInEx/config/com.barthol0.cursorbeacon.cfg`. If the
standalone `version.dll` is also installed, the MCM edition uses it rather than hooking the
cursor twice, but you can uninstall the standalone one. Logs:
`BepInEx/LogOutput.log` and `BepInEx/plugins/CursorBeacon/CursorBeacon.log`.

## Automatic updates (MCM edition, GitHub copies)

The MCM edition installed with the installer or from `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` keeps
itself up to date. (Vortex copies don't include the updater: Vortex updates them. The
standalone edition never uses the network.) When the game starts, a small BepInEx preloader
patcher (`BepInEx/patchers/CursorBeacon/`) checks the latest
[GitHub release](https://github.com/barthol0/cursor-beacon-dow4/releases/latest), at most once
every 6 hours. If there's a newer version, it downloads the MCM zip and installs it before the
mod loads, so the new version runs right away.

- **Turn it off:** **MODS → CursorBeacon → Updates → Auto-update**, or `AutoUpdate = false` under
  `[Updates]` in `BepInEx/config/com.barthol0.cursorbeacon.cfg`. `CheckHours` sets how often it
  checks (1–168 hours).
- **What it contacts:** only `api.github.com` and GitHub's release downloads. It sends nothing
  but a normal web request with a `CursorBeacon-Updater/<version>` user agent.
- **What it changes:** only `BepInEx/plugins/CursorBeacon/` and `BepInEx/patchers/CursorBeacon/`,
  never your settings or other mods. It installs a release only if the zip has the exact
  expected name and address, its SHA-256 matches the one published with the release, and every
  file in it belongs in those two folders. Anything else is refused and logged.
- **Offline or GitHub down:** it gives up after 3 seconds and the installed version runs as
  usual. It never stops the game from starting.
- Pre-releases are never installed automatically. The standalone edition doesn't update
  itself: download new versions from [Releases](https://github.com/barthol0/cursor-beacon-dow4/releases).

What it did is in `BepInEx/LogOutput.log` (look for "CursorBeacon Updater").

## Finding and editing the file

**Any system:** in Steam, right-click Dawn of War IV → **Manage → Browse local files**, open the
folder with `DawnOfWar4.exe`, then `CursorBeacon`.

Or with a command. Each one searches your Steam libraries for the file and opens it in a text
editor:

<details>
<summary><b>Windows</b> (PowerShell)</summary>

```powershell
$steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam').SteamPath -replace '/', '\'
$libs = @($steam) + ([regex]::Matches((Get-Content "$steam\steamapps\libraryfolders.vdf" -Raw), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' })
$ini = $libs | Select-Object -Unique | ForEach-Object { Get-ChildItem "$_\steamapps\common" -Filter CursorBeacon.ini -Recurse -Depth 4 -ErrorAction SilentlyContinue } | Select-Object -First 1 -ExpandProperty FullName
notepad $ini
```
</details>

<details>
<summary><b>Linux / Steam Deck</b> (terminal or Konsole)</summary>

```bash
INI="$(cat ~/.steam/steam/steamapps/libraryfolders.vdf ~/.local/share/Steam/steamapps/libraryfolders.vdf ~/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/libraryfolders.vdf 2>/dev/null | awk -F'"' '$2=="path"{print $4}' | sort -u | while IFS= read -r lib; do find "$lib/steamapps/common" -maxdepth 5 -path '*/CursorBeacon/CursorBeacon.ini' 2>/dev/null; done | head -n 1)"
xdg-open "$INI"
```
</details>

<details>
<summary><b>macOS</b> (Terminal)</summary>

```bash
INI="$(find ~/Library/Application\ Support/CrossOver/Bottles ~/Library/Containers/com.isaacmarovitz.Whisky/Bottles -path '*/CursorBeacon/CursorBeacon.ini' 2>/dev/null | head -n 1)"
open -e "$INI"
```
</details>

## How it works

CursorBeacon is a small `version.dll` that Windows (and Wine) loads with the game. It forwards
every real `version.dll` call to the system copy. Dawn of War IV is a Unity game that uses a
hardware cursor, so its themed cursors go through the Windows cursor API. CursorBeacon catches
the game's `SetCursor` calls and swaps each cursor for a recoloured copy of the same cursor.
The pixels are read, tinted by brightness, then optionally scaled and outlined. Results are
cached, so hover changes stay instant.

The MCM edition runs the same code from `CursorBeacon.native.dll`, loaded by a small BepInEx
plugin. The plugin declares the settings as BepInEx config entries, which DoW4 MCM shows in its
menu, and passes every change to the native code, which drops its cached cursors so the next
one is redrawn with the new settings.
