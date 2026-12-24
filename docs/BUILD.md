# Building CursorBeacon

## Repository layout

| Path | What it is |
| --- | --- |
| `src/cursorbeacon.c` | The DLL source, built twice: with `-DCB_STANDALONE` as `version.dll`, and without it as `CursorBeacon.native.dll` for the MCM edition |
| `src/version.def` | The standalone export list: the 17 `version.dll` functions, each pointing to a `proxy_*` stub, plus `CB_Set`/`CB_Apply`/`CB_Version` |
| `mcm/` | The MCM edition's BepInEx 6 IL2CPP plugin (`Plugin.cs`, C#, net6.0) |
| `package-mcm/README.md` | The MCM edition's readme, shipped in the MCM zip and in the main zip's `files/mcm/` |
| `scripts/dotnet-docker.sh` | Runs `dotnet` from the official SDK container, for building the plugin without installing .NET |
| `scripts/release.sh` | Prepares a release: bumps the version, dates the changelog, builds, commits and tags. See [RELEASE.md](RELEASE.md) |
| `CHANGELOG.md` | Player-facing changes per version; each version's section becomes its GitHub Release notes |
| `src/BUILD.md` | Short build commands, shipped in the zips' `source/` folders |
| `package/` | Copied into the zip as-is: installers, launchers, `CursorBeacon.ini`, `README.md` |
| `Makefile` | Builds the DLLs and the plugin and assembles both release zips |
| `site/index.html` | The online preview/editor, a single static page deployed to GitHub Pages |
| `site/img/` | Screenshots: full size (`name.webp`, opened from the gallery), `name-1280.webp` and `name-640.webp` (gallery, README and hero background, picked by screen size), `scene-*.webp` (800×450 crops used by the preview), `combos.webp` (cursor colour combinations, drawn with the editor's own recolour code), `hero.webp` (the README's main image) and `og.jpg` (1200×630 link preview) |
| `LICENSE` | MIT license, shipped in the zip as `LICENSE.txt` |
| `.github/workflows/build.yml` | The CI pipeline, see [RELEASE.md](RELEASE.md) |
| `.gitattributes` | Keeps Windows files (`.bat`, `.ps1`, `.ini` and the shipped Markdown docs) at CRLF and shell scripts at LF |
| `.gitignore` | Keeps `build/`, `dist/`, `*.dll`, `*.zip` and `*.log` out of git |

Built files are never committed. The DLL is always rebuilt from source.

### Why there are several readmes

- `README.md` (top level) is the project page on GitHub.
- `package/README.md` ships inside the main zip, and `package-mcm/README.md` with the MCM
  edition. Most players get the mod from a mod site and never see GitHub, so the zips carry
  their own short guides. They're Markdown kept readable as plain text, with CRLF line endings
  so they open properly in Notepad, which is what most players will open them with. When you
  change install steps or settings, update all three.

## The two editions

Both editions run the same C code. They differ only in how it's loaded and where its settings
come from:

- **Standalone** (`-DCB_STANDALONE`): Windows/Wine loads `version.dll` from the game folder at
  start-up. `DllMain` reads `CursorBeacon/CursorBeacon.ini` and starts the worker.
- **MCM**: BepInEx loads `CursorBeacon.MCM.dll`, which declares the settings with
  `Config.Bind` (DoW4 MCM finds them on its own; ranges become sliders, the `Mode` enum a
  dropdown). It loads `CursorBeacon.native.dll` from its own folder and sends every value as
  `CB_Set(L"Key", L"value")` followed by `CB_Apply()`, at start-up and again on each
  `SettingChanged`. The native code starts disabled and waits for that first `CB_Apply`.

`CB_Apply` drops every cached recoloured cursor, so the next cursor the game sets is rebuilt
with the new settings. That's what makes MCM changes apply live. The keys are the ini keys, and
`set_value()` parses them for both editions. If the standalone `version.dll` is already loaded,
the plugin calls its `CB_Set`/`CB_Apply` instead of loading a second copy.

Loading the native code late (after the game window exists) is fine: the worker re-scans
modules for `SetCursor` imports and finds the window by polling either way.

## What ends up in the zip

The main zip carries both editions, and its installers ask which one to install:

```
CursorBeacon/
  Install|Uninstall - Windows.bat                -> files/install.ps1
  Install|Uninstall - Linux & Steam Deck.desktop -> files/launch.sh -> files/install.sh
  Install|Uninstall - macOS.command              -> files/launch.sh -> files/install.sh
  CursorBeacon.ini   README.md   LICENSE.txt
  files/   version.dll  install.ps1  install.sh  launch.sh
    mcm/   CursorBeacon.MCM.dll  CursorBeacon.native.dll  README.md  LICENSE.txt
  source/  cursorbeacon.c  version.def  BUILD.md  Plugin.cs  CursorBeacon.MCM.csproj  nuget.config
```

The MCM zip extracts into the game folder (or deploys with Vortex):

```
BepInEx/plugins/CursorBeacon/
  CursorBeacon.MCM.dll   CursorBeacon.native.dll   README.md   LICENSE.txt
  Install|Uninstall - Linux & Steam Deck.desktop -> files/launch.sh -> files/install.sh
  Install|Uninstall - macOS.command              -> files/launch.sh -> files/install.sh
  files/   install.sh  launch.sh
  source/  cursorbeacon.c  BUILD.md  Plugin.cs  CursorBeacon.MCM.csproj  nuget.config
```

The Linux/macOS launchers and `install.sh` are the same files as in the standalone zip (Vortex
doesn't run on Linux, so those players need an installer too). They sit inside the plugin
folder so that extracting or deploying the zip into the game folder adds nothing to the game's
root folder.

In the main zip, everything comes straight from `package/` except:

- `files/version.dll` and `files/mcm/*.dll`, which are built;
- `files/mcm/README.md`, copied from `package-mcm/`;
- `source/`, copied from `src/` and `mcm/`;
- the `LICENSE.txt` files, which are `LICENSE` converted to CRLF line endings.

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

The MCM plugin also needs the .NET SDK 8 or newer (Arch: `dotnet-sdk`, Debian/Ubuntu:
`dotnet-sdk-8.0`). It targets net6.0, the runtime BepInEx 6 IL2CPP ships with, and references
`BepInEx.Unity.IL2CPP 6.0.0-be.793` from the BepInEx NuGet feed at compile time only. Without
the SDK, pass `DOTNET=scripts/dotnet-docker.sh` to make to build in Docker instead.

**C runtime:** Arch's MinGW links against UCRT (the DLL imports `api-ms-win-crt-*`), while
Debian/Ubuntu's MinGW, which CI uses, links against `msvcrt.dll`. Both work for DoW4: UCRT is
built into Windows 10 and later, and Proton/Wine include it. The DLL otherwise only uses
KERNEL32, USER32 and GDI32.

## Dev loop

1. Edit `src/cursorbeacon.c` or a file in `package/`.
2. Build:

   ```bash
   make        # build/version.dll + build/CursorBeacon.native.dll
   make mcm    # build/mcm/CursorBeacon.MCM.dll
   make dist   # dist/CursorBeacon-DoW4-v<version>.zip + dist/CursorBeacon-DoW4-MCM-v<version>.zip
   make dist-main / make dist-mcm   # one zip
   make clean  # delete build/ and dist/
   ```

   Both zips include the MCM plugin, so `make dist` needs .NET (or `DOTNET=scripts/dotnet-docker.sh`).
   `make dist-main` builds the DLLs if needed, copies `package/` into `build/stage/CursorBeacon/`,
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

The version is set in three places, all changed by `scripts/release.sh`:

- the log line in `src/cursorbeacon.c`, which is where the Makefile reads it:

  ```c
  tlog("CursorBeacon 1.0.0 loaded");
  ```

- the `CB_VERSION` fallback in `src/cursorbeacon.c`, used only when building without the
  Makefile (which passes `-DCB_VERSION`);
- the `Version` const in `mcm/Plugin.cs` (BepInEx needs a compile-time constant). `make mcm`
  stops if it differs from the C source.

`make version` prints it, and it names the zips. The build stops if the log line doesn't hold a
valid `X.Y.Z` version. Release tags are the same version with a `v` in front (`v1.0.0`), and
CI refuses a tag that doesn't match the source. See [RELEASE.md](RELEASE.md).

## Installers

- **Detecting our DLL:** both installers treat a `version.dll` that contains the string
  `CursorBeacon` as ours, and refuse to overwrite any other `version.dll`. Reinstalling keeps
  an existing `CursorBeacon.ini`.
- **Linux/macOS:** `install.sh` adds `"version"="native,builtin"` under
  `[Software\\Wine\\DllOverrides]` in the game's prefix `user.reg`, after backing it up.
  `--uninstall` removes only that value.
- **Choosing the edition:** both installers ask "1) Standalone 2) MCM" when the package holds
  both (main zip: `files/version.dll` + `files/mcm/`), defaulting to MCM when BepInEx is in the
  game folder. `--standalone`/`--mcm` (`install.sh`) and `-Edition standalone|mcm`
  (`install.ps1`) skip the question; `install.sh` with no terminal takes the default. The MCM
  zip's `install.sh` has only `CursorBeacon.MCM.dll` next to `files/`, so it installs MCM without
  asking. Installing one edition removes the other (keeping `CursorBeacon.ini`), so they never
  run together; `--uninstall`/`-Uninstall` removes whichever is there.
- **MCM edition:** the installer refuses to install unless BepInEx
  is in the game folder (`winhttp.dll` + `BepInEx/core`), copies its own folder to
  `BepInEx/plugins/CursorBeacon/` (skipped when it's already running from there), and adds
  `"winhttp"="native,builtin"` instead of `version`, because that's what BepInEx's loader needs
  under Proton/Wine. `--uninstall` deletes the plugin folder but leaves the `winhttp` override,
  since BepInEx and its other plugins depend on it.
- **Compatibility:** `install.sh` must stay bash 3.2 compatible, because that's macOS's
  default bash.
