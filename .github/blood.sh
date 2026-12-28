#!/bin/sh
# Installs the pinned Blood release on a Mac runner.
set -eu
v=0.0.23; f=blood-$v-macos-arm64.tar.gz
curl -fsSLO "https://github.com/anomalyco/blood/releases/download/v$v/$f"
echo "f211878a859e2c230a952092a10b07979783afc18d68ab321f4ea927c3e34355  $f" | shasum -a 256 -c -
mkdir -p "$RUNNER_TEMP/blood" && tar -xzf "$f" -C "$RUNNER_TEMP/blood" && rm "$f"
echo "$RUNNER_TEMP/blood" >> "$GITHUB_PATH"
