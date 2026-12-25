# Changelog

All notable changes to CursorBeacon. Versions follow [semantic versioning](https://semver.org).
The release pipeline copies the section for each version into its GitHub Release, so write
entries for players: what they get and what they need to do.

## [Unreleased]

## [1.3.0] - 2026-12-25

### Changed

- **Scale** goes up to 8× (was 4×), in both editions and the web editor. The finished cursor stays
  within 256 px, outline included.
- **Outline** goes up to 8 px (was 4), in both editions and the web editor. Handy with a large
  Scale, because the outline doesn't grow with the cursor.
- **Tidier in-game menu** (MCM edition): the 20 preset buttons are now one Preset list, the settings
  you change most come first with clearer names, and Size moves in steps of 0.1 with stops to click
  from 1x to 8x. Your settings are kept.
- The web editor has a preset dropdown, example colours for the outline too, and starts on
  Cyan + magenta.

## [1.2.1] - 2026-12-24

### Added

- **Vortex packages** for both editions, following the Dawn of War IV Vortex extension's rules:
  `CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip` (deploys next to `DawnOfWar4.exe`) and
  `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` (deploys into `BepInEx\plugins`). They hold only
  the mod: no self-updater (Vortex updates them) and no installer scripts.
- Both native DLLs carry Windows version information (product, description, author, version).

### Changed

- MCM edition: the updater logs when it skips a check and when the next one is due.
- MCM edition: the Updates settings only show when the updater is installed.

## [1.2.0] - 2026-12-24

### Added

- **MCM edition**: a BepInEx plugin that puts every setting in the in-game
  [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) menu
  (**MODS → CursorBeacon**). Changes apply right away, with no restart. Needs the Dawn of
  War IV BepInEx IL2CPP pack (6.0.0-be.793) and DoW4 MCM.
- The installers choose the edition: standalone straight away without BepInEx, or one
  keypress (1 or 2, MCM after 10 seconds) when BepInEx is installed. Run the installer again to
  switch: installing one edition removes the other and keeps your `CursorBeacon.ini`.
- **In-game colour editor** in MCM, like the web editor: 20 preset buttons, colour swatches, and Hue / Saturation / Brightness
  sliders with stops at the named colours, all kept in step with the `#RRGGBB` field. The
  cursor updates as you change them. Settings have readable names in MCM.
- **Preview panel** while you edit in MCM: your cursor recoloured on a dark and a light
  background, with swatches and `#RRGGBB` values for the colour and the outline. Shows for a few
  seconds after each change (or Always / Off), and with the Show preview button. Hide preview
  hides it until your next change.
- **16 more presets**, the same in the web editor and in MCM (20 in all): Yellow + black edge,
  Cyan + yellow edge, Magenta + white edge, Red + white edge, Orange + black edge, Pink + black
  edge, Lime with no outline, Huge cyan, Blue + white edge, Blue + gold edge, Red + gold edge,
  Yellow + magenta edge, White + red edge, Dark + white edge, Big lime + black edge and Huge
  yellow.
- **Open web editor** button in MCM: opens the web editor with your in-game settings filled in.
  The web editor now reads settings from its link (`?color=…&strength=…&scale=…&outline=…&ocolor=…`).
- `CursorBeacon-DoW4-MCM-vX.Y.Z.zip`: the MCM edition on its own, laid out for Vortex.
- Linux, Steam Deck and macOS installers for the MCM edition. They set the `winhttp` DLL
  override BepInEx needs under Proton/Wine, so no launch options are needed.
- **Automatic updates for the MCM edition**: when the game starts, it checks GitHub for a new
  release (at most every 6 hours) and installs it before the mod loads. It only installs a zip
  whose SHA-256 matches the release, only touches CursorBeacon's own folders, and gives up
  after 3 seconds when offline. Turn it off with **MODS → CursorBeacon → Updates →
  Auto-update**. The design comes from
  [DoW4Painter.com Integration](https://github.com/Uriel1339/dow4painter-ingame) by Uriel1339.
  The standalone edition doesn't use the network.

### Changed

- Website: a "Two editions" section, the MCM edition in the install steps, commands and
  troubleshooting, 20 presets in the editor, settings from the link, and a new footer with the
  author (barthol0, [bartholo.io](https://bartholo.io)) and credits.

- Installing is quicker: the installers find the game through Steam's own records instead of
  searching every game folder, and the window closes by itself after a successful install.
- `Enabled=0` now passes the game's own cursor straight through.
- The readmes in the zips are now Markdown (`README.md`).

## [1.0.0] - 2026-12-06

First release: recolours every in-game cursor, with optional scale and outline, and one-click
installers for Windows, Linux, Steam Deck and macOS.

[Unreleased]: https://github.com/barthol0/cursor-beacon-dow4/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/barthol0/cursor-beacon-dow4/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/barthol0/cursor-beacon-dow4/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/barthol0/cursor-beacon-dow4/compare/v1.0.0...v1.2.0
[1.0.0]: https://github.com/barthol0/cursor-beacon-dow4/releases/tag/v1.0.0
