#!/bin/sh
# Every program in this folder must be refused by the compiler, except `control`, which must not.
# usage: sh refusals/check.sh   (needs `blood` on PATH)
set -u
root=$(cd "$(dirname "$0")/.." && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; bad=0
cp -r "$root/core" "$tmp/core"; mkdir "$tmp/app"
printf 'Workspace { members: ["core", "app"], toolchain: "0.0.23" }\n' > "$tmp/workspace.blood"
printf 'Package { name: "app", src: ".", caps: [], deps: [Dep { name: "plasma" }] }\n' > "$tmp/app/package.blood"
for f in "$root"/refusals/*.blood; do
  n=$(basename "$f" .blood)
  { echo "namespace app"; grep -v '^//!' "$f"; } > "$tmp/app/case.blood"
  out=$(cd "$tmp" && blood check app 2>&1); rc=$?
  why=$(echo "$out" | sed -nE 's/^\[[a-z]*\] (rejected|unsupported) ([a-z_ ]*):.*/\2/p' | head -1)
  if [ "$n" = control ]; then [ $rc = 0 ] && echo "ok       control compiles" || { echo "WRONG    control was refused: $out"; bad=1; }
  elif [ $rc != 0 ] && [ -n "$why" ]; then echo "refused  $n ($why)"
  else echo "WRONG    $n compiled"; bad=1; fi
done
exit $bad
