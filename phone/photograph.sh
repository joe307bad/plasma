#!/bin/sh
# Runs an app in a simulated iPhone, or with DEVICE=ipad an iPad, photographs it, and checks the layout of every screen.
# usage: [DEVICE=iphone|ipad] [APPEARANCE=light|dark] photograph.sh APP IDENTIFIER OUT_DIR [NAME=PATH ...]
# Each NAME=PATH is a photograph of the screen at PATH (what the app's -PlasmaOpen takes); an empty
# PATH is where it opens, and PATH?TEXT searches the list there for TEXT. Launch options may follow
# a path instead, with | between, as in menu=guest|-PlasmaChoose|Role/1. An app that has ended by
# then fails. Every screen is audited at the smallest, usual and largest text. What the app
# says is in OUT_DIR afterwards, as NAME.log and audit-SIZE.log, also when a check fails.
set -eu
app=$1 id=$2; mkdir -p "$3"
out=$(cd "$3" && pwd); shift 3; name=$(basename "$app" .app)
# The newest iOS 26 or later, on an iPhone 17 Pro or, where that is gone, the newest Pro.
runtime=$(xcrun simctl list runtimes ios | awk '/^iOS (2[6-9]|[3-9][0-9])/ && !/unavailable/{id=$NF} END{print id}')
[ -n "$runtime" ] || { echo "photograph.sh: no iOS 26 or later simulator; install one with: xcodebuild -downloadPlatform iOS" >&2; exit 1; }
model=$(xcrun simctl list devicetypes | awk -F' [(]' -v on="${DEVICE:-iphone}" 'on == "ipad" && /^iPad Pro 13-inch/{m=$NF; sub(/[)]$/, "", m)} on == "iphone" && /^iPhone 17 Pro [(]/{m=$1} END{print m}')
[ -n "$model" ] || model=$(xcrun simctl list devicetypes | awk -F' [(]' '/^iPhone [0-9]+ Pro [(]/{m=$1} END{print m}')
phone=$(xcrun simctl create Plasma "$model" "$runtime"); logs=
stop() { [ -z "$logs" ] || find "$logs" -name '*.log' ! -empty -exec cp {} "$out/" \; || true; xcrun simctl delete "$phone"; }
trap stop EXIT
xcrun simctl boot "$phone"; xcrun simctl bootstatus "$phone" -b >/dev/null
# APPEARANCE=dark photographs and audits it in Dark Mode.
xcrun simctl ui "$phone" appearance "${APPEARANCE:-light}"
xcrun simctl status_bar "$phone" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3
xcrun simctl install "$phone" "$app"
# The simulator opens the log files itself. In some folders, such as /private/tmp and $TMPDIR, it can't,
# and says nothing. So they are written in the app's own storage, and copied to OUT_DIR at the end.
logs=$(xcrun simctl get_app_container "$phone" "$id" data)/tmp/photograph; mkdir -p "$logs"
rm -f "$out"/audit-*.log # of an earlier run
# A simulator that has just started can refuse at first. If it keeps refusing, say why.
open_app() {
  said=$1; shift
  for _ in 1 2 3 4 5 6; do xcrun simctl launch --stderr="$logs/$said.log" "$phone" "$id" "$@" && return 0; sleep 5; done
  xcrun simctl spawn "$phone" log show --last 1m --style compact --predicate "eventMessage CONTAINS '$id' OR process == '$name'" | grep -i 'error\|fail\|den\|invalid\|reason\|crash\|dyld' | tail -40 >&2
  find "$HOME/Library/Logs/DiagnosticReports" -name "$name*" -exec head -c 7000 {} \; >&2
  echo "photograph.sh: the app doesn't start" >&2
  exit 1
}
shot() { as=$1; shift; xcrun simctl terminate "$phone" "$id" 2>/dev/null || true; open_app "$as" "$@"; sleep 4; xcrun simctl io "$phone" screenshot "$out/$as.png"; xcrun simctl spawn "$phone" launchctl list | grep "$id" >/dev/null || { echo "$as: the app has ended"; exit 1; }; }
for want in "$@"; do
  n=${want%%=*} at=${want#*=}
  case $at in
    '') shot "$n" ;;
    *\?*) shot "$n" -PlasmaOpen "${at%%\?*}" -PlasmaType "${at#*\?}" ;;
    *\|*) (IFS="|"; set -f; set -- $at; unset IFS; shot "$n" -PlasmaOpen "$@") ;;
    *) shot "$n" -PlasmaOpen "$at" ;;
  esac
done
# The guidelines that depend on layout: every screen, at the smallest, usual and largest text.
bad=0 stuck=0
for size in extra-small large accessibility-extra-extra-extra-large; do
  xcrun simctl ui "$phone" content_size $size
  xcrun simctl terminate "$phone" "$id" 2>/dev/null || true
  open_app "audit-$size" -PlasmaAudit 1 > "$out/audit.pid"; cat "$out/audit.pid"
  log=$logs/audit-$size.log
  for _ in $(seq 10); do [ -e "$log" ] && break; sleep 1; done
  [ -e "$log" ] || { echo "photograph.sh: the app started, but the simulator didn't write its log, so the layout wasn't checked. It should be at $log" >&2; exit 1; }
  # A layout that never settles can take 70 MB more each second. It is ended at 2 GB, before the Mac runs out of memory
  # and disk: no screen needs a quarter of that.
  p=$(awk '{print $NF}' "$out/audit.pid"); large=0
  for _ in $(seq 180); do
    grep -q '^audit: finished' "$log" && break
    has=$(ps -o rss= -p "$p" | tr -d ' ') || true
    [ "${has:-0}" -lt 2000000 ] || { large=1; break; }
    sleep 1
  done
  # Stuck: says where, and doesn't wait for the other sizes too.
  grep -q '^audit: finished' "$log" || {
    echo "$size: the audit got stuck after: $(grep '^audit:' "$log" | tail -1)"
    ps -o pid,stat,time,rss -p "$p" || echo 'the app has ended'
    [ $large = 0 ] || echo "the app took more than 2 GB of memory"
    sample "$p" 2 2>/dev/null | sed -n '/Call graph/,/Total number/p' | cut -c1-200 | head -70
    # It would go on taking memory.
    xcrun simctl terminate "$phone" "$id" || true
    stuck=1; break; }
  grep '^audit:' "$log" | grep -v ': at screen' | sed "s/^audit:/$size:/" | tail -25 || true
  grep -q '^audit: finished, .* 0 problems' "$log" || bad=1
done
for f in "$HOME"/Library/Logs/DiagnosticReports/"$name"*; do [ -f "$f" ] && cp "$f" "$out/" && head -c 6000 "$f"; done
[ $stuck = 0 ] || { echo "the audit got stuck, so the layout wasn't checked at every size"; exit 1; }
xcrun simctl spawn "$phone" launchctl list | grep "$id" >/dev/null || { echo "the app isn't running"; exit 1; }
[ $bad = 0 ] || { echo "the layout breaks a guideline"; exit 1; }
