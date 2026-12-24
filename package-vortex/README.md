# CursorBeacon for Dawn of War IV: Vortex / Nexus Mods package

Made by barthol0 - <https://bartholo.io> - MIT License

Recolours the game's mouse cursors so they're easy to see. Every cursor keeps its shape and
still changes on hover; only the colour changes. Optionally make them bigger or add an outline.

This package is laid out for **Vortex** (with the Dawn of War IV Vortex extension). There are
two, install **one**:

| Package | Edition | Needs | Settings |
| --- | --- | --- | --- |
| `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` | **Standalone** | nothing | `CursorBeacon\CursorBeacon.ini` in the game folder, restart the game after a change |
| `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` | **MCM edition** | BepInEx IL2CPP pack (6.0.0-be.793) + DoW4 MCM | in game: **MODS → CursorBeacon**, applied live |

## Install with Vortex

Install the zip as a mod, enable it and click **Deploy Mods**.

- **Standalone:** Vortex puts `version.dll` and the `CursorBeacon` folder next to
  `DawnOfWar4.exe`. Vortex may show a note that the archive isn't a BepInEx mod: that's
  expected, the standalone edition doesn't use BepInEx.
- **MCM edition:** Vortex puts `plugins\CursorBeacon` into the game's `BepInEx` folder.

Updates come through Vortex / Nexus Mods like any other mod. (The copies on GitHub can update
themselves; these don't.)

## Install by hand

- **Standalone:** extract into the folder with `DawnOfWar4.exe`.
- **MCM edition:** extract into that folder's `BepInEx` folder, so you get
  `BepInEx\plugins\CursorBeacon\CursorBeacon.MCM.dll`.

On Linux, Steam Deck and macOS (no Vortex), use the installer package from GitHub instead:
<https://github.com/barthol0/cursor-beacon-dow4/releases/latest>. It sets up Proton/Wine for you.

## Settings

- **Standalone:** edit `CursorBeacon\CursorBeacon.ini` (every setting is explained in it), or
  build one in the web editor: <https://barthol0.github.io/cursor-beacon-dow4/>
- **MCM edition:** MODS → CursorBeacon: colour, swatches, a colour mixer, 20 presets, size,
  outline, and a preview panel while you edit. **Open web editor** opens the web editor with
  your settings.

## Logs and help

- **Standalone:** `CursorBeacon\CursorBeacon.log` in the game folder.
- **MCM edition:** `BepInEx\LogOutput.log` and `BepInEx\plugins\CursorBeacon\CursorBeacon.log`.

Bugs: <https://github.com/barthol0/cursor-beacon-dow4/issues>

Never reads or writes game memory or game files: it only changes which pointer image Windows
shows over the game window. This package makes no network connections.

Unofficial, fan-made mod, not affiliated with or endorsed by Games Workshop, King Art Games or
any publisher of Dawn of War IV.
