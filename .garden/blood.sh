#!/bin/sh
# Installs the Blood release Plasma is pinned to, for this person only, in ~/.garden/tools. Garden
# runs it when `blood` is missing: see [[need]] in garden.toml. Safe to run again.
set -eu
v=0.0.23
[ "$(uname -sm)" = "Darwin arm64" ] || { echo "this installs Blood for a Mac with Apple silicon; see https://github.com/anomalyco/blood/releases/tag/v$v" >&2; exit 1; }
to="$HOME/.garden/tools/blood-$v"; f=blood-$v-macos-arm64.tar.gz
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/$f" "https://github.com/anomalyco/blood/releases/download/v$v/$f"
(cd "$work" && echo "f211878a859e2c230a952092a10b07979783afc18d68ab321f4ea927c3e34355  $f" | shasum -a 256 -c -)
mkdir "$work/blood"; tar -xzf "$work/$f" -C "$work/blood"
"$work/blood/blood" --version
mkdir -p "$HOME/.garden/tools"; rm -rf "$to"; mv "$work/blood" "$to"
