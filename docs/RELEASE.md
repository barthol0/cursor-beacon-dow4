# CI and releases

## The pipeline

`.github/workflows/build.yml` runs on GitHub Actions **only when you push a release tag**
`vX.Y.Z` (e.g. `v1.0.0`). Pushes to branches and pull requests don't start it, to save Actions
minutes, so check a change locally with `make dist` before you tag.

Steps, on Ubuntu 24.04:

1. Check out the repo.
2. Install MinGW-w64 (`gcc-mingw-w64-x86-64`), `zip` and the .NET 8 SDK (for the MCM plugin).
3. Syntax-check the shell installers (`bash -n` on `install.sh` and `launch.sh`).
   Check that the tag matches the version in the source, and stop if not.
4. `make dist`, the same command you run locally. It builds both zips: the main one (both editions) and the MCM-only one.
5. Upload `dist/*.zip` as the `CursorBeacon-DoW4` artifact. You can download it from the
   workflow run's page.
6. Attach both zips to the GitHub Release for that tag, creating the release if it doesn't exist
   (`softprops/action-gh-release`).

The workflow needs `contents: write` permission for step 6. That's set in the workflow file.

## GitHub Pages

`.github/workflows/pages.yml` publishes `site/` to
<https://barthol0.github.io/cursor-beacon-dow4/>, adding a copy of `package/CursorBeacon.ini`
that the settings editor uses as its template. It runs **only on pushes to `master`/`main`
that change files in `site/`**. Nothing else starts it, and a newer deploy cancels one that's
still running.

Because of that, a change to `package/CursorBeacon.ini` alone doesn't update the website's
template. It goes live with the next change to `site/`.

**One-time setup:** in the repo on GitHub, go to **Settings → Pages → Build and deployment →
Source** and choose **GitHub Actions**. Until you do, the deploy step fails.

## Publishing a release

Versions are `MAJOR.MINOR.PATCH` (see [BUILD.md](BUILD.md#versioning)). The version lives in one
place: the log line in `src/cursorbeacon.c` (`tlog("CursorBeacon 1.0.0 loaded")`). The tag must
be the same version with a `v` in front, or CI refuses to release it.

### First release (1.0.0)

The source is already at 1.0.0. Push your commits, then tag and push the tag:

```bash
git push
```

```bash
git tag -a v1.0.0 -m "CursorBeacon 1.0.0"
```

```bash
git push origin v1.0.0
```

### Later releases

1. Pick the next version: a bug fix is `1.0.1`, a new feature is `1.1.0`, a breaking change is
   `2.0.0`.
2. Change the version in the log line in `src/cursorbeacon.c` and in the `Version` const in
   `mcm/Plugin.cs`, and check it with `make version`.
3. Commit it, e.g. `chore(release): v1.0.1`, and push.
4. Tag and push the tag:

   ```bash
   git tag -a v1.0.1 -m "CursorBeacon 1.0.1"
   ```

   ```bash
   git push origin v1.0.1
   ```

### What happens next

1. The **build** workflow runs for the tag, builds the DLL and zip, and creates a GitHub
   Release named after the tag with `CursorBeacon-DoW4-v<version>.zip` and
   `CursorBeacon-DoW4-MCM-v<version>.zip` attached.
2. The README's and website's **Download** buttons point to `releases/latest`, so they pick up
   the new release automatically.
3. Optional: edit the release on GitHub to add notes, and upload the zips to mod sites
   (Nexus, ModDB). On Nexus, list DoW4 MCM and the BepInEx IL2CPP pack as requirements of the
   MCM file only.

To check it locally first, run `make dist` and look at the zips in `dist/`.

If a release goes wrong, delete the release and tag on GitHub, fix the problem, and tag again.
To delete the local and remote tag:

```bash
git tag -d v1.0.0
```

```bash
git push origin :refs/tags/v1.0.0
```

The tag and the version in the source should match: CI names the zip from the source, not
from the tag.
