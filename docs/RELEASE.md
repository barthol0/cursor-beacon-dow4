# CI and releases

## The pipeline

`.github/workflows/build.yml` runs on GitHub Actions:

| Trigger | What runs |
| --- | --- |
| Push to `master` or `main` | Build and upload the zip as an artifact |
| Pull request | Build and upload the zip as an artifact |
| Tag `v*` (e.g. `v1.2`) | Build, upload the artifact, **and** attach the zip to a GitHub Release |

Steps, on Ubuntu 24.04:

1. Check out the repo.
2. Install MinGW-w64 (`gcc-mingw-w64-x86-64`) and `zip`.
3. Syntax-check the shell installers (`bash -n` on `install.sh` and `launch.sh`).
4. `make dist`, the same command you run locally.
5. Upload `dist/*.zip` as the `CursorBeacon-DoW4` artifact. You can download it from the
   workflow run's page.
6. On a `v*` tag only, attach the zip to the GitHub Release for that tag, creating the release
   if it doesn't exist (`softprops/action-gh-release`).

The workflow needs `contents: write` permission for step 6. That's set in the workflow file.

## GitHub Pages

`.github/workflows/pages.yml` publishes `site/` to
<https://barthol0.github.io/cursor-beacon-dow4/>. It runs on pushes to `master`/`main` that
change `site/` or the workflow itself, and can also be started by hand from the Actions tab.

**One-time setup:** in the repo on GitHub, go to **Settings → Pages → Build and deployment →
Source** and choose **GitHub Actions**. Until you do, the deploy step fails.

## Publishing a release

1. Bump the version in the log line in `src/cursorbeacon.c` (see [BUILD.md](BUILD.md#versioning)).
2. Commit, e.g. `feat(dll): ...` or `chore(release): v1.2`.
3. Tag and push:

   ```bash
   git tag v1.2
   ```

   ```bash
   git push origin master --tags
   ```

4. Wait for the workflow to finish. The zip `CursorBeacon-DoW4-v1.2.zip` appears on the
   Releases page. The README's install section links there.
5. Optional: edit the release on GitHub to add notes, and upload the same zip to mod sites.

The tag and the version in the source should match: CI names the zip from the source, not
from the tag.
