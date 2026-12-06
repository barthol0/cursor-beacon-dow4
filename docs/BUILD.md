# Building CursorBeacon

## Repository layout

| Path | What it is |
| --- | --- |
| `src/cursorbeacon.c` | The DLL source |
| `src/version.def` | The export list: the 17 `version.dll` functions, each pointing to a `proxy_*` stub |
| `src/BUILD.txt` | One-line build command, shipped in the zip's `source/` folder |
| `package/` | Copied into the zip as-is: installers, launchers, `CursorBeacon.ini`, `README.txt` |
| `Makefile` | Builds the DLL and assembles the release zip |
| `site/index.html` | The online preview/editor, a single static page deployed to GitHub Pages |
| `site/img/` | Screenshots: full size (`name.webp`, opened from the gallery), `name-1280.webp` and `name-640.webp` (gallery, README and hero background, picked by screen size), `scene-*.webp` (800×450 crops used by the preview), `combos.webp` (cursor colour combinations, drawn with the editor's own recolour code), `hero.webp` (the README's main image) and `og.jpg` (1200×630 link preview) |
| `LICENSE` | MIT license, shipped in the zip as `LICENSE.txt` |
| `.github/workflows/build.yml` | The CI pipeline, see [RELEASE.md](RELEASE.md) |
| `.gitattributes` | Keeps Windows files (`.bat`, `.ps1`, `.ini`, `README.txt`) at CRLF and shell scripts at LF |
| `.gitignore` | Keeps `build/`, `dist/`, `*.dll`, `*.zip` and `*.log` out of git |

Built files are never committed. The DLL is always rebuilt from source.

### Why there are two readmes

- `README.md` is the project page on GitHub.
- `package/README.txt` ships inside the zip. Most players get the mod from a mod site and
  never see GitHub, so the zip carries its own short guide. It's plain text with CRLF line
  endings so it opens properly in Notepad. When you change install steps or settings, update
  both.

## What ends up in the zip

```
CursorBeacon/
  Install|Uninstall - Windows.bat                -> files/install.ps1
  Install|Uninstall - Linux & Steam Deck.desktop -> files/launch.sh -> files/install.sh
  Install|Uninstall - macOS.command              -> files/launch.sh -> files/install.sh
  CursorBeacon.ini   README.txt   LICENSE.txt
  files/   version.dll  install.ps1  install.sh  launch.sh
  source/  cursorbeacon.c  version.def  BUILD.txt
```

Everything comes straight from `package/`. The exceptions are `files/version.dll`, which is
built, `source/`, which is copied from `src/`, and `LICENSE.txt`, which is `LICENSE` converted
to CRLF line endings.

## Toolchain

You need MinGW-w64 and `zip`:

```bash
# Arch / EndeavourOS
sudo pacman -S mingw-w64-gcc zip
```

```bash
# Debian / Ubuntu
sudo apt install gcc-mingw-w64-x86-64 zip
```

**C runtime:** Arch's MinGW links against UCRT (the DLL imports `api-ms-win-crt-*`), while
Debian/Ubuntu's MinGW, which CI uses, links against `msvcrt.dll`. Both work for DoW4: UCRT is
built into Windows 10 and later, and Proton/Wine include it. The DLL otherwise only uses
KERNEL32, USER32 and GDI32.

## Dev loop

1. Edit `src/cursorbeacon.c` or a file in `package/`.
2. Build:

   ```bash
   make        # build/version.dll
   make dist   # dist/CursorBeacon-DoW4-v<version>.zip
   make clean  # delete build/ and dist/
   ```

   `make dist` builds the DLL if needed, copies `package/` into `build/stage/CursorBeacon/`,
   adds `files/version.dll` and `source/`, then zips it.
3. Test in the game, using either method:
   - Unzip `dist/…zip` and run the installer, the same way players will.
   - Or, quicker while iterating, copy `build/version.dll` to `<game>/DawnOfWar4/`. That only
     works once the installer has run there at least once, since on Linux/macOS it's the
     installer that sets up the Wine DLL override.
4. Start the game and read `<game>/DawnOfWar4/CursorBeacon/CursorBeacon.log`. A working run:

   ```
   CursorBeacon 1.0.0 loaded
   Redirected SetCursor in UnityPlayer.dll
   Hooked game window (class UnityWndClass)
   Intercepting the game's SetCursor calls
   Recoloured a game cursor (WxH -> WxH)
   ```

### Checking a build without the game

```bash
# 17 exports, each a jmp through the forwarding table
x86_64-w64-mingw32-objdump -p build/version.dll | sed -n '/Ordinal\/Name Pointer/,/^$/p'
```

```bash
# imported DLLs
x86_64-w64-mingw32-objdump -p build/version.dll | grep 'DLL Name'
```

```bash
# installer syntax
bash -n package/files/install.sh package/files/launch.sh
```

## Online preview

`site/index.html` is a self-contained page with no build step and no dependencies. It ports
`tint()`, `resize()` and `outline()` from `src/cursorbeacon.c` to JavaScript with the same
integer maths, so its output is pixel-identical to the DLL's. The default cursor is a vector
redraw of the in-game cursor, not the game's own image. Visitors can load their own cursor PNG
or a screenshot as the background.

The game scenes are 800×450 crops of the screenshots (`site/img/scene-*.webp`), drawn at 1:1
pixels so the cursor's size compared with the game is realistic. Each crop is chosen so the
cursor captured in the screenshot stays out of view, and 800×450 covers the widest preview.

**Loading:** the page loads as little as possible up front. The scene crop loads when the editor
gets near the screen, the gallery images when the Screenshots section does, and the GitHub
release lookup when the Apply or Install section does (and it's cached for an hour). Phones get
640 px images.

If you change those C functions, the colour names or the setting limits, update the page to
match.

**The ini file:** the editor builds the full `CursorBeacon.ini` from the real
`package/CursorBeacon.ini`, keeping its comments and changing only the values. The pages
workflow copies that file into the site at deploy time, so it's never duplicated in the repo.
If you add or rename a setting, add it to `iniValues()` and the Advanced section in the page.

**Platform commands:** the "Apply your settings" and install commands (`FIND`, `applyCmd`,
`OPEN`, `LOG`, `installCmd` in the page) are also shown in the README's "Finding and editing the
file" section. Keep the two in step. The one-line installers use the latest release's zip,
looked up from the GitHub API when the page loads.

To try it locally (the first command gives the page its ini template):

```bash
cp package/CursorBeacon.ini site/
```

```bash
python3 -m http.server -d site 8000   # then open http://localhost:8000
```

It's deployed by `.github/workflows/pages.yml`, only on pushes to `master` that change `site/`.
See [RELEASE.md](RELEASE.md#github-pages).

## Versioning

Versions follow [semantic versioning](https://semver.org): `MAJOR.MINOR.PATCH`.

- **PATCH** (1.0.0 → 1.0.1): bug fixes only, nothing changes for users' settings.
- **MINOR** (1.0.1 → 1.1.0): new features or settings, old ini files still work.
- **MAJOR** (1.1.0 → 2.0.0): breaking changes, e.g. a setting renamed or removed.

The version is set in one place, the log line in `src/cursorbeacon.c`:

```c
tlog("CursorBeacon 1.0.0 loaded");
```

The Makefile reads it from there (`make version` prints it) and uses it for the zip name. The
build stops if the line doesn't hold a valid `X.Y.Z` version. Release tags are the same
version with a `v` in front (`v1.0.0`), and CI refuses a tag that doesn't match the source.
See [RELEASE.md](RELEASE.md).

## Installers

- **Detecting our DLL:** both installers treat a `version.dll` that contains the string
  `CursorBeacon` as ours, and refuse to overwrite any other `version.dll`. Reinstalling keeps
  an existing `CursorBeacon.ini`.
- **Linux/macOS:** `install.sh` adds `"version"="native,builtin"` under
  `[Software\\Wine\\DllOverrides]` in the game's prefix `user.reg`, after backing it up.
  `--uninstall` removes only that value.
- **Compatibility:** `install.sh` must stay bash 3.2 compatible, because that's macOS's
  default bash.
