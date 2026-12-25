# CursorBeacon for Warhammer 40,000: Dawn of War IV

Recolours the game's mouse cursors so they're easy to see. Every cursor keeps its shape and
still changes on hover (attack, move, etc.); only the colour changes. Optionally make them
bigger or add an outline.

## Two editions

1. **Standalone**: nothing else needed. Settings are in `CursorBeacon.ini` (see below);
   restart the game after a change.
2. **MCM**: settings in the game under **MODS → CursorBeacon**, applied live. Needs the
   Dawn of War IV BepInEx IL2CPP pack and
   [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32).
   Comes with an in-game colour editor (20 presets, swatches, colour sliders), a
   preview panel while you edit, and keeps itself up to date from GitHub (you can
   turn that off).
   More in `files/mcm/BepInEx/plugins/CursorBeacon/README.md`.

Without BepInEx in the game folder, the installer installs the standalone edition straight
away. With BepInEx, it asks once: press **1** or **2** (no Enter needed), or wait 10 seconds
for MCM. The window closes by itself after a successful install. To switch later, run it again
and pick the other one: installing one edition removes the other, and your `CursorBeacon.ini`
is kept.

Using **Vortex**? Get `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` or
`CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` from the release instead of this zip.

## Install (double-click, both editions)

| System | Run |
| --- | --- |
| Windows | `Install - Windows.bat` |
| Linux / Steam Deck | `Install - Linux & Steam Deck.desktop` (or run `files/install.sh` in a terminal) |
| macOS (CrossOver / Whisky) | `Install - macOS.command` (first time: right-click → Open) |

macOS hasn't been tested yet, but it uses the same Wine setup as Linux and should work.
Please report how it goes (link below).

The installer finds the game in your Steam libraries on its own. If it can't, it asks for the
folder, or you can drag the game folder onto the installer. Close the game before installing.

To skip the edition question: `files/install.sh --standalone` (or `--mcm`) on Linux/macOS,
`files\install.ps1 -Edition standalone` (or `mcm`) on Windows.

**Linux / Steam Deck / macOS:** the installer also tells Proton/Wine to load the mod for this
game only, so no launch options are needed. If the game has never been started, it asks you to
launch it once, or offers this launch option:

```
WINEDLLOVERRIDES="version=n,b" %command%
```

(MCM edition: `WINEDLLOVERRIDES="winhttp=n,b" %command%`, which BepInEx needs anyway.)

## Change the colour and other settings

**MCM edition:** open **MODS** in the game's main menu and pick **CursorBeacon**.

**Standalone edition:** the easiest way is the settings editor on the website. Pick your
settings, see them on the cursor, then download `CursorBeacon.ini` or copy a command for your
system that writes it for you: <https://barthol0.github.io/cursor-beacon-dow4/>

Or by hand:

1. Close the game.
2. In Steam, right-click Dawn of War IV → Manage → Browse local files, open the folder with
   `DawnOfWar4.exe`, then the `CursorBeacon` folder.
3. Open `CursorBeacon.ini` in a text editor and change, for example:
   - `Color=#00FF66`: any `#RRGGBB`, or yellow / green / cyan / magenta / pink / red / ...
   - `Scale=1.5`: bigger cursor, up to 8.0
   - `Outline=1`: 1–8 px border, colour set by `OutlineColor`

   Every setting is explained inside the file.
4. Save and start the game. Settings are read when the game starts.

## Troubleshooting

Check `<game folder>/CursorBeacon/CursorBeacon.log` (MCM edition:
`BepInEx/plugins/CursorBeacon/CursorBeacon.log` and `BepInEx/LogOutput.log`).

- **No CursorBeacon folder or log at all:** the mod isn't loading. On Linux/macOS, add the
  launch option above.
- **"Hooked game window" but no "Recoloured a game cursor" lines:** please report it and
  attach the log (link below).
- **Turn it off without uninstalling:** `Enabled=0` in `CursorBeacon.ini`, or the Enabled
  toggle in MCM.

## Uninstall

Run `Uninstall - Windows.bat`, `Uninstall - Linux & Steam Deck.desktop` or
`Uninstall - macOS.command` (or `files/install.sh --uninstall`). It removes whichever edition
is installed.

## How it works / safety

The standalone edition is a small `version.dll` that Windows (and Wine) loads with the game,
and it forwards all real `version.dll` calls to the system copy. The MCM edition runs the same
code from a BepInEx plugin. Whenever the game shows a cursor, the mod makes a recoloured copy of
that exact cursor and shows it instead. It doesn't read or change game memory or game files, so
it doesn't affect gameplay. The standalone edition never uses the network; the MCM edition only
checks GitHub for its own updates (see its README). The source code is in the `source` folder.

## Bugs / updates

<https://github.com/barthol0/cursor-beacon-dow4>

## Author

Made by [barthol0](https://github.com/barthol0) · [bartholo.io](https://bartholo.io)

## License / disclaimer

CursorBeacon's code is released under the MIT License (see `LICENSE.txt`). It covers this mod's
own code only.

Unofficial, fan-made mod. Not affiliated with, endorsed, sponsored or approved by Games
Workshop Limited, King Art Games or any publisher of Dawn of War IV. Warhammer, Warhammer
40,000, 40K, Dawn of War, Games Workshop and all associated names, logos and images are ®, ™
and/or © Games Workshop Limited, variably registered around the world, and are used here only
to describe what the mod is for. No challenge to their status is intended. The mod contains no
game files or assets. Use it at your own risk.
