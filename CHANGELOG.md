# Changelog

All notable changes to CursorBeacon. Versions follow [semantic versioning](https://semver.org).
The release pipeline copies the section for each version into its GitHub Release, so write
entries for players: what they get and what they need to do.

## [Unreleased]

### Added

- **MCM edition**: a BepInEx plugin that puts every setting in the in-game
  [DoW4 MCM](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32) menu
  (**MODS → CursorBeacon**). Changes apply right away, with no restart. Needs the Dawn of
  War IV BepInEx IL2CPP pack (6.0.0-be.793) and DoW4 MCM.
- The installers ask which edition to install, standalone or MCM, and suggest MCM when they
  find BepInEx. Run the installer again to switch: installing one edition removes the other
  and keeps your `CursorBeacon.ini`.
- `CursorBeacon-DoW4-MCM-vX.Y.Z.zip`: the MCM edition on its own, laid out for Vortex.
- Linux, Steam Deck and macOS installers for the MCM edition. They set the `winhttp` DLL
  override BepInEx needs under Proton/Wine, so no launch options are needed.

### Changed

- `Enabled=0` now passes the game's own cursor straight through.
- The readmes in the zips are now Markdown (`README.md`).

## [1.0.0] - 2026-12-06

First release: recolours every in-game cursor, with optional scale and outline, and one-click
installers for Windows, Linux, Steam Deck and macOS.

[Unreleased]: https://github.com/barthol0/cursor-beacon-dow4/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/barthol0/cursor-beacon-dow4/releases/tag/v1.0.0
