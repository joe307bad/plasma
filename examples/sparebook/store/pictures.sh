#!/bin/sh
# Photographs Sparebook for the App Store, with its sample book, in sizes that Apple takes. Nothing takes the screen.
# usage: pictures.sh [mac] [iphone] [ipad]   Needs target/sparebook-mac, and target/phone/Sparebook.app for a simulator,
# and Robot Framework's Python for the Mac.
set -eu
cd "$(dirname "$0")/../../.."
out=examples/sparebook/store/pictures; work=target/store-pictures; mkdir -p "$out" "$work"
places="1-things=sample/things 2-thing=sample/1 3-shopping=sample/shopping 4-ideas=sample/ideas"
for on in "${@:-mac}"; do case $on in
  mac)
    xcrun --sdk macosx swiftc -O examples/sparebook/store/frame.swift -o "$work/frame"
    for at in $places; do
      name=mac-${at%%=*} place=${at#*=sample/}; home=$(mktemp -d)
      # A window takes the look that its app is told, so the pictures don't depend on this Mac's.
      HOME=$home PLASMA_BEHIND=1 target/sparebook-mac --sample --show "$place" -AppleInterfaceStyle Light 2>/dev/null & app=$!
      for _ in $(seq 60); do python3 .garden/tests/photograph.py $app "$work/$name.png" 2>/dev/null && break; sleep 0.5; done
      sleep 2; python3 .garden/tests/photograph.py $app "$work/$name.png"; kill $app; rm -rf "$home"
      "$work/frame" "$work/$name.png" "$out/$name.png" 2880 1800
    done ;;
  iphone|ipad)
    DEVICE=$on sh phone/photograph.sh target/phone/Sparebook.app com.joebad.sparebook "$work/$on" $places
    for at in $places; do name=${at%%=*}; cp "$work/$on/$name.png" "$out/$on-$name.png"; done ;;
esac; done
