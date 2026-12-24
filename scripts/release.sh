#!/usr/bin/env bash
# Prepare a release locally: bump the version, date the changelog, build both zips,
# commit and tag. Pushing is left to you; the tag push starts the GitHub release build.
#   scripts/release.sh 1.1.0
# Needs a clean working tree on master (or main), and something under "## [Unreleased]" in
# CHANGELOG.md. Builds with $DOTNET, else dotnet, else scripts/dotnet-docker.sh.
set -euo pipefail

die() { printf 'release: %s\n' "$*" >&2; exit 1; }

new="${1:-}"
[[ "$new" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "usage: scripts/release.sh MAJOR.MINOR.PATCH"
cd "$(dirname "$0")/.."

old="$(make -s version)"
[ "$(printf '%s\n%s\n' "$old" "$new" | sort -V | tail -n 1)" = "$new" ] && [ "$new" != "$old" ] \
  || die "$new isn't newer than the current version $old"

branch="$(git rev-parse --abbrev-ref HEAD)"
case "$branch" in master|main) ;; *) die "on '$branch': merge into master first, then release from there" ;; esac
git diff --quiet && git diff --cached --quiet || die "commit or stash your changes first"
! git rev-parse -q --verify "refs/tags/v$new" >/dev/null || die "tag v$new already exists"

grep -q '^## \[Unreleased\]' CHANGELOG.md || die "CHANGELOG.md has no '## [Unreleased]' section"
[ -n "$(awk '/^## \[Unreleased\]/{f=1;next} /^## \[/{f=0} f && NF' CHANGELOG.md)" ] \
  || die "nothing under '## [Unreleased]' in CHANGELOG.md: write the release notes first"

if [ -z "${DOTNET:-}" ]; then
  if command -v dotnet >/dev/null; then DOTNET=dotnet; else DOTNET=scripts/dotnet-docker.sh; fi
fi

echo "release: $old -> $new"

# The version lives in src/cursorbeacon.c: the log line, which the Makefile and both C# projects
# read (mcm/Directory.Build.props), and the CB_VERSION fallback (see docs/BUILD.md#versioning).
sed -i.bak "s/tlog(\"CursorBeacon $old loaded\")/tlog(\"CursorBeacon $new loaded\")/; \
            s/#define CB_VERSION \"$old\"/#define CB_VERSION \"$new\"/" src/cursorbeacon.c
rm -f src/cursorbeacon.c.bak
[ "$(make -s version)" = "$new" ] || die "couldn't update the version in src/cursorbeacon.c"
grep -q "#define CB_VERSION \"$new\"" src/cursorbeacon.c || die "couldn't update CB_VERSION in src/cursorbeacon.c"

# Changelog: Unreleased becomes the new version, with today's date and a compare link.
repo="https://github.com/barthol0/cursor-beacon-dow4"
NEW="$new" OLD="$old" DATE="$(date +%Y-%m-%d)" REPO="$repo" awk '
  /^## \[Unreleased\]/ { print; print ""; print "## [" ENVIRON["NEW"] "] - " ENVIRON["DATE"]; next }
  /^\[Unreleased\]:/ {
    print "[Unreleased]: " ENVIRON["REPO"] "/compare/v" ENVIRON["NEW"] "...HEAD"
    print "[" ENVIRON["NEW"] "]: " ENVIRON["REPO"] "/compare/v" ENVIRON["OLD"] "...v" ENVIRON["NEW"]
    next
  }
  { print }' CHANGELOG.md > CHANGELOG.md.tmp && mv CHANGELOG.md.tmp CHANGELOG.md

make clean >/dev/null
make dist DOTNET="$DOTNET"
echo
echo "release: notes for v$new:"
make -s release-notes
echo

git add src/cursorbeacon.c CHANGELOG.md
git commit -q -m "chore(release): v$new"
git tag -a "v$new" -m "CursorBeacon $new"

echo "release: committed and tagged v$new. Check the zips in dist/, then publish with:"
echo "  git push origin $branch && git push origin v$new"
echo "To undo before pushing:  git tag -d v$new && git reset --hard HEAD~1"
