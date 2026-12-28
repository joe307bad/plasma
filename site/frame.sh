#!/bin/sh
# Puts iPhone screenshots in an iPhone's body, on a transparent background, for the docs.
# usage: sh site/frame.sh IN_DIR OUT_DIR NAME...   (each NAME.png in IN_DIR, from phone/photograph.sh)
set -eu
in=$(cd "$1" && pwd); mkdir -p "$2"; out=$(cd "$2" && pwd); shift 2
chrome=${CHROME:-"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
for name in "$@"; do
  cat > "$work/$name.html" <<HTML
<!doctype html><html><head><style>
html, body { margin: 0; background: transparent; }
.phone { position: relative; margin: 6px; width: 603px; padding: 18px; border-radius: 86px;
  background: linear-gradient(160deg, #3a3a3e, #151517 55%, #2a2a2d);
  box-shadow: inset 0 0 0 2px #55555a, inset 0 0 0 8px #0a0a0b; }
.phone img { display: block; width: 603px; border-radius: 68px; }
.island { position: absolute; top: 35px; left: 50%; width: 189px; height: 55px; margin-left: -94px;
  border-radius: 28px; background: #000; }
.key { position: absolute; width: 5px; border-radius: 3px; background: linear-gradient(90deg, #2a2a2d, #4a4a4f); }
</style></head><body><div class="phone">
<img src="file://$in/$name.png"><div class="island"></div>
<div class="key" style="left:-4px; top:210px; height:46px"></div>
<div class="key" style="left:-4px; top:300px; height:92px"></div>
<div class="key" style="left:-4px; top:410px; height:92px"></div>
<div class="key" style="right:-4px; left:auto; top:330px; height:140px"></div>
</div></body></html>
HTML
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
    --default-background-color=00000000 --force-device-scale-factor=2 --window-size=651,1359 \
    --screenshot="$out/$name.png" "file://$work/$name.html" >/dev/null 2>&1
  sips -Z 1400 "$out/$name.png" >/dev/null
  echo "$out/$name.png"
done
