#!/bin/sh
# Photographs a Mac app's window, without its shadow, at places it opens with --show PLACE.
# usage: APPEARANCE=light|dark photograph.sh APP IDENTIFIER OUT_DIR NAME=PLACE ...
# An empty PLACE is where it opens. Light is forced for this app alone; dark needs the Mac in Dark Mode.
set -eu
app=$1 id=$2; mkdir -p "$3"; out=$(cd "$3" && pwd); shift 3
look=${APPEARANCE:-dark}
exe="$app/Contents/MacOS/$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")"
if [ "$look" = light ]; then
  defaults write "$id" NSRequiresAquaSystemAppearance -bool yes
else
  [ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" = Dark ] || { echo "photograph.sh: dark pictures need the Mac in Dark Mode" >&2; exit 1; }
  defaults delete "$id" NSRequiresAquaSystemAppearance 2>/dev/null || true
fi
trap 'defaults delete "$id" NSRequiresAquaSystemAppearance 2>/dev/null || true' EXIT
for shot in "$@"; do
  name=${shot%%=*} place=${shot#*=}
  if [ -n "$place" ]; then "$exe" --show "$place" & else "$exe" & fi
  pid=$!; sleep 3
  # The main display is where a Retina picture is taken, when the Mac has one.
  osascript -e "tell application \"System Events\" to set position of window 1 of (first process whose unix id is $pid) to {80, 80}" >/dev/null 2>&1 || true
  sleep 1
  wid=$(swift -e 'import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
if let w = all.first(where: { ($0["kCGWindowOwnerPID"] as? Int) == pid && ($0["kCGWindowLayer"] as? Int) == 0 }) { print(w["kCGWindowNumber"]!) }' "$pid")
  [ -n "$wid" ] || { kill "$pid"; echo "photograph.sh: $name: no window" >&2; exit 1; }
  screencapture -x -o -l"$wid" "$out/$name.png"; kill "$pid"; wait "$pid" 2>/dev/null || true
  echo "$out/$name.png"
done
