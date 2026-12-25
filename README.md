# CursorBeacon

**Never lose your cursor in Warhammer 40,000: Dawn of War IV again.**

[![Latest release](https://img.shields.io/github/v/release/barthol0/cursor-beacon-dow4?label=download&color=ffee00)](https://github.com/barthol0/cursor-beacon-dow4/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/barthol0/cursor-beacon-dow4/total)](https://github.com/barthol0/cursor-beacon-dow4/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[![A large cyan cursor with a magenta outline over a Dawn of War IV battle](site/img/hero-1280.webp)](https://barthol0.github.io/cursor-beacon-dow4/)

The game's cursor is easy to lose in a busy battle, and there's no setting to change it.
CursorBeacon makes it stand out:

- **Any colour** you like
- **Bigger**, up to 8×
- **An outline** in any colour, 1–8 px

Every cursor keeps its shape and still changes when you attack, move and so on. The mod is free
and works alongside other mods.

**[🎨 Try colours in your browser](https://barthol0.github.io/cursor-beacon-dow4/#preview)** ·
**[⬇️ Download](https://github.com/barthol0/cursor-beacon-dow4/releases/latest)** ·
**[📦 Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48)** ·
**[🐞 Report a bug](https://github.com/barthol0/cursor-beacon-dow4/issues)**

## Pick an edition

Both look the same in game. The difference is how you change the settings.

| | **Standalone** | **MCM edition** |
| --- | --- | --- |
| Best if you | want the simplest install | already use BepInEx mods |
| You change settings | in a text file, then restart the game | in the game's menu, and see them right away |
| You also need | nothing | the [BepInEx pack](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/2) and [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) |

Not sure? Take **Standalone**.

## Install

### With the installer (Windows, Linux, Steam Deck)

1. Download `CursorBeacon-DoW4-vX.Y.Z.zip` from the
   [latest release](https://github.com/barthol0/cursor-beacon-dow4/releases/latest) and unzip it.
2. Close the game. On Linux and Steam Deck, make sure you've started it at least once before.
3. Double-click the installer for your system:
   - **Windows:** `Install - Windows.bat`. If Windows shows a warning, click
     **More info → Run anyway**.
   - **Linux and Steam Deck:** `Install - Linux & Steam Deck.desktop`. If asked, choose
     **Trust / Allow launching**. On Steam Deck, do this in Desktop Mode.
4. Start the game.

The installer finds the game for you. If you have BepInEx, it asks which edition you want.

**macOS** (CrossOver or Whisky) should work too, but nobody has tested it yet. Right-click
`Install - macOS.command` and choose **Open**, then
[tell us how it went](https://github.com/barthol0/cursor-beacon-dow4/issues).

### With Vortex

1. Open the [files on Nexus Mods](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48?tab=files).
2. Click **Mod manager download** on the edition you want.
3. Enable it in Vortex and click **Deploy Mods**.

For Standalone, Vortex may say it isn't a BepInEx mod. That's expected.

### By hand

Choose **Manual download** on the same Nexus Mods files, then extract:

- **Standalone:** into the folder with `DawnOfWar4.exe`
- **MCM edition:** into the `BepInEx` folder inside the game folder

## Change the settings

**MCM edition:** in the game's main menu, open **MODS → CursorBeacon**. It has 20 ready-made presets,
colour sliders and a small preview.

**Standalone:**

1. Choose your look in the [web editor](https://barthol0.github.io/cursor-beacon-dow4/#preview).
2. Download the `CursorBeacon.ini` it makes, or copy the
   [command](https://barthol0.github.io/cursor-beacon-dow4/#apply) that saves it for you.
3. Put the file in the `CursorBeacon` folder next to `DawnOfWar4.exe`, replacing the old one.
   To find that folder: in Steam, right-click the game → **Manage → Browse local files**.
4. Restart the game.

<details>
<summary><b>All settings in CursorBeacon.ini</b></summary>

| Setting | Default | What it does |
| --- | --- | --- |
| `Color` | `#FFEE00` | Cursor colour: `#RRGGBB`, or `yellow green cyan magenta pink red orange lime blue white black` |
| `Strength` | `100` | How strong the colour is: `100` = full, `50` = half |
| `Scale` | `1.0` | Cursor size, `0.5`–`8.0` |
| `Outline` | `0` | Outline width in pixels, `1`–`8`, or `0` for none |
| `OutlineColor` | `#000000` | Outline colour |
| `Mode` | `tint` | `tint` = recolour the game's cursors, `system` = use your normal desktop pointer, `file` = use your own cursor file |
| `File` | | Your `.cur` or `.ani` file, for `Mode=file`: a full path, or a file name in the `CursorBeacon` folder |
| `FileSize` | `0` | Size in pixels for `Mode=file`, `0` = the file's own size |
| `ForceVisible` | `0` | `1` = show the cursor even when the game hides it |
| `Enabled` | `1` | `0` = turn the mod off without uninstalling |

</details>

## Something not working?

| Problem | Try this |
| --- | --- |
| Nothing changed in game | Restart the game. Standalone only reads its settings at start |
| Nothing happens on Linux, Steam Deck or macOS | Start the game once, quit, and run the installer again. Still nothing? In Steam, open the game's **Properties → Launch Options** and add `WINEDLLOVERRIDES="version=n,b" %command%` |
| There's no **MODS** button (MCM edition) | BepInEx or DoW4 MCM isn't loading. On Linux, Steam Deck or macOS, run the installer again, or add the launch option `WINEDLLOVERRIDES="winhttp=n,b" %command%` |
| Windows can't write to the game folder | Right-click `Install - Windows.bat` → **Run as administrator** |

Still stuck? [Open an issue](https://github.com/barthol0/cursor-beacon-dow4/issues) and attach
the log:

- **Standalone:** `CursorBeacon.log` in the `CursorBeacon` folder
- **MCM edition:** `BepInEx/LogOutput.log` and `BepInEx/plugins/CursorBeacon/CursorBeacon.log`

## Uninstall

- **Installer:** run the `Uninstall` file for your system.
- **Vortex:** remove the mod in Vortex.
- **By hand, Standalone:** delete `version.dll` and the `CursorBeacon` folder next to `DawnOfWar4.exe`.
- **By hand, MCM edition:** delete `BepInEx/plugins/CursorBeacon` and, if it's there,
  `BepInEx/patchers/CursorBeacon`.

## Is it safe?

- It never reads or changes the game's memory or files. It only swaps the picture of the cursor.
- Standalone never goes online.
- The MCM edition from GitHub checks GitHub for its own updates. You can turn that off in
  **MODS → CursorBeacon → Updates**. The Nexus Mods copy has no updater: Vortex updates it.
- All the code is here for anyone to read.

## Screenshots

[![Dawn of War IV battle with the cyan attack cursor targeting an enemy walker](site/img/target-1280.webp)](site/img/target.webp)

[![Sixteen cursor colour, size and outline combinations over Dawn of War IV scenes](site/img/combos-1280.webp)](site/img/combos.webp)

More on the [website](https://barthol0.github.io/cursor-beacon-dow4/#screenshots).

## More

- [CursorBeacon in detail](docs/DETAILS.md): every in-game option, automatic updates, how it works
- [What changed in each version](CHANGELOG.md)
- For developers: [building it](docs/BUILD.md) and [releasing it](docs/RELEASE.md)

## Credits

Made by [barthol0](https://github.com/barthol0) · [bartholo.io](https://bartholo.io). If it helps
you, a ⭐ helps other players find it.

- [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) by CowboyJohnn provides
  the in-game menu.
- The updater follows the design of
  [DoW4Painter.com Integration](https://github.com/Uriel1339/dow4painter-ingame) by
  [Uriel1339](https://github.com/Uriel1339). Thank you!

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
