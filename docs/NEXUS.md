# Nexus Mods page

Everything needed to put CursorBeacon on Nexus Mods (Warhammer 40,000: Dawn of War IV), and to
keep it updated automatically afterwards. Links in the page text point to the *latest* release
or to pages without a version in them, so nothing goes stale when a new version comes out.

## 1. Create the page (once, by hand)

On Nexus Mods: **Upload a mod** → game *Warhammer 40,000: Dawn of War IV*.

| Field | Value |
| --- | --- |
| Name | `CursorBeacon - Visible Cursor` |
| Summary | `Never lose your cursor: recolours the game's own cursors (any colour, bigger, outlined) and keeps every shape and hover change. Standalone, or in-game settings with DoW4 MCM.` |
| Category | User Interface |
| Version | the latest release's version (`make version`) |
| Tags | User Interface, Quality of Life, Utilities for Players, Accessibility (if offered) |
| Requirements | *none* for the page. On the MCM file: "DoW4 MCM - Mod Configuration Menu" (Nexus mod 32) and the "Dawn of War IV BepInEx IL2CPP pack" |
| Permissions | Open source (MIT): link the GitHub repo; allow others to use the code with credit |
| AI disclosure | The code was written with AI assistance: select the AI-assisted option Nexus offers (the same as DoW4 MCM does) |
| Images | `site/img/target.webp`, `menu.webp`, `loading-yellow.webp`, `combos.webp` (convert to PNG/JPG if Nexus asks) |
| Description | the BBCode in [section 4](#4-page-description-bbcode) |

Then upload these three files from the latest
[GitHub release](https://github.com/barthol0/cursor-beacon-dow4/releases/latest)
(or `make dist`):

| File on Nexus | Upload | Category | Description |
| --- | --- | --- | --- |
| CursorBeacon - Standalone (Vortex) | `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` | Main, **mod manager default** | Standalone edition, needs nothing else. Vortex puts `version.dll` next to `DawnOfWar4.exe`; settings in `CursorBeacon.ini`. Manual install: extract into the folder with `DawnOfWar4.exe`. |
| CursorBeacon - MCM edition (Vortex) | `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` | Main, with the requirements pop-up | In-game settings through DoW4 MCM (MODS → CursorBeacon), colour editor with presets and a preview panel. Needs the BepInEx IL2CPP pack and DoW4 MCM. Manual install: extract into the game's `BepInEx` folder. |
| CursorBeacon - Installer (both editions) | `CursorBeacon-DoW4-vX.Y.Z.zip` | Optional, no mod manager download | Both editions with one-click installers for Windows, Linux, Steam Deck and macOS. Not for Vortex: unzip and run the installer for your system. |

Don't upload `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` to Nexus: it's the GitHub copy with the
self-updater, which Nexus copies don't need (Vortex updates them).

## 2. Automatic uploads (once set up, every release)

`.github/workflows/nexus.yml` uploads each published GitHub release to the three files above
as new versions, archives the old ones, updates the mod's version and adds the changelog. It
does nothing until it's configured. In the GitHub repo, **Settings → Secrets and variables →
Actions**:

| Kind | Name | Value |
| --- | --- | --- |
| Secret | `NEXUSMODS_API_KEY` | your personal API key, <https://www.nexusmods.com/settings/api-keys> |
| Variable | `NEXUSMODS_MOD_ID` | the mod's **API id**: a long number, not the short number in the mod page's address |
| Variable | `NEXUSMODS_FILE_STANDALONE` | the Standalone file's id (mod page → Files → the file's "Advanced" details) |
| Variable | `NEXUSMODS_FILE_MCM` | the MCM file's id |
| Variable | `NEXUSMODS_FILE_INSTALLER` | the Installer file's id (leave unset to skip it) |

To upload a release that's already out (for example right after setting this up): **Actions →
nexus → Run workflow**, with its tag. Pre-releases are never uploaded.

## 3. Virus scans

Nexus scans every upload and shows the result on the page ("Safe to use"). CursorBeacon is
built to give scanners nothing to object to:

- Both native DLLs carry full Windows version information (product, description, author,
  version, licence); the C# DLLs get the same from `mcm/Directory.Build.props`. Anonymous
  unsigned DLLs are a classic heuristic trigger.
- Nothing is packed, obfuscated or encrypted; the source is in the zips and on GitHub.
- The Nexus (Vortex) zips contain only the mod: no updater (nothing that downloads files or
  replaces DLLs), no installer scripts (`.bat`, `.ps1`, `.sh`, `.desktop`), and no network code
  at all.
- The standalone edition is a `version.dll` proxy, the same well-known technique as ReShade and
  many other mods; it forwards every real `version.dll` call to the system copy.

If a file is ever flagged anyway: check the zip on <https://www.virustotal.com> (it lists
which engines object), report the false positive to those vendors (each has a form), and ask
Nexus support to re-scan. Mention that the source is public and the build is reproducible
(`make dist`).

## 4. Page description (BBCode)

Paste into the description field. It describes both editions and links only to pages that
don't change between versions.

```
[center][size=6][b]CursorBeacon[/b][/size]
[size=4]Never lose your cursor in Dawn of War IV again.[/size][/center]

Dawn of War IV has no setting for cursor size or colour, and its themed cursors are easy to lose in a busy battle. [b]CursorBeacon recolours the game's own cursors[/b] so they stand out. Every cursor keeps its shape and still changes on hover (attack, move and so on). You can also make them bigger or give them an outline.

[size=5][b]Features[/b][/size]
[list]
[*]Recolour every in-game cursor to any colour ([b]#RRGGBB[/b] or a colour name)
[*]Optional size (up to 4×) and outline (1 to 4 px, any colour)
[*]Works on Windows, and on Linux / Steam Deck through Proton
[*]Never reads or changes game memory or game files: it only changes which pointer image is shown
[/list]

[size=5][b]Two editions - pick one[/b][/size]
[b]Standalone[/b] - needs nothing else.
[list]
[*]Settings in [b]CursorBeacon.ini[/b]; restart the game after a change
[*]Build your settings in the [url=https://barthol0.github.io/cursor-beacon-dow4/#preview]web editor[/url], which previews the cursor on real game scenes
[/list]
[b]MCM edition[/b] - needs the [b]Dawn of War IV BepInEx IL2CPP pack[/b] and [url=https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32]DoW4 MCM[/url].
[list]
[*]Everything in game under [b]MODS → CursorBeacon[/b], applied right away
[*]Colour editor: 20 presets, colour swatches and Hue / Saturation / Brightness sliders
[*]A preview panel while you edit: your cursor on a dark and a light background, with colour swatches
[*][b]Open web editor[/b] opens the web editor with your in-game settings
[/list]

[size=5][b]Install[/b][/size]
[b]Vortex:[/b] download the Standalone or the MCM edition file with Vortex, enable it and deploy. (Standalone: Vortex may say the archive isn't a BepInEx mod - that's expected.)
[b]Manual:[/b] Standalone - extract into the folder with DawnOfWar4.exe. MCM edition - extract into that folder's BepInEx folder.
[b]Linux / Steam Deck / macOS:[/b] use the [b]Installer[/b] file: unzip and run the installer for your system. It finds the game and sets up Proton/Wine for you. Step-by-step guide: [url=https://barthol0.github.io/cursor-beacon-dow4/#install]install guide[/url].

[size=5][b]Settings[/b][/size]
[b]Standalone:[/b] edit CursorBeacon\CursorBeacon.ini in the game folder (every setting is explained in it), or download a ready-made one from the [url=https://barthol0.github.io/cursor-beacon-dow4/#preview]web editor[/url].
[b]MCM edition:[/b] MODS → CursorBeacon in the main menu.

[size=5][b]Help[/b][/size]
Logs - Standalone: CursorBeacon\CursorBeacon.log in the game folder. MCM edition: BepInEx\LogOutput.log and BepInEx\plugins\CursorBeacon\CursorBeacon.log.
Bugs and questions: the Bugs tab here, or [url=https://github.com/barthol0/cursor-beacon-dow4/issues]GitHub issues[/url] (please attach the log).

[size=5][b]Links[/b][/size]
[list]
[*][url=https://barthol0.github.io/cursor-beacon-dow4/]Website and web editor[/url]
[*][url=https://github.com/barthol0/cursor-beacon-dow4]Source code (MIT)[/url]
[*][url=https://github.com/barthol0/cursor-beacon-dow4/blob/master/CHANGELOG.md]Changelog[/url]
[/list]

[size=5][b]Credits[/b][/size]
Made by [b]barthol0[/b] - [url=https://bartholo.io]bartholo.io[/url]
In-game settings through [url=https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32]DoW4 MCM[/url] by CowboyJohnn.
The GitHub copies' auto-updater follows the design of [url=https://github.com/Uriel1339/dow4painter-ingame]DoW4Painter.com Integration[/url] by Uriel1339.

[size=2]Unofficial, fan-made mod. Not affiliated with, endorsed, sponsored or approved by Games Workshop Limited, King Art Games or any publisher of Dawn of War IV. Warhammer, Warhammer 40,000, Dawn of War and associated names are trademarks of Games Workshop Limited, used here only to describe what the mod is for. The mod contains no game files or assets.[/size]
```
