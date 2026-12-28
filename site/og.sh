#!/bin/sh
# Makes each page's picture for shared links, into site/og/: 1200 by 630 PNGs, photographed by
# headless Chrome from the cards that site.main writes. Run it on a Mac from the repository's root
# after changing a page's title or description; the build refuses stale cards. Needs Blood and
# Google Chrome. usage: sh site/og.sh
set -eu
chrome=${CHROME:-"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"}
[ -x "$chrome" ] || { echo "og.sh: Google Chrome isn't at $chrome; set CHROME" >&2; exit 1; }
cards=target/og-cards
rm -rf "$cards"
blood build site.main -o target/site-build
target/site-build --cards "$cards"
mkdir -p site/og
rm -f site/og/*.png
for page in "$cards"/*.html; do
  name=$(basename "$page" .html)
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --window-size=1200,630 --screenshot="site/og/$name.png" "file://$PWD/$page" >/dev/null 2>&1
  [ -s "site/og/$name.png" ] || { echo "og.sh: no picture for $name" >&2; exit 1; }
  echo "site/og/$name.png"
done
cp "$cards/cards.txt" site/og/cards.txt
