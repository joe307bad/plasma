#!/bin/sh
# Makes the Mac app that people download from a release: a zip, and the words about installing it.
# Signed with the team's Developer ID and checked by Apple when the key is allowed to do that;
# otherwise signed only for itself, and the words say what macOS will ask.
# usage: release.sh APP IDENTIFIER ZIP NOTES. Needs what testflight.sh needs.
set -eu
app=$1 id=$2 zip=$3 notes=$4 name=$(basename "$1" .app); here=$(cd "$(dirname "$0")" && pwd); work=$(mktemp -d)
{ echo; echo "## Install"; echo; echo "For Macs with Apple silicon and macOS 26. Unzip it and move **$name** to Applications."; } >> "$notes"
rm -f "$zip"
if sh "$here/../tools/testflight.sh" "$app" "$id" "$work/signed" && codesign --verify --strict "$work/signed/$name.app"; then
  app="$work/signed/$name.app"; ditto -c -k --keepParent "$app" "$work/ask.zip"
  if xcrun notarytool submit "$work/ask.zip" --key "$ASC_KEY_FILE" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" --wait --timeout 12m | tee "$work/answer" && grep -q 'status: Accepted' "$work/answer" && xcrun stapler staple "$app"; then
    echo "Signed with a Developer ID and notarized by Apple." >> "$notes"; ditto -c -k --keepParent "$app" "$zip"; exit 0
  fi
fi
echo "::warning::The downloadable Mac app isn't notarized"
ditto -c -k --keepParent "$app" "$zip"
{ echo; echo "This build isn't notarized by Apple, so macOS stops it the first time: open System Settings, Privacy & Security, and choose Open Anyway. The TestFlight build doesn't have this step."; } >> "$notes"
