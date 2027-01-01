#!/bin/sh
# Releases main from this Mac: checks the commit, pushes it, and publishes it on GitHub as the next
# v0.0.N, with the changes since the release before and the Mac tour to download.
# usage: sh tools/release.sh [--check]   (--check only runs the checks)
# Needs Blood, Robot Framework, Xcode 26 or later with an iOS simulator, and `gh` signed in.
set -eu
cd "$(dirname "$0")/.."
[ -z "$(git status --porcelain)" ] || { echo "release: commit or put away your changes first" >&2; exit 1; }
sha=$(git rev-parse HEAD); repo=joe307bad/plasma; logs=target/release; rm -rf "$logs"; mkdir -p "$logs" target/bin
if [ "${1:-}" != --check ]; then
  [ "$(git branch --show-current)" = main ] || { echo "release: switch to main first" >&2; exit 1; }
  git fetch --quiet --tags origin
  git merge-base --is-ancestor origin/main HEAD || { echo "release: main is behind origin/main" >&2; exit 1; }
  last=$(git tag --list 'v0.0.*' --sort=-v:refname | head -1)
  if [ -n "$last" ] && [ "$(git rev-list -n 1 "$last")" = "$sha" ]; then echo "$last is already this commit"; exit 0; fi
fi

# The checks don't depend on each other, so they run at once. The use cases include the refusals,
# the tour's own tests and its build; the iPhone's and the iPad's are apart because the simulator is slow.
phone=case:plasma/production/phone ipad=case:plasma/production/ipad
blood pkg fetch
check() { name=$1; shift; { "$@" > "$logs/$name.log" 2>&1 && echo ok || echo FAILED; } > "$logs/$name.result" & }
check core blood test core
check window blood build plasma.window.main -o target/bin/plasma-window
check phone-types sh -c 'blood check plasma.phone && blood check tour.phone'
check fetched sh tools/fetched.sh "$sha"
# A whole day of Sparebook is begun by hand, a day before: see .garden/tests/day.py.
check mac-use-cases robot --exclude "$phone" --exclude "$ipad" --exclude case:plasma/production/day --outputdir target/robot/mac .garden/tests
# One after the other: both build tour.phone, and Blood stops a build when another of the same starts.
check phone-use-cases robot --include "$phone" --include "$ipad" --outputdir target/robot/phone .garden/tests
wait
bad=0
for r in "$logs"/*.result; do
  name=$(basename "$r" .result); echo "$(cat "$r")  $name"
  [ "$(cat "$r")" = ok ] || { bad=1; tail -20 "$logs/$name.log"; }
done
[ $bad = 0 ] || { echo "release: not released; the logs are in $logs" >&2; exit 1; }
[ "${1:-}" != --check ] || exit 0

next="v0.0.$(( ${last#v0.0.} + 1 ))"; zip="$logs/Plasma-Tour-$next.zip"; notes="$logs/notes.md"
sh mac/bundle.sh target/tour-mac "Plasma Tour" com.joebad.plasmatour "${next#v}" 1 .plasmatour "$logs" examples/tour/icon.png examples/tour/pictures/lake.jpg examples/tour/pictures/moves.gif examples/tour/icon.png
ditto -c -k --keepParent "$logs/Plasma Tour.app" "$zip"
{
  echo "## Changes since $last"; echo
  git log --reverse --no-merges --format="- %s ([%h](https://github.com/$repo/commit/%H))" "$last..$sha"
  echo; echo "**Full diff:** https://github.com/$repo/compare/$last...$next"
  echo; echo "## The tour"; echo
  echo "For Macs with Apple silicon and macOS 26. It isn't notarized by Apple, so macOS stops it the first time: open System Settings, Privacy & Security, and choose Open Anyway."
} > "$notes"
git push origin "$sha:refs/heads/main"
gh release create "$next" "$zip" -R "$repo" --target "$sha" --title "$next" --notes-file "$notes"
