# CursorBeacon for Dawn of War IV: MCM edition

Recolours the game's mouse cursors so they're easy to see. Every cursor keeps its shape and
still changes on hover (attack, move, etc.); only the colour changes. Optionally make them
bigger or add an outline.

This edition puts the settings in
[DoW4 MCM (Mod Configuration Menu)](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/32):
open **MODS** from the game's main menu, pick **CursorBeacon**, and change the colour, strength,
size and outline while you watch. Changes apply right away, with no restart.

Don't use BepInEx? Get `CursorBeacon-DoW4-vX.Y.Z.zip` instead. It has both editions, and its
installer lets you choose, including the standalone one that needs nothing else.

## Requirements

- Dawn of War IV BepInEx IL2CPP pack (BepInEx 6.0.0-be.793)
- DoW4 MCM: optional but recommended. Without it, edit
  `BepInEx/config/com.barthol0.cursorbeacon.cfg` instead.

## Install

**Windows, Vortex:** use `CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip` (laid out for Vortex, updated
through Vortex) instead of this zip. This zip is for installing by hand and updates itself.

**Windows, manual:** close the game and extract this zip into the game folder (the one with
`DawnOfWar4.exe`), so you end up with:

```
BepInEx\plugins\CursorBeacon\CursorBeacon.MCM.dll
BepInEx\plugins\CursorBeacon\CursorBeacon.native.dll
BepInEx\patchers\CursorBeacon\CursorBeacon.Updater.dll
```

**Linux / Steam Deck / macOS (CrossOver, Whisky):** extract this zip anywhere, open
`BepInEx/plugins/CursorBeacon` and double-click `Install - Linux & Steam Deck.desktop` or
`Install - macOS.command` (first time on macOS: right-click → Open). Or run in a terminal:

```
bash BepInEx/plugins/CursorBeacon/files/install.sh
```

It finds the game in your Steam libraries, copies the plugin in and tells Proton/Wine to load
BepInEx (the `winhttp` override), so no launch options are needed. If it can't find the game,
pass the folder: `install.sh "/path/to/Dawn of War IV"`.

If the standalone CursorBeacon (`version.dll`) is installed too, this edition uses it with the
MCM settings, but you can uninstall the standalone one.

## Settings (MODS → CursorBeacon)

**Buttons** at the top: **Show preview**, **Hide preview** (until your next change),
**Open web editor (with these settings)**, and the web editor's 20 presets: Mod default, Cyan + magenta, Big green, White + black edge, Yellow + black edge, Cyan + yellow edge, Magenta + white edge, Red + white edge, Orange + black edge, Pink + black edge, Lime with no outline, Huge cyan, Blue + white edge, Blue + gold edge, Red + gold edge, Yellow + magenta edge, White + red edge, Dark + white edge, Big lime + black edge, Huge yellow.

| Group | Settings |
| --- | --- |
| Cursor | Enabled, Colour (`#RRGGBB` or a name), Colour swatch, Strength 0–100, Size 0.5–4.0, Preview panel |
| Colour mixer | Hue (with stops at Red, Yellow, Green, Cyan, Blue, Magenta), Saturation, Brightness |
| Outline | Outline width 0–8 px, Outline colour, Outline swatch |
| Advanced | Mode (Tint / System / File), Cursor file, Cursor file size, Always show pointer |
| Updates | Auto-update, Check every (hours) |

The **colour editor** works like the web editor's colour picker: pick a swatch, drag the Hue,
Saturation and Brightness sliders, or type or paste a `#RRGGBB` colour. All three stay in step,
and the cursor changes as you go. Every setting except Updates applies right away.

MCM can't draw colours, so a **preview panel** appears in the top-right corner of the game
while you edit: your cursor recoloured on a dark and a light background, plus swatches for the
colour and the outline. **Preview panel** sets when (WhileEditing, Always or Off).

**Open web editor** opens <https://barthol0.github.io/cursor-beacon-dow4/> with your settings
filled in, for more colours and a preview on game scenes.

Try colours on real game scenes in the online editor:
<https://barthol0.github.io/cursor-beacon-dow4/#preview>

## Automatic updates

This edition keeps itself up to date. When the game starts, a small updater in
`BepInEx/patchers/CursorBeacon` checks the latest
[GitHub release](https://github.com/barthol0/cursor-beacon-dow4/releases/latest), at most once
every 6 hours, and installs a newer version before the mod loads.

- **Turn it off:** MODS → CursorBeacon → Updates → Auto-update, or `AutoUpdate = false` under
  `[Updates]` in `BepInEx/config/com.barthol0.cursorbeacon.cfg`. `CheckHours` sets how often
  it checks.
- It only contacts GitHub, and only changes `BepInEx/plugins/CursorBeacon` and
  `BepInEx/patchers/CursorBeacon`, never your settings or other mods.
- It installs a release only if the file's SHA-256 matches the one published with it.
- Offline? It gives up after 3 seconds and the installed version runs as usual.

The updater's design comes from
[DoW4Painter.com Integration](https://github.com/Uriel1339/dow4painter-ingame) by Uriel1339.

## Troubleshooting

- `BepInEx/LogOutput.log` shows whether the plugin loaded, and what the updater did.
- `BepInEx/plugins/CursorBeacon/CursorBeacon.log` shows what the cursor code did.

Attach both when you report a bug: <https://github.com/barthol0/cursor-beacon-dow4/issues>

## Uninstall

Disable the mod in Vortex, or delete `BepInEx\plugins\CursorBeacon` and
`BepInEx\patchers\CursorBeacon`. On Linux, Steam Deck and
macOS, use the Uninstall launcher in that folder. It keeps the `winhttp` override, which
BepInEx needs for your other mods.

## Author

Made by [barthol0](https://github.com/barthol0) · [bartholo.io](https://bartholo.io)

---

Never reads or writes game memory or game files: it only changes which pointer image Windows
shows over the game window. Its only network use is the update check above. MIT licensed.
