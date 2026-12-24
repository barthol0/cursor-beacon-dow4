#!/usr/bin/env bash
# Run `dotnet` from the official .NET SDK container, for building the MCM plugin
# without installing the SDK:   make mcm DOTNET=scripts/dotnet-docker.sh
# Runs as root inside the container (the SDK's first-run setup fails as a mapped
# user on some hosts), then hands the files it wrote back to you.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
exec docker run --rm --network host \
  -e DOTNET_CLI_TELEMETRY_OPTOUT=1 -e DOTNET_NOLOGO=1 \
  -v "$root":/w -w /w mcr.microsoft.com/dotnet/sdk:8.0 \
  sh -c 'dotnet "$@"; rc=$?; chown -R '"$(id -u):$(id -g)"' build mcm/obj mcm/bin 2>/dev/null; exit $rc' sh "$@"
