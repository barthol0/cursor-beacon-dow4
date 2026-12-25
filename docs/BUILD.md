# Building CursorBeacon

## Repository layout

| Path | What it is |
| --- | --- |
| `src/cursorbeacon.c` | The DLL source, built twice: with `-DCB_STANDALONE` as `version.dll`, and without it as `CursorBeacon.native.dll` for the MCM edition |
| `src/version.def` | The standalone export list: the 17 `version.dll` functions, each pointing to a `proxy_*` stub, plus `CB_Set`/`CB_Apply`/`CB_Version` |
| `mcm/` | The MCM edition's BepInEx 6 IL2CPP plugin (`Plugin.cs`, C#, net6.0), its colour editor (`ColourEditor.cs`: hex, swatch and H/S/B sliders kept in step), its presets (`Presets.cs`) and optional DoW4 MCM extras (`McmIntegration.cs`), the settings it shares with the updater (`UpdateSettings.cs`), and `Directory.Build.props`: the build settings, author details and version (read from `src/cursorbeacon.c`) shared by both C# projects |
| `mcm/updater/` | The MCM edition's auto-updater, a BepInEx preloader patcher: `UpdateCheck.cs` (the check, plain .NET) and `Updater.cs` (the BepInEx entry point). See [The auto-updater](#the-auto-updater) |
| `package-mcm/README.md` | The MCM edition's readme, shipped in the MCM zip and in the main zip's `files/mcm/BepInEx/plugins/CursorBeacon/` |
| `package-vortex/README.md` | The readme in both Vortex / Nexus Mods zips |
| `src/cursorbeacon.rc` | Windows version information for both native DLLs (product, description, author, version), filled in by the Makefile |
| `scripts/dotnet-docker.sh` | Runs `dotnet` from the official SDK container, for building the plugin without installing .NET |
| `scripts/release.sh` | Prepares a release: bumps the version, dates the changelog, builds, commits and tags. See [RELEASE.md](RELEASE.md) |
| `docs/DETAILS.md` | The longer explanations for players: installer choices, in-game options, automatic updates, how it works |
| `CHANGELOG.md` | Player-facing changes per version; each version's section becomes its GitHub Release notes |
| `src/BUILD.md` | Short build commands, shipped in the zips' `source/` folders |
| `package/` | Copied into the zip as-is: installers, launchers, `CursorBeacon.ini`, `README.md` |
| `Makefile` | Builds the DLLs and the plugin and assembles both release zips |
| `site/index.html` | The online preview/editor, a single static page deployed to GitHub Pages |
| `site/img/` | Screenshots: full size (`name.webp`, opened from the gallery), `name-1280.webp` and `name-640.webp` (gallery and README, picked by screen size), `scene-*.webp` (800×450 crops used by the preview), `combos.webp` (cursor colour combinations, drawn with the editor's own recolour code), `hero-1280.webp` (the README's main image), `hero-battle.webp` and `hero-battle-760.webp` (the website's hero, desktop and small screens) and `og.jpg` (1200×630 link preview) |
| `LICENSE` | MIT license, shipped in the zip as `LICENSE.txt` |
| `.github/workflows/build.yml` | The CI pipeline, see [RELEASE.md](RELEASE.md) |
| `.github/workflows/nexus.yml` | Uploads each published release to Nexus Mods, once configured (setup steps are at the top of the file) |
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

## Keep the docs up to date

**Every change updates its docs in the same commit.** A change isn't finished until the text that
describes it is right. Before committing, go through the rows that apply:

| If you change | Also update |
| --- | --- |
| Anything players notice | `CHANGELOG.md`, under `[Unreleased]` |
| A setting, its default or its range | `src/cursorbeacon.c`, `mcm/Plugin.cs`, `site/index.html` (the slider, `recolour()` and `fromLink()`), `package/CursorBeacon.ini`, the settings table in `README.md`, `package/README.md`, `package-mcm/README.md` |
| Colour names or presets | `parse_colour()` in `src/cursorbeacon.c`, `mcm/ColourEditor.cs`, `mcm/Presets.cs`, `mcm/Plugin.cs`, `site/index.html`, `package/CursorBeacon.ini`, `README.md`, `docs/DETAILS.md` |
| Installing, uninstalling or troubleshooting | `README.md`, `docs/DETAILS.md`, the website, every `package*/README.md`, the Nexus Mods page |
| The in-game menu, preview panel or updater | `docs/DETAILS.md`, `package-mcm/README.md`, this file |
| Files, build steps or workflows | This file, `docs/RELEASE.md` |
| Images | The table above, and every page that shows the image |

Then search for the old value, so no copy is left behind:

```bash
git grep -n "old value"
```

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
    mcm/BepInEx/plugins/CursorBeacon/   CursorBeacon.MCM.dll  CursorBeacon.native.dll  README.md  LICENSE.txt
    mcm/BepInEx/patchers/CursorBeacon/  CursorBeacon.Updater.dll
  source/  cursorbeacon.c  version.def  BUILD.md
    mcm/   Plugin.cs  ColourEditor.cs  Presets.cs  McmIntegration.cs  UpdateSettings.cs  Directory.Build.props  CursorBeacon.MCM.csproj  nuget.config
      updater/  UpdateCheck.cs  Updater.cs  CursorBeacon.Updater.csproj
```

`files/mcm/` holds the MCM edition in the same game-folder layout as the MCM zip, so the
installers copy `BepInEx/plugins/CursorBeacon` and `BepInEx/patchers/CursorBeacon` from either.

The MCM zip (the GitHub copy, with the updater) extracts into the game folder:

```
BepInEx/plugins/CursorBeacon/
  CursorBeacon.MCM.dll   CursorBeacon.native.dll   README.md   LICENSE.txt
  Install|Uninstall - Linux & Steam Deck.desktop -> files/launch.sh -> files/install.sh
  Install|Uninstall - macOS.command              -> files/launch.sh -> files/install.sh
  files/   install.sh  launch.sh
  source/  (same as the main zip's source/)
BepInEx/patchers/CursorBeacon/
  CursorBeacon.Updater.dll
```

This zip is also what the auto-updater downloads and installs, so its layout is the contract
between a release and installed copies: everything in it must stay under those two folders.

The Linux/macOS launchers and `install.sh` are the same files as in the main zip (Vortex
doesn't run on Linux, so those players need an installer too). They sit inside the plugin
folder so that extracting or deploying the zip into the game folder adds nothing to the game's
root folder.

The two **Vortex zips** follow the Dawn of War IV Vortex extension's packaging rules and
hold only the mod, with `package-vortex/README.md`:

```
CursorBeacon-DoW4-Vortex-Standalone-vX.Y.Z.zip     CursorBeacon-DoW4-Vortex-MCM-vX.Y.Z.zip
  version.dll                                        plugins/CursorBeacon/
  CursorBeacon/  CursorBeacon.ini                      CursorBeacon.MCM.dll  CursorBeacon.native.dll
                 README.md  LICENSE.txt                README.md  LICENSE.txt
```

- Standalone: its DLL references no mod loader, so Vortex deploys it to the game folder.
- MCM: an archive with a top-level `plugins` folder keeps its layout and goes into the game's
  `BepInEx` folder.
- No updater (Vortex updates them; the plugin hides the Updates settings when the updater
  isn't installed), no installer scripts, and never a `.json` file (Vortex would take the
  archive for a ModKit pack). Fewer moving parts also means less for virus scanners to flag.

In the main zip, everything comes straight from `package/` except:

- `files/version.dll` and the DLLs under `files/mcm/`, which are built;
- `files/mcm/BepInEx/plugins/CursorBeacon/README.md`, copied from `package-mcm/`;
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

   The main and MCM zips include the MCM plugin, so `make dist` needs .NET (or `DOTNET=scripts/dotnet-docker.sh`).
   `make dist-main` builds the DLLs if needed, copies `package/` into `build/stage/CursorBeacon/`,
   adds `files/version.dll` and `source/`, then zips it.
3. Test in the game, using either method:
   - Unzip `dist/…zip` and run the installer, the same way players will.
   - Or, quicker while iterating, copy `build/version.dll` to `<game>/DawnOfWar4/`. That only
     works once the installer has run there at least once, since on Linux/macOS it's the
     installer that sets up the Wine DLL override.
4. Start the game and read `<game>/DawnOfWar4/CursorBeacon/CursorBeacon.log`. A working run:

   ```
   CursorBeacon X.Y.Z loaded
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

`site/index.html` is a self-contained page with no build step and no dependencies. Besides the
editor it describes both editions (`#editions`), the install steps and commands for each
system (including an MCM-only command), and has a footer with the author card and credits.
Keep its edition, install and troubleshooting text in step with the README. It ports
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

**Size limits:** `Scale` goes up to 8 and `Outline` up to 8 px, but `apply_look()` and the page's
`recolour()` keep the finished cursor within 256 px (`CURSOR_MAX`), outline included.

If you change those C functions, the colour names or the setting limits, update the page to
match (see [Keep the docs up to date](#keep-the-docs-up-to-date)).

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

The version is set in `src/cursorbeacon.c`, in two lines that `scripts/release.sh` changes
together:

- the log line, which everything else reads:

  ```c
  tlog("CursorBeacon 1.0.0 loaded");
  ```

  The Makefile reads it, and so do both C# projects, through `mcm/Directory.Build.props`: it sets the
  assembly version and generates a `CbVersion.Value` constant for the `BepInPlugin` and
  `PatcherPluginInfo` attributes. One source matters because the updater compares the
  installed plugin DLL's assembly version with the latest release. If they could drift, a newer
  local build could be "updated" back to an older release.
- the `CB_VERSION` fallback, used only when building the C code without the Makefile (which
  passes `-DCB_VERSION`).

`make version` prints it, and it names the zips. The build stops if the log line doesn't hold a
valid `X.Y.Z` version. Release tags are the same version with a `v` in front (`v1.0.0`), and
CI refuses a tag that doesn't match the source. See [RELEASE.md](RELEASE.md).

## The in-game colour editor

DoW4 MCM draws its controls from ordinary BepInEx config entries (bool = toggle, enum =
dropdown, ranged number = slider, string = text field), so the colour editor is made of those:

- `Color` (string): the value sent to the native code, and the one that wins on load.
- `ColorSwatch` (enum `Swatch`): the colour names `parse_colour()` knows, plus Custom.
- `Hue` / `Saturation` / `Brightness` (ranged ints, section "Colour mixer"): the colour picker.

`ColourControl` (`mcm/ColourEditor.cs`) keeps them in step through `SettingChanged`: a slider
writes the hex and picks the matching swatch (or Custom), a swatch writes the hex and moves the
sliders, a parsable hex moves both. A guard stops its own updates from echoing, and only
changes that actually differ are written, so one slider move is one hex change and one native
update. Greys keep the hue slider where it was. The outline colour has the hex and swatch only.

`McmIntegration.cs` adds MCM's optional extras through its reflection API (MCM's
`MOD-AUTHORS.md`, revisions 1.0-1.5), after BepInEx has loaded every plugin
(`IL2CPPChainloader.Instance.Finished`): display names and group order (1.1), steps of
0.1 for Size (1.2), the preview and web editor buttons (1.3), and labelled stops on the Size
slider and, at the named colours, the Hue slider (1.4). Each offer is optional: without MCM, with an older one, or
if MCM rejects a request, the entries still work as plain settings, and the log says what
wasn't accepted. `DoW4.MCM.AppliesImmediately` / `RequiresRestart` tags on the entries tell MCM
when they take effect, and `[assembly: AssemblyMetadata("Author", ...)]` gives it the author.

`Colours`, `ColourControl` and `PresetControl` don't use MCM, so they can be tested with plain `ConfigFile`
entries from `BepInEx.Core`.

**Colour previews.** MCM's labels are Unity `Text` with rich text turned off, so a setting can't
show a colour. Instead the native code draws a **preview panel** (`pv_*` in
`src/cursorbeacon.c`): a small topmost, click-through, never-activating popup in the game
window's top-right corner, on its own thread with plain GDI. It shows the last cursor the game
set, run through the same `apply_look()` as the real cursors, zoomed up to 3×, or shrunk to fit, on a dark and a
light tile, plus colour/outline swatches and the web editor's address. It isn't owned by the
game window on purpose: a cross-thread owner attaches input queues. `Preview`
(`off`/`whileediting`/`always`, sent like the other settings) decides when it shows:
`whileediting` for 6 seconds after each `CB_Apply` except the plugin's first, and
`CB_ShowPreview(ms)` (the MCM "Show preview" button) shows it regardless, and
`CB_ShowPreview(0)` ("Hide preview") hides it, even with `always`, until the next real settings
change or the next show. It's hidden whenever the game isn't the foreground window.

**Presets** live in two lists that must match: `PRESETS` in `site/index.html` and `Preset.All` in
`mcm/Presets.cs` (same names, order and values). In MCM they're one dropdown, the `Preset` entry.
`PresetControl` applies the picked preset as one native update, and shows *Custom* whenever the
settings don't match one. On load the settings win over the saved preset name.

**Menu order.** MCM groups settings by config section, so `BindSettings()` binds them in the order
players need them, and `SetUpMcm()` gives them friendlier names. Don't rename or move a section or
key to tidy the menu: that would reset the setting for everyone.

**Web editor link.** The MCM "Open web editor" button opens
`https://barthol0.github.io/cursor-beacon-dow4/?color=RRGGBB&strength=N&scale=N&outline=N&ocolor=RRGGBB#preview`
with `ShellExecute` (`winebrowser` under Proton). `site/index.html` reads those parameters at
start-up (`fromLink()`), ignoring invalid values and clamping numbers to the settings' ranges.

## The auto-updater

The MCM edition updates itself from GitHub releases. The design follows
[DoW4Painter.com Integration](https://github.com/Uriel1339/dow4painter-ingame) by
[Uriel1339](https://github.com/Uriel1339); `mcm/updater/` is CursorBeacon's own implementation.

**Where it runs:** `CursorBeacon.Updater.dll` is a BepInEx 6 preloader patcher in
`BepInEx/patchers/CursorBeacon/`. It patches nothing. It only uses the earliest point BepInEx
offers, before any plugin loads, when `CursorBeacon.MCM.dll` can still be replaced.
`Updater.cs` reads `Updates.AutoUpdate` and `Updates.CheckHours` from the plugin's own config
file (`UpdateSettings.cs` is compiled into both, so MCM shows the same entries), then runs
`UpdateCheck`.

**One check** (`UpdateCheck.cs`):

1. Delete `.old`/`.new` leftovers from the last update in our two folders.
2. Skip if the last check (`BepInEx/cache/cursorbeacon-update-check.txt`) was less than
   `CheckHours` ago. The timestamp is written before going online, so being offline doesn't
   mean a check on every start.
3. Read the installed version from `CursorBeacon.MCM.dll`'s assembly version.
4. Ask `api.github.com/repos/barthol0/cursor-beacon-dow4/releases/latest` (3-second timeout,
   `CursorBeacon-Updater/<version>` user agent). Drafts and pre-releases are ignored. Tag
   `vX.Y.Z` not newer: done.
5. Take only the asset named exactly `CursorBeacon-DoW4-MCM-vX.Y.Z.zip` whose download URL is
   exactly `https://github.com/barthol0/cursor-beacon-dow4/releases/download/vX.Y.Z/<name>`.
6. Require its SHA-256: from a `` `name`: `hash` `` line in the release notes (CI writes these
   with `make checksums`), or GitHub's own `digest` for the asset. If both exist they must
   agree. No hash: don't install.
7. Download (60-second timeout, 32 MB limit) and compare the SHA-256.
8. Read the whole zip in memory and check every entry: only files under
   `BepInEx/plugins/CursorBeacon/` or `BepInEx/patchers/CursorBeacon/`, no `..`, `.` or empty
   path parts, nothing resolving outside the game folder, and both DLLs present. Any problem:
   nothing is written.
9. Install: write every file as `name.new` first (a failure here deletes them and changes
   nothing), then for each file rename the current one to `name.old` and `name.new` to `name`.
   Windows won't overwrite a loaded DLL (the updater itself is loaded), but it will rename one.

Every failure is logged as a warning in `BepInEx/LogOutput.log` and the installed version runs.
The updater never throws out of BepInEx and never stops the game from starting.

**Testing it:** `UpdateCheck` has no BepInEx dependency, and its GitHub addresses can be
overridden (`ApiUrl`, `DownloadPrefix`), so it can be run against a local HTTP server that
serves a fake `releases/latest` answer and zips. Cover at least: a newer release installs and
the next start cleans `.old` files; same or older version, and pre-releases, change nothing;
wrong, missing or conflicting hashes, `../` paths, files outside our folders, a wrong asset
name or URL are refused with nothing written; offline and unanswered requests give up within
the timeout.

**Releasing for it:** don't rename the MCM zip or change its layout without updating
`UpdateCheck` (and thinking about installed copies, which run the old updater once). Mark test
builds as pre-releases so installed copies ignore them.

## Installers

- **Detecting our DLL:** both installers treat a `version.dll` that contains the string
  `CursorBeacon` as ours, and refuse to overwrite any other `version.dll`. Reinstalling keeps
  an existing `CursorBeacon.ini`.
- **Linux/macOS:** `install.sh` adds `"version"="native,builtin"` under
  `[Software\\Wine\\DllOverrides]` in the game's prefix `user.reg`, after backing it up.
  `--uninstall` removes only that value.
- **Finding the game, quickly:** both installers first read Steam's `appmanifest_*.acf` files
  for one named "Dawn of War IV/4" and search only its `installdir`. Only if that fails do they
  search every folder in `steamapps/common`.
- **Choosing the edition, with as few questions as possible:** when the package holds both
  (main zip: `files/version.dll` + `files/mcm/`):
  - no BepInEx in the game folder: standalone, without asking (MCM couldn't work);
  - BepInEx: one keypress, `1` or `2`, no Enter, and MCM by itself after 10 seconds
    (`read -n 1 -t 10` in `install.sh`; a `[Console]::KeyAvailable` loop in `install.ps1`,
    which falls back to `Read-Host` when input isn't a console);
  - no terminal (`install.sh`): MCM.

  `--standalone`/`--mcm` (`install.sh`) and `-Edition standalone|mcm` (`install.ps1`) skip all of
  it. The MCM zip's `install.sh` has only `CursorBeacon.MCM.dll` next to `files/`, so it installs
  MCM without asking.
- **Closing the window:** the double-click launchers (`launch.sh`, the `.bat` files) close by
  themselves a few seconds after a successful install, and wait for Enter after a failure so
  the message can be read. Installing one edition removes the other (keeping `CursorBeacon.ini`), so they never
  run together; `--uninstall`/`-Uninstall` removes whichever is there.
- **MCM edition:** the installer refuses to install unless BepInEx
  is in the game folder (`winhttp.dll` + `BepInEx/core`), copies its own folder to
  `BepInEx/plugins/CursorBeacon/` (skipped when it's already running from there), and adds
  `"winhttp"="native,builtin"` instead of `version`, because that's what BepInEx's loader needs
  under Proton/Wine. `--uninstall` deletes the plugin folder but leaves the `winhttp` override,
  since BepInEx and its other plugins depend on it.
- **Compatibility:** `install.sh` must stay bash 3.2 compatible, because that's macOS's
  default bash.
