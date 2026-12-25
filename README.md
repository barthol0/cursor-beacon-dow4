# CursorBeacon

**A visible cursor for Warhammer 40,000: Dawn of War IV.**

[![Latest release](https://img.shields.io/github/v/release/barthol0/cursor-beacon-dow4?label=download&color=ffee00)](https://github.com/barthol0/cursor-beacon-dow4/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/barthol0/cursor-beacon-dow4/total)](https://github.com/barthol0/cursor-beacon-dow4/releases)
[![Build](https://img.shields.io/github/actions/workflow/status/barthol0/cursor-beacon-dow4/build.yml)](https://github.com/barthol0/cursor-beacon-dow4/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**[🎨 Settings editor](https://barthol0.github.io/cursor-beacon-dow4/#preview)** ·
**[📦 Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48)** ·
**[🐞 Report a bug](https://github.com/barthol0/cursor-beacon-dow4/issues)**

[![CursorBeacon: the settings editor next to the cyan attack cursor targeting an enemy in Dawn of War IV](site/img/hero-1280.webp)](https://barthol0.github.io/cursor-beacon-dow4/)

Dawn of War IV has no setting for cursor size or colour, and its themed cursors are easy to
lose in a busy battle. CursorBeacon recolours the game's own cursors so they stand out. Each
cursor keeps its shape and still changes on hover (attack, move, etc.). You can also make the
cursors bigger or give them an outline.

- Recolour every in-game cursor to any colour you like (`#RRGGBB` or a colour name)
- Optional **Scale** (up to 4×) and **Outline** (1–8 px, any colour)
- Works on **Windows** and **Linux / Steam Deck** (Proton). **macOS** (CrossOver / Whisky) should
  work the same way but hasn't been tested yet
- One-click installers that find the game in your Steam libraries for you
- No BepInEx needed, and it works alongside other mods. If you do use BepInEx, the
  **MCM edition** puts every setting in the in-game [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) menu, with changes applied live:
  a colour editor with 20 presets, swatches and Hue / Saturation / Brightness sliders, a preview
  panel while you edit, a button that opens the web editor with your settings, and automatic
  updates
- Never reads or writes game memory or game files. The standalone edition never uses the
  network; the MCM edition only checks GitHub for its own updates, which you can turn off

### 🌐 [barthol0.github.io/cursor-beacon-dow4](https://barthol0.github.io/cursor-beacon-dow4/)

The website has everything in one place:

- **[Settings editor](https://barthol0.github.io/cursor-beacon-dow4/#preview):** pick every setting, see the result on the cursor over
  real game scenes at true size, and move your mouse over the scene to try it. Then download
  the complete `CursorBeacon.ini`.
- **[Apply your settings](https://barthol0.github.io/cursor-beacon-dow4/#apply):** pick your system (it's detected automatically) and
  copy a ready-made command that finds your `CursorBeacon.ini` and writes your settings into it.
- **[Install guide](https://barthol0.github.io/cursor-beacon-dow4/#install):** step-by-step for Windows, Linux, Steam Deck and macOS,
  with one-line download-and-install commands.

> **Status:** the standalone and MCM editions both work in game. The MCM edition is tested with
> BepInEx 6.0.0-be.793 and DoW4 MCM 0.9.0 on Linux (Proton). If the cursor ever switches back to
> the game's default colour, especially while the mouse is moving, please
> [open an issue](https://github.com/barthol0/cursor-beacon-dow4/issues) and attach your
> `CursorBeacon.log`. See [CHANGELOG.md](CHANGELOG.md) for what changed in each release.

## Two editions

CursorBeacon comes in two editions. Both use the same cursor code and the same settings, so they
look identical in game:

| | **Standalone** | **MCM** |
| --- | --- | --- |
| Needs | Nothing | [BepInEx IL2CPP pack](https://www.nexusmods.com/warhammer40000dawnofwariv) + [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) |
| Settings | `CursorBeacon.ini`, restart the game after a change | In game: **MODS → CursorBeacon**, applied immediately |
| Updates | Download the new release | GitHub copies update themselves; Vortex copies update through Vortex |
| Network | Never | Only the GitHub copies' update check (can be turned off) |

Each release has four zips. Pick by how you install:

| You use | Standalone | MCM edition |
| --- | --- | --- |
| **The installer** (Windows, Linux, Steam Deck, macOS) | `CursorBeacon-DoW4-vX.Y.Z.zip` (both editions) | same zip |
| **Vortex** (or extracting by hand) | `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` | `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` |
| **BepInEx by hand, with auto-updates** | | `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` |

The Vortex zips follow the Dawn of War IV Vortex extension's layout and leave out the
self-updater and the installer scripts: Vortex installs and updates them. The same two files are
on [Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48).

**`CursorBeacon-DoW4-vX.Y.Z.zip` contains both.** Its installer picks for you when there's only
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


### Vortex (both editions)

On [Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48?tab=files), click
**Mod manager download** on the edition you want, enable it and click **Deploy Mods**.

Or, from the GitHub release, install `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` **or**
`CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` with Vortex (with the Dawn of War IV Vortex
extension), enable it and click **Deploy Mods**.

- **Standalone:** Vortex puts `version.dll` and `CursorBeacon\` next to `DawnOfWar4.exe`. It may
  say the archive isn't a BepInEx mod; that's expected.
- **MCM edition:** Vortex puts `plugins\CursorBeacon\` into the game's `BepInEx` folder. Needs
  the BepInEx IL2CPP pack and DoW4 MCM.

By hand: extract the Standalone zip into the folder with `DawnOfWar4.exe`, or the MCM zip into
its `BepInEx` folder.

### MCM edition

1. Install the Dawn of War IV BepInEx IL2CPP pack (BepInEx 6.0.0-be.793) and
   [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32).
2. Install CursorBeacon's MCM edition, one of:
   - **The installer** from `CursorBeacon-DoW4-vX.Y.Z.zip` (see [Install](#install-installer-both-editions)): choose
     **2) MCM**.
   - **Vortex:** `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` (see [Vortex](#vortex-both-editions)).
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

### Automatic updates (MCM edition, GitHub copies)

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

## Install (installer, both editions)

Download `CursorBeacon-DoW4-vX.Y.Z.zip` from [Releases](../../releases/latest), unzip it, close
the game, then run the installer for your system. It picks the edition for you, or asks once
if BepInEx is installed (see [Two editions](#two-editions)); the steps below are the same for
both. It finds Dawn of War IV in your Steam
libraries; if it can't, it asks for the folder. The [website](https://barthol0.github.io/cursor-beacon-dow4/#install) has one-line
commands that download and install in one go.

**Windows**
1. Double-click `Install - Windows.bat`.
2. If Windows shows "Windows protected your PC", click **More info → Run anyway**.
3. If it can't write to the game folder, right-click the `.bat` → **Run as administrator**.

**Linux**
1. Start the game once and quit, so Proton creates its prefix.
2. Double-click `Install - Linux & Steam Deck.desktop` (choose **Trust / Allow launching** if
   asked), or run it in a terminal:
   ```bash
   bash CursorBeacon/files/install.sh
   ```

**Steam Deck**
1. In Gaming Mode, start the game once and quit.
2. Switch to Desktop Mode: **Steam button → Power → Switch to Desktop**.
3. Extract the zip in Dolphin and double-click `Install - Linux & Steam Deck.desktop`, or run
   the command above in Konsole.
4. Return to Gaming Mode and play.

**macOS (CrossOver / Whisky)**

> Not tested on macOS yet. It uses the same Wine setup as Linux, so it should work. If you try
> it, please [let us know how it went](https://github.com/barthol0/cursor-beacon-dow4/issues), whether it works or not.

1. Start the game once in your bottle and quit.
2. Double-click `Install - macOS.command`. The first time, right-click it → **Open** to get past
   Gatekeeper. Or run `bash CursorBeacon/files/install.sh` in Terminal.
3. If it can't find your bottle, pass the game folder:
   `bash CursorBeacon/files/install.sh "/path/to/Dawn of War IV"`.

On Linux, Steam Deck and macOS the installer tells Proton/Wine to load the mod for this game
only, so no launch options are needed. **Only if the mod doesn't load** (for example the game
had never been started), add this to Steam → Dawn of War IV → Properties → Launch Options:

```
WINEDLLOVERRIDES="version=n,b" %command%
```

## Settings (Standalone)

**MCM edition:** everything is in game under **MODS → CursorBeacon** (see
[MCM edition](#mcm-edition)); the same keys are in `BepInEx/config/com.barthol0.cursorbeacon.cfg`.

**Standalone:** all settings are in `CursorBeacon.ini`, in the `CursorBeacon` folder next to `DawnOfWar4.exe`.
The mod reads it when the game starts, so **close the game, edit, save, and start it again**.

The easiest way is the [settings editor](https://barthol0.github.io/cursor-beacon-dow4/#preview): choose your settings, then download the
file or use the [command for your system](https://barthol0.github.io/cursor-beacon-dow4/#apply) that writes it for you.

| Key | Default | What it does |
| --- | --- | --- |
| `Color` | `#FFEE00` | New colour for all the game's cursors: `#RRGGBB` or `yellow green cyan magenta pink red orange lime blue white black` |
| `Strength` | `100` | How much of the new colour to apply (100 = full, 50 = half-way blend) |
| `Scale` | `1.0` | Cursor size, `0.5`–`4.0` |
| `Outline` | `0` | Border around the cursor in pixels, `0` = off, `1`–`8` |
| `OutlineColor` | `#000000` | Colour of the outline |
| `Mode` | `tint` | `tint` = recolour the game's cursors, `system` = use your OS pointer (loses hover shapes), `file` = use a `.cur`/`.ani` file |
| `File` | | Cursor file for `Mode=file`: a full path, or just a file name if the file is in the `CursorBeacon` folder |
| `FileSize` | `0` | Size in pixels for `Mode=file`, `0` = the file's own size |
| `ForceVisible` | `0` | `1` = show the pointer even when the game hides it. Normally keep `0` |
| `Enabled` | `1` | `0` = turn the mod off without uninstalling |

The installed `CursorBeacon.ini` explains every setting in its comments (the shipped file is
[package/CursorBeacon.ini](package/CursorBeacon.ini)), and the settings editor builds a complete
one with your choices.

### Finding and editing the file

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

## Screenshots

Dawn of War IV with CursorBeacon in a few colour and outline combinations. Every cursor shape
stays, including the attack cursor. The last image shows 16 combinations side by side; the
first two rows are the most visible ones. Click an image for full size, or
[try your own settings on these scenes](https://barthol0.github.io/cursor-beacon-dow4/#preview).

[![Dawn of War IV battle with the cyan attack cursor targeting an enemy walker](site/img/target-1280.webp)](site/img/target.webp)

[![Dawn of War IV main menu with the cyan cursor](site/img/menu-1280.webp)](site/img/menu.webp)

[![Dawn of War IV loading screen with the yellow cursor](site/img/loading-yellow-1280.webp)](site/img/loading-yellow.webp)

[![Sixteen cursor colour, size and outline combinations over Dawn of War IV scenes](site/img/combos-1280.webp)](site/img/combos.webp)

## Uninstall

- **Installed with the installer (either edition):** run `Uninstall - Windows.bat`,
  `Uninstall - Linux & Steam Deck.desktop` or `Uninstall - macOS.command`, or
  `files/install.sh --uninstall`. It removes whichever edition is installed. On Linux/macOS it
  also removes the standalone edition's Wine DLL override, and only that.
- **Vortex:** disable or remove the mod in Vortex.
- **By hand:** Standalone - delete `version.dll` and the `CursorBeacon` folder next to
  `DawnOfWar4.exe`. MCM edition - delete `BepInEx/plugins/CursorBeacon` and
  `BepInEx/patchers/CursorBeacon`.

## Troubleshooting

**Logs.** Standalone: `CursorBeacon.log` next to `CursorBeacon.ini` (the
[website](https://barthol0.github.io/cursor-beacon-dow4/#apply) has a command that shows it).
MCM edition: `BepInEx/plugins/CursorBeacon/CursorBeacon.log`, plus `BepInEx/LogOutput.log` for
BepInEx, MCM and the updater. A working run looks like this:

```
CursorBeacon X.Y.Z loaded
Redirected SetCursor in UnityPlayer.dll
Hooked game window (class UnityWndClass)
Intercepting the game's SetCursor calls
Recoloured a game cursor (WxH -> WxH)
```

- **No `CursorBeacon` folder or log at all:** the mod isn't loading. On Linux, Steam Deck and
  macOS, start the game once and run the installer again, or add the launch option above.
- **Settings don't change anything:** the mod reads the ini only when the game starts, so restart
  the game after saving.
- **"Hooked game window" but no "Recoloured" lines:** please open an issue and attach the log.
- **MCM edition, no MODS button:** BepInEx or DoW4 MCM isn't loading; check
  `BepInEx/LogOutput.log`. On Linux, Steam Deck and macOS BepInEx needs the `winhttp` DLL
  override (the installer sets it; otherwise add `WINEDLLOVERRIDES="winhttp=n,b" %command%`).
- **MCM edition, not updating:** the updater checks at most every *Check every (hours)*; the log
  says when the next check is. Vortex copies don't update themselves.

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

## Development

- [docs/BUILD.md](docs/BUILD.md): repo layout, building the DLLs, the MCM plugin, the updater
  and both zips, testing locally, versioning
- [docs/RELEASE.md](docs/RELEASE.md): the GitHub Actions pipeline and how to publish a release
- [CHANGELOG.md](CHANGELOG.md): what changed in each release

## Author

Made by [barthol0](https://github.com/barthol0) · [bartholo.io](https://bartholo.io).
If CursorBeacon helps you, a ⭐ on the repo helps other players find it.

## Credits

- **Auto-update design:** the MCM edition's updater follows the approach of
  [DoW4Painter.com Integration](https://github.com/Uriel1339/dow4painter-ingame) by
  [Uriel1339](https://github.com/Uriel1339): a BepInEx preloader patcher that updates the
  plugin before it loads, an exact release asset name and address, a SHA-256 published with the
  release, and swapping in DLLs that are already loaded by renaming them. CursorBeacon's code is
  its own implementation of that design. Thank you!
- **In-game settings:** [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32)
  by CowboyJohnn, which the MCM edition plugs into.

## License

The code is released under the [MIT License](LICENSE). The license covers this project's
own code only, not the game or any Games Workshop property.

## Disclaimer

CursorBeacon is an unofficial, fan-made mod. It is not affiliated with, endorsed, sponsored
or approved by Games Workshop Limited, King Art Games or any publisher of Dawn of War IV.

Warhammer, Warhammer 40,000, 40K, Dawn of War, Games Workshop, the Games Workshop logo and all
associated names, logos, races, characters, vehicles, locations, units and images are either
®, ™ and/or © Games Workshop Limited, variably registered around the world, and are used here
only to describe what the mod is for. No challenge to their status is intended. All other
trademarks belong to their respective owners.

Screenshots are from Dawn of War IV and belong to their respective owners; they're shown only
to illustrate the mod. CursorBeacon itself contains no game files or game assets. It
recolours the cursors the game already shows, at run time, on your own computer. Use it at
your own risk.
