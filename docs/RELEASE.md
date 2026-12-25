# CI and releases

## The pipeline

`.github/workflows/build.yml` runs on GitHub Actions **only when you push a release tag**
`vX.Y.Z` (e.g. `v1.0.0`). Pushes to branches and pull requests don't start it, to save Actions
minutes, so check a change locally with `make dist` before you tag.

In short: **you** run `scripts/release.sh X.Y.Z` and push; **CI** builds and publishes.

```
scripts/release.sh 1.1.0          (on your machine)
  bump the version, date CHANGELOG.md, build all four zips, commit, tag v1.1.0
git push origin master && git push origin v1.1.0
  -> build.yml (GitHub Actions, on the tag)
       check the tag, take the notes from CHANGELOG.md, make dist
       -> GitHub Release "CursorBeacon v1.1.0": the changelog section, SHA-256s, all four zips
            -> installed MCM editions update themselves at their next check
```

Steps of `build.yml`, on Ubuntu 24.04:

1. Check out the repo.
2. Install MinGW-w64 (`gcc-mingw-w64-x86-64`), `zip` and the .NET 8 SDK (for the MCM plugin).
3. Syntax-check the shell installers (`bash -n` on `install.sh` and `launch.sh`).
4. Check that the tag matches the version in the source, and stop if not.
5. Take the release notes: `make release-notes` prints the `## [X.Y.Z]` section of
   `CHANGELOG.md`. The build stops if that section is missing or empty.
6. `make dist`, the same command you run locally. It builds all four zips: the main one (both
   editions, the installer picks or asks), the MCM zip with the updater (what installed copies
   update from) and the two Vortex / Nexus Mods zips.
7. Add a `### SHA-256` list to the notes with `make checksums`: one
   `` `name.zip`: `hash` `` line per zip. The MCM edition's auto-updater only installs a zip
   whose hash it finds there (or in GitHub's asset digest).
8. Upload `dist/*.zip` as the `CursorBeacon-DoW4` artifact. You can download it from the
   workflow run's page.
9. Publish the GitHub Release for the tag (`softprops/action-gh-release`), named
   `CursorBeacon vX.Y.Z`, with the notes as its text and all four zips attached. It creates the
   release if it doesn't exist. From then on, installed MCM editions pick it up at their next
   update check (within `CheckHours`, 6 hours by default).
10. Once Nexus Mods is set up (see the top of `nexus.yml`), publishing the release also starts
    `.github/workflows/nexus.yml`, which uploads the Vortex zips and the installer zip to the
    mod page as new versions, with the changelog.

The workflow needs `contents: write` permission for step 9. That's set in the workflow file.

## GitHub Pages

`.github/workflows/pages.yml` publishes `site/` to
<https://barthol0.github.io/cursor-beacon-dow4/>, adding a copy of `package/CursorBeacon.ini`
that the settings editor uses as its template. It runs **only on pushes to `master`/`main`
that change files in `site/`**. Nothing else starts it, and a newer deploy cancels one that's
still running.

Because of that, a change to `package/CursorBeacon.ini` alone doesn't update the website's
template. It goes live with the next change to `site/`.

**Release first, then the site.** The site's install commands download the *latest release*,
and its text describes what that release contains. So when site changes describe a new release
(for example the MCM edition, first in 1.1.0), push them together with that release's tag, or
after it, never before: until the release exists, a "--mcm" command would download the old zip.

**One-time setup:** in the repo on GitHub, go to **Settings → Pages → Build and deployment →
Source** and choose **GitHub Actions**. Until you do, the deploy step fails.

## Publishing a release

Versions are `MAJOR.MINOR.PATCH` (see [BUILD.md](BUILD.md#versioning)): a bug fix is `1.0.1`,
a new feature or setting is `1.1.0`, a breaking change is `2.0.0`.

### 1. Write the changelog as you go

Add each player-facing change under `## [Unreleased]` in [CHANGELOG.md](../CHANGELOG.md), in
`### Added`, `### Changed` or `### Fixed`. That text becomes the GitHub Release notes, so write
it for players. Update the other docs in the same commit, using the checklist in
[BUILD.md](BUILD.md#keep-the-docs-up-to-date). The release script refuses to run while `[Unreleased]` is empty.

### 2. Run the release script

On `master`, with everything committed:

```bash
scripts/release.sh 1.1.0
```

It:

1. Checks you're on `master`/`main` with a clean tree, that `1.1.0` is newer than the current
   version, that the tag doesn't exist yet, and that `[Unreleased]` has notes.
2. Sets the version in `src/cursorbeacon.c`: the log line (which the Makefile and both C#
   projects read) and the `CB_VERSION` fallback.
3. Renames `## [Unreleased]` to `## [1.1.0] - <today>`, starts a new empty `[Unreleased]`, and
   updates the compare links at the bottom.
4. Runs `make clean` and `make dist` (with `dotnet`, or the Docker SDK if `dotnet` isn't
   installed; set `DOTNET=...` to choose) and prints the release notes.
5. Commits `chore(release): v1.1.0` and creates the annotated tag `v1.1.0`.

It doesn't push. Check the zips in `dist/`, then:

```bash
git push origin master
```

```bash
git push origin v1.1.0
```

Changed your mind before pushing? Undo with `git tag -d v1.1.0 && git reset --hard HEAD~1`.

### 3. What happens next

1. The **build** workflow runs for the tag and publishes the GitHub Release with the changelog
   section and all four zips.
2. The README's and website's **Download** buttons point to `releases/latest`, so they pick up
   the new release automatically.
3. Nexus Mods: the **nexus** workflow uploads the new versions automatically once configured;
   until then, upload them by hand on the [mod page](https://www.nexusmods.com/warhammer40000dawnofwariv/mods/48). ModDB has no upload
   API, so upload there by hand if you use it.

To preview locally without releasing: `make dist`, and `make release-notes` for the current
version's notes.

### Test builds

To share a build without auto-updating everyone, publish it as a **pre-release** on GitHub.
`releases/latest` never returns pre-releases, so installed copies ignore it, and the updater
also skips anything marked pre-release or draft.

### If a release goes wrong

A published release reaches installed MCM editions within hours. To stop that quickly, mark it
as a pre-release (or delete it) on GitHub, then fix it and release a **newer** version: copies
that already updated only move forward.

To redo the same version instead (only safe if it was published moments ago), delete the release
on GitHub, then the tag, locally and on GitHub:

```bash
git tag -d v1.1.0
```

```bash
git push origin :refs/tags/v1.1.0
```

Fix the problem, then tag the fixed commit again (`git tag -a v1.1.0 -m "CursorBeacon 1.1.0"`)
and push the tag. The tag and the version in the source must match: CI checks it and names the
zips from the source.
