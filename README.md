# CursorBeacon

**A visible cursor for Warhammer 40,000: Dawn of War IV.**

Dawn of War IV has no setting for cursor size or colour, and its themed cursors are easy to
lose in a busy battle. CursorBeacon recolours the game's own cursors so they stand out. Each
cursor keeps its shape and still changes on hover (attack, move, etc.). You can also make the
cursors bigger or give them an outline.

- Recolour every in-game cursor to any colour you like (`#RRGGBB` or a colour name)
- Optional **Scale** (up to 4×) and **Outline** (1–4 px, any colour)
- Works on **Windows**, **Linux / Steam Deck** (Proton) and **macOS** (CrossOver / Whisky)
- One-click installers that find the game in your Steam libraries for you
- No BepInEx needed, and it works alongside other mods
- Never reads or writes game memory, files or network traffic

**[Try colours in your browser →](https://barthol0.github.io/cursor-beacon-dow4/)** Pick a colour,
strength, scale and outline, see the result on the cursor, and copy the settings for your ini.

> **Status:** v1.1 is early. The recolouring works while the mouse is still. v1.1 adds the fix
> for the cursor reverting while it moves, but that fix hasn't been tested in the game yet.
> Bug reports with your `CursorBeacon.log` are very welcome.

## Install

Download `CursorBeacon-DoW4-vX.Y.zip` from [Releases](../../releases), unzip it, close the
game, then double-click the installer for your system:

| System | Installer |
| --- | --- |
| Windows | `Install - Windows.bat` |
| Linux / Steam Deck | `Install - Linux & Steam Deck.desktop` (or run `files/install.sh`) |
| macOS (CrossOver / Whisky) | `Install - macOS.command` (first time: right-click → Open) |

The installer finds Dawn of War IV in your Steam libraries. If it can't, it asks you for the
folder, or you can drag the game folder onto the installer.

On Linux and macOS the installer also tells Proton/Wine to load the mod for this game only,
so you don't need launch options. If the game has never been started, the installer asks you
to launch it once, or prints this launch option to paste into Steam:

```
WINEDLLOVERRIDES="version=n,b" %command%
```

## Settings

Edit `<game folder>/CursorBeacon/CursorBeacon.ini`, save, and restart the game.

| Key | Default | What it does |
| --- | --- | --- |
| `Color` | `#FFEE00` | New cursor colour: `#RRGGBB` or `yellow green cyan magenta pink red orange lime blue white` |
| `Strength` | `100` | How much of the new colour to apply (100 = full, 50 = half-way blend) |
| `Scale` | `1.0` | Cursor size, `1.0`–`4.0` |
| `Outline` | `0` | Border around the cursor in pixels, `0`–`4` |
| `OutlineColor` | `#000000` | Colour of the outline |
| `Mode` | `tint` | `tint` = recolour the game's cursors, `system` = use your OS pointer, `file` = use a `.cur`/`.ani` file |
| `File` / `FileSize` | | Cursor file (and size) for `Mode=file` |
| `ForceVisible` | `0` | `1` = show the pointer even when the game hides it |
| `Enabled` | `1` | `0` = turn the mod off without uninstalling |

To try settings before starting the game, use the
[online preview](https://barthol0.github.io/cursor-beacon-dow4/). It gives you the lines to
paste into the ini.

A setup that shows up well on most maps:

```ini
Color=#00FF66
Scale=1.5
Outline=1
```

## Uninstall

Run `Uninstall - Windows.bat`, `Uninstall - Linux & Steam Deck.desktop` or
`Uninstall - macOS.command`, or `files/install.sh --uninstall`. On Linux/macOS this also
removes the Wine DLL override. Only the override the installer added is removed.

## Troubleshooting

Check `<game folder>/CursorBeacon/CursorBeacon.log`. A working run looks like this:

```
CursorBeacon 1.1 loaded
Redirected SetCursor in UnityPlayer.dll
Hooked game window (class UnityWndClass)
Intercepting the game's SetCursor calls
Recoloured a game cursor (WxH -> WxH)
```

- **No `CursorBeacon` folder or log at all:** the mod isn't loading. On Linux/macOS, add the
  launch option above.
- **"Hooked game window" but no "Recoloured" lines:** please open an issue and attach the log.

## How it works

CursorBeacon is a small `version.dll` that Windows (and Wine) loads with the game. It forwards
every real `version.dll` call to the system copy. Dawn of War IV is a Unity game that uses a
hardware cursor, so its themed cursors go through the Windows cursor API. CursorBeacon catches
the game's `SetCursor` calls and swaps each cursor for a recoloured copy of the same cursor.
The pixels are read, tinted by brightness, then optionally scaled and outlined. Results are
cached, so hover changes stay instant.

## Development

- [docs/BUILD.md](docs/BUILD.md): repo layout, building the DLL and zip, testing locally, versioning
- [docs/RELEASE.md](docs/RELEASE.md): the GitHub Actions pipeline and how to publish a release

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

CursorBeacon contains no game files or game assets. It recolours the cursors the game already
shows, at run time, on your own computer. Use it at your own risk.
